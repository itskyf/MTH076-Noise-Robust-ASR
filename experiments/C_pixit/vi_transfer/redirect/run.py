"""New Track C follow-ups. Run at repo root in the pinned inference environment.

Usage: python experiments/C_pixit/vi_transfer/redirect/run.py stage|decode|score MANIFEST OUTPUT [--check] [--variants V0_auto,V9_filt_sep]
"""

import argparse
import hashlib
import json
import sys
import time
import unicodedata
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

HERE = Path(__file__).resolve()
sys.path[:0] = [str(HERE.parents[2]), str(HERE.parents[4] / "spikes")]
from asr import Asr, edit_distance, normalizer_for
from ms_metrics import cpwer

SR = 16000
MODEL_ID = "openai/whisper-large-v3"
MODEL_REV = "06f233fe06e710322aca913c1bc4249a0d71fce1"
DECODER = "greedy/bfloat16/task=transcribe/max_new_tokens=200"


def load(path):
    return json.loads(path.read_text())


def save(path, result):
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(result, ensure_ascii=False, allow_nan=False) + "\n")
    temporary.replace(path)


def read(path):
    wave, rate = sf.read(path, dtype="float32")
    assert rate == SR and wave.ndim == 1 and np.isfinite(wave).all(), path
    return wave


def separate(row, out, variants, pipe, check):
    import pixit_stages as c

    start = time.perf_counter()
    wave = read(row["audio"])
    refs = [read(path) for path in row["sources"]]
    assert all(len(x) == len(wave) for x in refs), row["id"]
    f, seg, sep = c.local_stage(pipe, wave)
    b = c.binarize(seg, onset=pipe.segmentation.threshold, initial_state=False)
    rc = c.ref_chunks(refs, seg.sliding_window, len(seg.data))
    matrix = c.local_sisdr(sep, b, rc)
    assignment = c.oracle_clusters(matrix, b)
    mix_chunks = c.ref_chunks([wave], seg.sliding_window, len(seg.data))
    local = []
    for i, (isolated, mix) in enumerate(zip(rc, mix_chunks, strict=True)):
        if np.any(np.mean(isolated**2, axis=1) < 1e-7):
            continue
        for j, ref in enumerate(isolated):
            candidates = np.where(assignment[i] == j)[0]
            baseline = c.sisdr(torch.from_numpy(mix[0]), torch.from_numpy(ref))
            k = int(candidates[0]) if len(candidates) else None
            score = float(matrix[i, k, j]) if k is not None else None
            local.append(
                {
                    "chunk": i,
                    "ref": j,
                    "local_source": k,
                    "mixture_sisdr": baseline,
                    "local_sisdr": score,
                    "delta": None if score is None else score - baseline,
                }
            )

    outputs, cache, raw = {}, {}, {}
    for v in variants:
        # V0/V3/V8/V9 take only predictions and mixture audio.
        turns, streams, dbg = c.assemble(pipe, f, seg, sep, cache, **c.VARIANTS[v])
        if streams is None:
            streams = np.zeros((len(wave), 1), np.float32)
        if check and v == "V0_auto":
            official_turns, official_sources = pipe(f)
            assert np.array_equal(
                np.asarray(official_sources.data, np.float32), streams
            ), row["id"]
            assert turns.to_rttm() == official_turns.to_rttm(), row["id"]
        raw[v] = dbg.pop("hard_clusters_raw", np.full(assignment.shape, -2))
        files = [
            c.write_stream(out / f"{v}_{i}.wav", x) for i, x in enumerate(streams.T)
        ]
        kw = c.VARIANTS[v]
        key = (kw.get("emb", "mixture"), False)
        emb = cache.get(key)
        eligible = 0
        if emb is not None:
            if kw.get("filt") == "active":
                eligible = int(
                    (
                        (b.data.sum(1) >= 0.2 * b.data.shape[1])
                        & ~np.isnan(emb).any(axis=2)
                    ).sum()
                )
            else:
                eligible = len(pipe.clustering.filter_embeddings(emb, b)[0])
        collisions = 0
        for ref, clusters in zip(assignment, raw[v], strict=True):
            ix = (ref >= 0) & (clusters >= 0)
            collisions += int(len(set(ref[ix])) > len(set(clusters[ix])))
        outputs[v] = {
            "files": files,
            "eligible_embeddings": eligible,
            "dbg": dbg,
            "assignment_collisions": collisions,
            "raw_clusters": raw[v].tolist(),
            "zero_streams": sum(bool(np.abs(x).max() < 1e-6) for x in streams.T),
        }
    diag = c.diag(pipe, seg, sep, matrix, cache, raw["V0_auto"], len(refs))
    # Preserve missing embedding diagnostics as JSON null.
    for name in ("emb_mix", "emb_sep"):
        for k, value in diag.get(name, {}).items():
            if value is not None and not np.isfinite(value):
                diag[name][k] = None
    return {
        "id": row["id"],
        "stage_seconds": time.perf_counter() - start,
        "parity_check": check,
        "variants": outputs,
        "diagnostic": diag,
        "local_sisdr": local,
    }


def stage(rows, root, variants, check):
    import pixit_stages as c

    torch.backends.cuda.matmul.allow_tf32 = False
    start = time.perf_counter()
    pipe = c.load_pipe()
    load_seconds = time.perf_counter() - start
    for row in rows:
        out = root / row["id"]
        out.mkdir(parents=True, exist_ok=True)
        file = out / "stage.json"
        if not file.exists():
            save(file, separate(row, out, variants, pipe, check))
        print("stage", row["id"], round(load(file)["stage_seconds"], 3), flush=True)
    save(
        root / "stage_runtime.json",
        {
            "gpu": torch.cuda.get_device_name(),
            "load_seconds": load_seconds,
            "wall_seconds": time.perf_counter() - start,
            "peak_alloc_bytes": torch.cuda.max_memory_allocated(),
            "peak_reserved_bytes": torch.cuda.max_memory_reserved(),
        },
    )


def decode(rows, root, variants):
    start = time.perf_counter()
    checkpoint = (
        Path("data/models/hf/models--openai--whisper-large-v3/snapshots") / MODEL_REV
    )
    asr = Asr(str(checkpoint.resolve()))
    load_seconds = time.perf_counter() - start
    cached = root / "asr_cache"
    cached.mkdir(exist_ok=True)

    def transcribe(wave, lang):
        assert 0 < len(wave) <= 30 * SR
        waveform = hashlib.sha256(wave.tobytes()).hexdigest()
        key = hashlib.sha256(
            f"{MODEL_ID}/{MODEL_REV}/{lang}/{DECODER}/{waveform}".encode()
        ).hexdigest()
        file = cached / f"{key}.json"
        if not file.exists():
            silent = bool(np.abs(wave).max() < 1e-6)
            result = {"text": "", "sec": 0} if silent else asr.transcribe(wave, lang)
            save(file, dict(result, silence_guard=silent, waveform_sha256=waveform))
        return load(file)

    for row in rows:
        out = root / row["id"]
        file = out / "decode.json"
        if not file.exists():
            diag = load(out / "stage.json")
            lang = row["lang"]
            preds = {
                v: [transcribe(read(p), lang) for p in diag["variants"][v]["files"]]
                for v in variants
            }
            if lang == "vi":
                for i, intervals in enumerate(row["segments"].values()):
                    (segment,) = intervals
                    source = read(row["sources"][i])
                    preds.setdefault("oracle_sources", []).append(
                        transcribe(
                            source[
                                round(SR * segment["start"]) : round(
                                    SR * segment["stop"]
                                )
                            ],
                            lang,
                        )
                    )
            save(
                file,
                {
                    "model": MODEL_ID,
                    "revision": MODEL_REV,
                    "decoder": DECODER,
                    "lang": lang,
                    "predictions": preds,
                },
            )
        print("decode", row["id"], flush=True)
    save(
        root / "decode_runtime.json",
        {
            "gpu": torch.cuda.get_device_name(),
            "load_seconds": load_seconds,
            "wall_seconds": time.perf_counter() - start,
            "peak_alloc_bytes": torch.cuda.max_memory_allocated(),
            "peak_reserved_bytes": torch.cuda.max_memory_reserved(),
        },
    )


def score(rows, root):
    vi = normalizer_for("vi")
    en = normalizer_for("en")

    def norm_vi(s):
        return " ".join(vi(unicodedata.normalize("NFC", s)).split())

    assert norm_vi("ma\u0303, MÁ/mạ đ d") == "mã má mạ đ d"
    results, missing = [], []
    for row in rows:
        file = root / row["id"] / "decode.json"
        if not file.exists():
            missing.append(row["id"])
            continue
        norm = norm_vi if row["lang"] == "vi" else en
        per_system = {}
        for system, streams in load(file)["predictions"].items():
            hyp = [s["text"] for s in streams]
            errors, words, perm = cpwer(row["refs"], hyp, norm=norm)
            per_system[system] = {
                "errors": errors,
                "reference_tokens": words,
                "cpwer": errors / words,
                "ref_to_hyp_permutation": perm,
                "normalized_refs": list(map(norm, row["refs"])),
                "normalized_hyps": list(map(norm, hyp)),
            }
            if system == "oracle_sources":
                refs = per_system[system]["normalized_refs"]
                hyps = per_system[system]["normalized_hyps"]
                paired = list(zip(refs, hyps, strict=True))
                per_system[system].update(
                    isolated_token_edits=sum(
                        edit_distance(r.split(), h.split()) for r, h in paired
                    ),
                    isolated_char_edits=sum(edit_distance(r, h) for r, h in paired),
                    isolated_ref_chars=sum(len(r) for r in refs),
                )
        results.append(
            {
                "id": row["id"],
                "pair": row.get("pair", row.get("mixture_name")),
                "condition": row["condition"],
                "systems": per_system,
            }
        )
    save(
        root / "scores.json",
        {"expected": len(rows), "missing": missing, "scored": results},
    )
    print(f"score {len(results)}/{len(rows)}", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("stage", choices=("stage", "decode", "score"))
    ap.add_argument("manifest", type=Path)
    ap.add_argument("output", type=Path)
    ap.add_argument("--variants", default="V0_auto,V9_filt_sep")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    rows = list(map(json.loads, args.manifest.read_text().splitlines()))
    assert len({r["id"] for r in rows}) == len(rows)
    variants = args.variants.split(",")
    assert "V0_auto" in variants and all(
        v in ("V0_auto", "V3_sepemb", "V8_filt_mix", "V9_filt_sep") for v in variants
    )
    args.output.mkdir(parents=True, exist_ok=True)
    if args.stage == "stage":
        stage(rows, args.output, variants, args.check)
    elif args.stage == "decode":
        decode(rows, args.output, variants)
    else:
        score(rows, args.output)


if __name__ == "__main__":
    main()
