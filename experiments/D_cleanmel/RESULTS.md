# Track D - CleanMel and CleanMel+: restoring acoustic features (enhanced log-Mel) instead of reconstructing a waveform for ASR

Labels used throughout: **observed** (this track's runs), **diagnostic** (uses clean references), **paper-reported**, **hypothesis**, **adapted protocol**.

The later [speaker-motion experiment](motion/RESULTS.md) reuses the LibriSpeech test split and
direct-Mel ESPnet path to compare stationary and moving sources on Google Colab.

## 1. Research problem and scientific basis

**Question.** What are the benefits and limitations of restoring acoustic features (enhanced log-Mel) directly, instead of reconstructing a waveform for ASR? How do CleanMel and CleanMel+ approach this?

**CleanMel (paper-reported; TASLP 2025, arXiv 2502.20040v2).**
- Input: STFT (real, imaginary) of the noisy single-channel signal (16 kHz, 512-pt Hann, hop 128 = 8 ms offline / 256 = 16 ms online). Output: an 80-bin Mel spectrogram (0-8 kHz, natural log) of the clean speech. The enhanced Mel can go (a) to a neural vocoder (Vocos, modified for power-Mel) to obtain a waveform, or (b) directly into an ASR front-end that consumes log-Mel.
- Network: input temporal conv -> one cross-band + one narrow-band block in linear frequency (257 bins) -> a fixed (non-trainable) Mel filterbank maps 257 -> 80 bins -> L interleaved cross-band / narrow-band blocks. Narrow-band block: every frequency bin processed independently along time with shared weights (Mamba; forward only online, forward + backward averaged offline). Cross-band block: frequency convolutions + an across-frequency linear projection (code: `LinearGroup`, `CleanMelLayer.full`, model/arch/cleanmel.py), operating frame by frame; the hidden size is squeezed (H/12) in linear frequency. Sizes: offline S (8 layers, H 96, 2.5 M), offline L (16, 144, 7.2 M), online S (16, 96, 2.7 M).
- Targets: logMel **mapping** (Eq. 3-4): X_logmel = log(max(X_mel, eps)), eps = 1e-5, trained with MAE; Mel **ratio mask** (Eq. 5-7): M = min(sqrt(X_mel / Y_mel), 1) trained with MSE, enhanced Mel = log(max(M^2 Y_mel, eps)).
- Why Mel restoration for ASR (paper argument, hypothesis for us): Mel is a compact, perceptually spaced representation (80 vs 257 bins), easier to learn (lower validation loss than linear-frequency, Fig. 5), cheaper (fewer FLOPs than linear-frequency SpatialNet-Mamba), and it is the representation most recognizers consume anyway; a waveform stage (vocoder) is only needed for listening and adds its own error (paper Table VIII: vocoder waveform raises CHiME-4 WER 9.6/7.7 -> 10.2/8.4 for L-mask).
- Paper-reported ASR (Table VI, WER %, offline CleanMel, ESPnet backends retrained/fine-tuned on the benchmark): CHiME-4 simu/real: unprocessed 15.3/13.1, S-map 12.5/9.8, S-mask 11.9/9.3, L-map 10.2/8.1, L-mask 9.6/7.7; REVERB real far: 6.3 -> 4.5/4.3/3.3/3.6; RealMAN CER 20.1 -> 16.7/16.5/14.9/14.4. Paper only evaluates offline CleanMel with ASR.

**CleanMel+ (availability checked via GitHub, HF and arXiv searches).** Repo `Audio-WestlakeU/CleanMelPlus` contains only a README and a demo page: "Demo and training code are coming soon"; no checkpoints, no releases, no arXiv paper found. The demo page states the idea: the cross-band linear projection of CleanMel "does not model how these patterns evolve over time"; CleanMel+ replaces it with a **full-band bidirectional Mamba** (temporal evolution of full-band spectral patterns) with a tunable hidden-dim expansion. Demo-page numbers (reported by the authors, not verified by us; CHiME-4 simu/real WER): CleanMel-S 12.5/9.8 -> CleanMel+-S 10.7/8.5; CleanMel-L 10.2/8.1 -> CleanMel+-L 9.1/7.0; REVERB and RealMAN gains are smaller or mixed (REVERB real far: L 3.3 vs L+ 3.6, i.e. CleanMel+ is NOT uniformly better); PESQ gains 0.02-0.07. **We could not run CleanMel+, so every CleanMel+ statement below is paper/demo-page-reported or hypothesis; nothing here is a reproduction.**

## 2. Data provenance, deviations, protocol (adapted protocol; every deviation stated)
| Item | What was used | Deviation / caveat |
|---|---|---|
| Clean speech | LibriSpeech test-clean (local archive), utterances of 4-10 s, 3 per speaker evenly spaced by sorted id (ASR-independent), 40 speakers | Only 40 speakers exist in test-clean, so "80-120 distinct speakers" is impossible: independent unit = speaker (28 test speakers). |
| Exclusion / split | Every source utterance id found in the spike-era manifests (`data/silver/*manifest*.jsonl` of the spikes, mixtures, enh manifests, mega items) is excluded; the 12 speakers that appear in them go to **dev** (36 utt), the other 28 to **test** (84 utt); a speaker is in one split only. Manifests of tracks A/B/C were not used for exclusion (not spike-era). | Nothing is tuned in this track, so dev is sanity-only. |
| Decoded sets | ESPnet and Whisper: all 84 test utterances x 6 conditions + 48 VBD pairs (clean and noisy). Dev (36 utterances) decoded with Whisper only. Checkpoint ablations (Sec. 8): the env 0/-5 dB and VBD noisy test rows. | Beam 20 + LM for every ESPnet row. |
| Noise (SRB-style) | Official SRB pipeline conventions (`corruptions.py`/`corruption_info.py`): severities map to SNR [40,30,20,10,0] dB; `gnoise` = N(0,1) noise scaled to the SNR over the whole utterance; `env_noise` = random file of MS-SNSD `noise_test` (52 files, MIT) taken from sample 0 and tiled. Used: gnoise 0 dB (sev 5), env 10 dB (sev 4), env 0 dB (sev 5) and **env -5 dB (extension beyond SRB's range)** | Fixed seeds instead of SRB's time-seeded RNG; peak-limited to 0.95. The SRB HF "public" dataset only hosts accented/social configs (no perturbed LibriSpeech), so audio was generated locally, not streamed from SRB. |
| Reverb | RWCP real RIR (RIRS_NOISES, channel 0, direct path aligned, unit-norm) | Not SRB's simulated-RIR T60 severities (adapted). |
| VoiceBank-DEMAND | 48 new test pairs (ids[7::17] minus the spike's ids[::42][:20]), HF JacobLinCool/VoiceBank-DEMAND-16k | Only **2 speakers** (p232, p257): not independent units; utterance-resampled CIs are descriptive. References = VCTK text matched by speaker/utterance id (HF sanchit-gandhi/vctk), not the official `testset_txt` (DataShare 403; no alternative mirror found in the time-box). Nominal SNR labels unavailable. |
| Recognizers | ESPnet REVERB Transformer + char Transformer LM (beam 20, ctc 0.3, lm 1.2, fp32), asr_infer branch code; Whisper-large-v3 (HF bf16, greedy, language en). Same normaliser (Whisper EnglishTextNormalizer) for refs and hyps everywhere. | ESPnet model files come from the HF mirror `espnet/kamo-naoyuki_reverb_asr_train_asr_transformer2_...` because Zenodo returned 403 to the VM; sha256 of ASR and LM `.pth` identical to the Zenodo 4441309 zip (verified locally). The REVERB recognizer is trained on WSJ-style read speech: its clean LibriSpeech WER (~22%) is a domain-mismatch ceiling, so only RELATIVE-to-clean comparisons are meaningful. |
| CleanMel | HF WestlakeAudioLab/CleanMel checkpoints (offline L-map = main; offline S-map, L-mask, S-mask for ablations; online S-map run but not evaluable, Sec. 8) + Vocos offline, `main` branch code at the cloned commit, prebuilt mamba_ssm 2.3.2.post1 (cu12, torch 2.10, py3.13); patches: pesq stub, T_co TypeVar, full-length inference (broken >20 s chunk path removed), fp32 autocast off in ESPnet code, predict_step extended to emit clean-reference Mel / Vocos(clean Mel) / per-utterance metrics (`cm_patch_D.py`). | Older-version checkpoints loaded into the 2.x Mamba module without load error (strict key match asserted by `load_state_dict(strict=True)` in the trainer). |
| Stats | Corpus WER = sum edits / sum reference words; 10k paired bootstrap resamples of speakers (LibriSpeech) or utterances (VBD, descriptive); Spearman with 2k clustered bootstrap. | 28 test speakers, 1513 reference words per LibriSpeech cell (355 per VBD cell): cell CIs are roughly +-3-8 pp. |

## 3. Reproducible setup and re-run commands
See the [shared setup instructions](../environments/README.md) for the local `D` environment.

Environment: Vast.ai RTX 3090 24 GB (instance image `vastai/pytorch`, no credentials on the VM), python 3.13 venv, torch 2.10.0+cu128, prebuilt `mamba_ssm` 2.3.2.post1 (cu12 torch2.10 wheel, no source build); local analysis env = pixi python + matplotlib/scipy/librosa (`data/envs/D`). GPU rental about 3.8 h x $0.22/h (about $0.85); the instance was destroyed after all artifacts were copied to `data/gold/D/`.
```
# local (repo root)
.pixi/envs/dev/bin/python experiments/D_cleanmel/prep_D.py          # data/silver/D: wavs, manifest.jsonl, refmap.json, names_*.txt via experiments/D_cleanmel/names_D.py
.pixi/envs/dev/bin/python experiments/D_cleanmel/prep_zh_D.py       # Mandarin real-noise clips (Sec. 4.4)
# VM: bash experiments/D_cleanmel/vm_setup_D.sh   (env, CleanMel clones/checkpoints, ESPnet REVERB + zh models from the HF mirrors); rsync data/silver/D, experiments/D_cleanmel, spikes/asr.py to /workspace/p
python experiments/D_cleanmel/cm_patch_D.py /workspace/CleanMel
bash experiments/D_cleanmel/cm_infer_D.sh L_map offline L map                       # also: S_map / L_mask / S_mask / online_S_map (arguments TAG MODE SIZE OUTPUT [WAV_DIR])
python experiments/D_cleanmel/espnet_asr_D.py CleanMel_asr ASR_DIR LM_DIR data/silver/D/wav_in /workspace/out/L_map data/silver/D/names_extra.txt res/x.jsonl --kinds raw,mel,voc,featpipe,cvoc --shard 0/3
python experiments/D_cleanmel/whisper_D.py data/silver/D/wav_in /workspace/out/L_map data/silver/D/names_main.txt res/whisper_main.jsonl
python experiments/D_cleanmel/names_D.py                            # row-name lists
# Mandarin (data/silver/D/zh, refmap.json written next to the clips with name -> name): CM_REFMAP=.../zh/refmap.json bash experiments/D_cleanmel/cm_infer_D.sh zh_L_map offline L map .../zh/wav_in
python experiments/D_cleanmel/espnet_asr_D.py CleanMel_asr /workspace/asr_models/zh/exp/asr_train_asr_raw_zh_char none data/silver/D/zh/wav_in /workspace/out/zh_L_map data/silver/D/zh/names.txt res/zh_s0.jsonl --kinds raw,mel,voc --beam 10 --ctc 0.6 --level_shift --shard 0/2
# floor test (Sec. 6): data/envs/D/bin/python experiments/D_cleanmel/floor_score_D.py --prep ; rsync data/gold/D/floor_test to the VM ; then
python experiments/D_cleanmel/espnet_asr_D.py CleanMel_asr ASR_DIR LM_DIR data/silver/D/wav_in /workspace/floor_test /workspace/floor_test/names.txt res/floor_test.jsonl --kinds featpipe
# local analysis with data/envs/D/bin/python: rsync res -> data/gold/D/vm_res; merge_D.py; score_D.py --rows all; tables_D.py all; abl_score_D.py; mech_D.py; cases_D.py; bytype_D.py; floor_score_D.py; zh_score_D.py
```
Outputs: per-utterance hypotheses `data/gold/D/{espnet_main,whisper_main}.jsonl`, `vm_res/` (raw shard files), per-utterance Mel metrics `data/gold/D/mel_metrics_main.jsonl`, per-utterance scores `perutt_main_all.jsonl`, metrics `metrics_main_all.json`, `abl_metrics.json`, `floor_test.json`, `zh_metrics.json`, `mech.json`, `cases.md`, `bytype.md`; manifests in `data/silver/D/`. Seeds: data generation 20261130, bootstrap numpy seeds 0-3.

## 4. Main result: raw vs direct CleanMel Mel vs CleanMel+Vocos, two recognizers (observed)
Test split (LibriSpeech: 28 speakers x 3 utterances; VBD: 48 pairs), corpus WER % [95% CI]; ESPnet = REVERB Transformer + LM (domain-mismatched: clean WER 22%), Whisper = large-v3. Direct Mel exists only for ESPnet. CleanMel = offline L-map checkpoint. CI: 10k paired bootstrap over speakers (VBD: over utterances, 2 speakers only, descriptive). Dev split (12 speakers) was decoded with Whisper only (sanity: same pattern, e.g. gnoise 0 dB Whisper voc - raw = +8.0 pp [4.2, 12.1]); ESPnet was not run on dev (nothing is tuned here).

| condition (n units; words ESPnet / Whisper) | ESPnet raw | ESPnet direct Mel | ESPnet Vocos wav | Whisper raw | Whisper Vocos wav |
|---|---|---|---|---|---|
| clean (28; 1513 / 1513) | 22.2 [19.0, 25.5] | 22.4 [19.3, 25.7] | 21.7 [18.5, 25.2] | 1.6 [0.9, 2.4] | 1.7 [0.9, 2.5] |
| gnoise_snr0 (28; 1513 / 1513) | 76.2 [70.1, 81.6] | 45.5 [39.8, 51.2] | 45.8 [40.6, 51.0] | 10.0 [7.1, 13.1] | 15.9 [12.4, 19.4] |
| env_snr10 (28; 1513 / 1513) | 42.6 [37.5, 47.4] | 22.9 [19.8, 26.4] | 23.5 [20.0, 27.2] | 2.0 [1.3, 2.8] | 1.5 [0.9, 2.1] |
| env_snr0 (28; 1513 / 1513) | 72.2 [64.1, 80.6] | 35.2 [29.8, 41.1] | 36.2 [30.7, 42.3] | 12.0 [6.6, 19.0] | 10.0 [5.8, 15.0] |
| env_snrm5 (28; 1513 / 1513) | 97.0 [88.5, 105.1] | 49.0 [41.3, 57.4] | 51.0 [44.1, 58.6] | 22.7 [16.5, 29.4] | 23.4 [16.1, 32.2] |
| reverb_rwcp (28; 1513 / 1513) | 23.7 [20.3, 27.3] | 22.2 [19.0, 25.6] | 22.8 [19.9, 25.9] | 1.5 [0.9, 2.1] | 1.5 [0.8, 2.2] |
| vbd_noisy (48; 355 / 355) | 28.7 [22.0, 36.2] | 25.1 [19.7, 30.4] | 22.3 [18.0, 26.6] | 2.8 [0.6, 5.7] | 2.3 [0.3, 4.8] |
| vbd_clean (48; 355 / 355) | 20.6 [15.9, 24.9] | 27.6 [22.4, 32.7] | 22.0 [17.3, 26.5] | 2.0 [0.0, 4.6] | 2.5 [0.5, 5.2] |

Paired differences (pp, a-b) with speaker-bootstrap CI (test):

| condition | ESPnet mel-raw | ESPnet voc-raw | ESPnet voc-mel | Whisper voc-raw |
|---|---|---|---|---|
| gnoise_snr0 | -30.7 [-34.7, -26.5] | -30.4 [-34.1, -26.5] | +0.3 [-2.8, +3.3] | +5.9 [+2.6, +9.2] |
| env_snr10 | -19.6 [-24.1, -15.4] | -19.1 [-23.7, -14.8] | +0.5 [-0.7, +1.8] | -0.5 [-1.3, +0.1] |
| env_snr0 | -37.0 [-43.8, -30.4] | -36.0 [-42.7, -29.0] | +1.1 [-0.4, +2.5] | -1.9 [-7.1, +3.1] |
| env_snrm5 | -48.0 [-54.9, -41.3] | -45.9 [-52.4, -39.5] | +2.0 [-0.3, +4.2] | +0.7 [-5.7, +7.6] |
| reverb_rwcp | -1.5 [-2.4, -0.5] | -0.9 [-2.1, +0.6] | +0.6 [-0.7, +2.1] | +0.0 [-0.5, +0.4] |
| vbd_noisy | -3.7 [-10.5, +2.4] | -6.5 [-14.7, +0.3] | -2.8 [-8.0, +1.9] | -0.6 [-2.2, +0.6] |
| vbd_clean | +7.0 [+3.3, +11.0] | +1.4 [-1.9, +4.6] | - | +0.6 [+0.0, +1.5] |

Figure: `figures/wer_by_condition_all.png`.

### 4.1 Vocoder-isolating controls (experiment 1)
Controls on clean inputs (paired vs the same recognizer on raw clean audio, pp):

| input | ESPnet featpipe | ESPnet cvoc | ESPnet CleanMel direct | ESPnet CleanMel+Vocos | Whisper cvoc | Whisper CleanMel+Vocos |
|---|---|---|---|---|---|---|
| clean | +0.0 [-1.3, +1.2] | +0.1 [-1.0, +1.1] | +0.2 [-1.1, +1.4] | -0.5 [-1.6, +0.7] | +0.0 [-0.4, +0.3] | +0.1 [-0.3, +0.5] |
| vbd_clean | +5.6 [+2.2, +9.6] | +0.6 [-2.4, +3.4] | +7.0 [+3.3, +11.0] | +1.4 [-1.9, +4.6] | +0.3 [+0.0, +0.9] | +0.6 [+0.0, +1.5] |

- (b) feature-pipeline check: clean audio -> CleanMel's own STFT/Mel/log/-3 dBFS normalisation -> ESPnet gives the same WER as the recognizer's own frontend on LibriSpeech clean (+0.0 pp [-1.3, 1.2]); with the floor changed to 1e-10 the hypotheses are word-identical to raw audio (floor test below), so conventions match exactly. On VBD clean it costs +5.6 pp [2.2, 9.6] - explained by the Mel floor (Sec. 6).
- (c) vocoder-only error (clean Mel -> Vocos -> wav): +0.1 pp [-1.0, 1.1] (ESPnet) and +0.0 pp [-0.4, 0.3] (Whisper) on LibriSpeech clean; VBD clean +0.6 [-2.4, 3.4] / +0.3 [0.0, 0.9]. So Vocos resynthesis itself does not hurt these recognizers on clean speech, although it is not a faithful signal (Mel of the vocoded wav differs from the input Mel by 0.22-0.26 nat L1 even on clean Mel, Sec. 5).
- CleanMel applied to CLEAN input is harmless on LibriSpeech (direct +0.2 [-1.1, 1.4], Vocos -0.5 [-1.6, 0.7]) but not on VBD clean (direct +7.0 pp [3.3, 11.0]).

### 4.2 Fraction of the noise-induced degradation recovered (same recognizer's own clean WER)
Fraction of noise-induced degradation recovered (degradation = raw noisy - raw clean WER, pp [CI]):

| condition | degradation ESPnet | ESPnet mel | ESPnet voc | degradation Whisper | Whisper voc |
|---|---|---|---|---|---|
| gnoise_snr0 | 54.0 [48.3, 59.1] | 0.57 [0.50, 0.64] | 0.56 [0.50, 0.62] | 8.4 [5.8, 11.2] | -0.71 [-1.35, -0.26] |
| env_snr10 | 20.4 [16.2, 24.8] | 0.96 [0.91, 1.02] | 0.94 [0.87, 1.00] | 0.4 [0.0, 0.9] | 1.33 [0.00, 4.50] (unreliable) |
| env_snr0 | 50.0 [41.8, 58.4] | 0.74 [0.64, 0.84] | 0.72 [0.62, 0.81] | 10.4 [5.2, 17.0] | 0.18 [-0.46, 0.52] |
| env_snrm5 | 74.8 [67.2, 82.2] | 0.64 [0.56, 0.72] | 0.61 [0.54, 0.68] | 21.1 [15.0, 27.9] | -0.03 [-0.38, 0.24] |
| reverb_rwcp | 1.5 [0.5, 2.4] | 1.00 [0.36, 2.50] | 0.59 [-0.67, 1.33] | -0.1 [-0.5, 0.2] | nan [-3.00, 6.20] (unreliable) |
| vbd_noisy | 8.2 [1.3, 15.9] | 0.45 [-0.75, 1.06] | 0.79 [0.07, 1.21] | 0.8 [0.0, 2.3] | 0.67 [-1.00, 1.00] (unreliable) |

Only rows whose degradation CI excludes 0 are interpretable (marked "(unreliable)" otherwise): ESPnet is not hurt by RWCP reverb (1.5 pp) and Whisper is not hurt by reverb, 10 dB environmental noise or VBD, so there is nothing to recover there. For ESPnet, direct Mel recovers 57% (gnoise 0 dB), 74% (env 0 dB), 64% (env -5 dB) and 96% (env 10 dB) of the degradation; the Vocos path 56/72/61/94%. For Whisper the Vocos path recovers nothing at gnoise 0 dB (-0.71 [-1.35, -0.26]: it makes things worse) and is not distinguishable from 0 at env 0/-5 dB.

### 4.3 What the main table says (observed)
1. **Direct Mel vs vocoder path (ESPnet):** pooled over the four LibriSpeech noise conditions, Vocos - direct = +1.0 pp [-0.0, +2.0]: the vocoder path is about 1 pp worse on this recognizer (CI upper bound 2 pp) (sign consistent with paper-reported Table VIII, where the vocoder raises WER by 0.6-0.7 abs at ~10% WER). On VBD noisy the Vocos path is numerically better (22.3 vs 25.1) but this is 2 speakers and the clean-VBD control shows the direct path is hurt by the Mel floor there.
2. **The REVERB recognizer gains are large but absolute WER stays far from clean:** -34 pp pooled (direct Mel - raw = -33.8 [-36.9, -30.7]); at 0/-5 dB the restored features still give 35-49% WER vs 22% clean. This recognizer is trained on WSJ read speech with noise augmentation; only relative numbers carry meaning.
3. **Whisper-large-v3 does not benefit on SRB-style noise (waveform path):** pooled Vocos - raw = +1.1 pp [-1.5, 3.7] over the 4 noise conditions; gnoise 0 dB is significantly WORSE (+5.9 [2.6, 9.2]). This does not reproduce the spike's n=8 synthetic result in which CleanMel+Vocos was the best of four enhancers for Whisper (that set used RIRS point-source noises, n=8 per cell and no CIs; the present set uses SRB-style Gaussian and MS-SNSD noises with CIs). Whisper is already robust to Gaussian noise and 10 dB noise (raw WER 10% / 2%).
4. **Interfering speech is the failure mode** (Sec. 7): for speech-like noises (Neighbor, AirportAnnouncements) CleanMel's Mel error remains large (1.85 -> 1.48; 1.90 -> 1.28 nat) and Whisper transcribes the background speech; CleanMel+Vocos can remove the target instead and let the announcement through.

### 4.4 Second recognizer on REAL noisy speech (experiment 4)
Public ESPnet WenetSpeech Conformer (HF `espnet/pengcheng_guo_wenetspeech_asr_train_asr_raw_zh_char`, CC-BY-4.0; same default STFT 512/hop 128/80-Mel front-end as the REVERB model; no LM, global mean-variance normalisation; beam 10, ctc 0.6 as in the asr_infer RealMAN example) on 80 held-out real noisy Mandarin clips of Voices-in-the-Wild-Bench (HF `zhifeixie/Voices-in-the-Wild-Bench`, real_noise, real_far_field, real_echo, real_obstructed, real_mixed; 16 rows each from offset 30 read through the datasets-server rows API; sources de-duplicated, spike references excluded). Because this model normalises globally, the direct Mel is level-restored (log-Mel - 2 ln g, g = CleanMel's -3 dBFS peak gain); the REVERB model's utterance-mean normalisation does not need this. Speaker ids are unavailable, so the bootstrap resamples utterances (descriptive).

| | raw audio | direct CleanMel Mel | CleanMel + Vocos wav |
|---|---|---|---|
| CER % [95% CI] | 12.6 [8.7, 17.1] | 7.3 [4.9, 10.0] | 8.9 [6.3, 11.8] |
| paired difference (pp) | - | mel - raw -5.3 [-9.0, -1.9] | voc - raw -3.7 [-7.2, -0.4]; voc - mel +1.6 [+0.8, +2.5] |

By split (CER raw / direct / Vocos, 16 clips each, descriptive): real_echo 29.3 / 4.7 / 8.1; real_noise 19.7 / 11.1 / 12.2; real_obstructed 2.3 / 1.2 / 1.9; real_far_field 1.4 / 1.4 / 1.4; real_mixed 9.5 / 14.0 / 16.2 (CleanMel hurts on real_mixed). The direct path beats the vocoder path with a CI excluding 0, in line with the paper's report that a vocoder costs recognition accuracy on RealMAN (paper-reported Table VIII: 14.4 -> 15.7 CER). Not verified: overlap between CleanMel's training data and WenetSpeech/VitW.

## 5. Feature restoration quality and its relation to ASR (experiment 3)
Distance = mean absolute difference of natural-log Mel (80 x T, per-bin mean removed = what both recognizers' normalisation sees) to the clean-reference Mel computed with CleanMel's own STFT/Mel and the same gain (validated against my independent librosa re-implementation: mean abs diff 0.0005 nat). Per-utterance values in `data/gold/D/mel_metrics_main.jsonl`; STOI with pystoi (PESQ not installable without a source build: not computed). Observed.

| condition (test, n=84; VBD 48) | noisy-input Mel | CleanMel Mel | Mel re-extracted from Vocos(CleanMel) | vocoder round trip (Vocos Mel vs CleanMel Mel) | STOI noisy -> Vocos(CleanMel) |
|---|---|---|---|---|---|
| clean (CleanMel on clean input) | 0.000 | 0.105 | 0.322 | 0.260 | 1.00 -> 0.97 |
| env 10 dB | 1.196 | 0.342 | 0.463 | 0.247 | 0.90 -> 0.96 |
| env 0 dB | 1.738 | 0.645 | 0.725 | 0.240 | 0.76 -> 0.91 |
| env -5 dB | 1.935 | 0.983 | 1.036 | 0.222 | 0.65 -> 0.82 |
| gnoise 0 dB | 2.026 | 0.776 | 0.828 | 0.231 | 0.74 -> 0.90 |
| reverb | 0.744 | 0.417 | 0.525 | 0.241 | 0.88 -> 0.97 |
| VBD noisy | 1.095 | 0.285 | 0.389 | 0.217 | 0.92 -> 0.95 |

- CleanMel removes 44-74% of the Mel error (env 10 dB 71%, env 0 dB 63%, env -5 dB 49%, gnoise 62%, reverb 44%, VBD 74%); the residual error grows with severity (0.65 at 0 dB, 0.98 at -5 dB).
- **Vocoder round-trip error** (Mel re-extracted from Vocos(CleanMel) vs the CleanMel Mel) is 0.22-0.26 nat in every condition including clean: a roughly constant floor, not noise dependent. It adds ~0.05-0.12 nat to the distance to the clean reference. The vocoded waveform is not sample-aligned (SI-SDR is meaningless, see spikes/RESULTS.md section 4), STOI of the vocoded output is high (0.82-0.97) but below 1 even for clean input (0.974).
- Per-bin and per-frame profile (`mech_D.py`, figures `mel_bin_profile`, `mel_example`): on the 28 middle-utterance rows the error is spread over speech and non-speech frames (env 0 dB: noisy 1.65/1.77, CleanMel 0.76/0.83, Vocos 0.85/0.88 nat on speech-dominated/low-energy half of frames), i.e. the residual is not just leaked noise in pauses.
- **Does Mel quality predict WER?** Pooled Spearman is high for the raw noisy input (0.67) mostly because both quantities scale with severity; within-condition (ranks taken inside each condition) it is much lower. Within a condition the rank correlation between Mel error and utterance WER is weak to moderate (0.1-0.3):

Spearman (test, noisy LibriSpeech conditions pooled; x = log-Mel L1 of this path's input to the clean Mel):

| recognizer | input | pooled rho [CI] | within-condition rho [CI] | n utt (units) |
|---|---|---|---|---|
| espnet | raw | 0.67 [0.60, 0.73] | 0.23 [0.14, 0.32] | 420 (28) |
| espnet | mel | 0.49 [0.39, 0.58] | 0.29 [0.15, 0.41] | 420 (28) |
| espnet | voc | 0.46 [0.36, 0.56] | 0.24 [0.11, 0.36] | 420 (28) |
| whisper | raw | 0.41 [0.32, 0.50] | 0.10 [-0.03, 0.23] | 420 (28) |
| whisper | voc | 0.51 [0.38, 0.61] | 0.22 [0.09, 0.34] | 420 (28) |

(ESPnet direct Mel within-condition rho = 0.29 [0.15, 0.41] vs 0.23 [0.14, 0.32] for the raw noisy Mel; the CIs overlap, so "restored-feature error predicts WER better than noisy-feature error" is NOT established here.) Figures: `figures/mel_distance.png` (Mel error per condition), `figures/mel_distance_vs_wer_all.png` (scatter): for restored Mel, WER saturates (>~80%) when the Mel error exceeds about 1.5 nat; below 1 nat the WER stays in a 5-60% band (per-utterance spread is large: Mel L1 is not a sufficient statistic for recognition).

## 6. Mechanism: the Mel log floor (observed; 28 LibriSpeech clean utterances = one per test speaker, 24 VBD clean utterances)
CleanMel clips the Mel at ln(1e-5) after peak-normalising the input to -3 dBFS (paper III-D, eps 1e-5; ESPnet's own front-end clips at 1e-10 on the unnormalised signal). After normalisation 27% of the clean-reference Mel cells of LibriSpeech and 41% of those of VBD sit exactly at the floor (`mech.json`, `frac_cells_at_floor_ref_and_cleanmel`) (VBD recordings are very quiet in pauses). Utterance-mean normalisation cancels a global gain but not a clipped floor: it changes the per-bin means and the dynamic range of quiet regions. Test on clean audio, same STFT/Mel/gain, only the floor changed:

| clean audio -> direct Mel into ESPnet | LibriSpeech (28 speakers) | VBD (24 utterances) |
|---|---|---|
| raw audio, recognizer's own front-end | 23.6 | 18.7 |
| CleanMel features, floor 1e-5 | 23.2 (diff to raw -0.4 [-2.0, +1.1]) | 23.1 (diff +4.4 [+1.5, +7.8]) |
| CleanMel-convention features, floor 1e-10 | 23.6 (word-identical to raw) | 18.7 (word-identical to raw) |

So (i) STFT/Mel/log conventions are exactly those of the recognizer (floor 1e-10 reproduces raw hypotheses word for word); (ii) the only measured incompatibility between CleanMel's output Mel and this recognizer is the clipping floor, visible on quiet recordings (+4.4 pp [1.5, 7.8] on 24 VBD utterances; 0 on LibriSpeech). Consequence for restoring features: an enhancement network trained with a floor learns to output the floor in quiet regions; a recognizer whose front-end has a different floor sees a systematic shift. Cheap fix (hypothesis, untested): re-floor the enhanced Mel to the recognizer's own floor/statistics, or fine-tune the backend on enhanced Mel as in the paper (Table IX).

## 7. Representative failure cases and noise types
Per noise type (MS-SNSD file family, env 0 and -5 dB pooled, test; WER % for the rows decoded; descriptive, 4-32 utterances per type, no CIs):

| noise type | ESPnet utt | ESPnet raw | direct Mel | Vocos | Whisper raw | Whisper Vocos | Mel L1 noisy -> CleanMel |
|---|---|---|---|---|---|---|---|
| AirConditioner | 32 | 61 | 37 | 39 | 11 | 9 | 1.89 -> 0.61 |
| AirportAnnouncements | 13 | 87 | 48 | 51 | 9 | 34 | 1.90 -> 1.28 |
| Babble | 32 | 115 | 45 | 45 | 26 | 18 | 2.00 -> 0.64 |
| CopyMachine | 4 | 82 | 32 | 36 | 9 | 12 | 2.17 -> 0.57 |
| Munching | 21 | 82 | 33 | 34 | 5 | 5 | 1.76 -> 0.90 |
| Neighbor | 25 | 115 | 70 | 73 | 53 | 50 | 1.85 -> 1.48 |
| ShuttingDoor | 30 | 55 | 24 | 26 | 1 | 2 | 1.57 -> 0.42 |
| Typing | 4 | 101 | 58 | 57 | 4 | 5 | 1.73 -> 1.08 |
| VacuumCleaner | 7 | 79 | 44 | 40 | 21 | 9 | 1.94 -> 0.72 |

Reading: stationary/machine noises (AirConditioner, ShuttingDoor, CopyMachine, Munching) are well restored (Mel error 1.6-2.2 -> 0.4-0.9 nat, direct-Mel WER 24-37%); **speech-like interferers (Neighbor, AirportAnnouncements, Babble) remain the hard case**: the Mel error stays high for Neighbor (1.85 -> 1.48) and Airport (1.90 -> 1.28), ESPnet direct WER 70% / 48%, and Whisper (a strong LM-driven recognizer) transcribes the interferer: Whisper raw WER on Neighbor is 53%.

Cases (full list with all paths: `data/gold/D/cases.md`, test split, ids = condition__utterance):
- *Fluent hallucination of the raw path (ESPnet):* `env_snr0__2300-131720-0027`: raw "and the south carolina educational radio network has won nationwide major contracts ..." (19 errors) vs CleanMel Mel "edison held that the electricity sold must be measured just like gas or water and he proceeded to develop a leader" (1 error). When acoustic evidence is destroyed, the char LM (weight 1.2) produces fluent but unrelated text; restored Mel gives it evidence back.
- *Direct worse than raw:* `env_snr0__6930-81414-0024`: REF "my tongue refused to articulate my power of speech left me"; raw 7 errors, direct Mel and Vocos both 12 errors ("in october these are not anticulated little by the hour of speech last month") - the restoration removed part of the target speech, both paths inherit it.
- *Direct worse than vocoder:* `vbdnoisy__p232_010` REF "people look but no one ever finds it": raw 8 errors, direct 5, Vocos 0 errors - consistent with the VBD floor effect on the direct path.
- *Whisper, Vocos worse than raw (hijack):* `env_snrm5__8463-287645-0000`: raw 1 error; CleanMel+Vocos output "may i have your attention please this is a 5 hour warning call for japan airlines": the airport announcement was kept and the target speech suppressed (the same pattern for `env_snrm5__3575-170457-0000`). Opposite direction also occurs: `env_snr0__3729-6852-0002` raw Whisper transcribed the background speech (23 errors) while Vocos recovered the target (5 errors). Net effect over the set is ~0, but the variance is large and driven by speech-like noise.
- *gnoise 0 dB, Whisper:* `gnoise_snr0__3575-170457-0025`: raw 0 errors, Vocos 13 errors ("again i fancy we have vinted an isopore ..."): Whisper reads through Gaussian noise but not through resynthesis artefacts.

## 8. Released-checkpoint ablations (experiment 2): map vs mask, S vs L, online vs offline
Same rows for every checkpoint, direct Mel -> ESPnet REVERB (beam 20 + LM): all 84 test utterances at env 0 dB and env -5 dB, and the 48 VBD noisy pairs; offline L-map is the main checkpoint (its rows come from the main run). WER % [95% CI]; paired difference against L-map on identical rows (speaker bootstrap; VBD utterance bootstrap, descriptive). "raw" = the same recognizer on the unprocessed audio.

| ckpt | cond | n utt | WER % [CI] | paired diff vs L-map pp [CI] |
|---|---|---|---|---|
| raw | env_snr0 | 84 | 72.2 [64.1, 80.6] | +37.0 [+30.2, +43.8] |
| L_map | env_snr0 | 84 | 35.2 [29.7, 41.0] | - |
| S_map | env_snr0 | 84 | 38.4 [33.6, 43.4] | +3.2 [+0.6, +5.7] |
| L_mask | env_snr0 | 84 | 34.8 [29.7, 40.2] | -0.3 [-2.7, +1.8] |
| S_mask | env_snr0 | 84 | 37.5 [32.4, 43.0] | +2.4 [-0.6, +4.9] |
| raw | env_snrm5 | 84 | 97.0 [88.5, 105.1] | +48.0 [+41.2, +54.9] |
| L_map | env_snrm5 | 84 | 49.0 [41.3, 57.2] | - |
| S_map | env_snrm5 | 84 | 56.9 [49.7, 64.7] | +7.9 [+4.6, +11.4] |
| L_mask | env_snrm5 | 84 | 52.4 [44.3, 61.6] | +3.4 [+0.1, +6.9] |
| S_mask | env_snrm5 | 84 | 57.1 [49.8, 65.2] | +8.1 [+3.9, +12.7] |
| raw | vbd_noisy | 48 | 28.7 [21.9, 36.2] | +3.7 [-2.3, +10.7] |
| L_map | vbd_noisy | 48 | 25.1 [19.8, 30.4] | - |
| S_map | vbd_noisy | 48 | 29.0 [23.5, 34.4] | +3.9 [+0.6, +7.8] |
| L_mask | vbd_noisy | 48 | 27.9 [22.4, 33.2] | +2.8 [+0.0, +5.7] |
| S_mask | vbd_noisy | 48 | 27.6 [22.2, 32.9] | +2.5 [+0.0, +5.2] |

S_mask - S_map (paired, pp): env 0 dB -0.9 [-3.8, +2.1]; env -5 dB +0.2 [-3.2, +3.8].

Mel quality of the same checkpoints (log-Mel L1 to the clean reference, per-bin mean removed; STOI of Vocos output, offline checkpoints only):

| ckpt | cond | n | Mel L1 noisy-in | Mel L1 enhanced | Mel L1 of Vocos | STOI Vocos | frames/s |
|---|---|---|---|---|---|---|---|
| L_map | env_snr0 | 84 | 1.738 | 0.645 | 0.725 | 0.906 | 125.1 |
| L_map | env_snrm5 | 84 | 1.935 | 0.983 | 1.036 | 0.819 | 125.1 |
| L_map | vbd_noisy | 48 | 1.095 | 0.285 | 0.389 | 0.954 | 125.2 |
| S_map | env_snr0 | 84 | 1.738 | 0.688 | 0.762 | 0.900 | 125.1 |
| S_map | env_snrm5 | 84 | 1.935 | 1.026 | 1.075 | 0.801 | 125.1 |
| S_map | vbd_noisy | 48 | 1.095 | 0.316 | 0.415 | 0.948 | 125.2 |
| L_mask | env_snr0 | 84 | 1.738 | 0.637 | 0.705 | 0.900 | 125.1 |
| L_mask | env_snrm5 | 84 | 1.935 | 1.012 | 1.050 | 0.810 | 125.1 |
| L_mask | vbd_noisy | 48 | 1.095 | 0.288 | 0.384 | 0.955 | 125.2 |
| S_mask | env_snr0 | 84 | 1.738 | 0.686 | 0.746 | 0.900 | 125.1 |
| S_mask | env_snrm5 | 84 | 1.935 | 1.019 | 1.051 | 0.822 | 125.1 |
| S_mask | vbd_noisy | 48 | 1.095 | 0.303 | 0.397 | 0.955 | 125.2 |


Observed:
- **Size (S vs L):** L is better than S in Mel error in every condition (e.g. env 0 dB 0.645 vs 0.688 nat, -5 dB 0.983 vs 1.026) and in WER, most clearly at the hardest conditions: env -5 dB S-map - L-map = +7.9 pp [4.6, 11.4], S-mask - L-mask about +4.7, VBD +3.9 [0.6, 7.8]; at env 0 dB the S-map gap is +3.2 [0.6, 5.7]. Direction as paper-reported (Table VI: S -> L lowers WER on every test set, e.g. CHiME-4 simu 12.5 -> 10.2 map, 11.9 -> 9.6 mask).
- **Map vs mask:** no reliable difference in this setup. L-mask - L-map = -0.3 pp [-2.7, 1.8] (env 0 dB), +3.4 [0.1, 6.9] (env -5 dB, mask worse), VBD +2.8 [0.0, 5.7] (mask worse); S-mask - S-map = -0.9 [-3.8, 2.1] and +0.2 [-3.2, 3.8]; Mel L1 differs by <= 0.03 nat. The paper reports mask slightly better for ASR (CHiME-4 simu: S 11.9 vs 12.5, L 9.6 vs 10.2; paper-reported); this is not reproduced here (inconclusive for S, opposite sign for L at -5 dB), but the backend differs (paper: backends trained/fine-tuned on the benchmark; here a mismatched recognizer) and the Mel-domain differences are tiny.
- **Online vs offline:** not evaluable here. The online S-map checkpoint emits 62.5 frames/s (hop 256, paper Sec. IV-B1), which is incompatible with both hop-128 recognizers (the paper also evaluates ASR only with offline CleanMel), and in this pipeline its Vocos outputs score below the unprocessed input on STOI (e.g. 0.59 vs 0.76 at env 0 dB), so its outputs are treated as a setup failure that was not debugged; no online claim is made.


## 9. Limitations, mechanistic summary and improvement ideas
**Mechanistic summary (observed unless marked).**
1. The benefit of feature restoration is real but recognizer dependent: it is large when the backend is acoustically fragile (REVERB Transformer: -34 pp pooled at 10..-5 dB; WenetSpeech Conformer on real noisy clips: -5.3 pp CER) and absent when the backend is already robust (Whisper-large-v3: +1.1 pp [-1.5, 3.7]; worse on Gaussian noise).
2. Skipping the vocoder is a small benefit (about 1 pp WER on REVERB, CI upper bound 2 pp; the vocoder path is +1.6 pp CER worse on the Mandarin real set, CI excluding 0), not a large one: the vocoder-only control on clean speech is ~0 for both recognizers, so the vocoder's cost arises only on top of enhanced Mel (its 0.22-0.26 nat round-trip error is small relative to the 0.4-1.0 nat residual enhancement error).
3. Direct features are a front-end contract: hop 128/n_fft 512/80 Slaney Mel/ln/floor/normalisation must match (it does for the two ESPnet models; the online CleanMel has hop 256 and cannot feed them; Whisper uses n_fft 400, hop 160, log10, 128 bins and cannot take it without lossy conversion). The log floor is the one convention that mattered.
4. Residual errors concentrate in speech-like interferers; stationary noise is nearly solved at the Mel level.
5. Larger CleanMel (L) is more robust than S at the lowest SNR and on VBD (Sec. 8); map vs mask is a small effect.

**Limitations.** Domain-mismatched ESPnet backend (clean WER 22%); no backend fine-tuned on enhanced Mel; one noise corpus (MS-SNSD) + Gaussian noise + one RIR set; 28 speakers; VBD only 2 speakers with VCTK-text references; Mandarin set: 80 utterances, unknown speakers, unverified CleanMel-training overlap, no clean reference (so no fraction-recovered figure) and no feature-pipeline control on that model - the global-MVN level restoration (-2 ln g) is unvalidated, although an error there would disadvantage the direct path; CleanMel+ not runnable; online checkpoint not evaluable (hop 256 incompatible with the recognizers; outputs below input STOI, treated as an undebugged setup failure); beam 20 everywhere for ESPnet (no beam sensitivity run); PESQ not computed; bootstrap CIs resample speakers/utterances only (no resampling over noise draws).

**Improvement ideas supported by the evidence.** (a) Match the floor: re-floor enhanced Mel at the recognizer's floor or train with its eps (Sec. 6); (b) condition-aware restoration: skip enhancement when the input is already clean or for strong recognizers (Whisper: no gain, gnoise harm; CleanMel on clean VBD hurt the direct path by 7 pp) - e.g. a SNR/confidence gate as in Track A; (c) fine-tune the backend on enhanced Mel (paper Table IX shows it helps, untested here) or train a Whisper-front-end Mel restorer (Whisper's own Mel config) to give Whisper a direct path; (d) target speech-like interferers: target-speaker conditioning, because stationary noise is already solved; (e) CleanMel+ (hypothesis, not tested): full-band temporal modelling should help exactly where CleanMel's frame-independent cross-band projection cannot use temporal context (non-stationary/speech-like interference), but the demo-page table itself shows mixed REVERB results (real far 3.3 -> 3.6), so the gain is not uniform.

**CleanMel+ conclusion (evidence-limited).** Demo page abstract: the cross-band linear projection (code: `CleanMelLayer.full = LinearGroup(...)`) is frame independent and "does not model how these patterns evolve over time"; CleanMel+ replaces it with a full-band bidirectional Mamba with an expandable hidden dimension. Reported (demo page, unverified): CHiME-4 simu/real WER 10.2/8.1 -> 9.1/7.0 (L), PESQ +0.02-0.07; mixed on REVERB/RealMAN. No code, checkpoint or paper was available, so nothing was reproduced and no architectural change was attempted.


## 10. What to understand deeply (reading list: paper sections, equations, code)
- CleanMel paper Sec. III-B (architecture; Fig. 2), Eq. 3-4 (mapping target, MAE), Eq. 5-7 (Mel ratio mask), Sec. III-D (normalisation: random peak gain -1..-6 dBFS offline, eps 1e-5), Sec. V-A/V-B (map vs mask), V-C/Fig. 5 (Mel vs linear frequency), V-E/Table VIII (vocoder effect on ASR), V-F/Table IX (joint fine-tuning: shows the backend can be adapted to enhanced Mel, which we did NOT do), Table VI (ASR).
- Code: `model/arch/cleanmel.py` (`CleanMelLayer`: `self.full = LinearGroup(...)` = the cross-band linear projection CleanMel+ replaces by full-band Mamba; `Mamba` narrow-band blocks), `model/io/stft.py` (`soxnorm`: peak gain and the |w|<=1 assertion; `LibrosaMelScale`: Slaney Mel with norm='slaney'; `TargetMel`: power 2, mel scale), `model/CleanMelTrainer_map.py` / `_mask.py` (`forward`, `safe_log`, `predict_step`), `model/vocos/offline/pretrained.py` (`forward(features, X_norm)` returns `audio / X_norm`: the vocoder output is at the ORIGINAL input level).
- ESPnet side: `networks/frontend/default_enh.py` (log-Mel frontend, replaced by the .npy), utterance mean normalisation (`normalize: utterance_mvn`: cancels a global level offset but NOT a clipped floor), char CTC/attention + char LM decoding (`decode.yaml`: beam 20, ctc 0.3, lm 1.2).
- Concepts: why the log floor matters when features are re-used by another recognizer; why a front-end mismatch (hop, n_fft, log base, Mel norm) forbids direct injection into Whisper; difference between SNR-recovery (signal fidelity) and ASR-recovery; paired speaker-clustered bootstrap.

## 11. Candid assessment of this track
- Scientific depth: good on the mechanism questions that could be tested cheaply (vocoder vs feature path, front-end/floor compatibility, which checkpoint/ablation direction), moderate on the "why": the claim that Mel restoration helps because Mel is compact is paper-reported and untested here; the Mel-error/WER relations are correlations on 28 speakers.
- Evidence quality: the REVERB-recognizer gains (-20 to -48 pp at 10..-5 dB) are large and clearly outside CIs, but the recognizer is domain-mismatched (clean WER 22%) and noise-augmented, so absolute WER is not informative; no jointly fine-tuned or CHiME-4 E-Branchformer backend was available (not published). The Whisper conclusions are firmer (n=84 test utterances) but are not a test of the direct-Mel idea (waveform only). VBD has 2 speakers and VCTK-text references: descriptive only.
- Not done: CleanMel+ (not released); the RealMAN corpus itself (not obtained; the Mandarin check uses the same public WenetSpeech Conformer on Voices-in-the-Wild-Bench real clips instead); online checkpoint ASR (hop 256 is incompatible with the hop-128 recognizer; paper also does not evaluate it); joint fine-tuning; PESQ (package not installable without a source build; STOI used).
- Reproducibility: all steps scripted; the VM environment recipe works (prebuilt mamba wheel), two deviations (HF mirror for the ESPnet model, assertion bypass for the reference Mel) are documented.
- Learning value: high - it exposes that "direct Mel" is a front-end contract (hop, n_fft, Mel norm, log base, floor, normalisation), and that ASR gains and spectral-error gains decouple depending on the recognizer.
