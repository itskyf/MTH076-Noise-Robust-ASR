"""Build the slide figures from the group's audio, RIRs and scored results.

Run from the repository root:
    data/envs/D/bin/python docs/slide/figures.py

Every figure uses LibriSpeech test-clean 5683-32865-0004, the sentence of demo B, with the same
STFT as offline CleanMel (16 kHz, 512-point Hann window, hop 128).
"""

import json
from pathlib import Path

import librosa
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import soundfile as sf
from matplotlib.patches import Rectangle
from scipy.signal import fftconvolve

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/slide/assets"
WAV = ROOT / "data/silver/D/wav_in"
RIRS = ROOT / "data/bronze/rirs_noises/RIRS_NOISES/real_rirs_isotropic_noises"
SR, NFFT, HOP = 16000, 512, 128
UTT = "5683-32865-0004"
OTHER = "1089-134686-0002"  # a male test-clean speaker used as the interfering talker
RIR = "RWCP_type1_rir_cirline_jr2_imp080.wav"  # measured room response, T60 about 0.5 s
INK, INK2 = "#182b42", "#445469"
CROSS, NARROW, BACK, MEL, RAW = "#b24a18", "#2363ac", "#6745ae", "#006950", "#2363ac"
plt.rcParams.update({"font.family": ["Noto Sans", "DejaVu Sans"], "mathtext.fontset": "dejavusans", "font.size": 12, "axes.edgecolor": INK2,
                     "axes.labelcolor": INK, "xtick.color": INK2, "ytick.color": INK2,
                     "axes.spines.top": False, "axes.spines.right": False, "savefig.dpi": 220})


def load(name):
    x, rate = sf.read(WAV / f"{name}.wav", dtype="float64")
    assert rate == SR and x.ndim == 1
    return x


def stft(x):
    return librosa.stft(x, n_fft=NFFT, hop_length=HOP, window="hann", center=True)


def db(z, ref):
    return 20 * np.log10(np.maximum(np.abs(z), 1e-12) / ref)


def rms(x):
    return np.sqrt(np.mean(x**2))


def room_response():
    h, rate = sf.read(RIRS / RIR)
    assert rate == SR
    return h[:, 0] if h.ndim > 1 else h


def save(fig, name):
    fig.savefig(OUT / name, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    print("wrote", name)


clean = load(f"clean__{UTT}")
noisy = load(f"env_snr0__{UTT}")  # AirConditioner_9 at 0 dB, peak gain 1.0 in the manifest
noise = noisy - clean
assert abs(20 * np.log10(rms(clean) / rms(noise))) < 0.01
T = len(clean) / SR
S, Y, N = stft(clean), stft(noisy), stft(noise)
REF = np.abs(S).max()
times = librosa.frames_to_time(np.arange(S.shape[1]), sr=SR, hop_length=HOP)
freqs = librosa.fft_frequencies(sr=SR, n_fft=NFFT)


def show(ax, z, title=None, ylabel=True, xlabel=True, vmin=-60):
    im = ax.imshow(db(z, REF), origin="lower", aspect="auto", cmap="magma", vmin=vmin, vmax=0,
                   extent=(0, T, 0, SR / 2000), interpolation="nearest")
    if title:
        ax.set_title(title, fontsize=13, color=INK, fontweight="bold")
    ax.set_ylabel("Tần số (kHz)" if ylabel else "")
    ax.set_xlabel("Thời gian (s)" if xlabel else "")
    return im


def box(ax, t0, t1, f0, f1, label, color="white", lw=2.2):
    ax.add_patch(Rectangle((t0, f0), t1 - t0, f1 - f0, fill=False, ec=color, lw=lw, ls="--"))
    if label:
        ax.text(t0 - 0.06, min(f1, 6.6), label, color=INK, fontsize=12, fontweight="bold", ha="right", va="center",
                bbox=dict(boxstyle="circle,pad=0.15", fc="white", ec="none"))


def acoustic():
    """Four versions of the same sentence with boxes on the regions the slide explains."""
    h = room_response()
    h = h / np.linalg.norm(h)
    d = int(np.argmax(np.abs(h)))
    reverb = fftconvolve(clean, h)[d:d + len(clean)]
    reverb *= rms(clean) / rms(reverb)
    # pause: longest run of clean frames 35 dB below the loudest frame, away from the edges
    frame_db = 10 * np.log10(np.mean(np.abs(S) ** 2, axis=0) + 1e-20)
    quiet = frame_db < frame_db.max() - 35
    runs, start = [], None
    for i, q in enumerate(np.append(quiet, False)):
        if q and start is None:
            start = i
        if not q and start is not None:
            runs.append((start, i)); start = None
    runs = [r for r in runs if times[r[0]] > 0.8 and times[min(r[1], len(times) - 1)] < T - 0.8]
    p0, p1 = max(runs, key=lambda r: r[1] - r[0])
    g0, g1 = times[p0], times[p1 - 1]
    # interfering talker covers the pause; SIR 0 dB on the segment where it is active
    other = load(f"clean__{OTHER}")
    a = max(0, int((g0 - 1.0) * SR)); seg = other[int(0.3 * SR):int(0.3 * SR) + int(2.6 * SR)]
    seg = seg[:len(clean) - a]
    seg *= rms(clean[a:a + len(seg)]) / rms(seg)
    overlap = clean.copy(); overlap[a:a + len(seg)] += seg
    # weak target components covered by the noise: clean cell between -50 and -25 dB and below the noise
    ps, pn = db(S, REF), db(N, REF)
    weak = (ps > -50) & (ps < -25) & (pn > ps)
    speech = ~quiet
    best = None
    for i in range(0, S.shape[1] - 60, 4):
        if not speech[i:i + 60].mean() > 0.9:
            continue
        for k in range(16, 200, 4):
            score = weak[k:k + 48, i:i + 60].sum()
            if best is None or score > best[0]:
                best = (score, i, k)
    _, wi, wk = best
    w = (times[wi], times[wi + 60], freqs[wk] / 1000, freqs[wk + 48] / 1000)
    # how far the reverberant tail reaches into the pause
    pr = db(stft(reverb), REF)[:, p0:p1]
    top = freqs[np.nonzero((pr > -45).mean(axis=1) > 0.15)[0].max()] / 1000
    fig, axes = plt.subplots(2, 2, figsize=(11.6, 5.6), sharex=True, sharey=True,
                             gridspec_kw=dict(hspace=0.32, wspace=0.06))
    im = show(axes[0, 0], S, "Tiếng sạch", xlabel=False)
    show(axes[0, 1], Y, "Tạp âm máy điều hòa · SNR 0 dB", ylabel=False, xlabel=False)
    show(axes[1, 0], stft(reverb), "Vang · RIR đo trong phòng (RWCP)")
    show(axes[1, 1], stft(overlap), "Người nói khác · SIR 0 dB", ylabel=False)
    for ax in axes.flat:
        ax.set_yticks([0, 2, 4, 6, 8])
    box(axes[0, 0], g0, g1, 0.05, 7.9, "", color="#cfd8e3", lw=1.4)
    box(axes[0, 0], *w, "", color="#cfd8e3", lw=1.4)
    box(axes[0, 1], g0, g1, 0.05, 7.9, "1")
    box(axes[0, 1], *w, "2")
    box(axes[1, 0], g0, g1, 0.05, 2.0, "3")
    box(axes[1, 1], g0, g1, 0.05, 4.0, "4")
    cb = fig.colorbar(im, ax=axes, shrink=0.9, pad=0.015)
    cb.set_label("dB so với đỉnh phổ sạch")
    save(fig, "acoustic-marked.png")
    return dict(pause=[g0, g1], weak=list(w), reverb_top_khz=top, other_start=a / SR,
                other_end=(a + len(seg)) / SR, weak_cells=int(best[0]))


def rir_plot():
    h = room_response()
    d = int(np.argmax(np.abs(h)))
    t = (np.arange(len(h)) - d) / SR * 1000
    level = 20 * np.log10(np.abs(h) / np.abs(h[d]) + 1e-9)
    win = 32  # 2 ms energy envelope, easier to read than single samples
    env = 10 * np.log10(np.convolve(h**2, np.ones(win) / win, mode="same") / h[d] ** 2 + 1e-9)
    fig, ax = plt.subplots(figsize=(6.4, 3.1))
    ax.axvspan(2, 50, color=CROSS, alpha=0.10, lw=0)
    ax.axvspan(50, 400, color=NARROW, alpha=0.07, lw=0)
    ax.plot(t, level, color="#9aa6b4", lw=0.5)
    ax.plot(t, env, color=INK, lw=1.4)
    ax.set_xlim(-8, 400); ax.set_ylim(-60, 4)
    ax.set_xlabel("Thời gian sau âm đến thẳng (ms)"); ax.set_ylabel("Mức so với đỉnh (dB)")
    ax.annotate("đường thẳng", (0, 0), xytext=(70, -2), color=INK, fontsize=12, va="center",
                arrowprops=dict(arrowstyle="->", color=INK, lw=1))
    ax.text(26, -52, "phản xạ\nsớm", color=CROSS, fontsize=12, ha="center", va="center",
            bbox=dict(fc="white", ec="none", pad=1))
    ax.text(225, -14, "vang muộn: năng lượng giảm dần", color=NARROW, fontsize=12, ha="center")
    save(fig, "rir-measured.png")
    edc = np.cumsum(h[::-1] ** 2)[::-1]; edc = 10 * np.log10(edc / edc[0])
    t60 = 3 * (np.argmax(edc < -25) - np.argmax(edc < -5)) / SR
    return dict(rir=RIR, direct_sample=d, t60_from_edc_s=round(float(t60), 2))


def se_mask():
    """Magnitude masking with the ideal mask computed from the clean reference."""
    m = np.minimum(np.abs(S) / np.maximum(np.abs(Y), 1e-12), 1)
    est = m * np.abs(Y) * np.exp(1j * np.angle(Y))
    fig, axes = plt.subplots(1, 3, figsize=(12.6, 2.95), sharey=True, gridspec_kw=dict(wspace=0.08))
    show(axes[0], Y, "Bản thu nhiễu  |Y|")
    mi = axes[1].imshow(m, origin="lower", aspect="auto", cmap="gray", vmin=0, vmax=1,
                        extent=(0, T, 0, SR / 2000), interpolation="nearest")
    axes[1].set_title("Mặt nạ  M", fontsize=13, color=INK, fontweight="bold")
    axes[1].set_xlabel("Thời gian (s)")
    show(axes[2], est, "Sau xử lý  M·|Y|", ylabel=False)
    for ax in axes:
        ax.set_yticks([0, 2, 4, 6, 8])
    cb = fig.colorbar(mi, ax=axes[1], orientation="horizontal", fraction=0.06, pad=0.32, aspect=18)
    cb.set_ticks([0, 0.5, 1]); cb.ax.tick_params(labelsize=10)
    save(fig, "se-mask.png")
    out = librosa.istft(est, hop_length=HOP, window="hann", center=True, length=len(clean))
    snr = lambda x: 20 * np.log10(rms(clean) / rms(x - clean))
    return dict(mask_mean=float(m.mean()), snr_in=round(float(snr(noisy)), 2),
                snr_out=round(float(snr(out)), 2))


def pick_axes():
    ps = db(S, REF)
    frames = np.arange(len(times))
    ok = (times > 1.0) & (times < T - 1.0)
    # voiced frame with a clear harmonic pattern: largest spread between peaks and valleys below 2 kHz
    py = db(Y, REF)
    low = py[(freqs > 80) & (freqs < 2000)]
    # voiced frame whose harmonics still stand out in the noisy input
    t0 = int(frames[ok][np.argmax((np.percentile(low, 95, axis=0) - np.median(low, axis=0))[ok])])
    # bin between 1 and 4 kHz where speech bursts rise furthest above the steady noise floor
    band = np.nonzero((freqs > 1000) & (freqs < 4000))[0]
    spread = np.percentile(py[band], 97, axis=1) - np.median(py[band], axis=1)
    k0 = int(band[np.argmax(spread)])
    return t0, k0


def axes_figure(name, bidirectional=False):
    """Noisy STFT magnitude with one frame (cross-band) and one bin (narrow-band) enlarged."""
    t0, k0 = pick_axes()
    z = db(Y, REF)
    fig = plt.figure(figsize=(10.4, 4.6 if not bidirectional else 5.0))
    gs = fig.add_gridspec(2, 2, width_ratios=(4.2, 1.2), height_ratios=(2.5, 1.25 if not bidirectional else 1.6),
                          wspace=0.05, hspace=0.12)
    ax = fig.add_subplot(gs[0, 0])
    ax.imshow(z, origin="lower", aspect="auto", cmap="magma", vmin=-60, vmax=0,
              extent=(0, T, 0, SR / 2000), interpolation="nearest")
    ax.set_ylabel("Tần số (kHz)"); ax.tick_params(labelbottom=False); ax.set_yticks([0, 2, 4, 6, 8])
    for side in (-1, 1):
        ax.axvline(times[t0] + side * 0.035, color=CROSS, lw=1.6)
        ax.axhline(freqs[k0] / 1000 + side * 0.09, color="#5fa8ff", lw=1.6)
    right = fig.add_subplot(gs[0, 1], sharey=ax)
    right.plot(z[:, t0], freqs / 1000, color=CROSS, lw=1.3)
    right.axhline(freqs[k0] / 1000, color=NARROW, lw=1, ls=":")
    right.set_xlim(-60, 0); right.set_xlabel("dB"); right.tick_params(labelleft=False)
    right.set_title("Một khung", fontsize=12, color=CROSS, fontweight="bold")
    bottom = fig.add_subplot(gs[1, 0], sharex=ax)
    bottom.plot(times, z[k0], color=NARROW, lw=1.1)
    bottom.axvline(times[t0], color=CROSS, lw=1.6)
    bottom.set_ylim(-62 if not bidirectional else -100, 0); bottom.set_ylabel("dB"); bottom.set_xlabel("Thời gian (s)")
    bottom.set_xlim(0, T)
    bottom.text(0.05, -4, f"Một dải tần · {freqs[k0]:.0f} Hz", color=NARROW, fontsize=12, fontweight="bold", va="top")
    if bidirectional:
        bottom.axvspan(0, times[t0], color=NARROW, alpha=0.10, lw=0)
        bottom.axvspan(times[t0], T, color=BACK, alpha=0.10, lw=0)
        bottom.annotate("", xy=(times[t0] - 0.05, -90), xytext=(0.1, -90),
                        arrowprops=dict(arrowstyle="-|>", color=NARROW, lw=2.2))
        bottom.annotate("", xy=(times[t0] + 0.05, -90), xytext=(T - 0.1, -90),
                        arrowprops=dict(arrowstyle="-|>", color=BACK, lw=2.2))
        bottom.text(0.1, -80, "Mamba xuôi đọc từ đầu câu", color=NARROW, fontsize=11.5, ha="left")
        bottom.text(T - 0.1, -80, "Mamba ngược đọc từ cuối câu", color=BACK, fontsize=11.5, ha="right")
    save(fig, name)
    return dict(frame=t0, frame_time_s=round(float(times[t0]), 3), bin=k0, bin_hz=float(freqs[k0]))


def soxnorm(x, gain_db):
    return x * (10 ** (gain_db / 20) / np.abs(x).max())


def logmel(x):
    fb = librosa.filters.mel(sr=SR, n_fft=NFFT, n_mels=80, fmin=0, fmax=8000, norm="slaney", htk=False)
    return fb @ (np.abs(stft(x)) ** 2)


def supervision():
    """One training pair built the way the public data loader builds it (offline model)."""
    h = room_response()
    peak = int(np.argmax(np.abs(h)))
    start = max(0, peak - 32)
    full, direct = h[start:], h[start:peak + 32]
    mix = fftconvolve(clean, full)[:len(clean)]
    target = fftconvolve(clean, direct)[:len(clean)]
    n = np.resize(noise, len(clean))
    n *= np.sqrt(np.sum(mix**2) / np.sum(n**2) / 10 ** (5 / 10))  # 5 dB against the reverberant speech
    mix = mix + n
    scale = 0.9 / np.abs(mix).max(); mix, target = mix * scale, target * scale
    factor = 10 ** (-3 / 20) / np.abs(mix).max()  # inference-time -3 dBFS; training draws -6 to -1
    ymel, xmel = logmel(mix * factor), logmel(target * factor)
    eps = 1e-5
    zy, zx = np.log(np.maximum(ymel, eps)), np.log(np.maximum(xmel, eps))
    mask = np.minimum(np.sqrt(xmel / (ymel + 1e-20)), 1)
    lo, hi = np.log(eps), max(zy.max(), zx.max())
    for z, name in ((zy, "sup-input.png"), (zx, "sup-target.png")):
        fig, ax = plt.subplots(figsize=(4.2, 2.0))
        ax.imshow(z, origin="lower", aspect="auto", cmap="magma", vmin=lo, vmax=hi, extent=(0, T, 0, 80),
                  interpolation="nearest")
        ax.set_xticks([]); ax.set_yticks([]); ax.spines[:].set_visible(False)
        save(fig, name)
    fig, axes = plt.subplots(1, 3, figsize=(12.6, 2.9), sharey=True, gridspec_kw=dict(wspace=0.08))
    for ax, z, title in ((axes[0], zy, r"$\ln Y_{mel}$ · bản thu"), (axes[2], zx, r"$\ln X_{mel}$ · đích")):
        im = ax.imshow(z, origin="lower", aspect="auto", cmap="magma", vmin=lo, vmax=hi, extent=(0, T, 0, 80),
                       interpolation="nearest")
        ax.set_title(title, fontsize=13, color=INK, fontweight="bold"); ax.set_xlabel("Thời gian (s)")
    mi = axes[1].imshow(mask, origin="lower", aspect="auto", cmap="gray", vmin=0, vmax=1, extent=(0, T, 0, 80),
                        interpolation="nearest")
    axes[1].set_title(r"$M=\min(\sqrt{X_{mel}/Y_{mel}},\,1)$", fontsize=13, color=INK, fontweight="bold"); axes[1].set_xlabel("Thời gian (s)")
    axes[0].set_ylabel("Dải Mel")
    save(fig, "sup-mask.png")
    fig, ax = plt.subplots(figsize=(6.4, 2.4))
    t = (np.arange(len(full)) - (peak - start)) / SR * 1000
    ax.plot(t, full / np.abs(h[peak]), color=INK2, lw=0.6, label="RIR dùng cho bản thu")
    ax.plot(t[:len(direct)], direct / np.abs(h[peak]), color=MEL, lw=1.6, label="Đoạn quanh đỉnh dùng cho đích")
    ax.set_xlim(-3, 60); ax.set_xlabel("Thời gian so với đỉnh (ms)"); ax.set_ylabel("Hệ số")
    ax.legend(frameon=False, fontsize=11, loc="upper right")
    save(fig, "sup-rir.png")
    return dict(floor_frac_target=float((xmel < eps).mean()), floor_frac_input=float((ymel < eps).mean()),
                mask_mean=float(mask.mean()), direct_ms=len(direct) / SR * 1000)


def bootstrap():
    """Speaker bootstrap of the motion contrasts, identical to experiments/D_cleanmel/motion/score.py."""
    rows = [json.loads(line) for line in (ROOT / "data/gold/D/motion/test/perutt.jsonl").read_text().splitlines()]
    speakers = sorted({r["speaker"] for r in rows})
    cells = ["quiet_static", "quiet_slow", "quiet_fast", "env0_static", "env0_slow", "env0_fast"]
    errors = np.zeros((len(speakers), len(cells), 2)); words = np.zeros((len(speakers), len(cells)))
    for r in rows:
        i, j = speakers.index(r["speaker"]), cells.index(r["condition"])
        errors[i, j] += [r["edits"]["raw"], r["edits"]["mel"]]; words[i, j] += r["words"]
    weights = np.random.default_rng(0).multinomial(len(speakers), np.full(len(speakers), 1 / len(speakers)), size=10000)
    wer = 100 * errors.sum(0) / words.sum(0)[:, None]
    boot = 100 * np.einsum("bi,ijk->bjk", weights, errors) / (weights @ words)[:, :, None]
    gain, bgain = wer[:, 0] - wer[:, 1], boot[:, :, 0] - boot[:, :, 1]
    fig, axes = plt.subplots(1, 2, figsize=(11.6, 3.0), sharey=True, gridspec_kw=dict(wspace=0.08))
    result = {}
    for ax, j, title in ((axes[0], 4, "Vang + nhiễu 0 dB · 0,5 m/s"), (axes[1], 5, "Vang + nhiễu 0 dB · 1,5 m/s")):
        c = bgain[:, j] - bgain[:, 3]; point = gain[j] - gain[3]
        lo, hi = np.percentile(c, [2.5, 97.5])
        result[cells[j]] = [round(float(point), 2), round(float(lo), 2), round(float(hi), 2)]
        ax.hist(c, bins=np.arange(-16, 6, 0.4), color="#c9d3df", edgecolor="white", lw=0.3)
        for v in (lo, hi):
            ax.axvline(v, color=CROSS, lw=2)
        ax.axvline(point, color=INK, lw=2.2)
        ax.axvline(0, color=INK2, lw=1, ls="--")
        ax.set_title(title, fontsize=13, color=INK, fontweight="bold")
        ax.set_xlabel("Mức giảm WER khi di chuyển − khi đứng yên (điểm %)")
        f = lambda v: f"{v:+.2f}".replace(".", ",").replace("-", "−")
        ax.text(lo, ax.get_ylim()[1] * 0.93 if False else 1, "", fontsize=1)
        ax.annotate(f"2,5%: {f(lo)}", (lo, 0.92), xycoords=("data", "axes fraction"), ha="right", color=CROSS,
                    fontsize=11, xytext=(-4, 0), textcoords="offset points")
        ax.annotate(f"97,5%: {f(hi)}", (hi, 0.80), xycoords=("data", "axes fraction"), ha="left", color=CROSS,
                    fontsize=11, xytext=(4, 0), textcoords="offset points")
    axes[0].set_ylabel("Số lần lặp")
    save(fig, "bootstrap-motion.png")
    return result


if __name__ == "__main__":
    report = dict(acoustic=acoustic(), rir=rir_plot(), se=se_mask(), axes=axes_figure("axes.png"),
                  axes_bidir=axes_figure("axes-bidir.png", bidirectional=True), supervision=supervision(),
                  bootstrap=bootstrap())
    print(json.dumps(report, indent=1, ensure_ascii=False))
