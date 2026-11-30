"""Fusion comparison analysis (CPU) from data/gold/A/dec_KEY_ENH.jsonl: dev-tuned parameters, held-out TEST evaluation, speaker-clustered paired bootstrap, ranking AUC.
Methods (all decoded identically): raw, enh, fixed_w (w = raw weight, grid 0.25/0.5/0.75; w=1 is raw, w=0 is enh), oa (Conf-OA, paper Eq. 3), oa_a{2,4,8,16} (alpha-sharpened; a=1 is oa),
switch (argmax confidence, Eq. 6), switch_tau (raw iff c_raw - c_enh >= tau, tau tuned on dev), gain controls enh_lm / fixed_0.5_lm, and oracle_min (per-utt min errors of raw/enh: DIAGNOSTIC, uses references).
Tuned on DEV only (pooled over all 7 conditions incl. clean): w*, alpha*, tau*. TEST-oracle best w / alpha reported separately and labelled. Bootstrap: 10k resamples of TEST SPEAKERS (all utterances x conditions of a speaker move together).
Usage: python experiments/A_se_control/analyze.py KEY [ENH]  -> data/gold/A/metrics_KEY.json, data/gold/A/tables_KEY.md"""
import json, sys
from pathlib import Path

import numpy as np
from scipy.stats import rankdata

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import errs  # noqa: E402

KEY = sys.argv[1]; ENH = sys.argv[2] if len(sys.argv) > 2 else "MossFormerGAN_SE_16K"
G = Path("data/gold/A"); rows = [json.loads(l) for l in open(G / f"dec_{KEY}_{ENH}.jsonl")]
FIX = [0.0, 0.25, 0.5, 0.75, 1.0]; ALPHA = [1, 2, 4, 8, 16]
EXTRA = G / f"extra_{KEY}_{ENH}.jsonl"  # optional finer fixed-w grid (decode_extra.py); merged only if it covers every row
if EXTRA.exists():
    ex = {(r["cfg"], r["id"]): r for r in map(json.loads, open(EXTRA))}
    if all((r["cfg"], r["id"]) in ex for r in rows):
        xw = sorted({float(k[6:]) for k in next(iter(ex.values())) if k.startswith("fixed_")})
        for r in rows: r.update({k: v for k, v in ex[(r["cfg"], r["id"])].items() if k.startswith("fixed_")})
        FIX = sorted(set(FIX) | set(xw))
    else: print("extra grid incomplete: ignored")
CONDS = ["clean", "gnoise.3", "gnoise.4", "env_noise.3", "env_noise.4", "env_noise_wham.3", "env_noise_wham.4"]
rows = [r for r in rows if r["cfg"] in CONDS]; CONDS = [c for c in CONDS if any(r["cfg"] == c for r in rows)]  # present conditions only (FRCRN covers the 0 dB ones)
SUF = "" if ENH == "MossFormerGAN_SE_16K" else "_" + ENH
txt = lambda r, m: (r["raw"]["text"] if m == "raw" else r["enh"]["text"] if m == "enh" else r[m]["text"])


def hyp(r, m, tau=0.0):
    if m == "switch": return r["raw"]["text"] if r["raw"]["conf"] >= r["enh"]["conf"] else r["enh"]["text"]
    if m == "switch_tau": return r["raw"]["text"] if r["raw"]["conf"] - r["enh"]["conf"] >= tau else r["enh"]["text"]
    if m.startswith("fixed_") and m[6:] in ("0.0", "1.0"): return r["enh"]["text"] if m == "fixed_0.0" else r["raw"]["text"]
    if m == "oa_a1": return r["oa"]["text"]
    return txt(r, m)


METHODS = ["raw", "enh"] + [f"fixed_{w}" for w in FIX if 0 < w < 1] + [ "oa", "oa_a2", "oa_a4", "oa_a8", "oa_a16", "switch", "enh_lm", "fixed_0.5_lm"]
TAUS = [-0.2, -0.1, -0.05, -0.02, -0.01, 0.0, 0.01, 0.02, 0.05, 0.1, 0.2]
spk = np.array([r["speaker"] for r in rows]); cfg = np.array([r["cfg"] for r in rows]); split = np.array([r["split"] for r in rows])
W = np.array([errs(r["ref"], r["raw"]["text"])[1] for r in rows], float)
E = {m: np.array([errs(r["ref"], hyp(r, m))[0] for r in rows], float) for m in METHODS}
for t in TAUS: E[f"switch_tau{t}"] = np.array([errs(r["ref"], hyp(r, "switch_tau", t))[0] for r in rows], float)
er, ee = E["raw"], E["enh"]; E["oracle_min"] = np.minimum(er, ee)
wer = lambda m, mask: 100 * E[m][mask].sum() / W[mask].sum()
dev, test = split == "dev", split == "test"; noisy = cfg != "clean"
res = dict(key=KEY, enh=ENH, n_rows=len(rows), n_dev_spk=len(set(spk[dev])), n_test_spk=len(set(spk[test])), n_test_utts=len({r["id"] for r in rows if r["split"] == "test"}), n_dev_utts=len({r["id"] for r in rows if r["split"] == "dev"}))
# --- dev-tuned parameters (pooled over all conditions)
fixm = {w: ("raw" if w == 1 else "enh" if w == 0 else f"fixed_{w}") for w in FIX}
w_dev = min(FIX, key=lambda w: (wer(fixm[w], dev), w)); w_test = min(FIX, key=lambda w: (wer(fixm[w], test), w))
alm = {a: ("oa" if a == 1 else f"oa_a{a}") for a in ALPHA}
a_dev = min(ALPHA, key=lambda a: (wer(alm[a], dev), a)); a_test = min(ALPHA, key=lambda a: (wer(alm[a], test), a))
tau_dev = min(TAUS, key=lambda t: (wer(f"switch_tau{t}", dev), abs(t)))
res["tuned_on_dev"] = dict(w_star=w_dev, alpha_star=a_dev, tau_star=tau_dev, dev_wer_grid={str(w): round(wer(fixm[w], dev), 2) for w in FIX}, dev_wer_alpha={str(a): round(wer(alm[a], dev), 2) for a in ALPHA},
                           dev_wer_tau={str(t): round(wer(f"switch_tau{t}", dev), 2) for t in TAUS})
res["test_oracle"] = dict(w_best=w_test, alpha_best=a_test, note="uses test references: oracle/diagnostic, not a deployable choice")
# soft step rule (no new decodes): start at the dev-selected grid point w*, move ONE grid step toward raw if c_raw-c_enh > t or toward enhanced if < -t (t tuned on dev). Tests whether confidence carries information beyond w*.
STEPT = [0.0, 0.01, 0.02, 0.05, 0.1, 0.2]; gi = FIX.index(w_dev); dC = np.array([r["raw"]["conf"] - r["enh"]["conf"] for r in rows])
for t in STEPT:
    pick = [min(len(FIX) - 1, max(0, gi + (1 if d > t else -1 if d < -t else 0))) for d in dC]
    E[f"step_t{t}"] = np.array([errs(r["ref"], hyp(r, fixm[FIX[k]]))[0] for r, k in zip(rows, pick)], float)
t_step = min(STEPT, key=lambda t: (wer(f"step_t{t}", dev), t)); E["step*"] = E[f"step_t{t_step}"]; res["tuned_on_dev"]["step_tau_star"] = t_step; res["tuned_on_dev"]["dev_wer_step"] = {str(t): round(wer(f"step_t{t}", dev), 2) for t in STEPT}
# condition-aware fixed weight: w chosen on dev PER CONDITION (needs to know the condition at test time; diagnostic upper reference for any detector of the acoustic condition)
wc = {c: min(FIX, key=lambda w: (wer(fixm[w], dev & (cfg == c)), w)) for c in CONDS}; res["tuned_on_dev"]["w_per_condition"] = wc
E["fixed_w_cond"] = np.array([E[fixm[wc[c]]][i] for i, c in enumerate(cfg)])
E["fixed_w*"] = E[fixm[w_dev]]; E["fixed_w_oracle"] = E[fixm[w_test]]; E["oa_alpha*"] = E[alm[a_dev]]; E["oa_alpha_oracle"] = E[alm[a_test]]; E["switch_tau*"] = E[f"switch_tau{tau_dev}"]
# --- bootstrap machinery (test speakers)
us = np.unique(spk[test]); S = len(us); rng = np.random.default_rng(0); B = 10000
C = np.stack([np.bincount(rng.integers(0, S, S), minlength=S) for _ in range(B)]).astype(float)
def agg(mask, ms):
    """per-speaker sums of errors for methods ms and words, restricted to mask & test"""
    Es = np.array([[E[m][mask & test & (spk == u)].sum() for m in ms] for u in us]); Ws = np.array([W[mask & test & (spk == u)].sum() for u in us]); return Es, Ws
def boot_wer(mask, ms):
    Es, Ws = agg(mask, ms); den = C @ Ws; return 100 * (C @ Es) / den[:, None], Es, Ws
def ci(x): return [round(float(v), 2) for v in np.percentile(x, [2.5, 97.5])]
scopes = {"all": np.ones(len(rows), bool), "noisy": noisy, **({"clean": ~noisy} if (~noisy).any() else {}), **{c: cfg == c for c in CONDS if c != "clean"}}
rep = ["raw", "enh", "fixed_w*", "fixed_w_cond", "fixed_w_oracle"] + [f"fixed_{w}" for w in FIX if 0 < w < 1] + ["oa", "oa_alpha*", "oa_alpha_oracle", "oa_a2", "oa_a4", "oa_a8", "oa_a16", "switch", "switch_tau*", "step*", "enh_lm", "fixed_0.5_lm", "oracle_min"]
res["test_wer"] = {}
for sc, mk in scopes.items():
    bw, Es, Ws = boot_wer(mk, rep); res["test_wer"][sc] = {m: dict(wer=round(100 * Es[:, i].sum() / Ws.sum(), 2), ci95=ci(bw[:, i])) for i, m in enumerate(rep)}; res["test_wer"][sc]["n_words"] = int(Ws.sum())
# paired differences (test), CI by speaker bootstrap
PAIRS = [("oa", "fixed_w*"), ("oa_alpha*", "fixed_w*"), ("switch", "fixed_w*"), ("switch_tau*", "fixed_w*"), ("step*", "fixed_w*"), ("fixed_w_cond", "fixed_w*"), ("oa", "fixed_w_cond"), ("oa_alpha*", "fixed_w_cond"), ("oa", "raw"), ("oa", "enh"), ("fixed_w*", "raw"), ("fixed_w*", "enh"), ("enh", "raw"),
         ("oa_alpha*", "oa"), ("oa", "fixed_w_oracle"), ("oa_alpha*", "fixed_w_oracle"), ("fixed_0.5_lm", "fixed_0.5"), ("oracle_min", "fixed_w*")]
res["paired_diff"] = {}
for sc in [x for x in ("all", "noisy", "clean") if x in scopes]:
    for a, b in PAIRS:
        bw, Es, Ws = boot_wer(scopes[sc], [a, b]); d = bw[:, 0] - bw[:, 1]; pt = 100 * (Es[:, 0].sum() - Es[:, 1].sum()) / Ws.sum()
        res["paired_diff"][f"{sc}: {a} - {b}"] = dict(diff_pp=round(pt, 2), ci95=ci(d))
for sc in [c for c in CONDS if c != "clean"]:  # per-condition paired differences (a few key pairs)
    for a, b in (("enh", "raw"), ("fixed_w*", "raw"), ("oa", "raw"), ("oa", "fixed_w*")):
        bw, Es, Ws = boot_wer(scopes[sc], [a, b]); res["paired_diff"][f"{sc}: {a} - {b}"] = dict(diff_pp=round(100 * (Es[:, 0].sum() - Es[:, 1].sum()) / Ws.sum(), 2), ci95=ci(bw[:, 0] - bw[:, 1]))
# --- ranking analysis: AUC of (c_raw - c_enh) for "raw has fewer errors" among non-tied items (ALL data and test only)
cr = np.array([r["raw"]["conf"] for r in rows]); ce = np.array([r["enh"]["conf"] for r in rows]); sc_ = cr - ce
def auc(s, y):
    if y.min() == y.max(): return float("nan")
    rk = rankdata(s); n1 = y.sum(); n0 = len(y) - n1; return float((rk[y == 1].sum() - n1 * (n1 + 1) / 2) / (n1 * n0))
def rank_stats(mask, boot=True):
    nt = mask & (er != ee); y = (er < ee).astype(int); out = dict(n=int(mask.sum()), tie_frac=round(float(1 - nt.sum() / max(mask.sum(), 1)), 3), n_nontied=int(nt.sum()), raw_better=int(y[nt].sum()), enh_better=int(nt.sum() - y[nt].sum()))
    out["auc"] = round(auc(sc_[nt], y[nt]), 3) if nt.sum() > 3 else None
    out["acc_conf_argmax"] = round(float(((sc_[nt] > 0) == (y[nt] == 1)).mean()), 3) if nt.sum() else None
    if boot and nt.sum() > 10:
        idx = {u: np.flatnonzero(nt & (spk == u)) for u in np.unique(spk[mask])}; keys = list(idx); b = []
        r2 = np.random.default_rng(1)
        for _ in range(2000):
            ii = np.concatenate([idx[keys[k]] for k in r2.integers(0, len(keys), len(keys))]); b.append(auc(sc_[ii], y[ii]))
        b = np.array([v for v in b if v == v]); out["auc_ci95"] = ci(b)
    return out
res["ranking"] = {"test_all": rank_stats(test), "test_noisy": rank_stats(test & noisy), "dev_all": rank_stats(dev), **{f"test_{c}": rank_stats(test & (cfg == c), False) for c in CONDS}}
# --- weights
s = np.array([r["weights"]["oa"] for r in rows]); res["S_conf_quantiles_min_q1_med_q3_max"] = [round(float(v), 3) for v in np.percentile(s, [0, 25, 50, 75, 100])]
for a in (2, 4, 8, 16): x = np.array([r["weights"][f"oa_a{a}"] for r in rows]); res[f"S_alpha{a}_quantiles"] = [round(float(v), 3) for v in np.percentile(x, [0, 25, 50, 75, 100])]
res["max_abs_lag"] = int(max(abs(r["lag"]) for r in rows)); res["mean_rms_ratio_by_cond"] = {c: round(float(np.mean([r["rms_ratio"] for r in rows if r["cfg"] == c])), 3) for c in CONDS}
res["dev_wer_by_cond"] = {c: {m: round(wer(m, dev & (cfg == c)), 2) for m in ("raw", "enh", "oa")} for c in CONDS}
(G / f"metrics_{KEY}{SUF}.json").write_text(json.dumps(res, indent=1))
# --- markdown tables
md = [f"### {KEY} + {ENH}: test = {res['n_test_utts']} utts / {res['n_test_spk']} speakers; dev = {res['n_dev_utts']} utts / {res['n_dev_spk']} speakers; tuned on dev: w*={w_dev} (raw weight), alpha*={a_dev}, tau*={tau_dev}; test-oracle w={w_test}, alpha={a_test} (oracle)\n"]
cols = CONDS + ["noisy", "all"]
md.append("| method (TEST WER %, [95% speaker-bootstrap CI]) | " + " | ".join(cols) + " |\n|---|" + "---|" * len(cols))
for m in rep: md.append(f"| {m} | " + " | ".join(f"{res['test_wer'][c][m]['wer']:.2f} [{res['test_wer'][c][m]['ci95'][0]:.1f},{res['test_wer'][c][m]['ci95'][1]:.1f}]" for c in cols) + " |")
md.append("\nPaired differences (pp WER, TEST, 95% speaker-bootstrap CI; negative = first method better)\n\n| scope: A - B | diff | CI |\n|---|---|---|")
for k, v in res["paired_diff"].items(): md.append(f"| {k} | {v['diff_pp']:+.2f} | [{v['ci95'][0]:+.2f}, {v['ci95'][1]:+.2f}] |")
md.append("\nRanking: AUC of (c_raw - c_enh) for 'raw has fewer errors' among non-tied items\n\n| set | n | tie frac | non-tied | raw better | AUC [CI] | acc argmax |\n|---|---|---|---|---|---|---|")
for k, v in res["ranking"].items(): md.append(f"| {k} | {v['n']} | {v['tie_frac']} | {v['n_nontied']} | {v['raw_better']} | {v['auc']} {v.get('auc_ci95', '')} | {v['acc_conf_argmax']} |")
md.append(f"\nS' (Conf-OA raw weight) quantiles min/q1/med/q3/max: {res['S_conf_quantiles_min_q1_med_q3_max']}; alpha=16: {res['S_alpha16_quantiles']}; max |lag| {res['max_abs_lag']}; enh/raw RMS ratio by cond {res['mean_rms_ratio_by_cond']}")
(G / f"tables_{KEY}{SUF}.md").write_text("\n".join(md)); print("\n".join(md))
