"""Export cached English PixIT demo cases. Run from the experiment checkout root.

Usage: data/envs/prep/bin/python experiments/C_pixit/vi_transfer/pack_demo.py
"""

import hashlib
import json
from pathlib import Path

import numpy as np
import soundfile as sf

SILVER = Path("data/silver/C")
GOLD = Path("data/gold/C")
OUT = SILVER / "vi_transfer_demo"
CASES = ("mix_0000481", "mix_0000199")
SYSTEMS = ("V0_auto", "V9_filt_sep")


def read_rows(path):
    return [json.loads(line) for line in path.read_text().splitlines()]


def load_audio(path):
    audio, rate = sf.read(path, dtype="float32")
    assert rate == 16000 and audio.ndim == 1 and len(audio), path
    assert np.isfinite(audio).all() and np.abs(audio).max() <= 1, path
    return audio


def main():
    manifest = {r["mixture_name"]: r for r in read_rows(SILVER / "manifest.jsonl")}
    variants = {
        system: {
            r["id"]: r
            for r in read_rows(
                SILVER / "pixit_variants" / system / "sep_manifest.jsonl"
            )
        }
        for system in SYSTEMS
    }
    scores = {
        (r["id"], r["system"]): r for r in read_rows(GOLD / "per_session_main.jsonl")
    }
    diagnostics = [
        {r["id"]: r for r in read_rows(GOLD / name)}
        for name in ("stage_diag.jsonl", "stage_diag_filt.jsonl")
    ]
    local_sisdr = {r["id"]: r for r in read_rows(GOLD / "local_sisdr.jsonl")}
    hyps = json.loads((GOLD / "hyps.json").read_text())
    cache = json.loads((GOLD / "asr_cache.json").read_text())
    for case in CASES:
        source = manifest[case]
        sid = source["id"]
        assert source["split"] == "test" and source["lang"] == "en", sid
        mixture = load_audio(source["audio"])
        isolated = [load_audio(p) for p in source["sources"]]
        assert len(mixture) == len(isolated[0]) == len(isolated[1]), sid
        assert np.max(np.abs(mixture - sum(isolated))) <= 1 / 32768, sid
        groups = {"mix_single": [source["audio"]], "oracle_sources": source["sources"]}
        groups.update({system: variants[system][sid]["streams"] for system in SYSTEMS})
        dest = OUT / case
        dest.mkdir(parents=True, exist_ok=True)
        playback = []
        for group, paths in groups.items():
            for index, (path, hyp) in enumerate(
                zip(paths, hyps[group][sid], strict=True)
            ):
                audio = load_audio(path)
                digest = hashlib.sha1(audio.tobytes()).hexdigest()
                silent = bool(np.abs(audio).max() < 1e-6)
                assert hyp == ("" if silent else cache[digest]), (sid, path)
                name = f"{group}_{index}.wav"
                sf.write(dest / name, audio, 16000, subtype="PCM_16")
                playback.append(
                    {
                        "file": name,
                        "source": path,
                        "input_waveform_sha1": digest,
                        "playback_sha256": hashlib.sha256(
                            (dest / name).read_bytes()
                        ).hexdigest(),
                        "samples": len(audio),
                        "silence_guard": silent,
                        "hyp": hyp,
                    }
                )
        result = {
            "source": source,
            "playback": playback,
            "local_sisdr": local_sisdr[sid],
            "diagnostics": [d[sid] for d in diagnostics],
            "variants": {system: variants[system][sid] for system in SYSTEMS},
            "scores": {
                system: scores[sid, system] for system in (*SYSTEMS, "oracle_sources")
            },
        }
        (dest / "case.json").write_text(
            json.dumps(result, indent=2, ensure_ascii=False) + "\n"
        )
        print(f"{sid}: {len(playback)} verified clips in {dest}")


if __name__ == "__main__":
    main()
