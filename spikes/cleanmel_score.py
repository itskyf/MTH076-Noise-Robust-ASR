"""Score data/gold/cleanmel/cm_asr_en.jsonl: ESPnet REVERB Transformer (+LM) on raw audio vs CleanMel enhanced log-mel (direct) vs CleanMel+Vocos wav,
per condition (clean/noise/reverb/vbd). Same normaliser as elsewhere (Whisper EnglishTextNormalizer; hyps are upper-case chars). Usage: python spikes/cleanmel_score.py"""
import json
from collections import defaultdict

from asr import error_rates, normalizer_for

man = {r["id"].replace("/", "__"): r for r in map(json.loads, open("data/silver/manifest.jsonl")) if r["task"] == "single"}
man.update({r["id"].replace("/", "__"): r for r in map(json.loads, open("data/silver/vbd/manifest.jsonl"))})
rows = [json.loads(l) for l in open("data/gold/cleanmel/cm_asr_en.jsonl")]; n = normalizer_for("en"); by = defaultdict(list)
for r in rows: by[man[r["name"]]["condition"]].append(r)
print("condition | n | words | raw WER | CleanMel-mel WER | CleanMel+Vocos-wav WER | mean decode s/utt raw / mel")
out = {}
for c, rs in sorted(by.items()):
    m = {k: error_rates([(man[r["name"]]["ref_norm"], r[k]) for r in rs], n) for k in ("raw", "cleanmel_mel", "cleanmel_vocos_wav")}
    out[c] = {k: round(100 * v["wer"], 1) for k, v in m.items()}; out[c]["n"] = len(rs); out[c]["words"] = m["raw"]["n_words"]
    print(f"{c} | {len(rs)} | {m['raw']['n_words']} | {out[c]['raw']} | {out[c]['cleanmel_mel']} | {out[c]['cleanmel_vocos_wav']} | {sum(r['raw_sec'] for r in rs)/len(rs):.1f} / {sum(r['mel_sec'] for r in rs)/len(rs):.1f}")
json.dump(out, open("data/gold/cleanmel/cm_asr_en.metrics.json", "w"), indent=1)
