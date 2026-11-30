"""Apply pinned ClearVoice MossFormerGAN to the frozen manifest, keeping input level."""
import argparse
import json
import time
from pathlib import Path

import numpy as np
import torch

from inputs import DATA, GOLD, audio, lag, lines, sample_hash, write

MODEL = "MossFormerGAN_SE_16K"
REV = "dcb1b20e1e44d435090072ab9b223c792ea1f624"
CODE_REV = "6b3774dc79c46ae8bed2a4fa5f706f0ac8c75c61"


def model():
    from clearvoice import ClearVoice

    checkpoint = Path("checkpoints") / MODEL
    assert (checkpoint / "last_best_checkpoint").read_text().strip() == "last_best_checkpoint.pt"
    assert (checkpoint / "last_best_checkpoint.pt").stat().st_size > 30_000_000
    return ClearVoice(task="speech_enhancement", model_names=[MODEL])


def infer(cv, wav):
    pred = np.asarray(cv(wav[None], False)[0], dtype="float32")
    assert pred.ndim == 1 and len(pred) and np.isfinite(pred).all()
    x = np.pad(pred, (0, max(0, len(wav) - len(pred))))[:len(wav)]
    return x, len(pred)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("tag")
    parser.add_argument("--dev-only", action="store_true")
    parser.add_argument("--limit", type=int)
    args = parser.parse_args()
    rows = [r for r in lines(args.manifest) if r["cfg"] != "clean" and (not args.dev_only or r["split"] == "dev")]
    rows = rows[:args.limit]
    meta = GOLD / f"enh_{args.tag}.jsonl"
    meta.parent.mkdir(parents=True, exist_ok=True)
    done = {(r["id"], r["cfg"]) for r in lines(meta) if Path(r["enh"]).exists()} if meta.exists() else set()
    start = time.perf_counter()
    cv = model()
    torch.cuda.synchronize()
    print(f"SE load: {time.perf_counter() - start:.3f}s on {torch.cuda.get_device_name()}", flush=True)

    with meta.open("a", encoding="utf-8", buffering=1) as f:
        for i, r in enumerate(rows, 1):
            key = r["id"], r["cfg"]
            if key in done:
                continue
            y = audio(r["raw"])
            assert sample_hash(y) == r["raw_hash"]
            t = time.perf_counter()
            x, outlen = infer(cv, y)
            torch.cuda.synchronize()
            sec = time.perf_counter() - t
            path = DATA / "enh" / r["cfg"] / f"{r['id']}.wav"
            write(path, x)
            f.write(json.dumps(dict(id=r["id"], cfg=r["cfg"], enh=str(path), enh_hash=sample_hash(x),
                                    raw_hash=r["raw_hash"], sec=sec, samples_out=outlen,
                                    lag=lag(x, y), rms_ratio=float(np.linalg.norm(x) / np.linalg.norm(y)),
                                    moss_revision=REV, clearvoice_revision=CODE_REV)) + "\n")
            if i % 20 == 0 or i == len(rows):
                print(f"SE {i}/{len(rows)} {time.perf_counter() - start:.1f}s", flush=True)


if __name__ == "__main__":
    main()
