"""Whisper large-v3 transcripts of separated streams with *signal-derived segment timestamps* -> SegLST hypotheses (for tcpWER).
Why not Whisper's own timestamp decoding: with return_timestamps=True a stream that is silent for several seconds (separator output of a non-overlapping speaker)
produced hallucinations ("Thank you for watching!") and dropped the real speech (observed on PixIT overlap0 streams: cpWER 1.0% -> 11.7%), so timestamps come from an energy VAD on
the *hypothesis stream itself*: 20 ms RMS frames, active if > (stream peak dB - 45 dB) and > -80 dBFS, gaps < 1.0 s merged, regions < 0.5 s dropped, 0.2 s padding (first setting 35 dB/0.4 s fragmented speech and truncated onsets: cpWER worse than whole-stream decoding);
each region is decoded separately (plain greedy decoding, same settings as asr.py) and its [start,end] is the segment time. The reference is never used.
Usage: python spikes/ms_asr_ts.py TAG SEP_MANIFEST -> data/gold/ms/TAG.hyp.seglst.json (speaker = stream index s0,s1,..; session_id = manifest id without leading 'mix/')"""
import json, sys
from pathlib import Path

import soundfile as sf
import torch

from asr import Asr


def regions(x, sr=16000, hop=0.02, rel_db=45.0, abs_db=-80.0, gap=1.0, min_len=0.5, pad=0.2):
    n = int(hop * sr); f = x[: len(x) // n * n].reshape(-1, n); db = 10 * torch.log10(f.pow(2).mean(1) + 1e-12)
    thr = max(float(db.max()) - rel_db, abs_db); act = (db > thr).tolist(); out, i = [], 0
    while i < len(act):
        if act[i]:
            j = i
            while j + 1 < len(act) and (act[j + 1] or any(act[j + 1: j + 1 + int(gap / hop)])): j += 1
            out.append([i * hop, (j + 1) * hop]); i = j + 1
        else: i += 1
    return [[max(0.0, a - pad), min(len(x) / sr, b + pad)] for a, b in out if b - a >= min_len]


if __name__ == "__main__":
    tag, sepm = sys.argv[1], sys.argv[2]; asr = Asr("openai/whisper-large-v3"); segs = []
    for s in map(json.loads, open(sepm)):
        sid = s["id"].removeprefix("mix/")
        for k, p in enumerate(s["streams"]):
            wav, sr = sf.read(p, dtype="float32"); x = torch.as_tensor(wav); n_before = len(segs)
            for a, b in regions(x, sr):
                seg = x[int(a * sr): int(b * sr)]
                for off in range(0, len(seg), 30 * sr):  # <=30 s pieces
                    t = asr.transcribe(seg[off: off + 30 * sr], "en")["text"]
                    if t: segs.append(dict(session_id=sid, speaker=f"s{k}", start_time=a + off / sr, end_time=min(b, a + (off + 30 * sr) / sr), words=t))
            if len(segs) == n_before: segs.append(dict(session_id=sid, speaker=f"s{k}", start_time=0.0, end_time=1.0, words=""))
    Path(f"data/gold/ms/{tag}.hyp.seglst.json").write_text(json.dumps(segs, indent=1, ensure_ascii=False)); print(len(segs), "segments ->", f"data/gold/ms/{tag}.hyp.seglst.json")
