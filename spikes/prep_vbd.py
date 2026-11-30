"""VoiceBank-DEMAND test slice (noisy + clean pairs): HF JacobLinCool/VoiceBank-DEMAND-16k (cc-by-4.0) -> data/silver/vbd/.

Usage: python spikes/prep_vbd.py [--n 20]   (cwd = repo root; needs pyarrow + ffmpeg)
* Audio: downloads the single test parquet (132 MB, 824 pairs, ids pXXX_NNN) to data/bronze/vbd/, keeps every ceil(824/n)-th id of the
  sorted id list (rule is ASR-independent: ids[::41][:20] for n=20, spans both test speakers p232/p257).
* Refs: the official VoiceBank transcripts (Edinburgh DataShare 10283/2791, testset_txt.zip) are behind a bot-block (HTTP 403) so they are NOT
  used. Fallback: the HF row has no text, but VoiceBank is a VCTK subset keyed by the same speaker/utterance id, so the text is taken from the VCTK
  transcripts mirrored in HF sanchit-gandhi/vctk (only the speaker_id/text_id/text columns are range-requested). Verify against the official
  testset_txt before reporting anything final.
* Noise type / nominal SNR per utterance are not published in any source reachable here, so none is recorded as a label. Instead the SNR of each
  pair is *estimated* from the pair itself: 10log10(|clean|^2 / |noisy-clean|^2) after a +-100 sample lag search (all 824 pairs ->
  data/silver/vbd/snr_all.jsonl). It is an energy ratio over the whole clip, not the P.56 active-level SNR of the release.
Writes data/silver/vbd/{noisy,clean}/<id>.wav and data/silver/vbd/manifest.jsonl (schema of data/silver/manifest.jsonl).
"""
import argparse, io, json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pyarrow.parquet as pq
import torch

sys.path.insert(0, str(Path(__file__).parent))
from prep_data import SILVER, BRONZE, read, write, norm_text  # noqa: E402

REPO = "JacobLinCool/VoiceBank-DEMAND-16k"
URL = f"https://huggingface.co/datasets/{REPO}/resolve/main/data/test-00000-of-00001.parquet"
VCTK = "sanchit-gandhi/vctk"


class Ranged(io.RawIOBase):
    """Read-only seekable HTTP file (Range requests) so pyarrow fetches just the footer + wanted column chunks."""
    def __init__(self, url):
        self.u = urllib.request.urlopen(urllib.request.Request(url, method="HEAD")).geturl()
        self.n, self.p = int(urllib.request.urlopen(urllib.request.Request(self.u, method="HEAD")).headers["Content-Length"]), 0
    readable = seekable = lambda self: True
    tell = lambda self: self.p
    def seek(self, o, w=0): self.p = (o, self.p + o, self.n + o)[w]; return self.p
    def readinto(self, b):
        n = min(len(b), self.n - self.p)
        if n <= 0: return 0
        d = urllib.request.urlopen(urllib.request.Request(self.u, headers={"Range": f"bytes={self.p}-{self.p + n - 1}"})).read()
        b[:len(d)] = d; self.p += len(d); return len(d)


def vctk_text(speakers):
    cache = BRONZE / "vbd/vctk_text.json"
    if cache.exists(): return json.loads(cache.read_text())
    api = json.load(urllib.request.urlopen(f"https://huggingface.co/api/datasets/{VCTK}"))
    shards = sorted(s["rfilename"] for s in api["siblings"] if s["rfilename"].endswith(".parquet"))
    def one(s):
        t = pq.ParquetFile(Ranged(f"https://huggingface.co/datasets/{VCTK}/resolve/main/{s}")).read(columns=["speaker_id", "text_id", "text"])
        return [(f"{r['speaker_id']}_{r['text_id']}", r["text"]) for r in t.to_pylist() if r["speaker_id"] in speakers]
    with ThreadPoolExecutor(8) as ex: pairs = [kv for part in ex.map(one, shards) for kv in part]
    out = {}
    for k, v in pairs: assert out.setdefault(k, v) == v, f"conflicting VCTK text for {k}"  # mic1/mic2 duplicates must agree
    cache.parent.mkdir(parents=True, exist_ok=True); cache.write_text(json.dumps(out, ensure_ascii=False))
    return out


def pair_snr(clean, noisy, maxlag=100):
    """Estimated SNR (dB) of noisy vs clean: best lag in +-maxlag samples and best scalar gain (least squares), noise = noisy - g*clean."""
    n = min(len(clean), len(noisy)); best = None
    for lag in range(-maxlag, maxlag + 1, 1):
        c, y = (clean[:n - lag], noisy[lag:n]) if lag >= 0 else (clean[-lag:n], noisy[:n + lag])
        g = (c @ y) / (c @ c).clamp_min(1e-12); e = ((y - g * c) ** 2).sum()
        if best is None or e < best[0]: best = (e, lag, g, (c * g).pow(2).sum())
    return dict(snr_est_db=round((10 * torch.log10(best[3] / best[0].clamp_min(1e-12))).item(), 2), lag=best[1], gain=round(best[2].item(), 4), len_diff=len(clean) - len(noisy))


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--n", type=int, default=20); a = ap.parse_args()
    raw = BRONZE / "vbd/test-00000-of-00001.parquet"
    if not raw.exists():
        raw.parent.mkdir(parents=True, exist_ok=True); urllib.request.urlretrieve(URL, raw)
    rows = pq.read_table(raw).to_pylist(); ids = [r["id"] for r in rows]
    assert ids == sorted(ids) and len(set(ids)) == len(ids)
    (SILVER / "vbd").mkdir(parents=True, exist_ok=True)
    snr = {}
    with ThreadPoolExecutor(8) as ex:  # the SNR estimate for all pairs is evidence for the nominal-SNR claim; it never drives selection
        for r, s in zip(rows, ex.map(lambda r: pair_snr(read(r["clean"]["bytes"]), read(r["noisy"]["bytes"])), rows)): snr[r["id"]] = s
    (SILVER / "vbd/snr_all.jsonl").write_text("".join(json.dumps(dict(id=k, **v)) + "\n" for k, v in snr.items()))
    step = -(-len(ids) // a.n)
    sel = ids[::step][:a.n]
    txt = vctk_text({i.split("_")[0] for i in sel})
    by_id, man = {r["id"]: r for r in rows}, []
    for i in sel:
        r = by_id[i]; nw, cw = SILVER / "vbd/noisy" / f"{i}.wav", SILVER / "vbd/clean" / f"{i}.wav"
        x, y = read(r["noisy"]["bytes"]), read(r["clean"]["bytes"]); write(nw, x); write(cw, y)
        man.append(dict(id=f"vbd/{i}", task="single", lang="en", condition="vbd_noisy", audio=str(nw), ref=txt[i], ref_norm=norm_text(txt[i]),
                        clean_audio=str(cw), source=f"hf:{REPO}", source_url=URL, split="test", license="cc-by-4.0", speaker=i.split("_")[0],
                        ref_source=f"hf:{VCTK} (VCTK text, same speaker/utt id; official testset_txt.zip unreachable: HTTP 403 bot block)",
                        selection=f"sorted test ids[::{step}][:{a.n}] (no ASR)", dur_s=round(len(x) / 16000, 3), snr_label=None, noise_label=None, **snr[i]))
    (SILVER / "vbd/manifest.jsonl").write_text("\n".join(json.dumps(m, ensure_ascii=False) for m in man) + "\n")
    t = torch.tensor([s["snr_est_db"] for s in snr.values()])
    print("all-824 est. SNR histogram (bins of 2.5 dB):", {round(b.item(), 1): int(c) for b, c in zip(*torch.unique((t / 2.5).round() * 2.5, return_counts=True))})
    print("lags used:", sorted({s["lag"] for s in snr.values()}), "len_diff:", sorted({s["len_diff"] for s in snr.values()}))
    print(len(man), "pairs ->", SILVER / "vbd/manifest.jsonl")


if __name__ == "__main__":
    main()
