"""Figures for Track C from data/gold/C/metrics_main.json (test split) and data/gold/C/diag_summary_test.json.
Usage: data/envs/pya/bin/python experiments/C_pixit/figures.py [--tag main] -> experiments/C_pixit/figures/{waterfall,diagnostics,systems}.{png,pdf}"""
import argparse, json
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

ap = argparse.ArgumentParser(); ap.add_argument("--tag", default="main"); a = ap.parse_args()
M = json.load(open(f"data/gold/C/metrics_{a.tag}.json"))["test"]; D = json.load(open("data/gold/C/diag_summary_test.json"))
C = ["overlap0_clean", "overlap20_clean", "overlap60_clean", "overlap100_clean"]; L = ["0%", "20%", "60%", "100%"]
col = ["#4c78a8", "#f58518", "#54a24b", "#b279a2", "#e45756", "#72b7b2", "#9d755d"]


def bars(ax, systems, labels, title):
    w = 0.8 / len(systems)
    for k, s in enumerate(systems):
        v = np.array([100 * M["cpwer"][s][c]["value"] for c in C]); lo = np.array([100 * M["cpwer"][s][c]["lo"] for c in C]); hi = np.array([100 * M["cpwer"][s][c]["hi"] for c in C])
        ax.bar(np.arange(4) + k * w - 0.4 + w / 2, v, w, yerr=[v - lo, hi - v], color=col[k % len(col)], label=labels[k], capsize=1.5, error_kw=dict(lw=0.7))
    ax.set_xticks(range(4)); ax.set_xticklabels(L); ax.set_xlabel("nominal overlap (SparseLibriMix clean, test, n=12 mixtures per bar)"); ax.set_ylabel("cpWER %"); ax.set_title(title, fontsize=10); ax.legend(fontsize=7, ncol=2); ax.set_ylim(0, 105)


fig, ax = plt.subplots(figsize=(9, 4.2))
bars(ax, ["V0_auto", "V1_k2", "V5_oracle_assign", "V6_oracle_assign_oracle_act", "oracle_sources"], ["PixIT default (auto)", "oracle speaker count (k=2)", "oracle local->speaker assignment", "+ oracle activity mask", "oracle isolated sources (upper bound)"],
     "Failure-stage waterfall (oracle substitutions, Whisper-large-v3 fixed)")
fig.tight_layout(); [fig.savefig(f"experiments/C_pixit/figures/waterfall.{e}", dpi=200) for e in ("png", "pdf")]
fig, ax = plt.subplots(figsize=(9, 4.2))
bars(ax, ["V0_auto", "V8_filt_mix", "V9_filt_sep", "V10_filt_sep_k2", "V5_oracle_assign"], ["PixIT default", "A: count overlap frames in clustering filter", "A + B: separated-source embeddings", "A + B + oracle k=2", "oracle assignment"],
     "Reference-free interventions vs oracle assignment (A, B designed after the stage diagnostics)")
fig.tight_layout(); [fig.savefig(f"experiments/C_pixit/figures/interventions.{e}", dpi=200) for e in ("png", "pdf")]
fig, axs = plt.subplots(1, 3, figsize=(12, 3.6))
x = np.arange(4)
axs[0].plot(x, [D[c]["mix_cos_two_refs_same_chunk"] for c in C], "o-", label="mixture embeddings: two true speakers, same chunk", color=col[4]); axs[0].plot(x, [D[c]["sep_cos_two_refs_same_chunk"] for c in C], "s-", label="separated-source embeddings: same", color=col[0])
axs[0].plot(x, [D[c]["mix_cos_same_ref_across"] for c in C], "o--", label="mixture: same speaker, different chunks", color=col[4], alpha=.5); axs[0].plot(x, [D[c]["sep_cos_same_ref_across"] for c in C], "s--", label="separated: same speaker, other chunks", color=col[0], alpha=.5)
axs[0].set_ylabel("mean cosine similarity"); axs[0].set_title("(b) embeddings", fontsize=10); axs[0].legend(fontsize=6)
axs[1].bar(x - 0.2, [D[c]["emb_pass_filter_mean"] for c in C], 0.4, color=col[1], label="training embeddings kept by the 20%-single-speaker filter"); axs[1].bar(x + 0.2, [D[c]["active_local_mean"] for c in C], 0.4, color=col[5], label="active (chunk, local speaker) pairs")
axs[1].set_title("(c) clustering input per session", fontsize=10); axs[1].legend(fontsize=6)
axs[2].bar(x - 0.2, [D[c]["auto_session_one_cluster"] for c in C], 0.4, color=col[4], label="sessions clustered into ONE speaker (of 12)"); axs[2].bar(x + 0.2, [D[c]["V0_auto_dummy_sessions"] for c in C], 0.4, color=col[3], label="sessions with a zero 'dummy' stream (of 12)")
axs[2].set_title("(c,d) outcome", fontsize=10); axs[2].legend(fontsize=6)
for ax in axs: ax.set_xticks(x); ax.set_xticklabels(L); ax.set_xlabel("nominal overlap (test)")
fig.tight_layout(); [fig.savefig(f"experiments/C_pixit/figures/diagnostics.{e}", dpi=200) for e in ("png", "pdf")]
fig, ax = plt.subplots(figsize=(9, 4.2))
bars(ax, ["V0_auto", "V9_filt_sep", "diar_only_oracle", "nemo_multitalker", "mix_single"], ["PixIT default", "PixIT + A + B", "Whisper on mixture cut by oracle segments", "NeMo multitalker+Sortformer (different ASR)", "single stream (unattributed)"],
     "System-level comparison (different recognisers/diarisers for NeMo; descriptive)")
fig.tight_layout(); [fig.savefig(f"experiments/C_pixit/figures/systems.{e}", dpi=200) for e in ("png", "pdf")]
