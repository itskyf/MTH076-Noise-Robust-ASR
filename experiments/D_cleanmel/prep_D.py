"""Track D data: LibriSpeech test-clean (3 utt x 40 speakers, SRB-style corruptions) + VoiceBank-DEMAND (48 new pairs) -> data/silver/D/.

Usage (repo root): .pixi/envs/dev/bin/python experiments/D_cleanmel/prep_D.py
Outputs: data/silver/D/wav_in/<cond>__<uid>.wav (all CleanMel/ASR inputs, flat), data/silver/D/manifest.jsonl, data/silver/D/refmap.json
  (input stem -> clean-reference stem; the clean reference of every row is the 'clean' (or 'vbdclean') wav of the same utterance).
Selection (ASR-independent): per speaker, utterances of 4-10 s sorted by id, 3 evenly spaced; ids/speakers appearing in any old manifest are excluded
  (old speakers are assigned to dev, the other speakers to test: realised dev = 12 speakers x 3, test = 28 x 3; exclusion uses spike-era manifests only, not other tracks').
Corruptions follow the official SRB pipeline (ahmedshah1494/speech_robust_bench corruptions.py / corruption_info.py): NOISE_SNRS = [40,30,20,10,0] dB for
  severities 1-5; gnoise = N(0,1) noise scaled to the SNR over the whole utterance; env_noise = a random MS-SNSD noise_test file (MIT) from sample 0, tiled to the
  utterance length. Deviations (adapted protocol): fixed seeds instead of time-seeded RNG; one extra SNR (-5 dB, beyond SRB's range) because the spike gains concentrate
  at low SNR; reverb = RWCP real RIR (RIRS_NOISES, ch 0, direct path aligned) instead of SRB's simulated-RIR T60 severities; peak gain-limited to 0.95.
"""
import glob, json, random, re, sys, tarfile
from pathlib import Path

import soundfile as sf
import torch

sys.path.insert(0, "spikes")
from prep_data import BRONZE, add_reverb, norm_text, read, rms, write  # noqa: E402

OUT = Path("data/silver/D"); SEED = 20261130; SR = 16000
CONDS = [("gnoise_snr0", "gnoise", 0), ("env_snr10", "env", 10), ("env_snr0", "env", 0), ("env_snrm5", "env", -5), ("reverb_rwcp", "reverb", None)]


def old_ids():
    pat = re.compile(r"\d+-\d+-\d{4}"); ids = set()
    for f in glob.glob("data/silver/**/*.jsonl", recursive=True):
        if re.search(r"data/silver/[A-D]/", f): continue  # other tracks, not spike-era manifests
        ids |= set(pat.findall(Path(f).read_text()))
    return ids


def libri():
    spk_sex, items, trans = {}, {}, {}
    with tarfile.open(BRONZE / "librispeech/test-clean.tar.gz", "r|gz") as t:
        for m in t:
            if m.name.endswith("SPEAKERS.TXT"):
                for l in t.extractfile(m).read().decode().splitlines():
                    f = [c.strip() for c in l.split("|")]
                    if len(f) >= 3 and f[2] == "test-clean": spk_sex[f[0]] = f[1]
            elif m.isfile() and m.name.endswith(".trans.txt"):
                for l in t.extractfile(m).read().decode().splitlines():
                    k, _, txt = l.partition(" "); trans[k] = txt
            elif m.isfile() and m.name.endswith(".flac"):
                b = t.extractfile(m).read(); w = read(b)
                if 4 * SR <= len(w) <= 10 * SR: items[Path(m.name).stem] = w
    return spk_sex, items, trans


def main():
    rng = random.Random(SEED); gen = torch.Generator().manual_seed(SEED)
    old = old_ids(); old_spk = {i.split("-")[0] for i in old}
    spk_sex, items, trans = libri()
    spks = sorted({u.split("-")[0] for u in items})
    noise_paths = sorted(Path("data/bronze/ms_snsd").glob("*.wav")); noises = {p.name: read(p) for p in noise_paths}
    rir_paths = sorted((BRONZE / "rirs_noises").rglob("RWCP*.wav")); rirs = [read(p, ch0=True) for p in rir_paths]
    man = []; (OUT / "wav_in").mkdir(parents=True, exist_ok=True); refmap = {}
    print(len(spks), "speakers with eligible utts; old ids", len(old), "old speakers", len(old_spk & set(spks)))
    for s in spks:
        us = sorted(u for u in items if u.startswith(s + "-") and u not in old)
        if len(us) < 3: print("skip speaker", s, len(us)); continue
        sel = [us[round(i * (len(us) - 1) / 2)] for i in range(3)]
        split = "dev" if s in old_spk else "test"
        for uid in sel:
            x = items[uid]; base = dict(task="single", lang="en", dataset="librispeech-test-clean", utt=uid, speaker=s, sex=spk_sex.get(s), split=split,
                                        ref=trans[uid], ref_norm=norm_text(trans[uid]), dur_s=round(len(x) / SR, 3), source="data/bronze/librispeech/test-clean.tar.gz")
            g0 = min(1.0, 0.95 / x.abs().max().item()); clean_stem = f"clean__{uid}"
            write(OUT / "wav_in" / f"{clean_stem}.wav", x * g0); refmap[clean_stem] = clean_stem
            man.append(dict(base, id=clean_stem, condition="clean", clean_ref=clean_stem))
            for cond, kind, snr in CONDS:
                p = {}
                if kind == "gnoise":
                    y = x + torch.randn(len(x), generator=gen) * rms(x) / 10 ** (snr / 20); p = dict(snr_db=snr, srb_severity=5)
                elif kind == "env":
                    nf = rng.choice(sorted(noises)); n = noises[nf][:len(x)]
                    while len(n) < len(x): n = torch.cat([n, n])[:len(x)]  # SRB: tile from sample 0
                    y = x + n * rms(x) / rms(n) / 10 ** (snr / 20); p = dict(snr_db=snr, noise_file=nf, srb_severity={10: 4, 0: 5}.get(snr, "extension(-5 dB)"))
                else:
                    ri = rng.randrange(len(rirs)); y, q = add_reverb(x, rirs[ri]); p = dict(rir_file=rir_paths[ri].name, **q)
                g = min(1.0, 0.95 / y.abs().max().item()); stem = f"{cond}__{uid}"
                write(OUT / "wav_in" / f"{stem}.wav", y * g); refmap[stem] = clean_stem
                man.append(dict(base, id=stem, condition=cond, clean_ref=clean_stem, gain=g, **p))
    # ---- VoiceBank-DEMAND: 48 new pairs (ids[7::17] minus the spike's ids[::42][:20])
    import pyarrow.parquet as pq
    rows = pq.read_table(BRONZE / "vbd/test-00000-of-00001.parquet").to_pylist(); ids = [r["id"] for r in rows]; by = {r["id"]: r for r in rows}
    spike = set(ids[::42][:20]); sel = [i for i in ids[7::17] if i not in spike][:48]; txt = json.loads((BRONZE / "vbd/vctk_text.json").read_text())
    for i in sel:
        x, y = read(by[i]["clean"]["bytes"]), read(by[i]["noisy"]["bytes"]); n = min(len(x), len(y)); x, y = x[:n], y[:n]
        base = dict(task="single", lang="en", dataset="voicebank-demand-test", utt=i, speaker=i.split("_")[0], split="test", ref=txt[i], ref_norm=norm_text(txt[i]),
                    dur_s=round(n / SR, 3), source="hf:JacobLinCool/VoiceBank-DEMAND-16k", ref_source="VCTK text (HF sanchit-gandhi/vctk) matched by speaker/utt id; official testset_txt not obtained")
        cs, ns = f"vbdclean__{i}", f"vbdnoisy__{i}"
        write(OUT / "wav_in" / f"{cs}.wav", x); write(OUT / "wav_in" / f"{ns}.wav", y); refmap[cs] = cs; refmap[ns] = cs
        man.append(dict(base, id=cs, condition="vbd_clean", clean_ref=cs)); man.append(dict(base, id=ns, condition="vbd_noisy", clean_ref=cs))
    (OUT / "manifest.jsonl").write_text("\n".join(json.dumps(m, ensure_ascii=False) for m in man) + "\n"); (OUT / "refmap.json").write_text(json.dumps(refmap))
    from collections import Counter
    print(Counter((m["dataset"], m["split"], m["condition"]) for m in man))


if __name__ == "__main__":
    main()
