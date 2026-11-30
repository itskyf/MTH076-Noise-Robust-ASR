"""Conf-OA (arXiv 2602.20967v2, Sec. 2) with the original utterance-level Whisper confidence, on raw vs enhanced audio.

  conf(x)  = exp(mean token logprob)  [= openai-whisper avg_logprob for one <=30 s segment; see asr.py]
  S'       = conf(y) / (conf(y) + conf(x_hat) + 1e-8)           (Eq. 3)   y = raw/noisy, x_hat = enhanced
  x_bar    = S' * y + (1 - S') * x_hat                          (Eq. 1)   no level normalisation (as in the paper)
  switch   = y if conf(y) >= conf(x_hat) else x_hat             (Eq. 6)
  oracle   = WER-OA (Eq. 2, needs the reference; diagnostic only)
Alignment is only *checked* (cross-correlation lag logged), never corrected. Usage:
  python spikes/confoa.py MODEL LANG TAG --manifest data/silver/manifest_enh_X.jsonl
"""
import json
from pathlib import Path

import soundfile as sf
import torch
import typer

from asr import Asr, edit_distance, error_rates, normalizer_for

app = typer.Typer(add_completion=False)


def lag(y, x, max_lag=1600):
    """Sample lag maximising cross-correlation of x (enhanced) vs y (raw), within +-max_lag."""
    n = len(y) + len(x)
    c = torch.fft.irfft(torch.fft.rfft(torch.as_tensor(x), n) * torch.fft.rfft(torch.as_tensor(y), n).conj(), n)
    c = torch.cat([c[-max_lag:], c[: max_lag + 1]])
    return int(c.argmax()) - max_lag


def utt_wer(ref, hyp, norm):
    r, h = norm(ref).split(), norm(hyp).split()
    return edit_distance(r, h) / max(len(r), 1)


@app.command()
def main(model: str, lang: str, tag: str, manifest: str = "data/silver/manifest_enh_MossFormerGAN_SE_16K.jsonl", cond: str = "", limit: int = 0):
    rows = [json.loads(l) for l in open(manifest)]
    rows = [r for r in rows if r["lang"] == lang and (not cond or r["condition"] in cond.split(","))]
    rows = rows[:limit] if limit else rows
    asr, norm, out = Asr(model), normalizer_for(lang), []
    for r in rows:
        y, _ = sf.read(r["raw_audio"], dtype="float32"); x, _ = sf.read(r["audio"], dtype="float32")
        assert len(y) == len(x)
        a, b = asr.transcribe(y, lang), asr.transcribe(x, lang)
        s = a["conf"] / (a["conf"] + b["conf"] + 1e-8)
        wy, wx = utt_wer(r["ref_norm"], a["text"], norm), utt_wer(r["ref_norm"], b["text"], norm)
        so = (1 / (wy + 1e-8)) / (1 / (wy + 1e-8) + 1 / (wx + 1e-8))
        fuse = lambda w: torch.as_tensor(w * y + (1 - w) * x)
        res = dict(id=r["id"], condition=r["condition"], ref=r["ref_norm"], lag=lag(y, x), rms_ratio=r["rms_ratio"], s_conf=s, s_oracle=so,
                   raw=a, enh=b, oa=asr.transcribe(fuse(s), lang), oracle_oa=asr.transcribe(fuse(so), lang))
        res["switch"] = a if a["conf"] >= b["conf"] else b
        out.append(res)
    d = Path("data/gold/confoa"); d.mkdir(parents=True, exist_ok=True)
    (d / f"{tag}.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in out) + "\n")
    metrics = {}
    for c in sorted({o["condition"] for o in out}):
        sub = [o for o in out if o["condition"] == c]
        metrics[c] = {k: round(error_rates([(o["ref"], o[k]["text"]) for o in sub], norm)["wer"], 4) for k in ("raw", "enh", "oa", "switch", "oracle_oa")}
        metrics[c]["mean_s"] = round(sum(o["s_conf"] for o in sub) / len(sub), 3)
        metrics[c]["max_abs_lag"] = max(abs(o["lag"]) for o in sub)
    (d / f"{tag}.metrics.json").write_text(json.dumps(metrics, indent=1))
    for c, m in metrics.items(): print(c, m)


if __name__ == "__main__":
    app()
