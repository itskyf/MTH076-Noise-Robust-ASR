"""Diagnose PixIT (or any separator) outputs per session: output length vs input, per-stream energy relative to the mixture,
SI-SDR of each estimated stream against BOTH references (confusion matrix: leakage / merged speakers / silent stream), diarization speaker count and
diarized-overlap seconds (from sep manifest 'turns' if present). Usage: python spikes/pixit_diag.py MIX_MANIFEST SEP_MANIFEST [overlap-condition-filter]"""
import json, sys

import soundfile as sf
import torch

from sisdr import fit, sisdr

mm, sm = sys.argv[1], sys.argv[2]; flt = sys.argv[3] if len(sys.argv) > 3 else ""
mixes = {r["id"]: r for r in map(json.loads, open(mm)) if r["task"] == "mix"}
for s in map(json.loads, open(sm)):
    m = mixes.get(s["id"]);
    if m is None or flt not in m["condition"]: continue
    refs = [torch.as_tensor(sf.read(p, dtype="float32")[0]) for p in m["sources"]]; n = len(refs[0])
    mix = torch.as_tensor(sf.read(m["audio"], dtype="float32")[0])
    ests = [torch.as_tensor(sf.read(p, dtype="float32")[0]) for p in s["streams"]]
    e = [round(10 * torch.log10(x.pow(2).mean() / mix.pow(2).mean() + 1e-12).item(), 1) for x in ests]
    conf = [[round(sisdr(fit(x, n), r), 1) for r in refs] for x in ests]
    turns = s.get("turns", []); spk = sorted({t[2] for t in turns})
    # diarized overlap: seconds covered by >=2 distinct speakers
    ev = sorted([(t[0], 1, t[2]) for t in turns] + [(t[1], -1, t[2]) for t in turns]); act, ov, last = {}, 0.0, 0.0
    for t, d, sp in ev:
        if sum(v > 0 for v in act.values()) >= 2: ov += t - last
        act[sp] = act.get(sp, 0) + d; last = t
    print(s["id"].removeprefix("mix/"), m["condition"], "len in/out", n, [len(x) for x in ests], "| stream energy dB vs mix", e, "| SI-SDR[stream][ref]", conf, "| diar spk", len(spk), "overlap_s", round(ov, 1))
