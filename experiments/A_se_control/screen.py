"""Condition screening on DEV utterances only: raw Whisper-large-v3 WER (batched greedy, bf16, en, no timestamps) for every fetched SRB config -> choose harsh-but-not-hopeless conditions.
Usage: python experiments/A_se_control/screen.py  -> data/gold/A/screen_dev_lv3.json"""
import json
from common import *

asr = BatchAsr("openai/whisper-large-v3"); rows = sel_rows("dev"); res = {}
for cfg in sorted(p.name for p in (A_DIR / "audio").iterdir()):
    out = asr.transcribe_batch([load_wav(A_DIR / "audio" / cfg / f"{r['id']}.wav") for r in rows])
    e = [errs(r["text"], o["text"]) for r, o in zip(rows, out)]
    res[cfg] = dict(wer=round(100 * sum(a for a, _ in e) / sum(b for _, b in e), 2), n=len(rows), words=sum(b for _, b in e), mean_conf=round(float(np.mean([o["conf"] for o in out])), 3)); print(cfg, res[cfg], flush=True)
json.dump(res, open(G_DIR / "screen_dev_lv3.json", "w"), indent=1)
