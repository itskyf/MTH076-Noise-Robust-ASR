"""Score data/gold/mega/mega_all.jsonl: WER (en: Whisper EnglishTextNormalizer, vi: BasicTextNormalizer) / CER (zh: characters after removing punctuation+space) for
base (Qwen3-ASR-1.7B), lora (Mega-ASR LoRA always on) and routed (router decides per utterance), per (set, lang, condition), plus router decisions and an oracle-route diagnostic
(best of base/lora per utterance by reference errors; uses references, not a system). Usage: python spikes/mega_score.py [file]"""
import json, re, sys, unicodedata
from collections import defaultdict
from pathlib import Path

from asr import edit_distance, normalizer_for

f = sys.argv[1] if len(sys.argv) > 1 else "data/gold/mega/mega_all.jsonl"
rows = [json.loads(l) for l in open(f)]
norm = {"en": normalizer_for("en"), "vi": normalizer_for("vi")}
def toks(s, lang):
    if lang == "zh":
        s = unicodedata.normalize("NFKC", s); return [c for c in s if not (unicodedata.category(c).startswith(("P", "Z", "S")) or c.isspace())]
    return norm[lang](s).split()
def errs(r, k): ref = toks(r["ref"], r["lang"]); return edit_distance(ref, toks(r[k], r["lang"])), len(ref)
def group(r):
    c = r["condition"]
    if r["set"] == "synthetic": return ("synthetic", r["lang"], "clean" if c == "clean" else "low-SNR(<=0dB)" if re.match(r"noise_snr(-5|-10|0)$", c) else "noise 5-10dB" if c.startswith("noise") else "reverb")
    if r["set"] == "vitw_hf": return ("vitw_hf", r["lang"], c.split("|")[0])
    return (r["set"], r["lang"], c if r["set"] in ("vitw_example", "real_vi") else "all")
agg = defaultdict(lambda: defaultdict(lambda: [0, 0])); rt = defaultdict(lambda: [0, 0]); orc = defaultdict(lambda: [0, 0])
for r in rows:
    r["offline"] = r["lora"] if r.get("route_use_lora") else r["base"]  # router decision applied offline to the two cached branches (no LoRA switching in the selection)
    g = group(r); eb, n = errs(r, "base"); el, _ = errs(r, "lora"); er, _ = errs(r, "routed"); eo, _ = errs(r, "offline")
    for k, e in (("base", eb), ("lora", el), ("routed", er), ("offline", eo)): agg[g][k][0] += e; agg[g][k][1] += n
    orc[g][0] += min(eb, el); orc[g][1] += n; rt[g][0] += int(bool(r.get("route_use_lora"))); rt[g][1] += 1
print("| set | lang | condition | n | base | LoRA-always | routed (actual run) | offline-selected (router decision on cached branches) | oracle-route (diag.) | routed->LoRA | mean p(degraded) |\n|---|---|---|---|---|---|---|---|---|---|---|")
for g in sorted(agg):
    d = agg[g]; ps = [r["route_prob_degraded"] for r in rows if group(r) == g and r.get("route_prob_degraded") is not None]
    print(f"| {g[0]} | {g[1]} | {g[2]} | {rt[g][1]} | " + " | ".join(f"{100*d[k][0]/max(d[k][1],1):.1f}" for k in ("base", "lora", "routed", "offline")) + f" | {100*orc[g][0]/max(orc[g][1],1):.1f} | {rt[g][0]}/{rt[g][1]} | {sum(ps)/max(len(ps),1):.2f} |")
tot = {k: sum(agg[g][k][0] for g in agg) / max(sum(agg[g][k][1] for g in agg), 1) for k in ("base", "lora", "routed")}
print("ALL pooled (units differ: words for en/vi, chars for zh):", {k: round(100 * v, 1) for k, v in tot.items()})
L = [r for r in rows if r.get("route_use_lora")]; B = [r for r in rows if not r.get("route_use_lora")]
print("routed text != always-LoRA text for LoRA-routed items: raw", sum(r["routed"] != r["lora"] for r in L), "/", len(L), "| after normalisation", sum(toks(r["routed"], r["lang"]) != toks(r["lora"], r["lang"]) for r in L))
print("routed text != base text for base-routed items: raw", sum(r["routed"] != r["base"] for r in B), "/", len(B), "| after normalisation", sum(toks(r["routed"], r["lang"]) != toks(r["base"], r["lang"]) for r in B))
bad = [r for r in rows if "ERROR" in (r.get("base", "") + r.get("lora", "") + r.get("routed", ""))]; print("items with errors:", len(bad))
tm = defaultdict(float); dur = sum(r["dur_s"] for r in rows)
for k in ("base", "lora", "routed"): tm[k] = sum(r[k + "_sec"] for r in rows)
print("RTF base/lora/routed:", {k: round(v / dur, 3) for k, v in tm.items()}, "audio s", round(dur, 1))
# examples where LoRA/router changes the output a lot
ex = sorted(rows, key=lambda r: -(errs(r, "base")[0] - errs(r, "lora")[0]))
for r in ex[:3] + ex[-3:]: print("\nREF", r["ref"][:90], "\n BASE", r["base"][:90], "\n LORA", r["lora"][:90], "\n ROUTED", r["routed"][:90], "route_lora", r.get("route_use_lora"), "|", r["id"])
