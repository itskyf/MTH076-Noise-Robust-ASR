"""WER of the DSA variants (dsa.py) on the 0 dB items, per recognizer: raw y, enhanced x_hat (= t+n_res+artifact), 'tn' (artifact removed), 'ta' (residual noise removed), 't' (target only).
Pooled over the 3 noise types x all utterances with 95% speaker-bootstrap CIs (descriptive; nothing tuned). Usage: python experiments/A_se_control/dsa_stats.py -> data/gold/A/dsa_stats.{json,md}"""
import json, sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import errs  # noqa: E402

G = Path("data/gold/A"); ENH = "MossFormerGAN_SE_16K"; res = {}; md = ["| recognizer | scope | raw y | enhanced x_hat | artifact removed (t+e_noise) | noise removed (t+e_artif) | target only | noise at ARTIFACT energy (t+e_noise*) | artifact at NOISE energy (t+e_artif*) |", "|---|---|---|---|---|---|---|---|---|"]
VAR = ["raw", "enh", "tn", "ta", "t", "tnm", "tam"]
for key in ("lv3", "w2v", "small"):
    if not (G / f"dsa_{key}.jsonl").exists(): continue
    dec = {(r["cfg"], r["id"]): r for r in map(json.loads, open(G / f"dec_{key}_{ENH}.jsonl"))}
    mt = {(r["cfg"], r["id"]): r for r in map(json.loads, open(G / f"dsa_matched_{key}.jsonl"))} if (G / f"dsa_matched_{key}.jsonl").exists() else {}
    rows = [(dec[(r["cfg"], r["id"])], {**r, **mt[(r["cfg"], r["id"])]}) for r in map(json.loads, open(G / f"dsa_{key}.jsonl")) if (r["cfg"], r["id"]) in dec and (r["cfg"], r["id"]) in mt]
    cfg = np.array([d["cfg"] for d, _ in rows]); spk = np.array([d["speaker"] for d, _ in rows])
    txt = lambda d, r, v: d["raw"]["text"] if v == "raw" else d["enh"]["text"] if v == "enh" else r[v]["text"]
    E = np.array([[errs(d["ref"], txt(d, r, v))[0] for v in VAR] for d, r in rows], float); Wd = np.array([errs(d["ref"], d["raw"]["text"])[1] for d, _ in rows], float)
    us = np.unique(spk); idx = [np.flatnonzero(spk == u) for u in us]; rg = np.random.default_rng(0); C = np.stack([np.bincount(rg.integers(0, len(us), len(us)), minlength=len(us)) for _ in range(5000)]).astype(float)
    for sc in ["all 0 dB"] + sorted(set(cfg)):
        m = np.ones(len(rows), bool) if sc == "all 0 dB" else cfg == sc
        Es = np.array([E[i][m[i]].sum(0) for i in idx]); Ws = np.array([Wd[i][m[i]].sum() for i in idx]); pt = 100 * Es.sum(0) / Ws.sum(); b = 100 * (C @ Es) / (C @ Ws)[:, None]
        res.setdefault(key, {})[sc] = {v: dict(wer=round(float(pt[j]), 2), ci95=[round(float(x), 2) for x in np.percentile(b[:, j], [2.5, 97.5])]) for j, v in enumerate(VAR)}
        md.append(f"| {key} | {sc} (n={int(m.sum())}) | " + " | ".join(f"{pt[j]:.1f} [{np.percentile(b[:, j], 2.5):.1f},{np.percentile(b[:, j], 97.5):.1f}]" for j in range(len(VAR))) + " |")
(G / "dsa_stats.json").write_text(json.dumps(res, indent=1)); (G / "dsa_stats.md").write_text("\n".join(md)); print("\n".join(md))
