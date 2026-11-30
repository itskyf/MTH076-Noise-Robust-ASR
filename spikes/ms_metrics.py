"""Permutation-aware multi-speaker scoring: cpWER (concatenated minimum-permutation WER, per-speaker streams).
Own ~15-line implementation (meeteval/tcpsemer not installed: no cp313 wheel check done, spike-level only; time-constrained tcpWER not computed).
Usage: python spikes/ms_metrics.py SEGLST.json  -> per-overlap-condition cpWER + per-session details
"""
import itertools, json, sys
from collections import defaultdict

from asr import edit_distance, normalizer_for


def cpwer(refs, hyps, norm=normalizer_for("en")):
    """refs/hyps: lists of per-speaker strings (any count; shorter list padded with empty). Returns (errors, n_ref_words, perm)."""
    k = max(len(refs), len(hyps))
    R = [norm(r).split() for r in refs] + [[]] * (k - len(refs))
    H = [norm(h).split() for h in hyps] + [[]] * (k - len(hyps))
    best = min(itertools.permutations(range(k)), key=lambda p: sum(edit_distance(R[i], H[j]) for i, j in enumerate(p)))
    return sum(edit_distance(R[i], H[j]) for i, j in enumerate(best)), sum(len(r) for r in R), best


def score(sessions, manifest="data/silver/manifest.jsonl"):
    """sessions: {session_id: [hyp_str per speaker]} keyed by manifest id suffix e.g. '121-1284_ov025'."""
    ms = {json.loads(l)["id"].removeprefix("mix/"): json.loads(l) for l in open(manifest) if '"task": "mix"' in l}  # new manifests (sparselibrimix/compound/ami) use their full ids
    agg, rows = defaultdict(lambda: [0, 0]), []
    for sid, hyps in sessions.items():
        m = ms[sid]; e, n, perm = cpwer(m["refs"], hyps)
        agg[m["condition"]][0] += e; agg[m["condition"]][1] += n
        rows.append(dict(id=sid, condition=m["condition"], errors=e, n_ref=n, cpwer=e / n, n_hyp_speakers=len(hyps), perm=perm))
    return {c: dict(cpwer=round(e / n, 4), n_words=n) for c, (e, n) in sorted(agg.items())}, rows


if __name__ == "__main__":
    seg = json.load(open(sys.argv[1])); sess = defaultdict(lambda: defaultdict(list))
    for s in seg: sess[s["session_id"].removesuffix("_mix")][s["speaker"]].append(s["words"])
    summary, rows = score({k: [" ".join(v) for v in d.values()] for k, d in sess.items()})
    print(json.dumps(summary)); json.dump(dict(summary=summary, rows=rows), open(sys.argv[1].replace(".json", ".cpwer.json"), "w"), indent=1)
    for r in rows:
        if r["cpwer"] > 0.3: print("high:", r["id"], round(r["cpwer"], 2), "hyp spk", r["n_hyp_speakers"])
