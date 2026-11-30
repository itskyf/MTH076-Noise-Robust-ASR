"""Small manifests for runs done by hand (record of what was run).
  python spikes/build_manifests.py nemo MIX_MANIFEST OUT.jsonl [ROOT]   NeMo multitalker input (audio_filepath = ROOT/audio; default ROOT = cwd)
  python spikes/build_manifests.py unise                                 manifest_enh_UniSE.jsonl (after unise_run.py se) and unise_ss/ss_manifest.jsonl (after unise_run.py ss), original spike sets
"""
import json, os, sys

import numpy as np
import soundfile as sf

if sys.argv[1] == "nemo":
    mm, out = sys.argv[2], sys.argv[3]; root = sys.argv[4] if len(sys.argv) > 4 else os.getcwd()
    links = os.path.join(root, "data/silver/nemo_in/links"); os.makedirs(links, exist_ok=True)  # NeMo's SegLST session_id = audio file stem -> unique link name per manifest id
    with open(out, "w") as f:
        for m in (r for r in map(json.loads, open(mm)) if r["task"] == "mix"):
            uid = m["id"].removeprefix("mix/").replace("/", "__"); lk = os.path.join(links, uid + ".wav")
            if os.path.lexists(lk): os.remove(lk)
            os.symlink(os.path.abspath(os.path.join(root, m["audio"])), lk)
            f.write(json.dumps(dict(audio_filepath=lk, offset=0, duration=sf.info(m["audio"]).duration, uniq_id=uid)) + "\n")
else:
    rows = [json.loads(l) for l in open("data/silver/manifest.jsonl")]
    out = []
    for r in rows:
        if r["task"] == "single" and r["lang"] == "en" and r["condition"] in ("noise_snr-10", "noise_snr0", "reverb"):
            p = "data/silver/unise_se/" + r["id"].replace("/", "__") + ".wav"; y, sr = sf.read(p, dtype="float32"); x, _ = sf.read(r["audio"], dtype="float32")
            out.append({**r, "raw_audio": r["audio"], "audio": p, "enh_model": "UniSE", "sr_out": sr, "len_in": len(x), "len_out": len(y),
                        "rms_ratio": float(np.sqrt((y ** 2).mean() / (x ** 2).mean())), "peak_out": float(abs(y).max())})
    open("data/silver/manifest_enh_UniSE.jsonl", "w").write("\n".join(json.dumps(o) for o in out) + "\n")
    ss = []
    for r in (r for r in rows if r["task"] == "mix"):
        sid = r["id"].removeprefix("mix/"); ps = [f"data/silver/unise_ss/mix__{sid}_s{k}.wav" for k in (1, 2)]
        ss.append(dict(id=r["id"], streams=ps, len_out=[sf.info(p).frames for p in ps]))
    open("data/silver/unise_ss/ss_manifest.jsonl", "w").write("\n".join(json.dumps(o) for o in ss) + "\n")
