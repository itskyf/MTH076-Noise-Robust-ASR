# Track A handoff · 30 November 2026, 17:08 +07

[Final evidence in Vietnamese](final_followup/EVIDENCE.md) · [Exact rerun commands and artifacts](final_followup/RERUN.md) · [Earlier corrected mechanism and recognition evidence](followup/RESEARCH_EVIDENCE.md).

## Final follow-up complete

- **Real-noise transfer, descriptive.** 75 single-channel CHiME-6 eval turns from two homes, official reference array CH1 and human transcripts. Frozen English .50 and Conf-OA both lowered pooled WER versus raw in every home × room cell. The ordering of the two OA methods varied. With two independent sessions, use paired descriptive changes and scope claims to this cohort. [Real-noise figure](final_followup/figures/real_noise_transfer.pdf)

| Room / reference words | Raw WER % | SE | Fixed .50 | Conf-OA |
| --- | ---: | ---: | ---: | ---: |
| Kitchen / 298 | 33.89 | 50.67 | 30.87 | 31.54 |
| Dining / 413 | 21.55 | 21.55 | 17.43 | 16.95 |
| Living / 235 | 28.94 | 34.89 | 23.83 | 23.40 |

- **English 0 dB CTC replay.** Across 324 rows, 27 speakers and 7,008 words, WER raw / SE / fixed .10 / utterance Conf-OA / frame OA / constant per-utterance frame mean / constant dev frame mean was **53.77 / 16.48 / 14.17 / 15.27 / 16.95 / 17.74 / 20.63%**. Frame minus utterance Conf-OA was **+1.68 pp [0.70, 2.83]**. Frame minus the control with the same per-utterance mean was **−0.78 pp [−1.82, +0.23]**. The effect of temporal variation at equal mean remains unresolved. [Frame ablation figure](final_followup/figures/frame_replay.pdf)
- **Native Whisper VIVOS replay.** On 168 cases from 14 speakers, timestamped FP16 raw / SE / .50 / Conf-OA token error was **16.88 / 18.23 / 12.97 / 12.92%**. Native Conf−fixed **−0.05 pp [−0.34, +0.20]** versus **−0.47 pp [−0.88, −0.05]** in prior HF BF16. Paired difference between effects **+0.42 pp [0.10, 0.77]**. Fixed .50 versus raw in native was **−3.91 pp [−5.74, −2.35]**. Waveform hashes match between configurations for raw, SE and fixed. This comparison tests the full decoder settings bundle. No fallback or skipped windows occurred.
- All frozen cases completed. The RTX 4090 rental was destroyed **17:05:11 +07**, after verifying SHA-256 for 167 exported files. **$1.229** total provider charge including transfer, **$5.31684** remaining credit, **zero instances or volumes**. Peak sampled device memory 21,473 of 24,564 MiB. Prior and current audio/results are under the ignored A paths.

## Mechanism and controls

- The finite OPD correction subtracts the delayed design's tail Gram and agrees with explicit QR. The 0 dB acoustic medians change little, while old orthogonality fails on real cases. Saturation flags are 4 white, 7 WHAM and 41 MS-SNSD out of 160 per noise. In SRB use the 428 unclipped results for the primary sensitivity. VIVOS uses saved physical additive noise.
- The fresh reconstruction and original enhanced waveform hashes and transcripts agree for all 480 Whisper and 480 CTC SRB reconstructions, and all 208 VIVOS reconstructions. In the 428 unclipped Whisper SRB cases, target / +N / +A / +N at A energy / +A at N energy / full WER are 1.98 / 2.25 / 6.01 / 2.37 / 2.38 / 9.61%. The higher energy A-minus-N difference is +3.64 pp [2.79, 4.54], the lower energy difference +0.13 pp [−0.04, 0.34]. The WER-scale interaction is +3.34 pp [2.31, 4.39]. Use paired increments over the target and scope any mechanism by noise and recognizer.
- On the 324 English 0 dB test rows (27 speakers, 7,008 words), Whisper WER is 9.35% raw, 9.55% enhanced, 6.88% fixed .50, 6.75% Conf-OA and 5.74% WER-OA. Conf-OA minus fixed is −0.13 pp [−0.38, +0.12] and WER-OA minus fixed −1.14 pp [−2.87, −0.18]. The reference-based grid minimum is 4.07%. The formal original seven-condition Whisper comparison is 4.28% fixed versus 4.24% Conf-OA, paired −0.04 pp [−0.16, +0.07].
- CTC on the same 0 dB test has 53.75% raw, 16.50% enhanced, 14.17% fixed .10, 15.28% Conf-OA, and 16.14% WER-OA. Conf-OA beats its dev-mean weight by 2.41 pp and trails calibrated .10 by 1.11 pp [0.49, 1.76]. The per-case reference-minimum over decoded grid waveforms is 11.13%. Endpoint ranking and optimal fusion weight answer different questions.

## Independent VIVOS transfer

Whisper-large-v3 forced Vietnamese. The English .50 weight was frozen. The test uses 84 new VIVOS utterances and 14 speakers, with all 34 recorded prior VIVOS sources excluded. The same 960 reference tokens per noise repeat across conditions.

| Token error % | Clean | Raw | Enhanced | Fixed .50 | Conf-OA |
| --- | ---: | ---: | ---: | ---: | ---: |
| White 0 dB | 7.29 | 19.69 | 25.31 | 17.29 | 16.88 |
| RIRS point-source 0 dB | 7.29 | 12.92 | 10.83 | 11.25 | 10.73 |
| Pooled | 7.29 | 16.30 | 18.07 | 14.27 | 13.80 |

Fixed .50 versus raw is −2.03 pp [−3.77, −0.69]. A post-hoc diagnostic applying the noisy-dev mean .487514 gives 13.85% and accounts for 8 of the 9 token edits separating .50 and Conf-OA. Conf-OA minus dev mean is −0.05 pp [−0.43, +0.30]. The pooled Conf-OA minus fixed CER difference is −0.02 pp [−0.23, +0.27]. High matched-energy VIVOS DSA A-minus-N is +8.78 pp [5.70, 12.12] on white and +1.19 pp [−0.59, 3.05] on point noise.

Use recognizer-aware fixed OA calibrated on dev as the first pipeline candidate. Warm full-pipeline RTF is .130 for fixed and .310 for Conf-OA on the same 24 VIVOS dev waves. The earlier native checks used short dev excerpts. The full VIVOS replay above extends that evidence, and transfer across more real recording sessions remains open.

- [Vietnamese transfer figure](followup/figures/vivos_transfer.pdf), [finite OPD figure](followup/figures/tradeoff_exact.pdf), [same-path DSA figure](followup/figures/dsa_exact.pdf), [fixed versus confidence by recognizer](followup/figures/fixed_vs_conf.pdf).
- [Matched VIVOS offline demo](followup/VIVOS_DEMO.md) and [original FLEURS demo](vi_transfer/DEMO_INDEX.md).
- Artifacts and logs are in `data/{silver,gold}/A/followup/`. All planned inputs, hypotheses and source/noise hashes checked. Both Vast rentals were destroyed by 16:18:42 +07. The three-worker 5090 run used up to 25,824 / 32,607 MiB in samples. Provider GPU, storage and transfer charges totaled **$1.381**, with zero instances/volumes remaining.
