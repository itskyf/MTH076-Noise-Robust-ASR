"""Direct scaling analysis (DSA; arXiv 2201.06685 Sec. 3.1, Eq. 7: s_w = s_target + w_noise e_noise + w_artif e_artif) on the enhanced signal of the 0 dB (severity 4) items, all recognizers.
Variants of x_hat (OPD vs clean s, n = y - s): 'tn' = s_target + e_noise (artifact removed), 'ta' = s_target + e_artif (residual noise removed), 't' = s_target only; x_hat itself ('enh') is already decoded in dec_KEY.
Energy-matched variants (resolve the confound that the artifact has more energy than the residual noise): 'tnm' = s_target + e_noise rescaled to the energy of e_artif ("noise at artifact level"), 'tam' = s_target + e_artif rescaled to the energy of e_noise ("artifact at noise level").
Usage: python experiments/A_se_control/dsa.py make [NPROC]        -> data/silver/A/dsa/<cfg>/<id>_{tn,ta,t}.wav
       python experiments/A_se_control/dsa.py decode KEY          -> data/gold/A/dsa_KEY.jsonl (text, conf per variant; resumable)"""
import json, sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parent))
A = Path("data/silver/A"); ENH = "MossFormerGAN_SE_16K"; CFGS = ("gnoise.4", "env_noise.4", "env_noise_wham.4")
rd = lambda p: sf.read(p, dtype="float64")[0]


def make(r):
    from opd import opd
    d = A / "dsa" / r["cfg"]; d.mkdir(parents=True, exist_ok=True)
    if (d / f"{r['id']}_tam.wav").exists(): return
    s = rd(A / "audio" / "clean" / f"{r['id']}.wav"); y = rd(r["raw"]); o = opd(rd(r["enh"]), s, y - s)
    g = lambda a, b: float(np.sqrt((a @ a) / (b @ b)))  # scale to give b the energy of a
    for k, v in (("tn", o["target"] + o["noise"]), ("ta", o["target"] + o["artif"]), ("t", o["target"]), ("tnm", o["target"] + o["noise"] * g(o["artif"], o["noise"])), ("tam", o["target"] + o["artif"] * g(o["noise"], o["artif"]))): sf.write(d / f"{r['id']}_{k}.wav", v.astype(np.float32), 16000, subtype="FLOAT")


if __name__ == "__main__":
    rows = [r for r in map(json.loads, open(A / f"enh_{ENH}_manifest.jsonl")) if r["cfg"] in CFGS]
    if sys.argv[1] == "make":
        with Pool(int(sys.argv[2]) if len(sys.argv) > 2 else 8) as p: p.map(make, rows, chunksize=2)
    else:
        from common import *
        key = sys.argv[2]
        if key == "w2v":
            from w2v import W2V
            m = W2V("facebook/wav2vec2-large-960h"); dec = lambda ws: [dict(text=a["text"], conf=a["conf"]) for a in map(m.run, ws)]
        else:
            asr = BatchAsr({"lv3": "openai/whisper-large-v3", "small": "openai/whisper-small"}[key]); dec = lambda ws: asr.transcribe_batch(ws, "en", 8)
        V = ("tnm", "tam") if "--matched" in sys.argv else ("tn", "ta", "t"); out_p = G_DIR / (f"dsa_matched_{key}.jsonl" if "--matched" in sys.argv else f"dsa_{key}.jsonl"); done = {(r["cfg"], r["id"]) for r in map(json.loads, open(out_p))} if out_p.exists() else set()
        order = {r["id"]: i for i, r in enumerate(interleaved(sel_rows()))}; rows = sorted([r for r in rows if (r["cfg"], r["id"]) not in done and (A / "dsa" / r["cfg"] / f"{r['id']}_tam.wav").exists()], key=lambda r: (order[r["id"]], r["cfg"]))
        for c in range(0, len(rows), 4):
            it = rows[c:c + 4]; ws = [load_wav(A / "dsa" / r["cfg"] / f"{r['id']}_{k}.wav") for r in it for k in V]; d = dec(ws)
            with open(out_p, "a") as f:
                for i, r in enumerate(it): f.write(json.dumps(dict(id=r["id"], cfg=r["cfg"], split=r["split"], speaker=r["speaker"], **{k: d[len(V) * i + j] for j, k in enumerate(V)})) + "\n")
            print(c + len(it), "/", len(rows), flush=True)
