"""Fixed, seeded selection of held-out LibriSpeech test-clean utterances (SRB ids == LibriSpeech ids).
Excludes every id in old spike manifests (id-level, per PROTOCOL; the old mixtures touch all 40 speakers so speaker-level exclusion is impossible), keeps 10-45 word utterances,
takes N_PER_SPK per speaker from ONE row group (fewer parquet range reads), splits speakers dev (1/3) / test (2/3) by seeded shuffle.
Usage: python experiments/A_se_control/srb_select.py [--per-spk 4 --seed 0]  -> data/silver/A/manifest_sel.jsonl (+ speaker split printed)"""
import glob, json, random, re, sys
from collections import defaultdict

per_spk = int(sys.argv[sys.argv.index("--per-spk") + 1]) if "--per-spk" in sys.argv else 4
seed = int(sys.argv[sys.argv.index("--seed") + 1]) if "--seed" in sys.argv else 0
idx = [json.loads(l) for l in open("data/silver/A/srb_clean_index.jsonl")]
old = set()
for f in glob.glob("data/silver/**/manifest*.jsonl", recursive=True) + ["data/silver/mega_items.jsonl"]:
    old |= set(re.findall(r"\b\d{2,4}-\d{2,6}-\d{4}\b", open(f).read()))
by = defaultdict(list)
for g, r in enumerate(idx):
    r["gidx"] = g
    if r["id"] not in old and 10 <= len(r["text"].split()) <= 45: by[r["speaker"]].append(r)
rng = random.Random(seed)
sel = []
for s, rs in sorted(by.items()):
    groups = defaultdict(list)
    for r in rs: groups[r["rg"]].append(r)
    g = max(groups, key=lambda k: len(groups[k]))
    pick = groups[g] if len(groups[g]) >= per_spk else rs
    sel += rng.sample(pick, min(per_spk, len(pick)))
spk = sorted({r["speaker"] for r in sel}); rng.shuffle(spk); dev = set(spk[: round(len(spk) / 3)])
for r in sel: r["split"] = "dev" if r["speaker"] in dev else "test"
open("data/silver/A/manifest_sel.jsonl", "w").write("\n".join(json.dumps(r) for r in sel) + "\n")
print(len(sel), "utts", len(spk), "speakers; dev spk", sorted(dev), "n dev", sum(r["split"] == "dev" for r in sel), "old ids", len(old))
print("clean row groups touched", len({r["rg"] for r in sel}))
