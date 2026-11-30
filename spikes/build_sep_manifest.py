"""Sep manifest (id, streams) for UniSE ss outputs: <unise_dir>/<id with '/'->'__'>_s{1,2}.wav.  Usage: python spikes/build_sep_manifest.py UNISE_DIR MIX_MANIFEST OUT.jsonl"""
import json, sys
from pathlib import Path

d, mm, out = sys.argv[1:4]
rows = [r for r in map(json.loads, open(mm)) if r["task"] == "mix" or r["task"] == "ami_excerpt"]
Path(out).write_text("\n".join(json.dumps(dict(id=r["id"], streams=[f"{d}/{r['id'].replace('/', '__')}_s{k}.wav" for k in (1, 2)])) for r in rows) + "\n")
