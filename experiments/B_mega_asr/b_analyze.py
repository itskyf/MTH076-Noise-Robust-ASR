"""Track B analysis (CPU, env data/envs/B).  Usage (repo root):  python experiments/B_mega_asr/b_analyze.py [--gold data/gold/B] [--items data/silver/B/items.jsonl]
Inputs : data/gold/B/{base,lora,router}.jsonl  (separate fixed-branch passes, see b_pass.py).
Outputs: data/gold/B/per_item.jsonl, data/gold/B/metrics.json, data/gold/B/tables.md, experiments/B_mega_asr/figures/*.{png,pdf}
Definitions: WER (en/vi, Whisper normalisers as in spikes/asr.py) / CER (zh: NFKC, punctuation+space removed); corpus-level = sum(edits)/sum(ref units).
 offline-routed(tau) = LoRA text if p(degraded) >= tau else base text (router decisions applied to cached fixed branches; no weight switching).
 oracle-route = per-item min(base, LoRA) errors (uses references; diagnostic only).
 Paired bootstrap: 10k resamples of CLUSTERS (speaker for LibriSpeech, source sentence for FLEURS (no speaker id), base utterance id for VitW), corpus-level difference in percentage points.
 Ties: items where LoRA and base have equal error counts.  AUROC variants for 'LoRA helps' vs 'LoRA hurts': (a) non-tied only, (b) ties as half positive/half negative, (c) helps vs not-helps (ties with hurts).
Policies: thresholds chosen on DEV items only (minimise dev pooled error), then reported once on TEST items.
"""
import argparse, collections, json, sys, unicodedata
from pathlib import Path

import numpy as np

sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for

ap = argparse.ArgumentParser(); ap.add_argument("--gold", default="data/gold/B"); ap.add_argument("--items", default="data/silver/B/items.jsonl"); ap.add_argument("--B", type=int, default=10000)
a = ap.parse_args(); G = Path(a.gold); FIG = Path("experiments/B_mega_asr/figures"); FIG.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(0)
load = lambda f: {r["id"]: r for g in (f, f.replace(".jsonl", "2.jsonl")) if (G / g).exists() for r in map(json.loads, open(G / g))}  # X.jsonl + X2.jsonl (second VitW batch)
items = {r["id"]: r for r in map(json.loads, open(a.items))}
base, lora, router = load("base.jsonl"), load("lora.jsonl"), load("router.jsonl")
norm = {"en": normalizer_for("en"), "vi": normalizer_for("vi")}
def toks(s, lang):
    if lang == "zh": s = unicodedata.normalize("NFKC", s); return [c for c in s if not (unicodedata.category(c).startswith(("P", "Z", "S")) or c.isspace())]
    return norm[lang](s).split()
rows = []
for i, it in items.items():
    if i in base and i in lora and i in router:
        ref = toks(it["ref"], it["lang"]); eb = edit_distance(ref, toks(base[i]["text"], it["lang"])); el = edit_distance(ref, toks(lora[i]["text"], it["lang"]))
        rows.append(dict(id=i, lang=it["lang"], set=it["set"], cond=it["condition"], origin=it.get("origin", "synthetic-ctrl"), cluster=it["cluster"], split=it["split"], n=len(ref), eb=eb, el=el,
                         p=router[i]["p_degraded"], base=base[i]["text"], lora=lora[i]["text"], ref=it["ref"], subset=it.get("subset", ""), dur=it.get("dur_s")))
print("items with all three passes:", len(rows), "of", len(items))
(G / "per_item.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n")
out = {}; md = []

def sums(rs, f):  # per-cluster (errors, n)
    d = collections.defaultdict(lambda: [0, 0])
    for r in rs: d[r["cluster"]][0] += f(r); d[r["cluster"]][1] += r["n"]
    return np.array(list(d.values()), float)
def rate(rs, f): s = sums(rs, f).sum(0); return 100 * s[0] / max(s[1], 1)
def boot_diff(rs, fa, fb, B=a.B):  # corpus-level (fa - fb) in points, resampling clusters; returns (point, lo, hi, n_clusters)
    ca, cb = sums(rs, fa), sums(rs, fb); n = len(ca)
    if n < 2: return (100 * (ca[:, 0].sum() - cb[:, 0].sum()) / max(ca[:, 1].sum(), 1), np.nan, np.nan, n)
    idx = rng.integers(0, n, (B, n)); num = ca[idx, 0].sum(1) - cb[idx, 0].sum(1); den = ca[idx, 1].sum(1)
    d = 100 * num / np.maximum(den, 1); return (100 * (ca[:, 0].sum() - cb[:, 0].sum()) / max(ca[:, 1].sum(), 1), *np.percentile(d, [2.5, 97.5]), n)
fmt = lambda t: "%.1f [%.1f, %.1f]" % t[:3] if not np.isnan(t[1]) else "%.1f [n/a, %d clusters]" % (t[0], t[3])
FB, FL = (lambda r: r["eb"]), (lambda r: r["el"])
FR = lambda tau: (lambda r: r["el"] if r["p"] >= tau else r["eb"])
FO = lambda r: min(r["eb"], r["el"])

def auroc(pos, neg, wpos=None, wneg=None):  # Mann-Whitney AUC with optional weights (p scores)
    pos, neg = np.asarray(pos), np.asarray(neg); wp = np.ones(len(pos)) if wpos is None else np.asarray(wpos); wn = np.ones(len(neg)) if wneg is None else np.asarray(wneg)
    if len(pos) == 0 or len(neg) == 0: return np.nan
    gt = (pos[:, None] > neg[None]) + 0.5 * (pos[:, None] == neg[None]); return float((gt * wp[:, None] * wn[None]).sum() / (wp.sum() * wn.sum()))
def aucs(rs):
    p = np.array([r["p"] for r in rs]); d = np.array([r["eb"] - r["el"] for r in rs])  # d>0: LoRA helps
    h, w, t = p[d > 0], p[d < 0], p[d == 0]
    v = dict(n=len(rs), n_help=len(h), n_hurt=len(w), n_tie=len(t), tie_frac=len(t) / max(len(rs), 1), auc_nontied=auroc(h, w))
    pa = np.concatenate([h, t, w, t]); sw = np.concatenate([np.ones(len(h)), np.full(len(t), .5), np.zeros(len(w)), np.full(len(t), .5)])  # ties split half/half
    v["auc_ties_half"] = auroc(pa[sw > 0], pa[sw < 1], sw[sw > 0], 1 - sw[sw < 1]) if len(rs) else np.nan
    v["auc_help_vs_rest"] = auroc(h, np.concatenate([w, t]))
    return v
def auc_ci(rs, B=2000):  # cluster bootstrap for the non-tied AUROC
    cl = collections.defaultdict(list)
    for r in rs: cl[r["cluster"]].append(r)
    keys = list(cl); vals = []
    for _ in range(B):
        s = [r for k in rng.integers(0, len(keys), len(keys)) for r in cl[keys[k]]]; v = aucs(s)["auc_nontied"]
        if not np.isnan(v): vals.append(v)
    return (float(np.percentile(vals, 2.5)), float(np.percentile(vals, 97.5))) if len(vals) > 50 else (np.nan, np.nan)

# ------------------------------------------------ Table 1: fixed branches, offline routed, oracle, per language x group
def groups(r):
    if r["set"] == "ctrl": return (r["lang"], "ctrl", r["cond"])
    return (r["lang"], "vitw-" + r["origin"], "all")
tab = collections.defaultdict(list)
for r in rows:
    tab[groups(r)].append(r)
    if r["set"] == "ctrl": tab[(r["lang"], "ctrl", "ALL")].append(r)
order = lambda k: (k[0], k[1], ["clean", "snr20", "snr10", "snr5", "snr0", "snr-5", "reverb", "recording", "compound", "all", "ALL"].index(k[2]))
md.append("## Table 1. Fixed branches vs offline-routed (tau=0.5) vs oracle; corpus WER/CER %, paired cluster-bootstrap 95% CI of differences (points)\n")
md.append("| lang | set | condition | n items | clusters | base | LoRA-always | offline-routed(0.5) | oracle (diag.) | routed->LoRA | mean p | LoRA-base (learned effect) | routed-LoRA (routing effect) | routed-base |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
T1 = {}
for k in sorted(tab, key=order):
    rs = tab[k]; fr = FR(0.5); n_l = sum(r["p"] >= .5 for r in rs)
    dl, dr, drb = boot_diff(rs, FL, FB), boot_diff(rs, fr, FL), boot_diff(rs, fr, FB)
    T1["|".join(k)] = dict(n=len(rs), clusters=len({r["cluster"] for r in rs}), base=rate(rs, FB), lora=rate(rs, FL), routed=rate(rs, fr), oracle=rate(rs, FO), to_lora=n_l, mean_p=float(np.mean([r["p"] for r in rs])), d_lora_base=dl, d_routed_lora=dr, d_routed_base=drb)
    md.append(f"| {k[0]} | {k[1]} | {k[2]} | {len(rs)} | {len({r['cluster'] for r in rs})} | {rate(rs, FB):.1f} | {rate(rs, FL):.1f} | {rate(rs, fr):.1f} | {rate(rs, FO):.1f} | {n_l}/{len(rs)} | {np.mean([r['p'] for r in rs]):.2f} | {fmt(dl)} | {fmt(dr)} | {fmt(drb)} |")
out["table1"] = T1

# ------------------------------------------------ Table 1b: robustness to repetition loops (one looping item can dominate a corpus WER)
md.append("\n## Table 1b. Repetition/insertion loops: per-item error capped at the reference length, and loop counts (hyp units > 3x ref + 5)\n")
md.append("| lang | set | n | base WER | LoRA WER | base capped | LoRA capped | LoRA-base capped [95% CI] | loops base | loops LoRA |\n|---|---|---|---|---|---|---|---|---|---|")
FBc, FLc = (lambda r: min(r["eb"], r["n"])), (lambda r: min(r["el"], r["n"]))
nloop = lambda rs, k: sum(len(toks(r[k], r["lang"])) > 3 * r["n"] + 5 for r in rs)
T1b = {}
for lang in ("en", "vi", "zh"):
    for nm, sel in (("ctrl non-compound", lambda r: r["set"] == "ctrl" and r["cond"] != "compound"), ("ctrl compound", lambda r: r["set"] == "ctrl" and r["cond"] == "compound"), ("vitw", lambda r: r["set"] == "vitw")):
        rs = [r for r in rows if r["lang"] == lang and sel(r)]
        if not rs: continue
        T1b[f"{lang}|{nm}"] = dict(base=rate(rs, FB), lora=rate(rs, FL), base_c=rate(rs, FBc), lora_c=rate(rs, FLc), loops_base=nloop(rs, "base"), loops_lora=nloop(rs, "lora"))
        md.append(f"| {lang} | {nm} | {len(rs)} | {rate(rs, FB):.1f} | {rate(rs, FL):.1f} | {rate(rs, FBc):.1f} | {rate(rs, FLc):.1f} | {fmt(boot_diff(rs, FLc, FBc))} | {nloop(rs, 'base')} | {nloop(rs, 'lora')} |")
out["table1b"] = T1b
# representative failure cases (largest |delta| per language, both directions) for RESULTS.md
ex = []
for lang in ("en", "vi", "zh"):
    rs = sorted([r for r in rows if r["lang"] == lang and r["set"] != "x"], key=lambda r: r["eb"] / max(r["n"], 1) - r["el"] / max(r["n"], 1))
    for r in rs[:3] + rs[-3:]: ex.append({k: r[k] for k in ("id", "lang", "cond", "p", "ref", "base", "lora", "eb", "el", "n")})
(G / "examples.json").write_text(json.dumps(ex, ensure_ascii=False, indent=1))
# ------------------------------------------------ Table 2: does p(degraded) predict LoRA benefit?  per language
md.append("\n## Table 2. AUROC of p(degraded) for 'LoRA strictly better than base' (help) vs 'strictly worse' (hurt); ties = equal error count\n")
md.append("| lang | subset | n | help | hurt | tie | tie frac | AUROC non-tied [95% cluster CI] | AUROC ties-half | AUROC help vs rest | Spearman(p, base-LoRA) |\n|---|---|---|---|---|---|---|---|---|---|---|")
T2 = {}
def spearman(x, y):
    from scipy.stats import spearmanr
    return float(spearmanr(x, y)[0]) if len(x) > 3 and np.std(y) > 0 else np.nan
for lang in ("en", "vi", "zh"):
    for nm, rs in ((("all", [r for r in rows if r["lang"] == lang])), ("ctrl non-clean", [r for r in rows if r["lang"] == lang and r["set"] == "ctrl" and r["cond"] != "clean"]), ("vitw", [r for r in rows if r["lang"] == lang and r["set"] == "vitw"])):
        if len(rs) < 5: continue
        v = aucs(rs); ci = auc_ci(rs); v["ci"] = ci; v["spearman"] = spearman([r["p"] for r in rs], [r["eb"] - r["el"] for r in rs]); T2[f"{lang}|{nm}"] = v
        md.append(f"| {lang} | {nm} | {v['n']} | {v['n_help']} | {v['n_hurt']} | {v['n_tie']} | {v['tie_frac']:.2f} | {v['auc_nontied']:.2f} [{ci[0]:.2f}, {ci[1]:.2f}] | {v['auc_ties_half']:.2f} | {v['auc_help_vs_rest']:.2f} | {v['spearman']:.2f} |")
out["table2"] = T2

# ------------------------------------------------ Table 5: output-format artefact? references containing digits (the LoRA spells numbers out)
import re as _re
for r in rows: r["digit"] = bool(_re.search(r"\d", r["ref"]))
md.append("\n## Table 5. Digit-containing references (LoRA tends to write numbers as words) vs digit-free references; LoRA - base in points [95% cluster CI]; compound excluded\n")
md.append("| lang | refs | n items | clusters | base | LoRA | LoRA-base | LoRA worse / better / tie (items) |\n|---|---|---|---|---|---|---|---|")
T5 = {}
for lang in ("en", "vi", "zh"):
    for flag in (True, False):
        rs = [r for r in rows if r["lang"] == lang and r["digit"] == flag and r["cond"] != "compound"]
        if len(rs) < 3: continue
        T5[f"{lang}|{flag}"] = dict(n=len(rs), base=rate(rs, FB), lora=rate(rs, FL), d=boot_diff(rs, FL, FB))
        md.append(f"| {lang} | {'with digits' if flag else 'digit-free'} | {len(rs)} | {len({r['cluster'] for r in rs})} | {rate(rs, FB):.1f} | {rate(rs, FL):.1f} | {fmt(boot_diff(rs, FL, FB))} | {sum(r['el']>r['eb'] for r in rs)} / {sum(r['el']<r['eb'] for r in rs)} / {sum(r['el']==r['eb'] for r in rs)} |")
vd = [r for r in rows if r["lang"] == "vi" and not r["digit"] and r["cond"] != "compound"]
md.append("\nvi digit-free, non-compound, per condition (LoRA-base, points): " + "; ".join(f"{c} {boot_diff([r for r in vd if r['cond']==c], FL, FB)[0]:+.1f}" for c in ["clean", "snr20", "snr10", "snr5", "snr0", "snr-5", "reverb", "recording"]))
v = aucs([r for r in vd if r["cond"] != "clean"]); md.append(f"vi digit-free non-clean ctrl: AUROC non-tied {v['auc_nontied']:.2f}, ties-half {v['auc_ties_half']:.2f}, tie frac {v['tie_frac']:.2f}, help/hurt/tie {v['n_help']}/{v['n_hurt']}/{v['n_tie']}")
out["table5"] = T5
# ------------------------------------------------ Table 4: does the router detect acoustic degradation (its own task), per language?
md.append("\n## Table 4. Router as a degradation detector on the ctrl sets: AUROC of p(degraded) separating each condition from the clean version of the same utterances; fraction flagged (p >= 0.5)\n")
md.append("| lang | " + " | ".join(c for c in CONDS_) + " |\n|---|" + "---|" * len(CONDS_)) if (CONDS_ := ["clean", "snr20", "snr10", "snr5", "snr0", "snr-5", "reverb", "recording", "compound"]) else None
T4 = {}
for lang in ("en", "vi"):
    cl = [r["p"] for r in rows if r["lang"] == lang and r["set"] == "ctrl" and r["cond"] == "clean"]; cells = []
    for c in CONDS_:
        pc = [r["p"] for r in rows if r["lang"] == lang and r["set"] == "ctrl" and r["cond"] == c]
        T4[f"{lang}|{c}"] = dict(auc_vs_clean=auroc(pc, cl) if c != "clean" else None, flagged=float(np.mean(np.array(pc) >= .5)))
        cells.append(("%.2f / " % T4[f"{lang}|{c}"]["auc_vs_clean"] if c != "clean" else "- / ") + "%.2f" % T4[f"{lang}|{c}"]["flagged"])
    md.append(f"| {lang} | " + " | ".join(cells) + " |")
md.append("\n(cell = AUROC vs clean / fraction flagged)")
out["table4"] = T4
# ------------------------------------------------ Policies: tune on dev, evaluate once on test
rows_c = [dict(r, eb=min(r["eb"], r["n"]), el=min(r["el"], r["n"])) for r in rows]
for LBL, RW in (("", rows), ("b (per-item error capped at ref length)", rows_c)):
    md.append("\n## Table 3" + LBL + ". Routing policies: parameters chosen on DEV, evaluated once on TEST (corpus WER/CER %, per language; test only). 'lang-gated' = LoRA only if lang in {en,zh} AND p>=tau (language label known = oracle LID)\n")
    dev, test = [r for r in RW if r["split"] == "dev"], [r for r in RW if r["split"] == "test"]
    TAUS = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9]
    def pooled(rs, f): return float(np.mean([rate([r for r in rs if r["lang"] == l], f) for l in ("en", "vi", "zh") if any(r["lang"] == l for r in rs)]))  # macro over languages present
    gate = lambda tau: (lambda r: r["el"] if (r["p"] >= tau and r["lang"] in ("en", "zh")) else r["eb"])
    sweep = {"router": {t: pooled(dev, FR(t)) for t in TAUS}, "lang-gated": {t: pooled(dev, gate(t)) for t in TAUS}}
    best = {k: min(v, key=v.get) for k, v in sweep.items()}
    pols = [("always-base", FB), ("always-LoRA", FL), ("router tau=0.5 (paper default)", FR(.5)), (f"router tau={best['router']} (dev-tuned)", FR(best["router"])), (f"lang-gated tau={best['lang-gated']} (dev-tuned)", gate(best["lang-gated"])), ("oracle per-item (diag., uses refs)", FO)]
    langs = [l for l in ("en", "vi", "zh") if any(r["lang"] == l for r in test)]
    md.append("| policy | " + " | ".join(f"{l} (n={sum(r['lang']==l for r in test)})" for l in langs) + " | macro |\n|---|" + "---|" * (len(langs) + 1))
    T3 = {}
    for nm, f in pols:
        v = [rate([r for r in test if r["lang"] == l], f) for l in langs]; T3[nm] = v; md.append(f"| {nm} | " + " | ".join(f"{x:.1f}" for x in v) + f" | {np.mean(v):.1f} |")
    md.append("\nDev threshold sweep (macro error on DEV): " + "; ".join(f"{k}: " + ", ".join(f"{t}:{x:.2f}" for t, x in v.items()) for k, v in sweep.items()))
    bf = [min(T3["always-base"][i], T3["always-LoRA"][i]) for i in range(len(langs))]
    for nm in T3:
        if nm.startswith(("router", "lang-gated")): md.append(f"- {nm}: beats both fixed branches on every test language? " + str(all(T3[nm][i] < bf[i] - 1e-9 for i in range(len(langs)))) + "; per language vs best fixed: " + ", ".join(f"{l} {T3[nm][i]-bf[i]:+.1f}" for i, l in enumerate(langs)))
    gsel = gate(best["lang-gated"]); rsel = FR(best["router"])
    md.append("- paired cluster-bootstrap on TEST (points, 95% CI): " + "; ".join(f"{l}: lang-gated-base {fmt(boot_diff([r for r in test if r['lang']==l], gsel, FB))}, lang-gated-LoRA {fmt(boot_diff([r for r in test if r['lang']==l], gsel, FL))}, router-base {fmt(boot_diff([r for r in test if r['lang']==l], rsel, FB))}, router-LoRA {fmt(boot_diff([r for r in test if r['lang']==l], rsel, FL))}" for l in langs))
    md.append(f"- headroom (best fixed -> oracle, test, diag.): " + ", ".join(f"{l} {bf[i]:.1f} -> {T3['oracle per-item (diag., uses refs)'][i]:.1f}" for i, l in enumerate(langs)))
    out["table3" + LBL[:3].strip()] = dict(test=T3, dev_sweep=sweep, best=best)
    # test-oracle-threshold (label: test-oracle, not a result)
    md.append("\nTest-oracle tau (diag.; tau chosen on TEST): " + ", ".join(f"{l}: best tau {min(TAUS, key=lambda t: rate([r for r in test if r['lang']==l], FR(t)))}" for l in langs))

Path("data/gold/B/tables.md").write_text("\n".join(md) + "\n"); json.dump(out, open(G / "metrics.json", "w"), indent=1, default=float)

# ------------------------------------------------ Figures
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
C = {"en": "#1f77b4", "vi": "#d62728", "zh": "#2ca02c"}
def save(fig, n): fig.tight_layout(); [fig.savefig(FIG / f"{n}.{e}", dpi=160) for e in ("png", "pdf")]; plt.close(fig)
# F1: p(degraded) vs SNR, per language (ctrl)
conds = ["clean", "snr20", "snr10", "snr5", "snr0", "snr-5"]; xs = [40, 20, 10, 5, 0, -5]
fig, ax = plt.subplots(1, 2, figsize=(10, 3.8))
for lang in ("en", "vi"):
    m = []; lo = []; hi = []
    for c in conds:
        rs = [r for r in rows if r["lang"] == lang and r["set"] == "ctrl" and r["cond"] == c]
        if not rs: m.append(np.nan); lo.append(np.nan); hi.append(np.nan); continue
        cl = collections.defaultdict(list)
        for r in rs: cl[r["cluster"]].append(r["p"])
        pm = [np.mean(v) for v in cl.values()]; bs = [np.mean(rng.choice(pm, len(pm))) for _ in range(1000)]; m.append(np.mean([r["p"] for r in rs])); lo.append(np.percentile(bs, 2.5)); hi.append(np.percentile(bs, 97.5))
    ax[0].errorbar(xs, m, yerr=[np.array(m) - lo, np.array(hi) - m], marker="o", color=C[lang], label=lang, capsize=2)
ax[0].set_xlabel("additive SNR (dB; 40 = clean)"); ax[0].set_ylabel("mean p(degraded)"); ax[0].invert_xaxis(); ax[0].axhline(.5, ls=":", c="gray"); ax[0].legend(); ax[0].set_title("Router output vs SNR (ctrl sets)")
for lang in ("en", "vi"):
    d = []
    for c in conds:
        rs = [r for r in rows if r["lang"] == lang and r["set"] == "ctrl" and r["cond"] == c]; d.append(boot_diff(rs, FL, FB)[0] if rs else np.nan)
    ax[1].plot(xs, d, marker="o", color=C[lang], label=lang)
ax[1].axhline(0, c="gray"); ax[1].invert_xaxis(); ax[1].set_xlabel("additive SNR (dB; 40 = clean)"); ax[1].set_ylabel("WER(LoRA) - WER(base), points"); ax[1].legend(); ax[1].set_title("Learned-robustness effect vs SNR (ctrl)")
save(fig, "F1_router_and_effect_vs_snr")
# F2: per-item scatter p vs delta errors (jittered), per language; binned mean
fig, ax = plt.subplots(1, 3, figsize=(13, 3.8), sharey=True)
for k, lang in enumerate(("en", "vi", "zh")):
    rs = [r for r in rows if r["lang"] == lang]
    if not rs: continue
    p = np.array([r["p"] for r in rs]); d = np.clip(np.array([r["eb"] - r["el"] for r in rs]), -10, 10) + rng.uniform(-.15, .15, len(rs))
    ax[k].scatter(p, d, s=9, alpha=.45, color=C[lang]); edges = np.linspace(0, 1, 6)
    for lo_, hi_ in zip(edges[:-1], edges[1:]):
        s = [np.clip(r["eb"] - r["el"], -10, 10) for r in rs if lo_ <= r["p"] < hi_ + (hi_ == 1)]
        if s: ax[k].plot([lo_, hi_], [np.mean(s)] * 2, c="k", lw=2)
    ax[k].axhline(0, c="gray", lw=.8); ax[k].set_title(f"{lang} (n={len(rs)})"); ax[k].set_xlabel("p(degraded)")
ax[0].set_ylabel("errors(base) - errors(LoRA), clipped at +-10\n(>0: LoRA helps); bars = bin means"); save(fig, "F2_p_vs_benefit")
# F3: policy table bars (test)
fig, ax = plt.subplots(figsize=(8, 3.8)); w = .8 / len(pols)
for j, (nm, _) in enumerate(pols): ax.bar(np.arange(len(langs)) + j * w, T3[nm], w, label=nm)
ax.set_xticks(np.arange(len(langs)) + .4 - w / 2); ax.set_xticklabels(langs); ax.set_ylabel("WER/CER % (test, per-item error capped at ref length)"); ax.legend(fontsize=6); save(fig, "F3_policies_test")
print("\n".join(md))
