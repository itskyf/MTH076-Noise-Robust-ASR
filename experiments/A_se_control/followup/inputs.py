"""Freeze paired VIVOS inputs, or index the restored English replay waveforms."""
import gzip
import hashlib
import io
import json
import random
import re
import sys
import tarfile
from collections import defaultdict
from pathlib import Path
from unicodedata import category, normalize

import numpy as np
import soundfile as sf
from scipy.signal import correlate, correlation_lags

DATA = Path("data/silver/A/followup")
GOLD = Path("data/gold/A/followup")
SR = 16000
SEED = 20261130
VIVOS_REV = "3cbfb2502e5e84776b4b778b020a09759f723f52"
VIVOS_SHA = "147477f7a7702cbafc2ee3808d1c142989d0dbc8d9fce8e07d5f329d5119e4ca"
PROMPTS_SHA = "c2e72704d07041077a2a11b42be0128ecae8c33b5976305f2ea38b96297bcf9b"
EN_NOISY = ("gnoise.4", "env_noise_wham.4", "env_noise.4")


def vi_norm(text):
    text = normalize("NFC", text).lower()
    return " ".join("".join(" " if category(c)[0] == "P" else c for c in text).split())


def lines(path):
    with Path(path).open(encoding="utf-8") as file:
        return [json.loads(line) for line in file if line.strip()]


def dump(path, rows):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".part")
    tmp.write_text("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows), encoding="utf-8")
    tmp.replace(path)


def audio(path, dtype="float32"):
    x, rate = sf.read(path, dtype=dtype)
    assert rate == SR and x.ndim == 1 and np.isfinite(x).all() and 512 <= len(x) <= 30 * SR, path
    return x


def sample_hash(x):
    return hashlib.sha256(np.asarray(x, dtype="<f4").tobytes()).hexdigest()


def digest(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def write(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    sf.write(path, x, SR, subtype="FLOAT")
    return str(path)


def lag(a, b):
    corr = correlate(a, b, mode="full", method="fft")
    lags = correlation_lags(len(a), len(b))
    valid = np.abs(lags) <= 1600
    return int(lags[valid][np.argmax(corr[valid])])


def vi():
    dst = DATA / "vivos"
    manifest = DATA / "vi.jsonl"
    if manifest.exists():
        raise FileExistsError(f"Frozen manifest already exists: {manifest}")
    assert vi_norm("  ĐA\u0301, mèo! 21 ") == "đá mèo 21"
    old_c = Path("data/silver/C/vi_transfer_redirect")
    archive, prompts = old_c / "vivos.tar.gz", old_c / "prompts-test.txt.gz"
    assert digest(archive) == VIVOS_SHA and digest(prompts) == PROMPTS_SHA
    with gzip.open(prompts, "rt", encoding="utf-8-sig") as file:
        refs = dict(line.strip().split(maxsplit=1) for line in file if line.strip())
    prior = set()
    hits = {}
    pattern = re.compile(rb"\bVIVOS(?:DEV|SPK)\d+_[A-Z]?\d+\b", re.I)
    for root in ("data/silver", "data/gold", "experiments", "spikes"):
        for p in sorted(Path(root).rglob("*")):
            if any(part == "followup" for part in p.parts) or p.suffix not in {".jsonl", ".json", ".csv", ".tsv", ".md"}:
                continue
            ids = {uid.decode().upper() for uid in pattern.findall(p.read_bytes())}
            if ids:
                prior |= ids
                hits[str(p)] = sorted(ids)
    c_ids = {uid for split in ("smoke", "eval") for row in lines(old_c / f"vi_{split}.jsonl") for uid in row["source_ids"]}
    assert len(c_ids) == 34 and c_ids <= prior
    members = set()
    by = defaultdict(dict)
    with tarfile.open(archive, "r|gz") as tar:
        for member in tar:
            path = Path(member.name)
            if path.parts[:3] != ("vivos", "test", "waves") or path.suffix != ".wav" or not member.isfile():
                continue
            uid, speaker = path.stem, path.parent.name
            assert uid not in members and uid.split("_", 1)[0] == speaker
            members.add(uid)
            if uid in prior:
                continue
            original = tar.extractfile(member).read()
            info = sf.info(io.BytesIO(original))
            assert info.channels == 1 and info.samplerate == SR
            if 2.7 <= info.duration <= 8:
                by[speaker][uid] = original
    assert members == set(refs) and len(members) == 760 and len(by) == 19

    rng = random.Random(SEED)
    speakers = sorted(by)
    rng.shuffle(speakers)
    noise_files = []
    for p in sorted(Path("data/bronze/rirs_noises/RIRS_NOISES/pointsource_noises").glob("*.wav")):
        info = sf.info(p)
        if info.samplerate == SR and info.duration >= 8:
            noise_files.append(p)
    assert len(noise_files) >= 104
    rng.shuffle(noise_files)
    rows = []
    for i, speaker in enumerate(speakers):
        split = "dev" if i < 5 else "test"
        for uid in rng.sample(sorted(by[speaker]), 4 if split == "dev" else 6):
            original = by[speaker][uid]
            clean = audio(io.BytesIO(original), "float64")
            source_seed = rng.getrandbits(64)
            white = np.random.default_rng(source_seed).standard_normal(len(clean))
            for noise_file in noise_files:
                info = sf.info(noise_file)
                start = rng.randrange(info.frames - len(clean) + 1)
                noise, sr = sf.read(noise_file, start=start, frames=len(clean), dtype="float64", always_2d=True)
                env = noise[:, 0]
                assert sr == SR and len(env) == len(clean)
                if np.sqrt(np.mean(env ** 2)) > 1e-5:
                    noise_files.remove(noise_file)
                    break
            else:
                raise ValueError("No unused non-silent environmental interval")
            noises = [n * np.linalg.norm(clean) / np.linalg.norm(n) for n in (white, env)]
            gain = min(1.0, 0.95 / max(np.abs(x).max() for x in [clean, *noises, *(clean + n for n in noises)]))
            s = (clean * gain).astype("float32")
            clean_path = write(dst / "clean" / f"{uid}.wav", s)
            base = dict(id=uid, speaker=speaker, split=split, ref=refs[uid], ref_norm=vi_norm(refs[uid]),
                        clean=clean_path, clean_hash=sample_hash(s), source_sha256=hashlib.sha256(original).hexdigest(),
                        gain=gain, samples=len(s), lang="vi")
            rows.append(dict(base, cfg="clean", raw=clean_path, raw_hash=sample_hash(s)))
            for cfg, n, meta in zip(("white0", "rirs0"), noises, ({"gaussian_seed": source_seed},
                  {"noise_file": str(noise_file), "noise_source_sha256": digest(noise_file), "noise_offset": start}), strict=True):
                n = (gain * n).astype("float32")
                y = s + n
                assert np.abs(y).max() <= 0.950001 and np.isfinite(y).all()
                snr = float(20 * np.log10(np.linalg.norm(s.astype("float64")) / np.linalg.norm(n.astype("float64"))))
                assert abs(snr) < 1e-5
                rows.append(dict(base, cfg=cfg, raw=write(dst / cfg / f"{uid}.wav", y),
                                 noise=write(dst / cfg / f"{uid}_noise.wav", n),
                                 snr_db=snr, raw_hash=sample_hash(y), noise_hash=sample_hash(n), **meta))
    assert len(rows) == 312 and not ({r["id"] for r in rows} & prior)
    dump(manifest, rows)
    proof = dict(revision=VIVOS_REV, archive_sha256=VIVOS_SHA, prompts_sha256=PROMPTS_SHA, seed=SEED,
                 official_sources=len(members), official_speakers=len(by), prior_matches=hits,
                 excluded_vivos=sorted(members & prior),
                 dev=sorted({r["speaker"] for r in rows if r["split"] == "dev"}),
                 test=sorted({r["speaker"] for r in rows if r["split"] == "test"}),
                 previous_speaker_overlap=sorted(set(speakers) & {uid.split("_", 1)[0] for uid in members & prior}))
    GOLD.mkdir(parents=True, exist_ok=True)
    (GOLD / "vi_selection.json").write_text(json.dumps(proof, indent=2))
    print(f"VIVOS {len(rows)} rows, {len(members & prior)} previously used sources excluded")


def en(configs, name="en"):
    rows = []
    for r in lines("data/silver/A/manifest_sel.jsonl"):
        uid = r["id"]
        spk, chapter, _ = uid.split("-")
        clean = DATA / "srb" / "clean" / f"{uid}.wav"
        flac = Path("data/bronze/librispeech/x_A/LibriSpeech/test-clean") / spk / chapter / f"{uid}.flac"
        s, original = audio(clean, "float64"), audio(flac, "float64")
        assert s.shape == original.shape and np.array_equal(s, original)
        base = dict(id=uid, speaker=r["speaker"], split=r["split"], ref=r["text"],
                    clean=str(clean), clean_hash=sample_hash(s), original_sha256=digest(flac),
                    samples=len(s), lang="en")
        rows.append(dict(base, cfg="clean", raw=str(clean), raw_hash=sample_hash(s)))
        for config in configs:
            raw = DATA / "srb" / config / f"{uid}.wav"
            y = audio(raw, "float64")
            assert s.shape == y.shape
            n = y - s
            rows.append(dict(base, cfg=config, raw=str(raw), raw_hash=sample_hash(y),
                             clip_samples=int(np.sum(np.abs(y) >= 0.9999)), peak=float(np.max(np.abs(y))),
                             snr_db=float(20 * np.log10(np.linalg.norm(s) / np.linalg.norm(n))),
                             clean_lag=lag(y, s), clean_regression_gain=float(y @ s / (s @ s))))
    dump(DATA / f"{name}.jsonl", rows)
    print(name, len(rows), "indexed rows")


if __name__ == "__main__":
    if sys.argv[1] == "vi":
        vi()
    else:
        en(sys.argv[2:] or EN_NOISY, sys.argv[1])
