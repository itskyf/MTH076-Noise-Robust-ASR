"""Mechanism analysis on saved CleanMel outputs (CPU): per-Mel-bin error profile and speech/non-speech frame error of noisy / CleanMel / Mel-of-Vocos(CleanMel)
vs the clean reference Mel, plus an example Mel figure. Re-extracts Mels locally with CleanMel's conventions (16 kHz, STFT 512 Hann/hop 128 centered, power,
80 Slaney mels 0-8 kHz norm="slaney", ln floor 1e-5, gain = -3 dBFS peak of the NOISY input applied to every signal) and validates against the saved logmel_ref.
Usage (repo root): data/envs/D/bin/python experiments/D_cleanmel/mech_D.py     Needs data/gold/D/L_map/{logmel,logmel_ref,wav}/ for the names in names_core.txt
Writes data/gold/D/mech.json and experiments/D_cleanmel/figures/{mel_bin_profile,mel_example}.{png,pdf}
"""
import json
from pathlib import Path

import librosa, matplotlib, numpy as np, soundfile as sf, torch
matplotlib.use("Agg"); import matplotlib.pyplot as plt

G = Path("data/gold/D"); L = G / "L_map"; W = Path("data/silver/D/wav_in")
man = {r["id"]: r for r in map(json.loads, open("data/silver/D/manifest.jsonl"))}
fb = torch.from_numpy(librosa.filters.mel(sr=16000, n_fft=512, n_mels=80, fmin=0, fmax=8000, htk=False, norm="slaney")).float()
win = torch.hann_window(512)


def mel(x, gain):
    S = torch.stft(torch.from_numpy(x * gain).float(), 512, 128, 512, win, center=True, return_complex=True).abs() ** 2
    return torch.log((fb @ S).clamp_min(1e-5)).numpy()


def cmn(m): return m - m.mean(-1, keepdims=True)


names = [n for n in open("data/silver/D/names_core.txt").read().split()]
prof = {c: {k: [] for k in ("raw", "enh", "voc")} for c in {man[n]["condition"] for n in names}}; fr = {c: {k: {"speech": [], "nonspeech": []} for k in ("raw", "enh", "voc")} for c in prof}
chk = []; ex = {}; floor = {}
for n in names:
    c = man[n]["condition"]; x, _ = sf.read(W / f"{n}.wav", dtype="float32"); ref_w, _ = sf.read(W / f"{man[n]['clean_ref']}.wav", dtype="float32"); v, _ = sf.read(L / "wav" / f"{n}.wav", dtype="float32")
    g = 10 ** (-3 / 20) / np.abs(x).max(); m = min(len(x), len(ref_w), len(v)); x, ref_w, v = x[:m], ref_w[:m], v[:m]
    Yref, Yraw, Yvoc = mel(ref_w, g), mel(x, g), mel(v, g); Yhat = np.load(L / "logmel" / f"{n}.npy").reshape(80, -1); Yref_saved = np.load(L / "logmel_ref" / f"{n}.npy").reshape(80, -1)
    T = min(Yref.shape[1], Yhat.shape[1], Yvoc.shape[1], Yraw.shape[1]); Yref, Yraw, Yvoc, Yhat, Yref_saved = (a[:, :T] for a in (Yref, Yraw, Yvoc, Yhat, Yref_saved))
    chk.append(float(np.abs(Yref - Yref_saved).mean())); fl = np.log(1e-5) + 1e-4; floor.setdefault(c, []).append((float((Yref_saved <= fl).mean()), float((Yhat <= fl).mean())))
    speech = Yref.mean(0) >= np.percentile(Yref.mean(0), 50)  # top half of frames by clean mean log-Mel = speech-dominated
    for k, Y in (("raw", Yraw), ("enh", Yhat), ("voc", Yvoc)):
        e = np.abs(cmn(Y) - cmn(Yref)); prof[c][k].append(e.mean(1)); fr[c][k]["speech"].append(e[:, speech].mean()); fr[c][k]["nonspeech"].append(e[:, ~speech].mean())
    if c == "env_snr0" and not ex: ex = dict(n=n, ref=Yref, raw=Yraw, enh=Yhat, voc=Yvoc)
out = dict(frac_cells_at_floor_ref_and_cleanmel={c: [float(np.mean([a for a, _ in v])), float(np.mean([b for _, b in v])), len(v)] for c, v in floor.items()}, ref_mel_check_mean_abs_diff=float(np.mean(chk)), ref_mel_check_max=float(np.max(chk)), frame_error={c: {k: {s: float(np.mean(v)) for s, v in d.items() if v} for k, d in kk.items()} for c, kk in fr.items()})
json.dump(out, open(G / "mech.json", "w"), indent=1); print(json.dumps(out, indent=1))
F = Path("experiments/D_cleanmel/figures")
fig, axs = plt.subplots(1, 3, figsize=(13, 3.6), sharey=True)
for ax, c in zip(axs, ["env_snr0", "env_snrm5", "gnoise_snr0"]):
    for k, lab in (("raw", "noisy"), ("enh", "CleanMel"), ("voc", "Vocos(CleanMel)")): ax.plot(np.mean(prof[c][k], 0), label=lab)
    ax.set_title(c); ax.set_xlabel("Mel bin (0 = low freq)")
axs[0].set_ylabel("mean |log-Mel error| (nat, mean-removed)"); axs[0].legend(fontsize=8); fig.tight_layout(); fig.savefig(F / "mel_bin_profile.png", dpi=150); fig.savefig(F / "mel_bin_profile.pdf"); plt.close(fig)
if ex:
    fig, axs = plt.subplots(1, 4, figsize=(15, 3.2), sharey=True)
    for ax, k, t in zip(axs, ("ref", "raw", "enh", "voc"), ("clean reference", "noisy (env 0 dB)", "CleanMel Mel", "Mel of Vocos(CleanMel)")):
        ax.imshow(ex[k], origin="lower", aspect="auto", vmin=-11.5, vmax=3, cmap="magma"); ax.set_title(t); ax.set_xlabel("frame (8 ms)")
    axs[0].set_ylabel("Mel bin"); fig.suptitle(ex["n"], fontsize=8); fig.tight_layout(); fig.savefig(F / "mel_example.png", dpi=150); fig.savefig(F / "mel_example.pdf"); plt.close(fig)
