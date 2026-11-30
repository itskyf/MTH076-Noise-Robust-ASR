"""Write the row-name lists used by the decoders from data/silver/D/manifest.jsonl (ASR-independent rules).
names_main: test then dev, conditions in priority order; names_core: test rows of the middle utterance of every test speaker (+ 24 VBD pairs); names_extra: all other test rows, then dev;
names_abl/abl2: checkpoint-ablation subsets on the core rows (older runs: online ckpt uses names_abl); names_abl3: all test rows of env 0 / -5 dB and VBD noisy.
Usage (repo root): python experiments/D_cleanmel/names_D.py [outdir=data/silver/D]"""
import json, sys
from pathlib import Path

out = Path(sys.argv[1] if len(sys.argv) > 1 else "data/silver/D"); man = [json.loads(l) for l in open("data/silver/D/manifest.jsonl")]
order = ["clean", "env_snr0", "env_snrm5", "gnoise_snr0", "vbd_clean", "vbd_noisy", "env_snr10", "reverb_rwcp"]
W = lambda n, ids: (out / n).write_text("\n".join(ids) + "\n")
W("names_main.txt", [m["id"] for sp in ("test", "dev") for c in order for m in man if m["split"] == sp and m["condition"] == c])
pick = {}
for m in man:
    if m["split"] == "test" and m["dataset"].startswith("librispeech") and m["condition"] == "clean": pick.setdefault(m["speaker"], []).append(m["utt"])
core_utts = {u[1] for u in pick.values()}; vb = [m["utt"] for m in man if m["condition"] == "vbd_noisy"][:24]
core = [m["id"] for c in order for m in man if m["condition"] == c and m["split"] == "test" and ((m["dataset"].startswith("librispeech") and m["utt"] in core_utts) or m["utt"] in vb)]
cs = set(core); W("names_core.txt", core)
W("names_extra.txt", [m["id"] for sp in ("test", "dev") for c in order for m in man if m["condition"] == c and m["split"] == sp and m["id"] not in cs])
W("names_abl2.txt", [m["id"] for m in man if m["condition"] in ("env_snr0", "env_snrm5") and m["id"] in cs] + [m["id"] for m in man if m["condition"] == "vbd_noisy" and m["id"] in cs])
W("names_abl3.txt", [m["id"] for m in man if m["split"] == "test" and m["condition"] in ("env_snr0", "env_snrm5", "vbd_noisy")])
vbn = [m["id"] for m in man if m["condition"] == "vbd_noisy"][:24]
W("names_abl.txt", [m["id"] for c in ["clean", "env_snr0", "env_snrm5", "gnoise_snr0"] for m in man if m["split"] == "test" and m["condition"] == c and m["dataset"].startswith("librispeech") and m["utt"] == pick[m["speaker"]][1]] + vbn + [v.replace("vbdnoisy", "vbdclean") for v in vbn])
