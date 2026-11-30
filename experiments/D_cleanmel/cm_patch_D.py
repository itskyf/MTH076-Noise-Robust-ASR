"""Patch CleanMel's predict_step (map and mask trainers) so one pass writes everything Track D needs. Algorithm/checkpoints untouched.
Usage on the VM: python cm_patch_D.py /workspace/CleanMel      (idempotent; also raises the broken-chunk_forward threshold, see spikes/NOTES.md)
Env at predict time: CM_REFMAP=<json stem -> clean wav path>, CM_DIR=<dir with wavs; clean reference wavs live next to inputs>.
Per input <stem>.wav writes into <output_path>/:
  logmel/<stem>.npy       enhanced log-Mel Y_hat (80 x T, ln, floor 1e-5)  [= original output]
  wav/<stem>.wav          Vocos(Y_hat)                                      [= original output]
  logmel_ref/<stem>.npy   Mel of the clean reference with the SAME gain as the input (CleanMel's own target_stft + safe_log)
  wav_cvoc/<stem>.wav     Vocos(clean-reference Mel)  (only when the reference is the input itself, i.e. clean rows)  = vocoder-only control
  metrics.jsonl           per utterance: log-Mel L1/MSE (absolute and per-bin mean-removed = what the ASR frontend sees) of
                          raw-noisy-Mel, enhanced Y_hat, and Mel re-extracted from Vocos(Y_hat) (vocoder round trip) vs the clean-reference Mel;
                          Y_hat vs re-extracted vocoded Mel; STOI (pystoi) of noisy / Vocos(Y_hat) / Vocos(clean Mel) vs clean wav
"""
import re, sys
from pathlib import Path

root = Path(sys.argv[1])
NEW = '''    def predict_step(self, batch, batch_idx):
        import json as _json, os as _os, time as _time
        x, wavename = batch
        stem = wavename[0].split('/')[-1].rsplit('.', 1)[0]
        refmap = _json.load(open(_os.environ["CM_REFMAP"])); ref_path = _os.path.join(_os.environ["CM_DIR"], refmap[stem] + ".wav")
        ref = torch.tensor(sf.read(ref_path, dtype="float32")[0]).to(x.device)[None]
        n = min(ref.shape[1], x.shape[1]); x, ref = x[:, :n], ref[:, :n]
        t0 = _time.perf_counter()
        outs = self.forward(x, x)  # map: (Y_hat, Y, X_norm); mask: (MRM_hat, MRM_target, Y_hat, Y, X_norm)
        Y_hat, X_norm = (outs[0], outs[2]) if len(outs) == 3 else (outs[2], outs[4])
        t_enh = _time.perf_counter() - t0
        # Mel of a waveform at the same gain as the input; same STFT+Mel as target_stft but WITHOUT soxnorm's |w|<=1 assertion (a clean reference scaled by the
        # noisy input's gain can exceed 1, e.g. reverb/noise lowers the noisy peak); online models fall back to target_stft.
        tmel = (lambda w: self.safe_log(self.target_stft.mel_scale(self.target_stft.stft(w * X_norm)))) if not self.online else (lambda w: self.safe_log(self.target_stft(w, X_norm)))
        Yref = tmel(ref); Yraw = tmel(x)
        y_hat = self.vocos(Y_hat, X_norm).clamp(min=-1, max=1)
        Yvoc = tmel(y_hat)
        assert Y_hat.shape[-1] == Yref.shape[-1] and Y_hat.shape[-2] == 80, (Y_hat.shape, Yref.shape)  # catches hop mismatches (online ckpt: n_hop may differ)
        def al(a, b):
            m = min(a.shape[-1], b.shape[-1]); return a[..., :m], b[..., :m]
        def dist(a, b):
            a, b = al(a.squeeze(), b.squeeze()); d = a - b; dc = (a - a.mean(-1, keepdim=True)) - (b - b.mean(-1, keepdim=True))
            return dict(l1=d.abs().mean().item(), mse=d.pow(2).mean().item(), l1_cmn=dc.abs().mean().item(), mse_cmn=dc.pow(2).mean().item())
        rec = dict(name=stem, ref=refmap[stem], n_frames=int(Y_hat.shape[-1]), n_samples=int(n), frames_per_s=16000.0 * Y_hat.shape[-1] / n, enh_sec=t_enh, raw=dist(Yraw, Yref), enh=dist(Y_hat, Yref), voc=dist(Yvoc, Yref), voc_vs_enh=dist(Yvoc, Y_hat),
                   y_hat_min_max_mean=[Y_hat.min().item(), Y_hat.max().item(), Y_hat.mean().item()])
        try:
            from pystoi import stoi
            r_np, x_np, v_np = ref.squeeze().cpu().numpy(), x.squeeze().cpu().numpy(), y_hat.squeeze().detach().cpu().numpy()
            m = min(len(r_np), len(v_np)); rec["stoi_noisy"] = float(stoi(r_np, x_np, 16000)); rec["stoi_voc"] = float(stoi(r_np[:m], v_np[:m], 16000))
        except Exception as e:
            rec["stoi_err"] = str(e)[:80]
        if refmap[stem] == stem:  # clean row: vocoder-only control from the clean Mel
            y_c = self.vocos(Yref, X_norm).clamp(min=-1, max=1)
            _os.makedirs(self.exp_save_path + "/wav_cvoc/", exist_ok=True)
            sf.write(f"{self.exp_save_path}/wav_cvoc/{stem}.wav", y_c[0].detach().cpu().squeeze().numpy(), self.sample_rate)
            rec["stoi_cvoc"] = float(stoi(ref.squeeze().cpu().numpy()[:len(y_c[0])], y_c[0].detach().cpu().squeeze().numpy()[:ref.shape[1]], 16000))
        _os.makedirs(self.exp_save_path + "/logmel_ref/", exist_ok=True)
        sf.write(f"{self.exp_save_path}/wav/{stem}.wav", y_hat[0].detach().cpu().squeeze().numpy(), self.sample_rate)
        np.save(f"{self.exp_save_path}/logmel/{stem}.npy", Y_hat[0].cpu().numpy()); np.save(f"{self.exp_save_path}/logmel_ref/{stem}.npy", Yref[0].cpu().numpy())
        with open(f"{self.exp_save_path}/metrics.jsonl", "a") as f: f.write(_json.dumps(rec) + "\\n")

'''
for name in ("CleanMelTrainer_map.py", "CleanMelTrainer_mask.py"):
    p = root / "model" / name; s = p.read_text()
    if "CM_REFMAP" not in s:
        s = re.sub(r"    def predict_step\(self, batch, batch_idx\):.*?(?=    def on_load_checkpoint)", lambda m: NEW, s, flags=re.S)
    p.write_text(s)
    print("patched", p, "CM_REFMAP" in s)
