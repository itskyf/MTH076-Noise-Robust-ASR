"""Representative failure cases (test split): transcripts per system + per-chunk local->cluster labels + diarization turns vs reference segments.
Usage: python3 experiments/C_pixit/cases.py [n_per_condition=1] -> data/gold/C/cases.md (picks the test session of each overlap with the median V0_auto cpWER, deterministic)."""
import json, sys
n = int(sys.argv[1]) if len(sys.argv) > 1 else 1
mix = {r["id"]: r for r in map(json.loads, open("data/silver/C/manifest.jsonl"))}; hy = json.load(open("data/gold/C/hyps.json"))
ps = {(r["system"], r["id"]): r for r in map(json.loads, open("data/gold/C/per_session_main.jsonl"))}; dg = {d["id"]: d for d in map(json.loads, open("data/gold/C/stage_diag.jsonl"))}
sep = {s["id"]: s for s in map(json.loads, open("data/silver/C/pixit_variants/V0_auto/sep_manifest.jsonl"))}
out = []
for c in ("overlap0_clean", "overlap20_clean", "overlap60_clean", "overlap100_clean"):
    ids = sorted([i for i, m in mix.items() if m["condition"] == c and m["split"] == "test"], key=lambda i: ps[("V0_auto", i)]["cpwer"])
    for i in ids[len(ids) // 2: len(ids) // 2 + n]:
        m = mix[i]; d = dg[i]; out.append(f"\n## {i}  (condition {c}, overlap ratio {m['overlap_ratio']}, dur {m['dur_s']} s)\n")
        out.append("Reference (official metadata): " + " || ".join(f"{k}: {t}" for k, t in zip(sorted(m['segments']), m['refs'])))
        out.append("Reference segments: " + "; ".join(f"{k}[{u['start']:.2f}-{u['stop']:.2f}]" for k, s in sorted(m['segments'].items()) for u in s))
        out.append("PixIT turns (V0_auto): " + "; ".join(f"{t[2]}[{t[0]:.2f}-{t[1]:.2f}]" for t in sep[i]["turns"]))
        out.append(f"auto clusters per chunk (rows: chunks every 0.5 s; cols: 3 local speakers; -2 = inactive): {d['auto_clusters']}\noracle local->ref map: {d['oracle_map']}")
        out.append(f"n_clusters={d['variants_dbg']['V0_auto'].get('n_clusters')} dummy_padded={d['variants_dbg']['V0_auto'].get('n_dummy_padded')} emb passing filter={d['n_emb_pass_filter']} active local={d['n_active_local']}")
        for s in ("V0_auto", "V1_k2", "V9_filt_sep", "V5_oracle_assign", "oracle_sources", "diar_only_oracle", "nemo_multitalker"):
            if i in hy.get(s, {}): out.append(f"- {s} (cpWER {100 * ps[(s, i)]['cpwer']:.0f}%): " + " || ".join(h if h else "<empty stream>" for h in hy[s][i]))
open("data/gold/C/cases.md", "w").write("\n".join(out) + "\n"); print("\n".join(out)[:4000])
