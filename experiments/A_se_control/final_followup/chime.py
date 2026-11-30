"""Freeze CHiME-6 eval IDs, then extract the chosen single-channel turns."""
import argparse
import hashlib
import json
import re
import shutil
import sys
import tarfile
import tempfile
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "followup"))
from inputs import DATA, SR, digest, dump, lines, sample_hash, write
from run import NORM

ROOT = DATA.with_name("final_followup")
SESSIONS = ("S01", "S21")
ROOMS = {"kitchen", "dining", "living"}
SEED = 20261130
OLD_CHIME = re.compile(
    r'chime[ _-]?6|S(?:01|21)[_.-](?:P|U)\d{2}|"session_id"\s*:\s*"S(?:01|21)"',
    re.IGNORECASE,
)


def sample_index(timestamp):
    h, m, s = map(float, timestamp.split(":"))
    return round((3600 * h + 60 * m + s) * SR)


def select():
    assert sample_index("01:02:03.05") == 3723 * SR + 800
    selected = []
    rng = np.random.default_rng(SEED)
    candidates = defaultdict(list)
    counts = Counter()
    for base in (Path("data/silver"), Path("data/gold")):
        for path in base.rglob("*.json*"):
            if ROOT.name in path.parts or path.suffix not in {".json", ".jsonl"}:
                continue
            assert not OLD_CHIME.search(path.read_text(errors="replace")), f"Audit prior source {path}"

    archive = ROOT / "chime6_transcriptions.tar.gz"
    for session in SESSIONS:
        with tarfile.open(archive) as tar:
            name = f"CHiME6_transcriptions/transcriptions/transcriptions/eval/{session}.json"
            orig = json.load(tar.extractfile(name))
        starts = np.array([sample_index(r["start_time"]) for r in orig])
        ends = np.array([sample_index(r["end_time"]) for r in orig])
        speakers = np.array([r["speaker"] for r in orig])
        for j, row in enumerate(orig):
            start, end, speaker = int(starts[j]), int(ends[j]), row["speaker"]
            scans = (starts < end + SR // 4) & (ends > start - SR // 4) & (speakers != speaker)
            text = row["words"]
            ref = re.sub(r"\[(?:laughs|noise)\]", " ", text, flags=re.I).strip()
            room = row["location"]
            counts[session, "annotated"] += 1
            if not (2 * SR <= end - start <= 12 * SR and room in ROOMS):
                continue
            if scans.any() or "[" in ref or "]" in ref or len(NORM(ref).split()) < 4:
                continue
            assert row["session_id"] == session and re.fullmatch(r"U\d{2}", row["ref"])
            mic = f'{session}_{row["ref"]}.CH1.wav'
            uid = f"{session}-{speaker}-{start:09d}-{end:09d}"
            counts[session, "eligible"] += 1
            candidates[session, room, speaker].append(dict(
                id=uid, lang="en", split="test", cfg=f"chime6_{room}", session=session,
                speaker=speaker, room=room, mic=mic, start=start, end=end, ref=ref,
                ref_norm=NORM(ref), original_ref=text, annotation_row=j, samples=end - start,
                start_time=row["start_time"], end_time=row["end_time"],
            ))
    for key, rows in sorted(candidates.items()):
        for index in sorted(rng.choice(len(rows), size=min(4, len(rows)), replace=False)):
            selected.append(rows[index])
    assert len({r["id"] for r in selected}) == len(selected) and len(selected) >= 60
    assert {r["session"] for r in selected} == set(SESSIONS)
    speakers = [set(r["speaker"] for r in selected if r["session"] == session) for session in SESSIONS]
    assert not speakers[0] & speakers[1]
    dump(ROOT / "chime6_selection.jsonl", selected)
    print("Annotated and eligible", sorted(counts.items()))
    print("Selected", sorted(Counter((r["session"], r["room"]) for r in selected).items()))
    print("Annotation SHA-256", digest(archive))
    print("Selection SHA-256", digest(ROOT / "chime6_selection.jsonl"))


def extract():
    chosen = lines(ROOT / "chime6_selection.jsonl")
    paths = defaultdict(list)
    for row in chosen:
        paths[row["mic"]].append(row)
    archive = ROOT / "chime6_eval.tar.gz"
    result = {}
    with tarfile.open(archive, "r|gz") as tar:
        for member in tar:
            name = Path(member.name).name
            if not member.isfile() or name not in paths:
                continue
            with tempfile.TemporaryFile(dir=ROOT) as mic:
                shutil.copyfileobj(tar.extractfile(member), mic, length=1024 * 1024)
                mic.seek(0)
                mic_hash = hashlib.file_digest(mic, "sha256").hexdigest()
                mic.seek(0)
                with sf.SoundFile(mic) as wav:
                    assert wav.samplerate == SR and wav.channels == 1
                    for row in paths[name]:
                        assert row["end"] <= wav.frames and row["id"] not in result
                        wav.seek(row["start"])
                        y = wav.read(row["samples"], dtype="float32")
                        assert len(y) == row["samples"] and np.isfinite(y).all() and np.any(y)
                        path = write(ROOT / "raw" / row["cfg"] / f'{row["id"]}.wav', y)
                        result[row["id"]] = dict(row, raw=path, raw_hash=sample_hash(y),
                                                 source_sha256=mic_hash)
            print(name, len(paths[name]), mic_hash, flush=True)
            if len(result) == len(chosen):
                break
    assert len(result) == len(chosen), f"Missing {len(chosen) - len(result)} chosen clips"
    dump(ROOT / "chime6.jsonl", [result[r["id"]] for r in chosen])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=("select", "extract"))
    args = parser.parse_args()
    {"select": select, "extract": extract}[args.stage]()
