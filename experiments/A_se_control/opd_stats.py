"""OPD mechanism statistics (CPU): relate per-utterance ASR outcome to the OPD of the enhanced signal, for each recognizer.
dWER_i = (errors(enh) - errors(raw)) / n_ref_words   (>0: enhancement hurts);  dConf_i = c(raw) - c(enh);  residual noise N = 10log10(e_noise/e_target) of x_hat,  artifact level A = 10log10(e_artif/e_target) of x_hat,
dN = N(x_hat) - N(y) (noise change; negative = noise removed). Spearman rho pooled over the noisy items (ALL 40 speakers; descriptive, nothing tuned on it) and mean within-condition rho; 95% CI = bootstrap over SPEAKERS (2000 resamples).
Also: tercile table of mean dWER by artifact level, and the fusion trade-off curves (median N(w), A(w) over items; w = raw weight) with WER at the decoded grid.
Usage: python experiments/A_se_control/opd_stats.py [ENH] -> data/gold/A/opd_stats_ENH.json (+ .md)"""
import json, sys
from pathlib import Path

import numpy as np
from scipy.stats import spearmanr

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import errs  # noqa: E402

ENH = sys.argv[1] if len(sys.argv) > 1 else "MossFormerGAN_SE_16K"; G = Path("data/gold/A")
opd = {(r["cfg"], r["id"]): r for r in map(json.loads, open(G / f"opd_items_{ENH}.jsonl"))}
res = {}; md = []
def rho(x, y): return float(spearmanr(x, y).statistic) if len(x) > 3 else float("nan")
for key in ("lv3", "w2v", "small"):
    p = G / f"dec_{key}_{ENH}.jsonl"
    if not p.exists(): continue
    rows = [r for r in map(json.loads, open(p)) if (r["cfg"], r["id"]) in opd]
    if len(rows) < 20: continue
    d = dict(spk=np.array([r["speaker"] for r in rows]), cfg=np.array([r["cfg"] for r in rows]))
    er = np.array([errs(r["ref"], r["raw"]["text"])[0] for r in rows], float); ee = np.array([errs(r["ref"], r["enh"]["text"])[0] for r in rows], float); nw = np.array([errs(r["ref"], r["raw"]["text"])[1] for r in rows], float)
    d["dW"] = (ee - er) / nw; d["dC"] = np.array([r["raw"]["conf"] - r["enh"]["conf"] for r in rows])
    o = [opd[(r["cfg"], r["id"])] for r in rows]
    d["N"] = np.array([x["enh"]["N"] for x in o]); d["A"] = np.array([x["enh"]["A"] for x in o]); d["dN"] = np.array([x["enh"]["N"] - x["raw"]["N"] for x in o]); d["snr_raw"] = np.array([x["raw"]["snr"] for x in o])
    us = np.unique(d["spk"]); idx = {u: np.flatnonzero(d["spk"] == u) for u in us}; rg = np.random.default_rng(0)
    out = dict(n=len(rows), n_speakers=len(us))
    for yk in ("dW", "dC"):
        for xk in ("N", "A", "dN"):
            pt = rho(d[xk], d[yk]); b = []
            for _ in range(2000):
                ii = np.concatenate([idx[us[k]] for k in rg.integers(0, len(us), len(us))]); b.append(rho(d[xk][ii], d[yk][ii]))
            b = np.array(b); within = [rho(d[xk][d["cfg"] == c], d[yk][d["cfg"] == c]) for c in np.unique(d["cfg"])]
            out[f"rho({yk},{xk})"] = dict(pooled=round(pt, 3), ci95=[round(float(v), 3) for v in np.nanpercentile(b, [2.5, 97.5])], mean_within_cond=round(float(np.nanmean(within)), 3))
    out["rho(N,A)_between_enhancer_outputs"] = round(rho(d["N"], d["A"]), 3)
    q = np.quantile(d["A"], [1 / 3, 2 / 3]); terc = np.digitize(d["A"], q)
    out["dWER_by_artifact_tercile"] = [dict(tercile=int(t), A_range_dB=[round(float(d["A"][terc == t].min()), 1), round(float(d["A"][terc == t].max()), 1)], mean_dWER_pp=round(100 * float(d["dW"][terc == t].mean()), 2), n=int((terc == t).sum())) for t in range(3)]
    out["median_dB"] = dict(N_raw=round(float(np.median([x["raw"]["N"] for x in o])), 1), N_enh=round(float(np.median(d["N"])), 1), A_enh=round(float(np.median(d["A"])), 1), SAR_enh=round(float(np.median([x["enh"]["sar"] for x in o])), 1))
    res[key] = out
    md += [f"\n#### {key}: Spearman rho between ASR outcome and OPD of the enhanced signal (noisy items n={out['n']}, {out['n_speakers']} speakers; CI = speaker bootstrap)\n", "| y vs x | pooled rho [CI] | mean within-condition rho |\n|---|---|---|"]
    md += [f"| {k[4:-1]} | {v['pooled']:+.3f} [{v['ci95'][0]:+.2f},{v['ci95'][1]:+.2f}] | {v['mean_within_cond']:+.3f} |" for k, v in out.items() if k.startswith("rho(d")]
    md += [f"\nmean dWER (pp) by artifact tercile (A = artifact energy / target energy, dB): " + "; ".join(f"T{t['tercile']} A in {t['A_range_dB']}: {t['mean_dWER_pp']:+.2f} (n={t['n']})" for t in out["dWER_by_artifact_tercile"])]
# curves
items = list(opd.values()); W = np.array(items[0]["w"])
curves = {}
for sev, name in (("4", "0 dB"), ("3", "10 dB"), ("all", "all noisy")):
    sub = [x for x in items if sev == "all" or x["cfg"].endswith("." + sev)]
    curves[name] = dict(w=W.tolist(), N_med=np.median([x["N_w"] for x in sub], 0).round(2).tolist(), A_med=np.median([x["A_w"] for x in sub], 0).round(2).tolist(), target_gain_med=np.median([x["target_gain_w"] for x in sub], 0).round(2).tolist(), n=len(sub))
res["curves"] = curves
lin = G / f"opd_linearity_{ENH}.json"
if lin.exists(): res["linearity"] = json.load(open(lin))
(G / f"opd_stats_{ENH}.json").write_text(json.dumps(res, indent=1)); (G / f"opd_stats_{ENH}.md").write_text("\n".join(md)); print("\n".join(md)); print(json.dumps({k: v for k, v in res.items() if k != "curves"}.get("linearity", {})))
