"""Decode frozen inputs, endpoints and matched controls with Track A BatchAsr."""
import argparse
import json
import platform
import sys
import time
from collections import defaultdict
from pathlib import Path

import numpy as np
import torch
import transformers

from inputs import GOLD, audio, dump, lines, sample_hash, vi_norm
from mechanism import variants

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from common import BatchAsr, NORM, edit_distance

WHISPER = "openai/whisper-large-v3"
REV = "06f233fe06e710322aca913c1bc4249a0d71fce1"
SNAPSHOT = Path("data/models/hf/models--openai--whisper-large-v3/snapshots") / REV
CTC = "facebook/wav2vec2-large-960h"
CTC_REV = "bdeaacdf88f7a155f50a2704bc967aa81fbbb2ab"
CTC_SNAPSHOT = Path("data/models/hf/models--facebook--wav2vec2-large-960h/snapshots") / CTC_REV
CTC_EXTRA = {"fixed005": 0.05, "fixed015": 0.15, "fixed020": 0.20, "fixed030": 0.30,
             "fixed040": 0.40, "fixed050": 0.50}
BS = 8
EPS = 1e-8


def wc(ref, hyp):
    assert ref
    return edit_distance(ref.split(), hyp.split()), edit_distance(ref, hyp)


def score(d, ref, norm, waveform):
    text_norm = norm(d["text"])
    ew, ec = wc(ref, text_norm)
    return dict(d, text_norm=text_norm, word_edits=ew, char_edits=ec, hash=sample_hash(waveform))


def fused(y, x, w):
    assert y.shape == x.shape and 0 <= w <= 1
    return w * y + (1 - w) * x


def confidence(raw, enh):
    return raw["conf"] / (raw["conf"] + enh["conf"] + EPS)


def oracle(raw, enh, n_words):
    rw, ew = raw["word_edits"] / n_words, enh["word_edits"] / n_words
    return (ew + EPS) / (rw + ew + 2 * EPS)


def main(args):
    data = lines(args.manifest)
    if args.dev_only:
        data = [r for r in data if r["split"] == "dev"]
    selected = defaultdict(list)
    for r in data:
        selected[r["split"], r["cfg"]].append(r)
    if args.limit_per_cell is not None:
        selected = {k: v[:args.limit_per_cell] for k, v in selected.items()}

    enh = {(r["id"], r["cfg"]): r for r in lines(GOLD / f"enh_{args.enh_tag or args.tag}.jsonl")}
    out_path = GOLD / f"{args.tag}.jsonl"
    saved = lines(out_path) if out_path.exists() else []
    done = {(r["id"], r["cfg"]): r for r in saved}
    assert len(done) == len(saved)
    missing = [(r["id"], r["cfg"]) for rows in selected.values() for r in rows
               if r["cfg"] != "clean" and (r["id"], r["cfg"]) not in enh]
    if missing:
        raise FileNotFoundError(f"{len(missing)} enhancement files missing, for example {missing[:6]}")
    assert oracle({"word_edits": 0}, {"word_edits": 0}, 11) == 0.5
    assert oracle({"word_edits": 2}, {"word_edits": 0}, 11) < 1e-6
    assert confidence({"conf": 0}, {"conf": 0}) == 0

    load_t = time.perf_counter()
    if args.backend == "w2v":
        from w2v import W2V
        assert (CTC_SNAPSHOT / "pytorch_model.bin").is_file()
        m = W2V(str(CTC_SNAPSHOT))

        def transcribe(xs, lang):
            assert lang == "en"
            return [{k: v for k, v in m.run(x).items() if k != "frame_conf"} for x in xs]

        backend, revision, snapshot, dtype, batch, fixed = CTC, CTC_REV, CTC_SNAPSHOT, "float32", 1, 0.1
        generation_config = {"decoder": "greedy CTC", "Tsallis_q": 0.33}
    else:
        assert (SNAPSHOT / "model.safetensors").is_file()
        m = BatchAsr(str(SNAPSHOT))

        def transcribe(xs, lang):
            return m.transcribe_batch(xs, lang, bs=BS)

        backend, revision, snapshot, dtype, batch, fixed = WHISPER, REV, SNAPSHOT, "bfloat16", BS, 0.5
        generation_config = m.model.generation_config.to_dict()
    torch.cuda.synchronize()
    load_sec = time.perf_counter() - load_t
    print(f"ASR model loaded in {load_sec:.2f}s ({torch.cuda.get_device_name()})", flush=True)
    meta = dict(model=backend, revision=revision, snapshot=str(snapshot), dtype=dtype,
                torch=str(torch.__version__), transformers=transformers.__version__,
                python=platform.python_version(), gpu=torch.cuda.get_device_name(),
                cuda=torch.version.cuda, load_sec=load_sec, batch_size=batch, fixed_weight=fixed,
                generation_config=generation_config, args={k: str(v) for k, v in vars(args).items()})
    config_path = GOLD / f"{args.tag}_settings.json"
    config_path.write_text(json.dumps(meta, indent=2, default=str))
    start = time.perf_counter()
    for split in ("dev", "test"):
        mean = None
        if args.en_controls and split == "test":
            dev_keys = {(r["id"], r["cfg"]) for (sc, cfg), rows in selected.items() if sc == "dev" and cfg != "clean" for r in rows}
            if dev_keys and dev_keys <= done.keys():
                mean = float(np.mean([done[k]["weights"]["conf"] for k in sorted(dev_keys)]))
            meta["mean_conf_dev"] = mean
        for (sc, cfg), cell in selected.items():
            if sc != split:
                continue
            for p in range(0, len(cell), BS):
                batch = cell[p:p + BS]
                keys = [(r["id"], r["cfg"]) for r in batch]
                if all(key in done for key in keys):
                    continue
                assert all(key not in done for key in keys), "Existing output is a partial batch"
                lang = batch[0]["lang"]
                norm = NORM if lang == "en" else vi_norm
                refs = [norm(r["ref"]) for r in batch]
                raws = [audio(r["raw"]) for r in batch]
                assert all(sample_hash(y) == r["raw_hash"] for r, y in zip(batch, raws, strict=True))
                ds = [{} for _ in batch]
                secs = {}
                controls = [{} for _ in batch]
                details = [{} for _ in batch]

                def decode(label, xs):
                    t = time.perf_counter()
                    pred = transcribe(xs, lang)
                    torch.cuda.synchronize()
                    secs[label] = (time.perf_counter() - t) / len(xs)
                    for j, d in enumerate(pred):
                        ds[j][label] = score(d, refs[j], norm, xs[j])

                decode("raw", raws)
                if cfg != "clean":
                    es = [enh[key] for key in keys]
                    enhanced = [audio(e["enh"]) for e in es]
                    assert all(sample_hash(x) == e["enh_hash"] and len(x) == len(y)
                               for e, x, y in zip(es, enhanced, raws, strict=True))
                    decode("enh", enhanced)
                    for j, d in enumerate(ds):
                        controls[j] = {"fixed": fixed, "conf": confidence(d["raw"], d["enh"])}
                        if args.en_controls:
                            controls[j].update(fixed025=0.25, fixed075=0.75,
                                               wer_oa=oracle(d["raw"], d["enh"], len(refs[j].split())))
                            if args.backend == "w2v":
                                controls[j].update(CTC_EXTRA)
                            if mean is not None:
                                controls[j]["mean_dev"] = mean
                            endpoint = "raw" if d["raw"]["conf"] >= d["enh"]["conf"] else "enh"
                            d["switch"] = d[endpoint]
                    for label in controls[0]:
                        decode(label, [fused(y, x, c[label])
                                       for y, x, c in zip(raws, enhanced, controls, strict=True)])
                    if args.dsa:
                        out = [variants(r, y, x, args.legacy_dsa)
                               for r, y, x in zip(batch, raws, enhanced, strict=True)]
                        for label in out[0][0]:
                            decode(label, [v[label] for v, _ in out])
                        details = [d for _, d in out]
                for j, (key, row, ref) in enumerate(zip(keys, batch, refs, strict=True)):
                    record = dict(row, ref_norm=ref, words=len(ref.split()), chars=len(ref), outputs=ds[j],
                                  weights=controls[j], opd=details[j], decode_batch_sec_per_item=secs)
                    if cfg != "clean":
                        record["enhancement"] = es[j]
                    done[key] = record
                    saved.append(record)
                dump(out_path, saved)
                if p == 0 or p + BS >= len(cell) or (p + BS) % 32 == 0:
                    print(f"{split} {cfg} {min(p + BS, len(cell))}/{len(cell)} total={len(saved)} "
                          f"elapsed={time.perf_counter() - start:.1f}s", flush=True)
    meta.update(n_rows=len(saved), wall_sec=time.perf_counter() - start,
                gpu_peak_gib=torch.cuda.max_memory_allocated() / 2**30)
    config_path.write_text(json.dumps(meta, indent=2, default=str))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("tag")
    parser.add_argument("--enh-tag")
    parser.add_argument("--dev-only", action="store_true")
    parser.add_argument("--limit-per-cell", type=int)
    parser.add_argument("--en-controls", action="store_true")
    parser.add_argument("--backend", choices=("lv3", "w2v"), default="lv3")
    parser.add_argument("--dsa", action="store_true")
    parser.add_argument("--legacy-dsa", action="store_true")
    main(parser.parse_args())
