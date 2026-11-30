"""Vietnamese text-normalisation audit on cached ASR outputs (data/gold/asr/*_vi*.jsonl): Unicode form, tone-mark placement, digits,
and how much each issue moves WER/CER. WER here = whitespace tokens, which for Vietnamese are orthographic *syllables*, not lexical words (compound words span 2+ tokens).
Usage: python spikes/vi_norm_audit.py"""
import json, unicodedata as ud
from pathlib import Path

from asr import error_rates, normalizer_for

TONES = {chr(c) for c in (0x300, 0x301, 0x303, 0x309, 0x323)}  # grave, acute, tilde, hook above, dot below
nfc = lambda s: ud.normalize("NFC", s)
def tone_key(tok):  # tone-placement-insensitive: toneless base letters + the tone marks (hoa-grave == hoa-grave on a)
    d = ud.normalize("NFD", tok); return "".join(c for c in d if c not in TONES), "".join(sorted(c for c in d if c in TONES))
basic = normalizer_for("vi")
tonefold = lambda s: " ".join("|".join(tone_key(t)) for t in basic(nfc(s)).split())
print("file | n | WER basic | WER NFC | WER NFC+tone-placement-insensitive | CER | #hyp with digits | #ref with digits | #hyp non-NFC | #ref non-NFC")
summary = {}
for f in sorted(Path("data/gold/asr").glob("*_vi*.jsonl")):
    rows = [json.loads(l) for l in open(f)]
    pairs = [(r["ref"], r["text"]) for r in rows]
    w0 = error_rates(pairs, basic); w1 = error_rates(pairs, lambda s: basic(nfc(s))); w2 = error_rates(pairs, tonefold)
    dig = lambda s: any(c.isdigit() for c in s)
    s = dict(n=len(rows), wer_basic=w0["wer"], wer_nfc=w1["wer"], wer_tonefold=w2["wer"], cer=w0["cer"], hyp_digits=sum(dig(r["text"]) for r in rows), ref_digits=sum(dig(r["ref"]) for r in rows),
             hyp_non_nfc=sum(nfc(r["text"]) != r["text"] for r in rows), ref_non_nfc=sum(nfc(r["ref"]) != r["ref"] for r in rows)); summary[f.stem] = s
    print(f"{f.stem} | {s['n']} | {100*s['wer_basic']:.1f} | {100*s['wer_nfc']:.1f} | {100*s['wer_tonefold']:.1f} | {100*s['cer']:.1f} | {s['hyp_digits']} | {s['ref_digits']} | {s['hyp_non_nfc']} | {s['ref_non_nfc']}")
Path("data/gold/asr/vi_norm_audit.json").write_text(json.dumps(summary, indent=1))
