"""ClearerVoice MossFormer2_SS_16K on two-speaker mixtures (file mode). Writes data/silver/sep/MossFormer2_SS_16K/<tag>/<id>_s{k}.wav (float32) and
<tag>/sep_manifest.jsonl (len_in = real mixture length). Needs ClearerVoice-Studio/clearvoice on PYTHONPATH.
Usage: python spikes/separate_clearvoice.py [manifest.jsonl ...]   (default data/silver/manifest.jsonl, tag 'mix' -> the original location)"""
import json, sys, time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
from clearvoice import ClearVoice

cv = ClearVoice(task="speech_separation", model_names=["MossFormer2_SS_16K"])
torch.cuda.reset_peak_memory_stats()
for mf in sys.argv[1:] or ["data/silver/manifest.jsonl"]:
    rows = [r for r in map(json.loads, open(mf)) if r["task"] == "mix"]
    tag = "" if mf == "data/silver/manifest.jsonl" else Path(mf).parent.name
    d = Path("data/silver/sep/MossFormer2_SS_16K") / tag; d.mkdir(parents=True, exist_ok=True); out = []
    for r in rows:
        t0 = time.perf_counter(); res = cv(r["audio"], online_write=False); torch.cuda.synchronize(); sec = time.perf_counter() - t0
        if isinstance(res, dict): res = next(iter(res.values()))
        streams = [np.asarray(s, dtype=np.float32).reshape(-1) for s in (res if isinstance(res, (list, tuple)) else list(res))]
        sid = r["id"].removeprefix("mix/").replace("/", "__"); paths = []
        for k, s in enumerate(streams):
            p = d / f"{sid}_s{k + 1}.wav"; sf.write(p, s, 16000, subtype="FLOAT"); paths.append(str(p))
        out.append(dict(id=r["id"], streams=paths, n_streams=len(streams), len_in=sf.info(r["audio"]).frames, len_out=[len(s) for s in streams], sec=sec))
    (d / "sep_manifest.jsonl").write_text("\n".join(json.dumps(o) for o in out) + "\n")
    print(mf, len(out), "mixtures ->", d)
print("peak GPU alloc GB", torch.cuda.max_memory_allocated() / 2**30)
