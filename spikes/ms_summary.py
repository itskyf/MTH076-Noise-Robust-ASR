"""Pooled cpWER tables for the new overlap sets (sparselibrimix by variant and by nominal overlap, compound, AMI) for MossFormer2-SS, UniSE-ss, PixIT (all -> Whisper large-v3) and NeMo multitalker.
Plus the oracle-sources floor and the unseparated single-stream baseline where available. Usage: python spikes/ms_summary.py"""
import json, re
from collections import defaultdict
from pathlib import Path

from ms_metrics import cpwer

G = Path("data/gold/ms")
def load_manifest(p): return {r["id"].removeprefix("mix/"): r for r in map(json.loads, open(p)) if r["task"] in ("mix", "ami_excerpt")}
def nemo_hyps(path, mans):
    seg = json.load(open(path)); by = defaultdict(lambda: defaultdict(list))
    for s in seg: by[s["session_id"]][s["speaker"]].append(s["words"])
    out = {}
    for sid, m in mans.items():
        u = sid.replace("/", "__"); d = by.get(u) or by.get(u + "_mix") or {}
        out[sid] = [" ".join(v) for v in d.values()] or [""]
    return out
def pooled(hyps, mans, key=lambda m: m["condition"]):
    agg = defaultdict(lambda: [0, 0])
    for sid, h in hyps.items():
        m = mans[sid]; e, n, _ = cpwer(m["refs"], h); agg[key(m)][0] += e; agg[key(m)][1] += n
    return {k: f"{100*e/n:.1f}" for k, (e, n) in sorted(agg.items())}
sets = {"sparselibrimix": "data/silver/sparselibrimix/manifest.jsonl", "compound": "data/silver/compound/manifest.jsonl", "ami": "data/silver/ami/mix_manifest.jsonl"}
for name, mp in sets.items():
    mans = load_manifest(mp); systems = {}
    for tag, f in (("MossFormer2-SS->Whisper", f"cv_ss_{name}.json"), ("UniSE-ss->Whisper", f"unise_ss_{name}.json"), ("PixIT->Whisper", f"pixit_{name}.json")):
        if (G / f).exists(): g = json.load(open(G / f)); systems[tag] = g["hyps"]["separated"]; 
        if (G / f).exists() and "mix_single" in g["hyps"] and "single-stream Whisper (no separation)" not in systems: systems["single-stream Whisper (no separation)"] = g["hyps"]["mix_single"]; 
        if (G / f).exists() and "oracle_sources" in g["hyps"] and "oracle isolated sources->Whisper" not in systems: systems["oracle isolated sources->Whisper"] = g["hyps"]["oracle_sources"]
    nf = Path(f"data/gold/nemo/{name}.seglst.json")
    if nf.exists(): systems["NeMo multitalker (direct)"] = nemo_hyps(nf, mans)
    groupers = {"by condition": lambda m: m["condition"]}
    if name == "sparselibrimix": groupers = {"by variant": lambda m: re.sub(r"^overlap\d+_", "", m["condition"]), "by nominal overlap": lambda m: re.match(r"overlap(\d+)", m["condition"]).group(1) + "%"}
    for gname, gk in groupers.items():
        print(f"\n### {name} cpWER % ({gname})")
        for tag, h in systems.items():
            h = {k: v for k, v in h.items() if k in mans}; print(f"| {tag} | " + " | ".join(f"{k}: {v}" for k, v in pooled(h, mans, gk).items()) + " |")
