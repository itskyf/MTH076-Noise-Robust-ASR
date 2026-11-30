"""Experiment 4 scoring: CER (%) of the public ESPnet WenetSpeech Conformer (no LM, beam 10, ctc 0.6, global MVN) on held-out REAL noisy Mandarin (VitW real_* rows):
raw audio vs direct CleanMel Mel (level restored by -2 ln g, g = CleanMel's -3 dBFS peak gain) vs Vocos waveform. Characters: CJK + alphanumerics only (punctuation/spaces removed).
Paired bootstrap over utterances (unit = source clip; VitW speaker ids are not available, so these are descriptive CIs).
Usage: data/envs/D/bin/python experiments/D_cleanmel/zh_score_D.py  (needs data/gold/D/vm_res/zh_s*.jsonl) -> data/gold/D/zh_metrics.json"""
import glob, json, re, sys
import numpy as np
sys.path.insert(0, "spikes")
from asr import edit_distance
man = {json.loads(l)["id"]: json.loads(l) for l in open("data/silver/D/zh/manifest.jsonl")}
norm = lambda s: re.sub(r"[^一-鿿A-Za-z0-9]", "", s).upper()
H = {}
for f in glob.glob("data/gold/D/vm_res/zh_s*.jsonl"):
    for l in open(f): r = json.loads(l); H.setdefault(r["name"], {}).update(r)
ids = sorted(i for i, r in H.items() if all(k in r for k in ("raw", "mel", "voc")))
E = {k: np.array([edit_distance(list(norm(man[i]["ref"])), list(norm(H[i][k]))) for i in ids]) for k in ("raw", "mel", "voc")}; N = np.array([len(norm(man[i]["ref"])) for i in ids])
rng = np.random.default_rng(3); C = rng.multinomial(len(ids), np.ones(len(ids)) / len(ids), size=10000).astype(float); out = {"n": len(ids), "chars": int(N.sum())}
cer = lambda e, c=np.ones(len(ids)): 100 * (c @ e) / (c @ N)
ci = lambda f: [float(f(np.ones(len(ids)))), *[float(np.percentile([f(c) for c in C], q)) for q in (2.5, 97.5)]]
for k in E: out[k] = ci(lambda c, k=k: cer(E[k], c))
for a, b in (("mel", "raw"), ("voc", "raw"), ("voc", "mel")): out[f"{a}-{b}"] = ci(lambda c, a=a, b=b: cer(E[a], c) - cer(E[b], c))
for sp in sorted({m["split_name"] for m in man.values()}):
    ix = np.array([man[i]["split_name"] == sp for i in ids]); out[f"split|{sp}"] = {k: float(100 * E[k][ix].sum() / N[ix].sum()) for k in E} | {"n": int(ix.sum())}
json.dump(out, open("data/gold/D/zh_metrics.json", "w"), indent=1, ensure_ascii=False); print(json.dumps(out, indent=1, ensure_ascii=False))
