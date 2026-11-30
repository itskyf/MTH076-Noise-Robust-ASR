"""Replay matched 0 dB CTC endpoints and compare temporal and constant OA."""
import json
import sys
import time
from pathlib import Path

import numpy as np
import torch
import transformers

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "followup"))
from inputs import GOLD, audio, digest, dump, lines, sample_hash
from run import CTC, CTC_REV, CTC_SNAPSHOT, NORM, confidence, fused, score
from w2v import Q, W2V

OUT = GOLD.with_name("final_followup")


def geometry(model):
    stride, field = 1, 1
    for layer in model.wav2vec2.feature_extractor.conv_layers:
        conv = layer.conv
        assert conv.padding == (0,) and conv.dilation == (1,)
        field += (conv.kernel_size[0] - 1) * stride
        stride *= conv.stride[0]
    assert not model.config.add_adapter
    return stride, field


def expand(frame, n, stride, field):
    assert len(frame) == 1 + (n - field) // stride
    # Center of frame t is t*stride + (field-1)/2. Ties go to the later frame.
    nearest = (2 * np.arange(n) - (field - 1) + stride) // (2 * stride)
    return frame[np.clip(nearest, 0, len(frame) - 1)]


def main():
    assert expand(np.asarray([0., 1.]), 720, 320, 400).tolist() == [0.] * 360 + [1.] * 360
    rows = [r for r in lines("data/silver/A/followup/en.jsonl") if r["cfg"] != "clean"]
    assert sum(r["split"] == "dev" for r in rows) == 156 and len(rows) == 480
    assert not ({r["speaker"] for r in rows if r["split"] == "dev"} &
                {r["speaker"] for r in rows if r["split"] == "test"})
    enhanced = {(r["id"], r["cfg"]): r for r in lines(GOLD / "enh_en.jsonl")}
    torch.manual_seed(20261130)
    torch.cuda.reset_peak_memory_stats()
    m = W2V(str(CTC_SNAPSHOT))
    stride, field = geometry(m.m)
    assert (stride, field) == (320, 400)
    stem = OUT / "frame"
    assert not stem.with_suffix(".jsonl").exists(), "Use a fresh output path"
    dev_means, done = [], []
    frame_traces = {}
    started = time.perf_counter()

    for split in ("dev", "test"):
        mean_dev = float(np.mean(dev_means)) if split == "test" else None
        for row in (r for r in rows if r["split"] == split):
            key = row["id"], row["cfg"]
            t = time.perf_counter()
            y, x = audio(row["raw"]), audio(enhanced[key]["enh"])
            assert sample_hash(y) == row["raw_hash"] == enhanced[key]["raw_hash"]
            assert sample_hash(x) == enhanced[key]["enh_hash"] and len(y) == len(x)
            ref = NORM(row["ref"])
            a, b = m.run(y), m.run(x)
            cy, cx = a.pop("frame_conf").numpy(), b.pop("frame_conf").numpy()
            assert cy.shape == cx.shape
            frame = cy / (cy + cx + 1e-8)
            assert np.isfinite(frame).all() and 0 <= frame.min() <= frame.max() <= 1
            w = expand(frame, len(y), stride, field)
            wt = float(w.mean(dtype=np.float64))
            const = {"fixed": .10, "conf": confidence(a, b), "frame_utt_mean": wt}
            if mean_dev is not None:
                const["frame_dev_mean"] = mean_dev
            else:
                dev_means.append(wt)
            mix = {label: fused(y, x, value) for label, value in const.items()}
            mix["frame"] = w * y + (1 - w) * x
            outputs = {"raw": score(a, ref, NORM, y), "enh": score(b, ref, NORM, x)}
            for label, wave in mix.items():
                pred = m.run(wave)
                pred.pop("frame_conf")
                outputs[label] = score(pred, ref, NORM, wave)
            trace = "__".join(key)
            frame_traces[trace] = np.stack((cy, cx, frame))
            done.append(dict(row, enhancement=enhanced[key], trace=trace, words=len(ref.split()),
                             chars=len(ref), ref_norm=ref, outputs=outputs, weights=const,
                             frame_std=float(w.std()), frame_min=float(w.min()), frame_max=float(w.max()),
                             n_frames=len(frame), sec=time.perf_counter() - t))
            if len(done) % 24 == 0 or len(done) in (156, 480):
                dump(stem.with_suffix(".jsonl"), done)
                print(f"{len(done)}/480 {time.perf_counter() - started:.1f}s", flush=True)
    np.savez_compressed(OUT / "frame_weights.npz", **frame_traces)
    meta = dict(model=CTC, revision=CTC_REV, weights_sha256=digest(CTC_SNAPSHOT / "pytorch_model.bin"),
                kernel=list(m.m.config.conv_kernel), strides=list(m.m.config.conv_stride),
                stride=stride, field=field, tsallis_q=Q, dtype="float32", batch=1,
                decoder="CTC greedy", mean_dev=mean_dev, rows=len(done), seed=20261130,
                torch=str(torch.__version__), transformers=transformers.__version__,
                cuda=torch.version.cuda, gpu=torch.cuda.get_device_name(),
                gpu_peak_gib=torch.cuda.max_memory_allocated() / 2**30,
                decode_wall_sec=time.perf_counter() - started)
    stem.with_name("frame_settings.json").write_text(json.dumps(meta, indent=2))


if __name__ == "__main__":
    main()
