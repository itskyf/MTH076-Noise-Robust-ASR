"""ESPnet REVERB Transformer (+char Transformer LM) on several input paths, extending spikes/cleanmel_asr.py (same patches, same decoding recipe).
Kinds (one decode each, only if the file exists):
  raw      original/corrupted wav through the model's own frontend (STFT 512/hop 128, 80 log-Mel, utt mean-norm)
  mel      CleanMel enhanced log-Mel <OUT>/logmel/<name>.npy replaces the frontend log-Mel (direct feature path, asr_infer DefaultFrontend semantics)
  voc      Vocos(enhanced Mel) wav <OUT>/wav/<name>.wav through the normal frontend
  featpipe CleanMel feature extraction of the CLEAN reference <OUT>/logmel_ref/<name>.npy used directly (feature-pipeline check; clean rows)
  cvoc     Vocos(clean Mel) <OUT>/wav_cvoc/<name>.wav (vocoder-only control; clean rows)
Usage: python espnet_asr_D.py ASR_REPO ASR_EXP_DIR LM_EXP_DIR WAV_IN OUT_DIR NAMES.txt RESULT.jsonl --kinds raw,mel,voc,featpipe,cvoc [--beam 20] [--shard i/n]
Resumable (appends one JSON line per utterance; names already present are skipped). fp32 (autocast disabled: NaN with torch 2.10).
"""
import argparse, json, time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

ap = argparse.ArgumentParser()
for a in ("repo", "asr_dir", "lm_dir", "wav_in", "out_dir", "names", "result"): ap.add_argument(a)
ap.add_argument("--kinds", default="raw,mel,voc,featpipe,cvoc"); ap.add_argument("--beam", type=int, default=20); ap.add_argument("--shard", default="0/1"); ap.add_argument("--ctc", type=float, default=0.3); ap.add_argument("--level_shift", action="store_true", help="mel kind: undo CleanMel's -3 dBFS peak gain g (log-Mel -= 2 ln g) for recognizers with global (not utterance) mean-variance normalisation"); ap.add_argument("--lm_weight", type=float, default=1.2); ap.add_argument("--resume", default="")  # glob of earlier result jsonl files whose decoded (name, kind) pairs are skipped
a = ap.parse_args(); kinds = a.kinds.split(","); si, sn = map(int, a.shard.split("/"))
import sys; sys.path.insert(0, a.repo)
import networks.frontend.default_enh as de
from inference_enh import Speech2Text

MEL = {}; SHIFT = []
def forward(self, name, input, input_lengths):
    if name in MEL:
        t = torch.from_numpy(np.load(MEL[name])).reshape(self.n_mels, -1).T[None].to(input.device).float()
        if SHIFT: g = 10 ** (-3 / 20) / np.abs(sf.read(SHIFT[0] / f"{name}.wav", dtype="float32")[0]).max(); t = t - 2 * float(np.log(g))
        return t, torch.tensor([t.shape[1]])
    stft, lens = self._compute_stft(input, input_lengths)
    if self.frontend is not None: stft, _, _ = self.frontend(stft, lens)
    if stft.dim() == 4: stft = stft[:, :, 0, :]
    feats, _ = self.logmel(stft.real ** 2 + stft.imag ** 2, lens)
    return feats, lens
de.DefaultFrontend.forward = forward
import networks.espnet_model_enh as em
em.autocast = lambda *a, **k: torch.autocast("cuda", enabled=False)

asr_dir, lm_dir, out_dir, wav_in = Path(a.asr_dir), Path(a.lm_dir), Path(a.out_dir), Path(a.wav_in)
if a.level_shift: SHIFT.append(wav_in)
no_lm = a.lm_dir == "none"
s2t = Speech2Text(asr_train_config=str(next(asr_dir.glob("config.yaml"))), asr_model_file=str(next(asr_dir.glob("valid.acc.ave_10best.pth"))),
                  lm_train_config=None if no_lm else str(next(lm_dir.glob("config.yaml"))), lm_file=None if no_lm else str(next(lm_dir.glob("valid.loss.ave_10best.pth"))),
                  device="cuda", beam_size=a.beam, ctc_weight=a.ctc, lm_weight=0.0 if no_lm else a.lm_weight, penalty=0.0, nbest=1, dtype="float32")
names = [l.strip() for l in open(a.names) if l.strip()][si::sn]
res = Path(a.result); done = {}  # name -> kinds already decoded (resume per kind)
import glob
for fn in ([str(res)] if res.exists() else []) + glob.glob(a.resume or "/nonexistent"):
    for l in open(fn): d_ = json.loads(l); done.setdefault(d_["name"], set()).update(k for k in d_ if k in ("raw", "mel", "voc", "featpipe", "cvoc"))
f = open(res, "a")
for name in names:
    wav, sr = sf.read(wav_in / f"{name}.wav", dtype="float32"); assert sr == 16000
    r = dict(name=name, beam=a.beam)
    for k in kinds:
        if k in done.get(name, ()): continue
        t0 = time.perf_counter()
        if k == "raw": hyp = s2t(name, wav)[0][0]
        elif k == "featpipe" and not name.startswith(("clean__", "vbdclean__")): continue  # noisy rows would only re-decode the clean Mel
        elif k in ("mel", "featpipe"):
            p = out_dir / ("logmel" if k == "mel" else "logmel_ref") / f"{name}.npy"
            if not p.exists(): continue
            MEL[name] = p; hyp = s2t(name, wav)[0][0]; del MEL[name]
        else:
            p = out_dir / ("wav" if k == "voc" else "wav_cvoc") / f"{name}.wav"
            if not p.exists(): continue
            v, _ = sf.read(p, dtype="float32"); hyp = s2t(name + "_" + k, v)[0][0]
        r[k] = hyp; r[k + "_sec"] = round(time.perf_counter() - t0, 2)
    if len(r) > 2: f.write(json.dumps(r, ensure_ascii=False) + "\n"); f.flush()
print("done", len(names), "names; peak GPU GB", torch.cuda.max_memory_allocated() / 2**30)
