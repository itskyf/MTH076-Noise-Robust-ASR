"""Track B drift/replay analysis (CPU).  Usage (repo root, env data/envs/B):  python experiments/B_mega_asr/b_replay_analyze.py
Compares, on the 224 spike items (and on the 816 new items for new_routed), every sequential-switching 'routed' run against OFFLINE selection from the clean fixed branches
(orig_base / orig_lora = separate passes, no switching; decisions = standalone router, p >= 0.5), plus the original spike outputs (data/gold/mega/mega_all.jsonl).
Writes data/gold/B/replay_metrics.json and data/gold/B/tables_replay.md."""
import json, sys, unicodedata
from pathlib import Path

sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for

G = Path("data/gold/B"); norm = {"en": normalizer_for("en"), "vi": normalizer_for("vi")}
def toks(s, lang):
    if lang == "zh": s = unicodedata.normalize("NFKC", s); return [c for c in s if not (unicodedata.category(c).startswith(("P", "Z", "S")) or c.isspace())]
    return norm[lang](s).split()
def L(path, key="id"): p = Path(path); return {r[key]: r for r in map(json.loads, open(p))} if p.exists() else {}
items = L("data/silver/B/items_orig224.jsonl"); items_new = L("data/silver/B/items.jsonl")
ob, ol, orr = L(G / "orig_base.jsonl"), L(G / "orig_lora.jsonl"), L(G / "orig_router.jsonl")
spike = L("data/gold/mega/mega_all.jsonl"); replay = L("data/gold/mega/replay_orig.jsonl") or L(G / "replay_orig.jsonl")
md = []; out = {}
def rate(ids, getter, its):
    e = n = 0
    for i in ids:
        ref = toks(its[i]["ref"], its[i]["lang"]); e += edit_distance(ref, toks(getter(i), its[i]["lang"])); n += len(ref)
    return 100 * e / max(n, 1)
def row(name, R, getter_text, its, B, Lr, Rt, tau=0.5):
    ids = [i for i in R if i in B and i in Lr and i in Rt and i in its]
    off = lambda i: Lr[i]["text"] if Rt[i]["p_degraded"] >= tau else B[i]["text"]
    use = {i: R[i].get("use_lora", R[i].get("route_use_lora")) for i in ids}
    n_l = sum(bool(use[i]) for i in ids)
    dr = sum(getter_text(i) != off(i) for i in ids); dn = sum(toks(getter_text(i), its[i]["lang"]) != toks(off(i), its[i]["lang"]) for i in ids)
    dl = sum(use[i] and toks(getter_text(i), its[i]["lang"]) != toks(Lr[i]["text"], its[i]["lang"]) for i in ids); db = sum((not use[i]) and toks(getter_text(i), its[i]["lang"]) != toks(B[i]["text"], its[i]["lang"]) for i in ids)
    dec = sum(bool(use[i]) != (Rt[i]["p_degraded"] >= tau) for i in ids)
    return dict(variant=name, n=len(ids), routed_to_lora=n_l, differs_from_offline_raw=dr, differs_from_offline_norm=dn, lora_routed_differs_from_lora_only_norm=dl, base_routed_differs_from_base_only_norm=db,
                decision_mismatch_vs_standalone_router=dec, err_actual=rate(ids, getter_text, its), err_offline=rate(ids, off, its), err_base=rate(ids, lambda i: B[i]["text"], its), err_lora=rate(ids, lambda i: Lr[i]["text"], its))
rows = []
# the original spike run and its fresh-process replay (three-pass script; fields base / lora / routed come from the SWITCHING wrapper)
for nm, S in (("spike run (original, 2026-11-30 AM)", spike), ("fresh-process replay of the same script", replay)):
    if S: rows.append(row(nm + ": routed field", S, lambda i, S=S: S[i]["routed"], items, ob, ol, orr))
for nm, f in (("orig_routed_fwd.jsonl", "routed only, original order, fresh process"), ("orig_routed_rev.jsonl", "routed only, reversed order"), ("orig_routed_reload.jsonl", "routed only, exact weights restored after every switch")):
    R = L(G / nm)
    if R: rows.append(row(f, R, lambda i, R=R: R[i]["text"], items, ob, ol, orr))
R = L(G / "new_routed.jsonl")
if R:
    nb, nl, nr = L(G / "base.jsonl"), L(G / "lora.jsonl"), L(G / "router.jsonl"); rows.append(row("NEW 816 items: routed only, fresh process", R, lambda i: R[i]["text"], items_new, nb, nl, nr))
md.append("## Table R1. Sequential in-place routed runs vs offline selection from clean fixed branches (texts compared after the scoring normaliser; error = WER/CER %)\n")
md.append("| run | n | routed->LoRA | routed != offline (raw / norm.) | LoRA-routed != LoRA-only | base-routed != base-only | decision != standalone router | err actual | err offline | err base | err LoRA |\n|---|---|---|---|---|---|---|---|---|---|---|")
for r in rows: md.append(f"| {r['variant']} | {r['n']} | {r['routed_to_lora']} | {r['differs_from_offline_raw']} / {r['differs_from_offline_norm']} | {r['lora_routed_differs_from_lora_only_norm']} | {r['base_routed_differs_from_base_only_norm']} | {r['decision_mismatch_vs_standalone_router']} | {r['err_actual']:.2f} | {r['err_offline']:.2f} | {r['err_base']:.2f} | {r['err_lora']:.2f} |")
out["R1"] = rows
# R2: the wrapper's own 'base' / 'lora' branches in the spike run vs the clean fixed branches
md.append("\n## Table R2. Spike-run branch fields (switching wrapper) vs clean fixed-branch passes on the same 224 items (differences after normalisation)\n")
md.append("| comparison | n | texts differ (raw) | differ (norm.) |\n|---|---|---|---|")
def cmp(nm, A, B):
    ids = [i for i in A if i in B and i in items]; return (nm, len(ids), sum(A[i]["text"] != B[i]["text"] for i in ids), sum(toks(A[i]["text"], items[i]["lang"]) != toks(B[i]["text"], items[i]["lang"]) for i in ids))
cmps = []
if spike:
    sb = {i: dict(text=r["base"]) for i, r in spike.items()}; sl = {i: dict(text=r["lora"]) for i, r in spike.items()}
    cmps += [cmp("spike infer_without_lora (1st pass, after one switch from the load-time merged state) vs true base-only", sb, ob), cmp("spike infer_with_lora (2nd pass) vs LoRA-only (no switching)", sl, ol)]
if replay:
    rb = {i: dict(text=r["base"]) for i, r in replay.items()}; rl = {i: dict(text=r["lora"]) for i, r in replay.items()}
    cmps += [cmp("replay infer_without_lora vs true base-only", rb, ob), cmp("replay infer_with_lora vs LoRA-only", rl, ol)]
    if spike: cmps += [cmp("replay vs spike: base field", rb, sb), cmp("replay vs spike: lora field", rl, sl), cmp("replay vs spike: routed field", {i: dict(text=r["routed"]) for i, r in replay.items()}, {i: dict(text=r["routed"]) for i, r in spike.items()})]
for c in cmps: md.append(f"| {c[0]} | {c[1]} | {c[2]} | {c[3]} |")
out["R2"] = cmps
Path("data/gold/B/tables_replay.md").write_text("\n".join(md) + "\n"); json.dump(out, open(G / "replay_metrics.json", "w"), indent=1); print("\n".join(md))
