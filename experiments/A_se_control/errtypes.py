"""Substitution / deletion / insertion counts (Levenshtein backtrace on normalised words) for raw, enhanced and Conf-OA hypotheses per condition and recognizer, ALL 160 utts (descriptive).
Usage: python experiments/A_se_control/errtypes.py -> data/gold/A/errtypes.md"""
import json, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import NORM  # noqa: E402

G = Path("data/gold/A"); ENH = "MossFormerGAN_SE_16K"


def sdi(ref, hyp):
    r, h = NORM(ref).split(), NORM(hyp).split(); D = [[0] * (len(h) + 1) for _ in range(len(r) + 1)]
    for i in range(len(r) + 1): D[i][0] = i
    for j in range(len(h) + 1): D[0][j] = j
    for i in range(1, len(r) + 1):
        for j in range(1, len(h) + 1): D[i][j] = min(D[i - 1][j] + 1, D[i][j - 1] + 1, D[i - 1][j - 1] + (r[i - 1] != h[j - 1]))
    i, j, s, d, ins = len(r), len(h), 0, 0, 0
    while i or j:
        if i and j and D[i][j] == D[i - 1][j - 1] + (r[i - 1] != h[j - 1]): s += r[i - 1] != h[j - 1]; i -= 1; j -= 1
        elif i and D[i][j] == D[i - 1][j] + 1: d += 1; i -= 1
        else: ins += 1; j -= 1
    return s, d, ins, len(r)


md = ["| recognizer | condition | method | S | D | I | words | WER % |", "|---|---|---|---|---|---|---|---|"]
for key in ("lv3", "w2v"):
    p = G / f"dec_{key}_{ENH}.jsonl"
    if not p.exists(): continue
    rows = list(map(json.loads, open(p)))
    for c in ("gnoise.4", "env_noise.4", "env_noise_wham.4", "gnoise.3"):
        sub = [r for r in rows if r["cfg"] == c]
        for m in ("raw", "enh", "oa"):
            t = [sdi(r["ref"], r[m]["text"]) for r in sub]; S, Dd, I, N = (sum(x[k] for x in t) for k in range(4)); md.append(f"| {key} | {c} (n={len(sub)}) | {m} | {S} | {Dd} | {I} | {N} | {100 * (S + Dd + I) / N:.1f} |")
(G / "errtypes.md").write_text("\n".join(md)); print("\n".join(md))
