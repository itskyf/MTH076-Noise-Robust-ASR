"""Experiment 4 data: held-out real noisy Mandarin from Voices-in-the-Wild-Bench (HF zhifeixie/Voices-in-the-Wild-Bench, real_* splits; no license given on the card).
Rows are read through the datasets-server /rows API (no shard download): 16 rows from offset 30 of each of real_noise, real_far_field, real_echo, real_obstructed, real_mixed.
Excluded: any row whose source id (vitw_XXXXX_real_zh in the file path) repeats within this set, and any row whose reference text equals a reference used in the spikes (mega_items.jsonl).
Usage: python experiments/D_cleanmel/prep_zh_D.py -> data/silver/D/zh/{wav_in/*.wav, manifest.jsonl, names.txt}"""
import json, re, urllib.request, io
from pathlib import Path
import sys
import soundfile as sf
sys.path.insert(0, "spikes")
from prep_data import read  # ffmpeg decode -> mono float32 16 kHz (sources are 16/24 kHz)

OUT = Path("data/silver/D/zh"); spike = {json.loads(l)["ref"] for l in open("data/silver/mega_items.jsonl")}
man, seen = [], set()
for sp in ("real_noise", "real_far_field", "real_echo", "real_obstructed", "real_mixed"):
    d = json.load(urllib.request.urlopen(f"https://datasets-server.huggingface.co/rows?dataset=zhifeixie/Voices-in-the-Wild-Bench&config=default&split={sp}&offset=30&length=16"))
    for r in d["rows"]:
        r = r["row"]; src = re.search(r"vitw_\d+_real_zh", r["audio_path"]); src = src.group(0) if src else r["name"]
        if src in seen or r["answer"] in spike: continue
        seen.add(src); b = urllib.request.urlopen(r["audio"][0]["src"]).read(); x = read(b).numpy(); sr = 16000
        name = f"{sp}__{src}"; sf.write(OUT / "wav_in" / f"{name}.wav", x, sr)
        man.append(dict(id=name, split_name=sp, source=src, ref=r["answer"], dur_s=round(len(x) / sr, 2), hf_row_index=r["index"], hf_file=r["audio_path"]))
(OUT / "manifest.jsonl").write_text("\n".join(json.dumps(m, ensure_ascii=False) for m in man) + "\n"); (OUT / "names.txt").write_text("\n".join(m["id"] for m in man) + "\n")
from collections import Counter; print(len(man), Counter(m["split_name"] for m in man), "mean dur", sum(m["dur_s"] for m in man) / len(man))
json.dump({m["id"]: m["id"] for m in man}, open(OUT / "refmap.json", "w"))  # no clean reference exists: the input is its own "reference" (CleanMel predict patch requirement; its reference metrics are not used)
