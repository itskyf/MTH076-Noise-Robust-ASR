"""Print paired counts and stage diagnostics from exported follow-up results.

Usage: python3 experiments/C_pixit/vi_transfer/redirect/summarize.py MANIFEST RESULT_DIR ...
Supply a manifest/result-dir pair for each run.
"""

import json
import statistics
import sys
from collections import defaultdict
from pathlib import Path


def mean(values):
    vals = [v for v in values if v is not None]
    return statistics.mean(vals) if vals else None


def summarize_group(records):
    systems = tuple(records[0][1]["systems"])
    assert all(r[1]["systems"].keys() == set(systems) for r in records)
    refs = sum(r[1]["systems"][systems[0]]["reference_tokens"] for r in records)
    edits = {s: sum(r[1]["systems"][s]["errors"] for r in records) for s in systems}
    diagnostic = [r[2]["diagnostic"] for r in records]
    local = [d for r in records for d in r[2]["local_sisdr"]]
    variants = {
        s: [r[2]["variants"][s] for r in records]
        for s in systems
        if s != "oracle_sources"
    }
    v0_v9 = [
        r[1]["systems"]["V0_auto"]["errors"] - r[1]["systems"]["V9_filt_sep"]["errors"]
        for r in records
    ]
    anchors = [r[1]["systems"].get("oracle_sources", {}) for r in records]
    isolated = None
    if all("isolated_ref_chars" in s for s in anchors):
        isolated = {
            key: sum(s[key] for s in anchors)
            for key in (
                "isolated_token_edits",
                "isolated_char_edits",
                "isolated_ref_chars",
            )
        }
    return {
        "n": len(records),
        "n_pairs": len({r[1]["pair"] for r in records}),
        "ref_tokens": refs,
        "edits": edits,
        "cpwer": {s: e / refs for s, e in edits.items()},
        "V9_help_hurt_tie": [
            sum(d > 0 for d in v0_v9),
            sum(d < 0 for d in v0_v9),
            v0_v9.count(0),
        ],
        "isolated": isolated,
        "predicted_overlap": mean([d["frame_count_frac_ge2"] for d in diagnostic]),
        "overlap_proxy_mean": mean([r[0]["overlap_ratio"] for r in records]),
        "seconds_mean": mean([r[0]["dur_s"] for r in records]),
        "active_embeddings_mean": mean([d["n_active_local"] for d in diagnostic]),
        "cos_mix": mean(
            [d.get("emb_mix", {}).get("cos_two_refs_same_chunk") for d in diagnostic]
        ),
        "cos_sep": mean(
            [d.get("emb_sep", {}).get("cos_two_refs_same_chunk") for d in diagnostic]
        ),
        "local_total": len(local),
        "local_matches": sum(d["delta"] is not None for d in local),
        "local_sisdri": mean([d["delta"] for d in local]),
        "stage": {
            s: {
                "eligible": mean([v["eligible_embeddings"] for v in vs]),
                "one_cluster": sum(v["dbg"].get("n_clusters") == 1 for v in vs),
                "overclustered": sum(v["dbg"].get("n_clusters", 0) > 2 for v in vs),
                "cluster_mean": mean([v["dbg"].get("n_clusters", 0) for v in vs]),
                "zero_streams": sum(v["zero_streams"] for v in vs),
                "dummies": sum(v["dbg"].get("n_dummy_padded", 0) for v in vs),
                "collisions": sum(v["assignment_collisions"] for v in vs),
            }
            for s, vs in variants.items()
        },
    }


def load_run(manifest, root):
    scores = json.loads((root / "scores.json").read_text())
    manifest = {r["id"]: r for r in map(json.loads, manifest.read_text().splitlines())}
    assert len(manifest) == scores["expected"]
    for row in scores["scored"]:
        uid = row["id"]
        yield manifest[uid], row, json.loads((root / uid / "stage.json").read_text())
    if scores["missing"]:
        print("Missing", scores["missing"], file=sys.stderr)


def main():
    assert len(sys.argv) > 2 and len(sys.argv) % 2 == 1
    records = [
        r
        for m, root in zip(sys.argv[1::2], sys.argv[2::2], strict=True)
        for r in load_run(Path(m), Path(root))
    ]
    assert len(records) == len({r[0]["id"] for r in records})
    groups, pairs = defaultdict(list), defaultdict(list)
    for rec in records:
        condition = rec[0]["condition"]
        groups[condition].append(rec)
        pairs[rec[1]["pair"], condition].append(rec)
    scores = {cond: summarize_group(rs) for cond, rs in sorted(groups.items())}
    counts = {
        f"{pair}/{cond}": summarize_group(rs)
        for (pair, cond), rs in sorted(pairs.items())
    }
    sensitivity = {}
    unity_gain = {}
    if records[0][0]["lang"] == "vi":
        for cond, rs in sorted(groups.items()):
            no_digits = [
                r
                for r in rs
                if not any(
                    ch.isnumeric()
                    for s in r[1]["systems"].values()
                    for t in s["normalized_hyps"] + s["normalized_refs"]
                    for ch in t
                )
            ]
            sensitivity[cond] = {
                "excluded": len(rs) - len(no_digits),
                "results": summarize_group(no_digits) if no_digits else None,
            }
    else:
        limited = {r[1]["pair"] for r in records if r[0].get("noise_gain", 1) != 1}
        for cond, rs in sorted(groups.items()):
            subset = [r for r in rs if r[1]["pair"] not in limited]
            unity_gain[cond] = {
                "excluded": len(rs) - len(subset),
                "results": summarize_group(subset) if subset else None,
            }
    print(
        json.dumps(
            {
                "conditions": scores,
                "pairs": counts,
                "digit_free_sensitivity": sensitivity,
                "unity_gain_sensitivity": unity_gain,
            },
            indent=2,
            ensure_ascii=False,
        )
    )


if __name__ == "__main__":
    main()
