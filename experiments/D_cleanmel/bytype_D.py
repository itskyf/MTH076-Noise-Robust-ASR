"""Descriptive breakdown by MS-SNSD noise type (env conditions 0 and -5 dB pooled, test split): pooled WER raw / direct Mel / Vocos (ESPnet) and Whisper raw / Vocos, plus Mel L1 (noisy, CleanMel).
Types with few utterances are descriptive only (no CI). Usage: data/envs/D/bin/python experiments/D_cleanmel/bytype_D.py -> data/gold/D/bytype.md"""
import json, sys, collections
import numpy as np
sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for
n = normalizer_for("en"); man = {json.loads(l)["id"]: json.loads(l) for l in open("data/silver/D/manifest.jsonl")}
E = {json.loads(l)["name"]: json.loads(l) for l in open("data/gold/D/espnet_main.jsonl")}; Wh = {json.loads(l)["name"]: json.loads(l) for l in open("data/gold/D/whisper_main.jsonl")}
mel = {json.loads(l)["name"]: json.loads(l) for l in open("data/gold/D/mel_metrics_main.jsonl")}
agg = collections.defaultdict(lambda: collections.defaultdict(lambda: [0, 0]))
for i, m in man.items():
    if m["split"] != "test" or m["condition"] not in ("env_snr0", "env_snrm5"): continue
    t = m["noise_file"].rsplit("_", 1)[0]; ref = n(m["ref"]).split()
    for be, src, ps in (("esp", E, ("raw", "mel", "voc")), ("whi", Wh, ("raw", "voc"))):
        r = src.get(i)
        if r and all(p in r for p in ps):
            for p in ps: a = agg[t][f"{be}-{p}"]; a[0] += edit_distance(ref, n(r[p]).split()); a[1] += len(ref)
    if i in E and "mel" in E[i]: agg[t]["n_esp_utt"][0] += 1
    if i in mel: agg[t]["melL1_noisy"][0] += mel[i]["raw"]["l1_cmn"]; agg[t]["melL1_noisy"][1] += 1; agg[t]["melL1_cm"][0] += mel[i]["enh"]["l1_cmn"]; agg[t]["melL1_cm"][1] += 1
rows = ["| noise type | ESPnet utt | ESPnet raw | direct Mel | Vocos | Whisper raw | Whisper Vocos | Mel L1 noisy -> CleanMel |", "|---|---|---|---|---|---|---|---|"]
for t, a in sorted(agg.items()):
    w = lambda k: f"{100*a[k][0]/a[k][1]:.0f}" if a[k][1] else "-"
    rows.append(f"| {t} | {a['n_esp_utt'][0]} | {w('esp-raw')} | {w('esp-mel')} | {w('esp-voc')} | {w('whi-raw')} | {w('whi-voc')} | {a['melL1_noisy'][0]/max(a['melL1_noisy'][1],1):.2f} -> {a['melL1_cm'][0]/max(a['melL1_cm'][1],1):.2f} |")
open("data/gold/D/bytype.md", "w").write("\n".join(rows) + "\n"); print("\n".join(rows))
