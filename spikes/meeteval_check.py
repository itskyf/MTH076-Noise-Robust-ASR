"""Cross-check the custom cpWER (ms_metrics.py) against MeetEval (fgnt/meeteval 0.4.3) on cached predictions, plus edge cases
(unequal speaker counts, empty streams, empty reference speaker). Same text normaliser on both sides (Whisper EnglishTextNormalizer) so only the metric differs.
Run with the MeetEval venv: data/envs/me/bin/python spikes/meeteval_check.py   -> prints a table and data/gold/ms/meeteval_check.json"""
import json, sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, "spikes")
from meeteval.io import SegLST
from meeteval.wer.api import cpwer as me_cpwer

from asr import normalizer_for
from ms_metrics import cpwer as my_cpwer

norm = normalizer_for("en"); N = lambda s: " ".join(norm(s).split())


def me(refs, hyps):
    r = SegLST([dict(session_id="s", speaker=f"r{i}", words=N(t), start_time=0.0, end_time=1.0) for i, t in enumerate(refs)])
    h = SegLST([dict(session_id="s", speaker=f"h{i}", words=N(t), start_time=0.0, end_time=1.0) for i, t in enumerate(hyps)])  # empty segments kept: MeetEval refuses sessions with no hypothesis segments at all
    e = me_cpwer(r, h)["s"]; return e.errors, e.length


res, mism, total = [], 0, 0
for f in sorted(Path("data/gold/ms").glob("*.json")):
    if f.name.endswith((".assignments.json", ".cpwer.json")) or f.name.startswith(("sisdr", "meeteval")): continue
    g = json.load(open(f))
    if "hyps" not in g: continue
    for system, sessions in g["hyps"].items():
        for sid, hyps in sessions.items():
            refs = g["refs"][sid]; mine = my_cpwer(refs, hyps)[:2]; theirs = me(refs, hyps); total += 1
            if tuple(mine) != tuple(theirs): mism += 1; res.append(dict(file=f.name, system=system, id=sid, mine=mine, meeteval=theirs))
print(f"cached ms hypotheses: {total} (session, system) pairs compared; mismatches: {mism}"); [print(" ", r) for r in res[:10]]
edge = {"3 hyp streams vs 2 refs": (["a b c d", "e f g"], ["a b c d", "e f g", "x y"]), "1 hyp stream vs 2 refs": (["a b c d", "e f g"], ["a b c d e f g"]),
        "empty hyp stream": (["a b c", "d e"], ["a b c", ""]), "empty reference speaker": (["a b c", ""], ["a b c", "d"]),
        "swapped order": (["a b c", "d e f"], ["d e f", "a b c"]), "4 refs vs 2 hyps": (["a b", "c d", "e f", "g h"], ["a b", "c d"]), "all empty hyp": (["a b c"], [""])}
rows = []
for k, (r, h) in edge.items():
    a, b = tuple(my_cpwer(r, h)[:2]), me(r, h); rows.append(dict(case=k, mine=a, meeteval=b, equal=a == b)); print(f"  {k:28s} mine {a}  meeteval {b}  {'OK' if a == b else 'DIFF'}")
json.dump(dict(n_compared=total, mismatches=mism, details=res, edge=rows), open("data/gold/ms/meeteval_check.json", "w"), indent=1)
