"""Whisper-large-v3 (bf16 greedy, spikes/asr.py Asr class, language en, <=30 s inputs) on every system's streams for Track C. GPU model: ~3.4 GB (run alone).
Usage: data/envs/pya/bin/python experiments/C_pixit/asr_c.py [--manifest data/silver/C/manifest.jsonl] [--variants V0_auto,V1_k2,...|all] [--baselines]
Writes data/gold/C/hyps.json = {system: {session_id: [text per stream/speaker]}}; transcripts are cached by SHA1 of the waveform bytes in data/gold/C/asr_cache.json.
Systems: each PixIT variant's streams (exactly-zero stream -> empty text, no Whisper call: Whisper hallucinates on digital silence), and with --baselines:
  mix_single (mixture as one stream), oracle_sources (isolated references), diar_only_pixit (mixture crops cut by the V0_auto diarization turns, text attributed to the diarized speaker),
  diar_only_oracle (mixture crops cut by the official reference segments, attributed to the true speaker). Turn crops: same-speaker gaps < 0.5 s merged, 0.1 s padding, <0.3 s dropped."""
import argparse, hashlib, json, sys
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "spikes"))
from asr import Asr

ap = argparse.ArgumentParser(); ap.add_argument("--manifest", default="data/silver/C/manifest.jsonl"); ap.add_argument("--variants", default="all"); ap.add_argument("--baselines", action="store_true")
ap.add_argument("--vdir", default="data/silver/C/pixit_variants"); ap.add_argument("--out", default="data/gold/C/hyps.json"); ap.add_argument("--cache", default="data/gold/C/asr_cache.json")
a = ap.parse_args()
mix = {r["id"]: r for r in map(json.loads, open(a.manifest)) if r["task"] == "mix"}
cp = Path(a.cache); cache = json.loads(cp.read_text()) if cp.exists() else {}; asr = Asr("openai/whisper-large-v3")


def tr(x):
    x = np.asarray(x, np.float32)
    if len(x) == 0 or np.abs(x).max() < 1e-6: return ""
    k = hashlib.sha1(x.tobytes()).hexdigest()
    if k not in cache:
        parts, i = [], 0  # >30 s inputs: consecutive pieces of <=28 s, each cut at the quietest 0.5 s window in the last 4 s of the piece (same rule for every system)
        while i < len(x):
            j = min(len(x), i + 28 * 16000)
            if j < len(x):
                seg = x[j - 4 * 16000:j]; e = np.convolve(seg.astype(np.float64) ** 2, np.ones(8000), "valid"); j = j - 4 * 16000 + int(e.argmin()) + 4000
            parts.append(asr.transcribe(x[i:j], "en")["text"]); i = j
        cache[k] = " ".join(p for p in parts if p)
    return cache[k]


def merge(turns, gap=0.5, pad=0.1, minlen=0.3):
    by = {}
    for s, e, spk in sorted(turns): by.setdefault(spk, []).append([s, e])
    out = {}
    for spk, iv in by.items():
        m = []
        for s, e in iv:
            if m and s - m[-1][1] < gap: m[-1][1] = max(m[-1][1], e)
            else: m.append([s, e])
        out[spk] = [[max(0.0, s - pad), e + pad] for s, e in m if e - s >= minlen]
    return out


def crops(wav, turns):
    return [" ".join(t for t in (tr(wav[int(s * 16000):int(e * 16000)]) for s, e in iv) if t) for _, iv in sorted(merge(turns).items())]


hy = json.loads(Path(a.out).read_text()) if Path(a.out).exists() else {}
vdirs = sorted(p.name for p in Path(a.vdir).iterdir() if (p / "sep_manifest.jsonl").exists()) if a.variants == "all" else a.variants.split(",")
for v in vdirs:
    hy[v] = {}
    for s in map(json.loads, open(Path(a.vdir) / v / "sep_manifest.jsonl")): hy[v][s["id"]] = [tr(sf.read(p, dtype="float32")[0]) for p in s["streams"]]
    print(v, len(hy[v]), flush=True)
if a.baselines:
    for k in ("mix_single", "oracle_sources", "diar_only_pixit", "diar_only_oracle"): hy[k] = {}
    pm = {s["id"]: s for s in map(json.loads, open(Path(a.vdir) / "V0_auto" / "sep_manifest.jsonl"))}
    for i, m in mix.items():
        wav = sf.read(m["audio"], dtype="float32")[0]
        hy["mix_single"][i] = [tr(wav)]; hy["oracle_sources"][i] = [tr(sf.read(p, dtype="float32")[0]) for p in m["sources"]]
        if i in pm: hy["diar_only_pixit"][i] = crops(wav, pm[i]["turns"]) or [""]
        hy["diar_only_oracle"][i] = crops(wav, [(u["start"], u["stop"], spk) for spk, segs in m["segments"].items() for u in segs])
    print("baselines done")
Path(a.out).write_text(json.dumps(hy, indent=1, ensure_ascii=False)); cp.write_text(json.dumps(cache))
