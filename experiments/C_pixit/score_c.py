"""Track C scoring: cpWER (own validated implementation spikes/ms_metrics.cpwer; MeetEval cross-check in meeteval_check_c.py), matched SI-SDR(i), DER (collar 0.25, overlap included,
official-metadata reference, whole-file UEM) per system/variant/session, pooled per nominal overlap with 95% CIs from a mixture-clustered bootstrap (10k resamples, stratified by condition).
Usage: data/envs/pya/bin/python experiments/C_pixit/score_c.py [--hyps data/gold/C/hyps.json] [--vdir data/silver/C/pixit_variants] [--tag main]
Writes data/gold/C/per_session_<tag>.jsonl, data/gold/C/metrics_<tag>.json and data/gold/C/tables_<tag>.md. Split: 'test' (48 mixtures, primary), 'dev' (16), 'all' (64); nothing was tuned."""
import argparse, itertools, json, sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
from pyannote.core import Annotation, Segment
from pyannote.metrics.diarization import DiarizationErrorRate

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "spikes"))
from ms_metrics import cpwer
from sisdr import fit, sisdr

ap = argparse.ArgumentParser(); ap.add_argument("--manifest", default="data/silver/C/manifest.jsonl"); ap.add_argument("--hyps", default="data/gold/C/hyps.json")
ap.add_argument("--vdir", default="data/silver/C/pixit_variants"); ap.add_argument("--tag", default="main"); ap.add_argument("--nboot", type=int, default=10000); ap.add_argument("--cond", default="clean", help="condition suffix: clean | rirs5"); ap.add_argument("--splits", default="test,dev,all"); ap.add_argument("--primary", default="test")
a = ap.parse_args()
mix = {r["id"]: r for r in map(json.loads, open(a.manifest)) if r["task"] == "mix"}; hy = json.load(open(a.hyps))
CONDS = [f"overlap{o}_{a.cond}" for o in (0, 20, 60, 100)]
rows = []  # (system, id, condition, split, errors, n_ref, extra)
seps = {v.name: {s["id"]: s for s in map(json.loads, open(v / "sep_manifest.jsonl"))} for v in Path(a.vdir).iterdir() if (v / "sep_manifest.jsonl").exists()}


def ref_ann(m):
    an = Annotation()
    for spk, segs in m["segments"].items():
        for s in segs: an[Segment(s["start"], s["stop"])] = spk
    return an


for sysname, d in hy.items():
    for sid, hyps in d.items():
        m = mix[sid]; e, n, perm = cpwer(m["refs"], hyps); ex = dict(n_streams=len(hyps), n_empty_streams=sum(not h.strip() for h in hyps))
        if sysname in seps:
            s = seps[sysname][sid]; ex_sd = bool(s["streams"]); refs = [torch.as_tensor(sf.read(p, dtype="float32")[0]) for p in m["sources"]]; L = len(refs[0]); mixw = fit(torch.as_tensor(sf.read(m["audio"], dtype="float32")[0]), L)
            ests = [fit(torch.as_tensor(sf.read(p, dtype="float32")[0]), L) for p in s["streams"]]
            if not ex_sd: ests = [torch.zeros(L)]
            while len(ests) < len(refs): ests.append(torch.zeros(L))
            best = max(itertools.permutations(range(len(ests)), len(refs)), key=lambda p: sum(sisdr(ests[j], refs[i]) for i, j in enumerate(p)))
            sd = [sisdr(ests[j], refs[i]) for i, j in enumerate(best)]; base = [sisdr(mixw, refs[i]) for i in range(len(refs))]
            if ex_sd: ex.update(sisdr=sd, sisdri=[x - y for x, y in zip(sd, base)])
            dm = DiarizationErrorRate(collar=0.25, skip_overlap=False); hyp = Annotation()
            for st, en, sp in s["turns"]: hyp[Segment(st, en)] = sp
            dd = dm(ref_ann(m), hyp, detailed=True); ex.update(der=dict(total=dd["total"], fa=dd["false alarm"], miss=dd["missed detection"], conf=dd["confusion"]), n_hyp_spk=len(hyp.labels()))
        rows.append(dict(system=sysname, id=sid, condition=m["condition"], split=m["split"], errors=e, n_ref=n, cpwer=e / n, **ex))
# dev-only selection of the clustering threshold (PixIT Sec. 2.2: delta tuned on dev); alias system 'V12_best_dev' = rows of the dev-best threshold, evaluated on test once
th = {}  # candidates: the 0.68 pipeline default (= V9_filt_sep, A + B) and the swept V12 thresholds; dev-only selection, ties -> closest to the default
thr = lambda k: 0.68 if k == "V9_filt_sep" else float(k[6:])
for r in rows:
    if (r["system"].startswith("V12_th") or r["system"] == "V9_filt_sep") and r["split"] == "dev": th.setdefault(r["system"], [0, 0]); th[r["system"]][0] += r["errors"]; th[r["system"]][1] += r["n_ref"]
sel_th = None
if len(th) > 1:
    sel_th = min(th, key=lambda k: (round(th[k][0] / th[k][1], 6), abs(thr(k) - 0.68))); print("dev cpWER per threshold:", {thr(k): round(v[0] / v[1], 4) for k, v in sorted(th.items(), key=lambda kv: thr(kv[0]))}, "-> selected", sel_th)
    rows += [dict(r, system="V12_best_dev") for r in rows if r["system"] == sel_th]
Path(f"data/gold/C/per_session_{a.tag}.jsonl").write_text("\n".join(json.dumps(r) for r in rows) + "\n")

rng = np.random.default_rng(0)
by = defaultdict(dict)  # (system) -> id -> row
for r in rows: by[r["system"]][r["id"]] = r


def sel(split): return [i for i, m in mix.items() if split == "all" or m["split"] == split]


def stat(system, ids, key):  # (numerator, denominator) arrays per id; ratio metrics pool over resampled ids, per-session metrics average
    rs = [by[system][i] for i in ids]
    if key == "cpwer": return np.array([r["errors"] for r in rs], float), np.array([r["n_ref"] for r in rs], float)
    if key == "der": return np.array([r["der"]["fa"] + r["der"]["miss"] + r["der"]["conf"] for r in rs]), np.array([r["der"]["total"] for r in rs])
    v = np.array([np.mean(r[key]) for r in rs]); return v, np.ones(len(rs))


def boot_idx(ids_by_cond, nboot):
    """resample mixtures within each condition (cluster = mixture, stratified); returns (nboot, n) global index array"""
    out, off = [], 0
    for c, ids_c in ids_by_cond.items():
        out.append(off + rng.integers(0, len(ids_c), (nboot, len(ids_c)))); off += len(ids_c)
    return np.concatenate(out, 1)


def ratio(num, den, idx): return num[idx].sum(1) / np.maximum(den[idx].sum(1), 1e-9)


def sel(split): return [i for i, m in mix.items() if split == "all" or m["split"] == split]


def table(split, key="cpwer", systems=None):
    systems = systems or list(by); res = {}
    for c in CONDS + ["pooled"]:
        ids_by = {cc: [i for i in sel(split) if mix[i]["condition"] == cc] for cc in (CONDS if c == "pooled" else [c])}; ids = [i for v in ids_by.values() for i in v]; idx = boot_idx(ids_by, a.nboot)
        for s in systems:
            if not all(i in by[s] for i in ids) or (key != "cpwer" and key not in next(iter(by[s].values()))): continue
            num, den = stat(s, ids, key); bs = ratio(num, den, idx); lo, hi = np.percentile(bs, [2.5, 97.5])
            res.setdefault(s, {})[c] = dict(value=float(num.sum() / den.sum()), lo=float(lo), hi=float(hi), n=len(ids))
    return res


def paired(split, s1, s2, key="cpwer"):
    out = {}
    for c in CONDS + ["pooled"]:
        ids_by = {cc: [i for i in sel(split) if mix[i]["condition"] == cc] for cc in (CONDS if c == "pooled" else [c])}; ids = [i for v in ids_by.values() for i in v]
        if not all(i in by[s1] and i in by[s2] for i in ids): continue
        idx = boot_idx(ids_by, a.nboot); n1, d1 = stat(s1, ids, key); n2, d2 = stat(s2, ids, key); bs = ratio(n1, d1, idx) - ratio(n2, d2, idx); lo, hi = np.percentile(bs, [2.5, 97.5])
        out[c] = dict(diff=float(n1.sum() / d1.sum() - n2.sum() / d2.sum()), lo=float(lo), hi=float(hi))
    return out


metrics = {}
for split in a.splits.split(","):
    metrics[split] = dict(cpwer=table(split), der=table(split, "der"), sisdri=table(split, "sisdri"), sisdr=table(split, "sisdr"))
PAIRS = [("V0_auto", "V1_k2"), ("V9_filt_sep", "V5_oracle_assign"), ("V0_auto", "V12_th0.8"), ("V0_auto", "V5_oracle_assign"), ("V1_k2", "V5_oracle_assign"), ("V5_oracle_assign", "V6_oracle_assign_oracle_act"), ("V6_oracle_assign_oracle_act", "oracle_sources"),
         ("V0_auto", "V0_noleak"), ("V0_auto", "V8_filt_mix"), ("V9_filt_sep", "V12_best_dev"), ("V9_filt_sep", "V13_filt_sep_cnorm"), ("V5_oracle_assign", "V14_oracle_assign_cnorm"), ("V0_auto", "V12_best_dev"), ("V12_best_dev", "V5_oracle_assign"), ("V1_k2", "V12_best_dev"), ("V0_auto", "V9_filt_sep"), ("V1_k2", "V10_filt_sep_k2"), ("V1_k2", "V11_filt_mix_k2"), ("V8_filt_mix", "V5_oracle_assign"), ("V10_filt_sep_k2", "V5_oracle_assign"), ("V8_filt_mix", "V9_filt_sep"), ("V0_auto", "V3_sepemb"), ("V0_auto", "V4_sepemb_k2"), ("V1_k2", "V4_sepemb_k2"), ("V0_auto", "V2_exclov"), ("V0_auto", "mix_single"),
         ("V0_auto", "diar_only_pixit"), ("V0_auto", "diar_only_oracle"), ("V5_oracle_assign", "diar_only_oracle"), ("diar_only_oracle", "oracle_sources")]
metrics["selected_threshold_dev"] = sel_th
metrics["paired_test"] = {f"{s1} - {s2}": paired(a.primary, s1, s2) for s1, s2 in PAIRS if s1 in by and s2 in by}
Path(f"data/gold/C/metrics_{a.tag}.json").write_text(json.dumps(metrics, indent=1))
md = []
for split in a.splits.split(","):
    for key in ("cpwer", "der", "sisdri"):
        t = metrics[split][key]
        if not t: continue
        md.append(f"\n### {key} ({split}; 95% CI mixture-clustered bootstrap)\n\n| system | " + " | ".join(CONDS + ["pooled"]) + " |\n|---|" + "---|" * 5)
        for s, d in t.items():
            f = (lambda v: f"{100 * v:.1f}") if key != "sisdri" else (lambda v: f"{v:+.1f}")
            md.append(f"| {s} | " + " | ".join(f"{f(d[c]['value'])} [{f(d[c]['lo'])}, {f(d[c]['hi'])}]" if c in d else "-" for c in CONDS + ["pooled"]) + " |")
md.append("\n### paired cpWER differences (test; A - B, negative = A better; pp)\n\n| A - B | " + " | ".join(CONDS + ["pooled"]) + " |\n|---|" + "---|" * 5)
for k, d in metrics["paired_test"].items(): md.append(f"| {k} | " + " | ".join(f"{100 * d[c]['diff']:+.1f} [{100 * d[c]['lo']:+.1f}, {100 * d[c]['hi']:+.1f}]" if c in d else "-" for c in CONDS + ["pooled"]) + " |")
Path(f"data/gold/C/tables_{a.tag}.md").write_text("\n".join(md) + "\n"); print("\n".join(md))
