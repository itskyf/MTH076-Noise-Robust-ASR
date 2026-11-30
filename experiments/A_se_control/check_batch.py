"""Spot check: batched decode (common.BatchAsr, bs=8) vs the unbatched reference path (spikes/asr.py Asr.transcribe) on N raw items -> text agreement and |conf diff|.
Usage: python experiments/A_se_control/check_batch.py [N=12] -> data/gold/A/check_batch.json"""
import json, sys
from common import *
N = int(sys.argv[1]) if len(sys.argv) > 1 else 12
rows = sel_rows("test")[::7][:N]; wavs = [load_wav(A_DIR / "audio" / "gnoise.4" / f"{r['id']}.wav") for r in rows]
asr = BatchAsr("openai/whisper-large-v3"); b = asr.transcribe_batch(wavs); u = [asr.transcribe(w, "en") for w in wavs]
same = [x["text"] == y["text"] for x, y in zip(b, u)]; dc = [abs(x["conf"] - y["conf"]) for x, y in zip(b, u)]
out = dict(n=len(rows), text_identical=sum(same), max_abs_conf_diff=max(dc), mean_abs_conf_diff=float(np.mean(dc)), diffs=[(x["text"], y["text"]) for x, y, s in zip(b, u, same) if not s])
json.dump(out, open(G_DIR / "check_batch.json", "w"), indent=1); print(out)
