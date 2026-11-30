"""Decode a constant confidence weight estimated on VIVOS dev only."""
import argparse
from collections import defaultdict

import numpy as np

from inputs import GOLD, audio, dump, lines, sample_hash, vi_norm
from run import BS, BatchAsr, SNAPSHOT, fused, score


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source_tag")
    p.add_argument("output_tag")
    args = p.parse_args()
    rows = lines(GOLD / f"{args.source_tag}.jsonl")
    dev = [r["weights"]["conf"] for r in rows if r["split"] == "dev" and r["cfg"] != "clean"]
    assert len(dev) == 40
    w = float(np.mean(dev))
    assert 0 <= w <= 1
    m = BatchAsr(str(SNAPSHOT))
    cells = defaultdict(list)
    for r in rows:
        if r["split"] == "test" and r["cfg"] != "clean":
            cells[r["cfg"]].append(r)
    for cfg, rs in cells.items():
        for i in range(0, len(rs), BS):
            batch = rs[i:i + BS]
            waves = []
            for r in batch:
                y, x = audio(r["raw"]), audio(r["enhancement"]["enh"])
                assert sample_hash(y) == r["outputs"]["raw"]["hash"]
                assert sample_hash(x) == r["outputs"]["enh"]["hash"]
                waves.append(fused(y, x, w))
            pred = m.transcribe_batch(waves, "vi", BS)
            for r, wave, d in zip(batch, waves, pred, strict=True):
                r["weights"]["mean_dev"] = w
                r["outputs"]["mean_dev"] = score(d, r["ref_norm"], vi_norm, wave)
        print(cfg, len(rs), w, flush=True)
    dump(GOLD / f"{args.output_tag}.jsonl", rows)


if __name__ == "__main__":
    main()
