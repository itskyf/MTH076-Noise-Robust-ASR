"""Chunk-level probe of the PixIT segmentation/separation model (pyannote/separation-ami-1.0): is the separation merged *inside* the model output
(local 3 speaker channels), or lost later in the pipeline's stitching/clustering? Runs the model on one chunk of a mixture, prints per-local-speaker
activation, source energy and SI-SDR of each local source against both references. Usage (HF_TOKEN in env): python spikes/pixit_chunk_diag.py MIX_MANIFEST ID [start_s]"""
import json, os, sys

import soundfile as sf
import torch
from pyannote.audio import Model

from sisdr import sisdr

mm, mid = sys.argv[1], sys.argv[2]; start = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
m = next(r for r in map(json.loads, open(mm)) if r["id"] == mid)
model = Model.from_pretrained("pyannote/separation-ami-1.0", token=os.environ["HF_TOKEN"]).eval()
sp = model.specifications; sp = sp[0] if isinstance(sp, tuple) else sp; dur = sp.duration; print("model chunk duration", dur, "specs:", model.specifications)
n = int(dur * 16000); s0 = int(start * 16000)
mix = torch.as_tensor(sf.read(m["audio"], dtype="float32")[0])[s0:s0 + n]
refs = [torch.as_tensor(sf.read(p, dtype="float32")[0])[s0:s0 + n] for p in m["sources"]]
mix, refs = [torch.nn.functional.pad(x, (0, n - len(x))) for x in [mix] + refs][0], [torch.nn.functional.pad(x, (0, n - len(x))) for x in refs]
with torch.no_grad(): out = model(mix[None, None, :])
diar, src = out if isinstance(out, tuple) else (out[0], out[1])
print("diar", tuple(diar.shape), "sources", tuple(src.shape))
src = src[0]  # (samples, n_sources) or (n_sources, samples)
if src.shape[0] < src.shape[1] and src.shape[0] <= 8: src = src.T
act = diar[0].mean(0) if diar.shape[-1] <= 8 else diar[0].mean(-1)
print("mean local-speaker activation", [round(float(a), 2) for a in act])
for k in range(src.shape[1]):
    e = float(10 * torch.log10(src[:, k].pow(2).mean() / mix.pow(2).mean() + 1e-12))
    print(f"local source {k}: energy {e:.1f} dB vs mix; SI-SDR vs ref1/ref2:", [round(sisdr(src[:n, k], r), 1) for r in refs])
