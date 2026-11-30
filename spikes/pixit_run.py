"""PixIT (pyannote/speech-separation-ami-1.0) on two-speaker mixtures: diarization + separated sources.
Token: env HF_TOKEN (preferred; e.g. HF_TOKEN="$(fnox get HF_TOKEN)" python ...) or /workspace/.hf_token; never printed.
Usage: python spikes/pixit_run.py [--num-speakers N] [--cond SUBSTR] [--tag TAG] [manifest.jsonl ...]   (default manifest data/silver/manifest.jsonl)
Outputs: data/silver/pixit[_TAG]/<id>_src<k>.wav, <id>.rttm and pixit_manifest.jsonl (turns, timing). Reports peak GPU memory (torch allocated + nvml-visible)."""
import argparse, json, os, time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
from pyannote.audio import Pipeline

ap = argparse.ArgumentParser(); ap.add_argument("manifests", nargs="*", default=["data/silver/manifest.jsonl"])
ap.add_argument("--num-speakers", type=int, default=None); ap.add_argument("--cond", default=""); ap.add_argument("--tag", default="")
a = ap.parse_args()
tok = os.environ.get("HF_TOKEN") or open("/workspace/.hf_token").read().strip()
pipe = Pipeline.from_pretrained("pyannote/speech-separation-ami-1.0", token=tok).to(torch.device("cuda"))
torch.cuda.reset_peak_memory_stats()
for mf in a.manifests:
    rows = [r for r in map(json.loads, open(mf)) if r["task"] == "mix" and a.cond in r["condition"]]
    d = Path("data/silver") / ("pixit" + (f"_{a.tag}" if a.tag else "")) / ("" if mf == "data/silver/manifest.jsonl" else Path(mf).parent.name); d.mkdir(parents=True, exist_ok=True); out = []
    for r in rows:
        wav, sr = sf.read(r["audio"], dtype="float32"); assert sr == 16000
        t0 = time.perf_counter()
        diar, sources = pipe({"waveform": torch.from_numpy(wav)[None], "sample_rate": sr}, **({"num_speakers": a.num_speakers} if a.num_speakers else {})); torch.cuda.synchronize(); sec = time.perf_counter() - t0
        sid = r["id"].removeprefix("mix/").replace("/", "__"); data = np.asarray(sources.data, dtype=np.float32); paths = []
        for k in range(data.shape[1]):
            p = d / f"{sid}_src{k}.wav"; sf.write(p, data[:, k], 16000, subtype="FLOAT"); paths.append(str(p))
        (d / f"{sid}.rttm").write_text(diar.to_rttm())
        out.append(dict(id=r["id"], streams=paths, n_streams=data.shape[1], labels=list(diar.labels()), len_in=len(wav), len_out=data.shape[0], sec=sec,
                        turns=[[round(t.start, 2), round(t.end, 2), s] for t, _, s in diar.itertracks(yield_label=True)]))
    (d / "pixit_manifest.jsonl").write_text("\n".join(json.dumps(o) for o in out) + "\n")
    print(mf, len(out), "mixtures ->", d, "| mean sec", round(sum(o["sec"] for o in out) / max(len(out), 1), 2))
print("peak GPU alloc GB", torch.cuda.max_memory_allocated() / 2**30, "reserved GB", torch.cuda.max_memory_reserved() / 2**30)
