"""Compare internally consistent native and HF Whisper confidence on short dev clips."""
import argparse
import json
import math
import sys
from pathlib import Path

import numpy as np
import torch

from inputs import GOLD, audio, dump, lines, vi_norm
from run import BatchAsr, NORM, SNAPSHOT, confidence, fused, score

NATIVE_REV = "31243bad24cc746f07d4c8bfdd2d974872cb1803"


def native_decode(whisper, model, x, lang, timestamped):
    if timestamped:
        result = whisper.transcribe(model, x, language=lang, task="transcribe", fp16=True,
                                    word_timestamps=False, verbose=None)
        segments = [dict(tokens=s["tokens"], n_tokens=len(s["tokens"]), logp=s["avg_logprob"],
                         no_speech=s["no_speech_prob"], temperature=s["temperature"],
                         compression=s["compression_ratio"]) for s in result["segments"] if s["tokens"]]
        n = sum(s["n_tokens"] for s in segments)
        conf = sum(s["n_tokens"] * math.exp(s["logp"]) for s in segments) / n if n else 0.0
        return dict(text=result["text"].strip(), conf=conf, segments=segments, n_tokens=n)
    wav = whisper.pad_or_trim(x)
    mel = whisper.log_mel_spectrogram(wav, n_mels=model.dims.n_mels).to(model.device)
    opts = whisper.DecodingOptions(language=lang, task="transcribe", without_timestamps=True,
                                   temperature=0, fp16=True)
    r = whisper.decode(model, mel, opts)
    return dict(text=r.text.strip(), conf=math.exp(r.avg_logprob), n_tokens=len(r.tokens) + 1,
                n_tokens_without_eot=len(r.tokens), tokens=r.tokens, avg_logprob=r.avg_logprob,
                no_speech=r.no_speech_prob, temperature=r.temperature)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("manifest", type=Path)
    p.add_argument("enh_tag")
    p.add_argument("tag")
    args = p.parse_args()
    sys.path.insert(0, str(Path("native").resolve()))
    import whisper

    data = [r for r in lines(args.manifest) if r["split"] == "dev" and r["cfg"] != "clean" and r["samples"] <= 8 * 16000]
    cases = []
    for cfg in sorted({r["cfg"] for r in data}):
        speakers = set()
        for r in sorted(data, key=lambda row: row["id"]):
            if r["cfg"] != cfg or r["speaker"] in speakers:
                continue
            speakers.add(r["speaker"])
            cases.append(r)
            if len(speakers) == 4:
                break
    assert cases
    paths = {(r["id"], r["cfg"]): r["enh"] for r in lines(GOLD / f"enh_{args.enh_tag}.jsonl")}
    torch.manual_seed(20261130)
    native = whisper.load_model("large-v3", device="cuda", download_root="native/weights")
    hf = BatchAsr(str(SNAPSHOT))
    hf_fp16 = BatchAsr(str(SNAPSHOT), dtype=torch.float16)
    equality = {
        "encoder_conv1": bool(torch.equal(native.encoder.conv1.weight.half(), hf_fp16.model.model.encoder.conv1.weight)),
        "encoder_conv2": bool(torch.equal(native.encoder.conv2.weight.half(), hf_fp16.model.model.encoder.conv2.weight)),
        "decoder_token_embedding": bool(torch.equal(native.decoder.token_embedding.weight.half(),
                                                     hf_fp16.model.model.decoder.embed_tokens.weight)),
    }
    assert all(equality.values()), equality
    modes = {
        "hf_bf16": hf.transcribe,
        "hf_fp16": hf_fp16.transcribe,
        "native_greedy_no_ts": lambda x, lang: native_decode(whisper, native, x, lang, False),
        "native_transcribe": lambda x, lang: native_decode(whisper, native, x, lang, True),
    }
    out = []
    for row in cases:
        y = audio(row["raw"])
        x = audio(paths[row["id"], row["cfg"]])
        norm = NORM if row["lang"] == "en" else vi_norm
        ref = norm(row["ref"])
        row_out = dict(id=row["id"], cfg=row["cfg"], ref=ref, words=len(ref.split()), modes={})
        for name, decode in modes.items():
            def pred(wav):
                return score(decode(wav, row["lang"]), ref, norm, wav)
            raw, enh = pred(y), pred(x)
            w = confidence(raw, enh)
            row_out["modes"][name] = dict(raw=raw, enh=enh, conf=pred(fused(y, x, w)),
                                          fixed=pred(fused(y, x, 0.5)), weight=w)
        out.append(row_out)
    opts = whisper.DecodingOptions(language=cases[0]["lang"], task="transcribe",
                                   without_timestamps=True, temperature=0, fp16=True)
    task = whisper.decoding.DecodingTask(native, opts)
    suppress_native = set(task._get_suppress_tokens())
    suppress_hf = set(hf.model.generation_config.suppress_tokens)
    hf_begin = hf.model.generation_config.begin_suppress_tokens
    native_begin = task.tokenizer.encode(" ") + [task.tokenizer.eot]
    meta = dict(revision=NATIVE_REV, gpu=torch.cuda.get_device_name(),
                checkpoint_url=whisper._MODELS["large-v3"], checkpoint_tensors_match_fp16=equality,
                hf_suppress=sorted(suppress_hf), hf_begin_suppress=hf_begin,
                native_suppress=sorted(suppress_native), native_begin_suppress=native_begin,
                hf_only_suppress=sorted(suppress_hf - suppress_native),
                native_only_suppress=sorted(suppress_native - suppress_hf),
                hf_batch=1, native_ts_fp16=True,
                native_ts_temperature=[0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
    dump(GOLD / f"{args.tag}.jsonl", out)
    (GOLD / f"{args.tag}_settings.json").write_text(json.dumps(meta, indent=2))
    print(f"completed {len(out)} dev noise cases across {len(modes)} confidence modes", flush=True)


if __name__ == "__main__":
    main()
