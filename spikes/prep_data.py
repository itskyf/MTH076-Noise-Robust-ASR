"""Build the spike evaluation set: bronze (raw downloads) -> silver (wavs + manifest.jsonl).

torch + ffmpeg only (no numpy/soundfile). Usage: python spikes/prep_data.py   (cwd = repo root)
Conditions: clean / noise@{0,5,10}dB / reverb (single speaker, en LibriSpeech + vi FLEURS) and
LibriMix-style two-speaker mixtures (LibriSpeech test-clean, 0/25/50/100% overlap, SIR 0 dB).
Noise = RIRS_NOISES point-source noises (MUSAN is 11 GB with music first; skipped), RIR = RWCP real RIRs.
"""
import csv, json, random, re, subprocess, tarfile
from pathlib import Path

import torch

SR = 16000
BRONZE, SILVER = Path("data/bronze"), Path("data/silver")
rng = random.Random(0)


def read(path_or_bytes, ch0=False):
    src = ["-i", str(path_or_bytes)] if not isinstance(path_or_bytes, bytes) else ["-i", "pipe:0"]
    p = subprocess.run(["ffmpeg", "-v", "error", *src, *(["-af", "pan=mono|c0=c0"] if ch0 else ["-ac", "1"]), "-ar", str(SR), "-f", "f32le", "-"],  # RWCP RIRs are 30-ch: use ch 0
                       input=path_or_bytes if isinstance(path_or_bytes, bytes) else None, capture_output=True, check=True)
    return torch.frombuffer(bytearray(p.stdout), dtype=torch.float32).clone()


def write(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (x.clamp(-1, 1) * 32767).round().to(torch.int16).contiguous()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0", str(path)],
                   input=bytes(pcm.untyped_storage()), check=True)


rms = lambda x: x.pow(2).mean().sqrt().clamp_min(1e-9)


def safe(*xs):
    """Common gain so the loudest signal peaks at 0.95; returns (gain, scaled xs)."""
    g = min(1.0, 0.95 / max(x.abs().max().item() for x in xs))
    return g, [x * g for x in xs]


def add_noise(x, noise, snr_db):
    off = rng.randrange(max(1, len(noise) - len(x))) if len(noise) > len(x) else 0
    n = noise[off:off + len(x)]
    if len(n) < len(x):
        n = n.repeat(len(x) // len(n) + 1)[:len(x)]
    scale = rms(x) / rms(n) / 10 ** (snr_db / 20)
    return x + n * scale, dict(noise_offset=off, noise_scale=scale.item())


def add_reverb(x, rir):
    d = int(rir.abs().argmax())
    n = len(x) + len(rir)
    y = torch.fft.irfft(torch.fft.rfft(x, n) * torch.fft.rfft(rir / rir.norm(), n), n)[d:d + len(x)]  # keep direct path aligned with dry
    return y * (rms(x) / rms(y)), dict(rir_direct_idx=d)


def norm_text(s):
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s']", " ", s.lower().replace("-", " "))).strip()


# ---------- LibriSpeech: stream test-clean, keep 8 speakers (4F/4M) x first 10 utterances ----------
def librispeech(n_per_spk=10):
    tgz, spk_sex, want, flacs, trans = BRONZE / "librispeech/test-clean.tar.gz", {}, None, {}, {}
    with tarfile.open(tgz, "r|gz") as t:
        for m in t:
            if m.name.endswith("SPEAKERS.TXT"):
                for l in t.extractfile(m).read().decode().splitlines():
                    f = [c.strip() for c in l.split("|")]
                    if len(f) >= 3 and f[2] == "test-clean": spk_sex[f[0]] = f[1]
                F = sorted(s for s, x in spk_sex.items() if x == "F")[:: 2][:4]
                M = sorted(s for s, x in spk_sex.items() if x == "M")[:: 2][:4]
                want = F + M
            elif want and m.isfile() and len(Path(m.name).parts) >= 4:
                spk = Path(m.name).parts[-3]
                if spk not in want: continue
                if m.name.endswith(".trans.txt"):
                    for l in t.extractfile(m).read().decode().splitlines():
                        k, _, txt = l.partition(" "); trans[k] = txt
                elif m.name.endswith(".flac") and sum(k.startswith(spk + "-") for k in flacs) < n_per_spk:
                    flacs[Path(m.name).stem] = t.extractfile(m).read()
    return spk_sex, want, flacs, trans


def main():
    manifest = []
    noise_paths = sorted((BRONZE / "rirs_noises").rglob("pointsource_noises/*.wav"))[:30]
    noises, noise_names = [read(p) for p in noise_paths], [p.name for p in noise_paths]
    rir_paths = sorted((BRONZE / "rirs_noises").rglob("RWCP*.wav"))
    rirs = [read(p, ch0=True) for p in rir_paths]
    print(len(noises), "noises", len(rirs), "rirs")

    # ---- gather clean utterances: (id, lang, wav, ref_raw, meta)
    spk_sex, want, flacs, trans = librispeech()
    en = {}  # spk -> list of (uid, wav, text) with 4-10 s
    for uid, b in sorted(flacs.items()):
        w = read(b)
        if 4 * SR <= len(w) <= 10 * SR: en.setdefault(uid.split("-")[0], []).append((uid, w, trans[uid]))
    spks = [s for s in want if len(en.get(s, [])) >= 2]
    print("en speakers", spks)
    singles = [("en", en[s][0][0], en[s][0][1], en[s][0][2], dict(speaker=s, sex=spk_sex[s], source="librispeech-test-clean")) for s in spks]
    vi_tsv = BRONZE / "fleurs/vi_vn/test.tsv"
    seen = set()
    for r in csv.reader(vi_tsv.read_text().splitlines(), delimiter="\t", quoting=csv.QUOTE_NONE):
        f = BRONZE / "fleurs/vi_vn/test" / r[1]
        if f.exists() and r[3] not in seen and len([s for s in singles if s[0] == "vi"]) < 8:
            seen.add(r[3]); w = read(f)
            singles.append(("vi", r[1][:-4], w, r[3], dict(sex=r[6], source="fleurs-vi_vn-test", ref_raw=r[2])))

    # ---- single-speaker conditions
    for lang, uid, w, text, meta in singles:
        conds = [("clean", w, {})]
        for snr in (0, 5, 10):
            ni = rng.randrange(len(noises)); y, p = add_noise(w, noises[ni], snr)
            conds.append((f"noise_snr{snr}", y, dict(noise_file=noise_names[ni], snr_db=snr, **p)))
        ri = rng.randrange(len(rirs)); y, p = add_reverb(w, rirs[ri])
        conds.append(("reverb", y, dict(rir_file=rir_paths[ri].name, **p)))
        for cond, y, p in conds:
            g, (y,) = safe(y)
            path = SILVER / lang / cond / f"{uid}.wav"; write(path, y)
            manifest.append(dict(id=f"{lang}/{cond}/{uid}", task="single", lang=lang, condition=cond, audio=str(path),
                                 ref=text, ref_norm=norm_text(text), clean_audio=str(SILVER / lang / "clean" / f"{uid}.wav"),
                                 gain=g, **meta, **p))

    # ---- harder noise (added after the original loop so earlier rng draws/files are unchanged)
    rng.seed(1)
    for lang, uid, w, text, meta in singles:
        for snr in (-5, -10):
            ni = rng.randrange(len(noises)); y, p = add_noise(w, noises[ni], snr)
            g, (y,) = safe(y); cond = f"noise_snr{snr}"
            path = SILVER / lang / cond / f"{uid}.wav"; write(path, y)
            manifest.append(dict(id=f"{lang}/{cond}/{uid}", task="single", lang=lang, condition=cond, audio=str(path), ref=text,
                                 ref_norm=norm_text(text), clean_audio=str(SILVER / lang / "clean" / f"{uid}.wav"), gain=g, **meta,
                                 noise_file=noise_names[ni], snr_db=snr, **p))

    # ---- two-speaker mixtures (LibriMix-style, controlled overlap); each pair uses *second* utterance of both speakers
    pairs = [(spks[i], spks[(i + 1 + (i // 4)) % len(spks)]) for i in range(len(spks))][:6]
    for a, b in pairs:
        (ua, wa, ta), (ub, wb, tb) = en[a][1], en[b][1]
        for ov in (0.0, 0.25, 0.5, 1.0):
            overlap = int(ov * min(len(wa), len(wb)))
            off_b = len(wa) - overlap  # speaker B starts so that 'overlap' samples coincide with the tail of A
            T = off_b + len(wb) if ov < 1.0 else max(len(wa), len(wb))
            if ov == 1.0: off_b = 0
            sa, sb = torch.zeros(T), torch.zeros(T)
            wb_s = wb * (rms(wa) / rms(wb))  # SIR 0 dB (whole-utterance RMS)
            sa[:len(wa)], sb[off_b:off_b + len(wb)] = wa, wb_s
            g, (mix, sa, sb) = safe(sa + sb, sa, sb)
            mid = f"mix/{a}-{b}_ov{int(ov * 100):03d}"
            for tag, sig in (("mix", mix), ("s1", sa), ("s2", sb)): write(SILVER / f"{mid}_{tag}.wav", sig)
            manifest.append(dict(id=mid, task="mix", lang="en", condition=f"overlap{int(ov * 100)}", audio=str(SILVER / f"{mid}_mix.wav"),
                                 sources=[str(SILVER / f"{mid}_s1.wav"), str(SILVER / f"{mid}_s2.wav")],
                                 speakers=[a, b], utts=[ua, ub], refs=[ta, tb], refs_norm=[norm_text(ta), norm_text(tb)],
                                 starts_s=[0.0, off_b / SR], durs_s=[len(wa) / SR, len(wb) / SR], overlap_ratio=ov,
                                 overlap_s=overlap / SR, sir_db=0.0, gain=g, source="librispeech-test-clean"))
    SILVER.mkdir(exist_ok=True, parents=True)
    (SILVER / "manifest.jsonl").write_text("\n".join(json.dumps(m, ensure_ascii=False) for m in manifest) + "\n")
    from collections import Counter
    print(Counter((m["lang"], m["condition"]) for m in manifest))


if __name__ == "__main__":
    main()
