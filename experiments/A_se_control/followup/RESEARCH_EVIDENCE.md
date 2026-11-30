# Track A · Speech enhancement as an ASR inference control

30 November 2026, GMT+7. Companion to the [formal English evaluation](../RESULTS.md) and [offline Vietnamese demo](../vi_transfer/DEMO_INDEX.md). The [frozen plan](PLAN.md) records which comparisons were specified before decoding.

## Evidence scope

| Evidence | Valid interpretation |
| --- | --- |
| Formal SRB English recognition, RESULTS §4 | Held-out speakers for the original selection, 108 utterances from 27 speakers. Direct waveform recognition comparisons are independent of the OPD solver. |
| Current English SRB replay | Previously viewed sources. A matched analysis of the original 0 dB cells and clean anchors. Any true-noise interpretation on SRB depends on the additive provenance and is reported with an unclipped sensitivity. |
| VIVOS synthetic additive evaluation | Newly selected utterances, speaker-disjoint dev and test within A. The English weight .5 for Whisper-large-v3 was frozen. Mean performance depends on the selected corpus, corruption recipe and recognizer. |
| DSA and WER-OA | Reference-dependent interventions or diagnostics. Both require labels unavailable during ordinary inference. |
| FLEURS demo | Two previously decoded examples, chosen after inspection to show opposite outcomes. |

The formal English all-condition test has 16,352 reference words, 2,336 per condition. The Whisper-large-v3 WER is 5.10% raw, 5.79% enhanced, 4.28% with dev-selected fixed .5, and 4.24% with Conf-OA. The paired Conf-OA minus fixed difference is −0.04 percentage points, 95% CI [−0.16, +0.07]. Enhancement changes WER by +7.32 pp in white 0 dB and −1.84 pp in WHAM 0 dB. Whisper-small uses .25 (7.18% fixed, 7.17% Conf-OA). The original wav2vec2-large-960h analysis selects .10 on its finer dev grid after a post-hoc grid extension (7.93% fixed, 8.51% Conf-OA). See the exact paired comparisons, FRCRN replication conditions, and controls in [RESULTS §4](../RESULTS.md#4-fusion-comparison-on-held-out-test-experiment-1).

## Projection and provenance correction

Let $D_\tau u[t]=u[t-\tau]$ for $t\in[0,T-1]$ with zeros outside the source. For the single-target case the design matrices contain $D_\tau s$ or both $D_\tau s,D_\tau n$, $\tau=0,\ldots,511$. The projections give $t=P_s\hat x$, $e_n=(P_{s,n}-P_s)\hat x$, and $e_a=(I-P_{s,n})\hat x$. This is the single-target specialization of §III-B, Eqs. 4–11. It permits a 512-tap distortion within the target span. The three components need not correspond to perceptually identifiable sound sources. [Ochiai et al., TASLP 2024](https://arxiv.org/html/2404.14860#S3.SS2)

The old method formed $G_{\rm full}$ from FFT cross-correlations over the padded convolution support and returned only its first $T$ samples. For the $T$-sample design, subtract the tail Gram to obtain $G_T=G_{\rm full}-A_{\rm tail}^{\mathsf T}A_{\rm tail}$, where $A_{\rm tail}$ contains the final $511$ rows of the delayed padded design. The right hand side stays the same because the padded estimate is zero there. The lag sign and Toeplitz entries were already correct. The original `or True` disabled the orthogonality check. [finite_opd.py](finite_opd.py)

On four synthetic checks (T=1,000/L=128 and T=5,000/L=512, single and joint bases), the old truncated fit differed from the exact T-length fit by 8.43–14.28% relative to the exact fit. The exact T-length fit agreed with explicit pivoted QR within 1.35×10⁻¹⁵ relative and 2.17×10⁻¹⁵ absolute. A **consistent** padded fit that retains all $T+L-1$ samples agreed with separately padded QR to about 10⁻¹⁵. The previous relative ridge $10^{-9}\operatorname{tr}(G)/\dim(G)$ changed the synthetic finite fits by 1.1–1.8×10⁻⁹, far below the synthetic boundary difference. Our main path uses the finite design, no ridge with a stable least-squares fallback. The old model's truncation cannot inherit padded orthogonality. [mir_eval v0.7 reference implementation](https://github.com/craffel/mir_eval/blob/v0.7/mir_eval/separation.py)

The restored SRB clean waveforms match the 160 original LibriSpeech files sample-for-sample. All 480 corruptions match the clean lengths and have zero xcorr lag (±1,600 samples). At the saturation threshold $|y|\ge 0.9999$, counts are 4/160 white, 7/160 WHAM, and 41/160 MS-SNSD. Unclipped empirical SNR ranges are [−0.00008, +0.00014], [−0.00003, +0.00072], and [−0.00016, +0.00011] dB, respectively. On all MS-SNSD cases the range extends to +1.986 dB. Across all conditions, the regression coefficient $\langle y,s\rangle/\|s\|^2$ ranges from 0.9725 to 1.0230. The residual $y-s$ of a saturated stored observation contains saturation/quantization error. Report the all-item SRB decomposition as a decomposition relative to that stored residual and the unclipped results separately. Directly stored additive components are available on VIVOS. Speech-like background counts as noise in this single-target decomposition. [Shah et al., ICLR 2025, benchmark and appendix](https://arxiv.org/html/2403.07937#A1) · [Pinned SRB release](https://huggingface.co/datasets/mshah1/speech_robust_bench_public/tree/698f7d154137d3b5b5d14df77aeff658974f0b07)

DSA keeps $t$ fixed and changes the two residual components. The diagnostic includes $t$, $t+e_n$, $t+e_a$, $t+e_n+e_a$, original $\hat x$, and raw $y$. The two energy-matched versions scale $e_n$ to $\|e_a\|^2$ or $e_a$ to $\|e_n\|^2$. They are project controls. The term $WER(t+e_n+e_a)-WER(t+e_n)-WER(t+e_a)+WER(t)$ measures departure from additivity on the WER scale in a controlled waveform intervention. Levenshtein edits and decoding can themselves be nonadditive. [Ochiai et al., §IV-A Eq. 16 and §VI-A Fig. 2](https://arxiv.org/html/2404.14860#S4.SS1)

For OA $z=w y+(1-w)\hat x$, $w$ is the raw coefficient. With $y$ in the reference span, $e_a(z)=(1-w)e_a(\hat x)$. For $w<1$, SAR is $\|P_{s,n}\hat x+\frac{w}{1-w}y\|^2/\|e_a(\hat x)\|^2$, which is increasing if $\langle\hat x,y\rangle>0$. A falling absolute artifact amplitude can accompany more residual noise. The proposition bounds SAR. WER needs a separate measurement. Ochiai et al. also select a fixed weight by dev WER. Their AB-SDR is a training loss. [§IV-B Eq. 17 and Proposition 1](https://arxiv.org/html/2404.14860#S4.SS2) · [§VII-B development weight choice](https://arxiv.org/html/2404.14860#S7.SS2)

## Numerical verification on real waveforms

Explicit pivoted QR at L=512 covers the largest combined tail-energy candidate under 90,000 samples per condition and saturation flag. This gives six SRB cases (one flagged and one unflagged per 0 dB noise) and two VIVOS cases (one per noise), with both $P_s$ and $P_{s,n}$ checked for each. This is a targeted numerical sample. The per-item scan measures the distribution over the decoded corpora.

| Fit verification | SRB, 12 fits | VIVOS, 4 fits |
| --- | ---: | ---: |
| Max finite fit error versus QR, relative | 1.98×10⁻¹⁴ | 3.39×10⁻¹² |
| Max finite fit error versus QR, absolute samples | 2.06×10⁻¹⁴ | 4.67×10⁻¹² |
| Max full padded fit error versus padded QR, relative | 2.36×10⁻¹⁴ | 7.03×10⁻¹³ |
| Max legacy-truncated fit difference versus finite, relative | 0.189% | 0.818% |
| Max finite Gram condition number | 8.68×10⁶ | 5.13×10⁷ |
| Max relative change from adding $10^{-9}$ ridge to the finite solve | 3.75×10⁻⁸ | 4.96×10⁻⁶ |

The padded calculations use $T+511$ samples for the estimate and every component. Their joint-basis SNR / SAR / SDR are stored alongside the T-length metrics. In the selected VIVOS RIRS case the finite and padded values are 25.68 / 16.88 / 16.33 and 25.99 / 16.84 / 16.33 dB, respectively. Among the six selected SRB cases the largest full-padded minus finite changes in magnitude are 0.062 dB SNR, 0.018 dB SAR and 0.007 dB SDR. Convolution fits with retained tails and T-length fits therefore have their own consistent metrics on their own support. Applying the previous padded ridge and truncation matches the original implementation within 1.2×10⁻¹⁴ relative on these real clips. The fallback and independent QR use relative rank threshold $10^{-12}$. The exact-duplicate basis check verifies that the fallback returns the lower-dimensional projection.

## Corrected SRB acoustic trade-off

**Observed, diagnostic.** Per-case dB levels refer to the exact finite projection. All rows use MossFormerGAN with the existing 40-speaker English selection. The reference noise for saturated items is the stored residual.

| Input SNR / scope | Cases | $w=0$ residual N | $w=0$ artifact A | $w=.5$ residual N | $w=.5$ artifact A |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0 dB, all | 480 | −22.03 | −13.64 | −5.46 | −19.81 |
| 0 dB, unclipped | 428 | −21.82 | −13.50 | −5.41 | −19.56 |
| 10 dB, all | 480 | −26.02 | −19.82 | −14.94 | −25.86 |
| 10 dB, unclipped | 470 | −25.99 | −19.77 | −14.93 | −25.83 |

At 0 dB, the per-item old-to-finite change in enhanced residual noise level is 0.002 dB median and 0.188 dB maximum in magnitude. The artifact level difference is below 0.00001 dB median and 0.008 dB maximum. The joint waveform projection changes by 0.014% median and 1.20% maximum relative norm. At 10 dB, the median old-to-finite residual difference is 0.0014 dB and artifact difference 0.000003 dB. The observed trade-off therefore survives the numerical correction. Removing saturation shifts some medians by more than the boundary correction, especially MS-SNSD at 0 dB. [Corrected acoustic figure](figures/tradeoff_exact.png)

Across the 480 English 0 dB waveforms, the maximum absolute delayed-column dot divided by the column norm and enhanced-wave norm is 1.5×10⁻¹⁵ (old 3.6×10⁻³). The largest absolute cosine between the three projected components is 1.11×10⁻¹² (old 1.02×10⁻²). Relative reconstruction error in float64 is ≤2.28×10⁻¹⁷. Direct versus component-wise half-mixture linearity is ≤5.1×10⁻¹³ of the enhanced norm. All 480 enhanced/observation inner products are positive, and all measured SAR curves increase. The raw artifact norm is ≤6.3×10⁻¹³ relative to the raw norm with the stored $y-s$ basis. This last property follows algebraically even on saturated inputs.

Across the 208 VIVOS noisies, maximum normalized column dot and pairwise cosine are 6.91×10⁻¹⁵ and 8.76×10⁻¹¹. The difference $\|y-s-n\|/\|y\|$ is ≤2.73×10⁻⁸ from float32 addition, and the maximum pointwise difference is 2.99×10⁻⁸. Direct versus component-wise half-mixture linearity is ≤1.43×10⁻¹¹. The absolute residual-energy matching error divided by the target matched energy is ≤4.2×10⁻¹⁵ across both corpora. Exact-view checks use $10^{-8}$ cosine/linearity and $10^{-9}$ relative energy tolerances. The raw-artifact and half-mixture checks account for the measured float32 addition gap. All VIVOS observation/enhanced inner products are positive. As a bounded extra check, subtracting the float32 target from the 30 rescaled variants of the first three cases per noise in both corpora preserves matched energy to within 1.62×10⁻⁸ relative.

*Chú thích hình.* Năng lượng nhiễu dư và artifact so với thành phần đích khi tăng trọng số tín hiệu nhiễu $w$. Trung vị trên 428 trường hợp 0 dB và 470 trường hợp 10 dB không bão hòa, cùng 40 người nói và bộ tăng cường MossFormerGAN. Nét liền dùng phép chiếu hữu hạn, nét chấm dùng phép chiếu cũ. Hai nét gần trùng ở độ phân giải của hình. Ở $w=1$ artifact nằm dưới phạm vi trục tung. [PNG](figures/tradeoff_exact.png)

## Same-path Whisper DSA on SRB

**Reference-dependent diagnostic, observed.** The 0 dB replay decodes all original enhanced waveforms, reconstructions and partial variants with the same checkpoint and same batch composition and position. All 480 reconstructions match the original enhanced waveforms and the SHA-256 sample hashes. All 480 exactly match the freshly decoded original enhanced text. This closes the missing reconstruction control in the previous run. The scopes below include dev and test. Each original all-condition cell has 3,415 reference words. Numbers are WER % (edits).

| Scope and words | Raw | Enhanced = reconstructed | Target t | t + N | t + A | t + N at A energy | t + A at N energy |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| All 480 · 10,245 | 8.83 (905) | 9.33 (956) | 1.92 (197) | 2.18 (223) | 5.99 (614) | 2.34 (240) | 2.27 (233) |
| Unclipped 428 · 9,070 | 9.18 (833) | 9.61 (872) | 1.98 (180) | 2.25 (204) | 6.01 (545) | 2.37 (215) | 2.38 (216) |
| White unclipped 156 · 3,338 | 8.54 (285) | 15.19 (507) | 1.89 (63) | 2.16 (72) | 8.30 (277) | 2.46 (82) | 2.07 (69) |
| MS-SNSD unclipped 119 · 2,471 | 14.97 (370) | 8.94 (221) | 2.19 (54) | 2.59 (64) | 5.71 (141) | 2.51 (62) | 3.12 (77) |
| WHAM unclipped 153 · 3,261 | 5.46 (178) | 4.42 (144) | 1.93 (63) | 2.09 (68) | 3.89 (127) | 2.18 (71) | 2.15 (70) |

| WER contrasts, pp [95% speaker CI] | All, 40 speakers | Unclipped, 40 speakers |
| --- | ---: | ---: |
| t + N − t | +0.25 [0.02, 0.51] | +0.26 [0.03, 0.51] |
| t + A − t | +4.07 [3.08, 5.17] | +4.02 [3.04, 5.11] |
| t + N at A energy − t | +0.42 [0.14, 0.74] | +0.39 [0.10, 0.70] |
| t + A at N energy − t | +0.35 [0.11, 0.62] | +0.40 [0.13, 0.70] |
| A − N at higher matched energy | +3.65 [2.79, 4.58] | +3.64 [2.79, 4.54] |
| A − N at lower matched energy | +0.10 [−0.07, 0.29] | +0.13 [−0.04, 0.34] |
| WER-scale interaction | +3.08 [2.10, 4.08] | +3.34 [2.31, 4.39] |

The higher matched-energy A-minus-N contrast on unflagged white is +5.84 pp [4.36, 7.49], MS-SNSD +3.20 pp [2.01, 4.53], and WHAM +1.72 pp [1.10, 2.40]. The interaction is +6.62 pp [4.76, 8.46] in white, +2.83 pp [1.08, 5.06] in MS-SNSD, and +0.37 pp [−0.46, 1.18] in WHAM. A physically joint waveform can yield a disproportionate WER change. The edit-count interaction alone does not identify an acoustic or neural interaction. [DSA figure](figures/dsa_exact.png)

Fresh-decoded legacy target and target+A differ from corrected versions by −0.01 pp each across all mixtures when subtracting legacy from finite. Legacy target+N gives 2.44% where finite gives 2.18%, −0.26 pp [−0.94, +0.09]. One unclipped MS-SNSD case (`2961-960-0019`) moves from 34 legacy target+N edits to 2 with the finite projection, accounting for most of the count change. We retained this case. The acoustic medians shift little, and individual decoding errors can react sharply to a projection change. Use the corrected WER and difference estimates in place of the historical DSA numbers.

## Confidence controls

Li et al. interpolate the waveforms (Eq. 1). Conf-OA uses $c_y/(c_y+c_x+\epsilon)$ in this implementation of Eq. 3. Conf-Switch uses raw on a confidence tie (Eq. 6). WER-OA uses $(WER_x+\epsilon)/(WER_y+WER_x+2\epsilon)$, exactly the smoothed reciprocal formula in Eq. 2, with $\epsilon=10^{-8}$. WER-OA still decodes the fused waveform. The reference-based better-endpoint and best-among-decoded-grid selectors are separate diagnostics. A WER-OA weight can choose a near-endpoint waveform when one endpoint has zero edits and can miss an interior mixture that outperforms both. [Li et al., Interspeech 2026 §2](https://arxiv.org/html/2602.20967v2#S2)

For Whisper, Li Eq. 4 is $\sum_k T_k\exp(\bar\ell_k)/\sum_k T_k$, a token-weighted arithmetic mean of segment confidence. The main HF path has one no-timestamp greedy segment and exponentiates the mean processed-token log probability through first EOT. Its effective filtering, precision, token count, fallback and silence handling may differ from native Whisper. For CTC, Eq. 5 is the geometric mean of token confidences. The repo implementation exponentiates normalized Tsallis confidence ($q=.33$), min-pools greedy identical nonblank frame spans, floors token values at $10^{-8}$ before logs, and uses 0 for an empty token sequence. It uses per-utterance waveform standardization. Confidence magnitudes describe a particular decoder and are reported within backend. [Li et al., §2.1 Eqs. 4–5 and §4.2](https://arxiv.org/html/2602.20967v2#S2.SS1) · [OpenAI Whisper decoding](https://github.com/openai/whisper/blob/31243bad24cc746f07d4c8bfdd2d974872cb1803/whisper/decoding.py) · [OpenAI Whisper transcription](https://github.com/openai/whisper/blob/31243bad24cc746f07d4c8bfdd2d974872cb1803/whisper/transcribe.py)

Li evaluates VoiceBank-DEMAND and CHiME-4 channel 5 with Demucs and GR-KAN MP-SENet, Whisper-large, Parakeet TDT and wav2vec2. Tables 1–2 include settings where Conf-OA hurts noisy-input WER. Table 3 conditions on rank agreement and divides the cases by OA versus Switch. Table 4 reports worse frame-level OA under that tested setup. This project adapts the equations to SRB and VIVOS single-speaker inputs and MossFormerGAN. [Li et al., §§3–4](https://arxiv.org/html/2602.20967v2#S3)

## Whisper-large-v3 English replay

**Observed, same previously examined English speakers.** All 640 clean/noisy inputs completed. The 0 dB test weights for Whisper-large-v3 were frozen from earlier work. Each noise row contains the same 108 test utterances / 27 speakers and 2,336 reference words. The pooled row has 324 cases and 7,008 words. The clean anchor is 2.01% WER (47/2,336).

| English 0 dB test WER % | Raw | Enhanced | Fixed .25 | Fixed .50 | Fixed .75 | Conf-OA | Dev mean | Conf-Switch | WER-OA |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| White | 8.99 | 16.48 | 7.83 | 7.41 | 8.26 | 6.98 | 7.28 | 9.89 | 6.93 |
| MS-SNSD | 13.06 | 8.01 | 6.93 | 9.08 | 11.17 | 9.38 | 9.12 | 10.79 | 6.81 |
| WHAM | 5.99 | 4.15 | 4.11 | 4.15 | 4.75 | 3.90 | 4.20 | 4.28 | 3.47 |
| Pooled | 9.35 (655) | 9.55 (669) | 6.29 (441) | 6.88 (482) | 8.06 (565) | 6.75 (473) | 6.86 (481) | 8.32 (583) | 5.74 (402) |

Enhancement minus raw is +7.49 pp [5.04, 10.06] on white, −5.05 pp [−11.18, −0.04] on MS-SNSD and −1.84 pp [−3.26, −0.50] on WHAM. The replay differs from the original English run in decoder outputs for some items. In MS-SNSD, the raw total grows from 259 to 305 edits because one noisy utterance (`4507-16021-0034`) contributes 46 extra edits in the new run. The old cache lacks waveform hashes of the actual ASR inputs. Use the consistent replay for its diagnostic rows and stick to the formal §4 table for the original seven-condition result.

On pooled 0 dB test, fixed .50 improves raw by −2.47 pp [−3.54, −1.53] and enhanced by −2.67 pp [−4.48, −0.73]. Conf-OA minus .50 is −0.13 pp [−0.38, +0.12] and minus the .499471 noisy-dev mean is −0.11 pp [−0.37, +0.13]. The Conf-Switch difference from .50 is +1.44 pp [0.80, 2.18]. WER-OA improves on .50 by −1.14 pp [−2.87, −0.18]. Reference-based better-endpoint selection is 5.62% WER (394 edits), and the per-utterance decoded-grid minimum is 4.07% (285 edits), −2.81 pp [−4.86, −1.32] relative to .50. These two rows and WER-OA require reference text. The same Eq. 2 formula underperforms .10 on CTC, which shows how formula headroom depends on the backend. The .25 and .75 rows are frozen controls, and the test does not select a new practical weight.

Endpoint errors are tied on 157/324 cases (48.5%). Confidence ranks 113/167 non-ties correctly and 54 incorrectly, with AUROC .748 [.668, .824]. The raw weight median is .4977, IQR [.4901, .5052]. Conf-OA is better than fixed .50 on 13 cases, worse on 7, and tied on 304. These strata use the same endpoints scored by the matched replay.

| Post-hoc ranking stratum | Cases | Ref words | Raw WER % | Enhanced | Fixed .50 | Conf-OA | Switch | WER-OA |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Confidence chooses fewer errors | 113 | 2,617 | 11.62 | 14.64 | 6.69 | 6.30 | 6.50 | 5.73 |
| Confidence chooses more errors | 54 | 1,214 | 19.03 | 13.67 | 16.64 | 16.72 | 24.14 | 12.11 |
| Equal raw/SE errors | 157 | 3,177 | 3.78 | 3.78 | 3.31 | 3.31 | 3.78 | 3.31 |

### English replay character error

CER uses English normalized text including its spaces. Each noise condition has 12,499 reference characters, giving 37,497 across the three conditions. The clean anchor is 94 edits / 0.75% for Whisper and 92 / 0.74% for CTC.

| Backend / noise | Raw CER | Enhanced | Fixed | Conf-OA | WER-OA |
| --- | ---: | ---: | ---: | ---: | ---: |
| Whisper / white | 4.94 (618) | 9.37 (1,171) | 4.03 (504) | 3.79 (474) | 3.76 (470) |
| Whisper / MS-SNSD | 8.03 (1,004) | 5.02 (628) | 5.22 (652) | 5.36 (670) | 3.99 (499) |
| Whisper / WHAM | 3.15 (394) | 1.98 (247) | 1.98 (248) | 1.84 (230) | 1.59 (199) |
| Whisper / pooled | 5.38 (2,016) | 5.46 (2,046) | 3.74 (1,404) | 3.66 (1,374) | 3.11 (1,168) |
| CTC / white | 50.43 (6,303) | 13.02 (1,627) | 9.26 (1,157) | 9.65 (1,206) | 11.99 (1,499) |
| CTC / MS-SNSD | 25.70 (3,212) | 9.05 (1,131) | 8.82 (1,103) | 9.63 (1,204) | 9.31 (1,164) |
| CTC / WHAM | 22.87 (2,858) | 3.27 (409) | 3.08 (385) | 3.73 (466) | 3.38 (422) |
| CTC / pooled | 33.00 (12,373) | 8.45 (3,167) | 7.05 (2,645) | 7.67 (2,876) | 8.23 (3,085) |

## CTC replay and reference-derived weighting

**Observed English replay.** wav2vec2-large-960h FP32, public revision `bdeaacdf88f7a155f50a2704bc967aa81fbbb2ab`, on the same 0 dB inputs and pinned enhanced waveforms. The .10 raw coefficient came from the earlier English dev analysis with the extended grid. All 640 planned clean/noisy inputs (dev and test) decoded. The held-out rows use 108 utterances / 27 speakers, and 2,336 reference words per condition, 7,008 pooled. [Pinned CTC model](https://huggingface.co/facebook/wav2vec2-large-960h/tree/bdeaacdf88f7a155f50a2704bc967aa81fbbb2ab)

| English 0 dB test WER % | Raw | Enhanced | Fixed .10 | Conf-OA | Dev mean .264 | Conf-Switch | WER-OA |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| White | 77.57 | 25.60 | 19.61 | 20.21 | 25.21 | 25.43 | 24.53 |
| MS-SNSD | 42.94 | 16.35 | 15.92 | 17.21 | 18.15 | 16.87 | 16.44 |
| WHAM | 40.75 | 7.53 | 6.98 | 8.43 | 9.72 | 7.53 | 7.45 |
| Pooled | 53.75 (3,767) | 16.50 (1,156) | 14.17 (993) | 15.28 (1,071) | 17.69 (1,240) | 16.61 (1,164) | 16.14 (1,131) |

The full frozen grid uses $w=0, .05, .10, .15, .20, .25, .30, .40, .50, .75, 1$. Pooled WER across that ordered grid is 16.50 / 14.37 / 14.17 / 14.90 / 15.95 / 17.24 / 18.85 / 22.42 / 26.90 / 40.00 / 53.75%. Conf-OA improves on its constant dev mean by −2.41 pp [−3.42, −1.42]. It is +1.11 pp [0.49, 1.76] worse than the calibrated .10. WER-OA is +1.97 pp [0.95, 3.15] over .10. The reference-based better-endpoint selection has 16.10% WER. The reference-based per-utterance minimum over the decoded grid is 11.13%, −3.04 pp [−3.67, −2.48] relative to .10. There is measurable headroom in selecting a fusion waveform, including interior weights that neither Eq. 2 nor endpoint selection finds.

Conf-OA weights have median .2262 and IQR [.1193, .3687]. Test endpoints tie on 28/324 cases. Among 296 non-ties, ordering is correct on 282 and wrong on 14, with AUROC .930 [.884, .975]. On the 282 correct-rank cases Conf-OA beats both endpoints on 95 cases, while pooled WER is 14.06% Conf-OA and 13.00% fixed .10. Accuracy can be influenced by the dominant better-endpoint class. AUROC asks how well scores rank positives above negatives. The effect of the weight on the fused waveform is a third quantity.

**Matched CTC DSA, diagnostic.** At 0 dB (dev and test), all 480 reconstructed samples equal the original enhanced float32 waveforms and all 480 reconstructed transcripts agree. For the 428 unclipped mixtures (40 speakers, 9,070 reference words), WER is 54.99% raw, 16.55% enhanced/reconstructed, 2.79% target, 5.13% target+N, 12.76% target+A, 6.07% target+N at A energy and 5.25% target+A at N energy. With all 480 cases including saturation (10,245 words), corresponding values are 51.49, 15.92, 2.78, 4.87, 12.35, 5.86 and 4.96%. The higher energy A-minus-N contrast is +6.68 pp [5.21, 8.24] unclipped and +6.49 pp [5.08, 8.00] overall. The lower energy A-minus-N contrast is +0.12 pp [−0.28, 0.51] unclipped. For white-only unclipped cases, the higher energy contrast is +11.56 pp [8.88, 14.48] and the WER-scale interaction is +6.65 pp [4.82, 8.46]. On all unclipped cases the interaction is +1.45 pp [−0.01, 2.80].

## VIVOS selection and scoring

The pinned archive and official test prompts passed SHA-256 checks. The 760 test recordings matched all 760 prompt IDs across 19 speakers. Scanning archived manifests and structured results under local `data/silver`, `data/gold`, `experiments`, and `spikes` found 34 prior VIVOS source IDs, all from the two Track C manifests. The new selection excludes all 34 underlying sources. Eighteen speakers appeared in that prior work. Within this evaluation, 5 dev speakers supplied 20 utterances and 14 disjoint test speakers supplied 84. The source-ID audit can only detect project artifacts with recorded IDs. Speaker independence here describes the evaluation split. [VIVOS project data, CC BY-NC-SA 4.0](https://huggingface.co/datasets/AILAB-VNUHCM/vivos/tree/3cbfb2502e5e84776b4b778b020a09759f723f52) · [VIVOS archive DOI](https://zenodo.org/records/7068130)

At seed `20261130` we selected 2.7–8 s source utterances by ID and metadata. Noise families are white Gaussian and channel 0 of OpenSLR 28 point-source noises sourced from MUSAN. Each utterance uses its own selected environmental file and offset. The evaluation is conditional on these assignments. For each noise, multiply by $\|s\|/\|n\|$ to achieve 0 dB whole-clip SNR. Apply a single peak gain, capped at 1, to every clean/noise/mix waveform for the source so the recorded peak stays ≤0.95. Save the true scaled float32 clean and noise, and form the noisy mix by float32 addition. The VIVOS “clean” anchor is the same scaled source. The environmental corruption adds the noise waveform at the selected offset without convolving the speech with an impulse response. This is an additive corruption adaptation of the archived project recipe. [OpenSLR 28](https://www.openslr.org/28/) · [Original recipe](../../../spikes/prep_data.py)

NFC, lowercase, punctuation to spaces, whitespace collapse, preserve Vietnamese diacritics and đ. “WER” on VIVOS means whitespace orthographic-token error rate. CER counts normalized spaces. Numbers are literal. A secondary digit-free sensitivity keeps cases with no decimal digit in either the normalized reference or any compared hypothesis, so its selection depends on the outputs. All rates are pooled edit counts divided by pooled reference units. Paired intervals are 2.5th and 97.5th percentiles of 10,000 speaker resamples, seed 0, with repeated corruptions carried together. Cohorts with fewer than ten speakers are shown descriptively.

## VIVOS transfer results

**Observed.** 84 held-out utterances, 14 speakers, 960 reference whitespace tokens and 4,072 characters per condition. The pooled noise rows repeat these sources and cluster by speaker. Each cell shows edits and rate. All 312 planned rows (including dev and clean) decoded. Enhancement output lengths match the inputs and raw-to-enhanced xcorr lag is zero for 208/208 noisy rows.

| VIVOS test | Clean | Raw | Enhanced | Fixed .5 | Conf-OA |
| --- | ---: | ---: | ---: | ---: | ---: |
| White · token error | 70 / 7.29% | 189 / 19.69% | 243 / 25.31% | 166 / 17.29% | 162 / 16.88% |
| RIRS point-source · token error | 70 / 7.29% | 124 / 12.92% | 104 / 10.83% | 108 / 11.25% | 103 / 10.73% |
| Pooled · token error | 140 / 7.29% | 313 / 16.30% | 347 / 18.07% | 274 / 14.27% | 265 / 13.80% |
| White · CER | 152 / 3.73% | 465 / 11.42% | 619 / 15.20% | 380 / 9.33% | 387 / 9.50% |
| RIRS point-source · CER | 152 / 3.73% | 310 / 7.61% | 239 / 5.87% | 246 / 6.04% | 237 / 5.82% |
| Pooled · CER | 304 / 3.73% | 775 / 9.52% | 858 / 10.53% | 626 / 7.69% | 624 / 7.66% |

| Paired token error difference, pp [95% CI] | White | RIRS point-source | Pooled |
| --- | ---: | ---: | ---: |
| Raw − clean | +12.40 [8.66, 16.13] | +5.63 [2.43, 9.41] | +9.01 [6.13, 12.18] |
| Enhanced − raw | +5.63 [1.20, 9.79] | −2.08 [−4.34, −0.11] | +1.77 [−0.76, 4.25] |
| Fixed .5 − raw | −2.40 [−4.01, −0.91] | −1.67 [−3.99, +0.11] | −2.03 [−3.77, −0.69] |
| Fixed .5 − enhanced | −8.02 [−11.42, −4.48] | +0.42 [−1.25, +2.30] | −3.80 [−5.72, −2.00] |
| Conf-OA − fixed .5 | −0.42 [−0.95, +0.22] | −0.52 [−1.02, −0.10] | −0.47 [−0.88, −0.05] |

The pooled token difference is 9 edits over 1,920 tokens. Conf-OA improves 10 cases versus fixed, worsens 1, and ties 157. CER differs by 2 edits over 8,144 chars, −0.02 pp [−0.23, +0.27], with opposite signs by noise type. Noise-induced degradation from the clean anchor remains +6.98 pp [4.62, 9.57] for fixed and +6.51 pp [4.13, 9.08] for Conf-OA. The digit-free sensitivity contains 157/168 conditions from the same speakers and gives −0.61 pp [−0.98, −0.28] for Conf-OA versus fixed. Signal enhancement helps the point-noise cohort and hurts white noise. This is a transfer check of a frozen policy across selected data and corruption recipes. The design does not isolate language as a cause of any English–Vietnamese difference.

On VIVOS the median weight is .4945, IQR [.4847, .5036]. Endpoints tie in errors on 78/168 cases, and confidence ranks 69 of 90 non-ties correctly. Non-tie AUROC .827 [.775, .878] quantifies endpoint ranking. Ranking quality does not measure the benefit of weighting the waveforms. [VIVOS transfer figure](figures/vivos_transfer.png)

## Exact additive DSA on VIVOS

**Reference-dependent diagnostic, observed.** All 104 VIVOS sources (5 dev and 14 test speakers), 1,173 reference tokens per noise. Artifact A and residual-noise N at original levels relative to target have pooled medians −15.66 dB and −24.07 dB. Values below are token error %, with edit counts in parentheses.

| Noise | Raw | Original enhanced | t | t + N | t + A | t + N at A energy | t + A at N energy | t + N + A |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| White | 21.31 (250) | 26.34 (309) | 8.70 (102) | 9.72 (114) | 19.78 (232) | 11.00 (129) | 9.46 (111) | 26.34 (309) |
| RIRS point-source | 14.41 (169) | 12.87 (151) | 8.61 (101) | 9.38 (110) | 11.51 (135) | 10.32 (121) | 8.44 (99) | 12.87 (151) |
| Pooled | 17.86 (419) | 19.61 (460) | 8.65 (203) | 9.55 (224) | 15.64 (367) | 10.66 (250) | 8.95 (210) | 19.61 (460) |

Measured over the same target, adding N changes pooled token error by +0.90 pp [0.37, 1.44], adding A by +6.99 pp [4.82, 9.43], scaling N to A energy by +2.00 pp [1.09, 2.97], and scaling A to N energy by +0.30 pp [−0.31, 0.87]. At the higher matched energy, the A-vs-N difference is +8.78 pp [5.70, 12.12] for white, +1.19 pp [−0.59, 3.05] for RIRS, and +4.99 pp [3.03, 7.05] pooled. At the lower matched energy pooled A minus N is −0.60 pp [−1.19, −0.04]. These contrasts describe this enhancer's projected residuals. Their content, energy and placement all matter.

Reconstruction equals the original enhanced float32 input in every sample, 208/208 cases. The same backend, settings, and batch position give 208/208 identical original enhanced and reconstructed transcripts. The descriptive interaction is +5.54 pp [2.64, 8.30] in white, +0.60 pp [−0.54, 1.75] in RIRS, and +3.07 pp [1.64, 4.50] pooled. This quantifies how the joint input changes edit rate relative to the sum of the two individual changes.

## VIVOS dev-mean diagnostic

**Observed, post-hoc diagnostic.** Prompted by the small Conf-OA difference, we froze the arithmetic mean of the existing 40 dev weights, .487514, and applied that single coefficient to both test conditions. It is independent of any VI test error. The same checkpoint, files, batch membership and decoder were used. The test outcomes are a diagnostic replay.

| VIVOS test | Fixed .5 | Constant dev mean .487514 | Conf-OA | Conf-OA − dev mean, pp [95% CI] |
| --- | ---: | ---: | ---: | ---: |
| White · token error % | 17.29 | 16.67 | 16.88 | +0.21 [−0.49, +0.80] |
| RIRS point-source · token error % | 11.25 | 11.04 | 10.73 | −0.31 [−0.67, 0.00] |
| Pooled · token error % | 14.27 | 13.85 | 13.80 | −0.05 [−0.43, +0.30] |
| Pooled · CER % | 7.69 | 7.76 | 7.66 | −0.10 [−0.27, +0.06] |

The constant gives 266 edits over 1,920 token references and recovers eight of the nine pooled edits between .5 and Conf-OA. Test-suite evidence supports a small global offset explanation. The RIRS and white contrasts have different signs, and the pooled paired comparison leaves uncertainty about the marginal value of per-utterance adaptation. An independently frozen deployment still needs a domain-specific validation set.

## Native Whisper confidence spot check

**Observed, descriptive, VIVOS dev.** Four short dev speakers per noise, 8 cases / 82 reference tokens total. Scores use a matched decoder within each row, including a fresh fused decode with that row's own weight. The native OpenAI large-v3 checkpoint and converted HF checkpoint matched exactly in FP16 for the two encoder convolutions and decoder embeddings spot-checked. Every HF decode ends in EOT (32/32 per precision). Native greedy log probability includes EOT in its denominator. The default native row uses timestamps, no-speech threshold 0.6, logprob threshold −1.0, compression ratio 2.4 and the standard temperature fallback sequence. That run returned two segments for four of 32 predictions, and all cases returned text at temperature 0. The default native aggregation uses the returned segment token counts, including timestamps, and the returned average log probability, which may be shared by segments from one window. HF used the pinned suppression list and no native silence filter or fallback. Native and HF filter implementations are logged in the settings. [OpenAI Whisper sampled-source revision](https://github.com/openai/whisper/tree/31243bad24cc746f07d4c8bfdd2d974872cb1803)

| Dev diagnostic decoder | Raw edits | Enhanced edits | Fixed .5 edits | Conf-OA edits | Median coefficient |
| --- | ---: | ---: | ---: | ---: | ---: |
| HF BF16, greedy no timestamp | 19 | 16 | 15 | 14 | .4868 |
| HF FP16, greedy no timestamp | 19 | 16 | 11 | 11 | .4874 |
| Native FP16, greedy no timestamp | 19 | 16 | 11 | 13 | .4872 |
| Native FP16, default transcription | 18 | 17 | 13 | 13 | .4943 |

HF FP16 versus native no-timestamp has 24/24 matching normalized transcripts across identical raw/enhanced/.5 waveforms and a mean absolute confidence difference of .00033 (max .00091). BF16 HF versus FP16 HF matches 21/24 on the same inputs, mean difference .00391 (max .0287). Comparing HF BF16 with the default native timestamped path gives 18/24 transcript matches, mean confidence difference .0376 and max .1520. Confidence endpoint ordering agrees on 8/8 cases for matched no-timestamp FP16 and 6/8 for HF BF16 versus default native. Native default coefficients still fall between .471 and .516 on this sample. Small confidence or precision shifts can change a fused decode even with matching endpoint hypotheses. These numbers bound the spot check and cannot establish performance of the native method on the full test set. Li et al. do not specify enough native inference settings in §3 to identify a unique equivalent implementation.

## English native confidence cross-check

**Observed, descriptive.** The same four-way inference check on 12 short English dev noise cases (201 words) has HF FP16 vs native FP16 no-timestamp matched transcripts on 36/36 shared raw/enhanced/.5 inputs and a mean absolute confidence difference .00026 (max .00127). Exact first-step suppression is [220, 50257] and the global greedy no-timestamp suppress sets agree. Each HF input records EOT (48/48 per precision). HF BF16 versus HF FP16 matches 34/36 transcripts and mean absolute confidence difference .00554. Default native vs HF BF16 matches 24/36 shared-input transcripts, mean confidence difference .0581, and endpoint ordering on 8/12 cases. Native default has multiple segments on 20/48 decoded inputs and all recorded segments use temperature 0. Median weight is .5010 HF BF16 and .5043 native default, with respective ranges [.4212, .5245] and [.4439, .5297]. The decoder adaptation affects individual outputs while center weights remain near .5 in this bounded replay. [OpenAI Whisper settings](https://github.com/openai/whisper/blob/31243bad24cc746f07d4c8bfdd2d974872cb1803/whisper/transcribe.py)

## Runtime check

**Observed.** RTX PRO 5000 Blackwell, single-utterance inference with cached checkpoints. Each row reads the same 24 dev waveforms (95.06 seconds of audio), runs MossFormerGAN FP32 and a Whisper-large-v3 BF16 decoder. In the steady-state measurements cold first inference is excluded. The cold measurements start from a fresh Python process with local files already present.

| Runtime method | ASR calls per clip | Imports + model load | First output from process | Warm time | Warm RTF | Warm median per clip |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Fixed .5 | 1 | 5.68 s | 7.40 s | 12.35 s | .130 | 0.50 s |
| Conf-OA | 3 | 5.54 s | 8.00 s | 29.48 s | .310 | 1.17 s |

Enhancement and waveform I/O together measured RTF .040 for both. In this inference workload Conf-OA takes 2.39× the warmed end-to-end time. The batched accuracy comparisons above use batch size 8. [Offline matched VIVOS example](VIVOS_DEMO.md)

## Proposed pipeline and validation

Use recognizer-aware fixed OA as the first deployment candidate. Calibrate $w$ on speaker-disjoint dev for the specific enhancer and recognizer with a small fixed grid that includes both endpoints. Test the selected weight once on held-out speakers. Inference with the chosen coefficient requires enhancement, one waveform mix and one decode. The original English dev experiment supports .50 for large-v3, .25 for Whisper-small and .10 for wav2vec2 under the stated protocols. The fresh VIVOS transfer validates the frozen .50 against the raw input and enhanced endpoint when pooling the two selected noises. A near-by constant estimated from dev accounts for most of the measured token difference between .50 and Conf-OA. Runtime was measured for the two full pipelines. OA itself is published. The contribution is the control comparison, including the corrected DSA and the conditions under which this simple policy buys accuracy and latency. [Ochiai et al., §VII-B](https://arxiv.org/html/2404.14860#S7.SS2)

The next validation is a separately frozen evaluation on different noise recordings and a real noisy single-speaker corpus with trusted text. Run raw, enhancement, calibrated fixed OA and Conf-OA on the same backend. Keep figures for each noise type and compute paired speaker intervals and full-pipeline RTF. For an adaptive extension, the grid oracle motivates validating predictions against **error of the fused waveform** on dev. The current experiment tests endpoint scores and direct formulae. It leaves the attainable value of practical fusion-conditioned predictors open.

## Tóm tắt có thể đưa vào báo cáo

Tăng cường tiếng nói thay đổi cả nhiễu và tín hiệu mà bộ nhận dạng sử dụng. Trên SRB ở 0 dB, cùng MossFormerGAN làm WER của Whisper-large-v3 tăng 7,32 điểm phần trăm với nhiễu trắng và giảm 1,84 điểm với WHAM trong đánh giá chính. Với bộ wav2vec2-large-960h, tỷ lệ tín hiệu nhiễu tối ưu trên tập phát triển thấp hơn nhiều. Kết quả gợi ý chọn hệ số trộn theo cặp bộ tăng cường và bộ nhận dạng.

Bản kiểm toán chiếu trực giao sửa phần biên của ma trận Gram, kiểm tra với QR và đối chiếu đầu vào tái tạo với đầu ra tăng cường. So sánh DSA theo chênh lệch so với cùng thành phần đích. Với 208 trường hợp VIVOS có thành phần nhiễu cộng đã lưu, mọi tín hiệu tái tạo và bản chép khớp bản tăng cường gốc. Khi cân bằng ở mức năng lượng artifact, chênh lệch lỗi token giữa artifact và nhiễu dư là +8,78 điểm [5,70; 12,12] với nhiễu trắng và +1,19 điểm [−0,59; 3,05] với nhiễu điểm RIRS. Tác động phụ thuộc loại nhiễu và mức năng lượng. Các bản SRB bão hòa dùng thêm phân tích độ nhạy trên phần không bão hòa.

Trên 84 câu VIVOS test của 14 người nói, tỷ lệ lỗi token gộp là 16,30% ở tín hiệu nhiễu, 18,07% sau tăng cường, 14,27% khi trộn cố định với trọng số 0,5 chọn trên tiếng Anh, và 13,80% với Conf-OA. Trọng số trung bình 0,4875 tính từ dev cho 13,85%. Chênh lệch Conf-OA so với hằng số này là −0,05 điểm [−0,43; +0,30]. Trên cùng phần cứng và 24 đoạn dev, RTF của trộn cố định và Conf-OA lần lượt là 0,130 và 0,310. Đề xuất áp dụng trộn cố định hiệu chỉnh trên dev theo từng bộ nhận dạng và xác nhận lại khi đổi miền dữ liệu.

## Tám điểm cần tự giải thích

1. **Bài toán và đối chứng.** Giải thích vì sao cùng 0 dB, nhiễu trắng và nhiễu âm môi trường mang cấu trúc khác nhau. Đọc bảng raw/enhanced theo từng điều kiện và phân biệt với tỷ số SNR.
2. **Trọng số và chia tập.** Li §2 Eq. 1 dùng $w$ cho tín hiệu nhiễu. Hiểu ý nghĩa $w=0, .5, 1$, cách chọn hệ số trên dev theo người nói, và lý do so sánh với fixed OA đã hiệu chỉnh. Đối chiếu `run.py` và Ochiai §VII-B.
3. **Công thức oracle.** Li Eq. 2 gán hệ số từ nghịch đảo hai WER đầu mút có epsilon. Giải mã waveform mới sau khi trộn. Bộ chọn transcript ít lỗi và bộ chọn tín hiệu tốt nhất trên lưới là hai phép chẩn đoán riêng. Đọc `oracle` và bảng WER-OA.
4. **Phép chiếu.** Ochiai §III-B Eqs. 4–11 tách đích, nhiễu dư và artifact theo không gian các bản dịch trễ. Giải thích vì sao cắt bỏ đuôi làm đổi ma trận Gram, QR kiểm tra điều gì, và cách đọc tích vô hướng, độ điều kiện, ngưỡng sai số. Đối chiếu `finite_opd.py`.
5. **DSA.** Ochiai §IV-A Eq. 16 và §VI-A Fig. 2 thay đổi hệ số từng thành phần. Trình bày kiểm tra tái tạo, đối chứng cân bằng năng lượng, và chênh lệch so với cùng đích. Hiểu vì sao WER có thể không cộng tuyến tính. Đối chiếu `mechanism.py`.
6. **Confidence.** Li Eqs. 3–6 có ý nghĩa khác nhau trong Whisper và CTC. So sánh AUROC trên ca khác lỗi, tỷ lệ ca hòa, khoảng trọng số và WER sau trộn. Nêu sự khác biệt khi dùng native timestamps, và kiểm tra một hệ số bằng trung bình dev.
7. **Độ tin cậy.** Tách bằng người nói, giữ câu và nhiễu giống nhau giữa phương án, bootstrap theo người nói. Phân biệt English replay với các câu test VIVOS mới và so sánh phạm vi có/không bão hòa. Token tách khoảng trắng ở tiếng Việt khác với từ ngữ nghĩa.
8. **Đề xuất thực tế.** Trộn cố định có một lần giải mã. Conf-OA cần hai nhận dạng đầu mút và một lần giải mã tín hiệu trộn. Báo cáo cả sai số và chi phí đo thật. Giải thích việc kiểm tra trên nhiễu mới, dữ liệu thực và từng bộ nhận dạng.

## Figure captions for the report

- **Fixed versus confidence.** Chênh lệch WER giữa Conf-OA và hệ số cố định chọn trên dev, với KTC 95% ghép cặp theo người nói. Các mô hình dùng cùng 108 câu test từ 27 người nói. Mỗi nhóm nhiễu có 2.336 từ tham chiếu. Giá trị âm có lợi cho Conf-OA. Lưới mịn của wav2vec2 trong phân tích chính là mở rộng hậu nghiệm. [PNG](figures/fixed_vs_conf.png)
- **VIVOS transfer.** Tỷ lệ lỗi token theo khoảng trắng trên 84 câu VIVOS từ 14 người nói test, cùng tên mô hình Whisper-large-v3 trong mỗi phương án và cùng lời nói sạch cho hai loại nhiễu. Hai cột sạch dùng cùng một tập waveforms. Thanh sai số là KTC 95% theo cụm người nói. [PNG](figures/vivos_transfer.png)
- **DSA.** Chênh lệch so với giải mã thành phần đích $t$, tính bằng điểm phần trăm WER. SRB dùng 428 trường hợp không bão hòa của 40 người nói. VIVOS dùng 208 trường hợp nhiễu cộng từ 19 người nói, gồm dev và test. Cả hai dùng Whisper-large-v3 và khoảng ghép cặp theo người nói. A là artifact và N là nhiễu dư. [PNG](figures/dsa_exact.png)

## Rerun and audit files

Run from the repository root. `data/envs/pya/bin/python` is the existing local CPU environment for reading cached datasets and scoring. On the GPU the demonstrated image is `vastai/pytorch:cuda-13.2.1-auto` with Python 3.12.16, Torch 2.14.1+cu132, torchaudio 2.11.1, Transformers 5.24.1, SciPy 1.18.1 and SoundFile 0.14.0. ClearVoice source revision `6b3774dc79c46ae8bed2a4fa5f706f0ac8c75c61` is available in `data/bronze/repos/ClearerVoice-Studio`. Copy its `clearvoice/clearvoice` package to `cv/clearvoice` on the GPU host and use `PYTHONPATH=cv`. [ClearVoice repository](https://github.com/modelscope/ClearerVoice-Studio/tree/6b3774dc79c46ae8bed2a4fa5f706f0ac8c75c61)

MossFormerGAN weights revision `dcb1b20e1e44d435090072ab9b223c792ea1f624`, file SHA-256 `04bf00db575389e1ea8b1fcca48d9efcf073e50ad170e6dd5230df3bac98be27`. Whisper-large-v3 HF model revision `06f233fe06e710322aca913c1bc4249a0d71fce1`, safetensors SHA-256 `a8e94b85976e5864ba3e9525c7e6c83b2a1eca42d4b797a0c7c24d778e40fd95`. For fixed and Conf-OA use the same 16 kHz waveform input, peak level and output-length policy. The main Whisper setting is BF16 greedy with forced language, no timestamps and up to 200 new tokens, in batches of eight within condition and split. It follows the earlier Track A BatchAsr implementation, including the absence of an explicit feature attention mask. [MossFormerGAN weights](https://huggingface.co/alibabasglab/MossFormerGAN_SE_16K/tree/dcb1b20e1e44d435090072ab9b223c792ea1f624) · [Whisper weights](https://huggingface.co/openai/whisper-large-v3/tree/06f233fe06e710322aca913c1bc4249a0d71fce1)

```bash
P=experiments/A_se_control/followup
S=data/silver/A/followup
G=data/gold/A/followup
mkdir -p "$S" "$G"
cpu=data/envs/pya/bin/python
export OMP_NUM_THREADS=2 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=2

# Fresh cache only. If S/vi.jsonl exists, reuse the frozen manifest.
"$cpu" "$P/inputs.py" vi
# The SRB selection and the 160 original LibriSpeech FLACs come from the original run.
# Restore into the isolated follow-up cache. The public dataset revision is pinned in the script.
HF_HUB_DISABLE_IMPLICIT_TOKEN=1 "$cpu" "$P/restore_srb.py"
HF_HUB_DISABLE_IMPLICIT_TOKEN=1 "$cpu" "$P/restore_srb.py" \
  gnoise.3 env_noise.3 env_noise_wham.3
"$cpu" "$P/inputs.py" en
"$cpu" "$P/inputs.py" en10 gnoise.3 env_noise.3 env_noise_wham.3
"$cpu" "$P/finite_opd.py" > "$G/qr_synthetic.json"

# GPU host. Copy scripts, waveform trees and manifests with their repository-relative paths.
# Provision pinned models once. If direct HF download is slow, copy the same cached snapshot.
bash "$P/vast_setup.sh"
export PYTHONPATH=cv HF_HUB_OFFLINE=1
gpu=/venv/main/bin/python
"$gpu" "$P/enhance.py" "$S/vi.jsonl" vi_smoke --dev-only --limit 8
"$gpu" "$P/run.py" "$S/vi.jsonl" vi_smoke --dev-only --limit-per-cell 4 --dsa
"$gpu" "$P/enhance.py" "$S/vi.jsonl" vi
"$gpu" "$P/run.py" "$S/vi.jsonl" vi --dsa
"$gpu" "$P/mean_control.py" vi vi_mean
for method in fixed conf; do "$gpu" "$P/runtime.py" "$S/vi.jsonl" vi "$method"; done
"$gpu" "$P/enhance.py" "$S/en.jsonl" en
"$gpu" "$P/run.py" "$S/en.jsonl" en --en-controls --dsa --legacy-dsa
"$gpu" "$P/enhance.py" "$S/en10.jsonl" en10
"$gpu" "$P/mechanism.py" "$S/en10.jsonl" "$G/enh_en10.jsonl" "$G/acoustic_en10.jsonl"

# Optional replay of the CTC comparison. Transfer the same English enhanced inputs.
rev=bdeaacdf88f7a155f50a2704bc967aa81fbbb2ab
dest="data/models/hf/models--facebook--wav2vec2-large-960h/snapshots/$rev"
mkdir -p "$dest"
for f in config.json preprocessor_config.json pytorch_model.bin special_tokens_map.json tokenizer_config.json vocab.json; do
  curl -fLsS "https://huggingface.co/facebook/wav2vec2-large-960h/resolve/$rev/$f?download=true" -o "$dest/$f"
done
"$gpu" "$P/run.py" "$S/en.jsonl" ctc --enh-tag en --en-controls --dsa --backend w2v

# The native spot checks use the published checkpoint and the original OpenAI decoder.
mkdir -p native
curl -fsSL https://codeload.github.com/openai/whisper/tar.gz/31243bad24cc746f07d4c8bfdd2d974872cb1803 \
  | tar -xz --strip-components=1 -C native
PYTHONPATH=native "$gpu" -c 'import whisper; whisper._download(whisper._MODELS["large-v3"], "native/weights", False)'
"$gpu" "$P/native_confidence.py" "$S/vi.jsonl" vi native_vi
"$gpu" "$P/native_confidence.py" "$S/en.jsonl" en native_en

# Once artifacts are synced back to the local cache.
"$cpu" "$P/mechanism.py" "$S/en.jsonl" "$G/enh_en.jsonl" "$G/acoustic_en.jsonl"
for tag in en vi; do
  "$cpu" "$P/mechanism.py" "$S/$tag.jsonl" "$G/enh_$tag.jsonl" > "$G/qr_actual_$tag.json"
  "$cpu" "$P/summarize.py" "$tag" "$S/$tag.jsonl"
done
"$cpu" "$P/summarize.py" vi_mean "$S/vi.jsonl"
"$cpu" "$P/summarize.py" ctc "$S/en.jsonl"
"$cpu" "$P/figures.py"
"$cpu" "$P/pack_examples.py" VIVOSDEV14_163
```

| Local artifact (ignored data) | Contents |
| --- | --- |
| `data/silver/A/followup/{en,en10,vi}.jsonl` | Frozen input and corruption manifests including original and aligned waveform hashes, source references, noise offsets, sample counts and SNR. |
| `data/silver/A/followup/{srb,vivos,enh}/` | Original-scale SRB replay inputs and pinned enhancer replay, VIVOS inputs and stored true noise. |
| `data/gold/A/followup/{en,ctc,vi,vi_mean}.jsonl` | Original and normalized hypotheses, confidence, both edit counts, OPD checks and per-variant hashes. DSA waveforms are regenerated deterministically from the input and enhanced samples by `mechanism.py`. |
| `data/gold/A/followup/*_summary.json` | Full numerators, denominators, scope counts, paired bootstrap and confidence strata. |
| `data/gold/A/followup/{acoustic_en,acoustic_en10,enh_en,enh_en10,enh_vi}.jsonl` | Per-case acoustic levels, timing, length and alignment, model source IDs. |
| `data/gold/A/followup/qr_*`, `vi_selection.json` | Explicit numerical checks and the underlying-source exclusion and split audit. |
| `data/gold/A/followup/{en_vm,vi_vm}/` | Cloud setup/output logs, native decoder traces and runtime JSON. |
| `data/silver/A/followup/demo/VIVOSDEV14_163/` | Sample-checked offline WAVs and predictions for the same source under white and RIRS noise. |

The [C dataset acquisition note](../../C_pixit/vi_transfer/redirect/RESEARCH_EVIDENCE.md#regenerate-and-audit) gives the pinned VIVOS archive retrieval. The test archive was reused locally, and prior C artifacts were read for source exclusion. Start a new decode tag and set `--enh-tag` to the existing enhancement manifest tag for a full replay without overwriting an existing prediction cache. Keep licensed audio under the ignored data paths.

## Execution recoveries

The first alternative offer had been taken before reservation. On the English RTX 5090 rental, the default SSH key initially failed, then a temporary instance-specific key restored access. Direct HF access timed out from that host. The paired SRB files were restored on the local CPU and the pinned Whisper and SE checkpoints were copied by SSH. The PRO 5000 host fetched the 10 dB cells and the native and CTC checkpoints directly. The GPU environment uses published binary wheels.

The smoke checks surfaced three runner issues before primary test scoring. The HF config lacked the optional commit hash attribute, so the runner uses the pinned snapshot directory explicitly. A VIVOS additive comparison used a tolerance below the representable float32 input sum, corrected to the measured addition gap with both noise and clean hashes verified. The first English dev pass stopped before test because the new mean control attempted to read confidence for the clean anchor. The replay resumed from the atomic per-batch JSON after restricting the mean to noisy dev. The CTC smoke hit the same issue and was resumed before its full comparison. Each final summary validates unique matched cases and keeps the original observations.

## Compute use and closure

Both rentals used 48 GB instance disks. The concurrent compute-plus-storage quotes peaked at $1.5667/hour, including both running jobs. The local GPU was unused. USD credits before allocation were $7.9596. After the resource-utilization feedback, we split independent English test conditions on the same 5090, preserving each frozen batch of eight and the complete dev mean. Memory use in samples rose from 8,640 to 25,824 MiB out of 32,607 MiB; short samples of median device utilization rose from about 28% to 80%. A 90 s window completed 32 matched cases per minute across workers, versus about 12 per minute in the earlier single-worker dev pass. The workloads differ by condition and the throughput comparison is observational. The restart and scheduling details are stored with the run logs.

| Rental | GPU hours | Disk hours | GPU USD | Disk USD | Transfer USD | Charge USD | Released +07 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| RTX PRO 5000 Blackwell · 63291023 | 0.717 | 0.727 | 0.683 | 0.006 | 0.134 | 0.823 | 16:07:29 |
| RTX 5090 · 63290944 | 0.832 | 0.928 | 0.466 | 0.041 | 0.051 | 0.558 | 16:18:42 |
| **Total** | **1.549** | **1.655** | **1.149** | **0.047** | **0.185** | **1.381** | |

Provider charges captured at 16:19 +07 in `data/gold/A/followup/vast_billing.json`. The observed credit balance was $6.5771, and the API listed zero instances and volumes. Recovery artifacts, native/runtime logs and the merged prediction file were preserved and checksum-verified before release. The temporary rental key was removed. No further compute would materially clarify the present controls. The main remaining uncertainties concern real-noise transfer, a full native Whisper test, and how to estimate fusion utility without reference text. More noise levels or scaling points today would refine response curves within these settings.
