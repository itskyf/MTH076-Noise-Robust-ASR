"""Compound-condition two-speaker mixtures built from the isolated sources of data/silver/manifest.jsonl 'mix' rows -> data/silver/compound/ + manifest.jsonl.

Usage (cwd = repo root, torch + ffmpeg only):  <pixi dev python> spikes/prep_compound.py
Selection (deterministic, independent of any system output): the first 2 speaker pairs in sorted order of the 'mix' ids that exist at overlap 50 % (partial) and
100 % (full) -> 2 pairs x {50,100} % x SIR {-6,+6} dB = 8 mixtures, all with environmental noise at 5 dB SNR. Conditions: overlap{50|100}_snr5_sir{-6|6}.
Per mixture, in this order (all recorded in the manifest):
 1. reverb: each *active span* of s1/s2 (starts_s, durs_s) is convolved with its own RWCP RIR (channel 0; prep_data.add_reverb: direct path aligned with the dry
    signal, tail truncated to the dry length, output RMS = dry RMS). RIR pool = RWCP files whose measured C50 < 15 dB and length <= 1.6 s (the *_ane_* anechoic-room
    files have C50 ~ 27-42 dB and are excluded; the pool is computed here from the RIRs, 'c50_db'/'t20_s' are recorded; T20 is only an indicative estimate); two distinct RIRs per mixture drawn with a seeded Random.
 2. SIR: s2 is scaled so that sir_db = 10 log10(P1/P2) (P = mean power of the reverberant source over its own active span; negative = s1 weaker than s2).
 3. mixture s1+s2; RIRS_NOISES point-source noise (first 30 sorted clips; random clip/offset, tiled if short) added at 5 dB SNR (prep_data.add_noise: RMS of the whole
    speech mixture vs scaled noise).
 4. one common peak-safety gain (prep_data.safe: peak 0.95 if exceeded, else 1) applied to mix, s1, s2, noise and clean.
Outputs per mixture: _mix (noisy+reverberant), _s1/_s2 (reverberant, SIR-scaled, noise-free targets), _noise (scaled component), _clean (s1+s2).
"""
import json, random, sys
from pathlib import Path

import torch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prep_data as pd  # add_noise / add_reverb / safe / read / write / norm_text, not modified

SR, OUT = pd.SR, Path("data/silver/compound")
NOISE_PATHS = sorted(Path("data/bronze/rirs_noises").rglob("pointsource_noises/*.wav"))[:30]


def rir_stats(h):
    """C50 (dB) from the direct path on, plus a Schroeder-decay T20 extrapolated to 60 dB (indicative only)."""
    h = h[int(h.abs().argmax()):].double(); e = h ** 2
    edc = 10 * torch.log10(e.flip(0).cumsum(0).flip(0) / e.sum() + 1e-30)
    n50 = int(0.05 * SR); c50 = 10 * torch.log10(e[:n50].sum() / e[n50:].sum().clamp_min(1e-30))
    t20 = None
    if edc.min() <= -25:
        i5, i25 = int((edc <= -5).nonzero()[0]), int((edc <= -25).nonzero()[0])
        if i25 > i5:
            t = torch.arange(i5, i25, dtype=torch.double) / SR
            A = torch.stack([t, torch.ones_like(t)], 1); slope = torch.linalg.lstsq(A, edc[i5:i25, None]).solution[0, 0]
            t20 = float(-60 / slope)
    return round(float(c50), 1), None if t20 is None else round(t20, 3)


def active(x, n=160):  # 10 ms frames with any non-zero sample (padding is exact zeros)
    k = len(x) // n; return x[:k * n].view(k, n).abs().amax(1) > 0


def vad(x, n=160):  # within 30 dB of the source's 95th-percentile 10 ms level
    k = len(x) // n; d = 10 * torch.log10(x[:k * n].view(k, n).pow(2).mean(1) + 1e-12)
    return d > torch.quantile(d[d > -100], 0.95) - 30


def main():
    man = [json.loads(l) for l in Path("data/silver/manifest.jsonl").read_text().splitlines() if l.strip()]
    mix = {m["id"]: m for m in man if m["task"] == "mix"}
    pairs = sorted(i.rsplit("_ov", 1)[0] for i in mix if i.endswith("_ov050"))[:2]
    noises = [pd.read(p) for p in NOISE_PATHS]
    rirs = {}
    for p in sorted(Path("data/bronze/rirs_noises").rglob("RWCP*.wav")):
        h = pd.read(p, ch0=True); c50, t20 = rir_stats(h)
        if c50 < 15 and len(h) <= 1.6 * SR: rirs[p.name] = (h, c50, t20)
    print(len(rirs), "echoic RIRs in pool")
    rows = []
    for pair in pairs:
        for ov in (50, 100):
            src = mix[f"{pair}_ov{ov:03d}"]
            for sir in (-6, 6):
                cond = f"overlap{ov}_snr5_sir{sir}"; cid = f"compound/{cond}/{pair.split('/')[-1]}"
                rng = random.Random(cid)  # deterministic per mixture
                dry = [pd.read(p) for p in src["sources"]]
                T = len(dry[0]); spans = [(int(round(s * SR)), int(round((s + d) * SR))) for s, d in zip(src["starts_s"], src["durs_s"])]
                names = rng.sample(sorted(rirs), 2); wet, rir_meta = [], []
                for x, (a, b), nm in zip(dry, spans, names):
                    y, p = pd.add_reverb(x[a:b], rirs[nm][0]); z = torch.zeros(T); z[a:b] = y; wet.append(z)
                    rir_meta.append(dict(rir_file=nm, c50_db=rirs[nm][1], t20_s=rirs[nm][2], **p))
                pw = [w[a:b].pow(2).mean() for w, (a, b) in zip(wet, spans)]
                g2 = float((pw[0] / pw[1]).sqrt() / 10 ** (sir / 20))  # s2 gain giving 10log10(P1/P2) = sir
                s1, s2 = wet[0], wet[1] * g2
                speech = s1 + s2
                pd.rng = rng; ni = rng.randrange(len(noises)); y, p = pd.add_noise(speech, noises[ni], 5)
                g, (mixed, s1, s2, noise, clean) = pd.safe(y, s1, s2, y - speech, speech)
                # ---- achieved (measured from the generated files' content)
                a1, a2 = active(s1), active(s2); k = min(len(a1), len(a2)); both = a1[:k] & a2[:k]
                v1, v2 = vad(s1), vad(s2); kv = min(len(v1), len(v2)); vb = v1[:kv] & v2[:kv]; vu = v1[:kv] | v2[:kv]
                P = lambda x, m: x[:k * 160].view(k, 160)[m].pow(2).mean()  # mean power over the frames in mask m
                sir_ach = 10 * torch.log10(s1[spans[0][0]:spans[0][1]].pow(2).mean() / s2[spans[1][0]:spans[1][1]].pow(2).mean())
                sir_ov = 10 * torch.log10(P(s1, both) / P(s2, both)) if both.any() else None
                paths = {t: OUT / f"{pair.split('/')[-1]}_ov{ov:03d}_snr5_sir{sir}_{t}.wav" for t in ("mix", "s1", "s2", "noise", "clean")}
                for t, sig in zip(paths, (mixed, s1, s2, noise, clean)): pd.write(paths[t], sig)
                ovl = max(0.0, min(spans[0][1], spans[1][1]) - max(spans[0][0], spans[1][0])) / SR
                un = (max(spans[0][1], spans[1][1]) - min(spans[0][0], spans[1][0])) / SR
                rows.append(dict(id=cid, task="mix", lang="en", condition=cond, audio=str(paths["mix"]), sources=[str(paths["s1"]), str(paths["s2"])], clean_audio=str(paths["clean"]),
                                 noise_audio=str(paths["noise"]), dry_sources=src["sources"], source_manifest_id=src["id"], speakers=src["speakers"], utts=src["utts"],
                                 refs=src["refs"], refs_norm=src["refs_norm"], starts_s=src["starts_s"], durs_s=src["durs_s"],
                                 overlap_ratio=src["overlap_ratio"], overlap_s=src["overlap_s"], overlap_ratio_nominal_pct=ov,
                                 overlap_s_achieved=round(ovl, 3), overlap_ratio_achieved=round(ovl / un, 4),
                                 overlap_ratio_waveform_support=round(float(both.sum() / max(1, (a1[:k] | a2[:k]).sum())), 4),
                                 overlap_ratio_vad=round(float(vb.sum() / max(1, vu.sum())), 4),
                                 sir_db=sir, sir_def="10log10(P_s1/P_s2) over each source's active span, after reverb; negative = s1 weaker", sir_achieved_db=round(float(sir_ach), 2),
                                 sir_overlap_region_db=None if sir_ov is None else round(float(sir_ov), 2), s2_sir_gain=g2,
                                 snr_db=5, snr_achieved_db=round(float(20 * torch.log10(pd.rms(clean) / pd.rms(noise))), 2), snr_ref="rms of whole reverberant speech mixture vs scaled noise",
                                 noise_source="RIRS_NOISES/pointsource_noises", noise_file=NOISE_PATHS[ni].name, noise_offset=p["noise_offset"], noise_scale=p["noise_scale"] * g,
                                 rirs=rir_meta, rir_source="RWCP real_rirs_isotropic_noises, channel 0, direct path aligned", gain=g, clip_peak=round(float(mixed.abs().max()), 4),
                                 provenance="custom-compound", source="librispeech-test-clean"))
    (OUT / "manifest.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n")
    print(len(rows), "rows ->", OUT / "manifest.jsonl")


if __name__ == "__main__":
    main()
