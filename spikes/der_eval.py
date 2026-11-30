"""DER with pyannote.metrics (DiarizationErrorRate). Policy (declared): scoring region = whole file extent (no UEM), collar 0.25 s, overlapped speech *included* (skip_overlap=False).
Reference activity: sparselibrimix = official metadata segments; AMI = manifest RTTM (forced-aligned word runs merged, no collar); synthetic mixtures/compound = energy-VAD on each
isolated source (20 ms RMS, active > peak-35 dB, gaps < 0.3 s merged, < 0.1 s dropped) -- a derived reference, not annotation.
Hypothesis: PixIT turns (pixit_manifest.jsonl 'turns') or an RTTM dir (NeMo Sortformer). Run in the pyannote venv:
  data/envs/pya/bin/python spikes/der_eval.py MIX_MANIFEST (pixit:SEP_MANIFEST | rttmdir:DIR) [...]"""
import json, sys
from collections import defaultdict
from pathlib import Path

import soundfile as sf
import torch
from pyannote.core import Annotation, Segment
from pyannote.metrics.diarization import DiarizationErrorRate

sys.path.insert(0, "spikes")
from ms_asr_ts import regions


def read_rttm(p):
    a = Annotation()
    for l in open(p):
        f = l.split()
        if f and f[0] == "SPEAKER": a[Segment(float(f[3]), float(f[3]) + float(f[4]))] = f[7]
    return a


def ref_ann(m):
    a = Annotation()
    if m.get("segments"):
        for spk, segs in m["segments"].items():
            for s in segs: a[Segment(s["start"], s["stop"])] = spk
    elif m.get("rttm"): return read_rttm(m["rttm"])
    else:
        for k, p in enumerate(m["sources"]):
            x = torch.as_tensor(sf.read(p, dtype="float32")[0])
            for s, e in regions(x, rel_db=35.0, abs_db=-80.0, gap=0.3, min_len=0.1, pad=0.0): a[Segment(s, e)] = f"r{k}"
    return a


mm = sys.argv[1]; mans = [m for m in map(json.loads, open(mm)) if m["task"] in ("mix", "ami_excerpt")]
for spec in sys.argv[2:]:
    kind, _, path = spec.partition(":"); hyps = {}
    if kind == "pixit":
        for s in map(json.loads, open(path)):
            a = Annotation()
            for st, en, sp in s["turns"]: a[Segment(st, en)] = sp
            hyps[s["id"]] = a
    else:
        for m in mans:
            uid = m["id"].removeprefix("mix/").replace("/", "__")
            for cand in (uid, uid + "_mix", Path(m["audio"]).stem):
                if (Path(path) / f"{cand}.rttm").exists(): hyps[m["id"]] = read_rttm(Path(path) / f"{cand}.rttm"); break
    agg = defaultdict(lambda: defaultdict(float)); n = 0
    for m in mans:
        if m["id"] not in hyps: hyps[m["id"]] = Annotation(); print("   no hypothesis (scored as all missed speech):", m["id"])
        n += 1; metric = DiarizationErrorRate(collar=0.25, skip_overlap=False); ref = ref_ann(m)
        d = metric(ref, hyps[m["id"]], detailed=True)
        for k in ("total", "false alarm", "missed detection", "confusion"): agg[m["condition"]][k] += d[k]
        agg[m["condition"]]["n_ref_spk"] += len(ref.labels()); agg[m["condition"]]["n_hyp_spk"] += len(hyps[m["id"]].labels())
    print(spec, "sessions", n)
    import os; os.makedirs("data/gold/ms/metrics", exist_ok=True)
    json.dump(dict(spec=spec, ref_manifest=mm, policy=dict(collar=0.25, skip_overlap=False, uem="whole file"), per_condition={c: dict(d) for c, d in agg.items()},
                   note="synthetic-mixture reference = energy VAD of isolated sources (derived; shows a constant ~4-5% MISS floor even at 0% overlap); sparselibrimix = official metadata; ami = forced-aligned word runs"),
              open("data/gold/ms/metrics/der_" + spec.replace("/", "_").replace(":", "_") + "__" + os.path.basename(os.path.dirname(mm)) + ".json", "w"), indent=1)
    for c, d in sorted(agg.items()):
        t = max(d["total"], 1e-9); print(f"   {c}: DER {100*(d['false alarm']+d['missed detection']+d['confusion'])/t:.1f}% (FA {100*d['false alarm']/t:.1f} MISS {100*d['missed detection']/t:.1f} CONF {100*d['confusion']/t:.1f}) ref spk {d['n_ref_spk']:.0f} hyp spk {d['n_hyp_spk']:.0f}")
