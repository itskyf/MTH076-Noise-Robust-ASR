"""Time the end-to-end single-utterance OA inference pipelines on the same host."""
import time

PROCESS_START = time.perf_counter()

import argparse
import json
from pathlib import Path

import numpy as np
import torch

from enhance import infer, model
from inputs import GOLD, SR, audio, lines
from run import BatchAsr, SNAPSHOT, confidence, fused


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("manifest", type=Path)
    p.add_argument("tag")
    p.add_argument("mode", choices=("fixed", "conf"))
    args = p.parse_args()
    dev = [r for r in lines(args.manifest) if r["split"] == "dev" and r["cfg"] != "clean"]
    ids = list(dict.fromkeys(r["id"] for r in dev))[:12]
    rows = [r for r in dev if r["id"] in ids]
    t = time.perf_counter()
    cv = model()
    torch.cuda.synchronize()
    se_load = time.perf_counter() - t
    t = time.perf_counter()
    asr = BatchAsr(str(SNAPSHOT))
    torch.cuda.synchronize()
    asr_load = time.perf_counter() - t
    setup = time.perf_counter() - PROCESS_START

    def pipeline(r):
        t = time.perf_counter()
        y = audio(r["raw"])
        x, _ = infer(cv, y)
        torch.cuda.synchronize()
        se = time.perf_counter() - t
        w = 0.5
        if args.mode == "conf":
            raw = asr.transcribe_batch([y], r["lang"], bs=1)[0]
            enhanced = asr.transcribe_batch([x], r["lang"], bs=1)[0]
            w = confidence(raw, enhanced)
        output = asr.transcribe_batch([fused(y, x, w)], r["lang"], bs=1)[0]
        torch.cuda.synchronize()
        duration = len(y) / SR
        return dict(id=r["id"], cfg=r["cfg"], duration=duration, seconds=time.perf_counter() - t, se_and_io=se,
                    w=w, text=output["text"])

    first = pipeline(rows[0])
    warm = [pipeline(r) for r in rows]
    total = sum(r["seconds"] for r in warm)
    dur = sum(r["duration"] for r in warm)
    summary = dict(mode=args.mode, gpu=torch.cuda.get_device_name(), imports_and_model_load_s=setup,
                   model_load_s=dict(se=se_load, asr=asr_load), first=first,
                   process_to_first_output_s=setup + first["seconds"],
                   warm_total_s=total, warm_audio_s=dur, warm_rtf=total / dur,
                   warm_median_ms=1000 * float(np.median([r["seconds"] for r in warm])),
                   warm_se_and_io_rtf=sum(r["se_and_io"] for r in warm) / dur, warm=warm)
    (GOLD / f"{args.tag}_runtime_{args.mode}.json").write_text(json.dumps(summary, indent=1, ensure_ascii=False))
    print({k: v for k, v in summary.items() if k != "warm"})


if __name__ == "__main__":
    main()
