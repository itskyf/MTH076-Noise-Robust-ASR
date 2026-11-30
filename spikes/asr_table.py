"""Print WER/CER tables from data/gold/asr/*.metrics.json: rows = (ASR backbone, front-end), columns = conditions. Usage: python spikes/asr_table.py [substring filter]"""
import json, re, sys
from pathlib import Path

flt = sys.argv[1] if len(sys.argv) > 1 else ""
rows = {}
for f in sorted(Path("data/gold/asr").glob("*.metrics.json")):
    if flt not in f.name or f.name.startswith(("smoke", "tmp")): continue
    d = json.load(open(f)); rows[f.name.replace(".metrics.json", "")] = d
conds = sorted({c for d in rows.values() for c in d if not c.startswith("_")}, key=lambda c: (c.startswith("noise") is False, c))
print("tag | " + " | ".join(conds)); [print(t + " | " + " | ".join(f"{100*d[c]['wer']:.1f}/{100*d[c]['cer']:.1f}" if c in d else "-" for c in conds)) for t, d in rows.items()]
