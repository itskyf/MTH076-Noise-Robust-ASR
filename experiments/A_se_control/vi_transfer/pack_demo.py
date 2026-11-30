"""Export two cached FLEURS/PhoASR pilot cases. Run from the experiment checkout root.

Usage: data/envs/pya/bin/python experiments/A_se_control/vi_transfer/pack_demo.py
"""

import csv
import hashlib
import json
import sys
import unicodedata
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "spikes"))
from asr import edit_distance, normalizer_for

OUT = Path("data/silver/A/vi_transfer_demo")
FLEURS = Path("data/bronze/fleurs/vi_vn")
CACHE = Path("data/gold/confoa/phoasr_small_vi")
CASES = ("1020360004532126324", "10205789067921017036")
NORMALIZER = normalizer_for("vi")


def rows_by_id(path):
    return {r["id"]: r for r in map(json.loads, path.read_text().splitlines())}


def normalize(s):
    return " ".join(NORMALIZER(unicodedata.normalize("NFC", s)).split())


def load_audio(path):
    audio, rate = sf.read(path, dtype="float32")
    assert rate == 16000 and audio.ndim == 1 and len(audio), path
    assert np.isfinite(audio).all() and np.abs(audio).max() <= 1, path
    return audio


def main():
    assert normalize("ma\u0303, MÁ/mạ đ d") == "mã má mạ đ d"
    manifest = rows_by_id(Path("data/silver/manifest_enh_MossFormerGAN_SE_16K.jsonl"))
    original = rows_by_id(CACHE.with_suffix(".jsonl"))
    controls = rows_by_id(CACHE.with_suffix(".controls.jsonl"))
    tsv = {
        r[1]: r
        for r in csv.reader(
            FLEURS.joinpath("test.tsv").read_text().splitlines(),
            delimiter="\t",
            quoting=csv.QUOTE_NONE,
        )
    }
    for uid in CASES:
        sid = f"vi/noise_snr-5/{uid}"
        source, cached, fixed = manifest[sid], original[sid], controls[sid]
        row = tsv[f"{uid}.wav"]
        ref = normalize(source["ref_raw"])
        assert row[2] == source["ref_raw"] and row[3] == source["ref"], sid
        assert ref == normalize(cached["ref"]) == normalize(fixed["ref"]), sid
        assert cached["lag"] == 0 and cached["s_conf"] == fixed["s_conf"], sid
        assert all(
            cached[k]["text"] == fixed[k]["text"] for k in ("raw", "enh", "oa")
        ), sid
        raw, enhanced, clean = [
            load_audio(source[k]) for k in ("raw_audio", "audio", "clean_audio")
        ]
        assert len(raw) == len(enhanced) == len(clean) == source["len_in"], sid
        source_wav = FLEURS / "test" / row[1]
        recorded = load_audio(source_wav)
        assert (
            recorded.shape == clean.shape
            and np.max(np.abs(recorded - clean)) <= 1 / 32768
        ), sid
        clean_component = source["gain"] * clean
        residual = raw - clean_component
        snr_db = float(10 * np.log10(np.sum(clean_component**2) / np.sum(residual**2)))
        assert abs(snr_db - source["snr_db"]) < 0.05, (sid, snr_db)
        dest = OUT / uid
        dest.mkdir(parents=True, exist_ok=True)
        clips = [
            ("raw", 1.0, raw, cached["raw"]),
            ("enh", 0.0, enhanced, cached["enh"]),
        ]
        y, x = torch.from_numpy(raw), torch.from_numpy(enhanced)
        for key, weight in (
            ("fixed_0.25", 0.25),
            ("fixed_0.5", 0.5),
            ("oa", cached["s_conf"]),
        ):
            clips.append(
                (key, weight, (weight * y + (1 - weight) * x).numpy(), fixed[key])
            )
        playback = []
        for key, weight, audio, dec in clips:
            name = f"{key}.wav"
            sf.write(dest / name, audio, 16000, subtype="PCM_16")
            hyp = normalize(dec["text"])
            playback.append(
                {
                    "file": name,
                    "weight_raw": weight,
                    "hyp": dec["text"],
                    "hyp_norm": hyp,
                    "edits": edit_distance(ref.split(), hyp.split()),
                    "n_ref": len(ref.split()),
                    "char_edits": edit_distance(ref, hyp),
                    "n_ref_chars": len(ref),
                    "decoder": dec,
                    "waveform_sha256": hashlib.sha256(audio.tobytes()).hexdigest(),
                    "playback_sha256": hashlib.sha256(
                        (dest / name).read_bytes()
                    ).hexdigest(),
                }
            )
        result = {
            "source": source,
            "recording_id": uid,
            "prompt_id": row[0],
            "source_wav": str(source_wav),
            "source_sha256": hashlib.sha256(source_wav.read_bytes()).hexdigest(),
            "ref_norm": ref,
            "measured_snr_db": snr_db,
            "lag_samples": cached["lag"],
            "playback": playback,
        }
        (dest / "case.json").write_text(
            json.dumps(result, indent=2, ensure_ascii=False) + "\n"
        )
        print(f"{sid}: {len(playback)} verified clips in {dest}")


if __name__ == "__main__":
    main()
