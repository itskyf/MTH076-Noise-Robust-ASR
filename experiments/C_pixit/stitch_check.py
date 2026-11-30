"""Where does the SI-SDR go between the local separator and the stitched output, when speaker assignment is oracle (V5)? For each test chunk with both references active, compare
(i) the matched LOCAL source SI-SDR (network output of that chunk, from data/gold/C/local_sisdr.jsonl) with (ii) SI-SDR of the STITCHED V5 stream over the same 5 s window,
and (iii) whole-file SI-SDR of the stitched stream. Usage: data/envs/pya/bin/python experiments/C_pixit/stitch_check.py -> data/gold/C/stitch_check.json"""
import json, sys
from collections import defaultdict
from pathlib import Path

import numpy as np, soundfile as sf, torch
sys.path.insert(0, "spikes")
from sisdr import sisdr

mix = {r["id"]: r for r in map(json.loads, open("data/silver/C/manifest.jsonl"))}; ls = {d["id"]: d for d in map(json.loads, open("data/gold/C/local_sisdr.jsonl"))}
dg = {d["id"]: d for d in map(json.loads, open("data/gold/C/stage_diag.jsonl"))}; sm = {s["id"]: s for s in map(json.loads, open("data/silver/C/pixit_variants/V5_oracle_assign/sep_manifest.jsonl"))}
R = defaultdict(lambda: defaultdict(list))
for i, m in mix.items():
    if m["split"] != "test": continue
    s = sm[i]; ids = s["dbg"]["cluster_ids_out"]; refs = [torch.as_tensor(sf.read(p, dtype="float32")[0]) for p in m["sources"]]; L = len(refs[0])
    est = {cid: torch.as_tensor(sf.read(p, dtype="float32")[0])[:L] for cid, p in zip(ids, s["streams"])}
    M = np.array(ls[i]["sisdr"]); M[M < -900] = np.nan; om = np.array(dg[i]["oracle_map"])
    for r in (0, 1):
        if r in est: R[m["condition"]]["whole_file"].append(sisdr(est[r], refs[r]))
    for ch in range(M.shape[0]):
        if not {0, 1} <= set(om[ch][om[ch] >= 0].tolist()): continue
        s0 = int(round(ch * 0.5 * 16000))
        for r in (0, 1):
            k = int(np.where(om[ch] == r)[0][0]); R[m["condition"]]["local"].append(M[ch, k, r])
            if r in est and s0 + 80000 <= L: R[m["condition"]]["stitched_same_window"].append(sisdr(est[r][s0:s0 + 80000], refs[r][s0:s0 + 80000]))
out = {c: {k: round(float(np.mean(v)), 2) for k, v in d.items()} | {"n_windows": len(d["stitched_same_window"])} for c, d in R.items()}
json.dump(out, open("data/gold/C/stitch_check.json", "w"), indent=1); print(json.dumps(out, indent=1))
