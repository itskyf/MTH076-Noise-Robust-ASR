"""Whisper-large-v3 (spikes/asr.py Asr: HF bf16, greedy, language en, no fallback) on waveform paths only (no Mel injection).
Kinds: raw (wav_in/<name>.wav), voc (<OUT>/wav/<name>.wav = Vocos(CleanMel Mel)), cvoc (<OUT>/wav_cvoc/<name>.wav = Vocos(clean Mel), clean rows).
Usage (cwd /workspace/p, spikes/asr.py present): python whisper_D.py WAV_IN OUT_DIR NAMES.txt RESULT.jsonl [--kinds raw,voc,cvoc]
"""
import argparse, json, sys
from pathlib import Path

import soundfile as sf
import torch
torch.set_num_threads(3)  # avoid starving the ESPnet decoders on the shared VM
sys.path.insert(0, "spikes")
from asr import Asr  # noqa: E402

ap = argparse.ArgumentParser()
for x in ("wav_in", "out_dir", "names", "result"): ap.add_argument(x)
ap.add_argument("--kinds", default="raw,voc,cvoc"); a = ap.parse_args()
asr = Asr("openai/whisper-large-v3"); wi, od = Path(a.wav_in), Path(a.out_dir)
res = Path(a.result); seen = {json.loads(l)["name"] for l in open(res)} if res.exists() else set(); f = open(res, "a")  # resumable, one line per utterance
for name in [l.strip() for l in open(a.names) if l.strip() and l.strip() not in seen]:
    r = dict(name=name)
    for k in a.kinds.split(","):
        p = {"raw": wi / f"{name}.wav", "voc": od / "wav" / f"{name}.wav", "cvoc": od / "wav_cvoc" / f"{name}.wav"}[k]
        if not p.exists(): continue
        w, sr = sf.read(p, dtype="float32"); assert sr == 16000
        o = asr.transcribe(w, "en"); r[k] = o["text"]; r[k + "_conf"] = o["conf"]
    f.write(json.dumps(r, ensure_ascii=False) + "\n"); f.flush()
