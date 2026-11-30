"""AMI meeting excerpts (distant mic Array1-01) + word-level speaker-attributed references, fetched by HTTP Range only.

Usage (cwd = repo root):  python spikes/prep_ami.py [--meeting ES2004a] [--len 45] [--hop 5]
Needs torch only (stats); everything else is stdlib. Re-runs reuse data/bronze/ami/ caches.

Meeting rule (deterministic): first of sorted(meetings in BOTH the AMI "scenario-only" unseen/eval set SC and the
BUT AMI-diarization-setup lists/test.meetings.txt) -> ES2004a.
  SC  = ES2004, ES2014, IS1009, TS3003, TS3007   https://groups.inf.ed.ac.uk/ami/corpus/datasets.shtml
  BUT = IS1009abcd ES2004abcd TS3003abcd EN2002abcd   https://github.com/BUTSpeechFIT/AMI-diarization-setup (lists/test.meetings.txt)
Audio : https://groups.inf.ed.ac.uk/ami/AMICorpusMirror/amicorpus/<M>/audio/<M>.Array1-01.wav (Range; PCM16 16 kHz mono as read from
        the WAV header; no resampling, no gain). Array1-01 = channel 1 of microphone array 1 (not Mix-Headset).
Labels: ami_public_manual_1.6.2.zip (words/<M>.<A-D>.words.xml read via Range into the zip central directory).
  Timestamps are word-level (forced alignment; AMI manual annotation), not hand-placed per word.
Reference rule: <w> tokens with punc!="true" are kept (incl. trunc="true" fragments, backchannels hmm/uh-huh, disfluent words);
  dropped: punctuation <w punc="true">, <vocalsound> (laugh, cough, ...), and any other element (gap, disfmarker, comment, ...).
  Excluded vocalsounds are recorded in the manifest (nonlex). A word belongs to an excerpt if its midpoint lies in [start,end).
Speech activity = lexical words only; consecutive words of one speaker with gap <= PAUSE s form one segment (SegLST/RTTM line).
  overlap_ratio = time with >=2 speakers active / time with >=1 speaker active (segments clipped to the excerpt). No collar.
Excerpt selection (annotation statistics only, never ASR): sliding windows (len, hop) with speech_ratio >= 0.6, scored on the nominal grid;
  after selection each edge is snapped (<= 5 s) to the nearest instant >= 0.1 s from any word/vocalsound so no word is cut (n_edge_words logged); 'dense' = max overlap
  among 4-speaker windows; 'single' = min overlap among windows not overlapping dense (ties: fewer speakers, earlier);
  'moderate' = overlap closest to mean(single, dense) among windows not overlapping the others. Ties -> earliest.
overlap_ratio_unmerged uses un-merged word intervals (pause 0). Ids use centiseconds (ES2004a_<start*100>_<end*100>).
Acoustic numbers are objective proxies only (not SNR, no noise-type labels); see 'proxies' in the manifest.
"""
import argparse, io, json, math, re, time, urllib.request, wave, zipfile
from pathlib import Path

import torch

SR, PAUSE, MIN_SPEECH = 16000, 0.5, 0.6
BASE = "https://groups.inf.ed.ac.uk/ami"
ZIP_URL = f"{BASE}/AMICorpusAnnotations/ami_public_manual_1.6.2.zip"
SC_SCENARIO = {"ES2004", "ES2014", "IS1009", "TS3003", "TS3007"}
BUT_TEST = [f"{s}{l}" for s in ("IS1009", "ES2004", "TS3003", "EN2002") for l in "abcd"]
BRONZE, SILVER = Path("data/bronze/ami"), Path("data/silver/ami")


def http(url, rng=None, method="GET", tries=8):
    h = {"Range": f"bytes={rng[0]}-{rng[1] - 1}"} if rng else {}
    for t in range(tries):  # the mirror drops TLS handshakes/403s intermittently
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=h, method=method), timeout=90) as r:
                return r.headers, (b"" if method == "HEAD" else r.read())
        except Exception as e:
            print("  retry", t, url.rsplit("/", 1)[-1], e, flush=True)
            time.sleep(2 * (t + 1))
    raise RuntimeError(f"giving up on {url}")


class RangeFile(io.RawIOBase):
    """Seekable file over HTTP Range so zipfile reads only the central directory + wanted members."""
    def __init__(self, url, size): self.url, self.n, self.pos, self.bytes = url, size, 0, 0
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.pos
    def seek(self, o, w=0): self.pos = o if w == 0 else self.pos + o if w == 1 else self.n + o; return self.pos
    def readinto(self, b):
        k = min(len(b), self.n - self.pos)
        if k <= 0: return 0
        d = http(self.url, (self.pos, self.pos + k))[1]
        b[:len(d)] = d; self.pos += len(d); self.bytes += len(d); return len(d)


def norm_text(s):  # same as prep_data.norm_text
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s']", " ", s.lower().replace("-", " "))).strip()


def fetch_annotations(m):
    """-> (zip bytes read, {member: bytes}); members cached under data/bronze/ami/annot/."""
    want = [f"words/{m}.{a}.words.xml" for a in "ABCD"] + [f"segments/{m}.{a}.segments.xml" for a in "ABCD"] + \
           ["corpusResources/meetings.xml", "00README_MANUAL.txt"]
    d = BRONZE / "annot"; d.mkdir(parents=True, exist_ok=True)
    got, miss = {}, []
    for w in want:
        p = d / w.replace("/", "__")
        (got.__setitem__(w, p.read_bytes()) if p.exists() else miss.append(w))
    nbytes = 0
    if miss:
        size = int(http(ZIP_URL, method="HEAD")[0]["Content-Length"])
        rf = RangeFile(ZIP_URL, size)
        with zipfile.ZipFile(io.BufferedReader(rf, 1 << 16)) as z:
            names = set(z.namelist())
            for w in miss:
                if w in names:
                    got[w] = z.read(w); (d / w.replace("/", "__")).write_bytes(got[w])
                else: print("  not in zip:", w)
        nbytes = rf.bytes
    return nbytes, got


def parse_words(xml, spk):
    import xml.etree.ElementTree as ET
    lex, nonlex, other = [], [], {}
    for e in ET.fromstring(xml):
        t, a = e.tag.split("}")[-1], e.attrib
        if "starttime" not in a: other[t] = other.get(t, 0) + 1; continue
        s, en = float(a["starttime"]), float(a["endtime"])
        if t == "w" and a.get("punc") != "true":
            lex.append(dict(w=(e.text or "").strip(), start=s, end=en, trunc=a.get("trunc") == "true", spk=spk))
        elif t == "vocalsound": nonlex.append(dict(type=a.get("type"), start=s, end=en, spk=spk))
        elif t != "w": other[t] = other.get(t, 0) + 1
    return lex, nonlex, other


def segments(words, lo, hi, pause=PAUSE):
    """per-speaker runs of words (gap<=pause) -> [(spk,start,end,[words])] clipped to [lo,hi]."""
    out = []
    for spk in sorted({w["spk"] for w in words}):
        cur = None
        for w in sorted((w for w in words if w["spk"] == spk), key=lambda w: w["start"]):
            if cur and w["start"] - cur[2] <= pause: cur[2] = max(cur[2], w["end"]); cur[3].append(w)
            else:
                if cur: out.append(tuple(cur))
                cur = [spk, w["start"], w["end"], [w]]
        if cur: out.append(tuple(cur))
    return [(s, max(a, lo), min(b, hi), ws) for s, a, b, ws in out if b > lo and a < hi]


def activity(segs):
    """-> (speech_s, overlap_s) by sweeping segment edges."""
    ev = sorted([(a, 1) for _, a, _, _ in segs] + [(b, -1) for _, _, b, _ in segs])
    n, t0, sp, ov = 0, 0.0, 0.0, 0.0
    for t, d in ev:
        if n >= 1: sp += t - t0
        if n >= 2: ov += t - t0
        n, t0 = n + d, t
    return sp, ov


def window_stats(words, lo, hi):
    inw = [w for w in words if lo <= (w["start"] + w["end"]) / 2 < hi]
    segs = segments(inw, lo, hi)
    sp, ov = activity(segs)
    return dict(start=lo, end=hi, n_words=len(inw), n_speakers=len({w["spk"] for w in inw}), speech_ratio=sp / (hi - lo),
                overlap_ratio=ov / sp if sp else 0.0, overlap_s=ov, speech_s=sp), inw, segs


def select(stats, L):
    clash = lambda a, b: a["start"] < b["start"] + L and b["start"] < a["start"] + L
    c = [s for s in stats if s["speech_ratio"] >= MIN_SPEECH]
    dense = max((s for s in c if s["n_speakers"] == 4), key=lambda s: (s["overlap_ratio"], -s["start"]))
    single = min((s for s in c if not clash(s, dense)), key=lambda s: (s["overlap_ratio"], s["n_speakers"], s["start"]))
    tgt = (single["overlap_ratio"] + dense["overlap_ratio"]) / 2
    mod = min((s for s in c if not clash(s, dense) and not clash(s, single)), key=lambda s: (abs(s["overlap_ratio"] - tgt), s["start"]))
    return [("single", single), ("moderate", mod), ("dense", dense)]


def snap(t, busy, dur, margin=0.1, step=0.05, reach=5.0):
    """nearest instant to t (within reach s) that is >= margin away from every lexical word/vocalsound; else t."""
    for k in range(int(reach / step) + 1):
        for c in sorted({t - k * step, t + k * step}, key=lambda c: abs(c - t)):
            if 0 <= c <= dur and not any(s < c + margin and e > c - margin for s, e in busy): return round(c, 2)
    return t


def db(x): return 20 * math.log10(max(float(x), 1e-9))


def proxies(x, rel_words, rel_nl):
    """x float tensor in [-1,1]; rel_words = lexical words with times relative to the excerpt. All dBFS; NOT SNR."""
    fl, hp = 400, 160
    fr = x.unfold(0, fl, hp)
    lev = 20 * torch.log10(fr.pow(2).mean(1).sqrt().clamp_min(1e-9))
    q = lev.sort().values
    low10 = q[: max(1, len(q) // 10)].mean().item()
    P = torch.stft(x, 512, 256, window=torch.hann_window(512), return_complex=True).abs().pow(2).mean(1)
    f = torch.arange(len(P)) * SR / 512; k = (f >= 100) & (f <= 4000)
    lx, ly = torch.log2(f[k]), 10 * torch.log10(P[k].clamp_min(1e-20)); lx_ = lx - lx.mean()
    tilt = ((lx_ * (ly - ly.mean())).sum() / (lx_ ** 2).sum()).item()  # dB/octave, 100-4000 Hz
    ctr = (torch.arange(len(lev)) * hp + fl / 2) / SR
    act = torch.zeros(len(lev), dtype=torch.bool); near = torch.zeros(len(lev), dtype=torch.bool)
    for w in rel_words: act |= (ctr >= w["start"]) & (ctr <= w["end"])
    for w in rel_words + rel_nl: near |= (ctr >= w["start"] - 0.25) & (ctr <= w["end"] + 0.25)  # vocalsounds (laughter...) are not 'non-speech'
    nons, sp = lev[~near], lev[act]
    return dict(duration_s=len(x) / SR, peak_dbfs=db(x.abs().max()), rms_dbfs=db(x.pow(2).mean().sqrt()),
                clipped_samples=int((x.abs() >= 0.999).sum()), dc_offset=x.mean().item(),
                noise_floor_q10_dbfs=low10, frame_p95_minus_q10_db=(q[int(.95 * (len(q) - 1))] - q[: max(1, len(q) // 10)].mean()).item(),
                spectral_tilt_db_per_oct_100_4k=tilt,
                n_nonspeech_frames=int(len(nons)), nonspeech_median_dbfs=nons.median().item() if len(nons) >= 50 else None,
                speech_median_dbfs=sp.median().item() if len(sp) else None,
                speech_minus_nonspeech_db=(sp.median() - nons.median()).item() if len(nons) >= 50 and len(sp) else None)


def wav_header(h):
    """parse RIFF header -> (channels, rate, bits, data_offset, data_bytes)."""
    assert h[:4] == b"RIFF" and h[8:12] == b"WAVE"
    p, fmt = 12, None
    while p + 8 <= len(h):
        cid, sz = h[p:p + 4], int.from_bytes(h[p + 4:p + 8], "little")
        if cid == b"fmt ": fmt = (int.from_bytes(h[p + 10:p + 12], "little"), int.from_bytes(h[p + 12:p + 16], "little"), int.from_bytes(h[p + 22:p + 24], "little"), int.from_bytes(h[p + 8:p + 10], "little"))
        if cid == b"data": return fmt[0], fmt[1], fmt[2], p + 8, sz, fmt[3]
        p += 8 + sz + (sz & 1)
    raise ValueError("no data chunk in first bytes")


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--meeting"); ap.add_argument("--len", type=float, default=45.0); ap.add_argument("--hop", type=float, default=5.0)
    a = ap.parse_args(); L = a.len
    m = a.meeting or sorted(x for x in BUT_TEST if x[:6] in SC_SCENARIO)[0]
    BRONZE.mkdir(parents=True, exist_ok=True); SILVER.mkdir(parents=True, exist_ok=True)
    nb, got = fetch_annotations(m); print(m, "annotation bytes fetched this run:", nb)
    words, nonlex, other = [], [], {}
    for sp in "ABCD":
        lex, nl, ot = parse_words(got[f"words/{m}.{sp}.words.xml"], sp)
        words += lex; nonlex += nl
        for k, v in ot.items(): other[k] = other.get(k, 0) + v
    print(len(words), "lexical words;", len(nonlex), "vocalsounds;", other)
    meet = None
    if "corpusResources/meetings.xml" in got:
        import xml.etree.ElementTree as ET
        for e in ET.fromstring(got["corpusResources/meetings.xml"]).iter():
            if e.tag.endswith("meeting") and e.get("observation") == m: meet = [{k.split("}")[-1]: v for k, v in c.attrib.items()} for c in e if c.tag.endswith("speaker")]

    # ---- audio header (Range), duration check
    wurl = f"{BASE}/AMICorpusMirror/amicorpus/{m}/audio/{m}.Array1-01.wav"
    hd, h = http(wurl, (0, 4096))
    ch, rate, bits, off, dsz, fmtcode = wav_header(h)
    total = int(hd["Content-Range"].split("/")[1])
    print(f"wav: fmt={fmtcode} ch={ch} rate={rate} bits={bits} data_offset={off} data_bytes={dsz} total={total} dur={dsz / (rate * ch * bits // 8):.1f}s")
    assert (fmtcode, ch, rate, bits) == (1, 1, SR, 16), "expected PCM16 16 kHz mono"
    dur = dsz / (SR * 2)

    # ---- window statistics (annotation only) and selection
    stats, t = [], 0.0
    while t + L <= dur:
        stats.append(window_stats(words, t, t + L)[0]); t += a.hop
    picks = select(stats, L)
    (SILVER / f"selection_stats_{m}.json").write_text(json.dumps(dict(meeting=m, len=L, hop=a.hop, min_speech_ratio=MIN_SPEECH, pause=PAUSE, windows=stats, chosen={k: v["start"] for k, v in picks}), indent=1))

    man = []
    busy = [(w["start"], w["end"]) for w in words] + [(n["start"], n["end"]) for n in nonlex]
    snapped = {}
    for cat, s in picks:
        lo, hi = snap(float(s["start"]), busy, dur), snap(float(s["end"]), busy, dur)  # cut where no word/vocalsound is active
        snapped[cat] = (lo, hi); assert 30 <= hi - lo <= 60
        s, inw, segs = window_stats(words, lo, hi)  # stats recomputed on the snapped window
        eid = f"{m}_{round(lo * 100):06d}_{round(hi * 100):06d}"  # centiseconds
        n_edge = sum(w["start"] < lo < w["end"] or w["start"] < hi < w["end"] for w in words)
        inw.sort(key=lambda w: (w["start"], w["spk"]))
        b0 = off + int(round(lo * SR)) * 2; b1 = b0 + int(round((hi - lo) * SR)) * 2
        cache = BRONZE / f"{m}.Array1-01.bytes{b0}-{b1}.s16le"
        raw = cache.read_bytes() if cache.exists() else http(wurl, (b0, b1))[1]; assert len(raw) == b1 - b0
        cache.write_bytes(raw)
        with wave.open(str(SILVER / f"{eid}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(raw)
        x = torch.frombuffer(bytearray(raw), dtype=torch.int16).float() / 32768
        rel = lambda w: dict(w=w["w"], start=round(w["start"] - lo, 3), end=round(w["end"] - lo, 3), trunc=w["trunc"])
        per = {sp: [rel(w) for w in inw if w["spk"] == sp] for sp in sorted({w["spk"] for w in inw})}
        seglst = [dict(speaker=sp, start_time=round(a_ - lo, 3), end_time=round(b_ - lo, 3), words=" ".join(w["w"] for w in ws), session_id=eid) for sp, a_, b_, ws in sorted(segs, key=lambda z: z[1])]
        (SILVER / f"{eid}.seglst.json").write_text(json.dumps(seglst, indent=1))
        (SILVER / f"{eid}.rttm").write_text("".join(f"SPEAKER {eid} 1 {x_['start_time']:.3f} {x_['end_time'] - x_['start_time']:.3f} <NA> <NA> {x_['speaker']} <NA> <NA>\n" for x_ in seglst))
        assert sum(len(x_["words"].split()) for x_ in seglst) == len(inw) == sum(len(v) for v in per.values()), "seglst/ref word count mismatch"
        nl = [dict(type=n["type"], spk=n["spk"], start=round(n["start"] - lo, 3), end=round(n["end"] - lo, 3)) for n in nonlex if lo <= (n["start"] + n["end"]) / 2 < hi]
        ref = " ".join(w["w"] for w in inw)
        rel_all = [dict(start=w["start"] - lo, end=w["end"] - lo) for w in inw]
        ovw = activity(segments(inw, lo, hi, pause=0.0))
        man.append(dict(id=eid, task="ami_excerpt", lang="en", condition=f"ami_array1-01_{cat}", audio=str(SILVER / f"{eid}.wav"),
                        ref=ref, ref_norm=norm_text(ref), speakers=list(per), refs=[" ".join(w["w"] for w in v) for v in per.values()],
                        refs_norm=[norm_text(" ".join(w["w"] for w in v)) for v in per.values()],
                        source=wurl, annotations=ZIP_URL, split="scenario-only SC (unseen/eval) = BUT test", meeting=m, category=cat, start_s=lo, end_s=hi,
                        n_speakers=s["n_speakers"], overlap_ratio=round(s["overlap_ratio"], 4), overlap_s=round(s["overlap_s"], 3), overlap_ratio_unmerged=round(ovw[1] / ovw[0], 4), n_edge_words=n_edge, nominal_start_s=float(dict(picks)[cat]["start"]), speech_ratio=round(s["speech_ratio"], 4),
                        n_words=len(inw), words_by_speaker=per, seglst=str(SILVER / f"{eid}.seglst.json"), rttm=str(SILVER / f"{eid}.rttm"),
                        nonlex=nl, n_trunc_words=sum(w["trunc"] for w in inw), channel="Array1-01 (mic 1 of 8-mic array 1), original 16 kHz PCM16, no gain/resample",
                        speaker_map=meet, ref_note="ref = all speakers' lexical words merged by start time (NOT an attributed reference; use refs/seglst for cpWER/tcpWER)",
                        timing="AMI word times from forced alignment; relative to excerpt start; word kept if midpoint in [start,end)",
                        proxies=proxies(x, rel_all, [dict(start=n["start"], end=n["end"]) for n in nl])))
        print(eid, cat, {k: s[k] for k in ("n_speakers", "overlap_ratio", "speech_ratio", "n_words")}, "nonlex:", len(nl))
    (SILVER / f"selection_stats_{m}.json").write_text(json.dumps(dict(meeting=m, len=L, hop=a.hop, min_speech_ratio=MIN_SPEECH, pause=PAUSE, windows=stats, chosen={k: v["start"] for k, v in picks}, snapped=snapped), indent=1))
    (SILVER / "manifest.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in man) + "\n")
    print("wrote", SILVER / "manifest.jsonl")


if __name__ == "__main__":
    main()
