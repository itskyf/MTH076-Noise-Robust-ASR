"""Colab spike for single-channel time-varying reverberation at fixed distance."""

import json
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.ndimage import map_coordinates, spline_filter
from scipy.signal import fftconvolve

SR = 16000
C = 343.0
RADIUS = 1.5
ROOM = np.array([6.0, 5.0, 3.2])
MIC = np.array([2.4, 2.1, 1.4])
RT60 = 0.45
HOP = 80
SPEEDS = {"static": 0.0, "slow": 0.5, "fast": 1.5}
DIRECT = 1 / RADIUS


def late_rir():
    # shortcut: the diffuse tail is shared across poses, revisit for real-room transfer.
    t = np.arange(int(RT60 * SR)) / SR
    tail = np.random.default_rng(20261212).standard_normal(len(t))
    tail *= np.exp(-np.log(1000) * t / RT60) * np.minimum(t / 0.005, 1)
    return np.pad(DIRECT * tail / np.linalg.norm(tail), (int(0.04 * SR), 0))


def early_paths(t, midpoint, phase, speed):
    """First-order shoebox image sources at emission time t (seconds)."""
    angle = phase + speed * (t - midpoint) / RADIUS
    source = MIC + RADIUS * np.column_stack((np.cos(angle), np.sin(angle), np.zeros(len(t))))
    distances = []
    for axis in range(3):
        for wall in (0.0, ROOM[axis]):
            image = source.copy()
            image[:, axis] = 2 * wall - source[:, axis]
            distances.append(np.linalg.norm(image - MIC, axis=1))
    distance = np.array(distances)
    gains = 1 / distance
    gains *= (DIRECT / np.sqrt(2)) / np.linalg.norm(gains, axis=0)
    return (distance - RADIUS) * SR / C, gains


def render(x, phase, speed, hop=HOP):
    """Align the direct path to dry audio and evaluate each reflection at its emission time."""
    samples = np.arange(len(x))
    knots = np.arange(-int(0.04 * SR), len(x) + hop, hop)
    delay, gains = early_paths(knots / SR, (len(x) - 1) / (2 * SR), phase, speed)
    coefficients = spline_filter(np.pad(x, 16), order=3)
    y = DIRECT * x + fftconvolve(x, late_rir())[:len(x)]
    for d, g in zip(delay, gains, strict=True):
        emission = samples - np.interp(samples, knots, d)
        # Two refinements solve t_receive = t_emit + excess_delay(t_emit).
        for _ in range(2):
            emission = samples - np.interp(emission, knots, d)
        values = map_coordinates(coefficients, [emission + 16], order=3,
                                 prefilter=False, mode="constant")
        y += np.interp(emission, knots, g) * values
    return y


def self_check(x):
    impulse = np.zeros(SR)
    impulse[0] = 1
    drr, t20 = [], []
    for phase in np.linspace(0, 2 * np.pi, 24, endpoint=False):
        h = render(impulse, phase, 0)
        drr.append(10 * np.log10(h[0] ** 2 / np.sum(h[1:] ** 2)))
        decay = 10 * np.log10(np.maximum(np.cumsum(h[::-1] ** 2)[::-1], 1e-30) / (h @ h))
        mask = (decay < -5) & (decay > -25)
        t20.append(-60 / np.polyfit(np.flatnonzero(mask) / SR, decay[mask], 1)[0])
    static = render(x, 0.3, 0)
    convolution = fftconvolve(x, render(impulse, 0.3, 0))[:len(x)]
    moving = render(x, 0.3, SPEEDS["fast"])
    fine = render(x, 0.3, SPEEDS["fast"], hop=1)
    metrics = {
        "static_convolution_relative_rmse": np.linalg.norm(static - convolution) / np.linalg.norm(static),
        "fast_samplewise_relative_rmse": np.linalg.norm(moving - fine) / np.linalg.norm(fine),
        "fast_vs_static_relative_rmse": np.linalg.norm(moving - static) / np.linalg.norm(static),
        "snapshot_drr_db": [min(drr), max(drr)],
        "snapshot_t20_s": [min(t20), max(t20)],
    }
    assert metrics["static_convolution_relative_rmse"] < 1e-4, metrics
    assert metrics["fast_samplewise_relative_rmse"] < 0.01, metrics
    assert metrics["fast_vs_static_relative_rmse"] > 0.05, metrics
    assert np.ptp(drr) < 1 and np.ptp(t20) < 0.03, metrics
    return metrics


def main():
    root = Path("data/silver/D")
    rows = [json.loads(line) for line in (root / "manifest.jsonl").read_text().splitlines()]
    checks = {}
    for row in [r for r in rows if r["split"] == "dev" and r["condition"] == "clean"][::6]:
        x, sr = sf.read(root / "wav_in" / f"{row['id']}.wav")
        assert sr == SR and x.ndim == 1
        checks[row["utt"]] = self_check(x)
    assert len(checks) == 6, len(checks)
    out = Path("data/gold/cleanmel")
    out.mkdir(parents=True, exist_ok=True)
    (out / "motion_spike.json").write_text(json.dumps(checks, indent=2) + "\n")
    print(json.dumps(checks, indent=2))


if __name__ == "__main__":
    main()
