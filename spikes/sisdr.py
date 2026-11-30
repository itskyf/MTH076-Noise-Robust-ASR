"""SI-SDR / SI-SDRi with permutation (2 sources) for separation outputs vs the aligned isolated references in a mix manifest.
Estimates are trimmed/zero-padded to the reference length (PixIT pads its outputs); the cross-correlation lag (+-50 ms) between the best-matched estimate and
reference is reported, never corrected. SI-SDR = scale-invariant, zero-mean (Le Roux et al. 2019). Baseline for SI-SDRi = the mixture itself as the estimate for each source (matched permutation).
Usage: python spikes/sisdr.py MANIFEST SEP_MANIFEST [SEP_MANIFEST ...] -> prints per-condition mean SI-SDR/SI-SDRi, writes data/gold/ms/sisdr_<sep dir name>.json"""
import itertools, json, sys
from collections import defaultdict
from pathlib import Path

import soundfile as sf
import torch


def sisdr(est, ref, eps=1e-8):
    est, ref = est - est.mean(), ref - ref.mean()
    t = (est @ ref) / (ref @ ref + eps) * ref
    return float(10 * torch.log10((t @ t + eps) / ((est - t) @ (est - t) + eps)))


def fit(x, n): return x[:n] if len(x) >= n else torch.cat([x, torch.zeros(n - len(x))])


def lag(est, ref, m=800):
    n = len(est) + len(ref); c = torch.fft.irfft(torch.fft.rfft(est, n) * torch.fft.rfft(ref, n).conj(), n); c = torch.cat([c[-m:], c[: m + 1]]); return int(c.argmax()) - m


def run(manifest, sep_manifest):
    mixes = {r["id"]: r for r in map(json.loads, open(manifest)) if r["task"] == "mix"}; rows = []
    for s in map(json.loads, open(sep_manifest)):
        m = mixes.get(s["id"]); 
        if m is None: continue
        refs = [torch.as_tensor(sf.read(p, dtype="float32")[0]) for p in m["sources"]]; n = len(refs[0])
        mix = torch.as_tensor(sf.read(m["audio"], dtype="float32")[0]); mix = fit(mix, n)
        ests = [fit(torch.as_tensor(sf.read(p, dtype="float32")[0]), n) for p in s["streams"]]
        while len(ests) < len(refs): ests.append(torch.zeros(n))
        best = max(itertools.permutations(range(len(ests)), len(refs)), key=lambda p: sum(sisdr(ests[j], refs[i]) for i, j in enumerate(p)))
        sd = [sisdr(ests[j], refs[i]) for i, j in enumerate(best)]; base = [sisdr(mix, refs[i]) for i in range(len(refs))]
        rows.append(dict(id=s["id"], condition=m["condition"], perm=list(best), sisdr=sd, sisdr_mix=base, sisdri=[a - b for a, b in zip(sd, base)],
                         lag_samples=[lag(ests[j], refs[i]) for i, j in enumerate(best)], n_streams=len(s["streams"])))
    return rows


if __name__ == "__main__":
    manifest = sys.argv[1]
    for sm in sys.argv[2:]:
        rows = run(manifest, sm); agg = defaultdict(list)
        for r in rows: agg[r["condition"]].append(sum(r["sisdri"]) / len(r["sisdri"]))
        tag = Path(sm).parent.name + "_" + Path(manifest).parent.name
        json.dump(rows, open(f"data/gold/ms/sisdr_{tag}.json", "w"), indent=1)
        print(sm, {c: round(sum(v) / len(v), 1) for c, v in sorted(agg.items())}, "mean SI-SDR", round(sum(sum(r["sisdr"]) / len(r["sisdr"]) for r in rows) / len(rows), 1), "max|lag|", max(abs(l) for r in rows for l in r["lag_samples"]))
