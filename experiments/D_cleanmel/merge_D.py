"""Merge per-shard ESPnet result files (rows hold different kinds per name) into data/gold/D/espnet_main.jsonl; copy whisper rows; ablation files stay separate.
Usage: rsync the VM's /workspace/res/ to data/gold/D/vm_res/ first, then: python experiments/D_cleanmel/merge_D.py"""
import glob, json
from pathlib import Path

R = Path("data/gold/D/vm_res"); M = {}
DEV = {json.loads(l)["id"] for l in open("data/silver/D/manifest.jsonl") if json.loads(l)["split"] == "dev"}  # ESPnet dev decoding was stopped: partial dev rows are not used
for fn in sorted(glob.glob(str(R / "prior_all.jsonl")) + glob.glob(str(R / "core_s*.jsonl")) + glob.glob(str(R / "extra_s*.jsonl"))):
    for l in open(fn):
        r = json.loads(l)
        if r["name"] not in DEV: M.setdefault(r["name"], {}).update(r)
Path("data/gold/D/espnet_main.jsonl").write_text("\n".join(json.dumps(v, ensure_ascii=False) for v in M.values()) + "\n")
print("espnet names", len(M), "with mel", sum("mel" in v for v in M.values()), "raw", sum("raw" in v for v in M.values()))
w = R / "whisper_main.jsonl"
if w.exists(): Path("data/gold/D/whisper_main.jsonl").write_text(w.read_text()); print("whisper rows", sum(1 for _ in open(w)))
