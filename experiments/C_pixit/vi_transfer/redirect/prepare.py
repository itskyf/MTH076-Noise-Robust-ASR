"""Freeze VIVOS speaker pairs or matched English RIRS +5/0 dB stimuli.

Run from repo root: data/envs/prep/bin/python experiments/C_pixit/vi_transfer/redirect/prepare.py vi|en
"""

import gzip
import hashlib
import io
import json
import random
import re
import sys
import tarfile
from itertools import product
from pathlib import Path

import numpy as np
import soundfile as sf

C = Path("data/silver/C")
OUT = C / "vi_transfer_redirect"
SR = 16000
REVISION = "3cbfb2502e5e84776b4b778b020a09759f723f52"
SEED = 20261130


def dump(path, rows):
    path.write_text("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows))


def audio(path):
    x, sr = sf.read(path, dtype="float32")
    assert sr == SR and x.ndim == 1 and np.isfinite(x).all(), path
    return x


def write(path, signal):
    assert np.isfinite(signal).all() and np.abs(signal).max() < 1
    sf.write(path, signal, SR, subtype="FLOAT")
    return str(path)


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def vi():
    archive = OUT / "vivos.tar.gz"
    prompts = OUT / "prompts-test.txt.gz"
    assert (
        digest(archive)
        == "147477f7a7702cbafc2ee3808d1c142989d0dbc8d9fce8e07d5f329d5119e4ca"
    )
    assert (
        digest(prompts)
        == "c2e72704d07041077a2a11b42be0128ecae8c33b5976305f2ea38b96297bcf9b"
    )
    with gzip.open(prompts, "rt", encoding="utf-8-sig") as f:
        refs = dict(s.split(maxsplit=1) for s in f if s.strip())
    prior = set()
    for path in Path("data/silver").rglob("*.jsonl"):
        if OUT not in path.parents:
            prior.update(
                re.findall(
                    r"\bVIVOS(?:DEV|SPK)\d+_[A-Z]?\d+\b",
                    path.read_text(),
                    re.IGNORECASE,
                )
            )
    by = {}
    members = set()
    with tarfile.open(archive, "r|gz") as tar:
        for member in tar:
            path = Path(member.name)
            if (
                path.parts[:3] != ("vivos", "test", "waves")
                or not member.isfile()
                or path.suffix != ".wav"
            ):
                continue
            uid, spk = path.stem, path.parent.name
            assert uid.split("_", 1)[0] == spk and uid not in members, uid
            members.add(uid)
            if uid in prior or uid not in refs:
                continue
            data = tar.extractfile(member).read()
            info = sf.info(io.BytesIO(data))
            assert info.samplerate == SR and info.channels == 1, uid
            if 2.7 <= info.duration <= 8:
                by.setdefault(spk, []).append((uid, info.frames, data))
    assert members == set(refs) and len(members) == 760 and len(by) == 19, (
        len(members),
        len(refs),
        len(by),
    )
    rng = random.Random(SEED)
    speakers = sorted(by)
    rng.shuffle(speakers)
    manifests = {"smoke": [], "eval": []}
    dest = OUT / "vi"
    dest.mkdir(parents=True, exist_ok=True)
    for p in range(9):
        pair = speakers[2 * p : 2 * p + 2]
        split = "smoke" if p == 0 else "eval"
        candidates = sorted(
            (a, b)
            for a, b in product(*(by[s] for s in pair))
            if abs(a[1] - b[1]) <= 0.9 * SR
            and refs[a[0]].casefold() != refs[b[0]].casefold()
        )
        used = set()
        for u in range(1 if p == 0 else 2):
            valid = [(a, b) for a, b in candidates if not ({a[0], b[0]} & used)]
            long = [(a, b) for a, b in valid if min(a[1], b[1]) > 5 * SR]
            records = rng.choice(long if u == 0 and long else valid)
            ids = [record[0] for record in records]
            used.update(ids)
            clips = [audio(io.BytesIO(record[2])) for record in records]
            clips = [x / np.sqrt(np.mean(x.astype("float64") ** 2)) for x in clips]
            pair_id = f"pair{p:02d}"
            unit = f"{pair_id}_{u}"
            hashes = [hashlib.sha256(record[2]).hexdigest() for record in records]
            for overlap in ("low", "high"):
                # The high condition aligns starts, and the low condition inserts a 250 ms gap.
                start = (0, 0 if overlap == "high" else len(clips[0]) + SR // 4)
                stop = [a + len(x) for a, x in zip(start, clips, strict=True)]
                src = np.zeros((2, max(stop)), dtype="float32")
                for i, x in enumerate(clips):
                    src[i, start[i] : stop[i]] = x
                mix = src.sum(axis=0)
                gain = 0.85 / max(np.abs(mix).max(), np.abs(src).max())
                src *= gain
                mix = src.sum(axis=0)
                inter = max(0, min(stop) - max(start))
                union = sum(map(len, clips)) - inter
                sid = f"vivos/{unit}/{overlap}"
                stem = dest / f"{unit}_{overlap}"
                condition = f"overlap_{overlap}"
                segments = {
                    f"s{i + 1}": [
                        {
                            "utt_id": uid,
                            "start": start[i] / SR,
                            "stop": stop[i] / SR,
                            "words": refs[uid].split(),
                        }
                    ]
                    for i, uid in enumerate(ids)
                }
                manifests[split].append(
                    {
                        "task": "mix",
                        "id": sid,
                        "condition": condition,
                        "split": split,
                        "lang": "vi",
                        "pair": pair_id,
                        "utterance_pair": unit,
                        "speakers": pair,
                        "refs": [refs[i] for i in ids],
                        "source_ids": ids,
                        "original_wav_sha256": hashes,
                        "segments": segments,
                        "audio": write(stem.with_suffix(".wav"), mix),
                        "sources": [
                            write(Path(f"{stem}_s{i}.wav"), x)
                            for i, x in enumerate(src, 1)
                        ],
                        "overlap_ratio": inter / union,
                        "overlap_ratio_nominal": 1.0 if overlap == "high" else 0.0,
                        "overlap_unit": "utterance-interval intersection over union",
                        "starts_s": [v / SR for v in start],
                        "sir_activity_db": float(
                            10
                            * np.log10(
                                np.mean(src[0, start[0] : stop[0]] ** 2)
                                / np.mean(src[1, start[1] : stop[1]] ** 2)
                            )
                        ),
                        "sir_whole_db": float(
                            10 * np.log10(np.sum(src[0] ** 2) / np.sum(src[1] ** 2))
                        ),
                        "dur_s": len(mix) / SR,
                        "gain": float(gain),
                        "seed": SEED,
                        "dataset": "AILAB-VNUHCM/vivos",
                        "dataset_split": "test",
                        "dataset_revision": REVISION,
                        "license": "CC-BY-NC-SA-4.0",
                    }
                )
    assert not (
        {s for m in manifests["smoke"] for s in m["speakers"]}
        & {s for m in manifests["eval"] for s in m["speakers"]}
    )
    assert len({u for m in manifests["eval"] for u in m["source_ids"]}) == 32
    for m in manifests["eval"]:
        assert abs(m["sir_activity_db"]) < 0.02
    for split, rows in manifests.items():
        dump(OUT / f"vi_{split}.jsonl", rows)
    print(
        f"Validated VIVOS: {len(members)} prompts/audio, {len(by)} speakers, {len(prior)} prior IDs, "
        f"{len(manifests['eval'])} evaluation mixtures across 8 pairs",
        flush=True,
    )


def en():
    dest = OUT / "en"
    dest.mkdir(parents=True, exist_ok=True)
    rows = []
    noise_dir = Path("data/bronze/rirs_noises/RIRS_NOISES/pointsource_noises")
    for m in map(json.loads, (C / "manifest_rirs5.jsonl").read_text().splitlines()):
        if m["split"] != "test":
            continue
        x = audio(m["clean_audio"])
        n = audio(noise_dir / m["noise_file"])[m["noise_offset"] :][: len(x)]
        n = np.resize(n, x.shape) if len(n) < len(x) else n
        old = m["noise_gain"] * (x + m["noise_scale"] * n)
        assert np.max(np.abs(old - audio(m["audio"]))) < 2 / 32768, m["id"]
        scale = np.linalg.norm(x) / np.linalg.norm(n)
        new = x + scale * n
        # The original +5 dB recipe peaks at 0.95. Apply the same cap to the +0 dB audio.
        gain = min(1.0, 0.95 / np.abs(new).max())
        assert abs(20 * np.log10(np.linalg.norm(x) / np.linalg.norm(scale * n))) < 0.001
        uid = m["id"].replace("_rirs5", "_rirs0")
        dest_file = dest / (uid.replace("/", "__") + ".wav")
        sf.write(
            dest_file,
            np.rint(gain * new * 32767).astype(np.int16),
            SR,
            subtype="PCM_16",
        )
        rows.append(
            dict(
                m,
                id=uid,
                condition=m["condition"].replace("_rirs5", "_rirs0"),
                audio=str(dest_file),
                pair=m["mixture_name"],
                previous_id=m["id"],
                previous_audio=m["audio"],
                snr_db=0.0,
                noise_gain=float(gain),
                noise_scale=float(scale),
                provenance="custom RIRS, same clip and offset as +5dB",
            )
        )
    assert len(rows) == 48 and len({m["pair"] for m in rows}) == 48
    dump(OUT / "en_eval.jsonl", rows)
    controls = [
        dict(m, pair=m["mixture_name"])
        for path in (C / "manifest.jsonl", C / "manifest_rirs5.jsonl")
        for m in map(json.loads, path.read_text().splitlines())
        if m["split"] == "test"
    ]
    assert len(controls) == 96
    dump(OUT / "en_controls.jsonl", controls)
    smoke_id = "mix_0000481"
    smoke = next(m for m in rows if m["pair"] == smoke_id)
    older = next(
        m
        for m in map(json.loads, (C / "manifest_rirs5.jsonl").read_text().splitlines())
        if m["id"] == smoke["previous_id"]
    )
    dump(OUT / "en_smoke.jsonl", [older, smoke])
    print(
        f"Prepared {len(rows)} English RIRS 0 dB cases, paired to the same +5 dB corruption recipe"
    )


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    {"vi": vi, "en": en}[sys.argv[1]]()
