"""Released-checkpoint ablation (map vs mask, S vs L, online) on the same rows: direct Mel -> ESPnet REVERB WER (row subset names_abl2.txt = test speakers' env 0 / -5 dB + 24 VBD noisy)
and Mel-quality metrics (names_abl.txt incl. gnoise). Usage: data/envs/D/bin/python experiments/D_cleanmel/abl_score_D.py -> data/gold/D/abl_metrics.json (+ printed markdown)
WER CIs: 10k paired bootstrap over speakers (LibriSpeech rows) ; VBD rows resampled by utterance (2 speakers; descriptive). Differences are paired against L-map on identical rows.
"""
import json, sys
from pathlib import Path

import numpy as np
sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for

G = Path("data/gold/D"); n = normalizer_for("en"); rng = np.random.default_rng(1)
man = {json.loads(l)["id"]: json.loads(l) for l in open("data/silver/D/manifest.jsonl")}
names2 = set(open("data/silver/D/names_abl3.txt").read().split()); names1 = names2  # full test rows (env 0/-5 dB x 84, VBD x 48); online ckpt: older 160-row subset (names_abl.txt)
names_old = set(open("data/silver/D/names_abl.txt").read().split())
hyp = {}  # ckpt -> name -> (edits, nref)
raw = {}
for l in open(G / "espnet_main.jsonl"):
    r = json.loads(l)
    if r["name"] in names2 and "mel" in r:
        ref = n(man[r["name"]]["ref"]).split(); hyp.setdefault("L_map", {})[r["name"]] = (edit_distance(ref, n(r["mel"]).split()), len(ref))
        if "raw" in r: raw[r["name"]] = (edit_distance(ref, n(r["raw"]).split()), len(ref))
for t in ("S_map", "L_mask", "S_mask"):
    f = G / "vm_res" / f"abl3_{t}.jsonl"
    if f.exists():
        for l in open(f):
            r = json.loads(l); ref = n(man[r["name"]]["ref"]).split(); hyp.setdefault(t, {})[r["name"]] = (edit_distance(ref, n(r["mel"]).split()), len(ref))
unit = lambda i: man[i]["speaker"] if man[i]["dataset"].startswith("librispeech") else man[i]["utt"]
out = {}


def wer_ci(tab, ids, base=None):
    us = sorted({unit(i) for i in ids}); ix = {u: k for k, u in enumerate(us)}; e = np.zeros(len(us)); w = np.zeros(len(us)); eb = np.zeros(len(us))
    for i in ids:
        k = ix[unit(i)]; e[k] += tab[i][0]; w[k] += tab[i][1]
        if base: eb[k] += base[i][0]
    f = (lambda c: (c @ e) / (c @ w) - (c @ eb) / (c @ w)) if base else (lambda c: (c @ e) / (c @ w))
    C = rng.multinomial(len(us), np.ones(len(us)) / len(us), size=10000).astype(float); bs = np.array([f(c) for c in C])
    return 100 * f(np.ones(len(us))), 100 * np.percentile(bs, 2.5), 100 * np.percentile(bs, 97.5)


groups = {"env_snr0": lambda i: man[i]["condition"] == "env_snr0", "env_snrm5": lambda i: man[i]["condition"] == "env_snrm5", "vbd_noisy": lambda i: man[i]["condition"] == "vbd_noisy"}
print("| ckpt | cond | n utt | WER % [CI] | paired diff vs L-map pp [CI] |\n|---|---|---|---|---|")
for g, sel in groups.items():
    for t in ("raw", "L_map", "S_map", "L_mask", "S_mask"):
        tab = raw if t == "raw" else hyp.get(t)
        if not tab: continue
        ids = [i for i in names2 if sel(i) and i in tab and i in hyp["L_map"]]
        if not ids: continue
        w = wer_ci(tab, ids); d = wer_ci(tab, ids, hyp["L_map"]) if t not in ("L_map",) else None
        out[f"{g}|{t}"] = dict(wer=w, diff_vs_Lmap=d, n=len(ids))
        print(f"| {t} | {g} | {len(ids)} | {w[0]:.1f} [{w[1]:.1f}, {w[2]:.1f}] | " + (f"{d[0]:+.1f} [{d[1]:+.1f}, {d[2]:+.1f}] |" if d else "- |"))
print("\nS_mask - S_map (paired, pp):")
for g, sel in groups.items():
    ids = [i for i in names2 if sel(i) and i in hyp.get("S_mask", {}) and i in hyp.get("S_map", {})]
    if ids: d = wer_ci(hyp["S_mask"], ids, hyp["S_map"]); out[f"{g}|S_mask-S_map"] = d; print(f"{g}: {d[0]:+.1f} [{d[1]:+.1f}, {d[2]:+.1f}]")
print("\n| ckpt | cond | n | Mel L1 noisy-in | Mel L1 enhanced | Mel L1 of Vocos | STOI Vocos | frames/s |\n|---|---|---|---|---|---|---|---|")
for t in ("L_map", "S_map", "L_mask", "S_mask", "online_S_map"):
    mf = G / "abl" / (f"mel_metrics_{t}.jsonl" if t in ("L_map", "online_S_map") else f"mel_metrics_a3_{t}.jsonl")
    if not mf.exists(): continue
    rows = [json.loads(l) for l in open(mf)]; use = names_old if t == "online_S_map" else names1
    for c in ("env_snr0", "env_snrm5", "vbd_noisy") + (("gnoise_snr0",) if t in ("online_S_map",) else ()):
        rs = [r for r in rows if r["name"] in use and man[r["name"]]["condition"] == c]
        if not rs: continue
        g = lambda f: float(np.mean([f(r) for r in rs]))
        out[f"mel|{t}|{c}"] = dict(n=len(rs), noisy=g(lambda r: r["raw"]["l1_cmn"]), enh=g(lambda r: r["enh"]["l1_cmn"]), voc=g(lambda r: r["voc"]["l1_cmn"]), stoi_voc=g(lambda r: r["stoi_voc"]), fps=g(lambda r: r["frames_per_s"]))
        o = out[f"mel|{t}|{c}"]; print(f"| {t} | {c} | {o['n']} | {o['noisy']:.3f} | {o['enh']:.3f} | {o['voc']:.3f} | {o['stoi_voc']:.3f} | {o['fps']:.1f} |")
json.dump(out, open(G / "abl_metrics.json", "w"), indent=1)
