"""SI-SDR (dB) of noisy and enhanced audio against the clean reference on manifests that carry 'clean_audio' (VoiceBank-DEMAND, synthetic singles).
Estimates are trimmed/padded to the reference length; lag (+-50 ms) of the enhanced signal is reported but not corrected. Generative outputs (UniSE) are not phase/sample-aligned
to the reference, so waveform SI-SDR is not a content-fidelity measure for them. Usage: python spikes/enh_sisdr.py ENH_MANIFEST [...]  -> prints mean SI-SDR noisy/enhanced per condition"""
import json, sys
from collections import defaultdict

import soundfile as sf
import torch

from sisdr import fit, lag, sisdr

for mf in sys.argv[1:]:
    agg = defaultdict(list)
    for r in map(json.loads, open(mf)):
        if not r.get("clean_audio"): continue
        c = torch.as_tensor(sf.read(r["clean_audio"], dtype="float32")[0]); n = len(c)
        y = fit(torch.as_tensor(sf.read(r["raw_audio"], dtype="float32")[0]), n); x = fit(torch.as_tensor(sf.read(r["audio"], dtype="float32")[0]), n)
        agg[r["condition"]].append((sisdr(y, c), sisdr(x, c), lag(x, c)))
    print(mf)
    for k, v in sorted(agg.items()): print(f"  {k}: n={len(v)} SI-SDR noisy {sum(a for a,_,_ in v)/len(v):.1f} -> enhanced {sum(b for _,b,_ in v)/len(v):.1f} dB; max|lag| {max(abs(l) for _,_,l in v)} samples")
