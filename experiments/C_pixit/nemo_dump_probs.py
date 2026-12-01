"""Rerun the NeMo multitalker command of run_nemo.sh and also keep Sortformer's frame-level speaker probabilities.

Usage (repo root), with the same Hydra arguments as run_nemo.sh plus probs_out=PATH:
  data/envs/nemo/bin/python experiments/C_pixit/nemo_dump_probs.py asr_model=... diar_model=... manifest_file=... probs_out=probs.json
Writes {session: {"probs": [[p_spk0..p_spk3] per frame], "frame_sec": s, "duration": s}}. The script itself is unchanged; only
collect_diar_predictions (which builds the RTTM) is wrapped, so the saved tensor is exactly what the RTTM was thresholded from.
"""

import json
import runpy
import sys
from pathlib import Path

from nemo.collections.asr.parts.utils import diarization_utils

SCRIPT = Path("data/bronze/repos/NeMo/examples/asr/asr_cache_aware_streaming/speech_to_text_multitalker_streaming_infer.py")
out = Path(next(a.split("=", 1)[1] for a in sys.argv if a.startswith("probs_out=")))
sys.argv = [a for a in sys.argv if not a.startswith("probs_out=")]
saved = {}
collect = diarization_utils.collect_diar_predictions


def keep(**kw):
    preds, meta = collect(**kw)
    for p, m in zip(preds, meta, strict=True):
        saved[Path(m["audio_filepath"]).stem] = {
            "shape": list(p.shape),
            "probs": [[round(float(x), 4) for x in row] for row in p.float().reshape(-1, p.shape[-1])],  # (frames, speakers)
            "frame_sec": kw["diar_frame_length_sec"],
            "duration": m["duration"],
        }
    return preds, meta


diarization_utils.collect_diar_predictions = keep  # patched before the script imports it
try:
    runpy.run_path(str(SCRIPT), run_name="__main__")
finally:
    out.write_text(json.dumps(saved))
