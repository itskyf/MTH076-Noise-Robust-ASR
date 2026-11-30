"""Re-score saved separator hypotheses (data/gold/ms/TAG.json) and keep per-session speaker assignment (min-cpWER permutation).
Writes data/gold/ms/TAG.assignments.json: per session/system {errors, n_ref, cpwer, perm (ref i <- hyp perm[i]), hyp_streams}."""
import json, sys
from ms_metrics import score

for tag in sys.argv[1:]:
    g = json.load(open(f"data/gold/ms/{tag}.json")); out = {}
    for system, sessions in g["hyps"].items():
        _, rows = score(sessions)
        out[system] = {r["id"]: dict(r, hyps=sessions[r["id"]]) for r in rows}
    json.dump(out, open(f"data/gold/ms/{tag}.assignments.json", "w"), indent=1, ensure_ascii=False)
    sw = {s: sum(1 for r in v.values() if list(r["perm"]) != sorted(r["perm"])) for s, v in out.items()}
    print(tag, "sessions where stream order != ref order:", sw)
