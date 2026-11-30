"""Emit markdown tables for RESULTS.md from data/gold/D/metrics_main_<rows>.json. Usage: data/envs/D/bin/python experiments/D_cleanmel/tables_D.py [core|all]  -> stdout / data/gold/D/tables_<rows>.md"""
import json, sys
rows = sys.argv[1] if len(sys.argv) > 1 else "all"; d = json.load(open(f"data/gold/D/metrics_main_{rows}.json")); W = d["wer"]; out = []
f = lambda k: (lambda w: f"{100*w['wer']:.1f} [{100*w['lo']:.1f}, {100*w['hi']:.1f}]" if w else "-")(W.get(k))
conds = ["clean", "gnoise_snr0", "env_snr10", "env_snr0", "env_snrm5", "reverb_rwcp", "vbd_noisy", "vbd_clean"]
out.append("| condition (n units; words ESPnet / Whisper) | ESPnet raw | ESPnet direct Mel | ESPnet Vocos wav | Whisper raw | Whisper Vocos wav |\n|---|---|---|---|---|---|")
for c in conds:
    e, w = W.get(f"test|{c}|espnet|raw"), W.get(f"test|{c}|whisper|raw")
    out.append(f"| {c} ({e['n_units'] if e else '-'}; {e['words'] if e else '-'} / {w['words'] if w else '-'}) | " + " | ".join(f(f"test|{c}|{b}|{p}") for b, p in (("espnet", "raw"), ("espnet", "mel"), ("espnet", "voc"), ("whisper", "raw"), ("whisper", "voc"))) + " |")
g = lambda k: (lambda x: f"{100*x['d']:+.1f} [{100*x['lo']:+.1f}, {100*x['hi']:+.1f}]" if x else "-")(d["diff"].get(k))
out.append("\nPaired differences (pp, a-b) with speaker-bootstrap CI (test):\n\n| condition | ESPnet mel-raw | ESPnet voc-raw | ESPnet voc-mel | Whisper voc-raw |\n|---|---|---|---|---|")
for c in conds[1:]:
    out.append(f"| {c} | " + " | ".join(g(f"test|{c}|{b}|{x}") for b, x in (("espnet", "mel-raw"), ("espnet", "voc-raw"), ("espnet", "voc-mel"), ("whisper", "voc-raw"))) + " |")
out.append("\nControls on clean inputs (paired vs the same recognizer on raw clean audio, pp):\n\n| input | ESPnet featpipe | ESPnet cvoc | ESPnet CleanMel direct | ESPnet CleanMel+Vocos | Whisper cvoc | Whisper CleanMel+Vocos |\n|---|---|---|---|---|---|---|")
for c in ("clean", "vbd_clean"):
    out.append(f"| {c} | " + " | ".join(g(f"test|{c}|{b}|{x}") for b, x in (("espnet", "featpipe-raw"), ("espnet", "cvoc-raw"), ("espnet", "mel-raw"), ("espnet", "voc-raw"), ("whisper", "cvoc-raw"), ("whisper", "voc-raw"))) + " |")
r = d["recovery"]
def rc(k):
    x = r.get(k)
    if not x: return "-"
    flag = "" if x["degradation"]["lo"] > 0 else " (unreliable)"
    return f"{x['frac']:.2f} [{x['lo']:.2f}, {x['hi']:.2f}]{flag}"
out.append("\nFraction of noise-induced degradation recovered (degradation = raw noisy - raw clean WER, pp [CI]):\n\n| condition | degradation ESPnet | ESPnet mel | ESPnet voc | degradation Whisper | Whisper voc |\n|---|---|---|---|---|---|")
for c in conds[1:7]:
    de = r.get(f"test|{c}|espnet|mel", {}).get("degradation"); dw = r.get(f"test|{c}|whisper|voc", {}).get("degradation")
    out.append(f"| {c} | " + (f"{100*de['d']:.1f} [{100*de['lo']:.1f}, {100*de['hi']:.1f}]" if de else "-") + f" | {rc(f'test|{c}|espnet|mel')} | {rc(f'test|{c}|espnet|voc')} | " + (f"{100*dw['d']:.1f} [{100*dw['lo']:.1f}, {100*dw['hi']:.1f}]" if dw else "-") + f" | {rc(f'test|{c}|whisper|voc')} |")
out.append("\nSpearman (test, noisy LibriSpeech conditions pooled; x = log-Mel L1 of this path's input to the clean Mel):\n\n| recognizer | input | pooled rho [CI] | within-condition rho [CI] | n utt (units) |\n|---|---|---|---|---|")
for k, v in d["spearman"].items():
    if "within" in k: continue
    w = d["spearman"][k + "|within_condition"]; b, p = k.split("|")
    out.append(f"| {b} | {p} | {v['rho']:.2f} [{v['lo']:.2f}, {v['hi']:.2f}] | {w['rho']:.2f} [{w['lo']:.2f}, {w['hi']:.2f}] | {v['n_utt']} ({v['n_units']}) |")
open(f"data/gold/D/tables_{rows}.md", "w").write("\n".join(out) + "\n"); print("\n".join(out))
