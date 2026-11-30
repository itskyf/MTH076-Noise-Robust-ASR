"""Build data/silver/mega_items.jsonl for the Mega-ASR spike: existing synthetic en/vi singles (all conditions), VoiceBank-DEMAND, real Vietnamese, single-speaker compound corruption,
and official Voices-in-the-Wild-Bench samples (8 repo example clips + a few streamed from the HF dataset, first N per split, no selection by outcome).
Usage: python spikes/mega_items.py [N_per_split=3]   (run from /workspace/p; needs /workspace/Voices-in-the-Wild-Bench clone and 'datasets')"""
import json, sys
from pathlib import Path

import soundfile as sf

N = int(sys.argv[1]) if len(sys.argv) > 1 else 3
items = []
is_zh = lambda s: any(0x4e00 <= ord(c) <= 0x9fff for c in s)
def add(man, tag):
    for r in map(json.loads, open(man)):
        if r["task"] == "single": items.append(dict(id=r["id"], set=tag, lang=r["lang"], condition=r["condition"], audio=str(Path(r["audio"]).resolve()), ref=r["ref_norm"], ref_raw=r["ref"]))
add("data/silver/manifest.jsonl", "synthetic"); add("data/silver/vbd/manifest.jsonl", "vbd"); add("data/silver/real_vi/manifest.jsonl", "real_vi"); add("data/silver/compound_single/manifest.jsonl", "compound_single")
ex = Path("/workspace/Voices-in-the-Wild-Bench/data/examples.jsonl")
for l in (open(ex) if ex.exists() else []):
    r = json.loads(l); ap = Path("/workspace/Voices-in-the-Wild-Bench") / r["audio_path"] if not Path(r["audio_path"]).is_absolute() else Path(r["audio_path"])
    items.append(dict(id="vitw_example/" + r["name"], set="vitw_example", lang="zh" if is_zh(r["answer"]) else "en", condition=r["subset"], audio=str(ap), ref=r["answer"], ref_raw=r["answer"]))
out = Path("data/silver/vitw"); out.mkdir(parents=True, exist_ok=True)
try:
    from datasets import get_dataset_split_names, load_dataset
    for sp in get_dataset_split_names("zhifeixie/Voices-in-the-Wild-Bench"):
        n = 0
        from datasets import Audio
        import io
        for e in load_dataset("zhifeixie/Voices-in-the-Wild-Bench", split=sp, streaming=True).cast_column("audio", Audio(decode=False)):  # raw bytes: avoids the torchcodec dependency
            if n >= N: break
            arr, sr = sf.read(io.BytesIO(e["audio"]["bytes"]), dtype="float32"); p = out / f"{sp}_{n}.wav"; sf.write(p, arr, sr)
            ans = e.get("answer") or e.get("text") or ""
            items.append(dict(id=f"vitw/{sp}/{n}", set="vitw_hf", lang="zh" if is_zh(ans) else "en", condition=sp + "|" + str(e.get("subset", "")), audio=str(p.resolve()), ref=ans, ref_raw=ans)); n += 1
except Exception as e: print("HF benchmark streaming failed:", repr(e))
Path("data/silver/mega_items.jsonl").write_text("\n".join(json.dumps(i, ensure_ascii=False) for i in items) + "\n")
from collections import Counter; print(len(items), Counter((i["set"], i["lang"]) for i in items))
