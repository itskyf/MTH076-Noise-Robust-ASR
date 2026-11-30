"""Single-speaker compound-corruption set (for ASR front-end/robust-model tests): 8 clean LibriSpeech utterances (en) and 8 FLEURS-vi utterances from data/silver/manifest.jsonl,
each corrupted by chaining RWCP reverb (real RIR) -> additive RIRS point-source noise at 0 dB SNR -> telephone-like band-limit (300-3400 Hz biquad via ffmpeg) -> hard clipping at 0.5 of peak.
Fixed seed (2); every parameter recorded in data/silver/compound_single/manifest.jsonl (task=single, condition=compound_rev_noise0_bp_clip). Usage: python spikes/prep_compound_single.py"""
import json, random, subprocess
from pathlib import Path

import torch

import prep_data as P

rng = random.Random(2); P.rng = rng
noise_paths = sorted((P.BRONZE / "rirs_noises").rglob("pointsource_noises/*.wav"))[:30]; noises = [P.read(p) for p in noise_paths]
rir_paths = sorted((P.BRONZE / "rirs_noises").rglob("RWCP*.wav")); rirs = [P.read(p, ch0=True) for p in rir_paths]
rows = [json.loads(l) for l in open("data/silver/manifest.jsonl")]
out, d = [], P.SILVER / "compound_single"
for r in rows:
    if r["task"] != "single" or r["condition"] != "clean": continue
    x = P.read(r["audio"]); ri = rng.randrange(len(rirs)); y, p1 = P.add_reverb(x, rirs[ri])
    ni = rng.randrange(len(noises)); y, p2 = P.add_noise(y, noises[ni], 0)
    tmp = d / "_tmp.wav"; P.write(tmp, y / max(float(y.abs().max()), 1e-6) * 0.9)
    bp = subprocess.run(["ffmpeg", "-v", "error", "-i", str(tmp), "-af", "highpass=f=300,lowpass=f=3400", "-f", "f32le", "-ac", "1", "-ar", "16000", "-"], capture_output=True, check=True).stdout
    z = torch.frombuffer(bytearray(bp), dtype=torch.float32).clone(); thr = 0.5 * float(z.abs().max()); z = z.clamp(-thr, thr); z = z / float(z.abs().max()) * 0.9
    path = d / r["lang"] / f"{Path(r['audio']).stem}.wav"; P.write(path, z)
    out.append({**{k: r[k] for k in ("lang", "ref", "ref_norm", "source")}, "id": f"compound_single/{r['lang']}/{Path(r['audio']).stem}", "task": "single", "condition": "compound_rev_noise0_bp_clip", "audio": str(path),
                "clean_audio": r["audio"], "rir_file": rir_paths[ri].name, "noise_file": noise_paths[ni].name, "snr_db": 0, "bandpass_hz": [300, 3400], "clip_frac_of_peak": 0.5, **p1, **p2})
(d / "_tmp.wav").unlink(missing_ok=True); (d / "manifest.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in out) + "\n"); print(len(out), "->", d)
