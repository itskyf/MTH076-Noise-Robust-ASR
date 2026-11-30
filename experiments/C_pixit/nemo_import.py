"""Import NeMo multitalker+Sortformer outputs (run_nemo.sh) into the Track C scoring format: adds system 'nemo_multitalker' to data/gold/C/hyps.json and writes
data/silver/C/pixit_variants/nemo_multitalker/sep_manifest.jsonl (no streams; turns = Sortformer RTTM) so score_c.py scores cpWER (+bootstrap) and DER like the other systems.
Sessions with no output are scored as empty hypotheses (all deletions) and listed. Usage: data/envs/pya/bin/python experiments/C_pixit/nemo_import.py"""
import json
from collections import defaultdict
from pathlib import Path

seg = json.load(open("data/gold/C/nemo/seglst.json")); by = defaultdict(lambda: defaultdict(list))
for s in sorted(seg, key=lambda s: s["start_time"]): by[s["session_id"]][s["speaker"]].append(s["words"])
hy = json.load(open("data/gold/C/hyps.json")); hy["nemo_multitalker"] = {}; rows = []; missing = []
for m in map(json.loads, open("data/silver/C/manifest.jsonl")):
    sid = m["id"].replace("/", "__")
    if sid not in by: missing.append(m["id"])
    hy["nemo_multitalker"][m["id"]] = [" ".join(v) for v in by[sid].values()] or [""]
    turns = []; p = Path(f"data/gold/C/nemo/rttm/{sid}.rttm")
    if p.exists():
        for l in open(p):
            f = l.split()
            if f and f[0] == "SPEAKER": turns.append([float(f[3]), float(f[3]) + float(f[4]), f[7]])
    rows.append(dict(id=m["id"], streams=[], turns=turns))
Path("data/silver/C/pixit_variants/nemo_multitalker").mkdir(parents=True, exist_ok=True)
Path("data/silver/C/pixit_variants/nemo_multitalker/sep_manifest.jsonl").write_text("\n".join(json.dumps(r) for r in rows) + "\n")
Path("data/gold/C/hyps.json").write_text(json.dumps(hy, indent=1, ensure_ascii=False)); print("sessions without NeMo output:", missing)
