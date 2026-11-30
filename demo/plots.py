"""Vẽ từ waveform và feature đã lưu, dùng chung thang màu trong mỗi phép so sánh."""

from pathlib import Path

import numpy as np
from matplotlib.backends.backend_agg import FigureCanvasAgg
from matplotlib.figure import Figure
from scipy.signal import spectrogram

RATE = 16000
FIGURE_BG = "#f7fbfa"
INK = "#173c40"


def save_figure(fig: Figure, path: Path):
    FigureCanvasAgg(fig).print_png(path)


def spectrograms(path: Path, waves: list[tuple[str, np.ndarray]]):
    fig = Figure(
        figsize=(9, (len(waves) + 1) // 2 * 2.65),
        dpi=135,
        layout="constrained",
        facecolor=FIGURE_BG,
    )
    grid = fig.subplots(
        (len(waves) + 1) // 2, 2, squeeze=False, sharex=True, sharey=True
    )
    for ax, (label, wave) in zip(grid.flat, waves):
        freq, times, power = spectrogram(
            wave, RATE, window="hann", nperseg=512, noverlap=384, scaling="spectrum"
        )
        image = ax.pcolormesh(
            times,
            freq / 1000,
            10 * np.log10(np.maximum(power, 1e-12)),
            vmin=-90,
            vmax=-20,
            cmap="magma",
        )
        ax.set_title(label, loc="left", color=INK)
    for ax in list(grid.flat)[len(waves) :]:
        ax.set_visible(False)
    fig.supxlabel("Thời gian (giây)", color=INK)
    fig.supylabel("Tần số (kHz)", color=INK)
    fig.colorbar(image, ax=list(grid.flat)[: len(waves)], label="dBFS (công suất phổ)")
    save_figure(fig, path)


def input_gain(wave: np.ndarray) -> float:
    """Hệ số đưa waveform đầu vào về peak −3 dB (X_norm của CleanMel)."""
    return 10 ** (-3 / 20) / float(np.max(np.abs(wave)))


def logmel(wave: np.ndarray, gain: float) -> np.ndarray:
    """ln-Mel theo quy ước CleanMel (n_fft 512, hop 128, 80 bin); không bit-for-bit frontend ESPnet."""
    from librosa.feature import melspectrogram

    wave = wave * gain
    power = melspectrogram(
        y=wave,
        sr=RATE,
        n_fft=512,
        hop_length=128,
        pad_mode="reflect",
        n_mels=80,
        fmax=8000,
    )
    return np.log(np.maximum(power, 1e-5))


def mel_panel(path: Path, mel: np.ndarray, vmax: float):
    """Một panel log-Mel; mọi panel của cùng sample dùng chung thang màu (vmin, vmax)."""
    fig = Figure(figsize=(4.4, 2.1), dpi=135, layout="constrained", facecolor=FIGURE_BG)
    ax = fig.subplots()
    ax.imshow(
        mel,
        origin="lower",
        aspect="auto",
        vmin=np.log(1e-5),
        vmax=vmax,
        interpolation="nearest",
        extent=(0, mel.shape[1] * 128 / RATE, 0, 80),
        cmap="magma",
    )
    ax.set_xlabel("Thời gian (giây)", fontsize=8)
    ax.set_ylabel("Bin Mel", fontsize=8)
    ax.tick_params(labelsize=8)
    save_figure(fig, path)


def timeline(path: Path, turns: list[tuple], duration: float):
    speakers = sorted({speaker for _, _, speaker in turns})
    if not speakers:
        return
    fig = Figure(
        figsize=(8, 1.2 + 0.26 * len(speakers)),
        dpi=135,
        layout="constrained",
        facecolor=FIGURE_BG,
    )
    ax = fig.subplots()
    for row, speaker in enumerate(speakers):
        intervals = [
            (start, end - start)
            for start, end, label in turns
            if label == speaker and end > start
        ]
        ax.broken_barh(intervals, (row - 0.32, 0.64), facecolors="#16827a")
    ax.set_xlim(0, max(duration, max(end for _, end, _ in turns)))
    ax.set_yticks(range(len(speakers)), speakers)
    ax.axvline(
        duration, color="#805324", linestyle=":", linewidth=1.25, label="Kết thúc audio"
    )
    ax.legend(
        loc="upper center", bbox_to_anchor=(0.5, -0.34), frameon=False, fontsize=8
    )
    ax.set_xlabel("Thời gian (giây)")
    ax.grid(axis="x", alpha=0.25)
    ax.invert_yaxis()
    save_figure(fig, path)
