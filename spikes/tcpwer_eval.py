"""cpWER and tcpWER (MeetEval 0.4.3) from hypotheses with *actual* timestamps (NeMo SegLST; Whisper segment timestamps from ms_asr_ts.py), same normaliser on ref/hyp.
Reference timing: sparselibrimix = official metadata sub-utterance segments; synthetic mixtures/compound = [start_s, start_s+dur_s] of each source utterance (known by construction);
AMI = manifest SegLST (forced-aligned word timings merged into runs). tcpWER collars are reported as given (default 5 s and 1 s). Hyp timing is never derived from the reference.
Run with data/envs/me/bin/python:  python spikes/tcpwer_eval.py REF_MANIFEST HYP_SEGLST [HYP_SEGLST ...] [--collars 5,1]"""
import json, sys
from collections import defaultdict

sys.path.insert(0, "spikes")
from meeteval.io import SegLST
from meeteval.wer.api import cpwer, tcpwer

from asr import normalizer_for

norm = normalizer_for("en"); N = lambda s: " ".join(norm(s).split())
args = [a for a in sys.argv[1:] if not a.startswith("--")]; collars = [float(c) for c in next((a.split("=")[1] for a in sys.argv if a.startswith("--collars=")), "5,1").split(",")]
ref_manifest, hyp_files = args[0], args[1:]


def ref_segments(m):
    sid = m["id"]; out = []
    if m.get("segments"):  # sparselibrimix official metadata
        for spk, segs in m["segments"].items():
            for s in segs: out.append(dict(session_id=sid, speaker=spk, start_time=s["start"], end_time=s["stop"], words=N(" ".join(s["words"]))))
    elif m.get("seglst"):  # AMI
        for s in json.load(open(m["seglst"])): out.append(dict(session_id=sid, speaker=s["speaker"], start_time=s["start_time"], end_time=s["end_time"], words=N(s["words"])))
    else:
        for k, (t, st, du) in enumerate(zip(m["refs"], m["starts_s"], m["durs_s"])): out.append(dict(session_id=sid, speaker=f"r{k}", start_time=st, end_time=st + du, words=N(t)))
    return out


mans = [m for m in map(json.loads, open(ref_manifest)) if m["task"] in ("mix", "ami_excerpt")]
keys = lambda m: {m["id"], m["id"].removeprefix("mix/"), m["id"].removeprefix("mix/").replace("/", "__"), m["id"].removeprefix("mix/").replace("/", "__") + "_mix", m["id"].removeprefix("mix/") + "_mix"}
for hf in hyp_files:
    hyp = json.load(open(hf)); by = defaultdict(list)
    for s in hyp: by[s["session_id"]].append(s)
    agg = defaultdict(lambda: defaultdict(lambda: [0, 0])); n = 0; missing = []
    for m in mans:
        hs = next((by[k] for k in keys(m) if k in by), None)
        if hs is None: hs = [dict(speaker="none", start_time=0.0, end_time=1.0, words="")]; missing.append(m["id"])  # system produced no output for this session: scored as all deletions
        n += 1; ref = SegLST(ref_segments(m)); h = SegLST([dict(session_id=m["id"], speaker=s["speaker"], start_time=s["start_time"], end_time=s["end_time"], words=N(s["words"])) for s in hs])
        e = cpwer(ref, h)[m["id"]]; agg[m["condition"]]["cpWER"][0] += e.errors; agg[m["condition"]]["cpWER"][1] += e.length
        for c in collars:
            e = tcpwer(ref, h, collar=c)[m["id"]]; agg[m["condition"]][f"tcpWER@{c:g}s"][0] += e.errors; agg[m["condition"]][f"tcpWER@{c:g}s"][1] += e.length
    print(hf, "sessions scored:", n, "| sessions with NO system output (counted as all-deletion):", missing)
    for c, d in sorted(agg.items()): print("  ", c, {k: f"{100 * v[0] / max(v[1], 1):.1f}%" for k, v in d.items()}, "words", d["cpWER"][1])
    import os; os.makedirs("data/gold/ms/metrics", exist_ok=True)
    json.dump(dict(hyp=hf, ref_manifest=ref_manifest, collars=collars, sessions=n, no_output=missing, per_condition={c: {k: dict(errors=v[0], length=v[1]) for k, v in d.items()} for c, d in agg.items()},
                   note="MeetEval warns when mean word length > collar: with ~5-8 s per speaker segment a 5 s collar is uninformative (tcpWER@5s ~= cpWER)"),
              open("data/gold/ms/metrics/tcpwer_" + os.path.basename(hf).replace(".json", "") + "__" + os.path.basename(os.path.dirname(ref_manifest)) + ".json", "w"), indent=1)
