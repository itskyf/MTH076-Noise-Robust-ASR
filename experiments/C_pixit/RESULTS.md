# Track C - PixIT: where does speaker information get lost between local separation and speaker-attributed ASR?

Labels: **observed** (measured here, no reference used), **oracle** (uses references/labels), **paper-reported** (with source), **hypothesis**. All numbers are cpWER % with Whisper-large-v3 (bf16, greedy) fixed for every row, unless stated. CIs are 95% bootstrap over mixtures (10k resamples, stratified by overlap level; each mixture is a cluster). n = 12 mixtures per overlap level and set; where a CI contains 0 the difference is "not distinguishable".

## 1. Problem, basis, and alignment with the papers
**Question.** PixIT returns per-speaker sources and a diarization for a whole recording. Earlier spikes (2 sessions per condition) showed one stream containing both speakers plus an exactly-zero stream at full overlap, although the network separates inside a 5 s chunk. Where, and why, is speaker information lost between local separation and the final speaker-attributed transcript?

**Sources and what each one reports.**
- *PixIT* (Kalda et al., Odyssey 2024, arXiv 2403.02288; paper-reported statements below are from my reading of the HTML version): joint diarization (permutation-invariant) + MixIT separation training with a capped number of speakers (Sec. 2.1); 5 s windows, 500 ms step, K_max = 3 local speakers (Sec. 3.3); inference (Sec. 2.2): binarised activations, **ECAPA-TDNN embeddings of each speaker's active regions in the original audio**, agglomerative clustering (threshold delta), leakage removal (zero a source when its speaker is inactive within +-dt; Table 5 reports it lowers cpWER on AMI-SDM, Table 6 the dt/lambda settings).
- *ToTaTo CHiME-8 system description* (Kalda et al., CHiME-8 2024, file `data/bronze/kalda24_chime.pdf`, 3 pages). Reports: Sec. 3.2 the PixIT-based diarization model has **6 output sources instead of 3**, is trained on a compound of AMI-SDM, the NOTSOFAR train set and voice-converted data, and its joint inference hyper-parameters are tuned on dev; Sec. 4 PixIT is used for continuous speech separation, the file-level separated sources being used directly as speaker-attributed streams ("speaker attribution requires no additional diarization"), with an additional **ASR collar dt** tuned separately; Table 1 (tcpWER %, dev / eval): pixit-whisper (separated streams, no diarization) 39.8 / 41.2, whisper-pixit (PixIT diarization, Whisper on the mixture) 38.7 / 43.9, whisper-nemo 37.6 / 42.4, baseline 45.8 / 41.4. Sec. 3.1 mentions speechbrain ECAPA-TDNN embeddings only for its *separate* SseRiouSs diarizer. It reports **no** ablation of the stitching embedding source, of overlap handling in clustering, of leakage removal or of the number of speakers.
- *DISPLACE 2024 system description* (Kalda, Alumäe, Lebourdais, Bredin, Baroudi, Marxer; Interspeech 2024, doi 10.21437/Interspeech.2024-2462; read in full on 2026-12-01): Sec. 2.1.2 uses the **separated sources of the joint PixIT model for speaker-embedding extraction instead of the original audio**, motivated by the extra information in overlapped regions, and names the downside that separation outputs can contain artifacts the embedding model has not seen. Table 1 (and Sec. 2.2 text: 30.1% -> 29.4%): DER 30.05 -> 29.44 on the DISPLACE Track 1 evaluation set (its own protocol; not comparable with the cpWER here). **Direct prior work for change B (embeddings from separated sources, V3/V9); our B is a re-implementation on the pretrained pipeline, not a novel idea.** Change A (training embeddings = speakers active in >= 20% of the chunk frames, overlap included) is not in that paper: the single-speaker >= 20% rule is the default of pyannote's `filter_embeddings` (code default; PixIT Sec. 2.2 only says embeddings come from the speaker's active regions in the original audio), and we found no prior statement about changing it (not a novelty claim). Demo labels: "cấu hình mặc định" = V0, "điều chỉnh gom cụm" = V9.
- *ToTaTo journal paper* ("Design choices for PixIT-based speaker-attributed ASR: Team ToTaTo at the NOTSOFAR-1 challenge", Comput. Speech Lang. 2025, doi 10.1016/j.csl.2025.101824): **not accessible** (Elsevier redirect, HAL access-denied page, not on arXiv). Nothing below is attributed to it.

**Alignment of each design choice** (checkpoint used: `pyannote/speech-separation-ami-1.0`, pyannote.audio 4.x `SpeechSeparation`):

| design choice | paper-reported | checkpoint / code | observed here | relation |
|---|---|---|---|---|
| stitching embedding source | PixIT Sec. 2.2: ECAPA on the original audio of each speaker's active region; CHiME-8: not reported for PixIT | mixture crop weighted by the local activity mask (`embedding_exclude_overlap` option, default off); no switch for separated sources | cosine between the two true speakers' embeddings rises 0.12 -> 0.73 with overlap (Table 2) | fix B (embed the separated sources) **departs from PixIT Sec. 2.2 and extends the CHiME-8 description**, which is silent on this; neither paper supports or contradicts it |
| which local speakers feed the clusterer | not reported | `filter_embeddings`: only speakers with >= 20% *single-speaker* frames (pyannote 3.1 implementation detail) | 1.9 training embeddings per session at 100% overlap -> one cluster (Table 2) | fix A (count overlap frames) **extends** both papers: it addresses a pipeline detail neither describes |
| leakage removal / ASR collar dt | PixIT Sec. 2.2, Table 5; CHiME-8 Sec. 4: dt tuned separately (no values given) | `separation.leakage_removal`, `asr_collar` = 0.32 s | removal off: 0%-overlap cpWER 21.7 -> 50.4, no effect at 60-100%; collar 0 / 0.32: no difference (Sec. 5.4) | consistent with PixIT Table 5 direction; dt tuning gives nothing here |
| number of output sources / speakers | PixIT K_max = 3 (Sec. 3.3); CHiME-8 Sec. 3.2: 6 sources (own retrained model) | 3 local sources (fixed) | mixtures have <= 2 speakers, 3 slots suffice; a 6-source model cannot be tested with this checkpoint | not testable; `num_speakers = 2` oracle tested (Sec. 5.1) |
| chunking, clustering threshold | PixIT 5 s / 0.5 s step, delta tuned on dev; CHiME-8: tuned on dev | 5 s / 0.5 s, centroid linkage, delta = 0.68 | delta sweep: dev cannot select (Sec. 5.4) | consistent; second-order |
| separated streams as speaker streams vs diarization + ASR on the mixture | CHiME-8 Table 1: eval 41.2 (streams) vs 43.9 (diarization + mixture), but dev 39.8 vs 38.7: mixed, differences <= 3 pp, no CIs | both implemented here | default PixIT streams are no better than diarization-only ASR at high overlap; with fixes A + B they are far better at 60-100% overlap and worse at 0% (Sec. 6) | extends: the benefit of separated streams depends on the stitching being right and on the overlap level |

**Pipeline mechanics read from `speech_separation.py`:** binarised activity threshold 0.82; `reconstruct()` merges all local sources assigned to one cluster by elementwise `np.max`; Hamming-weighted overlap-add; zero "dummy" sources are padded when the frame-level speaker count exceeds the number of clusters; leakage removal; per-stream peak normalisation; clustering threshold 0.68, centroid linkage, min cluster size 15.

## 2. Data, metrics, setup
- Audio: SparseLibriMix (popcornell/SparseLibriMix commit 7ad4fe6), **official unmodified `make_mixtures.py` and official metadata**, LibriSpeech test-clean, clean variant (no WHAM), 16 kHz. `prep_c.py` -> `data/silver/C/manifest.jsonl`, `split.json`.
- Main set: 64 mixtures, 16 per nominal overlap {0, 20, 60, 100}%. Dev/test split **by speaker** (12 dev speakers: 4 mixtures per overlap; 28 test speakers: 12 per overlap). Every LibriSpeech utterance appearing in any old spike manifest (180) and mix_0000001/2 are excluded at the source-utterance level (0 of the 128 selected utterances appear there). Achieved overlap (metadata): 0.00 / 0.16 / 0.48 / 0.57; SIR about -2 to 0 dB; mean duration 8.7 / 7.1 / 6.1 / 6.1 s (many sessions are 1-3 chunks long).
- **Frozen confirmation set** (`prep_c.py --confirm`): seed 1, 12 further mixtures per overlap (48), excluding all utterances of the main set, the old manifests and mix_0000001/2 (0 overlap verified). Speakers repeat (all 40 test-clean speakers are eligible; the main set already used all of them): only new utterances/mixtures are guaranteed. Settings were fixed before it was run; it was scored once per setting.
- Metrics: cpWER (`spikes/ms_metrics.cpwer`, identical error counts to MeetEval 0.4.3 on all 64 sessions x 25 systems, `data/gold/C/meeteval_check.json`); DER (pyannote.metrics, collar 0.25 s, overlap included, whole-file UEM, official-metadata segments); SI-SDR/SI-SDRi (whole file, best permutation, reference = isolated official sources). tcpWER not computed.
- Whisper: exactly-zero streams get an empty hypothesis (Whisper hallucinates on digital silence).
- Local runs used `data/envs/pya` (patched pyannote.audio and HF-cached models), `data/envs/me` (MeetEval), `data/envs/nemo` and `data/envs/prep` (pyloudnorm). One local RTX 5060 8 GB, one model at a time. [Environment setup](../environments/README.md)

### Re-run commands (repo root)
```
data/envs/prep/bin/python experiments/C_pixit/prep_c.py                     # main set;  add --confirm for the confirmation set
HF_HUB_OFFLINE=1 data/envs/pya/bin/python experiments/C_pixit/pixit_stages.py --check   # variants V0..V11 (asserts bit-exact vs pipe(file))
HF_HUB_OFFLINE=1 data/envs/pya/bin/python experiments/C_pixit/pixit_stages.py --variants V12_th0.8,V12_th0.9,V12_th1.0,V12_th1.1,V12_th1.2 --gold-suffix _th   # likewise V13/V14 (_cn), V15 collar (--manifest data/silver/C/manifest_dev.jsonl)
data/envs/pya/bin/python experiments/C_pixit/asr_c.py --baselines           # Whisper on all systems (add --variants for later variants)
bash experiments/C_pixit/run_nemo.sh && data/envs/pya/bin/python experiments/C_pixit/nemo_import.py
data/envs/pya/bin/python experiments/C_pixit/score_c.py --tag main           # tables_main.md, metrics_main.json
data/envs/pya/bin/python experiments/C_pixit/diag_summary.py --split test    # Table 2
data/envs/me/bin/python experiments/C_pixit/meeteval_check_c.py; data/envs/pya/bin/python experiments/C_pixit/stitch_check.py
data/envs/pya/bin/python experiments/C_pixit/figures.py; python3 experiments/C_pixit/cases.py
# confirmation set: pixit_stages.py/asr_c.py/score_c.py with --manifest data/silver/C_confirm/manifest.jsonl --out/--vdir data/silver/C_confirm/variants --hyps/--out data/gold/C/hyps_confirm.json --tag confirm --splits confirm --primary confirm
# noisy variant: prep_noisy.py 5, then the same with data/silver/C/manifest_rirs5.jsonl, --cond rirs5 --tag rirs5
# collar: collar_eval.py MANIFEST HYPS_COLLAR HYPS_V9
```

## 3. The failure reproduces on 12 independent mixtures per overlap (observed)
cpWER %, test set (`data/gold/C/tables_main.md`):

| system | 0% | 20% | 60% | 100% | pooled |
|---|---|---|---|---|---|
| single stream (unattributed; metric penalty, not a recognition error) | 84.5 [77.7, 90.1] | 75.1 [60.7, 87.7] | 48.5 [40.6, 58.5] | 56.9 [49.0, 65.3] | 66.6 [61.6, 71.9] |
| **PixIT default (automatic speaker count)** | 21.7 [8.8, 33.7] | 43.6 [26.1, 59.6] | 52.6 [36.0, 67.2] | **60.2 [47.1, 71.3]** | 43.9 [36.5, 50.6] |
| oracle isolated sources -> Whisper (upper bound, oracle) | 1.6 | 2.6 | 2.5 | 1.8 | 2.1 [1.3, 2.9] |

At 100% overlap the default PixIT output is indistinguishable from not separating (paired difference to the single stream +3.2 pp, CI [-15.2, +17.7]). At 0% overlap it is also poor (21.7%), for a different reason (Sec. 4). **DER hides the failure**: default DER is 11.9 / 9.2 / 5.3 / 2.5% (pooled 7.5%); at 100% overlap two speakers (one real, one dummy) are reported active over the overlapped frames, which scores well while the stitched sources are wrong. SI-SDRi of the default pipeline: +4.9 / +1.9 / -0.2 / -1.3 dB.

## 4. Where speaker information is first lost (stage-wise diagnostics, test set; oracle-referenced)
`pixit_stages.py` replicates `SpeechSeparation.apply` and records each stage (bit-identical to `pipe(file)` on all 64 mixtures). Figure `figures/diagnostics.png`; table source `data/gold/C/diag_tables_test.md`.

| stage / quantity | 0% | 20% | 60% | 100% |
|---|---|---|---|---|
| frames with >= 2 active local speakers | 0.00 | 0.19 | 0.42 | 0.49 |
| (a) matched local-source SI-SDR vs reference, chunks with both speakers active (dB); the mixture itself gives ~0 dB | 8.2 | 12.9 | 11.9 | 10.8 |
| (b) cosine between the two TRUE speakers' embeddings in one chunk: mixture crop (default) | 0.12 | 0.22 | 0.54 | 0.73 |
| (b) same, embeddings of the separated local sources | 0.06 | 0.07 | 0.11 | 0.10 |
| (b) same speaker in different chunks: mixture / separated | 0.63 / 0.52 | 0.82 / 0.81 | 0.86 / 0.89 | 0.85 / 0.90 |
| (c) training embeddings kept by the >= 20%-single-speaker filter (per session) / active (chunk, local speaker) pairs | 18.0 / 21.7 | 9.5 / 13.1 | 3.3 / 8.3 | 1.9 / 8.3 |
| (c) clusters found (sessions with 1, 2, 3 clusters, of 12) | 0, 5, 7 | 4, 5, 3 | 10, 2, 0 | 11, 1, 0 |
| (c) chunk level: both true speakers in the same cluster / assignment permuted vs the global majority map | 2% / 31% | 29% / 18% | 88% / 0% | 94% / 0% |
| (d) sessions with a zero dummy stream (of 12) | 0 | 4 | 10 | 12 |

1. **The network is not where speakers are lost**: local separation gains 8-13 dB over the mixture at every overlap (a).
2. **First loss: the clustering input (c).** `filter_embeddings` leaves almost no training embeddings for overlapped speakers (1.9 per session at 100%); the clusterer finds ONE speaker in 11/12 (100%) and 10/12 (60%) sessions. The frame-level count still says 2, so the pipeline pads an exactly-zero dummy stream (12/12 sessions at 100%) and `reconstruct` merges both local sources by elementwise `np.max`: one stream with both speakers plus an empty stream. This confirms the earlier code-reading hypothesis about dummy padding and gives its cause. With 0 passing embeddings (short one-chunk sessions) even `num_speakers = 2` cannot split.
3. **Second loss: the embedding source (b).** Even when all active speakers reach the clusterer, ECAPA on the mixture crop makes simultaneous speakers alike as overlap grows (0.12 -> 0.73, against 0.63-0.86 for the same speaker across chunks); embeddings of the separated sources keep 0.06-0.11 at every overlap.
4. **Low-overlap end: the opposite failure.** At 0% overlap the pipeline over-clusters (3 clusters in 7/12 sessions; 31% of chunk assignments permuted: the same speaker's mixture embeddings in different chunks have cosine only 0.63, below the ~0.77 implied by the 0.68 threshold); forcing k = 2 reduces cpWER 21.7 -> 4.7.
5. Stitching is a smaller, separate loss: with oracle assignment the SI-SDR over the same 5 s window falls from the local 10.8 to 6.1 dB at 100% overlap (whole file 3.4 dB; `data/gold/C/stitch_check.json`) while cpWER stays at 4.4%; the cause is not isolated (chunk-gain normalisation did not change it, Sec. 5.4).

## 5. Oracle substitutions and interventions (test set unless stated)
### 5.1 Oracle substitutions (`figures/waterfall.png`)
V1 = `num_speakers = 2`; V5 = oracle per-chunk local-to-reference-speaker assignment (Hungarian on chunk SI-SDR against the isolated references) followed by the pipeline's own aggregation, masking and dummy logic; V6 = V5 + oracle activity mask (dilated reference segments).

| variant | 0% | 20% | 60% | 100% | pooled | label |
|---|---|---|---|---|---|---|
| V0 default | 21.7 | 43.6 | 52.6 | 60.2 | 43.9 [36.5, 50.6] | observed |
| V1 oracle count k = 2 | 4.7 | 25.4 | 43.7 | 39.2 | 27.7 [21.6, 34.1] | oracle |
| V5 oracle assignment | 12.7 | 14.0 | 7.5 | 4.4 | 9.7 [6.2, 13.8] | oracle |
| V6 V5 + oracle activity mask | 10.6 | 15.5 | 9.2 | 4.4 | 10.0 [6.3, 14.3] | oracle |
| oracle isolated sources | 1.6 | 2.6 | 2.5 | 1.8 | 2.1 | oracle |

The count alone does not fix 60-100% overlap (V0 - V1 pooled +16.2 [+9.0, +23.3], V1 - V5 pooled +17.9 [+11.8, +24.2]: with k = 2 but ~2 training embeddings, clustering still ends with one cluster in 7/12 sessions at 100%). Assignment/stitching is the dominant stage. The activity mask is not a bottleneck (V5 - V6 pooled -0.2 [-3.1, +3.0]); the remaining gap to isolated sources (V6 - oracle sources +7.8 [+4.3, +12.0] pooled, +9.0 / +12.9 pp at 0 / 20%, +2.7 at 100%) is local separation quality/leakage at low overlap.

### 5.2 Reference-free interventions on the clustering stage (`figures/interventions.png`)
A = count a local speaker as a training embedding if active in >= 20% of the chunk frames (any overlap), instead of >= 20% single-speaker frames (monkeypatch of `filter_embeddings`, the only change). B = ECAPA embeddings of the separated local sources (peak-normalised, same activity mask) instead of the mixture crop. A is a stage probe ("does the filter starve the clusterer?"); B follows from the Table 2 diagnostics; neither is a documented choice of the papers (Sec. 1).

| variant | 0% | 20% | 60% | 100% | pooled | label |
|---|---|---|---|---|---|---|
| V8 A only | 22.7 | 27.8 | 19.2 | 44.8 | 28.3 [20.4, 36.0] | observed |
| **V9 A + B** | 23.3 | 28.7 | 7.5 | 5.9 [2.6, 10.2] | 16.5 [10.8, 22.5] | observed |
| V10 A + B + oracle k = 2 | 16.5 | 14.0 | 7.5 | 4.4 | 10.8 [6.3, 16.2] | oracle count |
| V11 A + oracle k = 2, mixture embeddings | 4.7 | 15.5 | 13.4 | 29.2 | 15.3 [10.0, 21.0] | oracle count |

Paired differences (pp): V0 - V9: 0%: -1.6 [-16.8, +11.5]; 20%: +14.9 [-1.5, +33.9]; **60%: +45.1 [+31.2, +57.7]; 100%: +54.3 [+38.1, +66.9]**; pooled +27.4 [+19.8, +35.0]. V8 - V9 (value of B once A is applied): 60%: +11.7 [+2.9, +21.6]; 100%: +38.9 [+17.0, +57.1]. V9 - V5: 60%: 0.0; 100%: +1.5 [0.0, +4.8]; 0%: +10.6 [-7.6, +28.4]; 20%: +14.6 [+1.7, +30.2] (over-clustering, Sec. 4); pooled +6.7 [+0.8, +12.9]; with the oracle count (V10 - V5) +1.1 [-1.6, +4.0]. Both A and B are needed at high overlap. Dev (16 mixtures, pooled): V0 38.4 -> V9 13.0 (V5 10.8, V1 36.7). SI-SDRi of V9: +4.5 / +3.4 / +4.5 / +3.4 dB.

Caveat: A and B were chosen after inspecting the diagnostics of all 64 mixtures, including the main test sessions, so Sec. 5.2 on the test set is selection-informed; Sec. 5.3 removes that concern for utterances (speakers repeat).

### 5.3 Frozen confirmation set (48 new-utterance mixtures, settings fixed beforehand, scored once; `data/gold/C/tables_confirm.md`)
| system | 0% | 20% | 60% | 100% | pooled |
|---|---|---|---|---|---|
| single stream | 79.6 | 74.8 | 54.2 | 62.2 | 68.0 [63.4, 72.5] |
| PixIT default (V0) | 17.6 [8.6, 29.5] | 21.9 [9.9, 39.7] | 50.0 [34.6, 63.6] | 54.8 [41.4, 66.1] | 36.1 [29.2, 43.5] |
| oracle count k = 2 (V1, oracle) | 11.3 | 21.9 | 42.4 | 41.4 | 29.0 [22.1, 36.4] |
| oracle assignment (V5, oracle) | 29.5 | 13.0 | 4.5 | 9.0 | 14.5 [9.7, 20.0] |
| **A + B (V9)** | 23.2 | 13.3 | 6.2 [2.7, 10.8] | 13.7 [7.2, 19.9] | 14.5 [10.2, 19.6] |
| A + B + oracle k = 2 (V10, oracle count) | 23.8 | 15.6 | 5.6 | 9.6 | 13.9 [8.8, 20.0] |
| diarization-only, oracle segments (oracle) | 2.5 | 20.3 | 18.1 | 41.1 | 20.8 [16.0, 25.8] |
| oracle isolated sources | 1.4 | 2.7 | 1.7 | 4.4 | 2.6 |

Paired V0 - V9 (pp): 0%: -5.7 [-14.8, +0.8]; 20%: +8.6 [-0.7, +23.9]; **60%: +43.8 [+28.2, +57.4]; 100%: +41.1 [+26.6, +54.7]**; pooled +21.6 [+15.2, +28.2]. V9 - V5: 60% +1.7 [0.0, +4.6]; 100% +4.7 [0.0, +10.4]; pooled +0.1 [-5.8, +5.5]. The high-overlap result replicates (50-55% -> 6-14% without references); at 100% it is somewhat weaker than on the main test set (13.7 vs 5.9%); at 0-20% overlap CIs are wide and V9 is no better than the default. DER default / V9: 6.4 / 5.5% pooled; the default DER at 100% overlap is 4.8% with 54.8% cpWER.

### 5.4 Other design-choice probes (all negative or second-order)
- Leakage removal off (PixIT Table 5 direction): 0% overlap 21.7 -> 50.4 [paired -28.7, CI -41.9..-16.8 for removal on - off]; no effect at 60-100%. Oracle assignment without removal: 48.3 at 0%, 4.4 at 100%.
- ASR collar dt (CHiME-8 Sec. 4: tuned separately; PixIT Table 6): V9 with dt in {0, 0.32 (default), 0.64, 1.0} s, selected on dev (16 mixtures; pooled dev cpWER 12.7 / 13.0 / 13.5 / 16.0, so only dt = 0 differs, by a few words), then evaluated once on the confirmation set: dt = 0 gives 14.7% vs 14.5% for the default (paired +0.15 pp, CI [-2.6, +3.0]). No effect.
- Clustering threshold delta (PixIT Sec. 2.2): V9 with delta in {0.68 (default), 0.8, 0.9, 1.0, 1.1, 1.2}: pooled dev cpWER 13.0 / 13.0 / 14.1 / 14.1 / 19.1 / 27.3; the dev set cannot separate 0.68 from 0.8 (tie -> default). On test, delta 0.8-1.0 look better at 20% overlap (0.8 beats the default by 13.5 pp [1.1, 28.7] at 20%; 1.0 gives 11.4% pooled), but these are test-selected looks, not results; delta >= 1.1 hurts.
- `embedding_exclude_overlap = True` (pyannote option): 43.9 -> 42.7 pooled (V0 - V2 +1.1 [-0.3, +3.8]). B alone with the default filter: 44.7 (V0 - V3 -0.8 [-4.9, +3.2]).
- Chunk-gain normalisation before aggregation (to test whether arbitrary per-chunk network gain causes the stitched SI-SDR gap): cpWER and SI-SDRi unchanged (V9: -0.4 [-1.7, +0.9] pp; oracle assignment: -0.5 [-1.8, +0.8]).

## 6. Diarization-only vs separation-based ASR, and NeMo (system-level comparison; NeMo uses a different recogniser and diarizer)
Test set, cpWER %:

| system | 0% | 20% | 60% | 100% | pooled |
|---|---|---|---|---|---|
| Whisper on the mixture cut by PixIT's own diarization turns (observed) | 20.2 | 25.7 | 25.3 | 48.4 | 29.5 [22.5, 36.4] |
| Whisper on the mixture cut by official reference segments (oracle) | 2.3 | 12.3 | 22.6 | 48.1 | 20.7 [15.6, 25.5] |
| PixIT default | 21.7 | 43.6 | 52.6 | 60.2 | 43.9 |
| PixIT + A + B (V9) | 23.3 | 28.7 | 7.5 | 5.9 | 16.5 [10.8, 22.5] |
| PixIT oracle assignment (V5) | 12.7 | 14.0 | 7.5 | 4.4 | 9.7 |
| NeMo multitalker-parakeet-streaming + Sortformer v2.1 (63/64 sessions with output; 1 scored as all deletions) | 1.8 [0.5, 3.2] | 13.7 [6.5, 22.8] | 15.0 [5.4, 26.5] | 48.7 [28.6, 68.1] | 19.1 [13.0, 25.7] |

DER (test): PixIT default 7.5% pooled, V9 7.0%, NeMo Sortformer 4.5%. Diarization-only ASR collapses with overlap because Whisper decodes the dominant speaker for every segment (22.6% at 60%, 48.1% at 100%); separation with correct assignment is far better there (V5 - diarization-only, oracle segments: -43.7 pp [-52.8, -31.5] at 100%) but worse at 0% (+10.3 pp [+3.7, +19.1]), where there is nothing to separate and the separator only adds leakage. PixIT with A + B matches or beats NeMo at 60-100% overlap in point estimates (7.5 / 5.9 vs 15.0 / 48.7; overlapping CIs) and is far worse at 0-20%; this is descriptive (different recogniser). NeMo's full-overlap failure (truncated or dropped second speaker) was not diagnosed. MossFormer2-SS was not rerun. Figure `figures/systems.png`.

## 7. Noisy variant (custom: clean mixtures + RIRS point-source noise at 5 dB RMS SNR, not the official WHAM; main 64 mixtures, test split)
Oracle isolated sources here are the CLEAN sources. cpWER %:

| system | 0% | 20% | 60% | 100% | pooled |
|---|---|---|---|---|---|
| single stream | 82.4 | 77.8 | 52.4 | 59.3 | 68.3 |
| PixIT default | 52.2 [33.8, 69.8] | 36.0 [18.6, 55.6] | 64.9 [49.0, 78.6] | 60.5 [49.1, 72.4] | 53.5 [45.1, 61.7] |
| oracle count k = 2 (V1) | 33.9 | 19.6 | 56.5 | 48.7 | 39.7 |
| oracle assignment (V5) | 43.2 | 26.3 | 16.2 | 16.2 | 25.9 [20.2, 32.3] |
| A + B (V9) | 55.8 | 39.2 | 23.4 | 28.6 | 37.2 [29.2, 45.7] |
| diarization-only, oracle segments | 3.4 | 28.7 | 30.4 | 46.3 | 26.4 |

Noise adds an error floor (oracle assignment 16% at 60-100% overlap vs 4-7% clean) and strong over-clustering/false alarms at 0% overlap (default DER 40.7%), but the high-overlap mechanism persists and A + B still helps (100%: 60.5 -> 28.6). One noise level and custom noise: indicative only (`data/gold/C/tables_rirs5.md`).

## 8. Representative cases (test; full text in `data/gold/C/cases.md`)
- **100% overlap, mix_0000481 (2.95 s, one chunk, 0 training embeddings pass the filter).** s1 "but not more than what's in the bible aunt said dinah", s2 "he could examine the papers in his own office". Default and k = 2: stream 0 = "He could examine the papers in his own office, said Dinah." (both merged), stream 1 empty; V9 and V5: separated (cpWER 10%); diarization-only with oracle segments 43%. PixIT turns look right (SPEAKER_00 0.24-2.31, SPEAKER_01 0.53-2.23, SPEAKER_00 2.35-2.94) while the sources are wrong.
- **60% overlap, mix_0000082:** all local speakers in one cluster, 1 dummy; default stream 0 holds one speaker's sentence only (57%), stream 1 empty; k = 2 / V9 / V5: 10%.
- **0% overlap, mix_0000199:** V9 yields 5 clusters/streams (cpWER 87% vs 13% default): over-clustering with separated-source embeddings at the default threshold.
- **20% overlap, mix_0000151 (2 chunks):** even oracle assignment gives 56%: the separated source of one speaker is poor ("And after you" for "In truth, she seemed absolutely hidden behind it"); stitching interventions cannot repair local separation errors.

## 9. Limitations
- Small n (12 mixtures per overlap and set); sessions are short (6-9 s, 1-3 chunks), so stitching is exercised weakly; nominal 100% overlap is ~57% achieved. Clean read English speech, two speakers, SIR ~0 dB, no reverberation; the checkpoint is trained on AMI SDM, so everything is out of domain. AMI excerpts of other meetings could not be obtained (the AMI server did not respond).
- A and B were chosen after seeing diagnostics that included the main test sessions; the dev set and the frozen confirmation set (new utterances, repeated speakers) are the cleaner checks. k = 2 rows use oracle counts; V5/V6 use references per chunk and are upper bounds, not systems.
- cpWER only (tcpWER not computed); one recogniser (oracle isolated sources floor 1.6-2.6%).
- The ToTaTo journal paper was not accessible; MossFormer2 was not rerun; the noisy variant is custom and single-level. The stitched-vs-local SI-SDR gap is observed, its cause is not isolated.

## 10. Improvement ideas supported by the evidence
1. Count overlapped frames when choosing clustering training embeddings (A) and embed the separated sources (B; prior work: DISPLACE 2024 Sec. 2.1.2): reference-free, two small changes, 60-100% overlap 52.6 / 60.2 -> 7.5 / 5.9 (test) and 50.0 / 54.8 -> 6.2 / 13.7 (frozen set). Open: in-domain AMI, a 6-source model as in CHiME-8, the actual ToTaTo recipe.
2. Do not pad silent dummy sources: when the frame-level speaker count exceeds the number of clusters, add a cluster (the code carries a TODO for it) or at least warn.
3. At 0-20% overlap use the separator only where overlap is detected (diarization-only ASR: 2.3% vs 12.7% for oracle-assignment separation at 0%) and revisit delta with separated-source embeddings (needs more dev data).
4. Evaluate by source-level metrics (cpWER, SI-SDR of the returned streams), not DER alone (DER 2.5% with cpWER 60%).

## 11. What to understand deeply
- PixIT Sec. 2.1-2.2, 3.3, Tables 5-6; CHiME-8 ToTaTo Sec. 3.2, 4, Table 1. Code: `pyannote/audio/pipelines/speech_separation.py` (`apply`, `reconstruct`, dummy padding, leakage removal), `clustering.py` (`filter_embeddings`, `assign_embeddings`), `utils/diarization.py` (`to_diarization`).
- Permutation ambiguity is local to each 5 s chunk, so global speaker identity must come from embeddings; anything that makes simultaneous speakers' embeddings alike (mixture crops) or removes them from the clusterer (single-speaker-frame filter) breaks the chunked separation, while DER can still look perfect.
- Re-derive: Table 2 (stage diagnostics), Sec. 5.1 (oracle waterfall), Sec. 5.2-5.3 (reference-free fix and its confirmation).

## 12. Assessment
- Depth: a concrete, falsifiable mechanism (single-speaker-frame filter + mixture embeddings -> one cluster -> merged stream + dummy zero stream), localised by stage-wise instrumentation, fixed without references, confirmed on a frozen set; real negative results are reported. Weaknesses: short clean two-speaker sessions, out-of-domain checkpoint, fixes chosen after diagnostics, no AMI, journal paper unread.
- Evidence: paired mixture-clustered CIs; high-overlap effects are large (+41 to +54 pp) and replicated (dev, frozen set, noisy variant); 0-20% conclusions rest on wide CIs. cpWER validated against MeetEval; replica verified bit-exact.
- Reproducibility: usage docstrings in every script, fixed seeds, manifests in `data/silver/C`, per-session metrics in `data/gold/C`; only the (cached) gated checkpoint needs credentials.
