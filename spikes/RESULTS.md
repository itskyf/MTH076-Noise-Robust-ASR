# Feasibility spikes: results (round 1: 2026-11-29/30; round 2: 2026-11-30 overnight)

Everything here is a small exploratory sample (typically 8 utterances per condition, 20 real/benchmark utterances, 3-24 mixtures per overlap setting): differences of a few WER points are 1-5 words and **no result is statistically supported**. Labels used throughout: **observed** = measured here; **estimate** = not measured; **paper-reported** = taken from a paper/model card; **hypothesis** = proposed explanation not tested. No research question or central method is chosen here.

## 0. Where things are (index for other agents)
- This file (spikes/RESULTS.md) = results; spikes/NOTES.md = inspection notes (checkpoints, pins, blockers, API facts); spikes/INDEX.md = file map. Scripts: spikes/*.py|sh (each has a usage docstring). VM/env recipes: spikes/vm_setup.sh (round 1) and "Environment recipes" in NOTES.md (round 2).
- Data (git-ignored, regenerable): data/bronze (raw downloads, repos), data/silver (audio + manifests: manifest.jsonl, vbd/, real_vi/, ami/, sparselibrimix/, compound/, compound_single/, enh/, sep/, pixit/, unise_*/, cleanmel/, nemo_in/), data/gold (predictions + metrics: asr/, confoa/, w2v/, ms/, ms/metrics/, nemo/, nemo_local/, cleanmel/, robustger/, mega/), data/envs (isolated venvs), data/models (HF caches, NeMo checkpoints).
- Re-score everything from cached predictions: spikes/make_tables.py, spikes/ms_summary.py, spikes/run_ms_metrics.sh, spikes/mega_score.py, spikes/robustger_score.py, spikes/cleanmel_score.py.

## 1. Execution status (all items from the two task prompts)
| Item | Status | Evidence |
|---|---|---|
| Data prep (en/vi singles, mixtures, RIR/noise) | done (round 1) | prep_data.py |
| Whisper/PhoWhisper/PhoASR baselines | done | data/gold/asr |
| 2A ClearerVoice SE: MossFormerGAN16k, FRCRN16k, MossFormer2-48k | done (all three on synthetic en/vi, VBD, real vi) | section 6 |
| 2B Conf-OA + fixed-OA controls + ranking audit + entropy + level-matched | done | section 7 |
| Frame-level OA (Sec. 2.3) with Wav2Vec2-CTC | done (minimal, 56 utt) | section 7.4 |
| 2C CleanMel (mamba blocker, direct Mel -> ASR, Vocos -> Whisper) | **done** | section 4 |
| 2D UniSE restoration verification | done (diagnostics; chunking not user-configurable) | section 8 |
| 3A separation (MossFormer2-SS, PixIT, UniSE-ss) incl. new sets, SI-SDR, PixIT diagnosis | done | section 10 |
| 3B NeMo multitalker (VM 3090 + **local RTX 5060**) | done | section 10 |
| 4 RobustGER (NousResearch Llama-2-7b-hf + released adapters) | **done** (3 test sets) | section 5 |
| Real/benchmark data: real Vietnamese, VBD, AMI, SparseLibriMix, compound; CHiME-4 real | done; **CHiME-4 real not accessible** (LDC licence) | section 3 |
| Decoupled / clean-trained ASR (wav2vec2-base-100h, large-960h) | done | section 9 |
| Metrics: MeetEval cross-check, tcpWER, DER, tcpSemER, SI-SDR, vi normalisation audit | done | section 11 |
| audio.cpp confidence/timestamps | README + CLI inspected only (no ASR model run) | section 12 |
| Mega-ASR (Qwen3-ASR-1.7B vs LoRA vs router) | **done** | section 13 |
| ViASR real noisy Vietnamese | paper read; no accessible release found | section 14 |

## 2. Compute, precision, budget, cleanup
- Vast.ai instances (RTX 3090 24 GB for RobustGER/CleanMel/NeMo; RTX A4000 16 GB x2 for ClearerVoice, UniSE, ASR, Mega-ASR), all destroyed at the end; credit before/after is in section 15. Colab: L4/A100 requests returned "Service Unavailable" in round 1 and were not retried.
- Precision actually used (all runs): Whisper family, PhoASR, Qwen3-ASR/Mega-ASR (bf16, official wrapper default), RobustGER Llama-2 (bf16-true like the original Fabric default), NeMo multitalker (bf16 script default), wav2vec2 CTC (fp32), ClearerVoice SE/SS, UniSE, PixIT, CleanMel, ESPnet REVERB ASR (fp32; the asr_infer branch hard-codes fp16 autocast, which gave NaN encoder outputs on torch 2.10 and was disabled). Model/precision selections of round 1 were accepted by the user; round-2 additions (CleanMel, REVERB Transformer, Llama-2 mirror, wav2vec2, Mega-ASR) were run at the defaults listed here without per-model confirmation (standing instruction: routine decisions autonomous).
- The HF token was used locally (never printed). In round 1 it was copied to the first (now destroyed) VM at the user's request - **rotate it**. Round 2 sent no credentials to any VM. fnox.toml (age-encrypted, untracked) must not be committed.

## 3. Data provenance and verified characteristics (new sets)
| Set | Source / selection | n | Verified vs not verified |
|---|---|---|---|
| real_vi | HF g-group-ai-lab/vi-asr-tech-test (CC-BY-NC-4.0), test parquet, 508 utt, MP3 16 kHz mono. 15 lowest and 5 highest objective "proxy SNR" (90th-percentile frame level minus mean of quietest 10% frames; no ASR used), IDs in data/silver/real_vi/manifest.jsonl | 15 real_noisy + 5 real_clean_proxy | Card says "real-world speech" but has no noise labels: noise type, true SNR and recording provenance are **not verified**. The "clean" picks are mostly gated/near-silent clips (floor about -85 to -90 dBFS), not known-clean recordings. References: NFC lowercase, no punctuation, 495/508 contain Latin-script loanwords; some look phonetic/machine-like; transcript quality is unknown (baseline WER 30.9-41.8% on the "clean proxy" clips and 32.8-49.7% on the noisy ones) |
| VoiceBank-DEMAND test | HF JacobLinCool/VoiceBank-DEMAND-16k (CC-BY-4.0) one 132 MB test shard; sorted ids [::42][:20] (10 utt per speaker p232/p257) | 20 | Noisy+clean pairs verified (lag 0, equal length). Official transcripts unreachable (DataShare returned HTTP 403): references are VCTK text from HF sanchit-gandhi/vctk matched on speaker/utterance id (not the official testset_txt); one looks odd (p257_199). Noise type/SNR labels unavailable; measured pair SNR estimates cluster at about 0-2, 5-7, 10-12, 14-17 dB (about 1.5 dB under the nominal 2.5/7.5/12.5/17.5 - nominal values not verified from the release docs). Additive-mixture benchmark, not naturally noisy speech |
| AMI | ES2004a (in the scenario-only evaluation split ES2004/ES2014/IS1009/TS3003/TS3007 and in the BUT test list), single distant mic Array1-01 (not Mix-Headset), range-fetched; official manual annotations (ami_public_manual_1.6.2, word times are forced-alignment). 3 excerpts 44-50 s | single: 80.35-130.0 s (2 spk, overlap 4%); moderate: 541.3-588.25 s (4 spk, 19%); dense: 355.7-400.0 s (4 spk, 40%) | Channel is very quiet (RMS about -50 dBFS, noise floor about -60 dBFS). Excerpts chosen from annotation statistics only. Non-lexical vocalsounds are dropped from references (documented rule); no collar in RTTM/SegLST |
| SparseLibriMix | official repo commit 7ad4fe6 (MIT), unmodified make_mixtures.py on official metadata, LibriSpeech test-clean (already local); WHAM noise range-fetched (2 test noise files of an 18.19 GB zip): mix_0000001/2 at nominal overlap 0/20/60/100% (2-speaker) | 8 mixtures x 4 variants = 32 | Variants: official clean, official WHAM-noisy (measured SNR 0.1-6.6 dB), custom RIRS noise at 5 and 0 dB (labelled custom). Achieved overlap differs from nominal (nominal 1.0 -> 0.68 and 0.89). Official sources are loudness-normalised per sub-utterance (no SIR parameter; measured SIR -2.3 and +5.5 dB). WHAM licence not verified |
| compound (two-speaker) | built from the 24 synthetic mixtures: RWCP RIR per source (C50 < 15 dB), RIRS noise 5 dB, SIR -6/+6 dB, 50%/100% overlap | 8 | Achieved SIR over the overlap region can differ from target by up to 3.5 dB (target -6 -> -9.5); parameters per row in the manifest |
| compound_single (new) | 8 en + 8 vi clean utterances: RWCP reverb -> RIRS noise 0 dB -> 300-3400 Hz band-limit -> clip at 0.5 of peak (seed 2) | 16 | synthetic; every parameter in the manifest |
| CHiME-4 real | not obtained | - | Requires LDC2017S24 (CHiME-3) and a WSJ licence; only noise-only/annotation parts are public. Not attempted |
| Voices-in-the-Wild-Bench (for Mega-ASR) | repo example clips (8, en) + HF zhifeixie/Voices-in-the-Wild-Bench streamed, first 3 per split (16 splits x 3 = 48; all 48 turned out Chinese) | 56 | no outcome-based selection |

## 4. CleanMel (2C): runnable; direct enhanced-Mel ASR and vocoder path measured separately
**Runtime (observed).** CleanMel pins mamba_ssm==1.2.0.post1 (needs a CUDA source build). The maintained release state-spaces/mamba v2.3.2.post1 ships prebuilt cp313 wheels for torch 2.10 (cu12 and cu13); the cu12torch2.10 wheel installed into an isolated py3.13 + torch 2.10.0+cu128 venv on a Vast RTX 3090 and CleanMel's Mamba blocks (from mamba_ssm import Mamba, InferenceParams) imported and ran without any source build. The released checkpoints (offline_CleanMel_L_map.ckpt, Vocos offline) loaded and produced sensible Mel/waveforms (sanity evidence: ASR below); strict key-matching of the older-version checkpoint into the 2.x Mamba module was not separately asserted beyond "no load error".
Minimal compatibility patches (algorithm/checkpoints untouched): stub module for pesq (imported at load, only used by training metrics); T_co TypeVar for torch.utils.data.distributed (removed in torch>=2.10); extra pure-Python deps (encodec, tensorboard, onnxruntime, pystoi); upstream chunk_forward (inputs > 20 s) is broken (unpacks 2 of 3 return values, undefined attribute) so inputs are run full-length; for the asr_infer code: pytorch-wpe, hydra-core, opt-einsum, configargparse, setuptools(distutils), and the hard-coded fp16 autocast around frontend+normalisation (NaN encoder output on torch 2.10) is replaced by fp32. Everything in spikes/cleanmel_asr.py, patches listed in NOTES.md.

**Mel conventions verified (observed).** CleanMel output npy shape (80, N/128+1), e.g. (80, 1058) for 135 360 samples: 16 kHz, n_fft 512, hop 128 (125 frames/s), 80 Slaney mels, natural log, floor 1e-5 (observed minimum -11.6 = ln 1e-5). The ESPnet REVERB Transformer frontend (Zenodo 4441309) was confirmed from the loaded model: Stft n_fft 512/win 512/hop 128, LogMel 80 bins 0-8 kHz, natural log, utterance mean normalisation (norm_means=True, norm_vars=False), char tokens (65). Frame counts are identical, so the enhanced Mel replaces the frontend log-Mel exactly as in the asr_infer DefaultFrontend (only its dataset-specific path rules were bypassed). CleanMel peak-normalises its input to -3 dBFS; mean normalisation cancels a global log-level offset. Whisper uses n_fft 400/hop 160 (100 fps), log10, 128 bins for large-v3: direct Whisper input from CleanMel Mel is **not** compatible without lossy conversion and was not attempted (estimate). The paper's retrained CHiME-4 E-Branchformer (modified STFT) was not used (no REVERB/CHiME-4 data access).

**Direct Mel -> ESPnet REVERB Transformer (+char Transformer LM, beam 20, ctc 0.3, lm 1.2; WER %, same normaliser as the rest).** This recognizer was trained on WSJ-style read speech with RIR/noise augmentation, so its clean LibriSpeech WER (26.6%) is a domain-mismatch ceiling and must not be compared with Whisper numbers.
| condition (8 utt, 143 words; VBD 20 utt, 139 words) | raw audio | CleanMel Mel (direct) | CleanMel + Vocos wav (same ASR) |
|---|---|---|---|
| clean | 26.6 | 26.6 | 22.4 |
| noise -10 dB | 81.1 | 49.7 | 45.5 |
| noise -5 dB | 66.4 | 35.0 | 37.8 |
| noise 0 dB | 57.3 | 28.0 | 28.0 |
| noise 5 dB | 54.5 | 29.4 | 30.8 |
| noise 10 dB | 31.5 | 30.1 | 30.1 |
| reverb | 29.4 | 26.6 | 27.3 |
| VoiceBank-DEMAND | 38.8 | 36.7 | 24.5 |
Observed: at low SNR the direct Mel path lowers WER by 39% (-10 dB), 47% (-5 dB) and 51% (0 dB) relative for this noise-augmented recognizer; direct-Mel and vocoder paths are similar on the synthetic set and differ on VBD (36.7 vs 24.5, 20 utt). Files: data/gold/cleanmel/cm_asr_en.jsonl, cm_asr_en.metrics.json.

**CleanMel + Vocos -> Whisper (waveform reconstruction; a separate extra stage). WER %, pooled over the 56 utt per language.**
| backbone | raw all / low-SNR / -10 dB / reverb | CleanMel+Vocos all / low-SNR / -10 dB / reverb | MossFormerGAN16k (for reference) |
|---|---|---|---|
| Whisper-large-v3 en | 4.9 / 10.0 / 21.7 / 1.4 | 1.6 / 3.7 / 9.1 / 0.0 | 3.3 / 6.3 / 11.9 / 1.4 |
| Whisper-large-v3 vi | 13.9 / 19.7 / 26.3 / 9.7 | 12.5 / 17.4 / 24.3 / 8.9 | 13.3 / 18.9 / 29.1 / 10.1 |
| PhoWhisper-large vi | 12.0 / 16.3 / 22.3 / 10.1 | 10.5 / 13.9 / 19.4 / 7.3 | 11.6 / 16.5 / 25.1 / 8.9 |
VBD (Whisper large-v3, 20 utt): raw 1.4, CleanMel+Vocos 1.4. Real Vietnamese (20 utt) CleanMel+Vocos: lv3 33.3 (noisy) / 45.5 (clean-proxy) vs raw 32.8 / 34.5; PhoWhisper 45.9 / 40.0 vs 45.9 / 30.9; PhoASR-small 45.4 / 50.9 vs 49.7 / 41.8. So gains on synthetic Vietnamese noise did not transfer to the 15+5 real clips (observed; transcript quality unknown). CleanMel was trained for en/zh (HF tags); Vietnamese use is out-of-language (observed to run, not to be assumed valid). SI-SDR vs the clean reference on VBD is -18.9 dB for the Vocos output (vs noisy 8.2 dB): resynthesised audio is not sample/phase-aligned, so waveform SI-SDR is not a fidelity measure here while Whisper WER is unaffected (1.4%).
**Cost (observed, RTX 3090).** Predict loop 132 clips in 83 s (1.07 it/s); 20 real_vi clips 30.9 s wall including model load; total GPU memory 4.62 GB (NVML, incl. CUDA context); ESPnet decoding 5.4-5.9 s/utterance (beam 20 + LM), 1.74 GB torch peak. Mask-type checkpoints and the online models were not run.

## 5. RobustGER (4): trained released adapters run on the original method path
**Backbone/provenance (observed).** meta-llama/Llama-2-7b-hf returns 403 for the user's token, so NousResearch/Llama-2-7b-hf (ungated, ships the Llama 2 Community License text, same config.json architecture: hidden 4096, 32 layers, vocab 32000) was used. HF's LFS SHA-256 object ids of both safetensors shards and tokenizer.model are identical to those of the official meta-llama repo (read from the metadata API of both repos), and sha256sum of the downloaded files on the VM matched (4ec71fd53e99..., 41780b5dac32..., 9e556afd4421...). Authorization: use is under the Llama 2 Community License; no gated file was bypassed.
**Adapter compatibility (observed).** Backbone converted to Lit-GPT format with the repo's own copy_weights_hf_llama (227 tensors); the released adapters (chime4_adapter.pth, lf_adapter.pth; 270 keys each, 204 MB, zero keys overlapping the backbone) load with strict=True into the original lit_gpt/robust_ger.py model (all keys and shapes matched). Only the Fabric/lazy_load plumbing of inference/robust_ger.py was replaced; generate() is the repo's (temperature 0.2, top_k 1 = greedy, eos, +150 tokens), bf16 weights, emb_diff (20x384 SBERT N-best differences, precomputed in the released test files) consumed by ef_key/ef_value in layers >= 2, as in the paper's language-space denoising. No additional ASR run was needed.
**Results (WER %, Whisper top-1 hypothesis of the dataset vs RobustGER output vs best-of-5 oracle diagnostic; same EnglishTextNormalizer for all).**
| test file / adapter | n utt (words) | top-1 | best-of-5 oracle (diagnostic, uses refs) | RobustGER | improved / worse / same |
|---|---|---|---|---|---|
| test_chime4/test_real (chime4 adapter), first 10 | 10 (139) | 9.4 | 7.2 | 4.3 | 2 / 0 / 8 |
| test_chime4/test_real, first 60 | 60 (856) | 11.7 | 9.2 | 8.8 | 14 / 4 / 42 |
| test_lf/ACVacuum_0dB (lf adapter), first 10 | 10 (141) | 14.9 | 10.6 | 17.0 | 0 / 2 / 8 |
| test_lf/ACVacuum_0dB, all | 118 (2047) | 11.9 | 9.6 | 11.7 | 26 / 18 / 74 |
| test_lf/Babble_0dB, first 10 | 10 (141) | 31.9 | 30.5 | 34.8 | 1 / 4 / 5 |
| test_lf/Babble_0dB, all | 118 (2047) | 31.6 | 28.0 | 31.3 | 22 / 20 / 76 |
Observed: the corrected output is identical to the top-1 text for 40% (Babble), 52% (ACVacuum) and 67% (chime4 first 60) of utterances after normalisation, and leaves the error count unchanged for 63-70%; the sign of the effect differs between the 10-utterance pilots and the larger sets, so the 10-utterance pilots are uninformative. Gains on the full lf sets are small (0.2-0.3 points); the paper reports larger gains (paper-reported; its test conditions/normalisation not reproduced here). Cost (RTX 3090 24 GB): 13.2 GB torch peak, 0.7-0.8 s/utterance. Fits a 16 GB card only barely (estimate) and **not** an 8 GB card in bf16 (4-bit/8-bit not tried). The Gemma-4-E4B QAT + vLLM idea was not used: the adapters are LLaMA-adapters of hidden size 4096 trained against Llama-2 token ids, so another backbone would be a different (retrained) method. Files: data/gold/robustger/rg*_*.json, spikes/robustger_{convert,infer,score}.py.

## 6. Enhancement diagnostics (5.1): three ClearerVoice models + CleanMel, same ASR and decoding
Same decoding for every row (HF bf16, greedy, fixed language, no fallback). Pooled WER % over 8 utterances per condition (en/vi synthetic: 56 utterances; "low-SNR" = -10/-5/0 dB; UniSE only covers -10, 0 dB and reverb, so its "all" is over those 24 utterances and is not comparable to the other rows). Source: data/gold/asr/*.metrics.json and spikes/make_tables.py.
| backbone / front-end | all | low-SNR | -10 dB | reverb |
|---|---|---|---|---|
| lv3 en raw | 4.9 | 10.0 | 21.7 | 1.4 |
| lv3 en + MossFormerGAN16k | 3.3 | 6.3 | 11.9 | 1.4 |
| lv3 en + FRCRN16k | 3.0 | 6.1 | 10.5 | 0.0 |
| lv3 en + MossFormer2-48k | 4.4 | 10.3 | 27.3 | 0.0 |
| lv3 en + CleanMel+Vocos | 1.6 | 3.7 | 9.1 | 0.0 |
| lv3 vi raw | 13.9 | 19.7 | 26.3 | 9.7 |
| lv3 vi + GAN / FRCRN / MF2-48k / CleanMel | 13.3 / 13.2 / 14.9 / 12.5 | 18.9 / 18.8 / 20.5 / 17.4 | 29.1 / 27.5 / 29.6 / 24.3 | 10.1 / 10.5 / 10.9 / 8.9 |
| PhoWhisper-large vi raw | 12.0 | 16.3 | 22.3 | 10.1 |
| PhoWhisper + GAN / FRCRN / MF2-48k / CleanMel | 11.6 / 13.0 / 12.8 / 10.5 | 16.5 / 18.5 / 18.4 / 13.9 | 25.1 / 31.2 / 27.9 / 19.4 | 8.9 / 10.9 / 12.6 / 7.3 |
| PhoASR-whisper-small vi raw | 15.7 | 22.5 | 31.2 | 11.7 |
| PhoASR-small + GAN / FRCRN / MF2-48k | 14.2 / 14.1 / 15.2 | 18.9 / 19.4 / 22.0 | 28.7 / 30.4 / 31.6 | 11.3 / 13.8 / 13.8 |
Real/benchmark sets (pooled WER %):
| front-end | VBD (Whisper lv3, 20 utt) | real_noisy lv3 / PhoWhisper-L / PhoASR-S (15 utt) | real_clean_proxy lv3 / PhoWhisper-L / PhoASR-S (5 utt) |
|---|---|---|---|
| raw | 1.4 | 32.8 / 45.9 / 49.7 | 34.5 / 30.9 / 41.8 |
| MossFormerGAN16k | 2.2 | 30.1 / 47.5 / 45.4 | 30.9 / 32.7 / 29.1 |
| FRCRN16k | 2.9 | 33.3 / 47.5 / 48.1 | 34.5 / 30.9 / 41.8 |
| MossFormer2-48k | 3.6 | 43.7 / 43.2 / 45.4 | 36.4 / 30.9 / 34.5 |
| CleanMel+Vocos | 1.4 | 33.3 / 45.9 / 45.4 | 45.5 / 40.0 / 50.9 |
| UniSE | 10.1 | - | - |
Observed: (i) on synthetic English, the four enhancers differ a lot at -10 dB (MossFormer2-48k 27.3 is worse than raw 21.7; CleanMel 9.1 best); (ii) on VBD (low raw WER, 139 words) every enhancer is >= raw, i.e. no benefit for Whisper on this benchmark; SI-SDR vs clean improves 8.2 -> 18.5 (GAN) / 16.6 (FRCRN) / 18.9 (MF2-48k) dB, i.e. signal-level gain and ASR gain disagree; (iii) on the 20 real Vietnamese clips results are mixed and within a few words; (iv) Vietnamese synthetic gains are small and backbone-dependent. 48 kHz handling: 16 -> 48 -> 16 kHz resampling (soxr_hq) around MossFormer2-SE-48K; output lengths matched the input (0 mismatches for GAN/MF2-48k; FRCRN: 1 of 20 VBD outputs differed in length before trimming).
**Failure analysis, with the evidence level stated.** Error-type counts (S/D/I = substitutions/deletions/insertions, raw -> MossFormerGAN): vi PhoASR clean 15/2/0 -> 17/2/4; vi large-v3 -10 dB 54/8/3 -> 53/15/4; en large-v3 0 dB 3/1/1 -> 6/0/0. These are *measured recognition errors*. They do not by themselves show that the enhancer removed speech (deletions) or introduced artefacts (substitutions/insertions): no audio-energy, alignment or listening check was done, a single 8-utterance cell dominates each count, and the raw PhoASR output already garbles the same span ("Palestine") in the example, i.e. a decoder/OOV effect is possible. Hypothesis only: enhancement trades residual noise for distortion that changes what a robust recognizer decodes.
**Cost (observed).** MossFormerGAN 1.67 s/utt mean on the A4000 (torch peak 4.45 GB over the 112 clips, 1.51 GB over 40 clips - depends on clip length); FRCRN needs ClearerVoice's segmented decode (one-pass 10 s inference OOMs a 16 GB card, >15 GB; its segmented path also has an upstream indexing bug, patched by reshaping the model output, algorithm unchanged), 3.4 GB peak; MossFormer2-SE-48K 6.39 GB peak (barely fits 8 GB).

## 7. Conf-OA (5.2): fixed-weight controls, ranking audit, equation audit, frame-level OA
### 7.1 Controls (pooled WER %, Whisper-family backbones, MossFormerGAN16k as the enhancer; same decoding everywhere)
| set (n utt) | raw | enh | fixed raw-weight 0.25 | **fixed 0.5** | fixed 0.75 | level-matched 0.5 | **Conf-OA** | Conf-Switch | entropy-OA (exploratory) | oracle WER-OA (diag.) |
|---|---|---|---|---|---|---|---|---|---|---|
| en lv3 synthetic (56) | 4.9 | 3.3 | 2.6 | 3.0 | 4.3 | 2.7 | 3.0 | 3.3 | 3.1 | 2.0 |
| vi lv3 synthetic (56) | 13.9 | 13.3 | 11.2 | 12.2 | 13.2 | 11.7 | 12.3 | 11.9 | 12.2 | 11.6 |
| vi PhoWhisper-L synthetic (56) | 12.0 | 11.6 | 10.2 | 10.5 | 11.8 | 9.8 | 10.6 | 11.2 | 10.5 | 10.2 |
| vi PhoASR-S synthetic (56) | 15.7 | 14.2 | 12.8 | 14.3 | 14.9 | 13.6 | 12.9 | 12.6 | 13.0 | 12.5 |
| VBD en lv3 (20) | 1.4 | 2.2 | 2.2 | 2.2 | 2.2 | 2.2 | 2.2 | 2.2 | 2.2 | 1.4 |
| real vi lv3 (20) | 33.2 | 30.3 | 34.5 | 38.2 | 37.0 | 37.8 | 38.7 | 29.8 | 34.9 | 37.0 |
| real vi PhoWhisper-L (20) | 42.4 | 44.1 | 39.9 | 40.8 | 40.3 | 39.5 | 39.1 | 41.2 | 39.1 | 39.5 |
| real vi PhoASR-S (20) | 47.9 | 41.6 | 42.0 | 46.2 | 44.1 | 44.1 | 47.5 | 43.3 | 47.1 | 45.4 |
Observed: Conf-OA is **not distinguishable from fixed 0.5** on the synthetic English/PhoWhisper sets (3.0 vs 3.0; 10.6 vs 10.5), is better than fixed 0.5 on PhoASR-S (12.9 vs 14.3) and on real PhoWhisper (39.1 vs 40.8), and is worse than fixed 0.5 / raw on real lv3 (38.7 vs 38.2 / 33.2). A raw weight of 0.25 (more enhanced signal) is as good as or better than Conf-OA on 7 of 8 sets (exception: real PhoWhisper 39.9 vs 39.1). Level-matching the enhanced signal before the 0.5 fusion (amplitude control) lowers WER by 0.3-0.7 points on the four synthetic sets and by 0.4-2.1 points on the real-vi sets (VBD unchanged): amplitude differences (output/input RMS ratio 0.23-1.04, median 0.84-0.86) are a minor but non-zero factor. The oracle WER-OA is not an upper bound (it exceeds Conf-OA/raw on some sets: real lv3 37.0 vs raw 33.2) because it is a per-utterance weight heuristic from two WERs, not an optimum. The oracle and best-of-N numbers use references and are diagnostics only. Entropy confidence (Shannon, exp(-mean entropy)) behaves like Eq. 4 confidence (exploratory; not the paper's Tsallis formulation).
### 7.2 Fusion weights and per-utterance confidence ranking
Fusion weight S' (raw-signal weight, utterance level): quantiles min/q1/median/q3/max: en 0.400/0.494/0.498/0.501/0.544; vi lv3 0.457/0.490/0.496/0.502/0.527; PhoWhisper 0.468/0.496/0.499/0.501/0.515; PhoASR-S 0.458/0.490/0.496/0.499/0.532; VBD 0.477/0.489/0.492/0.496/0.509; real lv3 0.319/0.456/0.480/0.502/0.516; real PhoWhisper 0.447/0.475/0.499/0.514/0.566; real PhoASR 0.462/0.488/0.502/0.508/0.561. So S' is concentrated near 0.5 with rare outliers (mean 0.48-0.50 for the synthetic sets).
Does confidence rank the better hypothesis (raw vs enhanced)? Counts of utterances (ties reported separately):
| set | confidence correct | incorrect | error-tie (equal #errors, uninformative) | confidence-tie |
|---|---|---|---|---|
| en lv3 | 12 | 3 | 41 | 0 |
| vi lv3 | 29 | 4 | 23 | 0 |
| vi PhoWhisper | 16 | 5 | 35 | 0 |
| vi PhoASR-S | 31 | 7 | 18 | 0 |
| VBD | 0 | 1 | 19 | 0 |
| real vi lv3 / PhoWhisper / PhoASR-S | 7 / 8 / 7 | 3 / 4 / 8 | 10 / 8 / 5 | 0 |
Observed: where the two transcripts differ in error count, confidence picks the better one in 12/15, 29/33, 16/21, 31/38 synthetic cases and 22/37 real-vi cases (PhoASR-S on real clips: 7/15, near chance); entropy ranking is worse on vi lv3 (25/33) and real PhoASR (4/15).
### 7.3 Audit against the paper's equations
Eq. 3 (S' = c(y)/(c(y)+c(x_hat)), eps 1e-8), Eq. 1 (x_bar = S' y + (1-S') x_hat, no level normalisation), Eq. 6 (switch = argmax confidence) implemented exactly; Eq. 2 (WER-OA) only as an oracle diagnostic. Eq. 4 for Whisper: conf = sum_k T_k exp(avg_logprob_k)/sum_k T_k with openai-whisper's avg_logprob = sum of token log-probs (logits after suppression/timestamp rules) divided by (#text tokens + 1) = tokens including the EOT, i.e. one segment gives exp(mean log-prob incl. EOT). Our asr.py computes exactly that statistic from HF-generate processed scores; scored tokens were audited (text tokens + <|endoftext|> only; forced prefix excluded; stored in scored_tokens). **Deviation:** HF decoding here uses <|notimestamps|>; openai-whisper's default decodes timestamp tokens, which are then part of the average, and it uses temperature fallback. Re-decoding the 56 en utterances with timestamps on (spikes/conf_audit.py; the scored statistic is a global token mean and therefore only a **proxy** of Eq. 4 when K > 1; K > 1 for 16/56 raw and 13/56 enhanced utterances): texts differ for 29% of utterances, the raw-vs-enhanced switch decision agrees for 64% of utterances (descriptive cross-mode measure), mean S' is unchanged (0.496 vs 0.496), and ranking against each mode's own errors is 11 correct / 2 incorrect / 43 ties (vs 12/3/41 without timestamps). Token-weighted multi-segment aggregation (long-form audio) was not implemented; all utterances are <= 30 s.
### 7.4 Frame-level OA (paper Sec. 2.3 / 4.3) - minimal run
The paper does include a frame-level variant: per-frame confidence from a Wav2Vec2-CTC (Tsallis entropy q = 0.33 with exponential normalisation), frame-aligned S'_t, used in Eq. 3 per frame; its Table 4 (paper-reported, CHiME-4, MP-SENet/Demucs, Wav2Vec2) shows frame-level OA slightly worse than utterance-level (e.g. 25.30 vs 24.03 real). [Round-1 text claiming frame-level OA was out of scope was wrong and is corrected.] Implemented in spikes/w2v.py (NeMo's entropy_tsallis_exp formula; token confidence = min over greedy-CTC spans; utterance confidence = geometric mean, Eq. 5; frame weights expanded to 320 samples per frame). Observed (56 synthetic en utterances, MossFormerGAN16k):
| WER % | raw | enh | fixed 0.5 | utterance-OA (Eq. 5) | frame-OA | switch | mean S' (utt) |
|---|---|---|---|---|---|---|---|
| wav2vec2-large-960h | 15.7 | 4.2 | 9.2 | 5.7 | 5.6 | 4.5 | 0.40 |
| wav2vec2-base-100h | 26.9 | 8.9 | 18.5 | 12.1 | 12.6 | 8.9 | 0.36 |
Observed: for these non-robust recognizers enhancement helps a lot, confidence weighting (S' < 0.5, i.e. more weight on the enhanced signal) is much better than fixed 0.5, and frame-level is within 0.5 points of utterance-level (the within-utterance std of S'_t averages 0.10-0.13). The ordering utterance-OA vs frame-OA is not resolved at this sample size.

## 8. UniSE (5.3): verification and failure attribution
Pipeline verified against the official code: model/model.py test_step 'se' = 5 s chunks (hard-coded; no chunk option; matches the 5 s training cut), last chunk padded by 'wrap', each chunk divided by the whole-file peak, greedy autoregressive decoding, 16 kHz in/out, no context across chunks, output not rescaled; 'ss' = SE of the first 5 s as enrollment, then TSE (stream 1) and RTSE (stream 2) with that enrollment. Checkpoint loaded via the official trainer.test(ckpt_path=...) (PosixPath allow-listed for torch>=2.6 weights_only; the log reports two missing mel buffers, mel_transformer.spectrogram.window and mel_scale.fb, which are recomputed); task 'se' as in the official config; output lengths equal input lengths (RMS ratio 0.93 mean). Because chunking is not user-configurable, no alternative configuration was tested. Whisper large-v3 WER (en):
| input | raw | MossFormerGAN | UniSE |
|---|---|---|---|
| clean (8 utt) | 0.0 | 0.0 | 1.4 |
| -10 dB (8) | 21.7 | 11.9 | 46.9 |
| 0 dB (8) | 3.5 | 4.2 | 14.0 |
| reverb (8) | 1.4 | 1.4 | 5.6 |
| VoiceBank-DEMAND (20) | 1.4 | 2.2 | 10.1 |
Content-vs-ASR attribution (circumstantial, no listening possible): on the 24 UniSE outputs, Whisper and wav2vec2-large-960h share 14 identical wrong words (19% of the smaller error set, 79 and 72 wrong words) whereas on the raw audio of the same utterances they share 0 (18 and 50 wrong words). Example (-10 dB): reference "the hair was of brown yarn and hung down on her neck in several neat braids"; Whisper-on-UniSE "Nina marries a sow and yawing a ton down over her neck in the Sobel meat braids"; wav2vec2-on-UniSE "nean a merry as assal an yawin a tuned down ov her neck in his ovel meak braids" - two different architectures independently produce a shared phonetic string ("yawing/yawin a ton/tuned down over/ov her neck"), which suggests the restored audio itself carries altered phonetic content, not only a Whisper decoder artefact (hypothesis; not proven). For the weaker recognizers UniSE still helps at -10 dB (wav2vec2-large-960h 43.4 vs raw 49.7; base-100h 48.3 vs 59.4) but not versus the discriminative enhancers (GAN 17.5 for large-960h). Waveform SI-SDR vs the VBD clean reference is -15.7 dB (not aligned: max lag 701 samples), so it is not usable as a fidelity metric for UniSE. Cost: 24 utt in 71 s (about 3 s/utt) A4000; ss 8.5 s/mixture; about 4.4 GB GPU.

## 9. Decoupled / clean-trained recognizer (5.4)
Recognizers: wav2vec2-base-100h (fine-tuned on LibriSpeech train-clean-100 labels, pretrained on 960 h unlabeled LibriSpeech; model-card training protocol) and wav2vec2-large-960h (LibriSpeech 960 h labelled, clean+other), CTC, no LM, fp32; both are read-speech/clean-oriented and far smaller than Whisper (95M / 317M parameters vs 1.55B; Whisper: 680k h weakly supervised web audio, which includes noisy speech - not clean-trained; paper-reported). WER %, 56 synthetic en utterances (all conditions; "all"), 24 for UniSE:
| front-end | wav2vec2-base-100h | wav2vec2-large-960h | Whisper-large-v3 |
|---|---|---|---|
| raw (56) | 26.9 | 15.7 | 4.9 |
| MossFormerGAN16k (56) | 8.9 | 4.2 | 3.3 |
| the 24 utt (-10 dB, 0 dB, reverb): raw -> UniSE | 35.4 -> 25.2 | 23.1 -> 19.6 | 8.9 -> 22.1 (GAN 5.8) |
| VBD (20): raw -> UniSE | 17.3 -> 23.7 | 5.0 -> 18.7 | 1.4 -> 10.1 |
Observed: enhancement before a clean-read-speech recognizer gives large gains on synthetic noise (26.9 -> 8.9; 15.7 -> 4.2), much larger than for Whisper (4.9 -> 3.3), and in the frame/utterance OA experiment of 7.4 (mean S' below 0.5) the fused signal also beats the raw one. These cross-backbone differences confound training data, model size, architecture and decoding; they are **not** causal evidence about clean-vs-robust training. The VBD row shows the effect is not universal: for VBD every recognizer was worse after UniSE. Papers motivating the decoupled idea (Computer Speech & Language 2025 / arXiv 2503.17886, ESPnet fork) were not reproduced; no clean-only-trained checkpoint from those papers was found accessible, so wav2vec2-base-100h is the closest documented clean-label recognizer used (it is not their model).

## 10. Overlapping speech (6): systems, regimes, diagnostics
Systems: MossFormer2-SS-16K, UniSE-ss, PixIT (pyannote speech-separation-ami-1.0) - each followed by the same Whisper large-v3 - and NeMo multitalker-parakeet-streaming-0.6b-v1 + streaming Sortformer v2.1 (direct, speaker-attributed). cpWER here is the minimum-permutation concatenated WER (validated against MeetEval, section 11); the "single stream" row is cpWER of one unattributed transcript vs per-speaker references (a metric penalty for lack of attribution, not a recognition error rate). The separator rows share the recognizer; NeMo uses a different recognizer and its own diarizer (system-level comparison).
### 10.1 Original synthetic mixtures (clean, SIR 0 dB, 6 pairs per overlap; round 1) with new metrics
| cpWER % | 0% | 25% | 50% | 100% |
|---|---|---|---|---|
| single-stream Whisper | 76.7 | 76.7 | 71.8 | 53.9 |
| oracle isolated sources -> Whisper | 1.0 | 0.0 | 1.0 | 0.0 |
| MossFormer2-SS -> Whisper | 68.9 | 61.2 | 46.6 | 11.7 |
| UniSE-ss -> Whisper | 71.8 | 51.0 | 29.6 | 16.5 |
| PixIT -> Whisper | 1.0 | 1.5 | 3.9 | 56.8 |
| NeMo multitalker | 1.5 | 1.5 | 5.8 | 13.1 |
SI-SDRi (dB, permutation matched, whole mixture): MossFormer2-SS -5.7 / -3.6 / +1.1 / +18.9; PixIT +6.0 / +4.5 / +3.2 / -1.7; UniSE-ss about -20 to -25 (generative output, not sample/phase aligned: SI-SDR is not meaningful for it). PixIT output length is the input plus up to 7361 samples of padding (max over the 24 mixtures); cross-correlation lag of PixIT streams vs the mixture is within about +-120 samples in the 12 sessions inspected (alignment fine). Stream order differed from reference order in 15/24 (MossFormer2), 12/24 (PixIT), 9/24 (UniSE) sessions.
### 10.2 SparseLibriMix (official metadata; 2 mixtures per nominal overlap x 4 variants; cpWER %, pooled)
| system | clean | WHAM-noisy (official) | RIRS noise 5 dB (custom) | RIRS noise 0 dB (custom) |
|---|---|---|---|---|
| single-stream Whisper | 60.9 | 54.7 | 59.9 | 63.5 |
| oracle isolated sources -> Whisper | 6.2 | 6.2 | 6.2 | 6.2 |
| MossFormer2-SS -> Whisper | 28.1 | 33.3 | 39.6 | 34.9 |
| UniSE-ss -> Whisper | 44.3 | 57.8 | 49.0 | 54.7 |
| PixIT -> Whisper | 24.5 | 54.2 | 49.0 | 63.0 |
| NeMo multitalker | 19.8 | 42.2 | 25.5 | 34.4 |
| by nominal overlap | 0% | 20% | 60% | 100% |
| MossFormer2-SS | 60.9 | 32.8 | 25.5 | 16.7 |
| UniSE-ss | 53.6 | 44.3 | 49.5 | 58.3 |
| PixIT | 50.0 | 31.8 | 53.1 | 55.7 |
| NeMo multitalker | 21.9 | 31.2 | 20.8 | 47.9 |
(oracle floor 6.2% = 3 of 48 words per cell from reference/transcript mismatch on isolated sources.) NeMo produced **no output at all** for sparselibrimix/overlap100_clean/mix_0000002 (diarizer RTTM exists, no words); it is scored as all deletions (cpWER of overlap100_clean 60.4%). SIR is not a controlled parameter in the official data (measured -2.3 and +5.5 dB for the two mixtures), and only two utterance sets are used, so overlap and speaker/utterance content are confounded.
### 10.3 Compound corruption (8 two-speaker mixtures: reverberant sources + RIRS noise 5 dB + SIR +-6 dB; cpWER %)
| system | 50% / SIR -6 | 50% / SIR +6 | 100% / SIR -6 | 100% / SIR +6 |
|---|---|---|---|---|
| single-stream Whisper | 66.2 | 79.4 | 51.5 | 57.4 |
| oracle isolated reverberant sources -> Whisper | 4.4 | 2.9 | 2.9 | 0.0 |
| MossFormer2-SS | 32.4 | 48.5 | 26.5 | 26.5 |
| UniSE-ss | 52.9 | 72.1 | 86.8 | 44.1 |
| PixIT | 72.1 | 38.2 | 70.6 | 57.4 |
| NeMo multitalker | 25.0 | 86.8 | 45.6 | 26.5 |
Observed: the ranking changes between settings (e.g. NeMo 25.0 vs 86.8 at 50% overlap for SIR -6 vs +6; PixIT best only at 50%/+6); n = 1 mixture per cell (68 words). PixIT SI-SDR on these: mean -2.3 dB.
### 10.4 AMI (SDM Array1-01, ES2004a, 3 excerpts; cpWER %, 2-4 reference speakers)
| system | single (2 spk, 4% overlap) | moderate (4 spk, 19%) | dense (4 spk, 40%) |
|---|---|---|---|
| NeMo multitalker | 8.6 | 76.8 | 48.7 |
| PixIT -> Whisper | 71.6 | 78.8 | 78.7 |
| MossFormer2-SS (2 streams only) -> Whisper | 50.0 | 86.9 | 88.0 |
| UniSE-ss (2 streams only) -> Whisper | 81.9 | 92.9 | 93.3 |
The fixed two-stream separators cannot represent 4 speakers by construction; PixIT supports a variable count (max 3 local sources per chunk). All Whisper-based systems score poorly on this far-field, very quiet audio; no unseparated or oracle-source baseline was run for AMI, so recognizer vs separation errors are not attributed. The NeMo single excerpt has 8.6% cpWER but 28.1% DER (all MISS), the 4-speaker excerpts 60.8% / 39.5% DER.
### 10.5 PixIT full-overlap failure (diagnosis)
Observed: (a) On the synthetic mixtures PixIT's *diarization* looks fine: DER (collar 0.25 s, overlap included, energy-VAD derived reference) 5.4% / 5.1% / 5.6% / 6.8% at 0/25/50/100% overlap, two speakers detected with 2.5-6.3 s of diarized overlap in the 100% sessions (one session had 3 speakers). This does **not** generalise: on the official SparseLibriMix metadata PixIT's DER is 7.2-61.2% (clean variants 7.2-34.9%, overlap0_clean 34.9% with 29.2% miss; WHAM 38.8-44.1%; RIRS-noise 34.3-61.2%), on compound mixtures 24.4-63.4%, and on AMI 18.4 / 43.1 / 63.2% (single/moderate/dense; the AMI model is trained on AMI SDM), so diarization quality is itself condition-dependent (data/gold/ms/metrics/der_pixit_*.json). (b) At 100% overlap the returned sources are degenerate: in the 6 sessions one stream contains both speakers (SI-SDR between -13 and 0 dB, typically about -5 dB, against *each* reference) and the other stream is exactly zero (energy -120 dB; 3 output streams in one session, two of them zero). (c) The model itself separates inside a 5 s chunk: probing the segmentation/separation network directly (spikes/pixit_chunk_diag.py) on a 100%-overlap chunk gave local sources with SI-SDR +9.4 dB (vs speaker 1) and +9.6 dB (vs speaker 2) in the first session and +12.9 / +13.0 dB in the second (the local sources also carry arbitrary gain: +27 dB vs the mixture). (d) Forcing num_speakers=2 gives a non-silent second stream in 4 of 6 sessions but the matched SI-SDR stays between about -8 and +1 dB. Taken together (one chunk probe on 2 sessions and a 6-session forced-count test; raw outputs in data/gold/ms/pixit_diag.txt) this indicates, but does not prove, that the loss occurs after the network (global speaker clustering/stitching/activity masking in the pipeline) rather than in the separator. In the pipeline code sources are padded with zero "dummy" sources when fewer clusters than diarized speakers exist (speech_separation.py, near lines 618-626); that matches the silent stream but I did not instrument that step (hypothesis from code reading).
### 10.6 NeMo multitalker diagnostics
Speaker-count/diarizer: Sortformer max 4 speakers (max_num_of_spks=4); label sets per session are 2 for 2-speaker mixtures (in 14 of 16 SparseLibriMix conditions, including every clean one, the hypothesis has 5-6 speaker labels over the two sessions against 4 reference labels, i.e. spurious extra speaker labels (short turns) are common). DER (collar 0.25 s): SparseLibriMix official variants: clean 3.1-6.3%, WHAM 0.2-17.6%, custom RIRS noise 12.6-39.9% (false alarm dominates at low overlap, i.e. noise labelled as speech; miss dominates at 100% overlap); AMI 28.1 / 60.8 / 39.5%. Failure modes seen in transcripts: truncation of the shorter fully overlapped utterance ("We won't talk about her any more" - tail missing), repeated words in a 50% session, one session with no output; no duplicated-stream failures were quantified. Output transcripts and RTTMs: data/gold/nemo/*.seglst.json and *_rttm/.
### 10.7 Local GPU runs (RTX 5060 Laptop, 8 GB), measured
| model | script/options | torch allocated | total GPU (nvidia-smi peak, incl. context) | time |
|---|---|---|---|---|
| PixIT (fp32) | pixit_run.py auto speakers, 43 mixtures (0.4-13 s) + 3 AMI excerpts (45 s) | 2.33 GB (reserved 3.5 GB) | 3.80 GB | 0.28-1.05 s per short mixture, 7.2 s per 45 s excerpt |
| NeMo multitalker + Sortformer (bf16 default) | att_context_size [70,13], batch 1 | n/a | 5.78 GB | 24 mixtures 52 s wall, 32 sparselibrimix 21.6 s, 8 compound 17.5 s, 3 AMI 19.4 s (each including about 15 s model load) |
| Whisper-large-v3 (bf16) | asr.py | 3.35 GB | - | 0.34-0.68 s/utt |
Local NeMo transcripts reproduce the 3090 run closely (MeetEval cpWER on AMI dense/moderate/single: local 48.7 / 78.0 / 8.6 vs VM 48.7 / 77.0 / 8.6). Both fit comfortably on 8 GB.

## 11. Metric validation (7)
- cpWER (spikes/ms_metrics.py) vs MeetEval 0.4.3 (built from the PyPI sdist with the project's conda C++ compiler inside an isolated venv; no wheel exists for cp313): identical errors/lengths on 216 cached synthetic-mixture (session, system) pairs (not on AMI, where a one-word reference tokenisation difference exists) and on 7 edge cases (3 hyp streams vs 2 refs, 1 vs 2, empty stream, empty reference speaker, swapped order, 4 refs vs 2 hyps, all-empty hypothesis) -> data/gold/ms/meeteval_check.json. MeetEval needs a non-empty hypothesis segment per session (empty segment kept).
- tcpWER: computed with MeetEval from hypotheses carrying **actual** timestamps: NeMo SegLST (segment times from inference); Whisper-based systems use segment times from an energy VAD on the separated stream (Whisper's own timestamp decoding degraded: a stream with several seconds of leading silence returned "Thank you for watching!" and dropped the speech; PixIT overlap0 cpWER 1.0% -> 11.7% under return_timestamps=True, so it was not used). Reference times: official SparseLibriMix segments; known utterance spans for synthetic mixtures; AMI forced-alignment runs. Collars: 5 s and 1 s. With 4-8 s segments the 5 s collar is weakly informative (MeetEval warns that mean word length exceeds the collar): tcpWER@5s equals cpWER for NeMo on the synthetic, SparseLibriMix and compound sets but is a few points higher on AMI (NeMo 80.0 / 50.0 vs 77.0 / 48.7 for moderate/dense) and on some VAD-segmented Whisper hypotheses; tcpWER@1s is larger (NeMo synthetic: 4.4 / 10.2 / 10.2 / 19.4 at 0/25/50/100%). Results per hypothesis file: data/gold/ms/metrics/tcpwer_*.json.
- DER (pyannote.metrics): policy declared in der_eval.py - collar 0.25 s, overlap included, whole-file scoring region. References: official segments (SparseLibriMix), forced-alignment runs (AMI), and for synthetic mixtures an energy-VAD of each isolated source (a **derived** reference; it produces a constant 4-5% MISS even at 0% overlap, so DER values on synthetic mixtures carry that floor). data/gold/ms/metrics/der_*.json.
- tcpSemER: official popcornell/tcpsemer (pure-Python backend, sentence-transformers all-MiniLM-L6-v2, collar 5 s) on the NeMo AMI hypotheses: 8.00% (single), 61.20% (moderate), 32.17% (dense); corpus 32.85% (errors 119.59 / length 364). Compare MeetEval tcpWER@5s 8.6 / 80.0 / 50.0 (cpWER from my implementation: 8.6 / 76.8 / 48.7; MeetEval's own cpWER gives 8.6 / 77.0 / 48.7 - one reference-word-count difference, 100 vs 99 words, from tokenisation of the AMI reference text): semantic scoring is milder than WER on the harder excerpts. Not computed for other systems.
- SI-SDR/SI-SDRi: spikes/sisdr.py (permutation, trimmed/padded to the reference, lag reported but not corrected); not valid for generative outputs (UniSE) or vocoder resynthesis (CleanMel+Vocos: -18.9 dB vs the clean VBD reference while Whisper WER equals raw).
- Vietnamese text: Unicode NFC/NFD and tone-mark placement (hoa/hoa variants) have **no effect** on WER for the 336 cached Vietnamese hypotheses (all NFC; tone-placement-insensitive WER identical); numerals: references contain digits in 7 of 56 synthetic rows, hypotheses digits for lv3 (7) and PhoWhisper (4) but none for PhoASR (it spells numbers), so number formatting can shift WER by a few tokens; punctuation/casing removed by the normaliser. WER tokens are orthographic syllables (whitespace), not lexical words (compounds span 2+ tokens); CER is reported alongside WER in data/gold/asr/*.metrics.json (e.g. lv3 vi: WER 13.9 / CER 7.8; PhoWhisper 12.0 / 7.2; PhoASR 15.7 / 10.2). The real-vi references themselves (loanwords, phonetic-looking transcripts) are the larger uncertainty. Audit: spikes/vi_norm_audit.py.

## 12. audio.cpp integration check (8)
README (github.com/0xshug0/audio.cpp) lists server endpoints GET /health, GET /v1/models, POST /v1/audio/transcriptions, /v1/audio/transcriptions/details, /v1/audio/alignments, /v1/tasks/run, /v1/tasks/batch and ASR families (Qwen3-ASR, Parakeet-TDT 0.6B v3, nemotron_asr, canary, cohere_asr, voxtral_realtime, ...; no plain Whisper family); response schemas are not documented, and **no token log-probability, avg_logprob or confidence field is mentioned**. The local container image (docker.io/library/mth076-noise-robust-asr-audiocpp) CLI (cli --help) exposes --task asr|vad|diar|sep|align, --temperature, --num-beams, --language, --segments-out and --words-out (JSON; timing fields not verified) and no logprob/confidence option. No ASR model weights were run, so the real response fields are unverified. Conclusion for planning: Conf-OA's Whisper statistic (and Mega-ASR/RobustGER/NeMo flows) need native HF/NeMo interfaces; audio.cpp is usable for plain transcription/segment-timing experiments only until its detail endpoint is inspected with a model loaded.

## 13. Mega-ASR (new 12th candidate): inference-level comparison on the official Transformers path
**Setup (observed).** Official repo xzf-thu/Mega-ASR; checkpoint zhifeixie/Mega-ASR (Apache-2.0, ungated: Qwen3-ASR-1.7B 4.4 GB + mega-asr-merged LoRA 89 MB + audio_quality_router 4.5 MB). Isolated py3.13 venv on a Vast A4000 16 GB with torch 2.10.0 (as the repo requires), qwen-asr 0.0.6 (pins transformers 4.57.6), peft; HF datasets needed pyarrow/hub pins fixed separately. The three systems are the official wrapper's modes: base = infer_without_lora (Qwen3-ASR-1.7B), LoRA-always = infer_with_lora, routed = infer(return_route=True) with the router at its default threshold 0.5 (the vLLM entrypoint always applies LoRA and has no dynamic routing; not used). Greedy decoding, max_new_tokens 256, bf16, language forced from the item language (English/Vietnamese/Chinese). Metric: WER (en/vi, same normalisers as everywhere), CER (zh, punctuation removed). Per-utterance outputs and router decisions: data/gold/mega/mega_all.jsonl; table: spikes/mega_score.py.
**Language support (verify before interpreting Vietnamese).** Qwen3-ASR-1.7B supports Vietnamese (model-card language list of 30 languages + 22 Chinese dialects; paper-reported). Mega-ASR's adaptation (A2S-SFT) and router are released with HF language tags en and zh only; the Voices-in-the-Wild benchmark is zh+en. Vietnamese therefore tests an **out-of-training-language** LoRA and router; it is not a claim of Vietnamese support by Mega-ASR.
**Results (WER/CER %; n = utterances; "oracle-route" = best of base/LoRA per utterance using references, diagnostic only). Read the "routed" column as an *operational observation of the sequential-runtime run*, not as a pure router effect - see the router-vs-runtime paragraph below; the same router decisions applied offline to the two cached branches are listed there.**
| set (lang) | n | Qwen3-ASR base | Mega LoRA always | Mega routed | oracle-route | routed to LoRA | mean p(degraded) | Whisper-large-v3 (same utt, for reference) |
|---|---|---|---|---|---|---|---|---|
| synthetic en clean | 8 | 0.0 | 0.0 | 0.0 | 0.0 | 0/8 | 0.05 | 0.0 |
| synthetic en noise 5-10 dB | 16 | 0.7 | 0.0 | 0.0 | 0.0 | 12/16 | 0.75 | 1.4 |
| synthetic en low-SNR (-10/-5/0 dB) | 24 | 4.7 | 3.3 | 3.3 | 3.0 | 24/24 | 0.94 | 10.0 |
| synthetic en reverb | 8 | 1.4 | 1.4 | 1.4 | 1.4 | 5/8 | 0.65 | 1.4 |
| synthetic vi clean | 8 | 6.9 | 10.9 | 11.7 | 5.7 | 2/8 | 0.28 | 8.5 (PhoWhisper 6.5) |
| synthetic vi noise 5-10 dB | 16 | 8.7 | 12.3 | 12.8 | 7.3 | 11/16 | 0.69 | 9.9 (9.1) |
| synthetic vi low-SNR | 24 | 14.7 | 20.0 | 19.8 | 14.0 | 23/24 | 0.92 | 19.7 (16.3) |
| synthetic vi reverb | 8 | 8.5 | 10.9 | 10.5 | 7.7 | 6/8 | 0.66 | 9.7 (10.1) |
| VoiceBank-DEMAND en | 20 | 1.4 | 2.2 | 1.4 | 1.4 | 7/20 | 0.37 | 1.4 |
| real Vietnamese (all 20) | 20 | 26.5 | 32.8 | 27.3 | - | - | - | 33.2 (PhoWhisper 42.4, PhoASR-S 47.9) |
| - real_noisy / real_clean_proxy | 15 / 5 | 23.0 / 38.2 | 30.1 / 41.8 | 24.6 / 36.4 | 21.3 / 38.2 | 12/15, 0/5 | 0.77 / 0.05 | 32.8 / 34.5 |
| compound single-speaker en (reverb+noise 0 dB+band-limit+clip) | 8 | 18.2 | 14.0 | 14.0 | 13.3 | 8/8 | 0.96 | - |
| compound single-speaker vi | 8 | 21.1 | 21.1 | 21.1 | 17.4 | 8/8 | 0.96 | - |
| official bench examples en (8 clips, 8 categories) | 8 | 4.9 | 4.1 | 4.1 | - | 8/8 | 0.96 | - |
| official bench zh, real_* splits (3 per split) | 24 | 4.8 | 5.4 | 4.8 | - | 24/24 | 0.96 | - |
| official bench zh, syn_* splits (3 per split) | 24 | 9.8 | 7.4 | 7.4 | - | 24/24 | 0.96 | - |
Observed: (i) **English**: the LoRA lowers WER on noisy/compound inputs (low-SNR 4.7 -> 3.3, compound 18.2 -> 14.0, example clips 4.9 -> 4.1, zh syn splits 9.8 -> 7.4) and the router sends 24/24 low-SNR and 8/8 compound items to the LoRA but only 0/8 clean; it did not fire for all noisy 5-10 dB / reverb items (12/16, 5/8) and routed VBD 7/20 (no WER difference there). The base Qwen3-ASR-1.7B already beats Whisper-large-v3 on the low-SNR synthetic English (4.7 vs 10.0). (ii) **Vietnamese**: the LoRA is **worse** than the base on every Vietnamese set except a tie on the 8-clip compound set (clean 6.9 -> 10.9, low-SNR 14.7 -> 20.0, real_noisy 23.0 -> 30.1; compound 21.1 vs 21.1); the router (per its code AudioQualityRouter: a log-Mel audio-quality classifier that receives only the waveform, no language input) is therefore not language-aware and sent 23/24 Vietnamese low-SNR and 12/15 real_noisy items to the LoRA (routed 19.8 and 24.6, close to LoRA-always; offline-selected from the cached branches 20.0 and 26.8), and also 2/8 clean Vietnamese items (p(degraded) 0.95/0.91 on two clean clips). Of all 224 items the router chose the LoRA 174 times; the LoRA was better than the base on 28 of those and worse on 31 (item-level; remaining ties). The base Qwen3-ASR-1.7B on Vietnamese is competitive with or better than the Whisper-family models on these small sets (real_noisy 23.0 vs 32.8 / 45.9 / 49.7; synthetic low-SNR 14.7 vs 19.7 / 16.3 / 22.5), a baseline worth keeping. (iii) Benchmark samples are few (Chinese splits only from the HF stream) and individual categories flip in both directions (e.g. zh real_recording 11.9 -> 15.6; syn_recording 20.9 -> 2.3).
**Router decisions vs runtime effects (read-only follow-up on data/gold/mega/mega_all.jsonl; no rerun).** All 24 Chinese real_* items were routed to the LoRA, yet the routed transcript differs from the always-LoRA transcript for 4/24 (2/24 after the Chinese CER normalisation). Over all items: LoRA-routed items 174, routed text != always-LoRA text for 21 raw / 11 after normalisation; base-routed items 50, routed != base for 2 raw / 1 after normalisation. Because the run executes the modes sequentially on one wrapper (base pass, LoRA pass, routed pass; 63 mode switches in total) and the upstream LoRADeltaSwitch changes the weights in place (lora_switch.py: delta cast to the weight dtype, i.e. bf16, then weight.data.add_(delta, alpha=sign)), a switch need not restore the weights bit-exactly. **This is a hypothesis: the cause (weight-state drift, other bf16/kernel nondeterminism, or something else) was not tested.** Offline selection (apply each item's recorded router decision to the cached base or LoRA text) separates the two effects:
| set | n | routed->LoRA | actual-routed != offline (raw / normalised) | WER/CER actual routed | WER/CER offline-selected | base | LoRA-always |
|---|---|---|---|---|---|---|---|
| synthetic en | 56 | 41 | 3 / 1 | 1.6 | 1.6 | - | - |
| synthetic vi | 56 | 42 | 9 / 5 | 15.3 | 15.5 | - | - |
| VoiceBank-DEMAND en | 20 | 7 | 1 / 0 | 1.4 | 1.4 | 1.4 | 2.2 |
| real vi (20) | 20 | 12 | 4 / 4 | 27.3 | 29.4 | 26.5 | 32.8 |
| - real_noisy / real_clean_proxy | 15 / 5 | 12 / 0 | - | 24.6 / 36.4 | 26.8 / 38.2 | 23.0 / 38.2 | 30.1 / 41.8 |
| compound single en / vi | 8 / 8 | 8 / 8 | 1 / 0 (en) | 14.0 / 21.1 | 14.0 / 21.1 | 18.2 / 21.1 | 14.0 / 21.1 |
| bench examples en | 8 | 8 | 1 / 0 | 4.1 | 4.1 | 4.9 | 4.1 |
| bench zh (48) | 48 | 48 | 4 / 2 | 5.5 | 6.0 | - | - |
| - zh real_* (24) | 24 | 24 | 4 / 2 | 4.8 | 5.4 | 4.8 | 5.4 |
| - zh syn_* (24) | 24 | 24 | 0 / 0 | 7.4 | 7.4 | 9.8 | 7.4 |
Consequence: the gains of "routed" over always-LoRA on real Vietnamese (27.3 vs 32.8) and on zh real_* (4.8 vs 5.4; actual routed equals the base score although every item was routed to LoRA) are only partly explained by the router (offline-selected: 29.4 and 5.4). English/synthetic conclusions are unaffected (differences <= 0.6 points). A fresh-process replay of the routed pass, or a replay that re-materialises the weights after each switch, would test the numerical-state explanation; not run. Table column "offline-selected" is produced by spikes/mega_score.py.
Representative errors: en -10 dB "for a full hour he had paced up and down waiting but he could wait no longer": base "...but he waited too long", LoRA/routed correct; vi (noise 5 dB) reference "...sẽ nhắc tới xung đột biên giới điều palestine muốn..." - base "Hôm sau, theo dụ gọi gậy sẽ nhấp tới trung đông biên giới. Đều Baletina muốn..." vs LoRA "hầu sau theo dụ gọi gãy trẻ nhóc tới trung đông biên giới đều ba lạt tineo muốn..." (both wrong; the LoRA also drops punctuation/casing).
**Cost (observed, A4000 16 GB, 224 items = 1752 s of audio, three passes).** Official default (LoRA deltas kept on GPU, keep_delta_on_gpu=True): 9.9 GB after load, **10.07 GB torch peak, 10.94 GB total (nvidia-smi)** - does not fit 8 GB; RTF 0.178 (base) / 0.178 (LoRA) / 0.163 (routed); load 8.5 s; adapter switching 6-12 ms. With keep_delta_on_gpu=False (deltas on CPU) on the first 40 items: 3.88 GB torch peak, 4.75 GB total, outputs **identical** to the default run (120/120), but each LoRA<->base switch takes 1.3-1.7 s, so the routed pass RTF rises to 0.37 when items alternate (estimate for an 8 GB card: fits; the RTX 5060 itself was not run - 4.4 GB checkpoint not downloaded locally). Not tested: A2S-SFT / DG-WGPO training (out of scope), vLLM streaming path.

## 14. ViASR (PACLIC 2023): is real noisy Vietnamese accessible?
Observed from the paper (read PDF): ViASR = 4,276 human-annotated chunks (about 32 h; train 3,420 / test 856; <30 s) from finance-related YouTube videos (MP3 via moviepy, pydub chunks, transcripts annotated in Label Studio), 8 voice types across North/Central/South; **1,388 samples (32.46%) contain "interference audio": background music, ambient noise or reverberation from unfiltered microphone pickup**, and some multi-speaker audio - i.e. real recording-condition variability, but no noise labels or SNRs are described. Availability: the paper says it was "registered with Hugging Face" without giving a link; searches of the Hugging Face dataset API (viasr, ViASR, AISIA) and GitHub found no dataset with this name (only unrelated "vi-asr" sets such as g-group-ai-lab/vi-asr-*-test and ViASRQuantizationBench). Conclusion: **not readily accessible**; not downloaded. The G-Group vi-asr-tech-test set (section 3) was used instead as the real-Vietnamese sample, with the caveats listed there. Contacting the authors (corresponding author listed in the paper) would be the next step to obtain the data.

## 15. Resource summary (measured; GPU = nvidia-smi total unless "torch")
| workload | hardware | torch alloc | total GPU | time |
|---|---|---|---|---|
| Whisper-large-v3 bf16 | RTX 5060 8 GB | 3.35 GB | - | 0.34-0.68 s/utt |
| MossFormerGAN16k / FRCRN16k (segmented) / MossFormer2-48k | A4000 | 4.45 (or 1.5) / 3.4 / 6.39 GB | - | 1.67 s/utt (GAN) |
| UniSE se / ss | A4000 | - | about 4.4 GB | 3 s/utt / 8.5 s/mixture |
| PixIT | RTX 5060 | 2.33 GB | 3.80 GB | 0.3-1.1 s per short mixture |
| NeMo multitalker + Sortformer bf16 | RTX 5060 / RTX 3090 | - | 5.78 / 5.86 GB | 52 s for 24 mixtures (local, incl. load) |
| CleanMel L (offline) + Vocos | RTX 3090 | - | 4.62 GB | 1.07 clip/s; ESPnet REVERB decoding 5.4-5.9 s/utt, 1.74 GB |
| RobustGER Llama-2-7B bf16 + adapter | RTX 3090 24 GB | 13.2 GB | - | 0.7-0.8 s/utt |
| wav2vec2 large-960h / base-100h | A4000 | 1.28 / 0.46 GB | - | - |
| Mega-ASR (official default) | A4000 | 10.07 GB | 10.94 GB | RTF 0.18 |
| Mega-ASR (deltas on CPU) | A4000 | 3.88 GB | 4.75 GB | RTF 0.19 (0.37 when routing alternates) |
Cloud: Vast.ai instances RTX 3090 (RobustGER, CleanMel, NeMo, about 1.5 h) and two A4000 (ClearerVoice/UniSE/ASR/Mega-ASR, about 3.5 h); credit balances before/after are recorded in NOTES.md (cleanup log); all instances destroyed. Colab: not used in round 2.

## 16. Audit, corrections and open caveats
An adversarial read-only audit was run on the round-2 state (ARIS experiment-audit workflow, but with a **same-model-family reviewer**: the cross-model Codex MCP reviewer was unavailable, so this is not the cross-model audit the skill requires). Verdicts: ground-truth provenance WARN (derived DER reference, unofficial VBD transcripts, unlabelled real-vi provenance), score normalisation PASS, result-file existence FAIL because RESULTS.md was stale (fixed by this rewrite; 20 spot-checked numbers matched), dead code WARN, scope WARN. Concrete fixes made: stale blocker statements replaced; tcpWER/DER/MeetEval outputs now written to files (data/gold/ms/metrics/, spikes/run_ms_metrics.sh); mean S' ranges recomputed (0.484-0.505 on the synthetic sets, 0.32-0.57 per utterance); PixIT padding corrected to 7361 samples; precision table extended; causal language reduced (below); "oracle"/"diag." labels on every reference-using number. conf_audit.py was corrected after a user note (timestamp-mode ranking now uses the timestamp-mode transcripts' errors; label "proxy of Eq. 4 when K > 1").
Round-1 statements corrected here: (i) "frame-level OA is out of the paper's formulation" - wrong, see 7.4; (ii) "deletions show lost speech" / "enhanced audio produced inserted words" - not established, see section 6; (iii) "content hallucination" for UniSE and "hallucinated 'you'" for PixIT - the first is an interpretation (see section 8 for evidence level), the second was Whisper output on a near-silent stream; (iv) "never worse than the worse of raw/enhanced" for Conf-OA was already retracted.
Open caveats: n = 8 per synthetic cell; VBD references are VCTK text; real-vi transcript quality unknown; DER reference on synthetic mixtures is energy-VAD derived; 1-2 mixtures per cell in SparseLibriMix/compound and 3 AMI excerpts of one meeting; Vietnamese in CleanMel and the Mega-ASR LoRA is out-of-training-language; tcpSemER only for NeMo on AMI; the REVERB recognizer baseline is a domain-mismatched ESPnet model.

## 17. What the evidence supports for choosing a research direction (not a decision)
- Observation-addition: with a robust recognizer (Whisper family) the enhancer, not the confidence rule, drives the outcome; Conf-OA is within 0.5 point of a fixed 0.5 blend on 5 of 8 sets and a fixed 0.25 blend was as good or better on 7 of 8; with a non-robust CTC recognizer confidence weighting beats a fixed 0.5 blend (5.7 vs 9.2) but enhanced-only (4.2) and switching (4.5) are at least as good, i.e. the weighting mainly moves toward the enhanced signal. The comparison "which fusion rule, for which backbone, with which enhancer" is cheap to extend and under-determined by this sample.
- Enhancer choice is a first-order variable: for Whisper CleanMel(+Vocos) gave the largest gains on synthetic noise among the four enhancers compared (for the ESPnet recognizer only raw vs CleanMel was run), MossFormer2-48k hurt at -10 dB, and UniSE restoration changed the transcripts (possible content alteration, section 8); VBD/real-vi showed no benefit for Whisper.
- Waveform SI-SDR disagrees with ASR for resynthesising enhancers; ASR-level metrics are needed.
- Separation vs recognition: on the six clean synthetic sessions the separators fail in opposite regimes (PixIT good at partial overlap and lost at 100%; MossFormer2/UniSE good only at 100%). The pattern is not stable: on SparseLibriMix MossFormer2 is best at 100% overlap (16.7) but poor at 0% (60.9), UniSE is worst at 100% (58.3), PixIT is about 50% at 0% overlap, NeMo is best on clean and low-overlap variants (19.8-21.9) and mid-pack elsewhere; on compound mixtures the best system changes per cell (n = 1 each); on AMI NeMo is best. Overlap-aware selection among systems, or fixing the PixIT stitching step, remain testable directions but are under-determined by this sample.
- Robust learning (Mega-ASR): a LoRA+router on a strong base improves English noisy/compound inputs but harms out-of-language Vietnamese (routed-vs-fixed differences on real Vietnamese/Chinese are partly runtime effects of sequential LoRA switching, section 13), and the base Qwen3-ASR is a stronger Vietnamese baseline than the Whisper-family models tried; a language-aware router or Vietnamese adaptation is an open question (not tested here).
- Generative error correction: RobustGER's released adapters run, but the measured gains on the full test files were 0.2-2.9 points and pilot samples disagreed in sign; the original method requires a Llama-2-7B-class model (13 GB bf16).
- Data: no real noisy Vietnamese set with trusted references was obtained (real-vi labels uncertain; ViASR inaccessible); CHiME-4 real is licence-gated.


## Appendix A. Round-1 record (kept for traceability; statements corrected where marked)

## Model runtime / precision actually used (confirmation status)
| Model | Runtime | Precision | Confirmed by you before install? |
|---|---|---|---|
| Whisper-large-v3, PhoWhisper-large | HF Transformers 5.24.1, local RTX 5060 | bf16 | yes ("HF Transformers bf16 local") |
| PhoASR-whisper-small (added mid-session) | same wrapper | bf16 | **no** - treated as covered by the Whisper-family answer |
| MossFormerGAN_SE_16K | ClearerVoice source, Vast A4000 | fp32 | yes |
| MossFormer2_SS_16K | ClearerVoice source, Vast A4000 | fp32 | **no** (same package as the confirmed SE model; not separately asked) |
| UniSE (+BiCodec, wav2vec2-xlsr-53, WavLM-base+) | official `test.py`, Lightning, Vast A4000 | fp32 (script default, no autocast) | **no** |
| PixIT (pyannote speech-separation-ami-1.0, ECAPA embedding) | pyannote.audio 4.1.1, Vast A4000 | fp32 (default) | **no** (gated access then explicitly authorised, incl. token copy) |
| NeMo multitalker-parakeet-streaming-0.6b-v1 + Sortformer v2.1 | NeMo main, Vast A4000 | bf16 (official script default `precision=bf16`, `use_amp`) | **no** |
Please say if any of these should have been run differently.


### Round-1 blockers / deviations that still apply
## Blockers / deviations (concrete)
- Colab: `colab new --gpu L4|A100` returned "Service Unavailable"/timeouts (3 attempts). Used a Vast.ai RTX A4000 16 GB (~$0.098/h, ~1.5 h, instance destroyed; credit left ~$1.19) as instructed.
- MUSAN skipped (11 GB tar.gz, music first); noise = RIRS_NOISES point-source noises (30 clips). VIVOS skipped (FLEURS vi suffices). Real RWCP RIRs are 30-ch; channel 0 used.
- Env patches (isolated venvs on the VM, py3.13 + torch 2.15+cu132, no source builds):
  - ClearerVoice: package pins (numpy<2 etc.) bypassed by putting the source dir on PYTHONPATH + installing deps unpinned (+ `audioop-lts`).
  - UniSE: its code needs transformers<=4.52 (`LlamaModel._update_causal_mask`; README claims 4.57.1, which fails) -> pinned 4.52.4; checkpoint pickles a `PosixPath` -> allow-listed for torch>=2.6 `weights_only`.
  - PixIT: pyannote.audio 4.1.1 + speechbrain 1.1.2 mismatch -> removed 3 kwargs (`token`, `huggingface_cache_dir`, `revision`) and stringified `device` in `pyannote/audio/pipelines/speaker_verification.py` of the VM venv (embedding model unpinned). Gated pyannote repos loaded fine with your token (copied to the VM at your request; rotate it).
  - NeMo: PyPI nemo-toolkit 3.0.0 lacks the multitalker API; installed editable from GitHub main (`pip install -e .[asr]`, all wheels).
- Metrics: own cpWER (min-permutation) in `ms_metrics.py`; tcpWER/tcpsemer/meeteval not integrated. Single-stream WER is never compared with cpWER; the "mix_single" row is cpWER of one stream vs two refs (shows the cost of no attribution).

## Observed: single-speaker baselines (WER %, bf16, greedy, fixed language, no fallback)
Conditions: noise = RIRS point-source noise at given SNR; reverb = one real RWCP RIR per utterance. Peak GPU 3.35 GB (large-v3), ~0.35-0.7 s/utt on RTX 5060 8 GB.

| WER % | clean | 10 dB | 5 dB | 0 dB | -5 dB | -10 dB | reverb |
|---|---|---|---|---|---|---|---|
| en large-v3 raw | 0.0 | 1.4 | 1.4 | 3.5 | 4.9 | 21.7 | 1.4 |
| en large-v3 + MossFormerGAN | 0.0 | 1.4 | 1.4 | 4.2 | 2.8 | 11.9 | 1.4 |
| vi large-v3 raw | 8.5 | 8.5 | 11.3 | 15.0 | 17.8 | 26.3 | 9.7 |
| vi large-v3 + GAN | 7.7 | 7.3 | 11.3 | 14.2 | 13.4 | 29.1 | 10.1 |
| vi PhoWhisper-large raw | 6.5 | 8.5 | 9.7 | 13.4 | 13.4 | 22.3 | 10.1 |
| vi PhoWhisper-large + GAN | 6.9 | 8.5 | 7.7 | 12.6 | 11.7 | 25.1 | 8.9 |
| vi PhoASR-whisper-small raw | 6.9 | 10.1 | 13.4 | 18.2 | 18.2 | 31.2 | 11.7 |
| vi PhoASR-whisper-small + GAN | 9.3 | 10.1 | 11.7 | 14.6 | 13.4 | 28.7 | 11.3 |

Raw English large-v3 is near-saturated down to 0 dB on this synthetic set (a ceiling effect); Vietnamese has more headroom. Enhancement helps at low SNR in most rows but hurt in others (e.g. vi large-v3 and PhoWhisper at -10 dB; clean PhoASR 6.9 -> 9.3). Per-utterance outputs: `data/gold/asr/*.jsonl`.

**Does the enhancer add errors / remove speech? (per-utterance error types, raw -> enhanced; S/D/I = substitutions/deletions/insertions)** vi PhoASR-small clean: 15/2/0 -> 17/2/4 (the transcript of the enhanced audio contained inserted words, e.g. "...biên giới đều bi lép ti neo biên giới..." vs reference "...điều palestine muốn..."). vi large-v3 -10 dB: 54/8/3 -> 53/15/4 (deletions nearly double, substitutions flat - measured errors only, not shown to be lost speech). en large-v3 0 dB: 3/1/1 -> 6/0/0 (new content-word substitutions: "case"->"pulse", "cheerfully"->"chaffy", possibly enhancement artefacts - not verified - while a raw deletion/insertion disappeared). **Amplitude:** across all 112 GAN outputs the output/input RMS ratio ranges 0.23-1.04 (median 0.85), max output peak 0.97 (no clipping); length mismatches 0. **Cost:** enhancement 1.67 s/utt mean (A4000, incl. first-call warm-up); each Whisper-large-v3 decode ~0.35 s/utt, so Conf-OA = SE + 3 decodes (raw, enhanced, fused) per utterance (+1 for the oracle diagnostic).

## Observed: Conf-OA (same backend/decoding for raw, enhanced and fused audio)
Confidence = exp(mean token log-prob) over generated tokens incl. EOT; token audit confirmed only text tokens + `<|endoftext|>` are scored (`scored_tokens` stored). Fusion: S' = c(y)/(c(y)+c(x_hat)+1e-8), x_bar = S'y+(1-S')x_hat, no level normalisation; `rms_ratio` logged. Alignment: cross-correlation lag within +-100 ms = **0 samples for all 112 utterances**, lengths equal. Oracle WER-OA (Eq.2) is a diagnostic that uses references.

| WER % (en large-v3) | clean | 10 | 5 | 0 | -5 | -10 | reverb |
|---|---|---|---|---|---|---|---|
| raw | 0.0 | 1.4 | 1.4 | 3.5 | 4.9 | 21.7 | 1.4 |
| enhanced | 0.0 | 1.4 | 1.4 | 4.2 | 2.8 | 11.9 | 1.4 |
| Conf-OA | 0.0 | 1.4 | 1.4 | 3.5 | 2.1 | 11.2 | 1.4 |
| Conf-Switch | 0.0 | 1.4 | 1.4 | 2.8 | 0.7 | 15.4 | 1.4 |
| oracle WER-OA (diag.) | 0.0 | 1.4 | 1.4 | 2.1 | 0.7 | 7.0 | 1.4 |

Vietnamese (large-v3 / PhoWhisper-large / PhoASR-small), Conf-OA vs raw vs enhanced at -10/-5/0 dB: large-v3 25.1/13.4/12.6 vs 26.3/17.8/15.0 vs 29.1/13.4/14.2; PhoWhisper 20.2/12.6/8.1 vs 22.3/13.4/13.4 vs 25.1/11.7/12.6; PhoASR-small 23.1/12.6/14.6 vs 31.2/18.2/18.2 vs 28.7/13.4/14.6. Full tables: `data/gold/confoa/*.metrics.json`.
Notable: mean S' is ~0.5 in every condition (0.48-0.50): the confidences of raw and enhanced audio are close, so Conf-OA behaves almost like a 50/50 blend here; Conf-OA was worse than both raw and enhanced in a few rows (e.g. vi large-v3 reverb 10.5 vs 9.7/10.1; PhoWhisper 5 dB 10.1 vs 9.7/7.7) and better than both in others (e.g. en -5/-10 dB, PhoASR -10 dB); with 8 utterances per cell these are 1-5 word differences, i.e. anecdotal.

## Observed: generative restoration (UniSE, mode se, en large-v3, same utterances)
| WER % | -10 dB | 0 dB | reverb |
|---|---|---|---|
| raw | 21.7 | 3.5 | 1.4 |
| MossFormerGAN | 11.9 | 4.2 | 1.4 |
| UniSE | **46.9** | **14.0** | **5.6** |
Observed failure mode: transcript content changes (hallucination-like; evidence level discussed in section 8), e.g. -10 dB: "for a full hour he had paced up and down waiting..." -> "I'm going to have to go to the hospital. I'm going to have to go to th..."; "the hair was of brown yarn..." -> "Nina marries a sow and yawing a ton down over her neck...". Output 16 kHz, same length as input, RMS ratio 0.93. Cost: 24 utts in 71 s (~3 s/utt, 5 s chunks, greedy AR) on A4000; checkpoints ~3.2 GB.

## Observed: overlapping speech (24 LibriSpeech-mix mixtures, SIR 0 dB, en; cpWER %, per overlap ratio)
| System | 0% | 25% | 50% | 100% |
|---|---|---|---|---|
| Whisper large-v3 on mixture, single stream (no attribution) | 76.7 | 76.7 | 71.8 | 53.9 |
| Oracle: Whisper on the true isolated sources | 1.0 | 0.0 | 1.0 | 0.0 |
| ClearerVoice MossFormer2_SS_16K -> Whisper | 68.9 | 61.2 | 46.6 | 11.7 |
| UniSE ss -> Whisper | 71.8 | 51.0 | 29.6 | 16.5 |
| PixIT (pyannote speech-separation-ami-1.0) -> Whisper | 1.0 | 1.5 | 3.9 | 56.8 |
| NeMo multitalker-parakeet-streaming + Sortformer (direct SA-ASR) | 1.5 | 1.5 | 5.8 | 13.1 |
Controlled comparison: the separator rows (MossFormer2, UniSE, PixIT) all feed the same Whisper large-v3, so they differ only in the front end. The NeMo row uses a different backbone (Parakeet) and its own diarizer: a system-level comparison, not an ablation. All mixtures are synthetic, clean and at SIR 0 dB. Per-session speaker assignments (min-cpWER permutation + hypothesis streams) are saved in `data/gold/ms/{clearvoice_ss,pixit,unise_ss}.assignments.json` (`ms_rescore.py`); stream order differed from reference order in 15/24 (MossFormer2), 12/24 (PixIT), 9/24 (UniSE) sessions, so permutation-aware scoring matters. NeMo: `data/gold/nemo/mix.seglst.cpwer.json`.
Failure cases seen: MossFormer2-SS (trained on fully overlapped 2-mix) puts both sequential speakers in stream 1 and a fragment in stream 2 (0% overlap: "...tongue gold is the most common metal ... pliable" / "It is used for many purposes."); at 100% overlap PixIT returns the second talker in one stream and "you" (Whisper output on a near-silent stream) in the other; UniSE ss at 100% leaks words across streams ("Gold is thang. The tiresome product of a tireless tongue, often pliable."). NeMo/Sortformer: clean attributed transcripts for 0/25%; at 50% one session had merged/repeated words ("Product of the tireless tongue of Oz, and is used for ..."); at 100% overlap speaker attribution was correct in the three sessions inspected but the shorter utterance was truncated ("We won't talk about her any more" - tail "if you'd rather not we indeed" missing). PixIT output length is padded beyond the input (up to +7041 samples) - needs trimming before alignment-sensitive scoring.
Resources (observed, nvidia-smi/torch peak): MossFormerGAN 4.45 GB torch-alloc peak; MossFormer2-SS 0.45 GB, 1.6 s/mixture; PixIT 2.33 GB, 1.05 s/mixture; UniSE ss ~4.4 GB, 8.5 s/mixture (A4000); NeMo multitalker 5.9 GB total GPU use, 24 mixtures in 52 s (A4000). NeMo and PixIT were not tried on the local 8 GB GPU.


## Appendix B. Artifact paths
Code: spikes/*.py|sh (index in spikes/INDEX.md). Manifests: data/silver/manifest.jsonl (+ manifest_enh_*.jsonl), data/silver/{vbd,real_vi,ami,sparselibrimix,compound,compound_single}/manifest.jsonl, data/silver/nemo_in/*.jsonl, data/silver/mega_items.jsonl (on the VM; rebuilt by spikes/mega_items.py). Audio outputs: data/silver/enh/<model>/, data/silver/cleanmel/{wav,real_wav}/, data/silver/sep/, data/silver/pixit*/, data/silver/unise_*/, data/silver/vitw/ (VM only). Predictions/metrics: data/gold/asr, data/gold/confoa (raw/enh/fused decodes, controls, conf_audit), data/gold/w2v, data/gold/ms (+ metrics/, semer/), data/gold/nemo and nemo_local (SegLST + RTTM), data/gold/cleanmel, data/gold/robustger, data/gold/mega.

## 18. CleanMel motion feasibility (2026-12-12)

**Observed on Google Colab CPU.** Six Track D development utterances passed the renderer
checks. At 0 m/s, relative waveform RMSE against convolution by the frozen impulse response was
at most 5.9 × 10⁻¹¹. At 1.5 m/s, the 5 ms geometry grid differed from a samplewise grid by
at most 2.2 × 10⁻⁵ relative RMSE. Moving and static renderings differed by 0.35–0.46 relative
RMSE. Across 24 frozen poses, direct-to-reverberant ratio (DRR) was −1.82 to −1.55 dB and T20
(extrapolated to 60 dB) was 0.4495–0.4498 s.

The acoustic checks pass for this first-order reflection model. The aggregate waveform difference
checks that motion reaches the renderer. It measures neither ASR performance nor similarity to a
real moving-source recording. Run `python spikes/cleanmel_motion.py` from a Colab checkout with
the original Track D clean clips and manifest. The per-utterance checks are in
`data/gold/cleanmel/motion_spike.json`. The [Track D follow-up](../experiments/D_cleanmel/motion/RESULTS.md)
records the downstream test.

**Inference smoke on Colab T4.** The Track D offline L-map and ESPnet REVERB decoded
both raw audio and direct enhanced Mel for all 12 inputs from two development utterances.
The pilot checks coverage of the six conditions. The test split provides the estimate of gain.
