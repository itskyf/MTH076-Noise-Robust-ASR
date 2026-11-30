"""Index of Speech Robust Bench public LibriSpeech test-clean configs (HTTP-range reads, no audio): row-group -> (id, speaker, text) for the clean config.
Usage: python experiments/A_se_control/srb_index.py  -> data/silver/A/srb_clean_index.jsonl  (one row per utterance: id, speaker, text, shard, rg, row_in_rg)"""
import json, time
import pyarrow.parquet as pq
from huggingface_hub import HfFileSystem

REPO = "datasets/mshah1/speech_robust_bench_public/librispeech_asr-test.clean/"
fs = HfFileSystem()
f = fs.open(REPO + "None.0-00000-of-00001.parquet", "rb"); pf = pq.ParquetFile(f)
print("rows", pf.metadata.num_rows, "row groups", pf.metadata.num_row_groups)
out = []
for g in range(pf.metadata.num_row_groups):
    t = pf.read_row_group(g, columns=["id", "speaker_id", "text"]).to_pylist()
    out += [dict(id=r["id"], speaker=str(r["speaker_id"]), text=r["text"], rg=g, row=i) for i, r in enumerate(t)]
open("data/silver/A/srb_clean_index.jsonl", "w").write("\n".join(map(json.dumps, out)) + "\n")
t0 = time.time(); a = pf.read_row_group(0, columns=["audio"]); dt = time.time() - t0
print("rg0 audio MB", a.nbytes / 1e6, "s", round(dt, 1))
