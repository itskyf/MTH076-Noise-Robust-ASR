"""Per-item OPD of the raw (noisy) signal y, the enhanced signal x_hat and every fused signal w*y+(1-w)*x_hat for additive-noise SRB conditions (clean s from SRB 'clean', n = y - s; see srb_check.json).
OPD is linear in the signal, so components of the fusion are w*comp(y)+(1-w)*comp(x_hat); this is VERIFIED numerically against a direct OPD of the fused signal (max relative component error reported).
Stores per item: SNR/SAR/SDR (dB) of y, x_hat, and N(w)=10log10(e_noise/e_target), A(w)=10log10(e_artif/e_target) on w in 0,0.05,..,1 (w = raw weight), plus total fused energy relative to target.
Usage: python experiments/A_se_control/opd_items.py [ENH] [NPROC]   -> data/gold/A/opd_items_ENH.jsonl , data/gold/A/opd_linearity_ENH.json"""
import json, sys, zlib
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parent))
from opd import opd  # noqa: E402

ENH = sys.argv[1] if len(sys.argv) > 1 else "MossFormerGAN_SE_16K"; NP = int(sys.argv[2]) if len(sys.argv) > 2 else 8
A = Path("data/silver/A"); WS = np.round(np.linspace(0, 1, 21), 2)
rd = lambda p: sf.read(p, dtype="float64")[0]
dbr = lambda a, b: float(10 * np.log10((a + 1e-20) / (b + 1e-20)))


def one(r):
    s = rd(A / "audio" / "clean" / f"{r['id']}.wav"); y = rd(r["raw"]); x = rd(r["enh"]); n = y - s
    oy, ox = opd(y, s, n), opd(x, s, n); out = dict(id=r["id"], cfg=r["cfg"], split=r["split"], speaker=r["speaker"])
    for k, o in (("raw", oy), ("enh", ox)):
        out[k] = dict(snr=o["snr_db"], sar=o["sar_db"], sdr=o["sdr_db"], N=dbr(o["e_noise"], o["e_target"]), A=dbr(o["e_artif"], o["e_target"]), e_target=o["e_target"], e_noise=o["e_noise"], e_artif=o["e_artif"])
    Nw, Aw, Tw = [], [], []
    for w in WS:
        t = w * oy["target"] + (1 - w) * ox["target"]; no = w * oy["noise"] + (1 - w) * ox["noise"]; ar = w * oy["artif"] + (1 - w) * ox["artif"]
        et = float(t @ t); Nw.append(dbr(float(no @ no), et)); Aw.append(dbr(float(ar @ ar), et)); Tw.append(dbr(et, float(s @ s)))
    out.update(w=WS.tolist(), N_w=Nw, A_w=Aw, target_gain_w=Tw)
    if zlib.crc32((r["id"] + r["cfg"]).encode()) % 20 == 0:  # linearity check on ~5% of items: direct OPD of the 0.5 mix vs linear combination
        o = opd(0.5 * y + 0.5 * x, s, n); rel = lambda a, b: float(np.linalg.norm(a - b) / (np.linalg.norm(b) + 1e-12))
        out["lin_err"] = max(rel(o["target"], 0.5 * oy["target"] + 0.5 * ox["target"]), rel(o["noise"], 0.5 * oy["noise"] + 0.5 * ox["noise"]), rel(o["artif"], 0.5 * oy["artif"] + 0.5 * ox["artif"]))
        out["sum_err"] = rel(oy["target"] + oy["noise"] + oy["artif"], y)
    return out


if __name__ == "__main__":
    rows = [r for r in map(json.loads, open(A / f"enh_{ENH}_manifest.jsonl")) if r["cfg"] != "clean"]
    out_p = Path(f"data/gold/A/opd_items_{ENH}.jsonl"); done = {(r["cfg"], r["id"]) for r in map(json.loads, open(out_p))} if out_p.exists() else set()
    rows = [r for r in rows if (r["cfg"], r["id"]) not in done]
    with Pool(NP) as p, open(out_p, "a") as f:
        for o in p.imap_unordered(one, rows, chunksize=2): f.write(json.dumps(o) + "\n"); f.flush()
    allr = [json.loads(l) for l in open(out_p)]; le = [r["lin_err"] for r in allr if "lin_err" in r]
    json.dump(dict(n_items=len(allr), n_linearity_checks=len(le), max_rel_err_linear_vs_direct=max(le) if le else None, max_rel_err_sum=max(r["sum_err"] for r in allr if "sum_err" in r) if le else None), open(f"data/gold/A/opd_linearity_{ENH}.json", "w"))
