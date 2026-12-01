"""Stage-wise instrumented + oracle-substituted replica of pyannote's SpeechSeparation.apply (PixIT, pyannote/speech-separation-ami-1.0).

Usage (repo root; token from env, never printed; models are in the HF cache):
  HF_HUB_OFFLINE=1 data/envs/pya/bin/python experiments/C_pixit/pixit_stages.py [--manifest data/silver/C/manifest.jsonl] [--limit N] [--variants a,b] [--check]
Outputs: data/silver/C/pixit_variants/<variant>/<sid>_src<k>.wav + sep_manifest.jsonl (id, streams, turns, n_streams),
         data/gold/C/stage_diag.jsonl (one row per session: per-stage instrumentation, see diag()), data/gold/C/local_sisdr.jsonl (per chunk x local source).
--check asserts that variant V0_auto reproduces pipe(file) (sources + diarization) bit-for-bit on every session.

Pipeline stages replicated (speech_separation.py, installed pyannote.audio 4.x): (a) segmentation+separation network on 5 s chunks, step 0.5 s -> local activity (C,F,3)
and local sources (C,80000,3); (b) per-(chunk,local speaker) ECAPA embedding of the MIXTURE crop weighted by the local activity mask (default) -- variant 'sepemb' uses the
separated local source instead (as in Kalda et al., DISPLACE 2024, Sec. 2.1.2); (c) agglomerative clustering of embeddings with >=20% single-speaker frames; (d) reconstruct(): per cluster, elementwise
np.max over the local sources assigned to it, Hamming-aggregated over chunks, zero 'dummy' sources padded when #speakers (from count) > #clusters; (e) leakage removal (mask
by dilated diarization) and per-stream peak normalisation. Oracle substitutions: assign='oracle' (local source -> reference speaker by Hungarian on chunk SI-SDR vs isolated
references), act='oracle' (mask by dilated reference activity instead of the pipeline's diarization), num_speakers=2.
"""
import argparse, json, os, sys, time
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
from pyannote.audio import Pipeline
from pyannote.audio.core.inference import Inference
from pyannote.audio.pipelines.utils.diarization import set_num_speakers
from pyannote.core import SlidingWindow, SlidingWindowFeature
from pyannote.audio.utils.signal import binarize
from scipy.ndimage import binary_dilation
from scipy.optimize import linear_sum_assignment

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "spikes"))
from sisdr import sisdr

SR = 16000
VARIANTS = {  # name -> kwargs for assemble()
    "V0_auto": dict(),                                                # pipeline default
    "V0_noleak": dict(leakage=False),                                 # leakage removal off
    "V1_k2": dict(num_speakers=2),                                    # oracle speaker count
    "V2_exclov": dict(exclude_overlap=True),                          # embeddings from non-overlapped frames only (code option)
    "V3_sepemb": dict(emb="separated"),                               # embeddings from separated sources (prior work: Kalda et al., DISPLACE 2024, Sec. 2.1.2)
    "V4_sepemb_k2": dict(emb="separated", num_speakers=2),
    "V5_oracle_assign": dict(assign="oracle"),                        # oracle local->reference speaker per chunk, pipeline stitching/masking
    "V6_oracle_assign_oracle_act": dict(assign="oracle", act="oracle"),
    "V7_oracle_assign_noleak": dict(assign="oracle", leakage=False),
    # added after the stage check showed that the 20%-single-speaker-frames filter (filter_embeddings) leaves ~2 training embeddings at 100% overlap:
    "V8_filt_mix": dict(filt="active"),                               # clustering trained on all sufficiently ACTIVE local speakers (overlap frames count), mixture embeddings
    "V9_filt_sep": dict(filt="active", emb="separated"),              # + embeddings from separated sources (B, prior work as above; A is ours: overlap-aware filter)
    "V10_filt_sep_k2": dict(filt="active", emb="separated", num_speakers=2),
    "V11_filt_mix_k2": dict(filt="active", num_speakers=2),
    # PixIT Sec. 2.2: clustering threshold delta is a dev-tuned inference hyper-parameter (pipeline default 0.68); sweep on DEV only (selection in score step), then one test evaluation
    # separation-quality check: the network output has arbitrary per-chunk gain (+27 dB vs mixture, probe); normalise each local source (chunk peak) before Hamming aggregation
    "V13_filt_sep_cnorm": dict(filt="active", emb="separated", cnorm=True),
    "V14_oracle_assign_cnorm": dict(assign="oracle", cnorm=True),
    # ASR collar dt of leakage removal (PixIT Sec. 2.2/Table 6, CHiME-8 ToTaTo Sec. 4: "additional ASR collar parameter dt", tuned separately); pipeline default 0.32 s
    **{f"V15_col{c}": dict(filt="active", emb="separated", asr_collar=c) for c in (0.0, 0.64, 1.0)},
    **{f"V12_th{t}": dict(filt="active", emb="separated", cl_threshold=t) for t in (0.8, 0.9, 1.0, 1.1, 1.2)},
}


def load_pipe():
    pipe = Pipeline.from_pretrained("pyannote/speech-separation-ami-1.0", token=os.environ.get("HF_TOKEN")).to(torch.device("cuda"))
    return pipe


def local_stage(pipe, wav):
    f = {"waveform": torch.from_numpy(wav)[None], "sample_rate": SR, "uri": "x"}
    seg, sep = pipe._segmentation(f)
    return f, seg, sep


def embed(pipe, f, binseg, sep, source, exclude_overlap):
    """(C,3,D) embeddings; source='mixture' uses pipeline code unchanged, 'separated' feeds each local source (peak-normalised) with the same activity mask."""
    if source == "mixture": return pipe.get_embeddings(f, binseg, exclude_overlap=exclude_overlap)
    C, Fr, K = binseg.data.shape; minf = -1
    out = np.zeros((C, K, pipe._embedding.dimension), dtype=np.float32)
    if exclude_overlap:
        minf = int(np.ceil(Fr * pipe._embedding.min_num_samples / (5.0 * SR)))
        clean = 1.0 * (binseg.data.sum(2, keepdims=True) < 2)
    for c in range(C):
        w = sep.data[c].T.copy(); w = w / (np.abs(w).max(1, keepdims=True) + 1e-8)  # (K,N)
        m = np.nan_to_num(binseg.data[c].T, nan=0.0).astype(np.float32)
        if exclude_overlap:
            cm = (binseg.data[c] * clean[c]).T.astype(np.float32)
            m = np.stack([cm[k] if cm[k].sum() > minf else m[k] for k in range(K)])
        out[c] = pipe._embedding(torch.from_numpy(w)[:, None, :].float(), masks=torch.from_numpy(m))
    return out


def ref_chunks(refs, seg_sw, n_chunks):
    """per chunk (R, 80000) crop of the isolated references (zero padded)."""
    n = int(round(seg_sw.duration * SR)); out = []
    for c in range(n_chunks):
        s0 = int(round(seg_sw[c].start * SR)); a = np.zeros((len(refs), n), np.float32)
        for r, x in enumerate(refs): seg = x[s0:s0 + n]; a[r, :len(seg)] = seg
        out.append(a)
    return out


def local_sisdr(sep, binseg, rc):
    """SI-SDR matrix per chunk (K local x R refs) of the local separated sources against the isolated references (oracle diagnostic); NaN where ref chunk is silent."""
    C, _, K = sep.data.shape; M = np.full((C, K, rc[0].shape[0]), np.nan, np.float32)
    for c in range(C):
        for r in range(M.shape[2]):
            ref = torch.from_numpy(rc[c][r])
            if float(ref.pow(2).mean()) < 1e-7: continue  # reference (almost) silent in this chunk
            for k in range(K): M[c, k, r] = sisdr(torch.from_numpy(sep.data[c, :, k].copy()), ref)
    return M


def oracle_clusters(M, binseg):
    """Hungarian local->ref assignment per chunk on SI-SDR; inactive local sources (-2); local sources not matched get -2."""
    C, K, R = M.shape; hard = -2 * np.ones((C, K), np.int8); active = binseg.data.sum(1) > 0
    for c in range(C):
        cost = np.nan_to_num(M[c], nan=-1e3); cost[~active[c]] = -1e3
        ks, rs = linear_sum_assignment(cost, maximize=True)
        for k, r in zip(ks, rs):
            if active[c, k] and not np.isnan(M[c, k, r]): hard[c, k] = r
    return hard


def ref_activity(segments, n_samples):
    a = np.zeros((len(segments), n_samples), np.int8)
    for i, spk in enumerate(sorted(segments)):
        for s in segments[spk]: a[i, int(s["start"] * SR):int(s["stop"] * SR)] = 1
    return a


def assemble(pipe, f, seg, sep, emb_cache, M=None, ref_act=None, *, emb="mixture", exclude_overlap=False, num_speakers=None, assign="auto", act="pipeline", leakage=True, filt="clean", cl_threshold=None, cnorm=False, asr_collar=None, info=None):
    """Replica of SpeechSeparation.apply with substitutions; returns (diarization Annotation, sources ndarray (T,n), debug dict)."""
    num_speakers, min_speakers, max_speakers = set_num_speakers(num_speakers=num_speakers, min_speakers=None, max_speakers=None)
    binseg = binarize(seg, onset=pipe.segmentation.threshold, initial_state=False)
    count = pipe.speaker_count(binseg, pipe._segmentation.model.receptive_field, warm_up=(0.0, 0.0))
    dbg = {}
    if np.nanmax(count.data) == 0.0: return None, None, dict(empty=True)
    key = (emb, exclude_overlap)
    if key not in emb_cache: emb_cache[key] = embed(pipe, f, binseg, sep, emb, exclude_overlap)
    embeddings = emb_cache[key]
    if assign == "oracle":
        hard_clusters = oracle_clusters(M, binseg); n_train = None
    else:
        orig_filter = pipe.clustering.filter_embeddings; orig_thr = pipe.clustering.threshold
        if cl_threshold is not None: pipe.clustering.threshold = cl_threshold
        if filt == "active":  # intervention: a local speaker is a training embedding if active in >=20% of the chunk frames (any overlap), instead of >=20% SINGLE-speaker frames
            def _flt(embeddings, segmentations=None, min_active_ratio=0.2):
                nfr = segmentations.data.shape[1]; act = segmentations.data.sum(1) >= min_active_ratio * nfr; valid = ~np.any(np.isnan(embeddings), axis=2)
                ci, si = np.where(act * valid); return embeddings[ci, si], ci, si
            pipe.clustering.filter_embeddings = _flt
        hard_clusters, _, _ = pipe.clustering(embeddings=embeddings.copy(), segmentations=binseg, num_clusters=num_speakers, min_clusters=min_speakers, max_clusters=max_speakers, file=f, frames=pipe._segmentation.model.receptive_field)
        pipe.clustering.filter_embeddings = orig_filter; pipe.clustering.threshold = orig_thr
    dbg["hard_clusters_raw"] = hard_clusters.copy()
    num_different_speakers = int(np.max(hard_clusters)) + 1
    count.data = np.minimum(count.data, max_speakers).astype(np.int8)
    inactive = np.sum(binseg.data, axis=1) == 0
    hard_clusters[inactive] = -2
    discrete = pipe.reconstruct(seg, hard_clusters, count)
    discrete = pipe.to_diarization(discrete, count)
    active_speakers = np.sum(discrete, axis=0) > 0
    active_idx = np.where(active_speakers)[0]
    discrete.data = discrete.data[:, active_speakers]
    _, n_spk = discrete.data.shape
    if cnorm:
        sep = SlidingWindowFeature(sep.data / (np.abs(sep.data).max(1, keepdims=True) + 1e-8), sep.sliding_window)
    clustered_sep = pipe.reconstruct(sep, hard_clusters, count)
    fd = sep.sliding_window.duration / sep.data.shape[1]
    frames = SlidingWindow(step=fd, duration=2 * fd)
    sources = Inference.aggregate(clustered_sep, frames=frames, hamming=True, missing=0.0, skip_average=True)
    _, n_src = sources.data.shape
    dbg.update(n_clusters=num_different_speakers, n_diar_speakers=int(n_spk), n_sources_before_pad=int(n_src), n_dummy_padded=int(max(0, n_spk - n_src)))
    sources.data = np.pad(sources.data, ((0, 0), (0, max(0, n_spk - n_src))))
    sources.data = sources.data[:, active_speakers]
    if leakage:
        col = pipe.separation.asr_collar if asr_collar is None else asr_collar
        cf = int(pipe._segmentation.model.num_frames(round(col * SR)))
        if act == "oracle":
            T = sources.data.shape[0]; m = np.zeros_like(sources.data)
            cfs = int(round(pipe.separation.asr_collar * SR))
            for j, cid in enumerate(active_idx):
                if cid < ref_act.shape[0]:
                    a = np.zeros(T, bool); L = min(T, ref_act.shape[1]); a[:L] = ref_act[cid][:L] > 0
                    m[:, j] = binary_dilation(a, [True] * (2 * cfs))
            sources.data = sources.data * m
        else:
            dil = np.zeros_like(discrete.data)
            for i in range(n_spk):
                dil.T[i] = (binary_dilation(discrete.data.T[i] != 0, [True] * (2 * cf)) if cf > 0 else (discrete.data.T[i] != 0)).astype(np.int8)  # cf = 0: no dilation (the original code would fail for asr_collar = 0)
            dil = SlidingWindowFeature(dil, discrete.sliding_window)
            sources.data = sources.data * dil.align(sources).data
    dbg["peak_before_norm"] = [float(x) for x in np.abs(sources.data).max(0)]
    sources.data = sources.data / (np.max(np.abs(sources.data), axis=0, keepdims=True) + 1e-8)
    diarization = pipe.to_annotation(discrete, min_duration_on=0.0, min_duration_off=pipe.segmentation.min_duration_off)
    diarization.uri = f["uri"]
    mapping = {l: e for l, e in zip(diarization.labels(), pipe.classes())}
    diarization = diarization.rename_labels(mapping=mapping)
    inv = {l: i for i, l in mapping.items()}
    sources.data = sources.data[:, [inv[l] for l in diarization.labels()]]
    dbg["cluster_ids_out"] = [int(active_idx[inv[l]]) for l in diarization.labels()]
    return diarization, sources.data.astype(np.float32), dbg


def cos(a, b): return float(a @ b / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-9))


def diag(pipe, seg, sep, M, emb_cache, auto_hard, refs_n):
    """Per-session instrumentation: local activity/sources, embeddings (mixture vs separated), clustering outcome, collapse/permutation flips (oracle-referenced)."""
    binseg = binarize(seg, onset=pipe.segmentation.threshold, initial_state=False); C, Fr, K = binseg.data.shape
    orc = oracle_clusters(M, binseg); count = pipe.speaker_count(binseg, pipe._segmentation.model.receptive_field, warm_up=(0.0, 0.0))
    d = dict(n_chunks=C, local_active_per_chunk=(binseg.data.sum(1) > 0).sum(1).tolist(), frame_count_max=int(count.data.max()), frame_count_frac_ge2=float((count.data[:, 0] >= 2).mean()))
    clean = binseg.data.sum(2, keepdims=True) == 1; ncl = (binseg.data * clean).sum(1); passes = ncl >= 0.2 * Fr
    d["n_emb_pass_filter"] = int(passes.sum()); d["n_active_local"] = int((binseg.data.sum(1) > 0).sum())
    d["oracle_map"] = orc.tolist(); d["auto_clusters"] = auto_hard.tolist()
    # chunks where both reference speakers are covered by distinct active local sources
    both = [c for c in range(C) if set(orc[c][orc[c] >= 0].tolist()) == set(range(refs_n))]
    d["n_chunks_both_refs_active"] = len(both)
    for name, key in (("mix", ("mixture", False)), ("sep", ("separated", False))):
        if key not in emb_cache: continue
        E = emb_cache[key]; same_chunk = []; same_ref = []; diff_ref = []
        for c in both:
            e = {int(orc[c, k]): E[c, k] for k in range(K) if orc[c, k] >= 0}; same_chunk.append(cos(e[0], e[1]))
        for i, c in enumerate(both):
            for c2 in both[i + 1:]:
                e1 = {int(orc[c, k]): E[c, k] for k in range(K) if orc[c, k] >= 0}; e2 = {int(orc[c2, k]): E[c2, k] for k in range(K) if orc[c2, k] >= 0}
                same_ref += [cos(e1[0], e2[0]), cos(e1[1], e2[1])]; diff_ref += [cos(e1[0], e2[1]), cos(e1[1], e2[0])]
        d[f"emb_{name}"] = dict(cos_two_refs_same_chunk=float(np.mean(same_chunk)) if same_chunk else None, cos_same_ref_across_chunks=float(np.mean(same_ref)) if same_ref else None,
                                cos_diff_ref_across_chunks=float(np.mean(diff_ref)) if diff_ref else None)
    # collapse / permutation consistency of an automatic clustering vs the oracle map (only on chunks with both refs active)
    def summarize(h):
        col = flip = ok = 0; maps = []
        for c in both:
            cl = {int(orc[c, k]): int(h[c, k]) for k in range(K) if orc[c, k] >= 0}
            if cl[0] == cl[1]: col += 1
            else: maps.append((cl[0], cl[1]))
        if maps:
            maj = max(set(maps), key=maps.count); ok = sum(m == maj for m in maps); flip = len(maps) - ok
        return dict(n_both=len(both), collapsed=col, consistent=ok, inconsistent_perm=flip, n_clusters=int(h[h >= 0].max()) + 1 if (h >= 0).any() else 0)
    d["auto_vs_oracle"] = summarize(auto_hard)
    return d


def write_stream(path, x): sf.write(path, x, SR, subtype="FLOAT"); return str(path)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--manifest", default="data/silver/C/manifest.jsonl"); ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--variants", default=",".join(VARIANTS)); ap.add_argument("--check", action="store_true"); ap.add_argument("--out", default="data/silver/C/pixit_variants"); ap.add_argument("--gold-suffix", default="")
    a = ap.parse_args(); variants = a.variants.split(",")
    rows = [r for r in map(json.loads, open(a.manifest)) if r["task"] == "mix"]
    if a.limit: rows = rows[:a.limit]
    pipe = load_pipe(); out = Path(a.out); gold = Path("data/gold/C"); gold.mkdir(parents=True, exist_ok=True)
    for v in variants: (out / v).mkdir(parents=True, exist_ok=True)
    man = {v: [] for v in variants}; fd = open(gold / f"stage_diag{a.gold_suffix}.jsonl", "w"); fl = open(gold / f"local_sisdr{a.gold_suffix}.jsonl", "w")
    t00 = time.perf_counter()
    for i, r in enumerate(rows):
        wav = sf.read(r["audio"], dtype="float32")[0]; refs = [sf.read(p, dtype="float32")[0] for p in r["sources"]] if r.get("sources") else None; sid = r["id"].replace("/", "__")
        f, seg, sep = local_stage(pipe, wav); M = ra = None
        if refs:
            rc = ref_chunks(refs, seg.sliding_window, seg.data.shape[0]); M = local_sisdr(sep, binarize(seg, onset=pipe.segmentation.threshold, initial_state=False), rc); ra = ref_activity(r["segments"], len(wav))
        cache = {}; auto_hard = None; dbgs = {}
        for v in variants:
            kw = dict(VARIANTS[v])
            if refs is None and (kw.get("assign") == "oracle" or kw.get("act") == "oracle"): continue
            t0 = time.perf_counter(); dia, src, dbg = assemble(pipe, f, seg, sep, cache, M, ra, **kw); dbgs[v] = {k: (x.tolist() if isinstance(x, np.ndarray) else x) for k, x in dbg.items() if k != "hard_clusters_raw"}
            if v == "V0_auto": auto_hard = dbg["hard_clusters_raw"]
            if src is None: src = np.zeros((len(wav), 1), np.float32); turns = []
            else: turns = [[round(t.start, 3), round(t.end, 3), s] for t, _, s in dia.itertracks(yield_label=True)]
            if a.check and v == "V0_auto":
                d0, s0 = pipe({"waveform": torch.from_numpy(wav)[None], "sample_rate": SR, "uri": "x"})
                assert d0.to_rttm() == dia.to_rttm() if hasattr(d0, "to_rttm") else True
                assert np.array_equal(np.asarray(s0.data, np.float32), src), f"replica != pipeline for {sid}: {np.abs(np.asarray(s0.data) - src).max()}"
            paths = [write_stream(out / v / f"{sid}_src{k}.wav", src[:, k]) for k in range(src.shape[1])]
            man[v].append(dict(id=r["id"], streams=paths, n_streams=src.shape[1], len_in=len(wav), len_out=src.shape[0], turns=turns, sec=time.perf_counter() - t0, dbg=dbgs[v]))
        if refs is None: print(f"[{i + 1}/{len(rows)}] {r['id']} {time.perf_counter() - t00:.0f}s (no refs: no diag)", flush=True); continue
        d = diag(pipe, seg, sep, M, cache, auto_hard if auto_hard is not None else np.zeros(seg.data.shape[::2], np.int8), len(refs))
        d.update(id=r["id"], condition=r["condition"], split=r["split"], variants_dbg=dbgs); fd.write(json.dumps(d) + "\n"); fd.flush()
        fl.write(json.dumps(dict(id=r["id"], condition=r["condition"], split=r["split"], sisdr=np.nan_to_num(M, nan=-999).tolist(), active=(binarize(seg, onset=pipe.segmentation.threshold, initial_state=False).data.sum(1) > 0).tolist())) + "\n")
        print(f"[{i + 1}/{len(rows)}] {r['id']} {time.perf_counter() - t00:.0f}s", flush=True)
    for v in variants: (out / v / "sep_manifest.jsonl").write_text("\n".join(json.dumps(x) for x in man[v]) + "\n")


if __name__ == "__main__":
    main()
