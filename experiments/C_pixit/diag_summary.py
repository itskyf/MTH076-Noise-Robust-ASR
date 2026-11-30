"""Aggregate the stage instrumentation (data/gold/C/stage_diag.jsonl, local_sisdr.jsonl, variant manifests) into per-overlap tables = failure-stage localisation.
Usage: data/envs/pya/bin/python experiments/C_pixit/diag_summary.py [--split test|all]  -> data/gold/C/diag_summary.json + data/gold/C/diag_tables.md
Stage (a) local network: chunk-level matched SI-SDR of local sources (oracle diagnostic, vs isolated refs) next to the mixture-as-estimate SI-SDR of the same chunk (chunks with both refs active);
stage (b) embeddings: cosine between the two true speakers' embeddings in the same chunk (mixture vs separated-source embeddings) vs same-speaker-across-chunk cosine;
stage (c) clustering: #clusters vs 2, share of chunks (both refs active) whose two speakers fall in the SAME cluster (collapse) or flip the global permutation;
stage (d) dummy padding / zero streams; (e) final streams. All reference-using quantities are oracle/diagnostic."""
import argparse, json, sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import soundfile as sf
import torch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "spikes"))
from sisdr import sisdr

ap = argparse.ArgumentParser(); ap.add_argument("--split", default="test"); ap.add_argument("--manifest", default="data/silver/C/manifest.jsonl"); a = ap.parse_args()
mix = {r["id"]: r for r in map(json.loads, open(a.manifest)) if r["task"] == "mix"}
dg = {d["id"]: d for d in map(json.loads, open("data/gold/C/stage_diag.jsonl"))}; ls = {d["id"]: d for d in map(json.loads, open("data/gold/C/local_sisdr.jsonl"))}
CONDS = ["overlap0_clean", "overlap20_clean", "overlap60_clean", "overlap100_clean"]; R = defaultdict(lambda: defaultdict(list))
for i, m in mix.items():
    if a.split != "all" and m["split"] != a.split: continue
    d, l, c = dg[i], ls[i], m["condition"]; M = np.array(l["sisdr"]); M[M < -900] = np.nan; om = np.array(d["oracle_map"]); C = M.shape[0]
    wav = torch.as_tensor(sf.read(m["audio"], dtype="float32")[0]); refs = [torch.as_tensor(sf.read(p, dtype="float32")[0]) for p in m["sources"]]
    for ch in range(C):
        if not {0, 1} <= set(om[ch][om[ch] >= 0].tolist()): continue
        sd = [M[ch, int(np.where(om[ch] == r)[0][0]), r] for r in (0, 1)]; s0 = int(round(ch * 0.5 * 16000)); n = 80000
        mc = wav[s0:s0 + n]; bm = [sisdr(mc, r[s0:s0 + n]) for r in refs] if len(mc) == n else [np.nan, np.nan]
        R[c]["local_matched_sisdr"] += sd; R[c]["mix_sisdr_same_chunk"] += bm
    R[c]["n_chunks"].append(d["n_chunks"]); R[c]["n_chunks_both"].append(d["n_chunks_both_refs_active"]); R[c]["n_emb_pass"].append(d["n_emb_pass_filter"]); R[c]["n_active_local"].append(d["n_active_local"])
    R[c]["frame_count_ge2"].append(d["frame_count_frac_ge2"])
    for k in ("mix", "sep"):
        e = d.get(f"emb_{k}") or {}
        for kk in ("cos_two_refs_same_chunk", "cos_same_ref_across_chunks", "cos_diff_ref_across_chunks"):
            if e.get(kk) is not None: R[c][f"{k}_{kk}"].append(e[kk])
    av = d["auto_vs_oracle"]; R[c]["auto_n_clusters"].append(av["n_clusters"]); R[c]["auto_collapsed"].append(av["collapsed"]); R[c]["auto_consistent"].append(av["consistent"]); R[c]["auto_flip"].append(av["inconsistent_perm"]); R[c]["auto_nboth"].append(av["n_both"])
    for v in ("V0_auto", "V1_k2", "V3_sepemb", "V4_sepemb_k2"):
        dv = d["variants_dbg"][v]; R[c][f"{v}_n_clusters"].append(dv.get("n_clusters", 0)); R[c][f"{v}_dummy"].append(dv.get("n_dummy_padded", 0)); R[c][f"{v}_n_streams"].append(len(dv.get("cluster_ids_out", [])))
        R[c][f"{v}_collapse_session"].append(int(dv.get("n_clusters", 0) < 2))
S = {}
for c in CONDS:
    r = R[c]; f = lambda k: (round(float(np.nanmean(r[k])), 3) if r[k] else None)
    nb = max(sum(r["auto_nboth"]), 1)
    S[c] = dict(n_sessions=len(r["n_chunks"]), chunks_total=int(sum(r["n_chunks"])), chunks_both_refs_active=int(sum(r["n_chunks_both"])), frame_frac_count_ge2=f("frame_count_ge2"),
                local_matched_sisdr_mean=f("local_matched_sisdr"), local_matched_sisdr_median=round(float(np.nanmedian(r["local_matched_sisdr"])), 2) if r["local_matched_sisdr"] else None,
                mix_sisdr_same_chunk_mean=f("mix_sisdr_same_chunk"), emb_pass_filter_mean=f("n_emb_pass"), active_local_mean=f("n_active_local"),
                mix_cos_two_refs_same_chunk=f("mix_cos_two_refs_same_chunk"), mix_cos_same_ref_across=f("mix_cos_same_ref_across_chunks"), mix_cos_diff_ref_across=f("mix_cos_diff_ref_across_chunks"),
                sep_cos_two_refs_same_chunk=f("sep_cos_two_refs_same_chunk"), sep_cos_same_ref_across=f("sep_cos_same_ref_across_chunks"), sep_cos_diff_ref_across=f("sep_cos_diff_ref_across_chunks"),
                auto_clusters_dist={int(k): int(v) for k, v in zip(*np.unique(r["V0_auto_n_clusters"], return_counts=True))}, auto_session_one_cluster=int(sum(r["V0_auto_collapse_session"])),
                auto_chunk_collapse_frac=round(sum(r["auto_collapsed"]) / nb, 3), auto_chunk_perm_flip_frac=round(sum(r["auto_flip"]) / nb, 3), auto_chunk_consistent_frac=round(sum(r["auto_consistent"]) / nb, 3))
    for v in ("V0_auto", "V1_k2", "V3_sepemb", "V4_sepemb_k2"):
        S[c][f"{v}_dummy_sessions"] = int(sum(x > 0 for x in r[f"{v}_dummy"])); S[c][f"{v}_streams_dist"] = {int(k): int(x) for k, x in zip(*np.unique(r[f"{v}_n_streams"], return_counts=True))}
        S[c][f"{v}_clusters_dist"] = {int(k): int(x) for k, x in zip(*np.unique(r[f"{v}_n_clusters"], return_counts=True))}
Path("data/gold/C/diag_summary.json").write_text(json.dumps(S, indent=1))
keys = list(next(iter(S.values())).keys()); md = [f"split={a.split}\n", "| quantity | " + " | ".join(CONDS) + " |", "|---|" + "---|" * 4]
for k in keys: md.append(f"| {k} | " + " | ".join(str(S[c][k]) for c in CONDS) + " |")
Path("data/gold/C/diag_tables.md").write_text("\n".join(md) + "\n"); print("\n".join(md))
