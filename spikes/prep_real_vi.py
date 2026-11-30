"""Real-world Vietnamese noisy-speech spike slice: HF g-group-ai-lab/vi-asr-tech-test (508 utts, test, CC BY-NC 4.0).

Usage: python spikes/prep_real_vi.py [--n-noisy 15] [--n-clean 5]   (cwd = repo root; needs pyarrow + ffmpeg)
Downloads the single 10 MB parquet to data/bronze/real_vi/, decodes every MP3 -> 16 kHz mono, computes ASR-free objective
proxies for ALL utterances (data/silver/real_vi/proxies.jsonl), then selects by a deterministic rule that never looks at any ASR output:
  eligible = duration >= 2.0 s (shorter clips rarely contain a pause, so the "quietest 10% frames" are speech)
  proxy_snr_db = P90 frame level - mean level of the quietest 10% frames (25 ms / 10 ms frames, dB re full scale)
  noisy = the n lowest proxy_snr_db (ties -> id), real_noisy; clean = the n highest among clips with noise_floor_db > -90
  (~10% of clips have exact digital silence = gated/trimmed audio, whose floor is unmeasurable), real_clean_proxy.
The proxy is NOT an SNR: it is a level-invariant speech-to-floor dynamic range and is confounded by background music/loud
non-speech, pauses, codec (MP3) noise and gain/AGC. No official noise labels exist in the dataset card.
Writes wavs to data/silver/real_vi/ and data/silver/real_vi/manifest.jsonl (schema of data/silver/manifest.jsonl).
"""
import argparse, json, subprocess, sys, unicodedata, urllib.request
from collections import Counter
from pathlib import Path

import pyarrow.parquet as pq
import torch

sys.path.insert(0, str(Path(__file__).parent))
from prep_data import SR, SILVER, BRONZE, read, write, norm_text  # noqa: E402 (reuse the repo's ffmpeg io + text norm)

REPO = "g-group-ai-lab/vi-asr-tech-test"
URL = f"https://huggingface.co/datasets/{REPO}/resolve/main/data/test-00000-of-00001.parquet"


def proxies(x):
    """Objective, ASR-free descriptors of one 16 kHz mono waveform."""
    db = lambda v: 20 * torch.log10(torch.as_tensor(v).clamp_min(1e-5))
    fr = x.unfold(0, 400, 160)  # 25 ms frames, 10 ms hop
    lvl = db(fr.pow(2).mean(1).sqrt())
    s, k = lvl.sort(), max(1, len(lvl) // 10)
    floor, p90 = s.values[:k].mean().item(), lvl.quantile(0.9).item()
    quiet = fr[s.indices[:k]] * torch.hann_window(400)
    ps = torch.fft.rfft(fr * torch.hann_window(400)).abs().pow(2).mean(0)  # long-term spectrum
    f = torch.fft.rfftfreq(400, 1 / SR)
    band = lambda a, b: ps[(f >= a) & (f < b)].sum().clamp_min(1e-12)
    qs = torch.fft.rfft(quiet).abs().pow(2).mean(0) + 1e-12
    cum = ps.cumsum(0) / ps.sum()
    return dict(dur_s=len(x) / SR, peak_db=db(x.abs().max()).item(), rms_db=db(x.pow(2).mean().sqrt()).item(),
                noise_floor_db=floor, p90_db=p90, proxy_snr_db=p90 - floor,
                tilt_db=(10 * torch.log10(band(4000, 8000) / band(100, 1000))).item(),  # HF/LF energy ratio of the whole clip
                floor_flatness=(qs.log().mean().exp() / qs.mean()).item(),  # ~1 noise-like, ~0 tonal/near-digital-silence
                rolloff95_hz=f[(cum >= 0.95).nonzero()[0, 0]].item(),  # ~bandwidth; low = lowpassed/codec
                clip_frac=(x.abs() > 0.99).float().mean().item())


def text_stats(texts):
    c = Counter("".join(texts))
    return dict(n=len(texts), non_nfc=sum(unicodedata.normalize("NFC", t) != t for t in texts), has_upper=sum(t != t.lower() for t in texts),
                has_digit=sum(any(ch.isdigit() for ch in t) for t in texts), has_punct=sum(any(unicodedata.category(ch).startswith("P") for ch in t) for t in texts),
                has_ascii_loan=sum(any(w.isascii() and w.isalpha() for w in t.split()) for t in texts),
                non_letter_chars="".join(sorted(ch for ch in c if not (ch == " " or ch.isalpha()))))


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--n-noisy", type=int, default=15); ap.add_argument("--n-clean", type=int, default=5)
    a = ap.parse_args()
    raw = BRONZE / "real_vi" / "test-00000-of-00001.parquet"
    if not raw.exists():
        raw.parent.mkdir(parents=True, exist_ok=True)
        urllib.request.urlretrieve(URL, raw)  # public, no token needed
    rows = sorted(pq.read_table(raw).to_pylist(), key=lambda r: r["id"])
    allp = []
    for r in rows:
        x = read(r["audio"]["bytes"])
        allp.append(dict(id=r["id"], text=r["text"], card_duration=r["duration"], **proxies(x)))
    (SILVER / "real_vi").mkdir(parents=True, exist_ok=True)
    (SILVER / "real_vi/proxies.jsonl").write_text("\n".join(json.dumps(p, ensure_ascii=False) for p in allp) + "\n")
    elig = sorted((p for p in allp if p["dur_s"] >= 2.0), key=lambda p: (p["proxy_snr_db"], p["id"]))
    picks = [("real_noisy", p) for p in elig[:a.n_noisy]] + [("real_clean_proxy", p) for p in [p for p in elig[::-1] if p["noise_floor_db"] > -90][:a.n_clean]]
    by_id = {r["id"]: r for r in rows}
    man = []
    for cond, p in picks:
        path = SILVER / "real_vi" / f"{p['id']}.wav"
        write(path, read(by_id[p["id"]]["audio"]["bytes"]))
        man.append(dict(id=f"real_vi/{p['id']}", task="single", lang="vi", condition=cond, audio=str(path), ref=p["text"], ref_norm=norm_text(p["text"]),
                        source=f"hf:{REPO}", source_url=URL, split="test", license="cc-by-nc-4.0", orig_audio="mp3 16k mono (embedded in parquet)",
                        selection=f"{a.n_noisy} lowest / {a.n_clean} highest proxy_snr_db among dur>=2s, clean needs floor>-90dB (no ASR)", digital_silence=p["noise_floor_db"] <= -90,
                        **{k: round(v, 3) for k, v in p.items() if k not in ("id", "text")}))
    for w in (SILVER / "real_vi").glob("*.wav"):  # drop wavs of an earlier selection
        if f"real_vi/{w.stem}" not in {m["id"] for m in man}: w.unlink()
    (SILVER / "real_vi/manifest.jsonl").write_text("\n".join(json.dumps(m, ensure_ascii=False) for m in man) + "\n")
    t = torch.tensor([p["proxy_snr_db"] for p in allp])
    print("all-508 proxy_snr_db quantiles 0/10/50/90/100:", [round(t.quantile(q).item(), 1) for q in (0, .1, .5, .9, 1)])
    print("text stats:", text_stats([p["text"] for p in allp]))
    print(Counter(m["condition"] for m in man), "manifest ->", SILVER / "real_vi/manifest.jsonl")


if __name__ == "__main__":
    main()
