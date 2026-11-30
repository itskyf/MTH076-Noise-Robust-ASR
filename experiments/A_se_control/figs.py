"""Figures (PNG+PDF) into experiments/A_se_control/figures/.
fig1_tradeoff: top row WER vs raw-weight w (decoded grid 0,0.25,0.5,0.75,1; ALL 160 utts, 95% speaker-bootstrap band) for Whisper-large-v3 and wav2vec2; bottom row median residual-noise N(w) and artifact A(w) energy (dB rel. target) from OPD (linear in w), per severity.
fig2_condition: TEST WER per condition for raw / enh / dev-selected fixed w* / Conf-OA / alpha*-Conf-OA (per recognizer).
fig3_weights: distribution of the Conf-OA weight S' and alpha-sharpened weights per recognizer.
Usage: python experiments/A_se_control/figs.py [ENH]"""
import json, sys
from pathlib import Path

import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import errs  # noqa: E402

ENH = sys.argv[1] if len(sys.argv) > 1 else "MossFormerGAN_SE_16K"; G = Path("data/gold/A"); F = Path("experiments/A_se_control/figures"); F.mkdir(exist_ok=True)
NAMES = {"lv3": "Whisper-large-v3", "w2v": "wav2vec2-large-960h", "small": "Whisper-small"}; COL = {"lv3": "#1f77b4", "w2v": "#d62728", "small": "#2ca02c"}
dec = {k: [json.loads(l) for l in open(G / f"dec_{k}_{ENH}.jsonl")] for k in NAMES if (G / f"dec_{k}_{ENH}.jsonl").exists()}
for k in dec:  # merge the finer fixed-w grid when available (decode_extra.py)
    ex = G / f"extra_{k}_{ENH}.jsonl"
    if ex.exists():
        e = {(r["cfg"], r["id"]): r for r in map(json.loads, open(ex))}
        for r in dec[k]: r.update({a: b for a, b in e.get((r["cfg"], r["id"]), {}).items() if a.startswith("fixed_")})
WGRID = [0.0, 0.25, 0.5, 0.75, 1.0]; mk = lambda w: "enh" if w == 0 else "raw" if w == 1 else f"fixed_{w}"
get = lambda r, m: r[m]["text"]


def wer_curve(rows, nb=1000):
    WGRID = [w for w in (0.0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.75, 1.0) if all(mk(w) in r or mk(w) in ("raw", "enh") for r in rows)]
    spk = np.array([r["speaker"] for r in rows]); us = np.unique(spk); idx = [np.flatnonzero(spk == u) for u in us]
    E = np.array([[errs(r["ref"], get(r, mk(w)))[0] for w in WGRID] for r in rows], float); Wd = np.array([errs(r["ref"], r["raw"]["text"])[1] for r in rows], float)
    Es = np.array([E[i].sum(0) for i in idx]); Ws = np.array([Wd[i].sum() for i in idx]); rg = np.random.default_rng(0)
    C = np.stack([np.bincount(rg.integers(0, len(us), len(us)), minlength=len(us)) for _ in range(nb)]).astype(float)
    b = 100 * (C @ Es) / (C @ Ws)[:, None]; return WGRID, 100 * Es.sum(0) / Ws.sum(), np.percentile(b, 2.5, 0), np.percentile(b, 97.5, 0)


curves = json.load(open(G / f"opd_stats_{ENH}.json"))["curves"] if (G / f"opd_stats_{ENH}.json").exists() else None
fig, ax = plt.subplots(2, 2, figsize=(9, 6.5), sharex=True)
for j, (sev, title) in enumerate((("4", "0 dB SNR (sev 4)"), ("3", "10 dB SNR (sev 3)"))):
    for k, rows in dec.items():
        sub = [r for r in rows if r["cfg"].endswith("." + sev)]
        if len(sub) < 20: continue
        wg, m, lo, hi = wer_curve(sub); ax[0, j].plot(wg, m, "-o", color=COL[k], label=NAMES[k]); ax[0, j].fill_between(wg, lo, hi, color=COL[k], alpha=0.15)
    ax[0, j].set_title(title); ax[0, j].set_ylabel("WER % (3 noises pooled)"); ax[0, j].legend(fontsize=8)
    if curves:
        c = curves["0 dB" if sev == "4" else "10 dB"]; ax[1, j].plot(c["w"], c["N_med"], color="k", label="residual noise  10log(e_noise/e_target)"); ax[1, j].plot(c["w"], c["A_med"], color="m", label="artifact  10log(e_artif/e_target)")
        ax[1, j].set_ylabel("OPD level (dB, median over items)"); ax[1, j].legend(fontsize=8)
    ax[1, j].set_xlabel("raw-signal weight w  (0 = enhanced only, 1 = raw)")
fig.suptitle("Fusion w*y+(1-w)*x_hat (MossFormerGAN16k): WER vs OPD levels\n(all 40 speakers; bands = speaker bootstrap; artifact -> -inf at w=1, axis clipped)", fontsize=10); [a.set_ylim(-45, 3) for a in ax[1]]; fig.tight_layout()
for e in ("png", "pdf"): fig.savefig(F / f"fig1_tradeoff.{e}", dpi=160)
# fig2
fig, axs = plt.subplots(1, len(dec), figsize=(5.5 * len(dec), 4), squeeze=False)
CONDS = ["clean", "gnoise.3", "gnoise.4", "env_noise.3", "env_noise.4", "env_noise_wham.3", "env_noise_wham.4"]
for a, k in zip(axs[0], dec):
    met = json.load(open(G / f"metrics_{k}.json"))["test_wer"] if (G / f"metrics_{k}.json").exists() else None
    if not met: continue
    ms = [("raw", "raw"), ("enh", "enhanced"), ("fixed_w*", "fixed w* (dev)"), ("oa", "Conf-OA"), ("oa_alpha*", "alpha*-Conf-OA (dev)")]; wd = 0.16
    for i, (m, lab) in enumerate(ms):
        v = [met[c][m]["wer"] for c in CONDS]; lo = [met[c][m]["wer"] - met[c][m]["ci95"][0] for c in CONDS]; hi = [met[c][m]["ci95"][1] - met[c][m]["wer"] for c in CONDS]
        a.bar(np.arange(len(CONDS)) + (i - 2) * wd, v, wd, yerr=[lo, hi], label=lab, capsize=1.5, error_kw=dict(lw=0.7))
    a.set_xticks(range(len(CONDS))); a.set_xticklabels([c.replace("env_noise", "env").replace("_wham", "-wham") for c in CONDS], rotation=30, fontsize=8); a.set_ylabel("TEST WER %"); a.set_title(NAMES[k]); a.legend(fontsize=7)
fig.tight_layout()
for e in ("png", "pdf"): fig.savefig(F / f"fig2_condition.{e}", dpi=160)
# fig3
fig, axs = plt.subplots(1, len(dec), figsize=(4.5 * len(dec), 3.4), squeeze=False)
for a, (k, rows) in zip(axs[0], dec.items()):
    for key, lab in (("oa", "a=1 (Conf-OA)"), ("oa_a4", "a=4"), ("oa_a16", "a=16")): a.hist([r["weights"][key] for r in rows], bins=np.linspace(0, 1, 41), alpha=0.5, label=lab)
    a.set_title(NAMES[k]); a.set_xlabel("raw weight S'"); a.legend(fontsize=7)
fig.tight_layout()
for e in ("png", "pdf"): fig.savefig(F / f"fig3_weights.{e}", dpi=160)
print("figures written", sorted(p.name for p in F.iterdir()))
