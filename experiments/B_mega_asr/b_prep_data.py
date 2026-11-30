"""Track B data builder: held-out items for the Mega-ASR routing study.  CPU only, no credentials.

Usage (repo root, env data/envs/B):  python experiments/B_mega_asr/b_prep_data.py {ctrl|vitw|vitw2|all}
  ctrl : new LibriSpeech test-clean (20 unseen speakers x 2 utt, en) + new FLEURS vi test (40 unseen utterances), each x 9 conditions
         (clean, additive RIRS-noise SNR 20/10/5/0/-5, far-field reverb, recording/telephone, compound) with pedalboard + pyloudnorm
         following Mega-ASR Appendix C primitives (see RESULTS.md for replicated vs adapted).
  vitw : stratified sample from HF zhifeixie/Voices-in-the-Wild-Bench via the datasets-server REST API (rows metadata only,
         then one wav per selected row; never a full download).  Language is derived from the reference (CJK => zh), the dataset has no language column.
Outputs: data/silver/B/ctrl/<lang>/<cond>/<uid>.wav, data/silver/B/vitw/<name>.wav, data/silver/B/items.jsonl (+ items_ctrl / items_vitw).
Every random choice is seeded (SEED=0) and every sampled corruption parameter is stored in the manifest row.
"""
import csv, hashlib, io, json, random, re, sys, tarfile, urllib.request, urllib.parse
from pathlib import Path

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from pedalboard import Delay, Distortion, HighpassFilter, LowpassFilter, Pedalboard, Resample, Reverb

SR = 16000
ROOT = Path("data/silver/B"); BRONZE = Path("data/bronze")
SEED = 0
CONDS = ["clean", "snr20", "snr10", "snr5", "snr0", "snr-5", "reverb", "recording", "compound"]
NOISES = sorted((BRONZE / "rirs_noises/RIRS_NOISES/pointsource_noises").glob("*.wav"))
is_zh = lambda s: any(0x4e00 <= ord(c) <= 0x9fff for c in s)
rms = lambda x: float(np.sqrt(np.mean(x ** 2)) + 1e-9)


# ---------------- Appendix-C primitives (pedalboard, same library family as the paper's parameter names) ----------------
def add_noise(x, noise, snr_db, rng):
    off = rng.randrange(len(noise) - len(x)) if len(noise) > len(x) else 0
    n = noise[off:off + len(x)]
    if len(n) < len(x): n = np.tile(n, len(x) // len(n) + 1)[:len(x)]
    return x + n * (rms(x) / rms(n) / 10 ** (snr_db / 20)), dict(noise_off=off, snr_db=snr_db)
def pb(x, *fx): return Pedalboard(list(fx))(x[None].astype(np.float32), SR)[0]
def loud(x, lufs):
    if len(x) < 0.5 * SR: return x
    return pyln.normalize.loudness(x, pyln.Meter(SR).integrated_loudness(x), lufs)
def far_field(x, rng):  # Table 15: add_reverb -> apply_filter(lowpass) -> change_volume
    p = dict(room=rng.uniform(.4, .6), damp=rng.uniform(.6, .8), wet=rng.uniform(.4, .5), lp=rng.uniform(3500, 4500), lufs=rng.uniform(-38, -27))
    y = pb(x, Reverb(room_size=p["room"], damping=p["damp"], wet_level=p["wet"], dry_level=.5))
    for _ in range(3): y = pb(y, LowpassFilter(p["lp"]))
    return loud(y, p["lufs"]), p
def echo_reverb(x, rng):  # add_reverb -> highpass -> add_echo -> change_volume
    p = dict(room=rng.uniform(.8, .95), wet=rng.uniform(.6, .8), hp=rng.uniform(100, 300), delay=rng.uniform(.1, .3), fb=rng.uniform(.3, .5), mix=rng.uniform(.2, .3), lufs=rng.uniform(-30, -23))
    y = pb(x, Reverb(room_size=p["room"], damping=.5, wet_level=p["wet"], dry_level=.4), HighpassFilter(p["hp"]), Delay(delay_seconds=p["delay"], feedback=p["fb"], mix=p["mix"]))
    return loud(y, p["lufs"]), p
def recording(x, noise, rng):  # add_resample(8k) -> add_noise -> highpass 400-600 x4-6 -> lowpass 3.5-4.5k x4-6 -> loudness -23
    p = dict(hp=rng.uniform(400, 600), nhp=rng.choice([4, 5, 6]), lp=rng.uniform(3500, 4500), nlp=rng.choice([4, 5, 6]))
    y = pb(x, Resample(8000.0)); y = pb(y, Resample(float(SR)))[:len(x)]
    y, pn = add_noise(y, noise, rng.uniform(-5, 10), rng); p.update(pn)  # noise_db in [-5,10] of Table 15 interpreted as SNR (adapted)
    for _ in range(p["nhp"]): y = pb(y, HighpassFilter(p["hp"]))
    for _ in range(p["nlp"]): y = pb(y, LowpassFilter(p["lp"]))
    return loud(y, -23.0), p
def corrupt(x, cond, noise, seed):
    rng = random.Random(seed)
    if cond == "clean": return x, {}
    if cond.startswith("snr"): y, p = add_noise(x, noise, float(cond[3:]), rng)
    elif cond == "reverb": y, p = far_field(x, rng)
    elif cond == "recording": y, p = recording(x, noise, rng)
    elif cond == "compound":  # noise(0 dB) -> far-field reverb/lowpass -> echo (scenes merged, within-scene order kept, add_noise kept first)
        y, pn = add_noise(x, noise, 0.0, rng); y, pf = far_field(y, rng); y, pe = echo_reverb(y, rng); p = dict(noise=pn, far=pf, echo=pe)
    pk = np.abs(y).max()
    if pk > 0.99: y = y * (0.99 / pk); p["peak_rescale"] = float(0.99 / pk)
    return y.astype(np.float32), p


def split_of(key):  # dev/test: deterministic hash of the cluster key (speaker, or utterance/base id where no speaker id exists)
    return "dev" if int(hashlib.md5(key.encode()).hexdigest(), 16) % 2 == 0 else "test"


def read_noise(i):
    n, sr = sf.read(NOISES[i], dtype="float32", always_2d=True); assert sr == SR; return n[:, 0]


def ctrl():
    rows = []
    # ---- English: LibriSpeech test-clean, speakers absent from every old manifest
    old = set(re.findall(r"(?<!\d)(\d{2,4})-\d{2,6}-\d{4}", "".join(p.read_text() for p in Path("data/silver").rglob("*.jsonl") if p.relative_to("data/silver").parts[0] not in ("A", "B", "C", "D"))))  # exclude other tracks' in-progress dirs
    rng = random.Random(SEED); clips, trans = {}, {}
    with tarfile.open(BRONZE / "librispeech/test-clean.tar.gz", "r|gz") as t:
        for m in t:
            if not m.isfile(): continue
            parts = Path(m.name).parts
            if m.name.endswith(".trans.txt"):
                for l in t.extractfile(m).read().decode().splitlines():
                    k, _, txt = l.partition(" "); trans[k] = txt
            elif m.name.endswith(".flac") and parts[-3] not in old:
                clips[Path(m.name).stem] = t.extractfile(m).read()
    spks = sorted({k.split("-")[0] for k in clips}); print("LibriSpeech unseen speakers:", len(spks), "of which used 20")
    spks = sorted(rng.sample(spks, 20)); ids = []
    for s in spks:
        c = sorted(k for k in clips if k.startswith(s + "-") and 3 <= sf.info(io.BytesIO(clips[k])).duration <= 14)
        ids += rng.sample(c, 2)
    for i, k in enumerate(ids):
        x, sr = sf.read(io.BytesIO(clips[k]), dtype="float32"); assert sr == SR
        rows.append(dict(uid=k, lang="en", x=x, ref=trans[k], speaker=k.split("-")[0], src="LibriSpeech test-clean"))
    # ---- Vietnamese: FLEURS vi test, utterances/sentences not among the 12 used before; unique sentence ids (FLEURS has no speaker id)
    base = "https://huggingface.co/datasets/google/fleurs/resolve/main/data/vi_vn"
    tsv = {r[1]: r for r in csv.reader(urllib.request.urlopen(f"{base}/test.tsv").read().decode().splitlines(), delimiter="\t", quoting=csv.QUOTE_NONE)}
    used = {Path(p).name for p in (BRONZE / "fleurs/vi_vn/test").glob("*.wav")}; used_sent = {tsv[u][0] for u in used if u in tsv}
    got, seen = [], set()
    with urllib.request.urlopen(f"{base}/audio/test.tar.gz") as resp, tarfile.open(fileobj=resp, mode="r|gz") as tar:
        for m in tar:
            nm = Path(m.name).name
            if not m.isfile() or nm not in tsv or nm in used or tsv[nm][0] in used_sent or tsv[nm][0] in seen: continue
            x, sr = sf.read(io.BytesIO(tar.extractfile(m).read()), dtype="float32")
            if sr != SR or not 3 <= len(x) / SR <= 14: continue
            seen.add(tsv[nm][0]); got.append((nm, x, tsv[nm]))
            if len(got) >= 40: break
    for nm, x, r in got:
        rows.append(dict(uid="fleurs_vi_" + Path(nm).stem, lang="vi", x=x, ref=r[2], speaker="fleurs_vi_" + r[0], src="FLEURS vi_vn test", gender=r[-1]))
    # ---- corrupt
    out = []
    spk_all = {l: sorted({r["speaker"] for r in rows if r["lang"] == l}) for l in ("en", "vi")}
    for r in rows:
        ni = random.Random(f'{SEED}{r["uid"]}').randrange(len(NOISES)); nz = read_noise(ni)
        sp = "dev" if spk_all[r["lang"]].index(r["speaker"]) % 2 == 0 else "test"  # alternate over sorted speaker (en) / sentence (vi) ids => balanced halves
        for c in CONDS:
            y, p = corrupt(r["x"], c, nz, int(hashlib.md5(f'{SEED}{r["uid"]}{c}'.encode()).hexdigest()[:8], 16))
            f = ROOT / "ctrl" / r["lang"] / c / (r["uid"] + ".wav"); f.parent.mkdir(parents=True, exist_ok=True); sf.write(f, y, SR, subtype="FLOAT")
            out.append(dict(id=f'ctrl/{r["lang"]}/{c}/{r["uid"]}', set="ctrl", lang=r["lang"], condition=c, audio=str(f.resolve()), ref=r["ref"], utt=r["uid"], cluster=r["speaker"], split=sp,
                            dur_s=len(y) / SR, noise_file=NOISES[ni].name, params=p, src=r["src"]))
    (ROOT / "items_ctrl.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in out) + "\n"); print("ctrl items", len(out))


def vitw(per_cat=3, seed=SEED, tag="vitw"):
    ds = "zhifeixie/Voices-in-the-Wild-Bench"; ex = {json.loads(l)["id"] for l in open("data/silver/mega_items.jsonl")}
    prev = {(i["id"].split("/")[1], int(i["id"].split("/")[2])) for i in map(json.loads, open("data/silver/mega_items.jsonl")) if i["id"].startswith("vitw/")}  # (split, row#) used before
    splits = [json.load(urllib.request.urlopen(f"https://datasets-server.huggingface.co/splits?dataset={ds}"))["splits"]][0]
    import time
    def rows(sp, off, n=100):  # datasets-server is rate limited (HTTP 429): retry with back-off
        u = f"https://datasets-server.huggingface.co/rows?dataset={ds}&config=default&split={sp}&offset={off}&length={n}"
        for k in range(8):
            try: time.sleep(1.0); return json.load(urllib.request.urlopen(u, timeout=60))["rows"]
            except Exception as e: time.sleep(5 * (k + 1)); err = e
        raise err
    # exclusion on the UNDERLYING source: base id vitw_NNNNN of every earlier row (first 3 of each split) + any row whose reference text equals an earlier item's (covers the 8 repo examples)
    old_items = [json.loads(l) for l in open("data/silver/mega_items.jsonl")]; old_text = {i["ref"].strip() for i in old_items if i["id"].startswith("vitw")}
    old_base = {re.match(r"(vitw_\d+)", r["row"]["name"]).group(1) for s in splits for r in rows(s["split"], 0, 3)}
    if tag != "vitw":  # second batch: exclude the source ids already drawn in the first batch (and in the spike set)
        first = [json.loads(l) for l in open(ROOT / "items_vitw.jsonl")]; old_base |= {i["cluster"] for i in first}; old_text |= {i["ref"].strip() for i in first}
    rng = random.Random(seed); out = []
    for s in splits:
        sp = s["split"]; allr = []; off = 0
        while True:
            r = rows(sp, off); allr += r; off += 100
            if len(r) < 100: break
        for lang in ("en", "zh"):
            c = [r for r in allr if is_zh(r["row"]["answer"]) == (lang == "zh") and (sp, r["row_idx"]) not in prev
                 and re.match(r"(vitw_\d+)", r["row"]["name"]).group(1) not in old_base and r["row"]["answer"].strip() not in old_text]
            if sp.endswith("mixed"):  # 3 sub-categories inside *_mixed: stratify by subset name too
                by = {}
                for r in c: by.setdefault(r["row"]["subset"], []).append(r)
                pick = [x for v in by.values() for x in rng.sample(v, min(per_cat, len(v)))]
            else: pick = rng.sample(c, min(per_cat, len(c)))
            for r in pick:
                w = r["row"]; name = w["name"]; src = w["audio"][0]["src"]
                f = ROOT / tag / f"{sp}__{name}.wav"; f.parent.mkdir(parents=True, exist_ok=True)
                if not f.exists():
                    for _ in range(3):
                        try: time.sleep(0.5); b = urllib.request.urlopen(src, timeout=60).read(); break
                        except Exception as e: err = e; time.sleep(5)
                    else: print("skip", name, err); continue
                    x, sr = sf.read(io.BytesIO(b), dtype="float32", always_2d=True); x = x.mean(1)
                    if sr != SR:
                        from scipy.signal import resample_poly; from math import gcd
                        g = gcd(sr, SR); x = resample_poly(x, SR // g, sr // g).astype(np.float32)
                    sf.write(f, x, SR)
                base = re.match(r"(vitw_\d+)", name).group(1); n = sf.info(f).duration
                out.append(dict(id=f"{tag}B/{sp}/{name}", set="vitw", lang=lang, condition=sp, subset=w["subset"], audio=str(f.resolve()), ref=w["answer"], utt=name, cluster=base, split=split_of(base),
                                dur_s=n, src="HF Voices-in-the-Wild-Bench", row_idx=r["row_idx"], origin="real" if sp.startswith("real") else "syn"))
    (ROOT / f"items_{tag}.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in out) + "\n")
    from collections import Counter; print("vitw items", len(out), Counter((o["lang"], o["origin"]) for o in out))


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    ROOT.mkdir(parents=True, exist_ok=True)
    if what in ("ctrl", "all"): ctrl()
    if what in ("vitw", "all"): vitw()
    if what in ("vitw2", "all"): vitw(3, 1, "vitw2")  # second, independent batch (seed 1, disjoint source ids) to double the VitW power
    parts = [ROOT / f for f in ("items_ctrl.jsonl", "items_vitw.jsonl", "items_vitw2.jsonl") if (ROOT / f).exists()]
    (ROOT / "items.jsonl").write_text("".join(p.read_text() for p in parts)); print("items.jsonl:", sum(1 for _ in open(ROOT / "items.jsonl")))
