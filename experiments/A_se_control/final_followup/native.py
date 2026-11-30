"""Replay every noisy VIVOS test clip with pinned native Whisper defaults."""
import hashlib
import json
import sys
import time
from pathlib import Path
from unittest.mock import patch

import torch

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / "followup"), str(Path("native").resolve())]
import whisper
from inputs import GOLD, audio, digest, dump, lines, sample_hash, vi_norm
from native_confidence import NATIVE_REV, native_decode
from run import confidence, fused, score

OUT = GOLD.with_name("final_followup")


def traced_decode(model, waveform, seed):
    decode = model.decode
    windows = []

    def trace(mel, opts):
        result = decode(mel, opts)
        if opts.temperature == 0:
            windows.append([])
        windows[-1].append(dict(temperature=opts.temperature, tokens=len(result.tokens),
                                logp=result.avg_logprob, no_speech=result.no_speech_prob,
                                compression=result.compression_ratio))
        return result

    torch.manual_seed(seed)
    with patch.object(model, "decode", side_effect=trace):
        pred = native_decode(whisper, model, waveform, "vi", True)
    assert windows
    # Match the pinned native transcribe seek/skip branch on each final attempt.
    for attempts in windows:
        last = attempts[-1]
        last["skip_no_speech"] = bool(last["no_speech"] > .6 and last["logp"] <= -1.)
    n = pred["n_tokens"]
    for segment in pred["segments"]:
        segment["aggregate_weight"] = segment["n_tokens"] / n
    assert (not n) or abs(sum(s["aggregate_weight"] for s in pred["segments"]) - 1) < 1e-12
    return dict(pred, window_attempts=windows, seed=seed)


def main():
    assert Path(whisper.__file__).resolve().is_relative_to(Path("native").resolve())
    rows = [r for r in lines("data/silver/A/followup/vi.jsonl")
            if r["split"] == "test" and r["cfg"] != "clean"]
    assert len(rows) == 168 and len({r["speaker"] for r in rows}) == 14
    enh = {(r["id"], r["cfg"]): r for r in lines(GOLD / "enh_vi.jsonl")}
    stem = OUT / "native"
    assert not stem.with_suffix(".jsonl").exists(), "Use a fresh output path"
    torch.cuda.reset_peak_memory_stats()
    started = time.perf_counter()
    m = whisper.load_model("large-v3", device="cuda", download_root="native/weights")
    load_sec = time.perf_counter() - started
    started = time.perf_counter()
    result = []
    for row in rows:
        y = audio(row["raw"])
        e = enh[row["id"], row["cfg"]]
        x = audio(e["enh"])
        assert len(y) == len(x) and sample_hash(y) == row["raw_hash"] == e["raw_hash"]
        assert sample_hash(x) == e["enh_hash"]
        ref = vi_norm(row["ref"])
        seed = int.from_bytes(hashlib.sha256(row["id"].encode()).digest()[:4], "big")
        t = time.perf_counter()
        times = {}

        def pred(label, wave):
            start = time.perf_counter()
            out = score(traced_decode(m, wave, seed), ref, vi_norm, wave)
            torch.cuda.synchronize()
            times[label] = time.perf_counter() - start
            return out

        raw, enhanced = pred("raw", y), pred("enh", x)
        w = confidence(raw, enhanced)
        output = dict(raw=raw, enh=enhanced, fixed=pred("fixed", fused(y, x, .5)),
                      conf=pred("conf", fused(y, x, w)))
        result.append(dict(row, ref_norm=ref, words=len(ref.split()), chars=len(ref),
                           enhancement=e, weights={"fixed": .5, "conf": w}, outputs=output,
                           decode_sec=times, sec=time.perf_counter() - t))
        if len(result) % 8 == 0 or len(result) == len(rows):
            dump(stem.with_suffix(".jsonl"), result)
            print(f"{len(result)}/{len(rows)} {time.perf_counter() - started:.1f}s", flush=True)
    meta = dict(revision=NATIVE_REV, url=whisper._MODELS["large-v3"],
                sha256=digest(Path("native/weights/large-v3.pt")), language="vi",
                task="transcribe", timestamps=True, word_timestamps=False, fp16=True,
                batch=1, condition_on_previous_text=True, fixed=.5,
                temperature=[0., .2, .4, .6, .8, 1.], compression_ratio_threshold=2.4,
                logprob_threshold=-1., no_speech_threshold=.6, torch=str(torch.__version__),
                cuda=torch.version.cuda, gpu=torch.cuda.get_device_name(), rows=len(result),
                load_sec=load_sec, decode_wall_sec=time.perf_counter() - started,
                gpu_peak_gib=torch.cuda.max_memory_allocated() / 2**30)
    stem.with_name("native_settings.json").write_text(json.dumps(meta, indent=2))


if __name__ == "__main__":
    main()
