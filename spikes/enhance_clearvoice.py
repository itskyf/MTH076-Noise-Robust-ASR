"""ClearerVoice-Studio waveform SE over single-speaker manifests (array mode, fp32); outputs 16 kHz float32 wavs.
Writes data/silver/enh/MODEL/<id>.wav and <manifest dir>/manifest_enh_MODEL.jsonl (same rows, 'audio' -> enhanced, 'raw_audio' = input), recording
length mismatch (before trim), peak/RMS ratios and per-utt time. 48 kHz models (MossFormer2_SE_48K): input is resampled 16k->48k (librosa soxr_hq),
enhanced at 48k, resampled back to 16k; 'sr_model' is logged. Needs ClearerVoice-Studio/clearvoice on PYTHONPATH.
Usage: python spikes/enhance_clearvoice.py MODEL [manifest.jsonl ...]   (default manifest: data/silver/manifest.jsonl)"""
import json, sys, time
from pathlib import Path

import librosa
import numpy as np
import soundfile as sf
import torch
from clearvoice import ClearVoice

name, manifests = sys.argv[1], sys.argv[2:] or ["data/silver/manifest.jsonl"]
cv = ClearVoice(task="speech_enhancement", model_names=[name])
sr_model = 48000 if "48K" in name else 16000
if name.startswith("FRCRN"):
    _inf = cv.models[0].model.inference  # upstream bug: the segmented path indexes tmp_output[:, ...] but model.inference returns 1-D for a (1, T) window
    cv.models[0].model.inference = lambda x: _inf(x).reshape(x.shape[0], -1)
    cv.models[0].args.one_time_decode_length = 4  # FRCRN one-pass inference of a ~10 s utterance needs >15 GB (OOM on a 16 GB card); use the model's own segmented decode path (1 s windows, 0.75 stride) above 4 s
rms = lambda a: float(np.sqrt(np.mean(a ** 2)))
torch.cuda.reset_peak_memory_stats()
for mf in manifests:
    rows = [r for r in map(json.loads, open(mf)) if r["task"] == "single"]; out_rows = []
    for r in rows:
        x, sr = sf.read(r["audio"], dtype="float32"); assert sr == 16000
        xi = x if sr_model == 16000 else librosa.resample(x, orig_sr=16000, target_sr=sr_model, res_type="soxr_hq")
        t0 = time.perf_counter()
        y = cv(xi[None, :].astype(np.float32), False)[0].astype(np.float32); torch.cuda.synchronize()
        sec = time.perf_counter() - t0
        if sr_model != 16000: y = librosa.resample(y, orig_sr=sr_model, target_sr=16000, res_type="soxr_hq")
        len_raw = len(y); y = y[: len(x)] if len(y) >= len(x) else np.pad(y, (0, len(x) - len(y)))
        dst = Path("data/silver/enh") / name / (r["id"] + ".wav"); dst.parent.mkdir(parents=True, exist_ok=True); sf.write(dst, y, 16000, subtype="FLOAT")
        out_rows.append({**r, "raw_audio": r["audio"], "audio": str(dst), "enh_model": name, "sr_model": sr_model, "len_in": len(x), "len_out": len_raw,
                         "peak_in": float(np.abs(x).max()), "peak_out": float(np.abs(y).max()), "rms_ratio": rms(y) / max(rms(x), 1e-9), "enh_sec": sec})
    dst_m = Path(mf).parent / f"manifest_enh_{name}.jsonl"; dst_m.write_text("\n".join(json.dumps(m, ensure_ascii=False) for m in out_rows) + "\n")
    print(mf, len(out_rows), "enhanced ->", dst_m, "| len mismatch:", sum(m["len_in"] != m["len_out"] for m in out_rows), "peak_out>1:", sum(m["peak_out"] > 1 for m in out_rows))
print("peak GPU alloc GB", torch.cuda.max_memory_allocated() / 2**30)
