"""Stream selected utterances of Speech Robust Bench public (HF dataset mshah1/speech_robust_bench_public, ungated) via HTTP-range parquet row-group reads.
Only row groups containing selected ids are read (never full shards). Row position is taken from the clean index (global row r -> shard r//1310, row group (r%1310)//100) and
VERIFIED against the `id` column of every group read. Writes data/silver/A/audio/<cfg>/<id>.wav (float32, 16 kHz as stored) + data/silver/A/fetch_log.json.
Usage: python experiments/A_se_control/srb_fetch.py CFG [CFG ...]   with CFG = clean | gnoise.4 | env_noise_wham.3 | ...   (needs data/silver/A/manifest_sel.jsonl)"""
import io, json, sys, time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pyarrow.parquet as pq
import soundfile as sf
from huggingface_hub import HfFileSystem

REPO = "datasets/mshah1/speech_robust_bench_public/librispeech_asr-test.clean/"
SH = 1310
import os
sel = [json.loads(l) for l in open("data/silver/A/manifest_sel.jsonl")]
if os.environ.get("ONLY_SPK"): sel = [r for r in sel if r["speaker"] in os.environ["ONLY_SPK"].split(",")]  # quick local checks
fs = HfFileSystem()


def fetch(cfg):
    t0 = time.time(); out = Path(f"data/silver/A/audio/{cfg}"); out.mkdir(parents=True, exist_ok=True)
    todo = defaultdict(list)  # (file, rg) -> [(row_in_rg, id)]
    for r in sel:
        if (out / f"{r['id']}.wav").exists(): continue
        if cfg == "clean": todo[("None.0-00000-of-00001.parquet", r["rg"])].append((r["row"], r["id"]))
        else:
            g = r["gidx"]; s, k = divmod(g, SH); todo[(f"{cfg}-0000{s}-of-00002.parquet", k // 100)].append((k % 100, r["id"]))
    nbytes = 0
    for (fn, rg), items in sorted(todo.items()):
        pf = pq.ParquetFile(fs.open(REPO + fn, "rb"))
        t = pf.read_row_group(rg, columns=["id", "audio"]); nbytes += t.nbytes
        for row, i in items:
            assert t.column("id")[row].as_py() == i, (cfg, fn, rg, row, i)
            x, sr = sf.read(io.BytesIO(t.column("audio")[row].as_py()["bytes"]), dtype="float32"); assert sr == 16000
            sf.write(out / f"{i}.wav", x, 16000, subtype="FLOAT")
    return dict(cfg=cfg, n_groups=len(todo), mb=nbytes / 1e6, sec=time.time() - t0)


if __name__ == "__main__":
    with ThreadPoolExecutor(min(4, len(sys.argv) - 1)) as ex: log = list(ex.map(fetch, sys.argv[1:]))
    print(json.dumps(log)); p = Path("data/silver/A/fetch_log.json"); old = json.loads(p.read_text()) if p.exists() else []
    p.write_text(json.dumps(old + log))
