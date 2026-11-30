"""CUSTOM noisy variant of the Track C clean mixtures (NOT an official SparseLibriMix/WHAM variant): clean official mixture + RIRS_NOISES point-source noise (first 30 sorted clips,
the spikes/prep_sparselibrimix.py recipe, prep_data.add_noise: RMS SNR over the whole mixture) at SNR dB, noise clip/offset seeded per mixture (independent of any system output).
References/sources stay the clean ones (SI-SDR and oracle-source rows therefore refer to the clean signals; oracle isolated sources are NOT noisy).
Usage: data/envs/prep/bin/python experiments/C_pixit/prep_noisy.py [SNR=5] -> data/silver/C/rirs{SNR}/ + data/silver/C/manifest_rirs{SNR}.jsonl (condition overlapNN_rirs{SNR})"""
import json, random, sys
from pathlib import Path

sys.path.insert(0, "spikes")
import prep_data as pd

snr = float(sys.argv[1]) if len(sys.argv) > 1 else 5.0; tag = f"rirs{int(snr)}"
noises = [pd.read(p) for p in sorted(Path("data/bronze/rirs_noises/RIRS_NOISES/pointsource_noises").glob("*.wav"))[:30]]; names = sorted(Path("data/bronze/rirs_noises/RIRS_NOISES/pointsource_noises").glob("*.wav"))[:30]
rows = []
for m in map(json.loads, open("data/silver/C/manifest.jsonl")):
    pd.rng = random.Random(f"C/{tag}/{m['id']}"); x = pd.read(m["audio"]); k = pd.rng.randrange(len(noises)); y, p = pd.add_noise(x, noises[k], snr); g, (y,) = pd.safe(y)
    out = Path(f"data/silver/C/{tag}") / (m["id"].replace("/", "__") + ".wav"); pd.write(out, y)
    cond = m["condition"].replace("_clean", f"_{tag}")
    rows.append(dict(m, id=m["id"].replace("_clean", f"_{tag}"), condition=cond, audio=str(out), clean_audio=m["audio"], provenance="custom-noisy-rirs", noise_file=names[k].name, snr_db=snr, noise_gain=g, **p))
Path(f"data/silver/C/manifest_{tag}.jsonl").write_text("\n".join(json.dumps(r) for r in rows) + "\n"); print(len(rows), "rows; gain<1 for", sum(r["noise_gain"] < 1 for r in rows))
