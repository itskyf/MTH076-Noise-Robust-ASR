"""Score Track D: WER tables with speaker-clustered paired bootstrap, degradation-recovery fractions, Mel distance vs WER, vocoder round trip.
Usage (repo root): data/envs/D/bin/python experiments/D_cleanmel/score_D.py [--tag main]
Inputs : data/silver/D/manifest.jsonl; data/gold/D/espnet_<tag>.jsonl (kinds raw/mel/voc/featpipe/cvoc), data/gold/D/whisper_<tag>.jsonl (raw/voc/cvoc),
         data/gold/D/mel_metrics_<tag>.jsonl (CleanMel per-utterance log-Mel distances from cm_patch_D.py)
Outputs: data/gold/D/perutt_<tag>.jsonl (one row per utt x backend x path: edits, ref words, wer, mel dist), data/gold/D/metrics_<tag>.json, experiments/D_cleanmel/figures/*.png|pdf
Stats  : corpus-level WER = sum edits / sum ref words; 95% CIs from 10k paired bootstrap resamples of the independent unit (LibriSpeech: speaker (28 test / 12 dev);
         VBD: only 2 speakers -> utterances are resampled; NOT independent speakers, descriptive only). Normaliser = Whisper EnglishTextNormalizer on ref and hyp (as everywhere in the project).
"""
import argparse, json, sys
from collections import defaultdict
from pathlib import Path

import numpy as np

sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for  # noqa: E402
from scipy.stats import rankdata, spearmanr  # noqa: E402

ap = argparse.ArgumentParser(); ap.add_argument("--tag", default="main"); ap.add_argument("--B", type=int, default=10000); ap.add_argument("--rows", default="all", help="all | core (names_core.txt only: the rows ESPnet decoded)"); A = ap.parse_args()
G = Path("data/gold/D"); FIG = Path("experiments/D_cleanmel/figures"); FIG.mkdir(parents=True, exist_ok=True)
man = {r["id"]: r for r in map(json.loads, open("data/silver/D/manifest.jsonl"))}
norm = normalizer_for("en"); rng = np.random.default_rng(0)
NOISY = ["gnoise_snr0", "env_snr10", "env_snr0", "env_snrm5", "reverb_rwcp", "vbd_noisy"]; CLEANS = {"vbd_noisy": "vbd_clean"}
PATHS = {"espnet": ["raw", "mel", "voc", "featpipe", "cvoc"], "whisper": ["raw", "voc", "cvoc"]}

# ---- per-utterance edits
U = {}  # (backend, path, id) -> (edits, nref)
for be in PATHS:
    f = G / f"{'espnet' if be == 'espnet' else 'whisper'}_{A.tag}.jsonl"
    if not f.exists(): continue
    for r in map(json.loads, open(f)):
        ref = norm(man[r["name"]]["ref"]).split()
        for p in PATHS[be]:
            if p in r: U[(be, p, r["name"])] = (edit_distance(ref, norm(r[p]).split()), len(ref))
if A.rows == "core":
    keep = set(open("data/silver/D/names_core.txt").read().split()); U = {k: v for k, v in U.items() if k[2] in keep}
HAVE = {k[2] for k in U}
mel = {r["name"]: r for r in map(json.loads, open(G / f"mel_metrics_{A.tag}.jsonl"))} if (G / f"mel_metrics_{A.tag}.jsonl").exists() else {}


def unit(i):  # independent sampling unit
    return man[i]["speaker"] if man[i]["dataset"].startswith("librispeech") else man[i]["utt"]


def agg(be, p, cond, split):
    ids = sorted(i for i in man if man[i]["condition"] == cond and man[i]["split"] == split and (be, p, i) in U)
    return ids


def arrays(be, p, cond, split, units):
    """per-unit (edits, words) vectors aligned to `units`"""
    e, n = np.zeros(len(units)), np.zeros(len(units)); ix = {u: k for k, u in enumerate(units)}
    for i in agg(be, p, cond, split):
        k = ix[unit(i)]; e[k] += U[(be, p, i)][0]; n[k] += U[(be, p, i)][1]
    return e, n


def units_of(cond, split):
    return sorted({unit(i) for i in man if man[i]["condition"] == cond and man[i]["split"] == split and i in HAVE})


def boot(stat, units, B=A.B):
    """stat(w) with w = resample counts over units -> (point, lo, hi)"""
    k = len(units); w0 = np.ones(k); pt = stat(w0)
    W = rng.multinomial(k, np.ones(k) / k, size=B).astype(float); bs = np.array([stat(w) for w in W])
    return pt, np.nanpercentile(bs, 2.5), np.nanpercentile(bs, 97.5)


out = dict(tag=A.tag, wer={}, diff={}, recovery={}, mel={}, spearman={}, n={})
fmt = lambda t, s=100: f"{s * t[0]:.1f} [{s * t[1]:.1f}, {s * t[2]:.1f}]"
for split in ("test", "dev"):
    for cond in ["clean"] + NOISY + ["vbd_clean"]:
        us = units_of(cond, split)
        if not us: continue
        for be in PATHS:
            for p in PATHS[be]:
                e, n = arrays(be, p, cond, split, us)
                if n.sum() == 0: continue
                out["wer"][f"{split}|{cond}|{be}|{p}"] = dict(zip(("wer", "lo", "hi"), boot(lambda w: (w @ e) / (w @ n), us)), words=int(n.sum()), n_units=len(us))
    # paired differences + recovery of the degradation (relative to the backend's own clean WER on the same source utterances)
    for cond in NOISY:
        us = units_of(cond, split)
        if not us: continue
        cl = CLEANS.get(cond, "clean")
        for be in PATHS:
            if not (agg(be, "raw", cond, split)): continue
            cs = {p: arrays(be, p, cond, split, us) for p in ("raw", "mel", "voc") if p in PATHS[be]}
            ec, nc = arrays(be, "raw", cl, split, units_of(cl, split)) if units_of(cl, split) == us else (None, None)  # same units?
            for a, b in (("mel", "raw"), ("voc", "raw"), ("voc", "mel")):
                if a in cs and b in cs and cs[a][1].sum() and cs[b][1].sum():
                    (ea, na), (eb, nb) = cs[a], cs[b]
                    out["diff"][f"{split}|{cond}|{be}|{a}-{b}"] = dict(zip(("d", "lo", "hi"), boot(lambda w: (w @ ea) / (w @ na) - (w @ eb) / (w @ nb), us)))
            if ec is not None and nc.sum():
                for p in ("mel", "voc"):
                    if p in cs and cs[p][1].sum():
                        er, nr = cs["raw"]; ep, npp = cs[p]
                        def rec(w): D = (w @ er) / (w @ nr) - (w @ ec) / (w @ nc); return ((w @ er) / (w @ nr) - (w @ ep) / (w @ npp)) / D if D > 0 else np.nan
                        def deg(w): return (w @ er) / (w @ nr) - (w @ ec) / (w @ nc)
                        out["recovery"][f"{split}|{cond}|{be}|{p}"] = dict(zip(("frac", "lo", "hi"), boot(rec, us)), degradation=dict(zip(("d", "lo", "hi"), boot(deg, us))))
    # controls on clean rows: effect of each path on clean WER relative to raw clean (paired)
    for cl in ("clean", "vbd_clean"):
        us = units_of(cl, split)
        if not us: continue
        for be in PATHS:
            if not agg(be, "raw", cl, split): continue
            er, nr = arrays(be, "raw", cl, split, us)
            for p in PATHS[be]:
                if p == "raw": continue
                ep, npp = arrays(be, p, cl, split, us)
                if npp.sum() == nr.sum() and npp.sum():
                    out["diff"][f"{split}|{cl}|{be}|{p}-raw"] = dict(zip(("d", "lo", "hi"), boot(lambda w: (w @ ep) / (w @ npp) - (w @ er) / (w @ nr), us)))

# ---- pooled over the four low-SNR/noise LibriSpeech conditions (gnoise 0, env 10/0/-5): paired a-b, speaker bootstrap
for split in ("test", "dev"):
    PC = ["gnoise_snr0", "env_snr10", "env_snr0", "env_snrm5"]; us = units_of(PC[0], split)
    if not us or not all(units_of(c, split) == us for c in PC): continue
    for be in PATHS:
        for a_, b_ in (("mel", "raw"), ("voc", "raw"), ("voc", "mel")):
            if a_ not in PATHS[be] or b_ not in PATHS[be]: continue
            A_ = [arrays(be, a_, c, split, us) for c in PC]; B_ = [arrays(be, b_, c, split, us) for c in PC]
            ea, na = sum(x[0] for x in A_), sum(x[1] for x in A_); eb, nb = sum(x[0] for x in B_), sum(x[1] for x in B_)
            if na.sum() and nb.sum() and na.sum() == nb.sum():
                out["diff"][f"{split}|pooled4noise|{be}|{a_}-{b_}"] = dict(zip(("d", "lo", "hi"), boot(lambda w: (w @ ea) / (w @ na) - (w @ eb) / (w @ nb), us)))

# ---- Mel distances (CleanMel's own target STFT, same gain as input): mean over utterances per condition
for cond in ["clean"] + NOISY:
    rows = [mel[i] for i in mel if i in man and man[i]["condition"] == cond and man[i]["split"] == "test"]
    if rows:
        out["mel"][cond] = {k: float(np.mean([r[k][m] for r in rows])) for k in ("raw", "enh", "voc", "voc_vs_enh") for m in ("l1_cmn",)} | dict(n=len(rows))
        out["mel"][cond] = {f"{k}_l1_cmn": float(np.mean([r[k]["l1_cmn"] for r in rows])) for k in ("raw", "enh", "voc", "voc_vs_enh")} | {f"{k}_l1_abs": float(np.mean([r[k]["l1"] for r in rows])) for k in ("raw", "enh", "voc", "voc_vs_enh")} | dict(n=len(rows), stoi_noisy=float(np.mean([r.get("stoi_noisy", np.nan) for r in rows])), stoi_voc=float(np.mean([r.get("stoi_voc", np.nan) for r in rows])))

# ---- per-utterance rows + Spearman (Mel distance vs WER), clustered bootstrap over units; noisy conditions of the test split pooled
perutt = []
for (be, p, i), (e, n) in U.items():
    r = dict(id=i, backend=be, path=p, condition=man[i]["condition"], split=man[i]["split"], unit=unit(i), edits=e, nref=n, wer=e / max(n, 1))
    m = mel.get(i)
    if m: r.update(mel_l1_cmn={"raw": m["raw"]["l1_cmn"], "mel": m["enh"]["l1_cmn"], "voc": m["voc"]["l1_cmn"]}.get(p), mel_l1_cmn_enh=m["enh"]["l1_cmn"], mel_l1_cmn_raw=m["raw"]["l1_cmn"])
    perutt.append(r)
(G / f"perutt_{A.tag}_{A.rows}.jsonl").write_text("\n".join(json.dumps(r) for r in perutt) + "\n")
for be in PATHS:
    for p in ("raw", "mel", "voc"):
        rs = [r for r in perutt if r["backend"] == be and r["path"] == p and r["split"] == "test" and r["condition"] in NOISY[:5] and r.get("mel_l1_cmn") is not None]
        if len(rs) < 10: continue
        x, y = np.array([r["mel_l1_cmn"] for r in rs]), np.array([r["wer"] for r in rs]); us = sorted({r["unit"] for r in rs}); ui = np.array([us.index(r["unit"]) for r in rs])
        rho = spearmanr(x, y).statistic; bs = []
        for _ in range(2000):
            pick = rng.integers(0, len(us), len(us)); idx = np.concatenate([np.where(ui == k)[0] for k in pick]); bs.append(spearmanr(x[idx], y[idx]).statistic)
        ranks = {}  # within-condition rho: Spearman after pooling per-condition ranks (removes the shared severity effect)
        xr, yr = np.zeros(len(rs)), np.zeros(len(rs)); cc = np.array([r["condition"] for r in rs])
        for c in set(cc): m_ = cc == c; xr[m_], yr[m_] = rankdata(x[m_]) / m_.sum(), rankdata(y[m_]) / m_.sum()
        rho_w = spearmanr(xr, yr).statistic; bsw = []
        for _ in range(2000):
            pick = rng.integers(0, len(us), len(us)); idx = np.concatenate([np.where(ui == k)[0] for k in pick]); bsw.append(spearmanr(xr[idx], yr[idx]).statistic)
        out["spearman"][f"{be}|{p}|within_condition"] = dict(rho=float(rho_w), lo=float(np.nanpercentile(bsw, 2.5)), hi=float(np.nanpercentile(bsw, 97.5)), n_utt=len(rs), n_units=len(us))
        out["spearman"][f"{be}|{p}"] = dict(rho=float(rho), lo=float(np.nanpercentile(bs, 2.5)), hi=float(np.nanpercentile(bs, 97.5)), n_utt=len(rs), n_units=len(us),
                                            note="x = log-Mel L1 (per-bin mean-removed) of the input of this path vs clean-reference Mel; test split, noisy LibriSpeech conditions pooled")

json.dump(out, open(G / f"metrics_{A.tag}_{A.rows}.json", "w"), indent=1, default=float)

# ---- printable tables
print("== WER % [95% CI], test split (corpus, speaker-clustered bootstrap) ==")
for cond in ["clean"] + NOISY + ["vbd_clean"]:
    cells = []
    for be in PATHS:
        for p in PATHS[be]:
            w = out["wer"].get(f"test|{cond}|{be}|{p}")
            if w: cells.append(f"{be[:3]}-{p} {fmt((w['wer'], w['lo'], w['hi']))}")
    if cells: print(f"{cond:12s} | " + " | ".join(cells))
print("== paired differences (percentage points, a-b), test ==")
for k, v in out["diff"].items():
    if k.startswith("test"): print(k, fmt((v['d'], v['lo'], v['hi'])))
print("== fraction of noise-induced degradation recovered (test) ==")
for k, v in out["recovery"].items():
    if k.startswith("test"): print(k, ("" if v["degradation"]["lo"] > 0 else "[degradation CI includes 0: fraction unreliable] "), f"{v['frac']:.2f} [{v['lo']:.2f}, {v['hi']:.2f}]  degradation(raw noisy - raw clean) pp {fmt((v['degradation']['d'], v['degradation']['lo'], v['degradation']['hi']))}")
print("== Mel distances ==", json.dumps(out["mel"], indent=0)); print("== Spearman ==", json.dumps(out["spearman"], indent=0))

# ---- figures
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
conds = [c for c in ["clean"] + NOISY if f"test|{c}|espnet|raw" in out["wer"]]
fig, axs = plt.subplots(1, 2, figsize=(13, 4))
for ax, be, ps in ((axs[0], "espnet", ["raw", "mel", "voc"]), (axs[1], "whisper", ["raw", "voc"])):
    for k, p in enumerate(ps):
        xs = np.arange(len(conds)) + (k - (len(ps) - 1) / 2) * 0.25
        ws = [out["wer"].get(f"test|{c}|{be}|{p}") for c in conds]
        y = [100 * w["wer"] if w else np.nan for w in ws]; lo = [100 * (w["wer"] - w["lo"]) if w else 0 for w in ws]; hi = [100 * (w["hi"] - w["wer"]) if w else 0 for w in ws]
        ax.bar(xs, y, 0.25, yerr=[lo, hi], label={"raw": "raw audio", "mel": "CleanMel Mel (direct)", "voc": "CleanMel + Vocos wav"}[p], capsize=2)
    ax.set_xticks(range(len(conds))); ax.set_xticklabels(conds, rotation=30, ha="right"); ax.set_ylabel("WER %"); ax.set_title({"espnet": "ESPnet REVERB Transformer (+LM)", "whisper": "Whisper-large-v3"}[be]); ax.legend(fontsize=8)
fig.tight_layout(); fig.savefig(FIG / f"wer_by_condition_{A.rows}.png", dpi=150); fig.savefig(FIG / f"wer_by_condition_{A.rows}.pdf"); plt.close(fig)
fig, ax = plt.subplots(figsize=(6.5, 4)); ks = [c for c in NOISY[:5] if c in out["mel"]]
for k, (key, lab) in enumerate((("raw_l1_cmn", "noisy Mel"), ("enh_l1_cmn", "CleanMel Mel"), ("voc_l1_cmn", "Mel of Vocos(CleanMel)"))):
    ax.bar(np.arange(len(ks)) + (k - 1) * 0.27, [out["mel"][c][key] for c in ks], 0.27, label=lab)
ax.set_xticks(range(len(ks))); ax.set_xticklabels(ks, rotation=30, ha="right"); ax.set_ylabel("log-Mel L1 to clean (mean-removed)"); ax.legend(fontsize=8); fig.tight_layout()
fig.savefig(FIG / "mel_distance.png", dpi=150); fig.savefig(FIG / "mel_distance.pdf"); plt.close(fig)
fig, axs = plt.subplots(1, 3, figsize=(13, 3.8), sharey=True)
for ax, p in zip(axs, ("raw", "mel", "voc")):
    rs = [r for r in perutt if r["backend"] == "espnet" and r["path"] == p and r["split"] == "test" and r["condition"] in NOISY[:5] and r.get("mel_l1_cmn") is not None]
    if rs: ax.scatter([r["mel_l1_cmn"] for r in rs], [100 * r["wer"] for r in rs], s=8, alpha=.5)
    s = out["spearman"].get(f"espnet|{p}"); ax.set_title(f"REVERB ASR, input = {p}" + (f"  rho={s['rho']:.2f}" if s else "")); ax.set_xlabel("log-Mel L1 to clean (mean-removed)")
axs[0].set_ylabel("utterance WER %"); fig.tight_layout(); fig.savefig(FIG / f"mel_distance_vs_wer_{A.rows}.png", dpi=150); fig.savefig(FIG / f"mel_distance_vs_wer_{A.rows}.pdf"); plt.close(fig)
