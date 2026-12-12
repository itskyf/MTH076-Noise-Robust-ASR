"""Score complete raw/direct-Mel pairs with Track D's speaker bootstrap."""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for
from prep import SNR, SOURCE, SPEEDS


def interval(point, samples):
    low, high = np.percentile(samples, [2.5, 97.5])
    return [float(point), float(low), float(high)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("split", choices=("dev", "test"))
    parser.add_argument("predictions", type=Path, nargs="+")
    args = parser.parse_args()
    root = SOURCE / "motion" / args.split
    out = Path("data/gold/D/motion") / args.split
    out.mkdir(parents=True, exist_ok=True)
    manifest = [json.loads(line) for line in (root / "manifest.jsonl").read_text().splitlines()]
    hypotheses = {}
    for path in args.predictions:
        for line in path.read_text().splitlines():
            row = json.loads(line)
            assert row["beam"] == 20, row
            pairs = hypotheses.setdefault(row["name"], {})
            for kind in ("raw", "mel"):
                if kind in row:
                    assert kind not in pairs or pairs[kind] == row[kind], (row["name"], kind)
                    pairs[kind] = row[kind]
    assert set(hypotheses) == {r["id"] for r in manifest}, (len(hypotheses), len(manifest))
    speakers = sorted({r["speaker"] for r in manifest})
    uids = {r["utt"] for r in manifest}
    cells = [f"{noise}_{speed}" for noise in SNR for speed in SPEEDS]
    assert len(manifest) == len(uids) * len(cells)
    speaker_idx = {spk: i for i, spk in enumerate(speakers)}
    errors = np.zeros((len(speakers), len(cells), 2), dtype=int)
    words = np.zeros((len(speakers), len(cells)), dtype=int)
    drr = {cell: [] for cell in cells}
    norm = normalizer_for("en")
    records, seen = [], set()
    for row in manifest:
        hyp = hypotheses[row["id"]]
        ref = norm(row["ref"]).split()
        assert ref and (row["utt"], row["condition"]) not in seen, row["id"]
        seen.add((row["utt"], row["condition"]))
        edits = {kind: edit_distance(ref, norm(hyp[kind]).split()) for kind in ("raw", "mel")}
        i, j = speaker_idx[row["speaker"]], cells.index(row["condition"])
        errors[i, j] += [edits["raw"], edits["mel"]]
        words[i, j] += len(ref)
        drr[row["condition"]].append(row["utterance_drr_db"])
        records.append({"id": row["id"], "speaker": row["speaker"], "condition": row["condition"],
                        "words": len(ref), "edits": edits, "hyp": hyp})
    assert np.array_equal(words, np.broadcast_to(words[:, :1], words.shape))
    assert len(uids) == (2 if args.split == "dev" else 84)
    assert len(speakers) == (2 if args.split == "dev" else 28)
    weights = np.random.default_rng(0).multinomial(len(speakers), np.full(len(speakers), 1 / len(speakers)), size=10000)
    wer = 100 * errors.sum(axis=0) / words.sum(axis=0)[:, None]
    boot = 100 * np.einsum("bi,ijk->bjk", weights, errors) / (weights @ words)[:, :, None]
    gain = wer[:, 0] - wer[:, 1]
    boot_gain = boot[:, :, 0] - boot[:, :, 1]
    result = {"split": args.split, "utterances": len(uids), "speakers": len(speakers),
              "words_per_cell": int(words[:, 0].sum()), "cells": {}}
    if args.split == "dev":
        result["evidence"] = "smoke only"
    for j, cell in enumerate(cells):
        noise, speed = cell.split("_")
        baseline = cells.index(f"{noise}_static")
        result["cells"][cell] = {
            "speed_mps": SPEEDS[speed],
            "raw_wer_pct": interval(wer[j, 0], boot[:, j, 0]),
            "mel_wer_pct": interval(wer[j, 1], boot[:, j, 1]),
            "gain_pp": interval(gain[j], boot_gain[:, j]),
            "gain_minus_static_pp": interval(gain[j] - gain[baseline], boot_gain[:, j] - boot_gain[:, baseline]),
            "utterance_drr_median_db": float(np.median(drr[cell])),
        }
    (out / "perutt.jsonl").write_text("".join(json.dumps(row) + "\n" for row in records))
    (out / "metrics.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
