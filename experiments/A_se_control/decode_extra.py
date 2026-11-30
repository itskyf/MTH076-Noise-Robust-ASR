"""Extra fixed raw-weights (finer grid than the main run) for the same items: decodes w*y+(1-w)*x_hat for w in the given list, same decoder/settings as decode.py.
Usage: python experiments/A_se_control/decode_extra.py KEY W1,W2,... [--enh MossFormerGAN_SE_16K]  -> data/gold/A/extra_KEY_ENH.jsonl (rows: id, cfg, fixed_<w>: {text, conf, ...}); resumable (per item)"""
import json, sys, time
from common import *

key, WS = sys.argv[1], [float(x) for x in sys.argv[2].split(",")]
enh = sys.argv[sys.argv.index("--enh") + 1] if "--enh" in sys.argv else "MossFormerGAN_SE_16K"
if key == "w2v":
    from w2v import W2V
    m = W2V("facebook/wav2vec2-large-960h"); dec = lambda ws: [dict(text=a["text"], conf=a["conf"]) for a in map(m.run, ws)]
else:
    asr = BatchAsr({"lv3": "openai/whisper-large-v3", "small": "openai/whisper-small"}[key]); dec = lambda ws: asr.transcribe_batch(ws, "en", 8 if key == "lv3" else 16)
mf = list(map(json.loads, open(A_DIR / f"enh_{enh}_manifest.jsonl"))); order = {r["id"]: i for i, r in enumerate(interleaved(sel_rows()))}; mf.sort(key=lambda r: (order[r["id"]], r["cfg"]))
out_p = G_DIR / f"extra_{key}_{enh}.jsonl"; done = {(r["cfg"], r["id"]) for r in map(json.loads, open(out_p))} if out_p.exists() else set()
todo = [r for r in mf if (r["cfg"], r["id"]) not in done]; t0 = time.time()
for c in range(0, len(todo), 4):
    it = todo[c:c + 4]; sig = []
    for r in it:
        y, x = load_wav(r["raw"]), load_wav(r["enh"]); sig += [w * y + (1 - w) * x for w in WS]
    d = dec(sig)
    with open(out_p, "a") as f:
        for i, r in enumerate(it): f.write(json.dumps(dict(id=r["id"], cfg=r["cfg"], split=r["split"], speaker=r["speaker"], **{f"fixed_{w}": d[i * len(WS) + j] for j, w in enumerate(WS)})) + "\n")
    print(c + len(it), "/", len(todo), f"{time.time() - t0:.0f}s", flush=True)
