"""Shared helpers for Track A (import with sys.path of spikes/ and this dir): manifest loading, batched Whisper decoding with the Conf-OA confidence (same statistic as spikes/asr.py),
paired speaker-clustered bootstrap, OPD (orthogonal projection-based decomposition, 512 taps) in opd.py."""
import json, sys
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "spikes"))
from asr import Asr, edit_distance, normalizer_for  # noqa: E402

A_DIR = Path("data/silver/A"); G_DIR = Path("data/gold/A")
NORM = normalizer_for("en")


def sel_rows(split=None):
    rows = [json.loads(l) for l in open(A_DIR / "manifest_sel.jsonl")]
    return [r for r in rows if split in (None, "all", r["split"])]


def interleaved(rows):
    """dev rows first (so dev tuning is available early), then test rows; within a split round-robin over speakers so any prefix covers many speakers."""
    out = []
    for sp in ("dev", "test"):
        by = {}
        for r in rows:
            if r["split"] == sp: by.setdefault(r["speaker"], []).append(r)
        while any(by.values()):
            for k in sorted(by):
                if by[k]: out.append(by[k].pop(0))
    return out


def errs(ref, hyp):
    r, h = NORM(ref).split(), NORM(hyp).split()
    return edit_distance(r, h), len(r)


class BatchAsr(Asr):
    """Asr with batched greedy decoding. Per-sequence statistics are taken over generated tokens up to and incl. the first <|endoftext|> (as the unbatched asr.py)."""
    @torch.inference_mode()
    def transcribe_batch(self, wavs, lang="en", bs=8):
        res = []
        eot = self.proc.tokenizer.eos_token_id
        for i in range(0, len(wavs), bs):
            feats = self.proc([np.asarray(w, dtype=np.float32) for w in wavs[i:i + bs]], sampling_rate=16000, return_tensors="pt").input_features.to(self.device, self.dtype)
            out = self.model.generate(feats, language=lang, task="transcribe", num_beams=1, do_sample=False, max_new_tokens=200, return_dict_in_generate=True, output_scores=True)
            lp = self.model.compute_transition_scores(out.sequences, out.scores, normalize_logits=True).float()  # (B, steps)
            P = torch.stack([s.float().log_softmax(-1) for s in out.scores], 1); ent = -(P.exp() * P).nan_to_num(0).sum(-1)  # (B, steps)
            gen = out.sequences[:, -lp.shape[1]:]
            for b in range(lp.shape[0]):
                pos = (gen[b] == eot).nonzero()
                n = int(pos[0]) + 1 if len(pos) else lp.shape[1]
                text = self.proc.batch_decode(out.sequences[b:b + 1], skip_special_tokens=True)[0].strip()
                res.append(dict(text=text, conf=float(lp[b, :n].mean().exp()), logp_mean=float(lp[b, :n].mean()), n_tokens=n, mean_entropy=float(ent[b, :n].mean())))
        return res


def load_wav(p):
    x, sr = sf.read(p, dtype="float32"); assert sr == 16000
    return x


def speaker_bootstrap(spk, fn, n=10000, seed=0):
    """spk: array of speaker label per item; fn(idx_array) -> scalar or vector statistic of the resampled item set. Resamples SPEAKERS (clusters) with replacement; returns array (n, ...)
    Items of one speaker (all utterances and all conditions of them) move together."""
    spk = np.asarray(spk); us = np.unique(spk); groups = [np.flatnonzero(spk == u) for u in us]; rng = np.random.default_rng(seed)
    out = []
    for _ in range(n):
        pick = rng.integers(0, len(us), len(us)); out.append(fn(np.concatenate([groups[k] for k in pick])))
    return np.array(out)
