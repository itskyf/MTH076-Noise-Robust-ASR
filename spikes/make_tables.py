"""Markdown result tables from data/gold (pooled WER = sum edits / sum reference words over the listed conditions). Usage: python spikes/make_tables.py > data/gold/tables.md"""
import json
from pathlib import Path

from asr import error_rates, normalizer_for

G = Path("data/gold/asr"); LOW = ("noise_snr-10", "noise_snr-5", "noise_snr0")
def load(tag): 
    p = G / f"{tag}.jsonl"; return [json.loads(l) for l in open(p)] if p.exists() else None
def pooled(tag, lang, conds=None):
    rows = load(tag)
    if rows is None: return "-"
    sub = [r for r in rows if conds is None or r["condition"] in conds]
    return f"{100 * error_rates([(r['ref'], r['text']) for r in sub], normalizer_for(lang))['wer']:.1f}" if sub else "-"
FR = [("raw", ""), ("MossFormerGAN16k", "_enhMossFormerGAN_SE_16K"), ("FRCRN16k", "_enhFRCRN_SE_16K"), ("MossFormer2-48k", "_enhMossFormer2_SE_48K"), ("CleanMel+Vocos", "_enhCleanMelVocos"), ("UniSE", "_enhUniSE")]
alias = {"_enhMossFormerGAN_SE_16K": ["_enhGAN", "_enhMossFormerGAN_SE_16K"]}
def find(base, suf):
    for s in alias.get(suf, [suf]):
        if (G / f"{base}{s}.jsonl").exists(): return base + s
    return base + suf
print("### Synthetic single-speaker (8 utt x 7 conditions); pooled WER %, all / low-SNR (-10,-5,0 dB)")
for lang, bases in (("en", ["lv3_en"]), ("vi", ["lv3_vi", "phowhisper_large_vi", "phoasr_small_vi"])):
    for b in bases:
        print(f"\n{b}\n| front-end | all | low-SNR | -10 dB | reverb |\n|---|---|---|---|---|")
        for name, suf in FR:
            t = find(b, suf)
            if (G / f"{t}.jsonl").exists(): print(f"| {name} | {pooled(t, lang)} | {pooled(t, lang, LOW)} | {pooled(t, lang, ('noise_snr-10',))} | {pooled(t, lang, ('reverb',))} |")
print("\n### VoiceBank-DEMAND (20 test utt, Whisper large-v3, en) / real Vietnamese (20 utt, real_noisy 15 + real_clean_proxy 5)")
print("| front-end | VBD WER | real_noisy lv3 | real_noisy PhoWhisper-L | real_noisy PhoASR-S | real_clean_proxy lv3 | PhoWhisper-L | PhoASR-S |\n|---|---|---|---|---|---|---|---|")
for name, suf in [("raw", "_raw"), ("MossFormerGAN16k", "_enhMossFormerGAN_SE_16K"), ("FRCRN16k", "_enhFRCRN_SE_16K"), ("MossFormer2-48k", "_enhMossFormer2_SE_48K"), ("CleanMel+Vocos", "_enhCleanMelVocos"), ("UniSE", "_enhUniSE")]:
    v = {"": "", "_raw": "_raw"}.get(suf, suf)
    vbd = pooled(f"lv3_en_vbd{suf}" if suf != "_raw" else "lv3_en_vbd_raw", "en")
    cells = []
    for cond in ("real_noisy", "real_clean_proxy"):
        for b in ("lv3_vi", "phowhisper_large_vi", "phoasr_small_vi"): cells.append(pooled(f"{b}_real_vi{suf}" if suf != "_raw" else f"{b}_real_vi_raw", "vi", (cond,)))
    print(f"| {name} | {vbd} | " + " | ".join(cells) + " |")
