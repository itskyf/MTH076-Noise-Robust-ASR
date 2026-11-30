"""Verification of SRB audio before OPD: (1) SRB clean == local LibriSpeech test-clean flac (max |diff|, length), (2) corrupted vs clean: sample lag (xcorr, +-1600),
length equality, regression gain g=<y,s>/<s,s> (1 = equal scale), empirical SNR=10log10(|s|^2/|y-s|^2), and a residual-noise check ||y-g s|| vs ||y-s||.
Usage: python experiments/A_se_control/srb_check.py  -> data/gold/A/srb_check.json (per cfg: median/min/max of each quantity over the cached ids)"""
import json
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import correlate

root = Path("data/silver/A/audio"); res = {}
cfgs = [c for c in ("gnoise.3", "gnoise.4", "env_noise.3", "env_noise.4", "env_noise_wham.3", "env_noise_wham.4") if (root / c).exists()]  # the 6 conditions used
ls = lambda i: f"data/bronze/librispeech/x_A/LibriSpeech/test-clean/{i.split('-')[0]}/{i.split('-')[1]}/{i}.flac"
ids = sorted(p.stem for p in (root / "clean").glob("*.wav"))
d = []
for i in ids:
    s = sf.read(root / "clean" / f"{i}.wav", dtype="float32")[0]; l = sf.read(ls(i), dtype="float32")[0]
    d.append(dict(len_eq=len(s) == len(l), maxdiff=float(np.abs(s[: len(l)] - l[: len(s)]).max())))
res["clean_vs_local_librispeech"] = dict(n=len(d), len_equal=sum(x["len_eq"] for x in d), max_abs_diff=max(x["maxdiff"] for x in d), note="int16 quantisation step = 3.05e-5")
for c in cfgs:
    rows = []
    for i in ids:
        f = root / c / f"{i}.wav"
        if not f.exists(): continue
        y = sf.read(f, dtype="float64")[0]; s = sf.read(root / "clean" / f"{i}.wav", dtype="float64")[0]
        if len(y) != len(s): rows.append(dict(len_eq=False)); continue
        x = correlate(y, s, mode="full", method="fft"); lag = int(np.argmax(x[len(s) - 1 - 1600 : len(s) + 1600])) - 1600
        g = float(y @ s / (s @ s)); n1 = y - s; n2 = y - g * s
        rows.append(dict(id=i, len_eq=True, lag=lag, gain=g, snr=10 * np.log10(s @ s / (n1 @ n1)), snr_reg=10 * np.log10(g * g * (s @ s) / (n2 @ n2)), peak=float(np.abs(y).max()), clip=float((np.abs(y) >= 0.9999).mean())))
    ok = [r for r in rows if r["len_eq"]]; q = lambda k: [round(float(v), 3) for v in np.percentile([r[k] for r in ok], [0, 50, 100])] if ok else None
    res[c] = dict(n_clipped_items=int(sum(r.get("clip", 0) > 0 for r in ok)), n_snr_off_gt_0p1dB=int(sum(abs(r["snr"] - (10.0 if c.endswith(".3") else 0.0)) > 0.1 for r in ok)), n=len(rows), len_equal=len(ok), lag_min_med_max=q("lag"), gain_min_med_max=q("gain"), snr_db_min_med_max=q("snr"), snr_reg_db_min_med_max=q("snr_reg"), peak_min_med_max=q("peak"), clip_frac_max=q("clip") and q("clip")[2])
Path("data/gold/A").mkdir(parents=True, exist_ok=True); Path("data/gold/A/srb_check.json").write_text(json.dumps(res, indent=1)); print(json.dumps(res, indent=1))
