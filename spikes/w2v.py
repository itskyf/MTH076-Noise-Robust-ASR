"""Wav2Vec2-CTC (HF, fp32, greedy) utilities for (i) decoupled/clean-trained-ASR comparisons on cached raw/enhanced audio, (ii) frame-level observation addition
(arXiv 2602.20967 Sec. 2.3) and the paper's Wav2Vec2 utterance-level confidence (Eq. 5).
  confidence per frame = NeMo 'entropy_tsallis_exp' (alpha q=0.33, vocab size v): c = (exp((1-sum p^q)/(1-q)) - m) / (1 - m),  m = exp((1 - v^(1-q))/(1-q))
  token confidence   = min of frame confidences over the greedy-CTC span (run of identical non-blank argmax frames)       (paper Sec. 2.1)
  utterance conf     = exp(mean_n log C_n) over tokens                                                                  (paper Eq. 5)
  utterance OA       : S' = c(y)/(c(y)+c(x_hat)+1e-8);  frame OA: S'_t = c_t(y)/(c_t(y)+c_t(x_hat)+1e-8) per 20 ms encoder frame (320 samples), expanded to samples
Usage: python spikes/w2v.py MODEL TAG [--manifest M(enhanced manifest, rows with raw_audio/audio)] [--mode asr|oa]  -> data/gold/w2v/TAG.{jsonl,metrics.json}
  mode asr: decode 'audio' (and 'raw_audio' when present) ; mode oa: raw/enh/utt-OA/frame-OA/fixed-0.5/switch decodes + WER."""
import json, math, time
from pathlib import Path

import soundfile as sf
import torch
import typer
from transformers import AutoProcessor, Wav2Vec2ForCTC

from asr import error_rates, normalizer_for

app = typer.Typer(add_completion=False)
Q = 0.33


class W2V:
    def __init__(self, model_id, device="cuda"):
        self.proc = AutoProcessor.from_pretrained(model_id, cache_dir="data/models/hf"); self.m = Wav2Vec2ForCTC.from_pretrained(model_id, cache_dir="data/models/hf").to(device).eval(); self.dev = device
        self.v = self.m.config.vocab_size; mm = math.exp((1 - self.v ** (1 - Q)) / (1 - Q)); self.mm = mm

    @torch.inference_mode()
    def run(self, wav):
        x = torch.as_tensor(wav, dtype=torch.float32)
        x = (x - x.mean()) / (x.std() + 1e-7)  # processor do_normalize (wav2vec2-960h feature extractor normalises per utterance)
        lg = self.m(x[None].to(self.dev)).logits[0].float(); lp = lg.log_softmax(-1)
        p_q = (lp * Q).exp().sum(-1); c = (((1 - p_q) / (1 - Q)).exp() - self.mm) / (1 - self.mm)  # per-frame Tsallis-exp confidence
        ids = lp.argmax(-1).tolist(); text = self.proc.batch_decode(torch.tensor([ids]))[0].strip().lower()
        # greedy CTC spans -> token confidences (min-pool), Eq. 5 geometric mean
        toks, i, T = [], 0, len(ids)
        while i < T:
            j = i
            while j + 1 < T and ids[j + 1] == ids[i]: j += 1
            if ids[i] != self.m.config.pad_token_id: toks.append(float(c[i:j + 1].min()))
            i = j + 1
        conf = math.exp(sum(math.log(max(t, 1e-8)) for t in toks) / len(toks)) if toks else 0.0
        return dict(text=text, conf=conf, n_tokens=len(toks), frame_conf=c.cpu(), n_frames=T)


def frame_weights(cy, cx, n_samples):
    s = cy / (cy + cx + 1e-8); w = s.repeat_interleave(320)
    return torch.cat([w, w[-1:].repeat(max(0, n_samples - len(w)))])[:n_samples]


@app.command()
def main(model: str, tag: str, manifest: str = "data/silver/manifest_enh_MossFormerGAN_SE_16K.jsonl", mode: str = "oa", lang: str = "en", limit: int = 0):
    rows = [r for r in map(json.loads, open(manifest)) if r["task"] == "single" and r["lang"] == lang]; rows = rows[:limit] if limit else rows
    w, norm, out = W2V(model), normalizer_for(lang), []
    torch.cuda.reset_peak_memory_stats()
    for r in rows:
        x = torch.as_tensor(sf.read(r["audio"], dtype="float32")[0])
        if mode == "asr":
            t0 = time.perf_counter(); a = w.run(x); out.append(dict(id=r["id"], condition=r["condition"], ref=r["ref_norm"], text=a["text"], conf=a["conf"], sec=time.perf_counter() - t0)); continue
        y = torch.as_tensor(sf.read(r["raw_audio"], dtype="float32")[0]); a, b = w.run(y), w.run(x)
        s_utt = a["conf"] / (a["conf"] + b["conf"] + 1e-8); n = min(len(y), len(x)); y, x = y[:n], x[:n]
        sw = frame_weights(a["frame_conf"], b["frame_conf"], n)
        res = dict(id=r["id"], condition=r["condition"], ref=r["ref_norm"], raw=a["text"], enh=b["text"], conf_raw=a["conf"], conf_enh=b["conf"], s_utt=s_utt,
                   s_frame_mean=float(sw.mean()), s_frame_std=float(sw.std()), s_frame_min=float(sw.min()), s_frame_max=float(sw.max()))
        res["utt_oa"] = w.run(s_utt * y + (1 - s_utt) * x)["text"]; res["frame_oa"] = w.run(sw * y + (1 - sw) * x)["text"]; res["fixed_0.5"] = w.run(0.5 * y + 0.5 * x)["text"]
        res["switch"] = a["text"] if a["conf"] >= b["conf"] else b["text"]; out.append(res)
    d = Path("data/gold/w2v"); d.mkdir(parents=True, exist_ok=True); (d / f"{tag}.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in out) + "\n")
    keys = ["text"] if mode == "asr" else ["raw", "enh", "fixed_0.5", "utt_oa", "frame_oa", "switch"]; met = {}
    for c in sorted({o["condition"] for o in out}) + ["ALL"]:
        sub = [o for o in out if c == "ALL" or o["condition"] == c]; met[c] = {k: round(100 * error_rates([(o["ref"], o[k]) for o in sub], norm)["wer"], 1) for k in keys}; met[c]["n"] = len(sub)
    met["_peak_gpu_gb"] = torch.cuda.max_memory_allocated() / 2**30
    if mode == "oa": met["_s_frame_std_mean"] = sum(o["s_frame_std"] for o in out) / len(out); met["_s_utt_mean"] = sum(o["s_utt"] for o in out) / len(out)
    (d / f"{tag}.metrics.json").write_text(json.dumps(met, indent=1))
    for k, v in met.items(): print(k, v)


if __name__ == "__main__":
    app()
