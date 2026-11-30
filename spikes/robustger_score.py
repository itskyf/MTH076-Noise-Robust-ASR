"""Score data/gold/robustger/rg_*.json: Whisper top-1 vs best-of-N oracle (diagnostic, uses refs) vs RobustGER output, same normaliser (Whisper EnglishTextNormalizer).
Also per-utterance counts (improved/worse/unchanged by edit distance) and the original repo's simple normaliser."""
import json, sys
from pathlib import Path

from asr import edit_distance, error_rates, normalizer_for

n = normalizer_for("en"); simple = lambda s: s.lower().replace(".", "").replace(",", "").replace("-", "").replace("?", "").replace("'", "")
for f in sorted(Path("data/gold/robustger").glob("rg*_*.json")):
    d = json.load(open(f)); rows = d["rows"]; ed = lambda r, h: edit_distance(n(r).split(), n(h).split())
    best = lambda r: min(r["nbest"], key=lambda h: ed(r["ground_truth"], h))
    res = {k: error_rates([(r["ground_truth"], fn(r)) for r in rows], n) for k, fn in
           dict(top1=lambda r: r["top1"], oracle_best_of_5=best, robustger=lambda r: r["corrected"]).items()}
    cmp = [(ed(r["ground_truth"], r["top1"]), ed(r["ground_truth"], r["corrected"])) for r in rows]
    print(f.name, {k: round(100 * v["wer"], 1) for k, v in res.items()}, "words", res["top1"]["n_words"], "n", len(rows),
          "improved/worse/same", sum(b < a for a, b in cmp), sum(b > a for a, b in cmp), sum(a == b for a, b in cmp),
          "peakGB", round(d["peak_alloc_gb"], 1), "s/utt", round(sum(r["sec"] for r in rows) / len(rows), 1))
    for r in rows:
        if r["top1"] != r["corrected"]: print("  REF", r["ground_truth"][:90], "\n  TOP", r["top1"][:90], "\n  GER", r["corrected"][:90])
