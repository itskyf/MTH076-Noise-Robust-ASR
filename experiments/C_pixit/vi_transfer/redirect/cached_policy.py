"""Replay a dev-selected predicted-overlap switch on cached English Track C outputs.

Usage: python3 experiments/C_pixit/vi_transfer/redirect/cached_policy.py
"""

import json
from pathlib import Path

GOLD = Path("data/gold/C")
OUT = GOLD / "vi_transfer_redirect"
V0 = "V0_auto"
V9 = "V9_filt_sep"
GRID = (0.0, 0.02, 0.05, 0.1, 0.2, 0.3, 0.5, 1.01)


def lines(name):
    return list(map(json.loads, (GOLD / name).read_text().splitlines()))


def cases(diag_path, score_path, split):
    diag = {
        r["id"]: r["frame_count_frac_ge2"]
        for r in lines(diag_path)
        if r["split"] == split
    }
    scores = {}
    for row in lines(score_path):
        if row["split"] == split and row["system"] in (V0, V9):
            scores.setdefault(row["id"], {})[row["system"]] = row
    assert diag.keys() == scores.keys()
    for sid, systems in scores.items():
        assert systems.keys() == {V0, V9}
        a, b = systems[V0], systems[V9]
        assert a["n_ref"] == b["n_ref"] > 0 and a["condition"] == b["condition"]
        yield {
            "id": sid,
            "condition": a["condition"],
            "overlap_pred": diag[sid],
            "n_ref": a["n_ref"],
            "V0": a["errors"],
            "V9": b["errors"],
        }


def summary(rows):
    errors = {system: sum(r[system] for r in rows) for system in ("V0", "V9", "switch")}
    count = sum(r["n_ref"] for r in rows)
    return {
        "n": len(rows),
        "n_ref": count,
        "errors": errors,
        "cpwer": {k: v / count for k, v in errors.items()},
        "n_v9": sum(r["chosen"] == V9 for r in rows),
    }


def main():
    dev = list(cases("stage_diag_filt.jsonl", "per_session_main.jsonl", "dev"))
    sweep = {
        t: sum(r["V9" if r["overlap_pred"] >= t else "V0"] for r in dev) for t in GRID
    }
    threshold = min(GRID, key=lambda t: (sweep[t], t))
    assert sweep[GRID[0]] == sum(r["V9"] for r in dev)
    assert sweep[GRID[-1]] == sum(r["V0"] for r in dev)
    reports = {}
    for label, rows in {
        "dev": dev,
        "main_test": list(
            cases("stage_diag_filt.jsonl", "per_session_main.jsonl", "test")
        ),
        "confirmation_replay": list(
            cases("stage_diag_confirm.jsonl", "per_session_confirm.jsonl", "confirm")
        ),
        "noisy_rirs5_replay": list(
            cases("stage_diag_rirs5.jsonl", "per_session_rirs5.jsonl", "test")
        ),
    }.items():
        for r in rows:
            r["chosen"] = V9 if r["overlap_pred"] >= threshold else V0
            r["switch"] = r["V9" if r["chosen"] == V9 else "V0"]
        reports[label] = {
            "pooled": summary(rows),
            "conditions": {
                cond: summary([r for r in rows if r["condition"] == cond])
                for cond in sorted({r["condition"] for r in rows})
            },
            "rows": rows,
        }
    OUT.mkdir(parents=True, exist_ok=True)
    report = {
        "threshold": threshold,
        "dev_errors_by_threshold": sweep,
        "reports": reports,
    }
    (OUT / "cached_policy.json").write_text(json.dumps(report, indent=2) + "\n")
    print("Threshold", threshold, sweep)
    for name, report in reports.items():
        print(name, report["pooled"])


if __name__ == "__main__":
    main()
