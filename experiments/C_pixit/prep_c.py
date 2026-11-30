"""Track C data: clean SparseLibriMix (official unmodified make_mixtures.py + official metadata, LibriSpeech test-clean), 16 mixtures per nominal overlap {0,.2,.6,1}.
Usage (repo root): data/envs/prep/bin/python experiments/C_pixit/prep_c.py   -> data/silver/C/sparse/** wavs, data/silver/C/manifest.jsonl, data/silver/C/split.json
Selection (seeded, no model output used): exclude the exploratory mixtures mix_0000001/2 AND every LibriSpeech utterance appearing in ANY old data/silver manifest (source-level rule; speakers are only split dev/test); split the remaining
40 LibriSpeech test-clean speakers 12 dev / rest test (seed 0); a mixture is eligible for a split only if BOTH its speakers are in that split's speaker set;
pick 4 dev + 12 test mixtures per overlap with all utterances distinct over the whole selection. Clean variant only (no WHAM): official script run without --noise_dir.
--confirm: FROZEN CONFIRMATION SET (decided after the main analysis, before any model run on it): seed 1, output data/silver/C_confirm, additionally excludes every utterance of data/silver/C/manifest.jsonl,
12 mixtures per overlap, no dev split, all 40 speakers eligible (speakers necessarily repeat the main set's; only NEW utterances are guaranteed) -> data/silver/C_confirm/manifest.jsonl (split='confirm')."""
import json, random, subprocess, sys, tarfile
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path.cwd(); sys.path.insert(0, str(ROOT / "spikes"))
import prep_sparselibrimix as P  # helpers only (frames, union_len, acoustics); its own selection is not used

CONFIRM = "--confirm" in sys.argv
REPO = P.BRONZE / "repo"; OUT = ROOT / ("data/silver/C_confirm" if CONFIRM else "data/silver/C"); LIB = OUT / "librispeech_test-clean"; OVS = P.OVS
rng = random.Random(1 if CONFIRM else 0)
meta = {ov: json.load(open(REPO / f"metadata/sparse_2_{ov}/metadata.json")) for ov in OVS}
utts = lambda m: {u["utt_id"] for s in ("s1", "s2") for u in m[s]}
spks = lambda m: {u["spk_id"] for s in ("s1", "s2") for u in m[s]}
import glob, re
bad_utt, bad_spk = set(), set()
for f in glob.glob("data/silver/**/*manifest*.jsonl", recursive=True) + ["data/silver/mega_items.jsonl"]:  # every LibriSpeech source utterance of any old manifest (source-level exclusion, PROTOCOL refinement)
    if "/C/" not in f: bad_utt |= set(re.findall(r"\b\d+-\d+-\d{4}\b", open(f).read()))
for ov in OVS:
    for m in meta[ov]:
        if m["mixture_name"] in ("mix_0000001", "mix_0000002"): bad_utt |= utts(m); bad_spk |= spks(m)
if CONFIRM:
    for l in open("data/silver/C/manifest.jsonl"): bad_utt |= {u["utt_id"] for sg in json.loads(l)["segments"].values() for u in sg}
allspk = sorted({s for ov in OVS for m in meta[ov] for s in spks(m)}); rng.shuffle(allspk)
dev_spk, test_spk = (set(), set(allspk)) if CONFIRM else (set(allspk[:12]), set(allspk[12:]))
used, sel = set(bad_utt), {}
for ov in OVS:
    for split, S, k in ((("dev", dev_spk, 0), ("confirm", test_spk, 12)) if CONFIRM else (("dev", dev_spk, 4), ("test", test_spk, 12))):
        cand = [m for m in sorted(meta[ov], key=lambda m: m["mixture_name"]) if spks(m) <= S and not (utts(m) & used) and m["mixture_name"] not in ("mix_0000001", "mix_0000002")]
        rng.shuffle(cand); pick = []
        for m in cand:
            if len(pick) < k and not (utts(m) & used): pick.append(m); used |= utts(m)
        assert len(pick) == k, (ov, split, len(pick))
        sel[(ov, split)] = pick
want = {u["file"] for v in sel.values() for m in v for s in ("s1", "s2") for u in m[s]}
need = want | {f.rsplit("/", 1)[0] + "/" + f.split("/")[0] + "-" + f.split("/")[1] + ".trans.txt" for f in want}
if not all((LIB / f).exists() for f in need):
    with tarfile.open(P.LIBRI_TGZ, "r|gz") as t:
        for m in t:
            rel = m.name.split("test-clean/", 1)[-1]
            if m.isfile() and rel in need: (LIB / rel).parent.mkdir(parents=True, exist_ok=True); (LIB / rel).write_bytes(t.extractfile(m).read())
commit = subprocess.run(["git", "-C", str(REPO), "rev-parse", "HEAD"], capture_output=True, text=True, check=True).stdout.strip()
rows = []
for ov in OVS:
    SP = ("dev", "confirm") if CONFIRM else ("dev", "test"); allm = sel[(ov, SP[0])] + sel[(ov, SP[1])]; split_of = {m["mixture_name"]: s for s in SP for m in sel[(ov, s)]}
    d = OUT / f"sparse/sparse_2_{ov}"; d.mkdir(parents=True, exist_ok=True); (d / "metadata.json").write_text(json.dumps(allm))
    out = d / "wav16000"
    if len(list((out / "s1").glob("*.wav"))) < len(allm) if (out / "s1").exists() else True:
        subprocess.run([sys.executable, "-I", str(REPO / "scripts/make_mixtures.py"), str(d / "metadata.json"), str(LIB), str(out), "--rate", "16000"], check=True, cwd=str(P.BRONZE))
    stats = json.loads((REPO / f"metadata/sparse_2_{ov}/stats/overlaps.json").read_text()) if (REPO / f"metadata/sparse_2_{ov}/stats/overlaps.json").exists() else {}
    for m in allm:
        name = m["mixture_name"]; rd = lambda sub: sf.read(out / sub / f"{name}.wav", dtype="float32")[0]
        mix, s1, s2 = rd("mix_clean"), rd("s1"), rd("s2"); assert mix.ndim == 1 and len(mix) == len(s1) == len(s2), (name, len(mix), len(s1), len(s2))
        segs = {s: sorted(m[s], key=lambda u: u["start"]) for s in ("s1", "s2")}
        iv = {s: [(u["start"], u["stop"]) for u in segs[s]] for s in segs}
        l1, l2, lu = P.union_len(iv["s1"]), P.union_len(iv["s2"]), P.union_len(iv["s1"] + iv["s2"]); ovm = l1 + l2 - lu
        refs = [" ".join(" ".join(u["words"]) for u in segs[s]).upper() for s in segs]
        cn = f"overlap{P.pct(ov)}_clean"
        rows.append(dict(task="mix", id=f"sparseC/{cn}/{name}", condition=cn, split=split_of[name], lang="en", audio=str((out / "mix_clean" / f"{name}.wav").relative_to(ROOT)),
                         sources=[str((out / s / f"{name}.wav").relative_to(ROOT)) for s in ("s1", "s2")], speakers=[segs[s][0]["spk_id"] for s in segs], refs=refs,
                         starts_s=[segs[s][0]["start"] for s in segs], durs_s=[round(segs[s][-1]["stop"] - segs[s][0]["start"], 3) for s in segs],
                         overlap_ratio_nominal=float(ov), overlap_ratio=round(ovm / lu, 4), overlap_s=round(ovm, 3), dur_s=round(len(mix) / 16000, 3),
                         sir_db=round(float(10 * np.log10((s1.astype(np.float64) ** 2).sum() / (s2.astype(np.float64) ** 2).sum())), 2),
                         segments={s: [{k: u[k] for k in ("utt_id", "start", "stop", "words")} for u in segs[s]] for s in segs},
                         dataset="SparseLibriMix", dataset_repo=P.REPO_URL, dataset_commit=commit, mixture_name=name, provenance="official-metadata-clean-no-wham"))
(OUT / "manifest.jsonl").write_text("\n".join(json.dumps(r) for r in rows) + "\n")
(OUT / "split.json").write_text(json.dumps(dict(dev_speakers=sorted(dev_spk), test_speakers=sorted(test_spk), excluded_speakers_exploratory=sorted(bad_spk), excluded_utts=sorted(bad_utt), seed=0), indent=1))
print(len(rows), "rows", {(r["condition"], r["split"]) for r in rows} and {k: sum(1 for r in rows if (r["condition"], r["split"]) == k) for k in sorted({(r["condition"], r["split"]) for r in rows})})
