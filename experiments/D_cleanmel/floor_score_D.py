"""Floor-mechanism test: ESPnet REVERB on clean-audio Mel features extracted with CleanMel's STFT/Mel/gain (-3 dBFS peak) but floor 1e-10 (floor_test, 'featpipe' kind of
data/gold/D/vm_res/floor_test.jsonl) vs the same features with CleanMel's floor 1e-5 (kind featpipe of core rows) vs raw audio through ESPnet's own frontend.
Usage: data/envs/D/bin/python experiments/D_cleanmel/floor_score_D.py [--prep] (--prep writes the floor-1e-10 features; without it, scores the decoded result) -> data/gold/D/floor_test.json. Bootstrap over speakers (LibriSpeech) / utterances (VBD)."""
import json, sys
import numpy as np
if "--prep" in sys.argv:  # writes data/gold/D/floor_test/{logmel_ref/*.npy, names.txt}: CleanMel-convention Mel (STFT 512/hop 128 Hann, power, 80 Slaney-norm Mel, ln, -3 dBFS peak gain) with floor 1e-10
    import librosa, soundfile as sf, torch                                  # then on the VM: espnet_asr_D.py ... wav_in /workspace/floor_test floor_test/names.txt res/floor_test.jsonl --kinds featpipe
    from pathlib import Path
    fb = torch.from_numpy(librosa.filters.mel(sr=16000, n_fft=512, n_mels=80, fmin=0, fmax=8000, htk=False, norm="slaney")).float(); win = torch.hann_window(512)
    O = Path("data/gold/D/floor_test"); (O / "logmel_ref").mkdir(parents=True, exist_ok=True)
    names = [n for n in open("data/silver/D/names_core.txt").read().split() if n.startswith(("clean__", "vbdclean__"))]
    for n in names:
        x, _ = sf.read(f"data/silver/D/wav_in/{n}.wav", dtype="float32"); g = 10 ** (-3 / 20) / np.abs(x).max()
        S = torch.stft(torch.from_numpy(x * g), 512, 128, 512, win, center=True, return_complex=True).abs() ** 2
        np.save(O / "logmel_ref" / f"{n}.npy", torch.log((fb @ S).clamp_min(1e-10)).numpy())
    (O / "names.txt").write_text("\n".join(names) + "\n"); print(len(names), "rows"); sys.exit()
sys.path.insert(0, "spikes")
from asr import edit_distance, normalizer_for
n = normalizer_for("en"); rng = np.random.default_rng(2); man = {json.loads(l)["id"]: json.loads(l) for l in open("data/silver/D/manifest.jsonl")}
M = {}
for l in open("data/gold/D/espnet_main.jsonl"): r = json.loads(l); M[r["name"]] = r
F = {json.loads(l)["name"]: json.loads(l)["featpipe"] for l in open("data/gold/D/vm_res/floor_test.jsonl")}
e = lambda name, h: edit_distance(n(man[name]["ref"]).split(), n(h).split()); w = lambda name: len(n(man[name]["ref"]).split())
out = {}
for grp, pre in (("LibriSpeech clean", "clean__"), ("VBD clean", "vbdclean__")):
    ids = sorted(i for i in F if i.startswith(pre) and "raw" in M[i] and "featpipe" in M[i])
    us = sorted({man[i]["speaker"] if pre == "clean__" else man[i]["utt"] for i in ids}); ix = {u: k for k, u in enumerate(us)}
    E = {k: np.zeros(len(us)) for k in ("raw", "floor1e-5", "floor1e-10")}; N = np.zeros(len(us))
    for i in ids:
        k = ix[man[i]["speaker"] if pre == "clean__" else man[i]["utt"]]; N[k] += w(i)
        E["raw"][k] += e(i, M[i]["raw"]); E["floor1e-5"][k] += e(i, M[i]["featpipe"]); E["floor1e-10"][k] += e(i, F[i])
    C = rng.multinomial(len(us), np.ones(len(us)) / len(us), size=10000).astype(float)
    for a, b in (("raw", None), ("floor1e-5", None), ("floor1e-10", None), ("floor1e-5", "raw"), ("floor1e-10", "raw"), ("floor1e-5", "floor1e-10")):
        f = (lambda c: (c @ E[a]) / (c @ N) - (c @ E[b]) / (c @ N)) if b else (lambda c: (c @ E[a]) / (c @ N)); bs = np.array([f(c) for c in C])
        out[f"{grp}|{a}" + (f"-{b}" if b else "")] = [100 * f(np.ones(len(us))), 100 * np.percentile(bs, 2.5), 100 * np.percentile(bs, 97.5)]
    out[f"{grp}|n"] = len(ids)
for k, v in out.items(): print(k, v if isinstance(v, int) else "%.1f [%.1f, %.1f]" % tuple(v))
json.dump(out, open("data/gold/D/floor_test.json", "w"), indent=1)
