"""Direct enhanced-Mel ASR with the CleanMel 'asr_infer' branch code and the public ESPnet REVERB Transformer (+char Transformer LM) from Zenodo 4441309.
For each wav: (a) 'raw' = the model's own frontend (STFT 512/hop 128, 80 log-mel (natural log), utterance mean-norm) on the original audio;
(b) 'cleanmel_mel' = the CleanMel enhanced log-mel .npy (80 x T, 16 kHz, n_fft 512, hop 128, natural log) replaces the frontend log-mel exactly as asr_infer's DefaultFrontend does
(only the dataset-specific path/name rules of default_enh.py are bypassed); (c) 'cleanmel_vocos_wav' = vocoder wav through the same frontend as (a).
Decoding = examples/reverb/decode.yaml (beam 20, ctc_weight 0.3, lm_weight 1.2). Writes JSONL of hypotheses; WER is computed elsewhere.
Usage: python cleanmel_asr.py ASR_REPO ASR_EXP_DIR LM_EXP_DIR MEL_DIR VOCOS_WAV_DIR IN_DIR OUT.jsonl [limit]"""
import json, sys, time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

repo, asr_dir, lm_dir, mel_dir, voc_dir, in_dir, out = sys.argv[1:8]; limit = int(sys.argv[8]) if len(sys.argv) > 8 else 0
sys.path.insert(0, repo)
import networks.frontend.default_enh as de
from inference_enh import Speech2Text

MEL = {}
def forward(self, name, input, input_lengths):
    if name in MEL:  # enhanced mel path (asr_infer: replaces the frontend log-mel)
        mel = np.load(MEL[name]); t = torch.from_numpy(mel).reshape(self.n_mels, -1).T[None].to(input.device).float()
        return t, torch.tensor([t.shape[1]])
    stft, lens = self._compute_stft(input, input_lengths)  # plain frontend, same steps as default_enh.forward up to the log-mel
    if self.frontend is not None: stft, _, _ = self.frontend(stft, lens)
    if stft.dim() == 4: stft = stft[:, :, 0, :]
    feats, _ = self.logmel(stft.real ** 2 + stft.imag ** 2, lens)
    return feats, lens
de.DefaultFrontend.forward = forward
import networks.espnet_model_enh as em
em.autocast = lambda *a, **k: torch.autocast("cuda", enabled=False)  # branch hard-codes fp16 autocast around frontend+normalisation -> NaN encoder output on torch 2.10; run fp32

asr_dir, lm_dir = Path(asr_dir), Path(lm_dir)
s2t = Speech2Text(asr_train_config=str(next(asr_dir.glob("config.yaml"))), asr_model_file=str(next(asr_dir.glob("valid.acc.ave_10best.pth"))),
                  lm_train_config=str(next(lm_dir.glob("config.yaml"))), lm_file=str(next(lm_dir.glob("valid.loss.ave_10best.pth"))),
                  device="cuda", beam_size=20, ctc_weight=0.3, lm_weight=1.2, penalty=0.0, nbest=1, dtype="float32")
fe = s2t.asr_model.frontend
print("frontend:", type(fe).__name__, "n_mels", fe.n_mels, "hop", fe.hop_length, "stft n_fft", getattr(fe.stft, "n_fft", None), "logmel base", getattr(fe.logmel, "log_base", None))
files = sorted(Path(in_dir).glob("*.wav")); files = files[:limit] if limit else files
rows = []; torch.cuda.reset_peak_memory_stats()
for f in files:
    name = f.stem; wav, sr = sf.read(f, dtype="float32"); assert sr == 16000
    mel_p = next(Path(mel_dir).glob(f"**/{name}.npy"), None); voc_p = next(Path(voc_dir).glob(f"**/{name}.wav"), None)
    r = dict(name=name, mel_shape=None)
    t0 = time.perf_counter(); r["raw"] = s2t(name, wav)[0][0]; r["raw_sec"] = time.perf_counter() - t0
    if mel_p is not None:
        MEL[name] = mel_p; m = np.load(mel_p); r["mel_shape"] = list(m.shape); r["mel_min_max_mean"] = [float(m.min()), float(m.max()), float(m.mean())]
        t0 = time.perf_counter(); r["cleanmel_mel"] = s2t(name, wav)[0][0]; r["mel_sec"] = time.perf_counter() - t0; del MEL[name]
    if voc_p is not None:
        v, _ = sf.read(voc_p, dtype="float32"); r["cleanmel_vocos_wav"] = s2t(name + "_voc", v)[0][0]
    rows.append(r)
Path(out).write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n")
print(len(rows), "files; peak GPU alloc GB", torch.cuda.max_memory_allocated() / 2**30)
