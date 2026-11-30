"""Enhanced-audio manifest for UniSE 'se' outputs written by unise_run.py (<dir>/<id with '/'->'__'>.wav). Usage:
  python spikes/build_enh_manifest.py UNISE_DIR OUT.jsonl MANIFEST[:cond,cond] [...]"""
import json, sys
from pathlib import Path

import soundfile as sf

d, out = sys.argv[1:3]; rows = []
for spec in sys.argv[3:]:
    mf, _, conds = spec.partition(":")
    for r in map(json.loads, open(mf)):
        if r["task"] == "single" and (not conds or r["condition"] in conds.split(",")):
            p = f"{d}/{r['id'].replace('/', '__')}.wav"; x = sf.info(r["audio"]).frames; y = sf.info(p).frames
            rows.append({**r, "raw_audio": r["audio"], "audio": p, "enh_model": "UniSE", "len_in": x, "len_out": y})
Path(out).write_text("\n".join(json.dumps(o) for o in rows) + "\n"); print(len(rows), "rows ->", out)
