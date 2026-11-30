"""Restore the existing selected SRB cases into the follow-up cache."""
import io
import json
import sys
import time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pyarrow.parquet as pq
import soundfile as sf
from huggingface_hub import HfFileSystem

REV = "698f7d154137d3b5b5d14df77aeff658974f0b07"
REPO = f"datasets/mshah1/speech_robust_bench_public@{REV}/librispeech_asr-test.clean"
ROOT = Path("data/silver/A")
DEFAULT = ("clean", "gnoise.4", "env_noise_wham.4", "env_noise.4")


def fetch(cfg):
    start = time.monotonic()
    fs = HfFileSystem(token=False)
    out = ROOT / "followup" / "srb" / cfg
    out.mkdir(parents=True, exist_ok=True)
    groups = defaultdict(lambda: defaultdict(list))
    for line in (ROOT / "manifest_sel.jsonl").open():
        r = json.loads(line)
        if cfg == "clean":
            fn, group, row = "None.0-00000-of-00001", r["rg"], r["row"]
        else:
            shard, index = divmod(r["gidx"], 1310)
            group, row = divmod(index, 100)
            fn = f"{cfg}-0000{shard}-of-00002"
        if not (out / f"{r['id']}.wav").exists():
            groups[fn][group].append((row, r["id"]))
    samples = 0
    for fn, file_groups in sorted(groups.items()):
        with fs.open(f"{REPO}/{fn}.parquet", "rb") as fh:
            pqf = pq.ParquetFile(fh)
            for group, cases in sorted(file_groups.items()):
                t = pqf.read_row_group(group, columns=["id", "audio"])
                for row, uid in cases:
                    assert t["id"][row].as_py() == uid, (fn, group, row, uid)
                    signal, rate = sf.read(io.BytesIO(t["audio"][row].as_py()["bytes"]), dtype="float32")
                    assert rate == 16000 and signal.ndim == 1
                    tmp = out / f"{uid}.part"
                    sf.write(tmp, signal, rate, subtype="FLOAT", format="WAV")
                    tmp.replace(out / f"{uid}.wav")
                    samples += 1
    print(cfg, samples, round(time.monotonic() - start, 1), flush=True)


if __name__ == "__main__":
    cfgs = sys.argv[1:] or DEFAULT
    with ThreadPoolExecutor(max_workers=min(4, len(cfgs))) as pool:
        list(pool.map(fetch, cfgs))
