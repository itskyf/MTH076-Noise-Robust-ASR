"""Cross-check own cpWER (spikes/ms_metrics.py, used by score_c.py) against MeetEval 0.4.3 cpWER on every Track C system, per overlap condition and per session.
Usage: data/envs/me/bin/python experiments/C_pixit/meeteval_check_c.py -> data/gold/C/meeteval_check.json (max |own - meeteval| errors over sessions; pooled cpWER per system/condition from MeetEval)."""
import json, sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, "spikes")
from meeteval.io import SegLST
from meeteval.wer.api import cpwer

from asr import normalizer_for

norm = normalizer_for("en"); N = lambda s: " ".join(norm(s).split())
mix = {r["id"]: r for r in map(json.loads, open("data/silver/C/manifest.jsonl")) if r["task"] == "mix"}; hy = json.load(open("data/gold/C/hyps.json"))
own = {(r["system"], r["id"]): r["errors"] for r in map(json.loads, open("data/gold/C/per_session_main.jsonl"))}
agg = defaultdict(lambda: [0, 0]); maxdiff = 0
for sysn, d in hy.items():
    for sid, hyps in d.items():
        m = mix[sid]; ref = SegLST([dict(session_id=sid, speaker=f"r{k}", start_time=0.0, end_time=1.0, words=N(t)) for k, t in enumerate(m["refs"])])
        h = SegLST([dict(session_id=sid, speaker=f"h{k}", start_time=0.0, end_time=1.0, words=N(t)) for k, t in enumerate(hyps)] or [dict(session_id=sid, speaker="h0", start_time=0.0, end_time=1.0, words="")])
        e = cpwer(ref, h)[sid]; maxdiff = max(maxdiff, abs(e.errors - own[(sysn, sid)])); agg[(sysn, m["condition"])][0] += e.errors; agg[(sysn, m["condition"])][1] += e.length
json.dump(dict(max_abs_error_diff_vs_own=maxdiff, pooled={f"{s}|{c}": round(v[0] / v[1], 4) for (s, c), v in sorted(agg.items())}), open("data/gold/C/meeteval_check.json", "w"), indent=1)
print("max |own - MeetEval| errors per session:", maxdiff)
