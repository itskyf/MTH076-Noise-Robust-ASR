"""Whisper-family ASR over a manifest (HF Transformers, bf16, greedy, fixed language, no temperature fallback).

Also records the Conf-OA utterance confidence statistic: conf = exp(mean log p(token)) over all generated tokens (incl. EOT),
log p taken from the processed (suppress-token) logits = what openai-whisper reports as avg_logprob for a single <=30 s segment.
Usage: python spikes/asr.py run MODEL LANG TAG [--manifest data/silver/manifest.jsonl] [--cond clean,noise_snr5] [--limit N]
Output: data/gold/asr/TAG.jsonl + TAG.metrics.json (corpus WER/CER per condition)
"""
import json, time
from pathlib import Path

import soundfile as sf
import torch
import typer
from transformers import AutoProcessor, WhisperForConditionalGeneration
from transformers.models.whisper.english_normalizer import BasicTextNormalizer, EnglishTextNormalizer

app = typer.Typer(add_completion=False)
CACHE = "data/models/hf"


def edit_distance(r, h):
    d = list(range(len(h) + 1))
    for i, rw in enumerate(r, 1):
        prev, d[0] = d[0], i
        for j, hw in enumerate(h, 1):
            prev, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, prev + (rw != hw))
    return d[-1]


def error_rates(pairs, normalizer):
    """Corpus-level (sum of edits / sum of ref units) WER and CER."""
    ew = nw = ec = nc = 0
    for ref, hyp in pairs:
        r, h = normalizer(ref).split(), normalizer(hyp).split()
        ew, nw = ew + edit_distance(r, h), nw + len(r)
        rc, hc = list(" ".join(r)), list(" ".join(h))
        ec, nc = ec + edit_distance(rc, hc), nc + len(rc)
    return dict(wer=ew / max(nw, 1), cer=ec / max(nc, 1), n_words=nw, n=len(pairs))


def normalizer_for(lang):
    return EnglishTextNormalizer({}) if lang == "en" else BasicTextNormalizer()


class Asr:
    def __init__(self, model_id, dtype=torch.bfloat16, device="cuda"):
        self.proc = AutoProcessor.from_pretrained(model_id, cache_dir=CACHE)
        self.model = WhisperForConditionalGeneration.from_pretrained(model_id, dtype=dtype, cache_dir=CACHE).to(device).eval()
        self.device, self.dtype = device, dtype

    @torch.inference_mode()
    def transcribe(self, wav, lang):
        """wav: 1-D float tensor/ndarray at 16 kHz (<=30 s). Returns dict(text, conf, n_tokens, sec)."""
        feats = self.proc(wav, sampling_rate=16000, return_tensors="pt").input_features.to(self.device, self.dtype)
        t0 = time.perf_counter()
        out = self.model.generate(feats, language=lang, task="transcribe", num_beams=1, do_sample=False, max_new_tokens=200,
                                  return_dict_in_generate=True, output_scores=True)
        torch.cuda.synchronize(); sec = time.perf_counter() - t0
        lp = self.model.compute_transition_scores(out.sequences, out.scores, normalize_logits=True)[0].float()
        text = self.proc.batch_decode(out.sequences, skip_special_tokens=True)[0].strip()
        toks = self.proc.tokenizer.convert_ids_to_tokens(out.sequences[0][-lp.numel():].tolist())  # scored tokens, for auditing conf
        P = torch.stack([s[0].float().log_softmax(-1) for s in out.scores]); ent = -(P.exp() * P).nan_to_num(0).sum(-1)  # per-step Shannon entropy (nats), exploratory
        return dict(text=text, conf=lp.mean().exp().item(), n_tokens=lp.numel(), sec=sec, scored_tokens=toks, mean_entropy=ent.mean().item())


@app.command()
def run(model: str, lang: str, tag: str, manifest: str = "data/silver/manifest.jsonl", cond: str = "", limit: int = 0):
    rows = [json.loads(l) for l in open(manifest)]
    rows = [r for r in rows if r["task"] == "single" and r["lang"] == lang and (not cond or r["condition"] in cond.split(","))]
    rows = rows[:limit] if limit else rows
    asr = Asr(model)
    torch.cuda.reset_peak_memory_stats()
    out_dir = Path("data/gold/asr"); out_dir.mkdir(parents=True, exist_ok=True)
    res = []
    for r in rows:
        wav, sr = sf.read(r["audio"], dtype="float32"); assert sr == 16000
        res.append(dict(id=r["id"], condition=r["condition"], ref=r["ref_norm"], **asr.transcribe(wav, lang)))
    (out_dir / f"{tag}.jsonl").write_text("\n".join(json.dumps(x, ensure_ascii=False) for x in res) + "\n")
    norm, metrics = normalizer_for(lang), {}
    for c in sorted({x["condition"] for x in res}):
        metrics[c] = error_rates([(x["ref"], x["text"]) for x in res if x["condition"] == c], norm)
        metrics[c]["mean_sec"] = sum(x["sec"] for x in res if x["condition"] == c) / metrics[c]["n"]
    metrics["_peak_gpu_gb"] = torch.cuda.max_memory_allocated() / 2**30
    (out_dir / f"{tag}.metrics.json").write_text(json.dumps(metrics, indent=1))
    for k, v in metrics.items(): print(k, v)


if __name__ == "__main__":
    app()
