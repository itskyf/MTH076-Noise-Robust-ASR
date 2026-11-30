"""SparseLibriMix (https://github.com/popcornell/SparseLibriMix, MIT) feasibility slice -> data/silver/sparselibrimix + manifest.jsonl.

Usage (cwd = repo root; needs soundfile, numpy, torch, pyloudnorm, scipy, ffmpeg; pyloudnorm/scipy are not in the pixi env, use an isolated venv):
  <pixi dev python> -m venv --system-site-packages /tmp/claude-1000/dsvenv_slmix
  /tmp/claude-1000/dsvenv_slmix/bin/python -m pip install --only-binary=:all: pyloudnorm scipy
  /tmp/claude-1000/dsvenv_slmix/bin/python spikes/prep_sparselibrimix.py [--no-wham]

What it does (this is NOT a benchmark; 2 mixtures x 4 overlap ratios, selection = first 2 mixture_name in sorted order, ratios 0/0.2/0.6/1):
 1. shallow-clones the repo (bronze/sparselibrimix/repo), keeps only the selected entries of metadata/sparse_2_<ov>/metadata.json;
 2. extracts only the needed flac + .trans.txt from data/bronze/librispeech/test-clean.tar.gz;
 3. range-requests only the WHAM tt/ noise wavs these mixtures reference from wham_noise.zip (18.2 GB, never downloaded whole), CC BY-NC 4.0;
 4. runs the *official* scripts/make_mixtures.py unmodified (16 kHz, PCM_16) -> official/sparse_2_<ov>/wav16000/{mix_clean,mix_noisy,s1,s2,noise};
 5. custom variants: official mix_clean + RIRS_NOISES point-source noise (first 30 sorted clips) at 5 and 0 dB (prep_data.add_noise convention);
 6. manifest rows (schema of data/silver/manifest.jsonl 'mix' rows + provenance/segments/measurements).
Official conventions (from make_mixtures.py): each sub-utterance (forced-alignment word span orig_start..orig_stop) is zero-meaned and loudness-normalised
(pyloudnorm BS.1770, 0.1 s blocks) to its own metadata 'lvl' LUFS, padded to its 'start', summed; no SIR parameter, no peak normalisation, soundfile
default PCM_16 (clipping would be silent). noisy = clean + noise normalised to the noise 'lvl' (WHAM channel given in metadata).
"""
import argparse, json, random, re, subprocess, sys, tarfile, io, urllib.request, zipfile
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prep_data as pd  # reuse add_noise / read / write / safe / norm_text (not modified)

BRONZE, SILVER = Path("data/bronze/sparselibrimix").resolve(), Path("data/silver/sparselibrimix").resolve()
LIBRI_TGZ = Path("data/bronze/librispeech/test-clean.tar.gz").resolve()
NOISE_DIR = Path("data/bronze/rirs_noises/RIRS_NOISES/pointsource_noises").resolve()
WHAM_URL = "https://my-bucket-a8b4b49c25c811ee9a7e8bba05fa24c7.s3.amazonaws.com/wham_noise.zip"
REPO_URL = "https://github.com/popcornell/SparseLibriMix"
OVS, N_MIX, SR = ["0", "0.2", "0.6", "1"], 2, 16000
pct = lambda ov: int(round(float(ov) * 100))


class HttpRange(io.RawIOBase):  # same trick as fetch_rirs.py
    def __init__(self, url):
        self.url, self.pos = url, 0
        self.size = int(urllib.request.urlopen(urllib.request.Request(url, method="HEAD")).headers["Content-Length"])
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.pos
    def seek(self, off, whence=0):
        self.pos = off if whence == 0 else self.pos + off if whence == 1 else self.size + off
        return self.pos
    def read(self, n=-1):
        n = self.size - self.pos if n < 0 else min(n, self.size - self.pos)
        if n <= 0: return b""
        data = urllib.request.urlopen(urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{self.pos + n - 1}"})).read()
        self.pos += len(data); return data
    def readinto(self, b):
        d = self.read(len(b)); b[:len(d)] = d; return len(d)


def frames(x, n):  # non-overlapping n-sample frames
    k = len(x) // n
    return x[:k * n].reshape(k, n)


def fdb(x, n):
    return 10 * np.log10((frames(x, n) ** 2).mean(1) + 1e-12)


def acoustics(x):
    """Objective proxies only (no ground truth). Quietest-10% noise floor is taken over frames that are not digital silence (padding is exact zeros)."""
    f = frames(x, 320)  # 20 ms
    nz = f[np.abs(f).max(1) > 0]
    db = 10 * np.log10((nz ** 2).mean(1) + 1e-12)
    psd = np.abs(np.fft.rfft(frames(x, 512) * np.hanning(512), axis=1)) ** 2
    fr, p = np.fft.rfftfreq(512, 1 / SR), 10 * np.log10(psd.mean(0) + 1e-20)
    m = (fr >= 125) & (fr <= 4000)
    return dict(dur_s=round(len(x) / SR, 3), peak=round(float(np.abs(x).max()), 4), n_clip=int((np.abs(x) >= 32767 / 32768).sum()),
                rms_dbfs=round(float(10 * np.log10((x ** 2).mean() + 1e-12)), 2), noise_floor_dbfs=round(float(np.sort(db)[:max(1, len(db) // 10)].mean()), 2),
                digital_silence_frac=round(1 - len(nz) / len(f), 3), tilt_db_per_oct=round(float(np.polyfit(np.log2(fr[m]), p[m], 1)[0]), 2))


def union_len(iv):
    iv, tot, cur = sorted(iv), 0.0, None
    for a, b in iv:
        if cur and a <= cur[1]: cur[1] = max(cur[1], b)
        else:
            tot += cur[1] - cur[0] if cur else 0; cur = [a, b]
    return tot + (cur[1] - cur[0] if cur else 0)


def prepare(args):
    repo = BRONZE / "repo"
    if not repo.exists():
        BRONZE.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", "--depth", "1", REPO_URL, str(repo)], check=True)
    commit = subprocess.run(["git", "-C", str(repo), "rev-parse", "HEAD"], capture_output=True, text=True, check=True).stdout.strip()
    sel, want = {}, set()
    for ov in OVS:
        meta = sorted(json.loads((repo / f"metadata/sparse_2_{ov}/metadata.json").read_text()), key=lambda m: m["mixture_name"])[:N_MIX]
        sel[ov] = meta
        d = BRONZE / f"selected/sparse_2_{ov}"; d.mkdir(parents=True, exist_ok=True)
        (d / "metadata.json").write_text(json.dumps(meta, indent=1))
        for m in meta:
            for s in ("s1", "s2"):
                want |= {u["file"] for u in m[s]}
    # --- LibriSpeech: only the needed flacs + their chapter .trans.txt
    lib = BRONZE / "librispeech_test-clean"
    need = want | {f.rsplit("/", 1)[0] + "/" + f.split("/")[0] + "-" + f.split("/")[1] + ".trans.txt" for f in want}
    if not all((lib / f).exists() for f in need):
        with tarfile.open(LIBRI_TGZ, "r|gz") as t:
            for m in t:
                rel = m.name.split("test-clean/", 1)[-1]
                if m.isfile() and rel in need:
                    (lib / rel).parent.mkdir(parents=True, exist_ok=True); (lib / rel).write_bytes(t.extractfile(m).read())
    # --- WHAM noise (range request of just the referenced tt/ files)
    wham = BRONZE / "wham_noise/tt"; wham_files = {m["noise"][0]["file"] for ov in OVS for m in sel[ov]}
    have_wham, wham_err = False, None
    if not args.no_wham:
        try:
            if not all((wham / f).exists() for f in wham_files):
                zf = zipfile.ZipFile(io.BufferedReader(HttpRange(WHAM_URL), 1 << 20))
                idx = {i.filename: i for i in zf.infolist()}
                wham.mkdir(parents=True, exist_ok=True)
                for f in wham_files: (wham / f).write_bytes(zf.read(idx["wham_noise/tt/" + f]))
            have_wham = True
        except Exception as e:
            wham_err = repr(e); print("WHAM fetch failed -> clean-only (known deviation: no trailing pad):", wham_err)
    return repo, commit, sel, lib, wham if have_wham else None, wham_err


def run_official(repo, lib, wham, ov):
    out = SILVER / f"official/sparse_2_{ov}/wav16000"
    if not (out / "s1").exists() or len(list((out / "s1").glob("*.wav"))) < N_MIX or (wham and not (out / "mix_noisy").exists()):
        cmd = [sys.executable, "-I", str(repo / "scripts/make_mixtures.py"), str(BRONZE / f"selected/sparse_2_{ov}/metadata.json"), str(lib), str(out), "--rate", str(SR)]
        subprocess.run(cmd + (["--noise_dir", str(wham)] if wham else []), check=True, cwd=str(BRONZE))
    return out


def sorted_segs(m, s):
    return sorted(m[s], key=lambda u: u["start"])


def build_rows(repo, commit, sel, lib, wham, wham_err):
    noise_paths = sorted(NOISE_DIR.glob("*.wav"))[:30]
    noises = [pd.read(p) for p in noise_paths]
    rows = []
    for ov in OVS:
        out = run_official(repo, lib, wham, ov)
        stats_p = repo / f"metadata/sparse_2_{ov}/stats/overlaps.json"
        stats = json.loads(stats_p.read_text()) if stats_p.exists() else {}
        for m in sel[ov]:
            name = m["mixture_name"]
            rd = lambda sub: sf.read(out / sub / f"{name}.wav", dtype="int16")
            (clean, sr), (s1, _), (s2, _) = rd("mix_clean"), rd("s1"), rd("s2")
            assert sr == SR and clean.ndim == 1
            clean, s1, s2 = (a.astype(np.float64) / 32768 for a in (clean, s1, s2))
            # ---- per-source metadata: refs from the alignment words (sub-utterances), verified against .trans.txt
            segs, refs, utts, utt_trans, ok = {}, [], [], [], True
            for s in ("s1", "s2"):
                sg = sorted_segs(m, s); segs[s] = sg
                refs.append(" ".join(" ".join(u["words"]) for u in sg).upper())
                utts.append(sorted({u["utt_id"] for u in sg}))
                tr = {}
                for u in sg:
                    spk, ch = u["utt_id"].split("-")[:2]
                    for l in (lib / spk / ch / f"{spk}-{ch}.trans.txt").read_text().splitlines():
                        k, _, t = l.partition(" "); tr[k] = pd.norm_text(t).split()
                utt_trans.append({k: " ".join(v) for k, v in tr.items() if k in utts[-1]})
                for u in sg:  # each segment must be a contiguous word run of its LibriSpeech transcript
                    full, w = tr[u["utt_id"]], u["words"]
                    ok &= any(full[i:i + len(w)] == [x.lower() for x in w] for i in range(len(full) - len(w) + 1))
            iv = {s: [(u["start"], u["stop"]) for u in segs[s]] for s in segs}
            l1, l2, lu = union_len(iv["s1"]), union_len(iv["s2"]), union_len(iv["s1"] + iv["s2"])
            ov_meta = l1 + l2 - lu
            # ---- waveform-based checks on the generated isolated sources
            nz = lambda x: np.abs(frames(x, 160)).max(1) > 0  # 10 ms support (padding is exact zeros)
            a, b = nz(s1), nz(s2); k = min(len(a), len(b)); sup = (a[:k] & b[:k]).sum() / 100
            def vad(x):  # energy VAD: frame within 30 dB of that source's 95th-percentile 10 ms level
                d = fdb(x, 160); return d > np.percentile(d[d > -100], 95) - 30
            va, vb = vad(s1), vad(s2); kk = min(len(va), len(vb)); vov = (va[:kk] & vb[:kk]).sum() / 100; vun = (va[:kk] | vb[:kk]).sum() / 100
            both = a[:k] & b[:k]; e = lambda x: (frames(x, 160)[:k][both] ** 2).sum() if both.any() else float("nan")
            sir = 10 * np.log10((s1 ** 2).sum() / (s2 ** 2).sum()); sir_ov = 10 * np.log10(e(s1) / e(s2)) if both.any() else None
            st = stats.get(name)
            base = dict(task="mix", lang="en", sources=[str(out / "s1" / f"{name}.wav"), str(out / "s2" / f"{name}.wav")],
                        speakers=[segs[s][0]["spk_id"] for s in segs], utts=utts, utt_trans=utt_trans, refs=refs, refs_norm=[pd.norm_text(r) for r in refs],
                        starts_s=[segs[s][0]["start"] for s in segs], durs_s=[round(segs[s][-1]["stop"] - segs[s][0]["start"], 3) for s in segs],
                        speech_s=[round(l1, 3), round(l2, 3)], overlap_ratio_nominal=float(ov), overlap_ratio=round(ov_meta / lu, 4), overlap_s=round(ov_meta, 3),
                        overlap_s_waveform_support=round(float(sup), 3), overlap_ratio_waveform_support=round(float(sup / max(lu, 1e-9)), 4),
                        overlap_s_vad=round(float(vov), 3), overlap_ratio_vad=round(float(vov / max(vun, 1e-9)), 4),
                        overlap_ratio_stats_json=round(st["2spk"] / st["tot"], 4) if st else None,
                        sir_db=round(float(sir), 2), sir_overlap_db=None if sir_ov is None else round(float(sir_ov), 2),
                        segments={s: [{k: u[k] for k in ("utt_id", "sub_utt_num", "start", "stop", "orig_start", "orig_stop", "lvl", "words")} for u in segs[s]] for s in segs},
                        refs_verified_vs_trans_txt=bool(ok), source="librispeech-test-clean", dataset="SparseLibriMix", dataset_repo=REPO_URL,
                        dataset_commit=commit, split="test-clean", n_speakers=2, mixture_name=name, gain=1.0)
            cname = f"overlap{pct(ov)}"
            clean_p = str(out / "mix_clean" / f"{name}.wav")
            rows.append(dict(id=f"sparselibrimix/{cname}_clean/{name}", condition=f"{cname}_clean", audio=clean_p, clean_audio=clean_p,
                             provenance="official-metadata-clean", wham_included=False, official_clean_has_trailing_pad=bool(wham), **base, **acoustics(clean)))
            if wham:
                noisy, _ = sf.read(out / "mix_noisy" / f"{name}.wav", dtype="int16"); noisy = noisy.astype(np.float64) / 32768
                nz_ = sf.read(out / "noise" / f"{name}.wav", dtype="int16")[0].astype(np.float64) / 32768
                n = m["noise"][0]
                rows.append(dict(id=f"sparselibrimix/{cname}_wham/{name}", condition=f"{cname}_wham", audio=str(out / "mix_noisy" / f"{name}.wav"), clean_audio=clean_p,
                                 provenance="official-metadata-wham", wham_included=True, noise_audio=str(out / "noise" / f"{name}.wav"), noise_file=n["file"],
                                 noise_channel=n["channel"], noise_orig_start_s=n["orig_start"], noise_lvl_lufs=n["lvl"],
                                 snr_db=round(float(10 * np.log10((clean ** 2).sum() / (nz_ ** 2).sum())), 2), **base, **acoustics(noisy)))
            # ---- custom noisy variants: same noise clip/offset for 5 and 0 dB
            x = pd.torch.tensor(clean, dtype=pd.torch.float32)
            for snr in (5, 0):
                pd.rng = random.Random(f"sparselibrimix/{ov}/{name}")  # deterministic, independent of any system output
                ni = pd.rng.randrange(len(noises)); y, p = pd.add_noise(x, noises[ni], snr)
                g, (y,) = pd.safe(y); assert g == 1.0, "peak scaling would desync from official sources"
                path = SILVER / f"custom/ov{pct(ov):03d}/{name}_rirsnoise_snr{snr}.wav"; pd.write(path, y)
                yy = sf.read(path, dtype="int16")[0].astype(np.float64) / 32768
                rows.append(dict(id=f"sparselibrimix/{cname}_rirsnoise_snr{snr}/{name}", condition=f"{cname}_rirsnoise_snr{snr}", audio=str(path), clean_audio=clean_p,
                                 provenance="custom-noisy-rirs", wham_included=False, noise_source="RIRS_NOISES/pointsource_noises", noise_file=noise_paths[ni].name,
                                 snr_db=snr, snr_ref="rms of full official clean mix (incl. padding) vs scaled noise; not speech-only", **{**base, "gain": g}, **p, **acoustics(yy)))
    return rows


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--no-wham", action="store_true"); args = ap.parse_args()
    repo, commit, sel, lib, wham, wham_err = prepare(args)
    rows = build_rows(repo, commit, sel, lib, wham, wham_err)
    if wham_err:
        for r in rows: r["wham_error"] = wham_err
    rel = lambda p: str(Path(p).relative_to(Path.cwd()))  # repo-relative paths like data/silver/manifest.jsonl
    for r in rows:
        for k in ("audio", "clean_audio", "noise_audio"):
            if k in r: r[k] = rel(r[k])
        r["sources"] = [rel(p) for p in r["sources"]]
    SILVER.mkdir(parents=True, exist_ok=True)
    (SILVER / "manifest.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n")
    print(len(rows), "rows ->", SILVER / "manifest.jsonl")


if __name__ == "__main__":
    main()
