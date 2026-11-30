"""Track B router probes (CPU only; no ASR): what does AudioQualityRouter respond to, and is it language independent?
Usage (repo root, env data/envs/B):  python experiments/B_mega_asr/b_router_probe.py   -> data/gold/B/router_probe.json, experiments/B_mega_asr/figures/F4_router_probe.{png,pdf}
Takes the 80 clean ctrl utterances (40 en LibriSpeech, 40 vi FLEURS) and applies ONE primitive at a time (Appendix-C style, pedalboard/pyloudnorm, same helpers as b_prep_data.py):
level only (gain), loudness normalisation, 3.5 kHz low-pass, 8 kHz resampling, reverb with level preserved, echo, clipping distortion, additive noise 20/10 dB.  Reports mean p(degraded) per language."""
import json, sys
from pathlib import Path

import numpy as np, soundfile as sf, torch
sys.path.insert(0, "experiments/B_mega_asr"); sys.path.insert(0, "data/bronze/repos/Mega-ASR/src")
import b_prep_data as P
from pedalboard import Delay, Distortion, LowpassFilter, Resample, Reverb
from MegaASR.model.router import AudioQualityRouter

R = AudioQualityRouter(checkpoint_path="data/models/B/Mega-ASR/audio_quality_router/best_acc_model.safetensors", device="cpu", threshold=0.5)
def p_of(x):
    with torch.no_grad(): return float(torch.softmax(R.model(R.mel_extractor(torch.from_numpy(x.astype(np.float32))[None]).squeeze(0).transpose(0, 1).unsqueeze(0), mask=None), -1)[0, 1])
rows = [json.loads(l) for l in open("data/silver/B/items_ctrl.jsonl")]; rows = [r for r in rows if r["condition"] == "clean"]
db = lambda d: 10 ** (d / 20)
def eq(x, y): return y * (P.rms(x) / P.rms(y))  # keep RMS level
PROBES = {"clean": lambda x, nz: x, "gain -10 dB": lambda x, nz: x * db(-10), "gain -20 dB": lambda x, nz: x * db(-20), "gain -30 dB": lambda x, nz: x * db(-30), "gain +10 dB (peak-limited)": lambda x, nz: x * min(db(10), .99 / np.abs(x).max()),
          "loudness -38 LUFS": lambda x, nz: P.loud(x, -38.0), "loudness -23 LUFS": lambda x, nz: P.loud(x, -23.0),
          "low-pass 3.5 kHz": lambda x, nz: eq(x, P.pb(P.pb(P.pb(x, LowpassFilter(3500)), LowpassFilter(3500)), LowpassFilter(3500))), "resample 8 kHz": lambda x, nz: eq(x, P.pb(P.pb(x, Resample(8000.0)), Resample(16000.0))[:len(x)]),
          "reverb (level kept)": lambda x, nz: eq(x, P.pb(x, Reverb(room_size=.5, damping=.7, wet_level=.45, dry_level=.5))), "echo 0.2 s": lambda x, nz: eq(x, P.pb(x, Delay(delay_seconds=.2, feedback=.4, mix=.25))),
          "clipping drive 30 dB": lambda x, nz: eq(x, P.pb(x, Distortion(drive_db=30.0))), "noise 20 dB": lambda x, nz: P.add_noise(x, nz, 20, __import__("random").Random(0))[0], "noise 10 dB": lambda x, nz: P.add_noise(x, nz, 10, __import__("random").Random(0))[0]}
out = {}
for nm, f in PROBES.items():
    for lang in ("en", "vi"):
        ps = []
        for r in (r for r in rows if r["lang"] == lang):
            x = sf.read(r["audio"], dtype="float32")[0]; ni = __import__("random").Random(f'0{r["utt"]}').randrange(len(P.NOISES)); ps.append(p_of(f(x, P.read_noise(ni))))
        out[f"{nm}|{lang}"] = dict(mean=float(np.mean(ps)), frac_ge_05=float(np.mean(np.array(ps) >= .5)), n=len(ps), per_item=ps)
    print(f"{nm:30s} en p={out[nm+'|en']['mean']:.3f} (>=.5: {out[nm+'|en']['frac_ge_05']:.2f})   vi p={out[nm+'|vi']['mean']:.3f} (>=.5: {out[nm+'|vi']['frac_ge_05']:.2f})", flush=True)
Path("data/gold/B").mkdir(parents=True, exist_ok=True); json.dump(out, open("data/gold/B/router_probe.json", "w"))
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
fig, ax = plt.subplots(figsize=(9, 4)); names = list(PROBES); w = .4
for j, (lang, c) in enumerate((("en", "#1f77b4"), ("vi", "#d62728"))): ax.bar(np.arange(len(names)) + j * w, [out[f"{n}|{lang}"]["mean"] for n in names], w, color=c, label=lang)
ax.axhline(.5, ls=":", c="gray"); ax.set_xticks(np.arange(len(names)) + w / 2); ax.set_xticklabels(names, rotation=60, ha="right", fontsize=7); ax.set_ylabel("mean p(degraded)"); ax.legend(); ax.set_title("Router response to single primitives on clean utterances")
fig.tight_layout(); Path("experiments/B_mega_asr/figures").mkdir(exist_ok=True); [fig.savefig(f"experiments/B_mega_asr/figures/F4_router_probe.{e}", dpi=160) for e in ("png", "pdf")]
