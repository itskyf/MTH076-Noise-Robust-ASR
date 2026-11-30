"""UniSE (generative restoration) failure attribution without listening: do two *different* recognizers (Whisper large-v3 vs wav2vec2-large-960h CTC) make the same wrong words on the UniSE output?
Metric: share of hypothesis words absent from the reference that appear in BOTH recognizers' hypotheses (agreement on wrong words). If the audio itself carries altered content, independent recognizers
should agree on the wrong words more than they do on raw/GAN-enhanced audio of the same utterances. This is circumstantial evidence, not proof (no human listening, no forced-alignment of the audio).
Usage: python spikes/unise_analysis.py"""
import json
from pathlib import Path

from asr import error_rates, normalizer_for

G = Path("data/gold"); n = normalizer_for("en")
def jl(p): return {r["id"]: r for r in map(json.loads, open(p))} if Path(p).exists() else {}
whisper = {"raw": jl(G / "asr/lv3_en.jsonl"), "MossFormerGAN": jl(G / "asr/lv3_en_enhGAN.jsonl"), "UniSE": jl(G / "asr/lv3_en_enhUniSE.jsonl")}
w2v_raw = jl(G / "w2v/w2v_wav2vec2-large-960h_raw_en.jsonl"); w2v_uni = jl(G / "w2v/w2v_wav2vec2-large-960h_unise_se.jsonl")
ids = [i for i in w2v_uni if i in whisper["UniSE"]]
def wrong(ref, hyp): r = set(n(ref).split()); return [w for w in n(hyp).split() if w not in r]
print("utterances", len(ids), "(en: noise_snr-10, noise_snr0, reverb)")
for name, wh, vv in (("UniSE", whisper["UniSE"], w2v_uni), ("raw audio", whisper["raw"], w2v_raw)):
    both = a = b = 0
    for i in ids:
        ref = wh[i]["ref"]; wa, wb = wrong(ref, wh[i]["text"]), wrong(ref, vv[i]["text"]); a += len(wa); b += len(wb); both += len(set(wa) & set(wb))
    print(f"{name}: Whisper wrong words {a}, wav2vec2 wrong words {b}, shared (same word in both) {both} -> {100*both/max(min(a,b),1):.0f}% of the smaller error set")
cond = lambda t: sorted({r["condition"] for r in t.values()})
for c in ("noise_snr-10", "noise_snr0", "reverb"):
    sel = [i for i in ids if whisper["UniSE"][i]["condition"] == c]
    f = lambda src, key="text": 100 * error_rates([(src[i]["ref"], src[i][key]) for i in sel], n)["wer"]
    print(c, f"WER Whisper raw {f(whisper['raw']):.1f} GAN {f(whisper['MossFormerGAN']):.1f} UniSE {f(whisper['UniSE']):.1f} | wav2vec2-960 raw {f(w2v_raw):.1f} UniSE {f(w2v_uni):.1f}")
ex = [i for i in ids if whisper["UniSE"][i]["condition"] == "noise_snr-10"][:4]
for i in ex: print("REF", whisper["UniSE"][i]["ref"][:80], "\n  W-UniSE", whisper["UniSE"][i]["text"][:80], "\n  V-UniSE", w2v_uni[i]["text"][:80], "\n  W-raw  ", whisper["raw"][i]["text"][:80])
