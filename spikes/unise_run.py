"""Run QuarkAudio-UniSE official test.py (conf/config.yaml rewritten into conf/spike.yaml) in mode 'se' or 'ss'.
Run from QuarkAudio-UniSE dir (venv_unise):  python /workspace/p/spikes/unise_run.py MODE [NAME MANIFEST[:cond,cond] ...]   (data root = /workspace/p)
  no extra args: original spike sets (se: en noise_snr-10/noise_snr0/reverb singles of data/silver/manifest.jsonl -> data/silver/unise_se;
                 ss: all mix rows of data/silver/manifest.jsonl -> data/silver/unise_ss)
  with args:     NAME = output dir suffix (data/silver/unise_NAME), MANIFEST rows with task single (se) / mix (ss), optional condition filter.
Notes from the official code (model/model.py test_step): se = 5 s chunks, 'wrap' padding of the last chunk, every chunk divided by the *whole-file* peak, greedy AR decoding,
no context across chunks, output not re-scaled; ss = SE of the first 5 s (enrollment) -> TSE (-> *_s1.wav) and RTSE (-> *_s2.wav) with that enrollment."""
import json, shutil, subprocess, sys, time
from pathlib import Path

import yaml

mode, P = sys.argv[1], Path("/workspace/p")
if len(sys.argv) > 2:
    name = sys.argv[2]; specs = sys.argv[3:]; rows = []
    for s in specs:
        mf, _, conds = s.partition(":"); rows += [r for r in map(json.loads, open(P / mf)) if r["task"] == ("single" if mode == "se" else "mix") and (not conds or r["condition"] in conds.split(","))]
else:
    name = mode; rows = [r for r in map(json.loads, open(P / "data/silver/manifest.jsonl"))]
    rows = ([r for r in rows if r["task"] == "single" and r["lang"] == "en" and r["condition"] in ("noise_snr-10", "noise_snr0", "reverb")] if mode == "se" else [r for r in rows if r["task"] == "mix"])
src = Path(f"/workspace/unise_in_{name}"); shutil.rmtree(src, ignore_errors=True); src.mkdir()
names = {r["id"].replace("/", "__"): r for r in rows}
for n, r in names.items(): shutil.copy(P / r["audio"], src / f"{n}.wav")
cfg = yaml.safe_load(open("conf/config.yaml"))
cfg["dataset_config"]["test_kwargs"].update(mode=mode, data_src_dir=str(src), data_tgt_dir=str(src))
yaml.safe_dump(cfg, open("conf/spike.yaml", "w"))
out = P / f"data/silver/unise_{name}"; shutil.rmtree(out, ignore_errors=True)
t0 = time.time(); subprocess.run([sys.executable, "-c", "import torch, pathlib, runpy; torch.serialization.add_safe_globals([(pathlib.PosixPath, 'pathlib.PosixPath')]); runpy.run_path('test.py', run_name='__main__')",  # torch>=2.6 weights_only allowlist (ckpt pickles a PosixPath)
                "--config", "conf/spike.yaml", "--save_enhanced", str(out)], check=True)
print("TOTAL_SEC", time.time() - t0, "N", len(names), "->", out)
