"""Summarize matched WER/CER, speaker-cluster intervals, confidence and OPD diagnostics."""
import argparse
import json
from collections import defaultdict
from pathlib import Path

import numpy as np

from inputs import GOLD, lines
from mechanism import DSA, WEIGHTS

METHODS = ("raw", "enh", "fixed005", "fixed", "fixed015", "fixed020", "fixed025", "fixed030",
           "fixed040", "fixed050", "fixed075", "conf", "mean_dev", "switch", "wer_oa")
DSA_METHODS = ("raw", "enh", *DSA, "legacy_target", "legacy_target_noise", "legacy_target_artifact")
N_BOOT = 10_000


def by_speaker(rows):
    speakers, index = np.unique([r["speaker"] for r in rows], return_inverse=True)
    n = len(speakers)
    rng = np.random.default_rng(0)
    counts = rng.multinomial(n, np.full(n, 1 / n), N_BOOT)
    return speakers, index, counts


def quant(x):
    return np.percentile(x, [2.5, 97.5]).tolist()


def qdata(values):
    return np.percentile(values, [0, 25, 50, 75, 100]).tolist()


def pooled(rows, speakers, methods, contrasts, index, counts):
    group = {"rows": len(rows), "sources": len({r["id"] for r in rows}), "speakers": len(speakers)}
    for unit, edit in (("words", "word_edits"), ("chars", "char_edits")):
        den = np.bincount(index, [r[unit] for r in rows], minlength=len(speakers))
        assert np.all(den > 0)
        e = np.array([[r["outputs"][m][edit] for m in methods] for r in rows])
        per_speaker = np.zeros((len(speakers), len(methods)))
        np.add.at(per_speaker, index, e)
        total = e.sum(axis=0)
        point = 100 * total / den.sum()
        bootstrap = 100 * counts @ per_speaker / (counts @ den)[:, None] if len(speakers) >= 10 else None
        results = {m: {"edits": int(total[j]), "rate": float(point[j]),
                       "ci": quant(bootstrap[:, j]) if bootstrap is not None else None}
                   for j, m in enumerate(methods)}
        diff = {}
        for label, signed in contrasts.items():
            if any(m not in methods for m in signed):
                continue
            weight = np.array([signed.get(m, 0) for m in methods])
            diff[label] = {"delta": float(point @ weight),
                           "ci": quant(bootstrap @ weight) if bootstrap is not None else None}
        group[unit] = {"units": int(den.sum().item()), "rates": results, "contrasts": diff}
    return group


def rank_audit(rows, speakers, index, counts):
    e_raw = np.array([r["outputs"]["raw"]["word_edits"] for r in rows])
    e_enh = np.array([r["outputs"]["enh"]["word_edits"] for r in rows])
    diff = np.array([r["outputs"]["raw"]["conf"] - r["outputs"]["enh"]["conf"] for r in rows])
    positive, negative = e_raw < e_enh, e_raw > e_enh
    tied = e_raw == e_enh
    correct = (positive & (diff >= 0)) | (negative & (diff < 0))
    info = dict(ties=int(tied.sum()), correct=int(correct.sum()), wrong=int((~(tied | correct)).sum()),
                conf_ties=int((diff == 0).sum()),
                weights={k: qdata([r["weights"][k] for r in rows]) for k in rows[0]["weights"]
                         if all(k in r["weights"] for r in rows)},
                confidences={k: qdata([r["outputs"][k]["conf"] for r in rows]) for k in ("raw", "enh")})
    info["non_tie_accuracy"] = float(correct.sum() / (~tied).sum()) if (~tied).any() else None
    info["neutral_tie_accuracy"] = float((correct.sum() + 0.5 * tied.sum()) / len(rows))
    if positive.any() and negative.any():
        delta = diff[positive, None] - diff[None, negative]
        pair = (delta > 0) + 0.5 * (delta == 0)
        info["auroc_non_ties"] = float(pair.mean())
        wins = np.zeros((len(speakers), len(speakers)))
        np.add.at(wins, (index[positive, None], index[None, negative]), pair)
        p = np.bincount(index[positive], minlength=len(speakers))
        n = np.bincount(index[negative], minlength=len(speakers))
        den = (counts @ p) * (counts @ n)
        valid = den > 0
        info["auroc_bootstrap_valid"] = int(valid.sum())
        if len(speakers) >= 10 and valid.sum() >= 9500:
            info["auroc_ci"] = quant(np.sum((counts[valid] @ wins) * counts[valid], axis=1) / den[valid])
    info["strata"] = {}
    for key, m in (("correct", correct), ("wrong", ~(tied | correct)), ("equal_error", tied)):
        sub = [r for r, keep in zip(rows, m, strict=True) if keep]
        if not sub:
            continue
        units = sum(r["words"] for r in sub)
        totals = {method: sum(r["outputs"][method]["word_edits"] for r in sub)
                  for method in ("raw", "enh", "fixed", "conf", "switch", "wer_oa")
                  if all(method in r["outputs"] for r in sub)}
        edits = np.array([[r["outputs"][m]["word_edits"] for m in ("raw", "enh", "fixed", "conf")] for r in sub])
        raw, enh, fixed, conf = edits.T
        info["strata"][key] = dict(n=len(sub), ref_units=units, edits=totals,
                                  wer={method: 100 * v / units for method, v in totals.items()},
                                  conf_beats_both=int((conf < np.minimum(raw, enh)).sum()),
                                  conf_vs_fixed=[int((conf < fixed).sum()), int((conf == fixed).sum()),
                                                 int((conf > fixed).sum())])
    return info


def cohort(rows, methods, contrasts, rank=False):
    if not rows:
        return None
    methods = [m for m in methods if all(m in r["outputs"] for r in rows)]
    speakers, index, counts = by_speaker(rows)
    out = pooled(rows, speakers, methods, contrasts, index, counts)
    if rank:
        out["rank"] = rank_audit(rows, speakers, index, counts)
    return out


def cmp(method, base):
    return {method: 1, base: -1}


def assess(rows, expected):
    assert len({(r["cfg"], r["id"]) for r in rows}) == len(rows)
    saved_keys = {(r["cfg"], r["id"]) for r in rows}
    missing = [(r["cfg"], r["id"]) for r in expected if (r["cfg"], r["id"]) not in saved_keys]
    output = {"decoded_rows": len(rows), "expected_rows": len(expected), "missing": missing}
    aln = [r["enhancement"] for r in rows if "enhancement" in r]
    if aln:
        output["se"] = dict(rate_ratio=qdata([r["rms_ratio"] for r in aln]),
                            align_max_abs=max(abs(r["lag"]) for r in aln),
                            lengths_adjusted=sum(r["enhancement"]["samples_out"] != r["samples"]
                                                 for r in rows if "enhancement" in r),
                            se_sec=qdata([r["sec"] for r in aln]))
    test = [r for r in rows if r["split"] == "test"]
    clean = {r["id"]: r for r in test if r["cfg"] == "clean"}
    dev = [r for r in rows if r["split"] == "dev" and r["cfg"] != "clean"]
    output["dev"] = cohort(dev, METHODS, {})
    output["clean"] = cohort(list(clean.values()), ("raw",), {})
    dsa = [r for r in rows if r["opd"]]
    cfgs = sorted({r["cfg"] for r in rows if r["cfg"] != "clean"})
    output["fusion"], output["dsa"], output["digit_free"] = {}, {}, {}
    for cfg in ["all", *cfgs]:
        subset = [r for r in test if r["cfg"] != "clean" and cfg in ("all", r["cfg"])]
        if subset:
            for r in subset:
                o = r["outputs"]
                endpoints = [o[k] for k in ("raw", "enh")]
                grid = [o[k] for k in o if k in ("raw", "enh") or k.startswith("fixed")]
                if "wer_oa" in o:
                    o["oracle_endpoint"] = min(endpoints, key=lambda v: v["word_edits"])
                    o["oracle_grid"] = min(grid, key=lambda v: v["word_edits"])
                if r["id"] in clean:
                    o["clean"] = clean[r["id"]]["outputs"]["raw"]
            output["fusion"][cfg] = cohort(subset, (*METHODS, "clean", "oracle_endpoint", "oracle_grid"),
                {"enh−raw": cmp("enh", "raw"), "fixed−raw": cmp("fixed", "raw"),
                 "fixed−enh": cmp("fixed", "enh"), "conf−mean_dev": cmp("conf", "mean_dev"), **{m + "−fixed": cmp(m, "fixed")
                     for m in ("conf", "mean_dev", "switch", "wer_oa", "oracle_endpoint", "oracle_grid")},
                 **{m + "−clean": cmp(m, "clean") for m in ("raw", "fixed", "enh", "conf")}}, rank=True)
            if subset[0]["lang"] == "vi":
                labels = ("clean", "raw", "enh", "fixed", "conf")
                digit_free = [r for r in subset if not any(
                    ch.isdecimal() for text in (r["ref_norm"], *(r["outputs"][k]["text_norm"] for k in labels))
                    for ch in text)]
                output["digit_free"][cfg] = cohort(digit_free, labels,
                   {"fixed−raw": cmp("fixed", "raw"), "fixed−enh": cmp("fixed", "enh"),
                    "conf−fixed": cmp("conf", "fixed")})
        subset_dsa = [r for r in dsa if cfg in ("all", r["cfg"])]
        if not subset_dsa:
            continue
        scoped = {"all": subset_dsa}
        if "clip_samples" in subset_dsa[0]:
            scoped["unclipped"] = [r for r in subset_dsa if not r["clip_samples"]]
            scoped["clipped"] = [r for r in subset_dsa if r["clip_samples"]]
        output["dsa"][cfg] = {}
        for label, refset in scoped.items():
            if not refset:
                continue
            v = cohort(refset, DSA_METHODS,
                    {**{m + "−target": cmp(m, "target") for m in DSA[1:]},
                     "artifact_vs_noise_at_artifact_energy": cmp("target_artifact", "noise_to_artifact"),
                     "artifact_vs_noise_at_noise_energy": cmp("artifact_to_noise", "target_noise"),
                     "noise_vs_artifact_at_actual_energy": cmp("target_noise", "target_artifact"),
                     "interaction": {"reconstructed": 1, "target_noise": -1, "target_artifact": -1, "target": 1},
                     "reconstructed−enh": cmp("reconstructed", "enh"),
                     **{m + "−legacy": cmp(m, "legacy_" + m) for m in DSA[:3]}})
            same = [r["outputs"]["reconstructed"]["text"] == r["outputs"]["enh"]["text"] for r in refset]
            v["opd"] = dict(
                recon_text_mismatches=len(same) - sum(same),
                recon_f32_exact=sum(r["opd"]["recon_f32_equal"] for r in refset),
                positive_xy=sum(r["opd"]["inner_x_y"] > 0 for r in refset),
                w=WEIGHTS.tolist(),
                snr=qdata([r["snr_db"] for r in refset]),
                clean_gain=qdata([r.get("clean_regression_gain", r.get("gain", 1.0)) for r in refset]),
                lag_max_abs=max(abs(r.get("clean_lag", 0)) for r in refset),
                curves=np.median([r["opd"]["curves"] for r in refset], axis=0).tolist(),
                old_curves=np.median([r["opd"]["old_curves"] for r in refset], axis=0).tolist(),
            )
            for k in ("pair_cos", "old_pair_cos", "column_error", "old_column_error",
                      "components_legacy_rel", "matched_energy_rel"):
                v["opd"][k] = [qdata(col) for col in np.array([r["opd"][k] for r in refset]).T]
            for k in ("raw_artifact_relative", "largest_linearity_error", "oa_artifact_relative",
                      "recon_rel", "recon_f32_max_abs", "ps_legacy_rel", "psn_legacy_rel", "mix_additivity_max_abs", "mix_additivity_relative"):
                v["opd"][k] = qdata([r["opd"][k] for r in refset])
            output["dsa"][cfg][label] = v
    return output


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("tag")
    p.add_argument("manifest", type=Path)
    args = p.parse_args()
    result = assess(lines(GOLD / f"{args.tag}.jsonl"), lines(args.manifest))
    out = GOLD / f"{args.tag}_summary.json"
    out.write_text(json.dumps(result, indent=1, ensure_ascii=False))
    print(out, result["decoded_rows"], "/", result["expected_rows"])
