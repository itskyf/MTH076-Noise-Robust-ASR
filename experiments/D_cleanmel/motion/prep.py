"""Build the paired moving-source conditions from the existing Track D manifest."""

import argparse
import json
import sys
from os.path import relpath
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, "spikes")
from cleanmel_motion import DIRECT, RADIUS, RT60, SPEEDS, SR, render
from prep_data import read

SNR = {"quiet": None, "env0": 0}
SOURCE = Path("data/silver/D")


def rms(x):
    return np.sqrt(np.mean(x**2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("split", choices=("dev", "test"))
    args = parser.parse_args()
    root = SOURCE / "motion" / args.split
    wav_dir = root / "wav_in"
    wav_dir.mkdir(parents=True, exist_ok=True)
    manifest = [json.loads(line) for line in (SOURCE / "manifest.jsonl").read_text().splitlines()]
    clean = sorted((r for r in manifest if r["condition"] == "clean" and r["split"] == args.split),
                   key=lambda r: r["utt"])
    clean = clean[::6][:2] if args.split == "dev" else clean
    assert len(clean) == (2 if args.split == "dev" else 84), len(clean)
    noises = {r["utt"]: r["noise_file"] for r in manifest if r["condition"] == "env_snr0"}
    rng = np.random.default_rng(20261212)
    rows, refmap = [], {}
    for clean_row in clean:
        uid = clean_row["utt"]
        source_path = SOURCE / "wav_in" / f"{clean_row['id']}.wav"
        dry, rate = sf.read(source_path)
        assert rate == SR and dry.ndim == 1 and rms(dry) > 0
        noise = np.resize(read(Path("data/bronze/ms_snsd") / noises[uid]).numpy().astype(float), len(dry))
        assert np.isfinite(noise).all() and rms(noise) > 0
        noise *= rms(dry) / rms(noise)
        phase = rng.uniform(0, 2 * np.pi)
        direction = int(rng.choice([-1, 1]))
        variants = []
        for label, speed in SPEEDS.items():
            wet = render(dry, phase, direction * speed)
            utterance_drr = 20 * np.log10(rms(DIRECT * dry) / rms(wet - DIRECT * dry))
            wet *= rms(dry) / rms(wet)
            for noise_label, snr in SNR.items():
                condition = f"{noise_label}_{label}"
                name = f"{condition}__{uid}"
                mixture = wet if snr is None else wet + noise
                snr_measured = None if snr is None else 20 * np.log10(rms(wet) / rms(mixture - wet))
                assert snr_measured is None or abs(snr_measured - snr) < 1e-6
                row = dict(clean_row, id=name, condition=condition, speed_mps=speed,
                           distance_m=RADIUS, nominal_rt60_s=RT60, phase_rad=phase,
                           direction=direction, noise_file=None if snr is None else noises[uid],
                           snr_db=snr_measured, utterance_drr_db=utterance_drr)
                variants.append((row, mixture))
        gain = min(1, 0.95 / max(np.max(np.abs(y)) for _, y in variants))
        for row, mixture in variants:
            signal = (mixture * gain).astype(np.float32)
            assert np.isfinite(signal).all() and np.max(np.abs(signal)) <= 0.950001
            sf.write(wav_dir / f"{row['id']}.wav", signal, SR, subtype="FLOAT")
            refmap[row["id"]] = relpath(source_path.with_suffix(""), wav_dir)
            rows.append(dict(row, gain=gain))
    (root / "manifest.jsonl").write_text("".join(json.dumps(row) + "\n" for row in rows))
    (root / "refmap.json").write_text(json.dumps(refmap))
    (root / "names.txt").write_text("".join(row["id"] + "\n" for row in rows))
    print(f"{len(rows)} inputs from {len(clean)} utterances in {root}")


if __name__ == "__main__":
    main()
