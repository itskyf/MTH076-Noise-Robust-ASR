"""Representative cases from merged hypotheses: biggest ESPnet gains/losses of direct Mel vs raw, voc-vs-mel disagreements, Whisper vocoder losses.
Usage: data/envs/D/bin/python experiments/D_cleanmel/cases_D.py  -> data/gold/D/cases.md"""
import json, sys
sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for
n = normalizer_for("en"); man = {json.loads(l)["id"]: json.loads(l) for l in open("data/silver/D/manifest.jsonl")}
out = []


def ed(name, hyp): return edit_distance(n(man[name]["ref"]).split(), n(hyp).split())


def show(title, rows, keys, k=3):
    out.append(f"\n### {title}\n")
    for d, r in rows[:k]:
        out.append(f"- `{r['name']}` (edit-distance delta {d:+d}; ref words {len(n(man[r['name']]['ref']).split())})\n  - REF: {n(man[r['name']]['ref'])}")
        for key in keys: out.append(f"  - {key.upper()} ({ed(r['name'], r[key])} errors): {n(r[key])}")
E = [json.loads(l) for l in open("data/gold/D/espnet_main.jsonl")]; W = [json.loads(l) for l in open("data/gold/D/whisper_main.jsonl")]
E = [r for r in E if all(k in r for k in ("raw", "mel", "voc")) and man[r["name"]]["split"] == "test"]
show("ESPnet REVERB: largest gain of direct CleanMel Mel over raw", sorted(((ed(r["name"], r["mel"]) - ed(r["name"], r["raw"]), r) for r in E), key=lambda t: t[0]), ["raw", "mel", "voc"])
show("ESPnet REVERB: direct Mel WORSE than raw", sorted(((ed(r["name"], r["mel"]) - ed(r["name"], r["raw"]), r) for r in E), key=lambda t: -t[0]), ["raw", "mel", "voc"])
show("ESPnet REVERB: vocoder path worse than direct Mel", sorted(((ed(r["name"], r["voc"]) - ed(r["name"], r["mel"]), r) for r in E), key=lambda t: -t[0]), ["raw", "mel", "voc"])
show("ESPnet REVERB: direct Mel worse than vocoder path", sorted(((ed(r["name"], r["mel"]) - ed(r["name"], r["voc"]), r) for r in E), key=lambda t: -t[0]), ["raw", "mel", "voc"])
W = [r for r in W if "raw" in r and "voc" in r and man[r["name"]]["split"] == "test"]
show("Whisper-large-v3: CleanMel+Vocos worse than raw", sorted(((ed(r["name"], r["voc"]) - ed(r["name"], r["raw"]), r) for r in W), key=lambda t: -t[0]), ["raw", "voc"], 4)
show("Whisper-large-v3: CleanMel+Vocos better than raw", sorted(((ed(r["name"], r["voc"]) - ed(r["name"], r["raw"]), r) for r in W), key=lambda t: t[0]), ["raw", "voc"], 3)
open("data/gold/D/cases.md", "w").write("# Representative cases (test split; ids = condition__utterance)\n" + "\n".join(out) + "\n"); print("\n".join(out)[:3000])
