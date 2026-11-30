"""Whisper on (a) mixture directly (single stream), (b) separated streams from a sep manifest, (c) oracle isolated sources; cpWER for each.
Usage: python spikes/ms_asr.py TAG SEP_MANIFEST [MIX_MANIFEST=data/silver/manifest.jsonl] [--no-baselines]  -> data/gold/ms/TAG.json (+ hyps, refs)
Session key = manifest id with a leading 'mix/' removed (kept for backward compatibility)."""
import json, sys
from pathlib import Path

import soundfile as sf

from asr import Asr
from ms_metrics import score

tag, sepm = sys.argv[1], sys.argv[2]; mixm = next((a for a in sys.argv[3:] if not a.startswith("--")), "data/silver/manifest.jsonl"); base = "--no-baselines" not in sys.argv
asr = Asr("openai/whisper-large-v3")
mix = {r["id"]: r for r in map(json.loads, open(mixm)) if r["task"] == "mix"}
sep = {r["id"]: r for r in map(json.loads, open(sepm))}
tr = lambda p: asr.transcribe(sf.read(p, dtype="float32")[0], "en")["text"]
key = lambda i: i.removeprefix("mix/")
res = {"separated": {}}
if base: res.update(mix_single={}, oracle_sources={})
for i, m in mix.items():
    if i not in sep: continue
    res["separated"][key(i)] = [tr(p) for p in sep[i]["streams"]]
    if base: res["mix_single"][key(i)] = [tr(m["audio"])]; res["oracle_sources"][key(i)] = [tr(p) for p in m["sources"]]
out = {}
for k, v in res.items():
    out[k], _ = score(v, mixm); print(k, json.dumps(out[k]))
d = Path("data/gold/ms"); d.mkdir(parents=True, exist_ok=True)
(d / f"{tag}.json").write_text(json.dumps(dict(cpwer=out, hyps=res, refs={key(i): m["refs"] for i, m in mix.items() if i in sep}), indent=1, ensure_ascii=False))
