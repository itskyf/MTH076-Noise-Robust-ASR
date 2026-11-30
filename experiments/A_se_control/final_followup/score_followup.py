"""Verify matched comparisons and regenerate pooled counts, paired intervals and traces."""
import json
import sys
from collections import Counter
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "followup"))
from inputs import DATA, GOLD, audio, lines, sample_hash
from summarize import by_speaker, pooled, qdata

OUT = GOLD.with_name("final_followup")
SILVER = DATA.with_name("final_followup")
FOUR = ("raw", "enh", "fixed", "conf")
FRAME = FOUR + ("frame", "frame_utt_mean", "frame_dev_mean")


def indexed(rows):
    keyed = {(r["id"], r["cfg"]): r for r in rows}
    assert len(keyed) == len(rows)
    return keyed


def stats(rows, methods, pairs, cluster="speaker", extra=None):
    contrasts = {f"{a}-{b}": {a: 1, b: -1} for a, b in pairs}
    contrasts.update(extra or {})
    units, idx, counts = by_speaker([dict(r, speaker=r[cluster]) for r in rows])
    st = pooled(rows, units, methods, contrasts, idx, counts)
    st["speakers"] = len({r["speaker"] for r in rows})
    st["paired_unit"] = cluster
    st["paired_units"] = len(units)
    return st


def split_stats(rows, methods, pairs, extra=None):
    groups = {cfg: [r for r in rows if r["cfg"] == cfg] for cfg in sorted({r["cfg"] for r in rows})}
    return {name: stats(cell, methods, pairs, extra=extra) for name, cell in (("all", rows), *groups.items())}


def analyze_frame():
    rows = lines(OUT / "frame.jsonl")
    expected = indexed([r for r in lines(DATA / "en.jsonl") if r["cfg"] != "clean"])
    original = indexed([r for r in lines(GOLD / "ctc.jsonl") if r["cfg"] != "clean"])
    new = indexed(rows)
    assert new.keys() == expected.keys() == original.keys()
    match = {m: Counter() for m in FOUR}
    with np.load(OUT / "frame_weights.npz") as weights:
        assert len(weights.files) == len(rows)
        for key, r in new.items():
            assert r["raw_hash"] == expected[key]["raw_hash"]
            assert r["outputs"]["raw"]["hash"] == r["raw_hash"]
            assert r["outputs"]["enh"]["hash"] == r["enhancement"]["enh_hash"]
            assert weights[r["trace"]].shape == (3, r["n_frames"])
            assert len(r["outputs"]) == (len(FRAME) if r["split"] == "test" else len(FRAME) - 1)
            for m in FOUR:
                a, b = r["outputs"][m], original[key]["outputs"][m]
                for field in ("hash", "text_norm", "word_edits"):
                    match[m][field] += int(a[field] == b[field])
    drift = [abs(r["weights"]["conf"] - original[key]["weights"]["conf"]) for key, r in new.items()]
    rows = [r for r in rows if r["split"] == "test"]
    pairs = (("frame", "conf"), ("frame", "fixed"), ("frame", "frame_utt_mean"),
             ("frame", "frame_dev_mean"), ("conf", "fixed"), ("fixed", "enh"))
    return dict(groups=split_stats(rows, FRAME, pairs), old_match_counts_all=match,
                old_weight_drift=dict(mean_abs=float(np.mean(drift)), max_abs=max(drift)),
                lag_counts=Counter(r["enhancement"]["lag"] for r in rows),
                conf_weights=qdata([r["weights"]["conf"] for r in rows]),
                frame_mean_weights=qdata([r["weights"]["frame_utt_mean"] for r in rows]),
                mean_within_frame_sd=float(np.mean([r["frame_std"] for r in rows])))


def analyze_native():
    rows = lines(OUT / "native.jsonl")
    plan = indexed([r for r in lines(DATA / "vi.jsonl") if r["split"] == "test" and r["cfg"] != "clean"])
    hf = indexed([r for r in lines(GOLD / "vi.jsonl") if r["split"] == "test" and r["cfg"] != "clean"])
    assert indexed(rows).keys() == hf.keys() == plan.keys()
    matches = {}
    trace_summary = {}
    for m in FOUR:
        native = [r["outputs"][m] for r in rows]
        other = [hf[r["id"], r["cfg"]]["outputs"][m] for r in rows]
        matches[m] = dict(
            hash=sum(a["hash"] == b["hash"] for a, b in zip(native, other, strict=True)),
            text=sum(a["text_norm"] == b["text_norm"] for a, b in zip(native, other, strict=True)),
            confidence_mean_abs=float(np.mean([abs(a["conf"] - b["conf"])
                                               for a, b in zip(native, other, strict=True)])),
        )
        trace_summary[m] = dict(
            segments=Counter(len(a["segments"]) for a in native),
            windows=Counter(len(a["window_attempts"]) for a in native),
            fallback_attempts=sum(len(w) - 1 for a in native for w in a["window_attempts"]),
            clips_with_fallback=sum(any(len(w) > 1 for w in a["window_attempts"]) for a in native),
            skipped_windows=sum(w[-1]["skip_no_speech"] for a in native for w in a["window_attempts"]),
            final_temperatures=Counter(w[-1]["temperature"] for a in native for w in a["window_attempts"]),
            n_tokens=qdata([a["n_tokens"] for a in native]),
            mean_call_sec=float(np.mean([r["decode_sec"][m] for r in rows])),
        )
    assert all(matches[m]["hash"] == len(rows) for m in ("raw", "enh", "fixed"))
    for r in rows:
        h = hf[r["id"], r["cfg"]]
        assert h["ref_norm"] == r["ref_norm"] and plan[r["id"], r["cfg"]]["raw_hash"] == r["raw_hash"]
        r["outputs"].update({f"hf_{m}": h["outputs"][m] for m in FOUR})
    pairs = (("conf", "fixed"), ("fixed", "raw"), ("enh", "raw"), ("hf_conf", "hf_fixed"))
    interaction = {"decoder_delta": {"conf": 1, "fixed": -1, "hf_conf": -1, "hf_fixed": 1}}
    return dict(groups=split_stats(rows, FOUR + tuple(f"hf_{m}" for m in FOUR), pairs, interaction),
                matches=matches, trace=trace_summary, weights=qdata([r["weights"]["conf"] for r in rows]),
                hf_weights=qdata([r["weights"]["conf"] for r in hf.values()]))


def analyze_real():
    rows = lines(OUT / "chime6.jsonl")
    chosen = indexed(lines(SILVER / "chime6_selection.jsonl"))
    waves = indexed(lines(SILVER / "chime6.jsonl"))
    assert indexed(rows).keys() == chosen.keys() == waves.keys()
    for r in rows:
        k = r["id"], r["cfg"]
        assert r["ref_norm"] == chosen[k]["ref_norm"]
        for m, path in (("raw", r["raw"]), ("enh", r["enhancement"]["enh"])):
            assert sample_hash(audio(path)) == r["outputs"][m]["hash"]
    groups = {room: [r for r in rows if r["room"] == room] for room in ("kitchen", "dining", "living")}
    for session in sorted({r["session"] for r in rows}):
        home = [r for r in rows if r["session"] == session]
        for room in ("kitchen", "dining", "living"):
            groups[f"{session}_{room}"] = [r for r in home if r["room"] == room]
    out = {}
    pairs = (("enh", "raw"), ("fixed", "raw"), ("conf", "raw"), ("conf", "fixed"))
    for name, cell in groups.items():
        st = stats(cell, FOUR, pairs, cluster="session")
        st["weights"] = qdata([r["weights"]["conf"] for r in cell])
        st["paired_fixed_raw"] = dict(Counter(
            int(np.sign(r["outputs"]["fixed"]["word_edits"] - r["outputs"]["raw"]["word_edits"]))
            for r in cell))
        out[name] = st
    return dict(groups=out, lag_counts=Counter(r["enhancement"]["lag"] for r in rows),
                rms_ratio=qdata([r["enhancement"]["rms_ratio"] for r in rows]),
                duration_sec=sum(r["samples"] for r in rows) / 16000)


if __name__ == "__main__":
    all_jobs = {"frame": analyze_frame, "native": analyze_native, "chime6": analyze_real}
    jobs = sys.argv[1:] or list(all_jobs)
    for job in jobs:
        report = all_jobs[job]()
        (OUT / f"{job}_summary.json").write_text(json.dumps(report, indent=2))
        for name, st in report["groups"].items():
            tab = st["words"]
            print(job, name, st["rows"], tab["units"], {k: round(v["rate"], 2) for k, v in tab["rates"].items()})
            print(tab["contrasts"])
