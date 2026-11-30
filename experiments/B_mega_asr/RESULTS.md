# Track B - Mega-ASR: robust learning and dynamic routing (RESULTS)
Date 2026-11-30. All numbers are from this track's held-out runs unless labelled paper-reported. Code: experiments/B_mega_asr/*.py; per-item data: data/gold/B/; manifests: data/silver/B/; figures: experiments/B_mega_asr/figures/ (PNG + PDF). Full tables are in this file; `b_analyze.py` / `b_replay_analyze.py` regenerate them as data/gold/B/tables.md and tables_replay.md.

## 0. Summary (observed unless stated)
- **Question answered: no, not reliably.** The Mega-ASR router is a competent *acoustic degradation detector* (AUROC vs clean 0.91-1.00 in English at SNR <= 10 dB, 0.68-0.97 in Vietnamese; p crosses 0.5 near 10 dB / 5 dB) but p(degraded) carries almost no information about whether the LoRA helps: non-tied AUROC for "LoRA better than base" is 0.51 [0.35, 0.62] (en), 0.43 [0.32, 0.57] (vi), 0.44 [0.16, 0.72] (zh); 50-75% of items are ties; half-credit AUROC 0.48-0.50. Degradation detection is necessary-ish, not sufficient.
- **The LoRA's effect on held-out data** (separate fixed-branch passes, 912 items): English ~0 on every noise condition in the new sweep (the spike's small English gains persist when re-scored against clean branches, so they are not drift, but they are not seen on 20 unseen speakers), Vietnamese apparently harmful on clean/20 dB (+2.5 [0.5, 5.0] / +2.1 [-0.2, 4.8] points) **but this is almost entirely a number-formatting artefact**: the LoRA writes numerals as words; 37 of the 107 'LoRA hurts' items have digits in the reference (40 digit items: +10.2 [4.5, 18.0], only 5 source sentences) while the 280 digit-free non-compound items show -0.6 [-1.6, 0.3] (post-hoc split); Mandarin real recordings helpful (CER -2.2 [-3.8, -0.8]); the harsh compound condition is dominated by repetition loops of the LoRA branch (corpus WER unreliable; capped errors in Table 1b).
- **Drift hypothesis confirmed; the within-session discrepancy is fully explained.** Sequential in-place bf16 LoRADeltaSwitch never restores the weights: the first "base" state differs from the pristine checkpoint in 3.1% of 3.27 G touched elements, the LoRA state from the fresh merge in 0.77% after one cycle, max |dW| 0.002 -> 0.0054 over 100 cycles (saturating), identical for deltas on CPU/GPU. The routed-vs-offline discrepancy (19-26/224 spike items differ, 8-12%; 128/816 = 15.7% of the new items) vanishes (0/224) when exact weights are restored after every switch; router decisions are identical in all runs; fixed-branch passes are bit-deterministic. Aggregate effect on WER is small (+-0.15 point; 0.02 on the 816 new items); the spike's "routed beats LoRA-always" gaps on real Vietnamese/zh are drift, not routing.
- **Policies.** On the dev/test split, no policy beats both fixed branches on every language; threshold sweeps are flat because p is saturated (90% of items < 0.1 or > 0.9); language-gated routing (language label = oracle) = best fixed branch per language; oracle headroom 1-2 points.
- Evidence level: exploratory but properly held out (new speakers/sentences, dev/test split, cluster bootstrap); effects other than zh-real and vi-clean are not distinguishable from 0.

## 1. Problem and scientific basis

**Research question (Track B).** *Does identifying acoustically degraded speech reliably determine whether robust adaptation (the Mega-ASR LoRA) will improve recognition?* Equivalently: is "the router says degraded" a *sufficient* signal for "the LoRA will help", or only a *necessary-ish* acoustic signal that says nothing about whether the adaptation transfers to the language, the corpus and the type of degradation at hand?

**What Mega-ASR claims (paper-reported, arXiv 2605.19833, read for this track).** Three contributions:
1. *Compound acoustic simulation (Voices-in-the-Wild-2M, Appendix C).* 8 primitive effects (additive noise, echo delay, reverberation, nonlinear distortion, resampling, spectral filtering, loudness change, frame-level stutter) -> 7 atomic effects (noise, far-field, obstructed, echo&reverb, recording, electronic distortion, transmission dropout; fixed primitive order, e.g. far-field = reverb -> filter -> volume) -> 54 physically plausible compound scenarios (2-5 atomic effects), one severity parameter m ~ U(0,1) mapped linearly to each primitive's range; about 2.4 M clips from LibriSpeech/Common Voice/WenetSpeech/AISHELL-1 speech and MUSAN/DNS/ESC-50/UrbanSound8K noise; clips with WER > 70% discarded.
2. *Robust learning: A2S-SFT then DG-WGPO.* A2S-SFT (Acoustic-to-Semantic progressive SFT) is a three-phase schedule rather than a new loss: (i) encoder+aligner trained on a WER-graded curriculum (WER < 30% -> < 50% -> < 70%), (ii) LLM fine-tuned on all WER < 70% samples, (iii) joint fine-tuning. DG-WGPO (dual-granularity WER-gated policy optimisation, built on DAPO) uses the reward R = (1-a_dyn) R_static + a_dyn R_dyn with R_static = R_rep * (1 - WER) (R_rep = hard gate against repeated n-grams), a token-level term R_fine = n_C / (n_C + n_hard + a_s n_soft + eps) (substitution with character similarity >= 0.5 counts as *soft*, insertions/deletions as *hard*), a sentence-level term R_struc = 1/2 LCS(H,R)/|R| + 1/2 max(0, 1 - ||H|-|R||/|R|), and a WER gate: R_dyn = 0.75 R_fine + 0.25 R_struc if WER < tau else 0.25 R_fine + 0.75 R_struc (tau = 0.3, a_s = 0.4, a_dyn = 0.6). Concept: reward fine token fidelity when the hypothesis is already close, reward global structure when it is far; the repetition gate targets decoder loops.
3. *Environment-aware routing.* A lightweight binary classifier decides per utterance whether to use the Mega-ASR weights or the original Qwen3-ASR backbone (appendix D: 80-d log-Mel, 16 kHz, <= 30 s; 1-D conv front end with 2x temporal down-sampling, hidden 128, one Transformer layer (4 heads, FF 256), attention pooling, linear head; labels clean = 0 -> base, degraded = 1 -> LoRA; trained on 552,651 clean (LibriSpeech, AISHELL-1, CommonVoice22, WenetSpeech) vs 674,107 degraded (Voices-in-the-Wild-2M) clips with label-smoothed cross entropy; > 99.5% accuracy on its own held-out split; route to the LoRA if p_dirty >= gamma = 0.5). The router is a *noise detector*: it takes no language input and no recogniser feedback. (The main text calls the router "LoRA-tuned"; the released checkpoint is a small standalone classifier, 4.5 MB, matching appendix D; code: `AudioQualityRouter`.) The LoRA is switched by `LoRADeltaSwitch`: precomputed deltas are added to / subtracted from the base weights **in place** (`weight.data.add_(delta, alpha=+-1)`, delta cast to the weight dtype, bf16), "no model reload"; the paper reports 371 s routed vs 374 s direct on CHiME-4.
Training languages: English and Mandarin only (HF tags en, zh). Vietnamese is out of the LoRA's and router's training distribution (the Qwen3-ASR-1.7B backbone does list Vietnamese).

**Why the question matters.** The routing decision is only useful if p(degraded) tracks *the benefit of the adaptation*. Two things must hold: (a) the router measures acoustic degradation (it was trained to), and (b) the LoRA improves recognition on that degradation for the speech at hand. (b) is a property of the training distribution (language, corpora, effect types, severity), not of the audio quality, so (a) cannot imply (b) in general. This track tests (a), (b) and their link directly, with separate fixed-branch passes so that routing and weight-switching artefacts cannot contaminate the comparison.

## 2. Data, provenance and deviations (all held-out w.r.t. the earlier spikes)

| Set | Source and selection | n | Notes (verified / not verified) |
|---|---|---|---|
| ctrl-en | LibriSpeech test-clean; 20 speakers sampled (seed 0) from the 28 speakers absent from every earlier spike manifest; 2 utterances each (3-14 s) | 40 utt x 9 conditions = 360 | official references (upper-case, normalised at scoring). dev/test = alternate sorted speakers (10 / 10) |
| ctrl-vi | FLEURS vi_vn test, first 40 clips in the archive order with unique sentence ids, excluding the 12 clips (and their sentences) used before | 40 utt x 9 = 360 | official references. **FLEURS has no speaker id**: the cluster unit is the source sentence (each sentence = one read, unique), dev/test alternate over sorted sentence ids (20 / 20). Clips are 3-14 s |
| VitW | HF zhifeixie/Voices-in-the-Wild-Bench via the datasets-server REST API (rows metadata, then one wav per selected row; nothing downloaded in bulk). The dataset has no language column: language = CJK in the reference; order inside every split is zh first, then en. Stratified: 16 splits (8 acoustic categories x real/syn) x {en, zh} x 3 random rows (seed 0); excluded: rows used before, every row whose base id vitw_NNNNN or reference text appeared in an earlier item. Two independent batches (seed 0 and seed 1, disjoint source ids; the second added to double the power) | 192 (48 per language x real/syn cell) | Real recordings (n=48 per language) are internet/participant recordings with the dataset's own labels. No speaker id: cluster = base utterance id (vitw_NNNNN), dev/test = hash of the base id. 3 items per category per batch: 6 per category per language x real/syn cell |
| old 224 | the spike set (data/silver/mega_items.jsonl) | 224 | used only for the drift/replay test (it is the set on which the discrepancy was observed) |

*Corruptions (ctrl sets): replicated vs adapted from Appendix C.* Same primitive library family as the paper's parameter names (Spotify pedalboard `Reverb(room_size, damping, wet_level, dry_level)`, `Delay`, `Distortion`, `Resample`, `Low/HighpassFilter`; pyloudnorm for LUFS), same atomic orders and parameter ranges as quoted in Table 15 / C.2:
- *reverb* = atomic **far-field** replicated: Reverb(room 0.4-0.6, damping 0.6-0.8, wet 0.4-0.5, dry 0.5) -> low-pass 3.5-4.5 kHz x3 -> loudness -38..-27 LUFS (uniform draws, seeded per utterance).
- *recording* = atomic **recording coloration** replicated except that "noise_db in [-5, 10]" is interpreted as an SNR draw: resample to 8 kHz and back -> noise -> high-pass 400-600 Hz x4-6 -> low-pass 3.5-4.5 kHz x4-6 -> loudness -23 LUFS.
- *compound* = noise (SNR 0 dB, fixed) -> far-field -> echo&reverb (room 0.8-0.95, wet 0.6-0.8, high-pass 100-300 Hz, delay 0.1-0.3 s, feedback 0.3-0.5, mix 0.2-0.3, loudness -30..-23 LUFS). Merged within the paper's rule (within-scene order kept) but only 3 atomic effects, **fixed noise level and the paper's quiet LUFS targets make it considerably harsher than the paper's average "mixed" item** (base WER 63% en / 84% vi here vs about 5% in the paper's Table 4; the paper additionally discards training clips with WER > 70%).
- *additive SNR sweep* (clean, 20, 10, 5, 0, -5 dB) is **not** in the paper (the paper draws a level from [-5, 10] dB): adapted as a controlled sweep; the same noise segment is used for all SNRs of an utterance (paired).
- Noise source: the 270 point-source noises of RIRS_NOISES (data/bronze/rirs_noises; MUSAN/DNS/ESC-50/UrbanSound8K not used: MUSAN is not local, others unfetched). Single noise bank for both languages. Audio rescaled by a common factor if the peak exceeds 0.99 (SNR preserved, absolute level changed).
- Not replicated: obstructed, electronic distortion, transmission dropout atomic effects; stutter primitive; severity-parameter sampling; 54-scenario grid.
Every sampled parameter is in data/silver/B/items_ctrl.jsonl (`params`).

## 3. Re-run commands
```
python -m venv --system-site-packages data/envs/B && data/envs/B/bin/pip install scipy pandas matplotlib scikit-learn pedalboard pyloudnorm editdistance whisper_normalizer
python experiments/B_mega_asr/b_prep_data.py all          # data/silver/B/items.jsonl: ctrl 720 + VitW 96 + 96 (seeded); shuffle with random.Random(0) -> items_run.jsonl
bash experiments/B_mega_asr/vm_setup_B.sh                 # VM (Vast RTX A4000, no credentials): py3.13, torch 2.10.0, qwen-asr 0.0.6, peft, ungated zhifeixie/Mega-ASR
# on the VM (cwd /workspace/Mega-ASR): three separate processes: b_pass.py router|base|lora ITEMS OUT.jsonl --remap OLD=NEW ; drift + replays: experiments/B_mega_asr/vm_queue_B.sh
python experiments/B_mega_asr/b_analyze.py && python experiments/B_mega_asr/b_replay_analyze.py && python experiments/B_mega_asr/b_router_probe.py   # CPU: tables + figures F1-F4
```
Decoding for every row: greedy, max_new_tokens 256, bf16, language forced from the item label, one utterance per call (no batching); data seed 0.

## 4. Results

Labels: **observed** = measured here on held-out items; **diagnostic** = uses references/labels (oracle); **hypothesis** = not tested. WER (en, vi) / CER (zh) in %; "points" = absolute percentage points. n is small everywhere: cells have 40 (ctrl) or 6-48 (VitW) items; the number of independent clusters (speakers / source sentences / source ids) is listed per row. Paired cluster bootstrap, 10 000 resamples.

### 4.1 Decomposition: learned robustness vs routing
**Table 1. Fixed branches vs offline-routed (tau=0.5) vs oracle; corpus WER/CER %, paired cluster-bootstrap 95% CI of differences (points)**

| lang | set | condition | n items | clusters | base | LoRA-always | offline-routed(0.5) | oracle (diag.) | routed->LoRA | mean p | LoRA-base (learned effect) | routed-LoRA (routing effect) | routed-base |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| en | ctrl | clean | 40 | 20 | 1.8 | 2.2 | 1.8 | 1.6 | 0/40 | 0.05 | 0.4 [-0.4, 1.4] | -0.4 [-1.3, 0.4] | 0.0 [0.0, 0.0] |
| en | ctrl | snr20 | 40 | 20 | 2.1 | 2.2 | 2.1 | 1.6 | 2/40 | 0.11 | 0.1 [-1.0, 1.3] | -0.1 [-1.3, 1.0] | 0.0 [0.0, 0.0] |
| en | ctrl | snr10 | 40 | 20 | 1.8 | 2.3 | 2.1 | 1.6 | 23/40 | 0.53 | 0.5 [-0.3, 1.5] | -0.3 [-0.9, 0.0] | 0.3 [-0.4, 1.0] |
| en | ctrl | snr5 | 40 | 20 | 2.1 | 2.3 | 2.1 | 1.4 | 27/40 | 0.67 | 0.3 [-0.8, 1.5] | -0.3 [-0.9, 0.0] | 0.0 [-1.0, 1.0] |
| en | ctrl | snr0 | 40 | 20 | 2.6 | 3.2 | 3.2 | 2.2 | 36/40 | 0.84 | 0.6 [-0.3, 1.7] | 0.0 [0.0, 0.0] | 0.6 [-0.3, 1.7] |
| en | ctrl | snr-5 | 40 | 20 | 5.7 | 6.2 | 6.0 | 4.8 | 38/40 | 0.88 | 0.5 [-0.8, 2.2] | -0.3 [-0.9, 0.0] | 0.3 [-0.9, 1.9] |
| en | ctrl | reverb | 40 | 20 | 2.1 | 2.5 | 2.5 | 1.7 | 40/40 | 0.96 | 0.4 [-0.3, 1.3] | 0.0 [0.0, 0.0] | 0.4 [-0.3, 1.3] |
| en | ctrl | recording | 40 | 20 | 5.1 | 4.3 | 4.3 | 3.6 | 40/40 | 0.95 | -0.8 [-2.1, 0.6] | 0.0 [0.0, 0.0] | -0.8 [-2.1, 0.6] |
| en | ctrl | compound | 40 | 20 | 62.9 | 84.9 | 84.9 | 54.8 | 40/40 | 0.96 | 22.1 [-7.1, 80.4] | 0.0 [0.0, 0.0] | 22.1 [-7.2, 81.2] |
| en | ctrl | ALL | 360 | 20 | 9.6 | 12.3 | 12.1 | 8.1 | 246/360 | 0.66 | 2.7 [-0.8, 9.4] | -0.1 [-0.5, 0.1] | 2.5 [-0.9, 9.2] |
| en | vitw-real | all | 48 | 48 | 5.1 | 5.8 | 5.8 | 5.0 | 48/48 | 0.95 | 0.6 [0.0, 1.4] | 0.0 [0.0, 0.0] | 0.6 [0.0, 1.4] |
| en | vitw-syn | all | 48 | 48 | 13.4 | 12.1 | 12.1 | 11.4 | 47/48 | 0.94 | -1.3 [-3.1, 0.4] | 0.0 [0.0, 0.0] | -1.3 [-3.0, 0.4] |
| vi | ctrl | clean | 40 | 40 | 7.3 | 9.8 | 7.5 | 6.7 | 6/40 | 0.19 | 2.5 [0.5, 5.0] | -2.3 [-4.8, -0.3] | 0.2 [0.0, 0.5] |
| vi | ctrl | snr20 | 40 | 40 | 7.6 | 9.7 | 8.4 | 6.6 | 8/40 | 0.22 | 2.1 [-0.2, 4.8] | -1.3 [-3.9, 0.8] | 0.8 [0.1, 1.8] |
| vi | ctrl | snr10 | 40 | 40 | 8.8 | 9.8 | 9.2 | 7.8 | 14/40 | 0.37 | 1.0 [-0.9, 3.4] | -0.6 [-3.0, 1.1] | 0.4 [-0.2, 1.1] |
| vi | ctrl | snr5 | 40 | 40 | 9.4 | 10.6 | 9.8 | 8.4 | 21/40 | 0.51 | 1.2 [-0.7, 3.7] | -0.8 [-3.2, 0.9] | 0.4 [-0.3, 1.3] |
| vi | ctrl | snr0 | 40 | 40 | 12.7 | 12.6 | 12.2 | 10.7 | 25/40 | 0.64 | -0.1 [-2.4, 2.6] | -0.4 [-2.8, 1.3] | -0.5 [-1.9, 0.7] |
| vi | ctrl | snr-5 | 40 | 40 | 20.8 | 21.1 | 21.9 | 19.1 | 31/40 | 0.72 | 0.3 [-1.5, 2.1] | 0.8 [0.1, 1.9] | 1.1 [-0.3, 2.6] |
| vi | ctrl | reverb | 40 | 40 | 9.9 | 10.8 | 10.8 | 8.8 | 40/40 | 0.96 | 0.9 [-0.8, 2.5] | 0.0 [0.0, 0.0] | 0.9 [-0.8, 2.4] |
| vi | ctrl | recording | 40 | 40 | 15.0 | 15.1 | 15.1 | 12.6 | 40/40 | 0.96 | 0.1 [-2.9, 3.5] | 0.0 [0.0, 0.0] | 0.1 [-2.9, 3.5] |
| vi | ctrl | compound | 40 | 40 | 83.8 | 110.1 | 110.1 | 81.8 | 40/40 | 0.96 | 26.2 [3.6, 66.8] | 0.0 [0.0, 0.0] | 26.2 [3.6, 67.2] |
| vi | ctrl | ALL | 360 | 40 | 19.5 | 23.3 | 22.8 | 18.0 | 225/360 | 0.61 | 3.8 [0.5, 8.7] | -0.5 [-1.8, 0.4] | 3.3 [0.6, 7.9] |
| zh | vitw-real | all | 48 | 48 | 8.9 | 6.7 | 6.7 | 6.4 | 48/48 | 0.96 | -2.2 [-3.8, -0.8] | 0.0 [0.0, 0.0] | -2.2 [-3.8, -0.8] |
| zh | vitw-syn | all | 48 | 48 | 4.7 | 4.5 | 4.5 | 4.0 | 48/48 | 0.95 | -0.2 [-0.8, 0.5] | 0.0 [0.0, 0.0] | -0.2 [-0.8, 0.5] |

Reading (observed):
- **Learned-robustness effect (LoRA - base).** English: no condition shows a significant effect; all additive-SNR cells are +0.1 to +0.6 points (LoRA slightly worse, CIs include 0), far-field reverb +0.4, telephone-style recording -0.8 [-2.1, 0.6]. Vietnamese: apparent harm on clean (+2.5 [0.5, 5.0]) and 20 dB (+2.1 [-0.2, 4.8]), shrinking to about 0 at 0 and -5 dB; **Table 5 shows this is a formatting artefact** (digit references) rather than an acoustic effect. Mandarin (VitW real recordings, 48 items): **-2.2 [-3.8, -0.8]** (helps; per-category cells, n = 6 each, are descriptive only: largest gains in real echo, noise, dropout, mixed). English VitW: real +0.6 [0.0, 1.4], synthetic -1.3 [-3.1, 0.4].
- **The spike's English gains (observed, CPU re-score of the 224 spike items).** Against the *clean* fixed branches the spike's English cells keep their direction: low-SNR (-10/-5/0 dB, 429 words) base 4.7 -> LoRA 2.8 (spike wrapper: 4.7 -> 3.3), compound single-speaker (143 words) 18.2 -> 14.0, noise 5-10 dB 0.7 -> 0.0. So the spike's English gains were not a drift artefact; they are 8-20 word-error differences on 8 speakers and a -10 dB condition the new sweep does not contain. In the new held-out sweep (20 speakers, SNR 20..-5 dB) the same direction does not appear (LoRA-base +0.1 to +0.6); sampling noise, speaker/noise-bank differences and the missing -10 dB point cannot be separated.
- **Compound.** The harsh compound condition (section 2) gives base WER 63% (en) and 84% (vi). LoRA-always is +22.1 [-7.1, 80.4] (en) and +26.2 [3.6, 66.8] (vi) points worse in corpus WER, but this is **one repetition loop per cell** (LoRA hypothesis of 219 words for a 17-word reference; 222 errors for a 33-word Vietnamese one). With per-item error capped at the reference length (Table 1b) the sign differs by language: en -4.3 [-7.7, -0.8] (LoRA better), vi +5.9 [1.8, 10.1] (LoRA worse). Corpus WER is not a reliable statistic in this regime.
- **Routing effect (routed - LoRA)** is within about +-0.5 points everywhere except Vietnamese clean (-2.3 [-4.8, -0.3]): the router happens to send 34/40 clean Vietnamese items to the base branch, which is the better branch there only because of the numeral-formatting effect (Table 5). For zh the router sends 96/96 to the LoRA (the correct branch on average, but without discriminating categories). Routing never beats the better fixed branch by a measurable margin.
- **Oracle headroom (diagnostic).** Per-item best-of-two reduces errors by about 1-2 points (en ctrl ALL 9.6 -> 8.1; vi 19.5 -> 18.0); a good chunk is the noise floor of two noisy decoders choosing the better of two, not an attainable gain.
**Table 1b. Repetition/insertion loops: per-item error capped at the reference length, and loop counts (hyp units > 3x ref + 5)**

| lang | set | n | base WER | LoRA WER | base capped | LoRA capped | LoRA-base capped [95% CI] | loops base | loops LoRA |
|---|---|---|---|---|---|---|---|---|---|
| en | ctrl non-compound | 320 | 2.9 | 3.2 | 2.9 | 3.2 | 0.3 [-0.5, 1.2] | 0 | 0 |
| en | ctrl compound | 40 | 62.9 | 84.9 | 62.9 | 58.6 | -4.3 [-7.7, -0.8] | 0 | 1 |
| en | vitw | 96 | 9.4 | 9.1 | 9.1 | 8.9 | -0.2 [-1.1, 0.7] | 0 | 0 |
| vi | ctrl non-compound | 320 | 11.4 | 12.4 | 10.7 | 11.9 | 1.2 [-0.3, 3.2] | 0 | 0 |
| vi | ctrl compound | 40 | 83.8 | 110.1 | 83.3 | 89.1 | 5.9 [1.8, 10.1] | 0 | 1 |
| zh | vitw | 96 | 7.0 | 5.7 | 7.0 | 5.7 | -1.3 [-2.2, -0.4] | 0 | 0 |

**Table 5. Digit-containing references (LoRA tends to write numbers as words) vs digit-free references; LoRA - base in points [95% cluster CI]; compound excluded**

| lang | refs | n items | clusters | base | LoRA | LoRA-base | LoRA worse / better / tie (items) |
|---|---|---|---|---|---|---|---|
| en | digit-free | 416 | 116 | 4.3 | 4.4 | 0.1 [-0.5, 0.9] | 42 / 39 / 335 |
| vi | with digits | 40 | 5 | 12.8 | 23.1 | 10.2 [4.5, 18.0] | 34 / 1 / 5 |
| vi | digit-free | 280 | 35 | 11.2 | 10.6 | -0.6 [-1.6, 0.3] | 53 / 61 / 166 |
| zh | digit-free | 96 | 96 | 7.0 | 5.7 | -1.3 [-2.3, -0.4] | 7 / 21 / 68 |

vi digit-free, non-compound, per condition (LoRA-base, points): clean +0.6; snr20 +0.0; snr10 -0.3; snr5 -0.6; snr0 -1.9; snr-5 -0.2; reverb +0.2; recording -2.2
vi digit-free non-clean ctrl: AUROC non-tied 0.44, ties-half 0.48, tie frac 0.58, help/hurt/tie 57/45/143

The digit split was made post hoc after inspecting where the Vietnamese 'harm' sat; it is a diagnostic, but it is large (10.2 vs -0.6) and mechanistically explained by the examples in 4.6. It also means that Vietnamese conclusions about acoustic robustness should be drawn from the digit-free rows: LoRA - base is -0.6 [-1.6, 0.3] (not distinguishable from 0; slightly better at 0 dB (-1.9) and for telephone-style recording (-2.2)).

### 4.2 Drift test: is the routed-vs-offline discrepancy weight drift?
**Hash test (observed; data/gold/B/drift_gpu.json, drift_cpu.json).** `LoRADeltaSwitch` holds 655 deltas over 343 unique weight tensors (LLM and audio tower), 3.27 G elements; the LoRA update itself changes 73.8% of elements (max |dW| 0.0076). Starting from the wrapper state after `MegaASR.__init__` (which already merges the LoRA):
| cycles (base<->LoRA) | base state vs pristine checkpoint: elements differing / max abs | LoRA state vs fresh-load merge: elements differing / max abs | LoRA state == fresh merge (sha256 of all touched tensors) |
|---|---|---|---|
| 1 | 101.4 M (3.10%) / 0.00195 | 25.1 M (0.77%) / 0.00098 | no |
| 10 | 101.4 M / 0.00342 | 25.1 M / 0.00293 | no |
| 100 | 101.4 M / 0.00543 | 25.1 M / 0.00537 | no |
| 1000 | 101.4 M / 0.00543 | 25.1 M / 0.00537 | no |
(bf16, A4000, mean 0.10 s per cycle with deltas on GPU, 1.38 s with deltas on CPU; hashes at 1, 10 and 100 cycles are identical between `keep_delta_on_gpu` True and False (the CPU-delta run stopped at 100 cycles because each switch costs 1.4 s), so the flag changes speed and memory, not numerics, over that range.) Two consequences: (i) the wrapper's `infer_without_lora` is **never the pristine base**: even the first switch leaves 3.1% of the weights one bf16 step away (round(round(W+d)-d) != W), and `__init__` starts merged; (ii) the error is a fixed offset on a fixed set of elements plus a bounded random walk (max error grows from 0.002 to 0.0054 and saturates; same-size as the largest LoRA update entry, but on 3% of elements).

**Replay family on the 224 spike items (observed).** Router decisions are identical to the standalone router in every run (0 mismatches), so the discrepancy cannot come from routing. Fixed branches are bit-deterministic across processes (base and LoRA-only passes repeated on 300 items: 300/300 identical texts each, with three processes sharing the GPU).
**Table R1. Sequential in-place routed runs vs offline selection from clean fixed branches (texts compared after the scoring normaliser; error = WER/CER %)**

| run | n | routed->LoRA | routed != offline (raw / norm.) | LoRA-routed != LoRA-only | base-routed != base-only | decision != standalone router | err actual | err offline | err base | err LoRA |
|---|---|---|---|---|---|---|---|---|---|---|
| spike run (original, 2026-11-30 AM): routed field | 224 | 174 | 24 / 17 | 16 | 1 | 0 | 10.24 | 10.36 | 8.96 | 10.51 |
| fresh-process replay of the same script: routed field | 224 | 174 | 26 / 23 | 21 | 2 | 0 | 10.45 | 10.36 | 8.96 | 10.51 |
| routed only, original order, fresh process | 224 | 174 | 25 / 18 | 17 | 1 | 0 | 10.42 | 10.36 | 8.96 | 10.51 |
| routed only, reversed order | 224 | 174 | 19 / 15 | 12 | 3 | 0 | 10.47 | 10.36 | 8.96 | 10.51 |
| routed only, exact weights restored after every switch | 224 | 174 | 0 / 0 | 0 | 0 | 0 | 10.36 | 10.36 | 8.96 | 10.51 |
| NEW 816 items: routed only, fresh process | 816 | 566 | 128 / 97 | 85 | 12 | 0 | 16.86 | 16.88 | 14.34 | 17.19 |

**Table R2. Spike-run branch fields (switching wrapper) vs clean fixed-branch passes on the same 224 items (differences after normalisation)**

| comparison | n | texts differ (raw) | differ (norm.) |
|---|---|---|---|
| spike infer_without_lora (1st pass, after one switch from the load-time merged state) vs true base-only | 224 | 26 | 17 |
| spike infer_with_lora (2nd pass) vs LoRA-only (no switching) | 224 | 31 | 21 |
| replay infer_without_lora vs true base-only | 224 | 22 | 16 |
| replay infer_with_lora vs LoRA-only | 224 | 27 | 20 |
| replay vs spike: base field | 224 | 18 | 11 |
| replay vs spike: lora field | 224 | 33 | 20 |
| replay vs spike: routed field | 224 | 24 | 16 |

Conclusion (observed): the routed-vs-offline discrepancy is **explained by in-place weight drift**: with exact weights restored after every switch (pristine base copy / fresh merged state), the routed pass equals offline selection on 224/224 items; without restoration it differs on 19-26/224 items (8-12%), in every process and in both item orders, and on **128/816 (15.7%; 97 after normalisation) of the new items** in a fresh routed pass (85 of 566 LoRA-routed items differ from the LoRA-only branch, 12 of 250 base-routed items from the base-only branch; aggregate WER 16.86 actual vs 16.88 offline). The effect is a *flip of greedy transcripts under tiny weight perturbation* (8-16% of items change under a 0.77%-of-elements perturbation of at most 0.001), not a systematic degradation: aggregate error changes by at most +-0.15 points on the 224 items (10.24-10.47 vs 10.36 offline) and by 0.02 on the 816 new items. The within-session discrepancy is therefore fully explained; one cross-session residual is **unexplained**: the spike run and its exact replay (same script, different VM/session) also differ from each other on 11-20 items per branch (Table R2), although fixed-branch passes repeat exactly inside this session; host/driver-level numeric differences are the likely but untested cause. Consequence for the earlier spike table: the "routed beats LoRA-always" gaps on real Vietnamese (27.3 vs 32.8) and zh real_* (4.8 vs 5.4) came from this drift acting on 12-24 items; they are not router effects.

### 4.3 Does p(degraded) predict benefit?
**Table 4. Router as a degradation detector on the ctrl sets: AUROC of p(degraded) separating each condition from the clean version of the same utterances; fraction flagged (p >= 0.5)**

| lang | clean | snr20 | snr10 | snr5 | snr0 | snr-5 | reverb | recording | compound |
|---|---|---|---|---|---|---|---|---|---|
| en | - / 0.00 | 0.70 / 0.05 | 0.91 / 0.57 | 0.97 / 0.68 | 0.99 / 0.90 | 0.97 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| vi | - / 0.15 | 0.48 / 0.20 | 0.68 / 0.35 | 0.78 / 0.53 | 0.80 / 0.62 | 0.83 / 0.78 | 0.94 / 1.00 | 0.97 / 1.00 | 0.95 / 1.00 |

(cell = AUROC vs clean / fraction flagged)

**Table 2. AUROC of p(degraded) for 'LoRA strictly better than base' (help) vs 'strictly worse' (hurt); ties = equal error count**

| lang | subset | n | help | hurt | tie | tie frac | AUROC non-tied [95% cluster CI] | AUROC ties-half | AUROC help vs rest | Spearman(p, base-LoRA) |
|---|---|---|---|---|---|---|---|---|---|---|
| en | all | 456 | 61 | 54 | 341 | 0.75 | 0.51 [0.35, 0.62] | 0.50 | 0.61 | 0.03 |
| en | ctrl non-clean | 320 | 49 | 43 | 228 | 0.71 | 0.54 [0.39, 0.65] | 0.51 | 0.65 | 0.07 |
| en | vitw | 96 | 10 | 8 | 78 | 0.81 | 0.19 [0.00, 0.50] | 0.47 | 0.33 | -0.24 |
| vi | all | 360 | 73 | 107 | 180 | 0.50 | 0.43 [0.32, 0.57] | 0.48 | 0.46 | -0.09 |
| vi | ctrl non-clean | 320 | 69 | 94 | 157 | 0.49 | 0.42 [0.31, 0.55] | 0.47 | 0.45 | -0.10 |
| zh | all | 96 | 21 | 7 | 68 | 0.71 | 0.44 [0.16, 0.72] | 0.48 | 0.42 | -0.12 |
| zh | vitw | 96 | 21 | 7 | 68 | 0.71 | 0.44 [0.17, 0.72] | 0.48 | 0.42 | -0.12 |

Observed: (i) the router is a competent degradation detector for both languages (Table 4, F1): AUROC vs clean 0.91-1.00 (en, SNR <= 10 dB), 0.68-0.97 (vi), p crosses 0.5 at about 10 dB (en) and 5 dB (vi), saturates for reverb/recording/compound (flagged 100%), and is weak at 20 dB (AUROC 0.70 en, 0.48 vi). It is **not language independent**: Vietnamese has a higher false-alarm rate on clean audio (15% vs 0%; mean p 0.19 vs 0.05) and a flatter SNR response; because Vietnamese comes from FLEURS and English from LibriSpeech, language, corpus and channel are confounded (section 4.5 probes this). (ii) p(degraded) does **not** predict LoRA benefit (F2): non-tied AUROC en 0.51 [0.35, 0.62], vi 0.43 [0.32, 0.57], zh 0.44 [0.16, 0.72]; CIs span 0.5. Counts among router-flagged items: en 56 help / 45 hurt / 240 tie; vi 42 help / **75 hurt** / 108 tie; zh 21 help / 7 hurt / 68 tie. (iii) **Ties dominate**: 75% (en), 50% (vi), 71% (zh) of items have equal LoRA and base errors, so the non-tied AUROC rests on 115 / 180 / 28 items; treating ties as half-credit gives 0.50 / 0.48 / 0.48, and "helps vs rest" 0.61 / 0.46 / 0.42 (en reaches 0.65 on non-clean ctrl, but the router also flags 71% of items that tie, so this mainly reflects the base rate of degraded items in the sample). (iv) restricting Vietnamese to digit-free items leaves AUROC non-tied at 0.44 (ties-half 0.48, tie fraction 0.58); (v) p is bimodal: 90% of items have p < 0.1 or > 0.9, so the AUROC has little rank resolution and the threshold sweep is flat. For zh VitW all items have p about 0.95-0.96: AUROC is uninformative by construction; the router cannot discriminate which real recordings benefit.

### 4.4 Routing policies: tuned on DEV, evaluated once on TEST (F3)
**Table 3. Routing policies: parameters chosen on DEV, evaluated once on TEST (corpus WER/CER %, per language; test only). 'lang-gated' = LoRA only if lang in {en,zh} AND p>=tau (language label known = oracle LID)**

| policy | en (n=220) | vi (n=180) | zh (n=46) | macro |
|---|---|---|---|---|
| always-base | 9.1 | 19.6 | 6.3 | 11.6 |
| always-LoRA | 14.3 | 21.0 | 4.6 | 13.3 |
| router tau=0.5 (paper default) | 14.0 | 20.1 | 4.6 | 12.9 |
| router tau=0.7 (dev-tuned) | 14.0 | 20.1 | 4.6 | 12.9 |
| lang-gated tau=0.7 (dev-tuned) | 14.0 | 19.6 | 4.6 | 12.7 |
| oracle per-item (diag., uses refs) | 7.7 | 17.8 | 4.4 | 10.0 |

- paired cluster-bootstrap on TEST (points, 95% CI): en: lang-gated-base 4.9 [-1.0, 16.4], lang-gated-LoRA -0.3 [-1.0, 0.1], router-base 4.9 [-1.1, 16.3], router-LoRA -0.3 [-0.9, 0.1]; vi: lang-gated-base 0.0 [0.0, 0.0], lang-gated-LoRA -1.4 [-5.2, 1.5], router-base 0.5 [-0.9, 1.8], router-LoRA -0.9 [-3.6, 0.8]; zh: lang-gated-base -1.6 [-3.3, -0.3], lang-gated-LoRA 0.0 [0.0, 0.0], router-base -1.6 [-3.3, -0.3], router-LoRA 0.0 [0.0, 0.0]


**Table 3b (per-item error capped at ref length). Routing policies: parameters chosen on DEV, evaluated once on TEST (corpus WER/CER %, per language; test only). 'lang-gated' = LoRA only if lang in {en,zh} AND p>=tau (language label known = oracle LID)**

| policy | en (n=220) | vi (n=180) | zh (n=46) | macro |
|---|---|---|---|---|
| always-base | 9.0 | 19.6 | 6.3 | 11.6 |
| always-LoRA | 9.0 | 21.0 | 4.6 | 11.5 |
| router tau=0.5 (paper default) | 8.8 | 20.1 | 4.6 | 11.2 |
| router tau=0.7 (dev-tuned) | 8.7 | 20.1 | 4.6 | 11.1 |
| lang-gated tau=0.7 (dev-tuned) | 8.7 | 19.6 | 4.6 | 11.0 |
| oracle per-item (diag., uses refs) | 7.7 | 17.8 | 4.4 | 10.0 |

- paired cluster-bootstrap on TEST (points, 95% CI): en: lang-gated-base -0.3 [-1.1, 0.5], lang-gated-LoRA -0.3 [-0.9, 0.1], router-base -0.3 [-1.1, 0.5], router-LoRA -0.3 [-0.9, 0.1]; vi: lang-gated-base 0.0 [0.0, 0.0], lang-gated-LoRA -1.4 [-5.0, 1.4], router-base 0.5 [-0.9, 1.8], router-LoRA -0.9 [-3.6, 0.8]; zh: lang-gated-base -1.6 [-3.2, -0.3], lang-gated-LoRA 0.0 [0.0, 0.0], router-base -1.6 [-3.3, -0.3], router-LoRA 0.0 [0.0, 0.0]


Observed: no policy beats both fixed branches on every test language (test-oracle thresholds are diagnostic only and not reported). The dev threshold sweep is flat (macro error 13.74-13.78 across tau 0.1-0.9; 11.9 capped) because p is saturated. **Language-gated routing** (LoRA only for en/zh and p >= tau; language label assumed known = oracle language ID; a deployable version would need the model's language ID, not tested) matches the best fixed branch per language by construction (vi -> base, zh -> LoRA) and is -0.3 [-1.1, 0.5] points vs base on en (capped errors), -1.6 [-3.3, -0.3] on zh vs base; i.e. its gain over the paper-default router comes from vi only (+0.5 [-0.9, 1.8] points of damage avoided; not distinguishable from 0). Because the Vietnamese gating benefit comes from digit-reference items (Table 5), it is a formatting effect, not a robustness effect. The headroom of per-item oracle selection (diagnostic) is en 9.0 -> 7.7, vi 19.6 -> 17.8, zh 4.6 -> 4.4. Test sizes: en 220 items (10 LibriSpeech speakers x 9 conditions = 180 + 40 VitW items), vi 180 items (20 sentences), zh 46: "not distinguishable" is the honest summary for all differences except zh LoRA vs base.

### 4.5 What does the router respond to? (supporting probes, CPU, observed; F4)
Single primitives applied to the 80 clean utterances (mean p(degraded) en / vi): gain -10/-20/-30 dB 0.04 / 0.05 (level alone does not trigger it); loudness-normalised to -38 LUFS 0.04 / 0.10, to -23 LUFS 0.06 / 0.31; low-pass 3.5 kHz 0.04 / 0.25; 8 kHz resample 0.22 / 0.53; reverb with level preserved 0.95 / 0.83; echo 0.2 s 0.36 / 0.24; clipping drive 30 dB 0.95 / 0.66; additive noise 20 dB 0.12 / 0.22 and 10 dB 0.52 / 0.34. So: reverb and clipping are the strong triggers, additive noise is a weak one above 10 dB, and Vietnamese FLEURS clips show a *compressed* response: higher p than LibriSpeech on clean audio and on mild primitives (loudness, low-pass, 8 kHz resampling, +10 dB gain: false-alarm side) but lower p for the strong degradations (reverb 0.83 vs 0.95, clipping 0.66 vs 0.95, echo 0.24 vs 0.36, noise 10 dB 0.34 vs 0.52). The router therefore carries a corpus/channel prior in addition to the acoustic degradation (language, corpus and channel cannot be separated here: hypothesis).

### 4.6 Representative failure cases (observed; full list in data/gold/B/examples.json)
| id | p | ref | base | LoRA |
|---|---|---|---|---|
| ctrl/en/compound (8224-274384-0005) | 0.96 | another preacher after reproaching him ... ordered this psalm to be sung (17 w) | learning to love in space and time, sound and sight. (16 err) | "the lower region of the earth, the earth, the lower region of the earth ..." loop to the 256-token cap (219 err) |
| ctrl/en/compound (7729-102255-0000) | 0.96 | the bogus legislature numbered thirty six members | the bill is legislation out of 36 members (5) | the bogus legislature enacted thirty six measures (2): LoRA better |
| ctrl/en/clean (1580-141083-0049) | 0.04 | anyone in the room could get out yes sir | Anyone in the room could get out. Yes, sir. (0) | any one in the room could get out. yes, sir. (2): style change (word split) counted as errors |
| ctrl/vi/recording (fleurs_vi_10751579734990864351) | 0.96 | ... 15 mét ... tháng 8 năm 2011 ... | digits as in the reference (0 err) | "mười lăm mét ... tháng tám năm hai nghìn mười ..." (12 err): the LoRA writes numbers out as words, an output-format shift not an acoustic error |
| ctrl/vi/snr5 (fleurs_vi_10945777525729584175) | 0.04 | Ion hydro là proton đã bị loại bỏ electron ... | "bồ tông" for proton (17 err) | "proton" correct (14 err): LoRA helps although p says clean |
| ctrl/vi/compound (fleurs_vi_11139384777781065720) | 0.96 | Chỉ huy cảnh sát Chandra Shekhar Solanki nói rằng ... | partially right | unrelated fluent hallucination about a festival (30 err) |
| VitW real_echo zh (vitw_03711) | 0.96 | 咱们去花店买点百合吧，家里装修完有味儿... | 咱们穷嘛，必须买点白药啊 ... (23 err) | 咱们去饭店买点白鹅吧 ... (16 err): both wrong, LoRA closer |
| VitW zh (vitw_03776, real far-field+noise) | 0.96 | 咱们公司的团建活动好像定在下个月了，听说要去一个风景特别好的地方 | 好像是在下个月了，听说要定一个特别好的地方 (4) | exact (0) |

## 5. Mechanistic insights (what the evidence supports)
1. **Necessary, not sufficient.** The router measures acoustic degradation (Table 4) but the LoRA's benefit is governed by what the LoRA was trained on. Measured benefit-by-condition shows no monotone relation with SNR or p(degraded) in English (LoRA ~0 everywhere), an apparent harm in Vietnamese on clean/high-SNR audio that is a numeral-formatting artefact (digit-free items: -0.6 [-1.6, 0.3]), and a positive effect only for Mandarin real recordings, which the router flags uniformly. (Observed; the causal reading, language-support of the adaptation, is a hypothesis: not isolated from corpus effects because Vietnamese = FLEURS.)
2. **The router has no language/support input**, so an out-of-training-language utterance is routed on acoustics alone: 62% of Vietnamese ctrl items (225/360) go to the LoRA. The spike's headline 'the LoRA harms out-of-language Vietnamese' is, however, mostly a **text-format artefact** (numerals verbalised: 37 of 107 hurt items have digit references; digit-free items: LoRA - base -0.6 [-1.6, 0.3]); on the acoustic side the LoRA does not measurably hurt Vietnamese here, and p(degraded) still does not predict its (small) benefit (digit-free non-clean AUROC non-tied 0.44, 57 help / 45 hurt / 143 tie).
3. **The LoRA changes output style, not only robustness**: spelled-out numbers (vi: 'mười lăm mét' for '15 mét'), split compounds (en 'any one'), casing/punctuation. The scorers lowercase and strip punctuation, so only the numeral and word-split differences are counted as errors; the numeral effect alone accounts for the Vietnamese harm (Table 5: +10.2 [4.5, 18.0] on 40 digit-reference items vs -0.6 [-1.6, 0.3] on digit-free items; the digit split is post hoc). Evaluation of robust-ASR adapters must be format-normalised or digit-aware.
4. **Catastrophic repetition is a LoRA-visible failure mode at high degradation**: 1 loop per compound cell for the LoRA, 0 for the base (n = 80 items); consistent with the paper's R_rep gate in DG-WGPO being needed, but one event per language is anecdotal.
5. **bf16 in-place switching is not exactly reversible**, and greedy ASR decoding is sensitive enough that a perturbation of 0.77% of the elements (max 0.001) flips 8-16% of transcripts; any experiment comparing "routed" runtime systems to offline selection must use separate fixed-branch passes or restore weights (or merge into two model copies, which needs 2 x 4.4 GB).
6. **Deployment note**: the official default keeps deltas on GPU (10 GB peak on an A4000); deltas on CPU gave bit-identical weights but 14x slower switches (1.38 s vs 0.10 s).

## 6. Limitations
- Small clusters: 20 English speakers (**only 10 per half: bootstrap CIs on the English test half are fragile**), 40 Vietnamese source sentences (**FLEURS has no speaker id and one speaker reads many sentences, so the Vietnamese dev/test halves may share speakers and clustering by sentence likely understates the CI width; the speaker-level independence rule of the protocol is not fully met for vi**), 48 VitW source ids per language x real/syn; test halves are half of that. Most single-cell differences are not distinguishable from 0; the Mandarin real-recording effect (48 clusters) and Vietnamese clean (+2.5) are the only cells with CIs excluding 0 among the fixed-branch effects.
- Language, corpus (LibriSpeech/FLEURS/VitW), recording channel and speaker population are confounded across the three sets; no cross-language control with matched recording conditions.
- My corruptions are a partial replication of Appendix C (3 of 7 atomic effects, RIRS noise only, fixed-SNR sweep); the compound condition is much harsher than the paper's average mixed item and its corpus WER is loop-dominated.
- Mandarin test set has only 46 items and p is constant, so no policy conclusion for zh beyond "LoRA helps on real recordings".
- Language-gated routing uses the language label (oracle); the model's own language identification was not run.
- Not done: Whisper baseline, A2S-SFT/DG-WGPO training, vLLM path, model-based language-ID gating, fp32 delta accumulation as a drift fix (predicted to remove the flips; untested).
- Spike-vs-replay residual difference (section 4.2) is unexplained.

## 7. Improvement ideas supported by the evidence
1. **Make the gate language/support-aware** (evidence: the paper-default router sends 62% of Vietnamese items to an adapter trained on en/zh; the measured Vietnamese harm is a formatting effect, so the support argument is a hypothesis, while the benefit-prediction failure, AUROC about 0.5, is observed). Cheap version: LoRA only for supported languages (needs language ID); better: train the router (or a second head) on *benefit* labels (LoRA better than base by WER) rather than degraded/clean labels, using held-out WER deltas, since p(degraded) has AUROC about 0.5 for benefit.
2. **Fix the runtime**: keep two merged model copies (or restore exact weights after each switch / use LoRA modules that are not merged in bf16 / accumulate the delta in fp32): removes the 8-16% transcript flips at 8.8 GB extra memory or a few ms per switch.
3. **Calibrate and widen the router**: p is saturated (90% outside 0.1-0.9) and shows a corpus prior (FLEURS clean flagged 15%); temperature scaling or soft routing (interpolate LoRA scale alpha in [0, 1] with p) would give usable thresholds and graceful behaviour near the boundary (untested).
4. **Add a repetition guard** at inference (n-gram repeat stop or max-length proportional to audio duration) since the LoRA's worst failures are loops.
5. **Evaluate with format-normalised references** (digits vs spelled-out numbers) before attributing harm to acoustics: this changed the Vietnamese conclusion here (Table 5). Cheap fix: inverse text normalisation of hypotheses, or number-insensitive scoring.

## 8. What to understand deeply (reading list for the report/viva)
- **Paper sections**: 3.2 + Appendix C (hierarchical simulation: primitives -> atomic -> compound; severity m; Table 15 gives the exact primitive order of each atomic effect; the WER > 70% filter), 3.3/Table 4 (benchmark, real vs sim), A2S-SFT (curriculum by WER bins, then LLM-only, then joint), DG-WGPO (reward design; gate tau = 0.3), Appendix D (router architecture/data/threshold; D.5 delta switching and the 371 s vs 374 s runtime claim).
- **Code**: `src/MegaASR/model/router.py` + `utils/audio_quality.py` (`LogMelSpectrogram` -> `ConvFrontend` -> 1 Transformer layer -> `AttentionPooling` -> 2-way head; `predict` = softmax[1] >= threshold; **no language input**); `utils/lora_switch.py` (`LoRADeltaSwitch.add_adapter` builds delta = B A * alpha/r per target module in fp32, then casts it to the weight dtype (bf16); `set_active` does `weight.data.add_(delta, alpha=+-1)` **in place**); `megaASR.py` (`__init__` calls `_set_lora(True)`, so the wrapper starts with the LoRA merged: every later "base" call is merged-minus-delta, not the pristine checkpoint; `infer` = route -> switch -> decode; `batch_infer` groups by branch to cut switches).
- **Concepts**: (1) *router sufficiency vs necessity*: a degradation detector is not a benefit predictor; benefit depends on the adaptation's training support (language, corpus, effect types, severity). (2) *in-place bf16 delta switching is not an exact group action*: round(round(W+d)-d) != W; the error is a fixed 1-ulp-scale offset on a few percent of weights plus a small bounded random walk; greedy ASR decoding amplifies such perturbations into different transcripts for 8-16% of items. (3) *corpus-level WER is fragile under repetition loops*: a single looping hypothesis (219 errors on a 17-word reference) shifts a 40-item cell by tens of points; always report capped or median statistics and loop counts alongside. (4) *tie handling in AUROC*: with 50-75% equal-error items AUROC on non-tied items is computed on a small, unrepresentative subset; report tie fraction and a half-credit variant. (5) *saturated router probabilities* (about 0.04 / 0.96) make threshold sweeps flat.
- **A2S-SFT / DG-WGPO at concept level** (not trained here): curriculum SFT moves from "easy degradations" to "WER < 70%" so the encoder first learns acoustic invariance and the LLM later learns to recover semantics; DG-WGPO is GRPO/DAPO-style RL with group-relative advantages on a *WER-gated mixture of token-level and sentence-level rewards* plus a repetition gate. Equations are listed in section 1; both are training-time ideas that cannot be validated from inference-only experiments.

## 9. Candid assessment of this track
- **Scientific depth: medium.** The central question is answered, and one of the spike's headline claims (Vietnamese harm) is corrected, with a decomposition that removes the main confound (runtime switching) and with a direct mechanism test (hash test + exact-restore replay) that closes the spike's open hypothesis. Weaker: the mechanism for *why* the LoRA fails on Vietnamese (language support vs corpus/formatting) is not isolated; no weight-space or training-side experiment; Appendix C is only partially replicated.
- **Evidence quality: moderate for the drift result (exact equality 0/224 vs 19-26/224, hash-level evidence, three order/restore variants, deterministic controls), moderate-low for the routing/benefit question** (small clusters, wide CIs, ties dominate, confounded sets); the one clearly significant fixed-branch cells are zh real (48 items) and the Vietnamese digit-reference items (5 sentences), the latter being a formatting artefact.
- **Reproducibility: good.** All scripts are seeded with usage docstrings; manifests, per-item outputs and metrics are saved; the VM recipe is a short script. Not exactly reproducible across hosts: the spike run and its replay differ on 11-20 items per branch, unexplained, and Vast offers/driver versions vary.
- **Learning value: high** for (i) separating "detector accuracy" from "decision utility", (ii) numerics of in-place low-precision weight switching, (iii) tie-aware AUROC and loop-robust ASR statistics, (iv) reading the router/LoRA code paths. Lower value for the paper's training contributions (A2S-SFT / DG-WGPO were not run).
- **Cost/effort**: one A4000 (0.098 USD/h), about 1.24 h x 0.098 USD/h = 0.12 USD of Vast time (instance 63254772, rented 09:53, destroyed 11:08 +07; credit balance not re-queried); no credentials on the VM.

## 10. Artifact index
- Scripts (experiments/B_mega_asr/): b_prep_data.py, b_pass.py, b_drift.py, b_analyze.py, b_replay_analyze.py, b_router_probe.py, vm_setup_B.sh, vm_queue_B.sh; STATUS.md (pointer); figures/F1-F4 (PNG + PDF).
- Data: data/silver/B/ (manifests items*.jsonl, audio); data/gold/B/ ({base,lora,router}[2].jsonl, per_item.jsonl, metrics.json, replay_metrics.json, drift_gpu.json, drift_cpu.json, router_probe.json, orig_*.jsonl, replay_orig.jsonl, new_routed.jsonl, examples.json, tables.md, tables_replay.md).
