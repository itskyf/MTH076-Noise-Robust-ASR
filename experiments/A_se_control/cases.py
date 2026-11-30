"""Representative failure cases with transcripts (all 160 utts; descriptive): (1) enhancement hurts most (errors enh - raw), (2) confidence ranks the WRONG hypothesis, (3) Conf-OA worse than the better of raw/enh,
(4) wav2vec2 vs Whisper on the same item. Usage: python experiments/A_se_control/cases.py -> data/gold/A/cases.md"""
import json, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import errs  # noqa: E402

G = Path("data/gold/A"); ENH = "MossFormerGAN_SE_16K"
D = {k: {(r["cfg"], r["id"]): r for r in map(json.loads, open(G / f"dec_{k}_{ENH}.jsonl"))} for k in ("lv3", "w2v") if (G / f"dec_{k}_{ENH}.jsonl").exists()}
n = lambda r, m: errs(r["ref"], r[m]["text"])[0]
md = []
def show(title, items, key="lv3", extra=("oa",)):
    md.append(f"\n#### {title}\n")
    for (cfg, i) in items:
        r = D[key][(cfg, i)]; line = f"- `{cfg}` `{i}` ({key}): ref: {r['ref'].lower()}\n  - raw (err {n(r, 'raw')}, conf {r['raw']['conf']:.3f}): {r['raw']['text']}\n  - enh (err {n(r, 'enh')}, conf {r['enh']['conf']:.3f}): {r['enh']['text']}"
        for e in extra: line += f"\n  - {e} (S'={r['weights']['oa']:.3f}, err {n(r, e)}): {r[e]['text']}"
        md.append(line)
lv = D["lv3"]
worst = sorted(lv, key=lambda k: -(n(lv[k], "enh") - n(lv[k], "raw")))[:4]; show("Whisper-large-v3: enhancement hurts most (enh errors - raw errors)", worst)
wrong = sorted([k for k in lv if n(lv[k], "raw") != n(lv[k], "enh") and (lv[k]["raw"]["conf"] > lv[k]["enh"]["conf"]) != (n(lv[k], "raw") < n(lv[k], "enh"))], key=lambda k: -abs(n(lv[k], "raw") - n(lv[k], "enh")))[:3]
show("Whisper-large-v3: confidence ranks the worse hypothesis higher (largest error gap)", wrong)
bad = sorted(lv, key=lambda k: -(n(lv[k], "oa") - min(n(lv[k], "raw"), n(lv[k], "enh"))))[:3]; show("Whisper-large-v3: Conf-OA worse than the better of raw/enh", bad)
if "w2v" in D:
    both = [k for k in lv if k in D["w2v"]]; ctr = sorted(both, key=lambda k: -((n(D["w2v"][k], "raw") - n(D["w2v"][k], "enh")) - (n(lv[k], "raw") - n(lv[k], "enh"))))[:3]
    show("wav2vec2 gains most from enhancement where Whisper does not (same item, wav2vec2 shown)", ctr, "w2v"); show("same items, Whisper", ctr, "lv3")
Path(G / "cases.md").write_text("\n".join(md)); print("\n".join(md)[:3000])
