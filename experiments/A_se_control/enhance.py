"""ClearerVoice SE (array mode, fp32) over the selected SRB utterances for the given conditions -> data/silver/A/enh/MODEL/<cfg>/<id>.wav (float32 16 kHz, trimmed/zero-padded to input length)
+ data/silver/A/enh_MODEL_manifest.jsonl rows (id, cfg, split, speaker, raw, enh, len_in, len_out, rms_ratio, sec). Resumable; dev utterances first.
Needs ClearerVoice-Studio/clearvoice on PYTHONPATH (see vm_setup.sh). FRCRN uses the segmented decode patch from spikes/enhance_clearvoice.py.
Usage: PYTHONPATH=/workspace/cv/clearvoice python experiments/A_se_control/enhance.py MODEL CFG [CFG ...]"""
import json, sys, time
from common import *
from clearvoice import ClearVoice

name, cfgs = sys.argv[1], sys.argv[2:]
cv = ClearVoice(task="speech_enhancement", model_names=[name])
if name.startswith("FRCRN"):
    _inf = cv.models[0].model.inference; cv.models[0].model.inference = lambda x: _inf(x).reshape(x.shape[0], -1); cv.models[0].args.one_time_decode_length = 4
rms = lambda a: float(np.sqrt(np.mean(a ** 2)) + 1e-12)
mf = A_DIR / f"enh_{name}_manifest.jsonl"; done = {(r["cfg"], r["id"]) for r in map(json.loads, open(mf))} if mf.exists() else set()
for r in interleaved(sel_rows()):
    for cfg in cfgs:
        if (cfg, r["id"]) in done: continue
        x = load_wav(A_DIR / "audio" / cfg / f"{r['id']}.wav"); t0 = time.perf_counter()
        y = cv(x[None, :].astype(np.float32), False)[0].astype(np.float32); torch.cuda.synchronize(); sec = time.perf_counter() - t0; torch.cuda.empty_cache()  # keep the caching allocator small: decode.py shares the GPU
        n0 = len(y); y = y[: len(x)] if n0 >= len(x) else np.pad(y, (0, len(x) - n0))
        dst = A_DIR / "enh" / name / cfg / f"{r['id']}.wav"; dst.parent.mkdir(parents=True, exist_ok=True); sf.write(dst, y, 16000, subtype="FLOAT")
        with open(mf, "a") as f: f.write(json.dumps(dict(id=r["id"], cfg=cfg, split=r["split"], speaker=r["speaker"], raw=str(A_DIR / "audio" / cfg / f"{r['id']}.wav"), enh=str(dst), len_in=len(x), len_out=n0, rms_ratio=rms(y) / rms(x), sec=sec)) + "\n")
print("peak GPU GB", torch.cuda.max_memory_allocated() / 2**30)
