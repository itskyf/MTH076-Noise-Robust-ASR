# Track A: controlling speech enhancement (SE) at ASR inference

> **30 November follow-up.** Use the [finite-length OPD and same-path DSA audit](followup/RESEARCH_EVIDENCE.md) for §5, the acoustic panel of Fig. 1, and the interpretation in §6. The original projection mixed a padded Gram with truncated output. The stored residual of a saturated SRB mixture also contains saturation error. The follow-up reports unclipped sensitivity, true additive references on VIVOS, and paired changes from the target-only DSA baseline. §4 contains the direct recognition comparisons.

Tables are condensed copies of `data/gold/A/tables_*.md` / `metrics_*.json` (full tables, all weights and all paired differences are there).
Evidence labels: **observed** (measured here, held-out TEST unless stated), **oracle/diagnostic** (uses references or labels), **adapted protocol** (deviation from a paper recipe, stated), **hypothesis** (not tested), **paper-reported**.

## 0. Summary (details and CIs in Sec. 4.6, 5.3)

1. SE can hurt a robust recognizer and help a non-robust one, depending on the noise type: Whisper-large-v3 is hurt by enhancement on white noise (0 dB: +7.32 pp [5.11, 9.77]), helped on WHAM! 0 dB (-1.84 [-3.14, -0.55]); wav2vec2 gains in every noisy condition (pooled 26.5 -> 9.0 % WER).
2. MossFormerGAN16k removes 16-22 dB of noise but leaves an artifact 6-8 dB stronger than the residual noise (A -14 dB vs N -22 dB at 0 dB input). At equal energy (-14 dB) the artifact is much more harmful than noise (Whisper 6.0 vs 2.4 % WER, wav2vec2 12.3 vs 5.8 %); at -22 dB both are harmless. Mixing raw back trades more noise for less artifact; the optimum w is 0.25-0.5 for Whisper and 0.1 for wav2vec2.
3. Confidence adds no measurable information beyond a dev-selected fixed weight: Whisper S' median 0.499 (Conf-OA == fixed 0.5; -0.04 pp [-0.16, +0.07]); for wav2vec2 the Conf-OA gain over enhanced-only on the pre-specified grid (0.53 pp) is an offset effect (post-hoc finer grid: fixed w* = 0.1 better by 0.58 [0.29, 0.85]; pre-specified FRCRN replication +0.41 [-0.20, +1.01], n.s.). Ranking AUC is 0.75 (Whisper) / 0.87 (wav2vec2) with 65 % / 32 % error ties.
4. Limits: one main enhancer (FRCRN replicates on 0 dB only), LibriSpeech + synthetic additive noise, 27 test speakers; differences under ~0.5 pp are unresolved (Sec. 9).

## 1. Problem and scientific basis

*Question.* "When does SE help or hurt ASR, and how can its application be controlled at inference to preserve information useful for recognition?"

*Basis (papers read for this track).*
- **Conf-OA** (arXiv 2602.20967v2, Sec. 2; code not released, re-implemented in `spikes/confoa.py`): confidence-weighted observation adding, Eq. 3 `S' = c(y)/(c(y)+c(x_hat)+1e-8)`, Eq. 1 `x_bar = S' y + (1-S') x_hat`, Eq. 6 switching = argmax confidence; Whisper confidence Eq. 4, wav2vec2 confidence Eq. 5 (token confidence = min of frame Tsallis confidences, utterance = geometric mean; `spikes/w2v.py`).
- **OPD** (Vincent et al. 2006 BSS_EVAL; used in *How bad are artifacts?* 2201.06685 Eqs. 1-6, *How does E2E ASR training impact SE artifacts?* 2311.11599 Sec. 3.1, *Rethinking processing distortions* 2404.14860 Sec. III-B): `x_hat = s_target + e_noise + e_artif` with `s_target = P_s x_hat`, `e_noise = P_{s,n} x_hat - P_s x_hat`, `e_artif = x_hat - P_{s,n} x_hat`, projections onto the span of L = 512 delayed copies of s (and n). Observation adding (OA) `x_hat + w_obs y` improves SAR when `<x_hat, y> > 0` (Prop. 1 of 2201.06685); *Direct scaling analysis* (DSA) decodes `s_target + w_noise e_noise + w_artif e_artif`.
- Spike evidence this track builds on (exploratory, n = 8 per cell): enhancement can raise SI-SDR yet raise WER; S' sits near 0.5 for Whisper-family models; fixed-weight fusion (raw weight 0.25) was competitive; wav2vec2 gains from enhancement. `spikes/RESULTS.md` sec. 6, 7, 9, 11, 16.

*Operational definitions used here.* `w` = weight of the RAW (noisy) signal in `w*y + (1-w)*x_hat` (w = 0 enhanced only, w = 1 raw). `alpha`-Conf-OA (**tentative idea of this track, not an established method**): `w = c_raw^a / (c_raw^a + c_enh^a)`, a = 1 is Conf-OA. Confidence-based switching = pick the hypothesis with the larger confidence (Eq. 6); "switch with margin" picks raw iff `c_raw - c_enh >= tau` (tau on dev); "step" rule = start at the dev-selected grid weight and move one grid step toward raw/enhanced when `|c_raw - c_enh| > t` (t on dev; no new decodes).

## 2. Data provenance and deviations

- **Benchmark:** Speech Robust Bench public (HF `mshah1/speech_robust_bench_public`, config `librispeech_asr-test.clean/<corruption>.<severity>`; ICLR 2025). 459 GB: **streamed** by HTTP-range reads of parquet row groups on the VM (`srb_fetch.py`; every group read is verified against the `id` column; 26-27 of 27 row groups per config, about 620 MB read per config, no shard stored). SRB `id` == LibriSpeech utterance id.
- **Verified against local LibriSpeech test-clean** (`srb_check.py`, `data/gold/A/srb_check.json`): SRB `clean` audio == local flac bit-exactly (max abs diff 0, 160/160 lengths equal). Corrupted vs clean: same length for all items, xcorr lag 0, regression gain ~1.00 (0.97 to 1.02), empirical SNR `10log10(|s|^2/|y-s|^2)` = 10.0 dB (severity 3) and 0.0 dB (severity 4) for every item of gnoise and wham, and for all but 2 (sev 3) / 27 (sev 4) items of `env_noise` (off by up to 2.0 dB; clipping in 41/160 `env_noise.4` items, 1-8 items elsewhere). `n = y - s` is therefore the exact additive residual (it includes clipping error), OPD's requirements (clean target, true additive noise, equal scale and alignment) are met, **SRB serves both the ASR evaluation and OPD; no separate paired-noise set was needed.** The clean condition has n = 0, OPD is not defined there and is skipped.
- **Severity -> SNR mapping (observed, not from memory):** the public data follow the paper's Table 2 (sev 1..4 = 30/20/10/0 dB for gnoise/env_noise/music/crosstalk), **not** the `NOISE_SNRS = [30, 10, 5, 1, -10]` list in the public `transformers_asr_eval.py` (which would give 10/5/1/-10 dB for sev 1..4). Noise sources (MS-SNSD test noises for `env_noise`, WHAM! for `env_noise_wham`) include speech-like noise; OPD treats them as noise regardless.
- **Utterances:** 160 = 40 speakers x 4, 10-45 words, seeded (`srb_select.py`), same utterances in all 7 conditions (clean, gnoise/env_noise/wham x 10 dB and 0 dB). **Exclusion** is on the source LibriSpeech id: all 147 ids occurring in any old spike manifest (regex over every `data/silver/**/manifest*.jsonl` and `mega_items.jsonl`). The old mixtures touch all 40 test-clean speakers, so speaker-level exclusion was impossible: the data are **utterance-disjoint, not speaker-disjoint** from the exploratory spikes. **Split by speaker:** dev 13 speakers / 52 utterances, test 27 speakers / 108 utterances (seeded shuffle). Everything tuned (w*, alpha*, tau*, t*, per-condition w) is chosen on dev pooled over all conditions (per-condition w only in the labelled `fixed_w_cond` row) and evaluated once on test; test-oracle values are labelled.
- **Conditions screened on dev only** (raw Whisper-large-v3 WER %, 52 utts, `screen_dev_lv3.json`): clean 1.85 | gnoise 3.06 (10 dB) / 8.80 (0 dB) | env_noise 2.69 / 9.64 | wham 1.95 / 5.38 | musan 2.22 / 2.78 | esc50 2.50 / 2.41. musan and esc50 stay at the clean level even at 0 dB and were dropped. **Deviation from the brief:** 3 noise types x 2 severities (+ clean) instead of 4 x 2, because the others do not degrade Whisper.
- **Independence/statistics:** the 7 conditions of one utterance are repeated measures; the unit of resampling is the **speaker** (paired bootstrap, 10 000 resamples of the 27 test speakers; all utterances and conditions of a speaker move together). 27 independent units: CIs are indicative; "not distinguishable" is stated where a CI contains 0.
- **Recognizers (same decoding in every row):** Whisper-large-v3 (HF Transformers, bf16, greedy, language en, no timestamps, `max_new_tokens` 200, confidence = exp(mean token log-prob over generated tokens incl. EOT), as `spikes/asr.py`), wav2vec2-large-960h (CTC, fp32, greedy; Eq. 5 confidence, `spikes/w2v.py`), Whisper-small (same settings as large-v3). **Deviation:** decoding is *batched* (batch 8, padded) for speed; spot check against the unbatched `spikes/asr.py` path: 11/12 identical transcripts, one single-token difference, mean |conf diff| 0.0037 (max 0.027) (`check_batch.json`). Text normaliser = Whisper EnglishTextNormalizer (as `spikes/asr.py`); WER = pooled errors / pooled reference words.
- **Enhancer:** ClearerVoice MossFormerGAN_SE_16K (array mode, fp32); output length equals input, cross-correlation lag 0 for all 1120 decoded items. Enhanced/raw RMS ratio (median over items): 1.0 clean, 0.95-0.96 at 10 dB, 0.70-0.73 at 0 dB.
- **OPD implementation (`opd.py`, faithful to 2404.14860 Eqs. 5-11):** L = 512 delayed copies (causal delays 0..511, the "de facto BSSEval" setting of that paper) of s (and n); normal equations from FFT-based Toeplitz Gram matrices; **deviation:** relative ridge 1e-9 on the Gram matrix for numerical safety. Self-test: components sum to the signal exactly (3e-17 relative), raw `y` gives SNR = input SNR and artifact ~ -170 dB, and OPD is linear in the signal: direct OPD of the 0.5 mix vs the linear combination of component vectors, max relative error 1.0e-12 (49 items).

## 3. Reproducible setup

Compute: Vast.ai RTX A4000 16 GB (driver 12.2, venv python 3.13, torch 2.14.1+cu126, ClearerVoice source on PYTHONPATH; recipe `vm_setup.sh`), no credentials on the VM, cost about 0.27 USD (2.78 h x 0.098 USD/h, destroyed). Seeds: selection 0, bootstrap 0/1; decoding greedy (non-determinism only from bf16 batching). Run from the repo root (`P=experiments/A_se_control`):

```
python $P/srb_index.py; python $P/srb_select.py                                   # selection (local)
python $P/srb_fetch.py clean gnoise.3 gnoise.4 env_noise.3 env_noise.4 env_noise_wham.3 env_noise_wham.4   # VM
python $P/srb_check.py; python $P/check_batch.py 12; python $P/screen.py          # verification, batching check, dev screening (screen needs the esc50/musan .3 .4 configs too)
PYTHONPATH=<ClearerVoice>/clearvoice python $P/enhance.py MossFormerGAN_SE_16K clean gnoise.4 env_noise.4 env_noise_wham.4 gnoise.3 env_noise.3 env_noise_wham.3
python $P/decode.py lv3|w2v|small ; python $P/decode_extra.py w2v 0.05,0.1,0.15,0.2,0.3,0.4     # fusion decodes (resumable), finer w grid
OMP_NUM_THREADS=1 python $P/opd_items.py MossFormerGAN_SE_16K 6 ; python $P/dsa.py make 6 ; python $P/dsa.py decode lv3|w2v [--matched]
# FRCRN replication: enhance.py FRCRN_SE_16K gnoise.4 env_noise.4 env_noise_wham.4 ; decode.py lv3|w2v --enh FRCRN_SE_16K ; decode_extra.py w2v <grid> --enh FRCRN_SE_16K ; opd_items.py FRCRN_SE_16K 4
python $P/analyze.py lv3|w2v|small [FRCRN_SE_16K]; python $P/opd_stats.py [FRCRN_SE_16K]; python $P/dsa_stats.py; python $P/errtypes.py; python $P/cases.py; python $P/figs.py   # tables + figures (local, CPU)
```

## 4. Fusion comparison on held-out TEST (Experiment 1)

Parameters (w*, alpha*, tau*, t*) were chosen on DEV (pooled over all 7 conditions) and applied once on TEST. `fixed_w_oracle` is the test-best grid weight (**oracle**), `fixed_w_cond` uses a dev-selected weight per condition (needs to know the condition at test time; **post-hoc diagnostic**, added after a partial look at test results), `oracle_min` picks per utterance the better of raw/enhanced using the references (**oracle/diagnostic**, not a bound for fusion).

### 4.1 Whisper-large-v3 (robust recognizer)

### lv3 + MossFormerGAN_SE_16K: test = 108 utts / 27 speakers; dev = 52 utts / 13 speakers; tuned on dev: w*=0.5 (raw weight), alpha*=8, tau*=-0.01; test-oracle w=0.25, alpha=1 (oracle)

| method (TEST WER %, [95% speaker-bootstrap CI]) | clean | gnoise.3 | gnoise.4 | env_noise.3 | env_noise.4 | env_noise_wham.3 | env_noise_wham.4 | noisy | all |
|---|---|---|---|---|---|---|---|---|---|
| raw | 2.01 [1.1,3.1] | 2.44 [1.4,3.7] | 9.08 [6.4,12.4] | 2.87 [1.6,4.4] | 11.09 [6.4,16.8] | 2.27 [1.2,3.6] | 5.95 [4.1,8.0] | 5.62 [3.9,7.6] | 5.10 [3.5,6.9] |
| enh | 1.97 [1.0,3.1] | 3.60 [2.4,5.0] | 16.40 [12.7,20.4] | 2.53 [1.5,3.7] | 8.05 [5.4,11.2] | 3.90 [1.5,7.5] | 4.11 [2.8,5.6] | 6.43 [5.0,7.9] | 5.79 [4.5,7.2] |
| fixed_w* | 2.01 [1.1,3.1] | 2.53 [1.5,3.8] | 7.41 [4.8,11.0] | 2.53 [1.5,3.8] | 9.03 [4.3,15.3] | 2.10 [1.1,3.4] | 4.37 [2.7,6.5] | 4.66 [3.0,6.6] | 4.28 [2.8,6.1] |
| fixed_w_cond | 1.97 [1.0,3.1] | 2.65 [1.6,4.0] | 7.41 [4.8,11.0] | 2.53 [1.5,3.7] | 7.02 [3.4,11.7] | 2.10 [1.1,3.4] | 4.37 [2.7,6.5] | 4.35 [2.8,6.2] | 4.01 [2.6,5.7] |
| fixed_w_oracle | 2.01 [1.1,3.1] | 2.65 [1.6,4.0] | 7.75 [5.4,10.6] | 2.48 [1.4,3.8] | 7.02 [3.4,11.7] | 2.14 [1.1,3.4] | 4.15 [2.5,6.2] | 4.37 [2.9,6.1] | 4.03 [2.7,5.7] |
| fixed_0.5 | 2.01 [1.1,3.1] | 2.53 [1.5,3.8] | 7.41 [4.8,11.0] | 2.53 [1.5,3.8] | 9.03 [4.3,15.3] | 2.10 [1.1,3.4] | 4.37 [2.7,6.5] | 4.66 [3.0,6.6] | 4.28 [2.8,6.1] |
| oa | 2.05 [1.1,3.2] | 2.57 [1.6,3.8] | 7.11 [4.7,10.2] | 2.53 [1.5,3.8] | 9.38 [4.6,15.7] | 2.10 [1.1,3.4] | 3.94 [2.3,5.9] | 4.60 [3.0,6.5] | 4.24 [2.8,6.0] |
| oa_alpha* | 2.01 [1.1,3.1] | 2.57 [1.6,3.8] | 7.66 [5.1,10.9] | 2.57 [1.5,3.8] | 9.50 [4.6,15.9] | 2.10 [1.1,3.4] | 4.02 [2.4,6.1] | 4.74 [3.1,6.7] | 4.35 [2.9,6.1] |
| oa_a16 | 2.01 [1.1,3.1] | 2.65 [1.6,4.0] | 8.30 [5.4,12.0] | 2.57 [1.5,3.8] | 10.53 [5.2,17.3] | 2.14 [1.1,3.4] | 4.28 [2.6,6.3] | 5.08 [3.3,7.2] | 4.64 [3.0,6.6] |
| switch | 2.01 [1.1,3.1] | 2.78 [1.6,4.1] | 10.02 [7.3,13.5] | 2.44 [1.4,3.7] | 8.90 [4.7,14.2] | 2.23 [1.2,3.5] | 3.98 [2.6,5.5] | 5.06 [3.5,6.8] | 4.62 [3.2,6.3] |
| switch_tau* | 2.01 [1.1,3.1] | 2.83 [1.7,4.2] | 9.67 [6.9,13.1] | 2.48 [1.4,3.7] | 9.59 [5.1,15.0] | 2.23 [1.2,3.5] | 4.24 [2.7,6.1] | 5.17 [3.5,7.1] | 4.72 [3.2,6.5] |
| step* | 2.01 [1.1,3.1] | 2.53 [1.5,3.8] | 7.28 [4.7,10.6] | 2.53 [1.5,3.8] | 9.50 [4.6,15.9] | 2.10 [1.1,3.4] | 4.20 [2.5,6.2] | 4.69 [3.1,6.6] | 4.31 [2.8,6.1] |
| enh_lm | 2.01 [1.1,3.1] | 3.64 [2.4,5.0] | 17.21 [13.2,21.4] | 2.57 [1.5,3.8] | 9.29 [5.8,13.8] | 3.85 [1.4,7.5] | 4.20 [2.8,5.8] | 6.79 [5.3,8.4] | 6.11 [4.8,7.6] |
| fixed_0.5_lm | 2.01 [1.1,3.1] | 2.57 [1.6,3.8] | 6.93 [4.7,9.8] | 2.53 [1.4,3.9] | 9.38 [4.6,15.7] | 2.14 [1.1,3.4] | 4.41 [2.7,6.5] | 4.66 [3.1,6.5] | 4.28 [2.8,6.0] |
| oracle_min | 1.97 [1.0,3.1] | 2.27 [1.3,3.5] | 8.09 [5.4,11.4] | 2.27 [1.3,3.5] | 5.22 [3.4,7.2] | 1.88 [0.9,3.1] | 3.25 [2.0,4.6] | 3.83 [2.6,5.3] | 3.57 [2.4,5.0] |

Paired differences (percentage points of WER; 95 % speaker-bootstrap CI; negative = first method better):

| scope: A - B | diff (pp) | 95% CI |
|---|---|---|
| all: oa - fixed_w* | -0.04 | [-0.16, +0.07] |
| all: oa_alpha* - fixed_w* | +0.07 | [-0.09, +0.24] |
| all: switch - fixed_w* | +0.34 | [-0.39, +0.88] |
| all: switch_tau* - fixed_w* | +0.44 | [-0.25, +0.95] |
| all: step* - fixed_w* | +0.02 | [-0.05, +0.11] |
| all: oa - raw | -0.86 | [-1.40, -0.28] |
| all: oa - enh | -1.55 | [-2.36, -0.71] |
| all: fixed_w* - enh | -1.51 | [-2.38, -0.60] |
| all: enh - raw | +0.69 | [-0.23, +1.58] |
| all: fixed_0.5_lm - fixed_0.5 | +0.00 | [-0.15, +0.14] |
| all: oracle_min - fixed_w* | -0.72 | [-1.55, -0.08] |
| gnoise.3: enh - raw | +1.16 | [+0.62, +1.79] |
| gnoise.4: enh - raw | +7.32 | [+5.11, +9.77] |
| env_noise.3: enh - raw | -0.34 | [-0.88, +0.13] |
| env_noise.4: enh - raw | -3.04 | [-7.45, +0.81] |
| env_noise_wham.3: enh - raw | +1.63 | [-0.35, +5.21] |
| env_noise_wham.4: enh - raw | -1.84 | [-3.14, -0.55] |

Ranking: AUC of (c_raw - c_enh) for 'raw has fewer errors' among non-tied items

| set | n | tie frac | non-tied | raw better | AUC [CI] | acc argmax |
|---|---|---|---|---|---|---|
| test_all | 756 | 0.701 | 226 | 141 | 0.749 [0.69, 0.81] | 0.673 |
| test_noisy | 648 | 0.653 | 225 | 141 | 0.751 [0.69, 0.81] | 0.676 |
| dev_all | 364 | 0.728 | 99 | 57 | 0.858 [0.75, 0.96] | 0.717 |

### 4.2 wav2vec2-large-960h (non-robust CTC recognizer)

(**Post-hoc grid extension, stated openly:** the pre-specified grid is {0, 0.25, 0.5, 0.75, 1}. Under it the dev-selected w* is 0 (enhanced only) and Conf-OA beats it by 0.53 pp [0.04, 1.05]. After seeing that table the grid was extended by w in {0.05, 0.1, 0.15, 0.2, 0.3, 0.4}; the main table below uses the extended grid with w* re-selected on dev (w* = 0.1), because a confidence method must be compared with a *well-chosen* fixed weight. The extended-grid comparison is legitimate (w* is dev-selected) but post-hoc; the FRCRN replication in 4.4 used the extended grid from the start.)

### w2v + MossFormerGAN_SE_16K: test = 108 utts / 27 speakers; dev = 52 utts / 13 speakers; tuned on dev: w*=0.1 (raw weight), alpha*=2, tau*=0.05; test-oracle w=0.1, alpha=1 (oracle)

| method (TEST WER %, [95% speaker-bootstrap CI]) | clean | gnoise.3 | gnoise.4 | env_noise.3 | env_noise.4 | env_noise_wham.3 | env_noise_wham.4 | noisy | all |
|---|---|---|---|---|---|---|---|---|---|
| raw | 2.23 [1.4,3.2] | 11.17 [8.1,14.3] | 77.61 [72.8,81.9] | 6.51 [5.0,8.2] | 42.94 [34.5,51.3] | 4.24 [2.9,5.7] | 40.71 [34.2,47.3] | 30.53 [27.4,33.5] | 26.49 [23.8,29.1] |
| enh | 2.48 [1.6,3.6] | 5.48 [4.1,7.0] | 25.47 [20.8,30.4] | 3.77 [2.8,4.9] | 16.35 [10.4,23.4] | 2.23 [1.4,3.2] | 7.53 [5.6,9.6] | 10.14 [8.4,12.1] | 9.04 [7.5,10.7] |
| fixed_w* | 2.27 [1.4,3.3] | 4.07 [2.9,5.3] | 19.65 [15.3,24.4] | 3.94 [2.8,5.2] | 15.92 [10.1,22.8] | 2.70 [1.8,3.8] | 6.98 [5.0,9.2] | 8.88 [7.1,10.8] | 7.93 [6.3,9.6] |
| fixed_w_cond | 2.35 [1.4,3.4] | 4.07 [2.9,5.3] | 19.65 [15.3,24.4] | 3.64 [2.6,4.8] | 15.92 [10.1,22.8] | 2.23 [1.4,3.2] | 6.98 [5.0,9.2] | 8.75 [7.0,10.6] | 7.83 [6.3,9.5] |
| fixed_w_oracle | 2.27 [1.4,3.3] | 4.07 [2.9,5.3] | 19.65 [15.3,24.4] | 3.94 [2.8,5.2] | 15.92 [10.1,22.8] | 2.70 [1.8,3.8] | 6.98 [5.0,9.2] | 8.88 [7.1,10.8] | 7.93 [6.3,9.6] |
| fixed_0.05 | 2.31 [1.5,3.4] | 4.37 [3.2,5.6] | 20.21 [16.1,24.7] | 3.64 [2.6,4.8] | 15.58 [9.8,22.6] | 2.74 [1.8,3.9] | 7.32 [5.3,9.5] | 8.98 [7.2,10.8] | 8.02 [6.5,9.6] |
| fixed_0.1 | 2.27 [1.4,3.3] | 4.07 [2.9,5.3] | 19.65 [15.3,24.4] | 3.94 [2.8,5.2] | 15.92 [10.1,22.8] | 2.70 [1.8,3.8] | 6.98 [5.0,9.2] | 8.88 [7.1,10.8] | 7.93 [6.3,9.6] |
| fixed_0.2 | 2.31 [1.4,3.4] | 3.68 [2.6,4.9] | 22.39 [16.8,28.5] | 3.90 [2.7,5.2] | 16.91 [11.0,23.8] | 2.65 [1.8,3.7] | 8.56 [6.3,11.0] | 9.68 [7.8,11.8] | 8.63 [7.0,10.4] |
| fixed_0.5 | 2.35 [1.4,3.4] | 4.58 [3.5,5.8] | 42.34 [34.5,50.3] | 4.41 [3.2,5.7] | 23.84 [17.4,31.1] | 3.30 [2.2,4.5] | 14.47 [11.1,18.0] | 15.49 [13.0,18.1] | 13.61 [11.4,15.8] |
| oa | 2.31 [1.4,3.4] | 4.02 [3.0,5.2] | 20.25 [15.9,25.1] | 4.15 [3.0,5.5] | 17.21 [11.0,24.5] | 3.12 [2.1,4.3] | 8.52 [6.4,10.9] | 9.55 [7.7,11.5] | 8.51 [6.9,10.2] |
| oa_alpha* | 2.31 [1.4,3.4] | 4.28 [3.2,5.4] | 22.65 [18.3,27.3] | 4.07 [2.9,5.4] | 16.70 [10.8,23.8] | 3.00 [2.1,4.1] | 7.66 [5.8,9.6] | 9.72 [8.0,11.6] | 8.67 [7.1,10.3] |
| oa_a16 | 2.27 [1.4,3.3] | 4.92 [3.5,6.5] | 25.04 [20.4,29.9] | 3.90 [2.8,5.2] | 16.74 [10.6,24.2] | 2.65 [1.7,3.7] | 7.49 [5.5,9.6] | 10.12 [8.3,12.1] | 9.00 [7.4,10.7] |
| switch | 2.44 [1.6,3.5] | 5.65 [4.1,7.3] | 25.30 [20.7,30.1] | 3.90 [2.9,5.0] | 16.87 [10.7,24.4] | 2.44 [1.6,3.4] | 7.53 [5.6,9.6] | 10.28 [8.5,12.3] | 9.16 [7.5,10.9] |
| switch_tau* | 2.48 [1.6,3.6] | 5.61 [4.1,7.2] | 25.47 [20.8,30.4] | 3.77 [2.8,4.9] | 16.35 [10.4,23.4] | 2.18 [1.4,3.1] | 7.53 [5.6,9.6] | 10.15 [8.4,12.1] | 9.06 [7.5,10.8] |
| step* | 2.27 [1.4,3.3] | 4.20 [3.0,5.4] | 19.78 [15.6,24.4] | 3.85 [2.7,5.1] | 15.71 [9.9,22.6] | 2.70 [1.8,3.8] | 7.32 [5.2,9.6] | 8.93 [7.2,10.8] | 7.97 [6.4,9.6] |
| enh_lm | 2.48 [1.6,3.6] | 5.48 [4.1,7.0] | 25.51 [20.8,30.5] | 3.77 [2.8,4.9] | 16.35 [10.4,23.4] | 2.23 [1.4,3.2] | 7.53 [5.6,9.6] | 10.15 [8.4,12.1] | 9.05 [7.5,10.7] |
| fixed_0.5_lm | 2.35 [1.4,3.4] | 4.54 [3.5,5.7] | 36.60 [29.1,44.3] | 4.32 [3.2,5.6] | 21.28 [14.8,28.7] | 3.25 [2.2,4.4] | 12.11 [9.0,15.4] | 13.68 [11.3,16.2] | 12.07 [10.0,14.2] |
| oracle_min | 2.05 [1.2,3.1] | 4.62 [3.4,5.9] | 25.21 [20.6,30.0] | 3.38 [2.3,4.5] | 15.50 [9.9,22.3] | 1.97 [1.2,2.9] | 7.45 [5.5,9.4] | 9.69 [8.0,11.5] | 8.60 [7.1,10.2] |

| scope: A - B | diff (pp) | 95% CI |
|---|---|---|
| all: oa - fixed_w* | +0.58 | [+0.29, +0.85] |
| all: oa_alpha* - fixed_w* | +0.73 | [+0.38, +1.09] |
| all: switch - fixed_w* | +1.23 | [+0.77, +1.72] |
| all: switch_tau* - fixed_w* | +1.13 | [+0.67, +1.61] |
| all: step* - fixed_w* | +0.04 | [-0.12, +0.19] |
| all: oa - raw | -17.97 | [-19.67, -16.16] |
| all: oa - enh | -0.53 | [-1.05, -0.04] |
| all: fixed_w* - enh | -1.11 | [-1.58, -0.67] |
| all: enh - raw | -17.44 | [-19.11, -15.67] |
| all: fixed_0.5_lm - fixed_0.5 | -1.55 | [-1.83, -1.27] |
| all: oracle_min - fixed_w* | +0.67 | [+0.19, +1.13] |
| gnoise.3: enh - raw | -5.69 | [-8.04, -3.52] |
| gnoise.4: enh - raw | -52.14 | [-56.26, -47.76] |
| env_noise.3: enh - raw | -2.74 | [-3.71, -1.78] |
| env_noise.4: enh - raw | -26.58 | [-33.29, -19.99] |
| env_noise_wham.3: enh - raw | -2.01 | [-3.09, -1.04] |
| env_noise_wham.4: enh - raw | -33.18 | [-38.74, -27.57] |

Ranking: AUC of (c_raw - c_enh) for 'raw has fewer errors' among non-tied items

| set | n | tie frac | non-tied | raw better | AUC [CI] | acc argmax |
|---|---|---|---|---|---|---|
| test_all | 756 | 0.396 | 457 | 48 | 0.872 [0.83, 0.91] | 0.88 |
| test_noisy | 648 | 0.315 | 444 | 39 | 0.866 [0.82, 0.91] | 0.894 |
| dev_all | 364 | 0.486 | 187 | 21 | 0.871 [0.82, 0.92] | 0.872 |

### 4.3 Whisper-small (model-size dependence; optional)

Same protocol; dev-selected w* = 0.25, alpha* = 4. Summary (test, all conditions): raw 9.64 %, enhanced 9.42 %, fixed w* 7.18 %, Conf-OA 7.17 % (Conf-OA - w* = -0.01 pp [-0.39, +0.33]), Conf-Switch 8.39 % (+1.21 [0.54, 1.95] vs w*). The pattern is the same as for large-v3 (S' median 0.499, IQR [0.492, 0.502]): enhanced alone is not better than raw pooled (-0.22 [-1.02, +0.58]; white 0 dB +4.88 [1.44, 8.54], WHAM! 0 dB -3.47 [-5.24, -1.73]), any mix is better than both, and confidence-weighting equals the fixed weight. The smaller model gains more from mixing (-2.47 pp [-3.35, -1.77] for Conf-OA vs raw) and has a lower tie fraction (0.53) with ranking AUC 0.784 [0.74, 0.83].

### 4.4 Second enhancer FRCRN_SE_16K (three 0 dB conditions only; replication)

FRCRN (ClearerVoice, segmented decode as `spikes/enhance_clearvoice.py`) on the three 0 dB conditions (160 utterances each; same dev/test speakers; parameters re-tuned on dev for this enhancer). OPD (median dB, N / A): white 0 dB -22.6 / -13.6, MS-SNSD -20.4 / -11.9, WHAM! -19.2 / -11.4 (MossFormerGAN: -22.3 / -14.2, -22.4 / -14.0, -21.4 / -13.1): artifact-dominated as well, slightly more artifact than MossFormerGAN. Whisper-large-v3 (TEST, 0 dB conditions pooled): raw 8.70 %, enhanced 10.77 % (enh - raw +2.07 pp [0.47, 3.51]; white +7.41 [5.17, 9.83], MS-SNSD -1.84 [-6.21, +1.79], WHAM! +0.64 [-0.62, +1.86]), fixed w* (0.5) 7.55 %, Conf-OA 7.48 % (Conf-OA - w* = -0.07 [-0.21, +0.04]); wav2vec2: raw 53.75, enhanced 18.68, fixed w* (0.1) 16.22, Conf-OA 16.64 (+0.41 [-0.20, +1.01] vs w*), alpha*-Conf-OA +1.03 [0.30, 1.73] worse, Conf-Switch +2.44 [1.31, 3.57] worse. So the conclusions of 4.1/4.2 (enhancement can hurt Whisper on white noise; mixing helps; Conf-OA = fixed w; confidence does not beat the dev-selected w) replicate with a second enhancer, on the 0 dB conditions only.

### 4.5 Figures

- `figures/fig2_condition.{png,pdf}`: TEST WER per condition for raw / enhanced / dev-selected fixed w* / Conf-OA / alpha*-Conf-OA (both recognizers).
- `figures/fig3_weights.{png,pdf}`: distribution of the Conf-OA weight S' and of the alpha-sharpened weights.

### 4.6 Reading of the fusion results

**Primary question (does confidence give information beyond a well-chosen fixed w?), answered per recognizer on held-out TEST speakers:**

- **Whisper-large-v3: no measurable gain.** Dev-selected fixed w* = 0.5 (4.28 % WER, all conditions) vs Conf-OA 4.24 %: difference -0.04 pp [-0.16, +0.07]. This is expected: the Whisper confidence is nearly saturated, so S' = c_raw/(c_raw + c_enh) has median 0.499, IQR [0.493, 0.502], i.e. Conf-OA *is* fixed w = 0.5 for almost every utterance. alpha-sharpening (a in 2..16) does spread the weights (a = 16: IQR [0.40, 0.53], range 0..1) but the dev-selected alpha* = 8 is not better than Conf-OA (+0.11 pp [-0.02, +0.26]) or than fixed w* (+0.07 pp [-0.09, +0.24]); a = 16 is worse (4.64 %). Hard switching (Conf-Switch 4.62 %, margin-tuned switch 4.72 %) is worse than fixed w* by +0.34 [-0.39, +0.88] / +0.44 [-0.25, +0.95] pp (not distinguishable). The one-grid-step rule that starts at w* and moves toward the more confident side changes nothing (+0.02 pp [-0.05, +0.11]). The test-oracle fixed weight (0.25, 4.03 %) and the condition-aware dev weights (4.01 %) are about 0.25 pp better than the single dev-selected w* but CIs include 0, and Conf-OA does not reach them either (+0.23 [-0.13, +0.86] vs `fixed_w_cond`).
- **wav2vec2-large-960h: the verdict depends on the grid (stated openly).** (a) *Pre-specified grid* {0, 0.25, 0.5, 0.75, 1}: dev-selected w* = 0 (enhanced only, 9.04 %); Conf-OA 8.51 % is better by 0.53 pp [0.04, 1.05]. (b) *Post-hoc finer grid* (w in 0.05..0.4 added after seeing (a)): dev-selected w* = 0.1 gives 7.93 % and Conf-OA is +0.58 pp [0.29, 0.85] *worse*; alpha*-Conf-OA (alpha* = 2) +0.73 pp [0.38, 1.09] worse; Conf-Switch +1.23 pp [0.77, 1.72] worse; so the gain in (a) was an *offset* (S' median 0.24 at 0 dB behaves like a small fixed w), not per-utterance information. (c) *Pre-specified replication* (FRCRN, fine grid decoded in advance, 0 dB conditions): Conf-OA - w* = +0.41 pp [-0.20, +1.01], same sign as (b), not distinguishable. `fixed_w_cond` (per-condition dev weights) is a post-hoc diagnostic.
- **Does SE help or hurt, summarised (TEST, paired speaker bootstrap enhanced - raw, pp):** Whisper-large-v3 raw 5.10 / enhanced 5.79 (pooled +0.69 [-0.23, +1.58]) / best mix about 4.0-4.3 %; per condition: white noise 10 dB +1.16 [0.62, 1.79] and 0 dB +7.32 [5.11, 9.77] (SE hurts), WHAM! 0 dB -1.84 [-3.14, -0.55] (helps), WHAM! 10 dB +1.63 [-0.35, +5.21] (one erasure case, F1), MS-SNSD 0 dB -3.04 [-7.45, +0.81] and 10 dB -0.34 [-0.88, +0.13] (point estimates help, not distinguishable). wav2vec2 raw 26.49 / enhanced 9.04 / best mix 7.93 %, every noisy condition significantly better (e.g. white 0 dB -52.14 [-56.26, -47.76]) and clean neutral (2.23 -> 2.48 %).
- **Ranking analysis.** Among items where raw and enhanced have different error counts, c_raw - c_enh predicts which is better with AUC 0.75 [0.69, 0.81] (Whisper, test noisy, 225 non-tied of 648 items, tie fraction 0.65) and 0.87 [0.82, 0.91] (wav2vec2, 444 non-tied of 648, tie fraction 0.32); the wav2vec2 result is partly the prior (91 % of non-tied noisy items are better enhanced). The ranking is therefore informative, but (i) too few items are decisive for it to pay in WER, (ii) it does not move the weight in the right amount (S' saturation) and (iii) it fails on the confidently-hallucinated items (F3).
- **Mixing is a different operation from selecting.** The per-utterance oracle that picks the better of raw/enhanced (uses references; diagnostic) reaches 3.57 % (Whisper-large-v3) but 8.60 % for wav2vec2, where the dev-selected fixed mix (7.93 %) is *better than the oracle selection* (+0.67 pp [0.19, 1.13] for oracle_min - w*): combining the signals reduces the artifact below what either hypothesis alone can offer, so hard confidence switching (even a perfect selector) is the wrong control class for a non-robust recognizer; for Whisper the oracle selector is 0.72 pp [0.08, 1.55] better than fixed w*, which is the headroom an ideal confidence signal could use (the actual switch is 0.34 pp worse).

## 5. OPD mechanism (Experiment 2)

### 5.1 What the enhancer does to the signal (median over the 160 utterances; dB relative to the target energy)

| condition | input SNR | residual noise N after SE | artifact A after SE | SAR |
|---|---|---|---|---|
| gnoise sev 3 / 4 | 10.0 / 0.0 | -26.2 / -22.3 | -19.8 / -14.2 | 19.8 / 14.2 |
| env_noise sev 3 / 4 | 10.0 / 0.1 | -26.5 / -22.4 | -20.2 / -14.0 | 20.2 / 14.0 |
| wham sev 3 / 4 | 10.0 / 0.1 | -25.2 / -21.4 | -19.5 / -13.1 | 19.5 / 13.2 |

(`N = 10 log10(e_noise/e_target)`, `A = 10 log10(e_artif/e_target)` of the enhanced signal; the raw signal has A ~ -170 dB, i.e. none; `data/gold/A/opd_items_MossFormerGAN_SE_16K.jsonl`.) After enhancement the remaining error is artifact-dominated in every condition (A is 6 to 8 dB above N).

### 5.2 The fixed-weight mix moves along a noise/artifact trade-off (linear in w)

OPD of `w*y + (1-w)*x_hat` is linear in w (verified numerically, error 1e-12): `target(w) = w target(y) + (1-w) target(x_hat)`, likewise for the noise and artifact components (raw `y` has no artifact: `e_artif(w) = (1-w) e_artif(x_hat)`, so the artifact level falls as `20 log10(1-w)` while the noise level rises). Median levels (all items, 0 dB input): w = 0: N -22.0 dB, A -13.6 dB; w = 0.25: N -10.4 / A -16.2; w = 0.5: N -5.5 / A -19.8; w = 0.75: N -2.3 / A -25.9 (10 dB input: w = 0: -26.0 / -19.8; w = 0.5: -14.9 / -25.9). So w = 0.5 trades 16.5 dB more noise for 6 dB less artifact at 0 dB. Figure `figures/fig1_tradeoff.{png,pdf}` (top: WER vs w for both recognizers with speaker-bootstrap bands, all 40 speakers; bottom: N(w) and A(w)).

### 5.3 Direct scaling analysis (causal test; 0 dB items, all 160 utterances x 3 noises, descriptive)

`tn` = s_target + e_noise (artifact removed), `ta` = s_target + e_artif (residual noise removed), `t` = s_target only, `tnm` = s_target + e_noise rescaled to the *energy of the artifact*, `tam` = s_target + e_artif rescaled to the *energy of the noise* (energy-matched controls; they remove the confound that the artifact has more energy than the noise). WER %, [95 % speaker bootstrap]:

| recognizer | scope | raw y | enhanced x_hat | artifact removed (t+e_noise) | noise removed (t+e_artif) | target only | noise at ARTIFACT energy (t+e_noise*) | artifact at NOISE energy (t+e_artif*) |
|---|---|---|---|---|---|---|---|---|
| lv3 | all 0 dB (n=480) | 8.4 [6.4,10.6] | 9.3 [7.7,11.1] | 2.4 [1.6,3.5] | 6.0 [4.7,7.5] | 1.9 [1.2,2.7] | 2.4 [1.6,3.4] | 2.3 [1.5,3.2] |
| lv3 | env_noise.4 (n=160) | 10.6 [6.9,14.9] | 7.8 [5.8,10.2] | 3.2 [1.7,5.5] | 5.2 [3.9,6.7] | 2.0 [1.2,2.8] | 2.3 [1.5,3.3] | 2.6 [1.7,3.7] |
| lv3 | env_noise_wham.4 (n=160) | 5.8 [4.3,7.4] | 4.4 [3.3,5.6] | 2.0 [1.3,3.0] | 4.1 [3.0,5.3] | 2.0 [1.3,2.8] | 2.3 [1.5,3.3] | 2.2 [1.4,3.1] |
| lv3 | gnoise.4 (n=160) | 8.9 [6.8,11.5] | 15.7 [12.7,19.0] | 2.0 [1.3,3.0] | 8.7 [6.7,11.2] | 1.9 [1.2,2.7] | 2.5 [1.6,3.6] | 2.0 [1.3,2.9] |

**Observed.** (i) The target component alone gives clean-level WER (Whisper 1.9 %, wav2vec2 2.8 %): the target information survives SE. (ii) Removing the artifact leaves WER at 2.4 % (Whisper) / 4.9 % (wav2vec2) although 22 dB-SNR noise remains; removing the noise but keeping the artifact leaves 6.0 % / 12.3 %. (iii) Energy-matched at the artifact's level (about -14 dB): noise `tnm` costs Whisper 2.4 % but the artifact itself (`ta`) 6.0 % (white noise: 2.5 % vs 8.7 %), wav2vec2 5.8 % vs 12.3 % (white noise: 5.3 % vs 17.3 %): **at that energy the artifact is more harmful than additive noise, for both recognizers**; at the residual-noise level (-22 dB) the matched pair is a null (`tn` vs `tam`: Whisper 2.4 vs 2.3 %, wav2vec2 4.9 vs 5.0 %, both at the target-only floor), so the claim is about the -14 dB regime, not a universal per-energy ratio. This agrees with the claim of 2201.06685 / 2404.14860 (paper-reported) for a different enhancer/dataset. (iv) The full `x_hat` is worse than either partial signal (Whisper `gnoise.4`: 15.7 % vs 2.0 % and 8.7 %), i.e. noise and artifact together look far from additive in WER. **Caveat: cross-path comparison.** `enh` was decoded by `decode.py`, the DSA variants by `dsa.py`; the reconstruction `t + e_noise + e_artif` was never decoded through the DSA path (control not run, the VM was destroyed), so a pipeline difference is not excluded. (**Hypothesis**: residual noise at -22 dB is harmless alone, but together with the artifact the speech-like spectral smear is no longer separable by the recognizer; not tested). (v) The 0 dB `env_noise` raw error for Whisper is dominated by transcribing the interfering speech in the noise (Sec. 8), which the enhancer removes.

### 5.4 Per-utterance relation between ASR outcome and OPD levels (descriptive, all 40 speakers, nothing tuned)

`dWER = (errors(enh) - errors(raw)) / n_ref_words`, `dConf = c_raw - c_enh`, Spearman rho with 95 % speaker-bootstrap CI.

#### lv3: Spearman rho between ASR outcome and OPD of the enhanced signal (noisy items n=960, 40 speakers; CI = speaker bootstrap)

| y vs x | pooled rho [CI] | mean within-condition rho |
|---|---|---|
| dW,N | -0.009 [-0.08,+0.06] | -0.110 |
| dW,A | +0.021 [-0.06,+0.10] | -0.104 |
| dW,dN | -0.138 [-0.21,-0.07] | -0.109 |

mean dWER (pp) by artifact tercile (A = artifact energy / target energy, dB): T0 A in [-27.5, -19.3]: +0.71 (n=320); T1 A in [-19.2, -14.6]: +1.51 (n=320); T2 A in [-14.6, -4.9]: -0.17 (n=320)

#### w2v: Spearman rho between ASR outcome and OPD of the enhanced signal (noisy items n=960, 40 speakers; CI = speaker bootstrap)

| y vs x | pooled rho [CI] | mean within-condition rho |
|---|---|---|
| dW,N | -0.491 [-0.56,-0.42] | -0.084 |
| dW,A | -0.601 [-0.65,-0.55] | -0.109 |
| dW,dN | +0.414 [+0.35,+0.48] | -0.079 |

mean dWER (pp) by artifact tercile (A = artifact energy / target energy, dB): T0 A in [-27.5, -19.3]: -3.30 (n=320); T1 A in [-19.2, -14.6]: -14.60 (n=320); T2 A in [-14.6, -4.9]: -37.05 (n=320)

**Observed / caveat.** Artifact *level* does not predict per-item harm for Whisper: MossFormerGAN (this table) has mean dWER +0.71 / +1.51 / -0.17 pp over the artifact terciles (low / mid / high A; the low-A tercile is mostly 10 dB items, non-monotone), and with FRCRN (0 dB items only, `opd_stats_FRCRN_SE_16K.md`) the lowest-A tercile has the largest harm (+4.95, +2.46, -1.93 pp), dominated by white noise where A is lowest but SE hurts most, i.e. harm depends on the noise type, not on the artifact energy alone; for wav2vec2 the pooled correlations (dWER vs artifact level A: rho = -0.60) are driven by the *input SNR*: at 0 dB both the artifact level and the benefit of enhancement are large; the within-condition correlations are about -0.1 (weak). For Whisper the per-utterance relation is essentially absent (pooled |rho| <= 0.14, within-condition about -0.1; most items are error-ties, so dWER is a coarse variable). Thus OPD levels do **not** predict per-utterance harm in this data; the condition and the recognizer's sensitivity do. The DSA (5.3) is the causal evidence, the correlation is not.

## 6. Mechanistic insight (what the evidence supports)

1. SE improves SNR by 16 to 22 dB at the price of an artifact whose energy exceeds the residual noise (observed, OPD). The artifact is the component that the recognizers cannot ignore at the energies this enhancer produces: at -14 dB it costs 2.5x (Whisper) to 3x (wav2vec2) more WER than noise of the same energy (DSA, observed); at -22 dB both are harmless (null, same table).
2. Recognizers differ in how much *noise* they tolerate: Whisper-large-v3 (trained on 680k h of weakly supervised web audio, paper-reported) loses little at 5 to 6 dB residual noise but is hurt by the artifact, so mixing raw back (w 0.25 to 0.5) is optimal; wav2vec2-large-960h (clean read speech) cannot tolerate noise and the optimum is w = 0.1. The same fusion *signal* is therefore good for one recognizer and bad for the other: a controller must be recognizer-aware (observed for 2 recognizers; the model-size dependence is in 4.3).
3. Confidence is informative about which of two hypotheses is better (AUC 0.75 / 0.87) but (a) most items are error ties and carry no signal, (b) Whisper's confidence is nearly saturated (clean 0.94, raw 0 dB 0.88-0.89) so S' collapses to 0.5, (c) the information that confidence adds is largely the condition-level prior that a single dev-tuned w already captures, (d) high confidence is not a guarantee of correctness: Whisper hallucinates fluent speech from speech-like background with confidence 0.94 (Sec. 8). Consequently neither Conf-OA nor alpha-sharpening nor margin switching beats the best fixed w on held-out speakers.
4. Why Conf-OA appeared to help wav2vec2 in the spikes: for non-robust recognizers confidence is low on the noisy signal (wav2vec2 S' median 0.24 at 0 dB with 20 % of the items below 0.1, 0.48 at 10 dB, 0.50 clean; Whisper: 0.498 at every level), so S' < 0.5 *behaves like* a fixed w < 0.5; the offset, not the per-utterance information, is what pays (dev-selected fixed w = 0.1 is better than Conf-OA by 0.58 pp [0.29, 0.85]).

## 7. Gain/level and alignment controls

- Alignment: xcorr lag between raw and enhanced = 0 samples for all decoded items (`max_abs_lag` in the metrics files); OPD uses causal delays 0..511, so a non-causal lead would have been booked as artifact: none observed.
- Level: RMS-matching the enhanced signal changes the 0.5 mixture by +0.00 pp [-0.15, +0.14] for Whisper (`fixed_0.5_lm - fixed_0.5`, all conditions) and by -1.55 pp [-1.83, -1.27] for wav2vec2; for wav2vec2 this is **not a loudness effect** (the model normalises its input) but a changed effective mix: at 0 dB the enhanced/raw RMS ratio is about 0.7, so RMS-matching raises the enhanced component by about 1.4x and lowers the effective raw weight of the nominal 0.5 mix to about 0.41, which the model prefers (its optimum is w = 0.1). `enh_lm` (enhanced alone, RMS-matched) equals `enh` for wav2vec2 by construction (the model normalises every input to zero mean / unit variance), so that row is only meaningful for Whisper (6.11 % vs 5.79 % `enh`).

## 8. Representative failure cases (all 160 utterances; transcripts; descriptive)

Selected from `data/gold/A/cases.md` (generated by `cases.py`; full lists there). Errors = word errors after normalisation; conf = Whisper exp(mean token log-prob) or wav2vec2 Eq. 5; S' = Conf-OA raw weight. (observed, single items; they illustrate failure modes, they do not estimate frequencies)

**F1. The enhancer erases the speech (Whisper-large-v3, WHAM! 10 dB, `3729-6852-0004`, 41 reference words).** raw (err 0, conf 0.969): "Her face was an enigma, for it inspired everyone with the warmest sympathy. And yet, ..." ; enhanced (err 40, conf 0.635): "Mm-hmm." ; Conf-OA (S' 0.604, err 0) recovers the raw transcript. Here confidence ranks correctly and the fusion is safe; it is the kind of catastrophic enhancer failure that makes enhanced-only worse than raw for Whisper on average.

**F2. Artifact-induced substitutions (Whisper, white noise 0 dB, `7729-102255-0003`).** raw (err 2, conf 0.880) is nearly perfect; enhanced (err 14, conf 0.820): "...the numerical strength of this action was without equal while on extraordinary occasion the two thousand border ruffian reserves lining a little quarter back for an equal safe line should at any time ..." (fluent but wrong words: phonetically plausible substitutions, no deletions); Conf-OA (S' 0.518) err 5. Error-type counts for the whole condition: substitutions 239 -> 437 (raw -> enhanced), deletions 36 -> 53, insertions 30 -> 47.

**F3. Confident hallucination of background speech (Whisper, MS-SNSD `env_noise` 0 dB).** The MS-SNSD noise set evidently contains conversational speech (inferred from the recurring background transcripts below; the noise files themselves were not inspected). The raw signal is transcribed as the *background* speaker, with high confidence: `8463-287645-0011`: reference "she was a large homely woman they were common white people with no reputation in the community"; raw (err 34, conf 0.936): "And I kind of just told them that we had an idea to do a 24-hour event. And I asked them basically what it's going to cost for us..." ; enhanced (err 5, conf 0.760): "She was a large, tall woman. They were common white people. No reputation." Confidence ranks the WRONG hypothesis higher (0.936 > 0.760), Conf-OA (S' 0.552, err 33) and Conf-Switch both keep the hallucination. Same pattern in `2961-960-0019` (raw err 34, conf 0.865 vs enhanced err 10, conf 0.749) and `8455-210777-0055` (raw err 25, conf 0.879 vs enhanced err 5, conf 0.853). The same background sentences recur across different utterances (the noise file is reused), which is why `env_noise` is where SE helps Whisper most (8.1 vs 11.1 % TEST WER at 0 dB).

**F4. The fusion keeps the interferer (Whisper, `env_noise` 0 dB, `5639-40744-0004`).** raw (err 38, conf 0.878): "So in a lot of ways, it's a gig." (only the background); enhanced (err 11, conf 0.902) transcribes the target and also the background tail; Conf-OA (S' 0.493, err 38) returns the raw error; the reverse case `4507-16021-0034` (raw err 0, conf 0.889; enhanced err 7, conf 0.779) gives Conf-OA err 45 ("And I kind of just told them ..."): in this item a 53/47 mixture of a clean-ish target and an interferer flipped Whisper to the interferer entirely (single item), i.e. linear observation adding is not safe against speech-like noise (mix-induced hallucination).

**F5. A case where confidence is decisive (wav2vec2, `env_noise` 0 dB, `8224-274384-0001`).** raw (err 44, conf 0.011): "he spottyshgenero a comish pe gret a peres tec ..." (garbage characters); enhanced (err 2, conf 0.617) is correct; Conf-OA S' = 0.017, err 2. For a non-robust CTC model the confidence collapses on unusable input (wav2vec2 S' median 0.24 at 0 dB, 20 % of 0 dB items below 0.1; Whisper 0.498), so S' < 0.5 behaves like a small fixed w; a fixed w = 0.1 achieves the same without the confidence computation (Sec. 4.2/6).

Error types (S/D/I counts, 0 dB conditions, all 160 utterances; Whisper's enhancement damage on white noise is substitutions: 239 -> 437):

| recognizer | condition | method | S | D | I | words | WER % |
|---|---|---|---|---|---|---|---|
| lv3 | gnoise.4 (n=160) | raw | 239 | 36 | 30 | 3415 | 8.9 |
| lv3 | gnoise.4 (n=160) | enh | 437 | 53 | 47 | 3415 | 15.7 |
| lv3 | gnoise.4 (n=160) | oa | 187 | 30 | 19 | 3415 | 6.9 |
| lv3 | env_noise.4 (n=160) | raw | 253 | 68 | 42 | 3415 | 10.6 |
| lv3 | env_noise.4 (n=160) | enh | 172 | 60 | 36 | 3415 | 7.8 |
| lv3 | env_noise.4 (n=160) | oa | 186 | 52 | 64 | 3415 | 8.8 |
| lv3 | env_noise_wham.4 (n=160) | raw | 138 | 38 | 21 | 3415 | 5.8 |
| lv3 | env_noise_wham.4 (n=160) | enh | 105 | 31 | 14 | 3415 | 4.4 |
| lv3 | env_noise_wham.4 (n=160) | oa | 101 | 28 | 13 | 3415 | 4.2 |
| lv3 | gnoise.3 (n=160) | raw | 69 | 15 | 6 | 3415 | 2.6 |
| lv3 | gnoise.3 (n=160) | enh | 91 | 17 | 10 | 3415 | 3.5 |
| lv3 | gnoise.3 (n=160) | oa | 66 | 12 | 7 | 3415 | 2.5 |

## 9. Limitations (candid)

- One enhancer for the main study (second enhancer FRCRN only on the 0 dB conditions, Sec. 4.4); one dataset family (read English, LibriSpeech with additive synthetic noise), 27 test speakers / 108 utterances; 3 noise types. CIs are speaker-clustered and wide; differences under ~0.5 pp are not resolved.
- The dev set is small (13 speakers, 52 utterances), so dev-selected w* can miss the test optimum (Whisper: dev 0.5 vs test-oracle 0.25; the difference in WER is 0.25 pp, within CI).
- The fusion grid for Whisper is coarse (0.25 steps); wav2vec2 got a finer grid. A finer Whisper grid might move the "fixed vs Conf-OA" comparison by a few tenths of a point.
- Whisper decoding is batched (one token differed in 12 checked items); the paper's Eq. 4 confidence (timestamps, temperature fallback) is not used (see `spikes/RESULTS.md` sec. 7.3).
- MS-SNSD `env_noise` contains speech-like noise: Whisper's raw errors there are partly "correctly transcribing the wrong speaker", which is a different failure from acoustic degradation; OPD treats the interferer as noise. 41/160 `env_noise.4` items have clipped samples and up to 2 dB SNR deviation (`n = y - s` still exact).
- Utterance-disjoint, not speaker-disjoint, from the exploratory spikes.
- OPD uses 512 causal taps; it is a linear-subspace decomposition: artifacts that are linearly predictable from s or n within 32 ms are booked as target/noise. "Artifact" is therefore defined by the decomposition, not by listening.
- The DSA components are not what a real enhancer would output at other settings (they are decompositions of one output); the energy-matched controls test equal energy, not equal perceptual impact.
- Correlational analyses (5.4) are confounded by input SNR.
- No experiment used a VBD benchmark, entropy-confidence or training-time methods (not run).

## 10. Improvement ideas and unresolved hypotheses (hypotheses unless a result is cited)

1. **Recognizer-aware w selection**: since the optimal w differs between recognizers (0.1 vs 0.25-0.5), a per-recognizer calibration on a small dev set (as done here) is the cheapest baseline any confidence method must beat; Conf-OA never did on held-out speakers.
2. **Artifact-targeted fusion rather than a global weight** (hypothesis): fuse in the time-frequency regions where the enhancer's output departs from a smoothed version of the input (artifact proxy without references), instead of utterance-level weights; frame-level Conf-OA with wav2vec2 was in the spike.
3. **Error-aware confidence**: calibrate the confidence statistic on the *difference* c_raw - c_enh with a margin (switch with margin and the step rule were tested: not better than fixed w*); a detector of "Whisper is hallucinating" (e.g. compression ratio, speech-likeness of the background) might add information that token confidence lacks (Sec. 8; untested).
4. **Direct scaling as a training/selection diagnostic**: decode `s_target + w_a e_artif` curves for new enhancers to rank them by artifact harmfulness rather than SI-SDR.
5. **Unresolved:** why the full enhanced signal is much worse than both `t + e_noise` and `t + e_artif` (super-additivity, 5.3 iv).

## 11. What to understand deeply (reading list for the report)

- **Conf-OA 2602.20967v2:** Sec. 2 equations 1 (fusion), 3 (S'), 4 (Whisper confidence from avg_logprob and segment durations), 5 (wav2vec2 confidence: Tsallis entropy token confidences, geometric mean), 6 (switching); the question to answer is "what is the information in S' beyond a constant?". Code: `spikes/confoa.py`, `spikes/w2v.py`, `experiments/A_se_control/decode.py` (weights), `analyze.py` (dev tuning, bootstrap, AUC).
- **OPD:** 2201.06685 Sec. 2.1 (Eqs. 1-6), Sec. 3.1 (DSA, Eq. 7), Sec. 3.2 + Prop. 1 (OA improves SAR when `<x_hat, y> > 0`); 2404.14860 Sec. III-B/C (L = 512, SDR/SIR/SNR/SAR definitions Eqs. 12-15). Code: `opd.py` (Gram matrices from FFT correlations, normal equations), the linearity check in `opd_items.py`.
- **Experiments to be able to explain:** (i) the dev-tuned fixed w versus Conf-OA (offset vs information, Sec. 4.2); (ii) the energy-matched DSA table (artifact vs noise per unit energy); (iii) the trade-off figure (fig1): why the optimum of w differs between recognizers; (iv) the ranking analysis: why AUC 0.75 with 65 % ties does not translate into WER gains; (v) the alignment/scale verification that licenses OPD on SRB.
- Statistics: the speaker-cluster bootstrap (resampling the 27 independent units), the difference between dev-selected and test-oracle parameters.

## 12. Candid assessment of this track

- **Scientific depth:** moderate-to-good for a one-day study: the primary question (information beyond a fixed weight) is answered with a protocol fixed before the test evaluation (dev tuning, single test evaluation, oracle rows labelled, clustered CIs; not formally pre-registered) and a mechanism (OPD + DSA with energy-matched controls) is tested causally rather than only correlated. Weak points: one enhancer, small speaker count, coarse Whisper grid, no listening/quality metrics.
- **Evidence quality:** the DSA effects (artifact vs noise per unit energy) and the "SE hurts Whisper on white noise" result are large relative to the CIs; the "Conf-OA = fixed w" result is a *null* with CIs of about +-0.15 pp (Whisper); for wav2vec2 the verdict depends on the grid (pre-specified grid: Conf-OA better by 0.53 pp; post-hoc finer grid: worse by 0.58 pp; pre-specified FRCRN replication: +0.41 [-0.20, +1.01]), which is itself the finding (offset vs information); everything involving pooled differences below 0.5 pp is unresolved.
- **Reproducibility:** all scripts, manifests, per-utterance decodes and metrics are in `experiments/A_se_control/` and `data/{silver,gold}/A/`; SRB selection is by fixed ids; the VM recipe is recorded; the main non-determinism is bf16 batching.
- **Learning value:** high: forces the separation of offset vs information in a confidence-weighted method, shows how to make an artifact claim causal with OPD/DSA, and exposes how the severity mapping of a public benchmark can silently differ between paper and code.

## 13. Files

Code `experiments/A_se_control/*.py`; selection `data/silver/A/manifest_sel.jsonl`, `enh_*_manifest.jsonl`; per-utterance raw/enhanced/fused decodes with confidences `data/gold/A/dec_*.jsonl`; full tables `tables_*.md`, `metrics_*.json`; `opd_items_*.jsonl`, `opd_stats_*`, `dsa_*`, `srb_check.json`, `cases.md`, `errtypes.md`; figures `experiments/A_se_control/figures/*.{png,pdf}`; status `STATUS.md`.
