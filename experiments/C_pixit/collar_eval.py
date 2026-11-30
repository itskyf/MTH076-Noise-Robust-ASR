"""Pooled cpWER (own cpwer, mixture sets) of V9 (collar 0.32 default) vs the V15 collar variants. Usage: data/envs/pya/bin/python experiments/C_pixit/collar_eval.py MANIFEST HYPS_COLLAR [HYPS_V9] [split]
Prints pooled and per-overlap cpWER; used for the dev selection of the ASR collar and the single confirmation evaluation."""
import json, sys
from collections import defaultdict
sys.path.insert(0, "spikes")
from ms_metrics import cpwer
man = {r["id"]: r for r in map(json.loads, open(sys.argv[1]))}; hy = json.load(open(sys.argv[2])); hy9 = json.load(open(sys.argv[3]))["V9_filt_sep"] if len(sys.argv) > 3 else None
if hy9: hy["V9_filt_sep(0.32)"] = {i: v for i, v in hy9.items() if i in man}
for s, d in sorted(hy.items()):
    agg = defaultdict(lambda: [0, 0])
    for i, h in d.items():
        e, n, _ = cpwer(man[i]["refs"], h); agg[man[i]["condition"]][0] += e; agg[man[i]["condition"]][1] += n; agg["pooled"][0] += e; agg["pooled"][1] += n
    print(s, {c: round(100 * v[0] / v[1], 1) for c, v in sorted(agg.items())})
