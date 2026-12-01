"""Slot -> cluster trace of the two demo mixtures for the default pipeline (V0_auto) and the adjusted one (V9_filt_sep).

Usage (repo root, local GPU, models from the HF cache):
  HF_HUB_OFFLINE=1 data/envs/pya/bin/python experiments/C_pixit/vi_transfer/trace_demo.py
Writes data/silver/C/vi_transfer_demo/<case>/trace.json. Asserts that the rerun reproduces the cached number of clusters and
turns of case.json, so the trace belongs to the outputs already shown in the demo.
"""

import json
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from pyannote.audio.utils.signal import binarize

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import pixit_stages as ps  # noqa: E402

DEMO = Path("data/silver/C/vi_transfer_demo")
VARIANTS = ("V0_auto", "V9_filt_sep")


def same_turns(a, b, tol=2e-3):
    return len(a) == len(b) and all(x[2] == y[2] and abs(x[0] - y[0]) <= tol and abs(x[1] - y[1]) <= tol for x, y in zip(a, b))


def main():
    pipe = ps.load_pipe()
    for case in ("mix_0000481", "mix_0000199"):
        item = json.loads((DEMO / case / "case.json").read_text())
        wav = sf.read(item["source"]["audio"], dtype="float32")[0]
        f, seg, sep = ps.local_stage(pipe, wav)
        binseg = binarize(seg, onset=pipe.segmentation.threshold, initial_state=False)
        n_frames = binseg.data.shape[1]
        active = binseg.data.sum(1) > 0
        # the two filter rules, as in pyannote filter_embeddings (clean) and pixit_stages._flt (active)
        alone = (binseg.data * (binseg.data.sum(2, keepdims=True) == 1)).sum(1) >= 0.2 * n_frames
        passes = {"clean": alone, "active": binseg.data.sum(1) >= 0.2 * n_frames}
        cache, trace = {}, {"chunk_start": [round(seg.sliding_window[c].start, 3) for c in range(binseg.data.shape[0])], "active": active.tolist()}
        for v in VARIANTS:
            kw = ps.VARIANTS[v]
            dia, _, dbg = ps.assemble(pipe, f, seg, sep, cache, **kw)
            emb = cache[(kw.get("emb", "mixture"), False)]
            kept = passes[kw.get("filt", "clean")] & ~np.isnan(emb).any(2)
            turns = [[round(t.start, 3), round(t.end, 3), s] for t, _, s in dia.itertracks(yield_label=True)]
            cached = item["variants"][v]
            assert dbg["n_clusters"] == cached["dbg"]["n_clusters"], (case, v, dbg["n_clusters"])
            assert same_turns(turns, cached["turns"]), (case, v, turns, cached["turns"])
            clusters = np.where(active, dbg["hard_clusters_raw"], -2)
            trace[v] = {"kept": (kept & active).tolist(), "n_kept": int((kept & active).sum()), "cluster": clusters.tolist(), "n_clusters": dbg["n_clusters"]}
            print(case, v, "kept", trace[v]["n_kept"], "/", int(active.sum()), "clusters", dbg["n_clusters"], flush=True)
        (DEMO / case / "trace.json").write_text(json.dumps(trace) + "\n")


if __name__ == "__main__":
    main()
