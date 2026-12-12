# Noise-Robust Automatic Speech Recognition

## Consolidated research landscape and catalog — 30 November 2026

**Scope:** acoustic noise, reverberation, competing speech, recording/channel mismatch and complementary sensory evidence. Language-agnostic research; Vietnamese is relevant to local literature and possible evaluation.

**Provenance and scope of audit:** This is the standalone consolidated landscape, integrating the 6 November 2026 search with the targeted 29 November reconciliation. All 75 earlier mapped works (F01–F24, R01–R51), six earlier survey/evaluation references, their substantive mechanism analysis, relationships, and quantitative protocol evidence are retained. The original search cutoff is not retroactively extended: only the additions and selected metadata were checked on 29 November. The 30 November revision expands existing Vietnam reference VN3 (PhoASR) using its paper and released model card; no wider search or inventory expansion was performed. No implementation was executed. The taxonomy is provisional; no earlier document is required.

**Inventory:** 83 mapped method/enabler records (24 foundations, 59 recent: 17 in 2024, 20 in 2025, 22 in 2026), nine survey/evaluation records, six supplementary architectural leads, one related repository-only record, and four Vietnam-related references. The latter three sets are not counted in the 83. VN3 includes the PhoASR public checkpoint as an implementation resource, not a separate paper. The eight mapped additions R52–R59 and evaluation addition B4 cover every formerly missing shortlist/survey-only paper. ClearerVoice-Studio and QuarkAudio are enabling resources, not evidence of a particular ASR method's superiority. Publication years follow final venue/volume when verified, otherwise preprint year. Status and tags for existing records are inherited unless explicitly corrected. No claim of exhaustive retrieval.

## 1. Problem space and provisional taxonomy

Separate three dimensions: **problem** (environmental additive noise, reverberation, competing speakers, channel shift, or combinations); **mechanism** (how the system preserves/extracts useful evidence, learns robustness, adapts, or resolves uncertainty); **intervention location/interface** (waveform, spectral/Mel features, latent states, recognizer parameters, token scores, hypotheses or output structure). The earlier five-direction map remains a navigational aid, not a final taxonomy or a ranking. Speaker attribution and overlapping-speech recognition require explicit output definitions. Noise, interference, reverberation and shift are not interchangeable. Enhancement and separation can share architectures but differ in target and output.

| Earlier direction | Mechanisms and important distinctions | Typical inference interface |
|---|---|---|
| D1 Recover/select acoustic evidence | Compensation/normalization; discriminative or generative enhancement/restoration; dereverberation; spatial filtering; blind separation, target speaker extraction, activity-guided selection; feature/latent repair; reliability-based routing/fusion | Audio/features/latents → processed evidence or individual source streams |
| D2 Learn robust recognition | Data augmentation and scalable training; invariant SSL; recognition-aware joint training; speaker-conditioned or direct multi-talker recognition and structured output objectives; specific error-mode training | Audio/features and learned state → token hypotheses, possibly multiple speakers |
| D3 Deployment adaptation | Offline supervised/unsupervised/PEFT; episodic or continual TTA; target-domain frontend learning | Target audio and optional labels → updated state → recognition |
| D4 Language/context | LM fusion, retrieval/phonetic constraints, rescoring, generative correction, output combination | Token scores/N-best/text/context → transcript or structured hypotheses |
| D5 Complementary sensory evidence | Visual cues, other genuinely available sensors, alignment, reliability, fusion, missing-modality handling | Audio plus measured auxiliary evidence → representations/transcript |

**Coverage flags for reassessment:** (i) D1 previously emphasized discriminative restoration and underrepresented generative waveform/codec-token processing; (ii) D1 and D2 previously underrepresented the difference between *separate then recognize* and *recognize multiple speakers directly*; (iii) speaker diarization, attribution, activity, segmentation, endpointing, output assembly, and uncertainty/confidence may cut across directions rather than constituting one new direction; (iv) compare audio-only versus added sensors under actual input availability, including mono/stereo and separate participant streams. Treat these as questions for review, not as a mandate to adopt any new taxonomy. Other candidate mechanisms may be discovered as necessary.

### Functional stage legend (retained for stable references)

| Direction | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|---|---|---|---|---|
| D1 | Analyze/normalize | Estimate nuisance/source/reliability cues | Recover/select | Reconcile observations/ASR interface |
| D2 | Construct corrupted views | Construct targets | Learn representations | Learn recognition/compatibility/output objectives |
| D3 | Receive target evidence | Build adaptation signal | Update scope | Manage persistence/reset |
| D4 | Obtain hypotheses/context | Align/restrict candidates | Score/condition/generate | Select/combine/constrain |
| D5 | Encode auxiliary evidence | Align streams/identities | Reliability and fusion | Degraded/missing modality handling |

Tags P = primary, S = explicitly studied secondary contribution; U = component used only. A frozen ASR loss for SE is not automatically recognizer training; a pretrained inference module or dynamic speaker conditioning is not necessarily target-domain parameter adaptation; language-model generation of **audio** tokens is not transcript correction. Joint learning and ensembles are compositions, not inherently new directions. Stage tags for additions are provisional synthesis from primary records.

### System interfaces and application distinctions

- Modular: mixture → enhancement/dereverberation/separation → ASR → optional speaker/time assembly. Waveform frontends are portable; feature/latent interfaces need matched dimensions and normalization. Target speaker extraction requires a genuine speaker cue or a mechanism to infer it.
- Direct multi-talker: mixture → learned speaker-aware recognition/output generation → multi-stream or serialized transcripts. Some systems mix direct ASR and separation. Speaker attribution is not automatically available from ordinary ASR.
- Robust training: clean/corrupted training views and optional targets → learned recognition state → inference. Training-only references are not inference evidence.
- TTA: target observations → objective → allowed update → decode → retain/reset. State/order, costs and leakage are important.
- Context: hypotheses/scores plus allowed contextual evidence → scoring/correction/combination → output. Fluent correction can change meaning.
- Multimodal: audio and measured sensors → alignment/reliability/fusion → recognition; evaluate missing/degraded modality and unequal-input comparisons separately.
- Batch versus streaming are deployment constraints across mechanisms, not taxonomy categories. Check look-ahead, chunk/context size, latency, real-time factor, memory, speaker tracking and long-recording behavior. With separate participant streams, alignment and crosstalk may be more relevant than blind separation.

## 1A. Mechanism analysis, stages and data interfaces

The five directions are a useful organization, not a canonical taxonomy. There is no universal SOTA: composed systems, frontend mismatch, modality failures and unseen-domain evaluation require protocol-specific comparisons. See S1–S3, B1–B3. Use cases below are engineering interpretations rather than verified commercial deployments. Stage IDs refer to functions, not layers; ordinary decoding is denoted X.decode and receives no contribution credit. The diagrams represent alternatives, not a mandatory sequence of every branch.

### D1 — Recover or select useful acoustic evidence

The target is recognition-useful evidence, not necessarily the best-sounding waveform. Removing interference may erase speech or introduce artifacts (F22, R34). Waveform, feature, latent, spatial and source-selection interfaces have distinct constraints.

| Subfamily | Mechanism, benefit and limitation | Entry points |
|---|---|---|
| Normalization / compensation | Nuisance-aware feature transforms without reconstructing clean waveform; low cost but assumptions about dynamics | F02, F03, F05 |
| Monaural waveform/spectral restoration | Estimate speech/mask or a generative trajectory or codec-token sequence; portable waveform interface; suppression/artifact and compute trade-offs | F01, F09, R01, R05, R21, R22, R52, R54–R56 |
| Dereverberation | Exploit delayed reflections/convolution rather than only additive noise; susceptible to room/source mismatch | F04, R18 |
| Multichannel spatial processing | Masks/spatial covariance and filters or joint channel mapping; requires synchronization and actual microphone geometry | F06, F23, R03, R36, R48 |
| Separation/extraction/activity selection | Infer sources or condition on speaker/activity; leakage, permutation, wrong-target and stitching errors | F08, R03, R04, R49, R53, R57 |
| Feature/latent recovery | Restore Mel or fixed encoder embedding; no unnecessary vocoder, but must match conventions and encoder identity | R17, R33, R45 |
| Observation fusion/routing | Preserve raw evidence or select/interpolate processed observations; confidence miscalibration and extra decoding costs | F22, R22, R34, R48 |

| Stage | Input → output | Alternatives |
|---|---|---|
| D1.1 Analyze/normalize | waveform/multichannel audio → STFT, Mel, cepstra or embeddings | fixed transforms and learned analysis; F02/F05; R17 |
| D1.2 Estimate source/nuisance/reliability cues | features + optional speaker/activity/geometry → masks, noise estimate, covariance, activity, degradation class or confidence | F06, R03, R22, R34 |
| D1.3 Recover/select | observation + cues → waveform/STFT, source/channel, Mel or latents | WPE F04, complex mapping F23, prior R18, pruning R21, flow R33, mixture constraints R19/R36/R51 |
| D1.4 Reconcile and match ASR interface | raw/recovered evidence and reliability → fused waveform or matched features/states → X.decode | OA F22/R34, direct Mel/optional vocoder R17, fixed encoder interface R33, embedding supervision R04/R35 |

```mermaid
flowchart TD
    obs["Waveform or multichannel audio"] --> analysis["D1.1 Analyze and normalize"]
    analysis --> cues["D1.2 Source and reliability cues"]
    cues --> restore["D1.3 Waveform or spectral recovery"]
    cues --> spatial["D1.3 Spatial or speaker selection"]
    analysis --> latent["D1.3 Mel or latent repair"]
    restore --> interface["D1.4 Fuse and match interface"]
    spatial --> interface
    latent --> interface
    obs -->|"Original observation"| interface
    interface --> decoder["X.decode Transcript"]
```

Spatial statistics help locate/filter sources; activity identifies when a person speaks. Joint separation/diarization (R03, R53) need not assume oracle activity. Recent work aligns frontend supervision with ASR/SSL (R02, R04, R35), reduces artifacts (R05), simulation mismatch through real mixtures/pseudo-supervision (R19, R20, R36, R51), moves to Mel/latent interfaces (R17, R33), or reduces unnecessary processing (R21, R22). Generative processing (R55, R56) additionally requires content-fidelity scrutiny. Paired clean signals, isolated sources, RIRs, clean encoder targets, close-talk pseudo-targets and transcripts used in training are not automatically available at test time. UltraM2M's frozen-ASR transcript loss is frontend supervision, not D2 or D4.

### D2 — Learn a recognizer that tolerates corruption

Learn content/decision functions less sensitive to nuisance variation; inference can remain a standard recognition graph, but training cost and augmentation distribution matter. Bigger models/data alone do not establish robustness to unseen compound corruptions or silence hallucinations (B1, R24, R38). Speaker invariance may be useful for single-target content but harmful to speaker-attributed recognition.

| Stage | Input → output | Alternatives |
|---|---|---|
| D2.1 Construct conditions/views | training waveform/features + noise/RIR/masks → clean/noisy/mixed views | F10 masking, F13 mixing, R07 scale, R38 compound simulation, R24 nonspeech |
| D2.2 Construct targets | clean speech/teacher/clusters/labels → units, embeddings, prototypes or transcripts | F11 quantized targets, F12 clusters, R06 acoustic pieces, R31 cross-modal teacher, R39 multilayer targets |
| D2.3 Learn representations | corrupted views + targets → encoder parameters/embeddings | F24 regression/contrastive, R06 clustering, R23 VIC, R31 corrupted prediction, R39 consistency |
| D2.4 Learn recognition/compatibility | embeddings + transcripts and optional SE/signal objectives → recognizer state, joint frontend or structured outputs | F14 weak supervision, F07/R01/R17/R37 joint criteria, R24 selective heads, R48 wearer-focused ASR, R58 speaker-conditioned direct recognition |

```mermaid
flowchart TD
    train["Training audio"] --> views["D2.1 Construct corrupted views"]
    train --> targets["D2.2 Teacher or unit targets"]
    views --> learn["D2.3 Representation learning"]
    targets --> learn
    labels["Training transcripts when used"] --> criterion["D2.4 Recognition or joint criterion"]
    learn --> criterion
    criterion --> state["Learned recognizer state"]
    test["Inference audio"] --> infer["X.decode Recognition"]
    state --> infer
```

Data-driven robustness (R07/R38) can use the same inference graph; invariance/self-distillation (R06/R23/R31/R39) often discards teachers/predictors at inference; ASR-aware joint optimization (R01/R17/R37) can preserve modular inference but couples training; targeted training (R24) addresses a specific failure rather than all corruptions. Label-free pretraining is not proof of label-free downstream ASR. A frozen ASR teacher guiding a separator remains D1 (R04); IRIS R37 explicitly studies end-to-end recognition fine-tuning. The D3 boundary is use of target deployment evidence/state. VN3 (PhoASR, §6) is an adjacent D2 data-curation/recognizer-training enabler: transcript reliability and linguistic coverage are distinct from controlled acoustic-noise robustness. Language-specific offline fine-tuning alone does not establish deployment-time adaptation. For overlapping speech distinguish separation followed by ASR (R57) from direct serialized/multi-stream speaker-aware ASR (R58, A1–A6); use S5/B4 to compare output and attribution assumptions, not just WER.

### D3 — Adapt to the deployment environment

Target audio from a device, room, customer or changing domain can reduce mismatch without full retraining, but pseudo-label errors, forgetting, latency and memory may increase. Parameter-efficient adaptation is not necessarily test-time adaptation.

| Mode | Target evidence and state | Examples |
|---|---|---|
| Offline supervised/PEFT | target audio/transcripts, full or adapter/prompt/LoRA updates before deployment | R10, R27, R32 |
| Offline unsupervised | unlabeled collection and pseudo-label/reliability objective | R08 |
| Episodic test-time | current unlabeled utterance, adapt/decode/reset | F15, F16, R40 |
| Continual test-time | ordered unlabeled stream, retained state and reset/model selection | R09, R25, R59 |
| Target-domain frontend learning | real target mixtures and weak/pseudo supervision before deployment; ASR can remain fixed | R19, R20, R36, R49, R51 |

| Stage | Input → output | Alternatives |
|---|---|---|
| D3.1 Receive target evidence | target waveform/features, optional labels and state → sample/buffer | R08/R27 collection, F15 utterance, R09/R25 stream, R19/R20 mixtures |
| D3.2 Build adaptation signal | hypotheses/scores/embeddings/pseudo-targets → objective and reliability | F15 entropy/class confusion, F16 sequence entropy, R08 token quality, R40 audio-text reward, R41 autoregressive entropy, R47 modality-gradient reliability |
| D3.3 Update scope | objective + state → updated parameters/adapters/prompts/statistics | R10 dual feature paths, R27/R32 prefix/LoRA, R26 zeroth-order, R40 model/prompt, R47 gradient surgery, R59 forward-only |
| D3.4 Manage persistence | adapted state and evidence → reset/retain/bank/next initialization | F15/R40 episodic reset, R09 fast/slow reset, R25 bank |

```mermaid
flowchart TD
    target["D3.1 Target audio and current state"] --> predict["Provisional hypotheses or embeddings"]
    predict --> signal["D3.2 Unsupervised adaptation signal"]
    signal --> update["D3.3 Update permitted parameters"]
    update --> decode["X.decode Adapted transcript"]
    update --> manage["D3.4 Retain, select, or reset state"]
    manage --> target
    source["Stored initial model"] --> manage
```

R08 improves pseudo-label quality; R09/R25 address state over time; R26 reduces update memory with accuracy trade-offs; R40/R41 change the signal/objective; R47 handles modality reliability; R59 adds forward-only prompt adaptation. Declare ordering, number of updates, reset schedule and checkpoint selection; no oracle domain boundaries or future test accuracy. CoBRA R46 and FM-Refiner R33 are fixed-parameter inference, not D3 merely because they change representations dynamically.

### D4 — Use language and context to resolve uncertainty

External linguistic/task evidence resolves uncertain hypotheses and helps terminology, names, commands and transcript consolidation. Fluency does not ensure acoustic faithfulness. Distractor entities or corrupted text hypotheses (R29/R43/R44) are not physical acoustic noise.

| Stage | Input → output | Alternatives |
|---|---|---|
| D4.1 Obtain hypotheses/context | token scores, lattice/N-best/text, speaker/time labels, vocabulary/dialogue → structured input | F18, F19, R12, R30 |
| D4.2 Align/restrict search | sequences/context lists → aligned words, speakers, entities, phonetic neighborhoods | F17 ROVER, R28 meeting alignment, R29 retrieval, R42 phonetic graph, R43 matching |
| D4.3 Score/condition/generate | acoustic/LM scores + candidates → token scores, sequence scores or generated correction | F18 LM fusion, R11 noise-conditioned GER, R16 visual GER, R42 MLM/LLM reranking, R44 gated biasing |
| D4.4 Select/combine/constrain | scores/alignment/corrections → final text, optional speaker/time labels | F17 voting, R28 combination, R42 restricted reranking, R50 output fusion |

```mermaid
flowchart TD
    hyp["D4.1 N-best, text, or token scores"] --> candidates["D4.2 Align or retrieve candidates"]
    context["Allowed vocabulary and dialogue context"] --> candidates
    candidates --> score["D4.3 LM or contextual scoring"]
    candidates --> generate["D4.3 Conditioned correction"]
    visual["Optional D5 visual embedding"] --> generate
    score --> select["D4.4 Select or combine"]
    generate --> select
    select --> text["Final transcript"]
```

Decode-time biasing (R43/R44) risks over-biasing and distractors; post-ASR GER (R11/R12/R16) risks losing acoustic faithfulness; retrieval/phonetic restriction (R29/R30/R42) makes candidates plausible before semantic ranking; output combination (R28/R50) must align differing segmentation/speaker labels. Rescoring selects existing candidates; generation may go outside N-best, so best-of-N oracle is not a universal bound on GER. Test-reference-derived entity lists or WER-based selection are privileged unless the task explicitly supplies the context. An internal autoregressive decoder alone is not D4.

### D5 — Add complementary sensory evidence

Lip motion and gaze can disambiguate masked speech, identity and conversational grouping. Extra sensors impose capture, alignment and compute costs; occlusion, blur, missing modalities and unseen domains must be evaluated (R14/R31/B3). A camera-equipped device does not establish camera input (R48 is audio-only).

| Stage | Input → output | Alternatives |
|---|---|---|
| D5.1 Encode evidence | mouth/face video or other measured sensor → embeddings/tracks/gaze | F20, R13, R15/R32, R50 |
| D5.2 Align streams/identities | time-indexed audio, video and tracks → synchronized or attention-aligned streams | frame-rate alignment, cross-attention, identity association; often inherited rather than novel |
| D5.3 Reliability/fusion | modality embeddings and quality → fused states, text scores or update weights | R31 corruption-aware SSL, R15/R32 gates, R45/R46 bottlenecks, R16 GER, R47 gradients |
| D5.4 Handle missing/degraded modalities | fused output and degradation flags → stable/fallback recognition | R14 dropout/modality handling, R31 joint corruption, R50 noisy/missing cues |

```mermaid
flowchart TD
    audio["Audio features"] --> align["D5.2 Align time and identity"]
    video["Video or auxiliary sensor"] --> encode["D5.1 Encode complementary evidence"]
    encode --> align
    align --> fusion["D5.3 Reliability and fusion"]
    quality["Corruption and missingness cues"] --> fusion
    fusion --> fallback["D5.4 Handle unavailable modalities"]
    fallback --> decode["X.decode AV transcript"]
    fusion --> correction["D4.3 Optional visually conditioned correction"]
```

Feature fusion, decoder cross-attention, bottleneck exchange and visual conditioning of text correction expose different interfaces. R13 addresses multilingual data scarcity; R14 audio reliance induced by dropout; R15/R32 pretrained ASR visual injection; R31 joint corruption; R45/R46 distinct bottleneck mechanisms; R47 update reliability; R49/R50 concurrent conversations. Training-only teacher modalities differ from video required at inference. The curated sensor evidence is predominantly audiovisual, a coverage limitation, not evidence against other sensors.

### Research evolution and convergence

| Transition | Mechanistic change and relationship |
|---|---|
| Spectral subtraction → feature compensation | F01 vs F02/F03/F05, historical architecture not universal direct lineage; feature compensation need not reconstruct speech |
| Spatial filtering → learned cues/source inference | F04/F06/F08/F09/F23/R03; identity/activity and spatial cues solve distinct questions |
| Frontend/backend coupling → joint objectives and selective interfaces | F07/R37 joint learning vs R04/R35/R51 frozen-loss supervision; recognition-derived loss does not imply adapted ASR |
| Simulated supervision → real mixtures/pseudo targets | R19/R36/R51 explicit M2M lineage; R20/R49 alternate close-talk pseudo-target route |
| Generic SSL → corruption-aware representations | F11–F13/F24/R06/R23/R31/R39; different data, losses and retained modules |
| Episodic → continual adaptation | F15/R09/R25 direct SUTA line; R40/R41/R47 new objectives/reliability; different state protocols |
| LM selection → structured/multimodal correction | F19→R11, F17→R28, R16 cross-direction bridge; candidate oracle differs from generated output |

Convergence means one stage uses evidence or supervision from another, not that functional stages disappear. Joint training and ensembles are compositions, not separate taxonomy directions.

### Practical application and reading map

| Application | Mechanism / starting papers | Constraint |
|---|---|---|
| Existing single-mic waveform-only ASR | D1.3–1.4, F22/R21/R34/R54 | feature/latent access may be unavailable; E3 illustrates enhancement harm |
| Recognizer with feature/encoder access | R17/R33/R35 | scale, frame rate, feature dimension and encoder identity |
| Array in car/robot/smart speaker | F06/R03/R36/R48 | synchronization/geometry and competing speakers |
| Meeting/overlap | F08/F23/R03/R28/R37/R53/R57/R58, S3/S5/B4 | output assignment, timing, leakage and meeting metrics |
| One factory/customer environment | R08/R10/R19/R20/R27 | target labels and data availability |
| Changing domains/long-running stream | F15/F16/R09/R25/R41/R59 | sample order, update cost, resets and error accumulation |
| Domain terminology | R29/R30/R42–R44 | false corrections to names, numbers, negation; entity metrics |
| Camera-equipped kiosk/AV call | R13–R16/R31/R45/R46 | degraded/missing streams, unseen conditions and extra inputs |
| Concurrent conversations with video | R49/R50 | clustering and transcription are separate outputs |
| Vietnamese voice processing | all mechanisms; VN1–VN4; VN3 PhoASR-whisper-small as an additional fixed ASR backend for demo/ablation | English results or Vietnamese L1 English are not Vietnamese-language SOTA; validate the backend under matched noise conditions |


## 2. Unified paper × direction × stage catalog

One row per work; links to primary records carry full bibliographic metadata. Existing IDs and credited P/S tags are retained. Full titles and supplied author lists are included for the 75 inherited records; additional records retain linked source metadata. Relationship statements distinguish explicit extension/reuse, comparison and architectural synthesis; no duplicate preprint/publication rows. Shortlist and survey-only labels are consolidated in §3 rather than repeated in this catalog.

### Foundations and pre-2024 antecedents (24)

| ID | Paper / primary source | Year · venue | Contribution tags / stages | Mechanism |
|---|---|---|---|---|
| F01 | [Suppression of Acoustic Noise in Speech Using Spectral Subtraction](https://doi.org/10.1109/TASSP.1979.1163209). *Steven F. Boll* | 1979 TASSP | D1 P: 1.2,1.3 | Estimate and subtract noise spectrum. Stationary noise estimated during nonspeech; classical spectral denoising ancestor, not a claimed direct parent of every frontend. |
| F02 | [RASTA Processing of Speech](https://www.ee.columbia.edu/~dpwe/papers/HermM94-rasta.pdf). *Hynek Hermansky; Nelson Morgan* | 1994 TSAP | D1 P: 1.1 | Spectral trajectory filtering. Historical feature-normalization alternative to clean-signal reconstruction; suppresses slowly varying channel effects. |
| F03 | [A Vector Taylor Series Approach for Environment-Independent Speech Recognition](https://www.cs.cmu.edu/~robust/Papers/papers.html). *Pedro J. Moreno; Bhiksha Raj; Richard M. Stern* | 1996 ICASSP | D1 P: 1.1,1.2 | Nonlinear nuisance compensation. Explicit environmental nuisance modeling, architectural comparison with learned compensation. |
| F04 | [Speech Dereverberation Based on Variance-Normalized Delayed Linear Prediction](https://www.rd.ntt/cs/team_project/media/signal/wpe/references.html). *Tomohiro Nakatani; Takuya Yoshioka; Keisuke Kinoshita; Masato Miyoshi; Biing-Hwang Juang* | 2010 TASLP | D1 P: 1.2,1.3 | WPE/NDLP late-reverberation prediction. Predict delayed STFT reflections with variance-normalized errors; statistical foundation distinct from additive denoising. |
| F05 | [Power-Normalized Cepstral Coefficients (PNCC) for Robust Speech Recognition](https://research.google/pubs/power-normalized-cepstral-coefficients-pncc-for-robust-speech-recognition/). *Chanwoo Kim; Richard M. Stern* | 2016 TASLP | D1 P: 1.1 | Auditory power normalization. Auditory-inspired temporal processing; feature-domain alternative to waveform restoration. |
| F06 | [Neural Network Based Spectral Mask Estimation for Acoustic Beamforming](https://doi.org/10.1109/ICASSP.2016.7471664). *Jahn Heymann; Lukas Drude; Reinhold Haeb-Umbach* | 2016 ICASSP | D1 P: 1.2,1.3 | Mask-informed spatial covariance/beamforming. Hybrid learned masks and statistical spatial filtering. |
| F07 | [A Joint Training Framework for Robust Automatic Speech Recognition](https://zqwang7.github.io/publications/taslp2016.pdf). *Zhong-Qiu Wang; DeLiang Wang* | 2016 TASLP | D1 P: 1.3; D2 P: 2.4 | Joint separation/ASR. Jointly optimize separation and acoustic recognition; cited historical antecedent of joint SE–ASR. |
| F08 | [Permutation Invariant Training of Deep Models for Speaker-Independent Multi-Talker Speech Separation](https://doi.org/10.1109/ICASSP.2017.7952154). *Dong Yu; Morten Kolbæk; Zheng-Hua Tan; Jesper Jensen* | 2017 ICASSP | D1 P: 1.3 | Output/reference assignment. GPIT R04 explicitly modifies PIT; separator training alone is not D2. |
| F09 | [Conv-TasNet: Surpassing Ideal Time–Frequency Magnitude Masking for Speech Separation](https://doi.org/10.1109/TASLP.2019.2915167). *Yi Luo; Nima Mesgarani* · [arXiv](https://arxiv.org/abs/1809.07454) | 2019 TASLP | D1 P: 1.1,1.3 | Time-domain separation. Learn time-domain analysis/masking/synthesis; baseline in R33, not its direct parent. |
| F10 | [SpecAugment: A Simple Data Augmentation Method for Automatic Speech Recognition](https://doi.org/10.21437/Interspeech.2019-2680). *Daniel S. Park; William Chan; Yu Zhang; Chung-Cheng Chiu; Barret Zoph; Ekin D. Cubuk; Quoc V. Le* · [Proceedings](https://www.isca-archive.org/interspeech_2019/park19e_interspeech.html) | 2019 Interspeech | D2 P: 2.1,2.4 | Feature augmentation. Time/frequency masking and time warping; augmentation enabler, not guarantee against physical noise. |
| F11 | [wav2vec 2.0: A Framework for Self-Supervised Learning of Speech Representations](https://proceedings.neurips.cc/paper_files/paper/2020/hash/92d1e1eb1cd6f9fba3227870bb6d7f07-Abstract.html). *Alexei Baevski; Yuhao Zhou; Abdelrahman Mohamed; Michael Auli* | 2020 NeurIPS | D2 P: 2.2,2.3 | Contrastive SSL enabler. Masked latent contrastive pretraining then ASR fine-tuning; backbone, not universal robustness evidence. |
| F12 | [HuBERT: Self-Supervised Speech Representation Learning by Masked Prediction of Hidden Units](https://arxiv.org/abs/2106.07447). *Wei-Ning Hsu; Benjamin Bolte; Yao-Hung Hubert Tsai; Kushal Lakhotia; Abdelrahman Mohamed* | 2021 TASLP | D2 P: 2.2,2.3 | Masked hidden-unit prediction. Clustered hidden-unit targets; explicit basis of R23. |
| F13 | [WavLM: Large-Scale Self-Supervised Pre-Training for Full Stack Speech Processing](https://doi.org/10.1109/JSTSP.2022.3188113). *Sanyuan Chen; Chengyi Wang; Zhengyang Chen; Yu Wu; Shujie Liu; Zhuo Chen; Jinyu Li; Naoyuki Kanda; Takuya Yoshioka; Xiong Xiao; Jian Wu; Long Zhou; Shuo Ren; Yanmin Qian; Yao Qian; Jian Wu; Michael Zeng; Xiangzhan Yu; Furu Wei* · [DOI](https://doi.org/10.1109/JSTSP.2022.3188113) | 2022 JSTSP | D2 P: 2.1,2.2,2.3 | Speech mixing and denoising SSL. Masked prediction, denoising and speech mixing; explicit representation component of R37. Author list inherited from supplied record, including repeated Jian Wu; verify before formal citation. |
| F14 | [Robust Speech Recognition via Large-Scale Weak Supervision](https://proceedings.mlr.press/v202/radford23a.html). *Alec Radford; Jong Wook Kim; Tao Xu; Greg Brockman; Christine McLeavey; Ilya Sutskever* | 2023 ICML | D2 P: 2.1,2.4 | Large-scale weakly supervised ASR. Multilingual/multitask weak supervision; later checkpoints not specified by original paper. |
| F15 | [Listen, Adapt, Better WER: Source-free Single-utterance Test-time Adaptation for Automatic Speech Recognition](https://doi.org/10.21437/Interspeech.2022-600). *Guan-Ting Lin; Shang-Wen Li; Hung-yi Lee* · [Proceedings](https://www.isca-archive.org/interspeech_2022/lin22b_interspeech.html) | 2022 Interspeech | D3 P: 3.2,3.3,3.4 | Episodic unsupervised adaptation. Episodic unlabeled adaptation; explicitly extended by DSUTA R09. |
| F16 | [SGEM: Test-Time Adaptation for Automatic Speech Recognition via Sequential-Level Generalized Entropy Minimization](https://doi.org/10.21437/Interspeech.2023-1282). *Changhun Kim; Joonhyung Park; Hajin Shim; Eunho Yang* · [Proceedings](https://www.isca-archive.org/interspeech_2023/kim23f_interspeech.html) | 2023 Interspeech | D3 P: 3.2,3.3; D4 U | Sequence-level entropy TTA. Beam sequences, generalized entropy and negative sampling; comparison in R40. |
| F17 | [A Post-Processing System to Yield Reduced Word Error Rates: Recognizer Output Voting Error Reduction (ROVER)](https://www.nist.gov/publications/post-processing-system-yield-reduced-word-error-rates-recognizer-output-voting-error). *Jonathan G. Fiscus* | 1997 ASRU | D4 P: 4.2,4.4 | Word-aligned system voting. Word transition network and voting; MOVER R28 explicitly generalizes meeting output limitations. |
| F18 | [An Analysis of Incorporating an External Language Model into a Sequence-to-Sequence Model](https://research.google/pubs/an-analysis-of-incorporating-an-external-language-model-into-a-sequence-to-sequence-model/). *Anjuli Kannan; Yonghui Wu; Patrick Nguyen; Tara N. Sainath; Zhifeng Chen; Rohit Prabhavalkar* | 2018 ICASSP | D4 P: 4.3,4.4 | LM fusion enabler. External-LM integration enabler, not additive-noise benchmark. |
| F19 | [HyPoradise: An Open Baseline for Generative Speech Recognition with Large Language Models](https://doi.org/10.52202/075280-1375). *Chen Chen; Yuchen Hu; Chao-Han Huck Yang; Sabato Marco Siniscalchi; Pin-Yu Chen; Eng Siong Chng* · [Proceedings](https://proceedings.neurips.cc/paper_files/paper/2023/hash/6492267465a7ac507be1f9fd1174e78d-Abstract-Datasets_and_Benchmarks.html) | 2023 NeurIPS Datasets & Benchmarks | D4 P: 4.1,4.3 | N-best GER dataset and baseline. N-best/reference benchmark explicitly extended by R11. |
| F20 | [Learning Audio-Visual Speech Representation by Masked Multimodal Cluster Prediction](https://arxiv.org/abs/2201.02184). *Bowen Shi; Wei-Ning Hsu; Kushal Lakhotia; Abdelrahman Mohamed* | 2022 ICLR | D2 P: 2.2,2.3; D5 P: 5.1,5.3 | Audiovisual masked SSL. AV-HuBERT basis of F21; broad SSL family shared with R31. |
| F21 | [Robust Self-Supervised Audio-Visual Speech Recognition](https://doi.org/10.21437/Interspeech.2022-99). *Bowen Shi; Wei-Ning Hsu; Abdelrahman Mohamed* · [Proceedings](https://www.isca-archive.org/interspeech_2022/shi22_interspeech.html) | 2022 Interspeech | D2 S: 2.1,2.3; D5 P: 5.3,5.4 | Noise-robust AVSR. Explicit F20 extension; noise-robust SSL with limited labeled AV data. |
| F22 | [How Bad Are Artifacts?: Analyzing the Impact of Speech Enhancement Errors on ASR](https://doi.org/10.21437/Interspeech.2022-318). *Kazuma Iwamoto; Tsubasa Ochiai; Marc Delcroix; Rintaro Ikeshita; Hiroshi Sato; Shoko Araki; Shigeru Katagiri* · [Proceedings](https://www.isca-archive.org/interspeech_2022/iwamoto22_interspeech.html) | 2022 Interspeech | D1 P: 1.4 | Enhancement error diagnosis and observation addition. Distinguishes residual noise from artifacts; OA explicitly extended by R34. |
| F23 | [TF-GridNet: Integrating Full- and Sub-Band Modeling for Speech Separation](https://arxiv.org/abs/2211.12433). *Zhong-Qiu Wang; Samuele Cornell; Shukjae Choi; Younglo Lee; Byeong-Yeol Kim; Shinji Watanabe* | 2023 TASLP | D1 P: 1.3 | Complex spectral separation. Full/sub-band complex mapping and spatial filtering; explicitly reused by R37. |
| F24 | [Robust Data2VEC: Noise-Robust Speech Representation Learning for ASR by Combining Regression and Improved Contrastive Learning](https://doi.org/10.1109/ICASSP49357.2023.10095373). *Qiu-Shi Zhu; Long Zhou; Jie Zhang; Shu-Jie Liu; Yu-Chen Hu; Li-Rong Dai* | 2023 ICASSP | D2 P: 2.1,2.2,2.3 | Noisy regression and contrastive SSL. Noisy regression and improved contrastive negatives; budget-controlled comparison in R06, not direct parent. |

### Original recent catalog (51; all retained)

| ID | Paper / primary source | Year · venue/status | Contribution tags / stages | Mechanism |
|---|---|---|---|---|
| R01 | [DGSRN: Noise-Robust Speech Recognition Method with Dual-Path Gated Spectral Refinement Network](https://doi.org/10.21437/Interspeech.2024-1796). *Wenjun Wang; Shangbin Mo; Ling Dong; Zhengtao Yu; Junjun Guo; Yuxin Huang* · [Proceedings](https://www.isca-archive.org/interspeech_2024/wang24da_interspeech.html) | 2024 Interspeech | D1 P: 1.2,1.3,1.4; D2 S: 2.4 | Gated spectral refinement, joint ASR loss. Recover useful information from estimated noise via gated refinement; architectural joint SE–ASR extension. |
| R02 | [Knowledge Distillation-Based Training of Speech Enhancement for Noise-Robust Automatic Speech Recognition](https://doi.org/10.1109/ACCESS.2024.3403761). *Geon Woo Lee; Hong Kook Kim; Duk-Jo Kong* | 2024 IEEE Access | D1 P: 1.3,1.4; D2 U | ASR teacher guides frontend. ASR teacher transfers information across task and frame-alignment mismatch; frontend distillation, not recognizer learning. |
| R03 | [Neural Blind Source Separation and Diarization for Distant Speech Recognition](https://doi.org/10.21437/Interspeech.2024-1137). *Yoshiaki Bando; Tomohiko Nakamura; Shinji Watanabe* · [Proceedings](https://www.isca-archive.org/interspeech_2024/bando24_interspeech.html) | 2024 Interspeech | D1 P: 1.2,1.3 | Coupled separation/diarization. Statistical separation objective couples source inference and activity; contrasts GSS and its diarization requirements. |
| R04 | [Transcription-Free Fine-Tuning of Speech Separation Models for Noisy and Reverberant Multi-Speaker Automatic Speech Recognition](https://doi.org/10.21437/Interspeech.2024-1264). *William Ravenscroft; George Close; Stefan Goetze; Thomas Hain; Mohammad Soleymanpour; Anurag Chowdhury; Mark C. Fuhs* · [Proceedings](https://www.isca-archive.org/interspeech_2024/ravenscroft24_interspeech.html) | 2024 Interspeech | D1 P: 1.3,1.4; D2 U | GPIT and ASR embedding loss. Guided PIT explicitly modifies F08; ASR encoder distances supervise separator without transcripts, frozen recognizer supplies loss. |
| R05 | [Reducing Speech Distortion and Artifacts for Speech Enhancement by Loss Function](https://doi.org/10.21437/Interspeech.2024-620). *Haixin Guan; Wei Dai; Guangyong Wang; Xiaobin Tan; Peng Li; Jiaen Liang* · [Proceedings](https://www.isca-archive.org/interspeech_2024/guan24_interspeech.html) | 2024 Interspeech | D1 P: 1.3 | VAD/continuity-aware SE objective. Voice activity and speech continuity in objective; problem-level similarity to F22, not direct inheritance. |
| R06 | [R-Spin: Efficient Speaker and Noise-invariant Representation Learning with Acoustic Pieces](https://aclanthology.org/2024.naacl-long.36/). *Heng-Jui Chang; James Glass* | 2024 NAACL main | D2 P: 2.1,2.2,2.3 | Noise/speaker-invariant acoustic pieces. Explicit Spin extension; F24 comparison, not parent. |
| R07 | [Towards Robust Speech Representation Learning for Thousands of Languages](https://aclanthology.org/2024.emnlp-main.570/). *William Chen; Wangyou Zhang; Yifan Peng; Xinjian Li; Jinchuan Tian; Jiatong Shi; Xuankai Chang; Soumi Maiti; Karen Livescu; Shinji Watanabe* | 2024 EMNLP main | D2 P: 2.1,2.2,2.3 | Multilingual denoising SSL. XEUS scales denoising SSL and HuBERT-style objective; multilingual coverage not noise-only evidence. |
| R08 | [Self-Taught Recognizer: Toward Unsupervised Adaptation for Speech Foundation Models](https://doi.org/10.52202/079017-0930). *Yuchen Hu; Chen Chen; Chao-Han Huck Yang; Chengwei Qin; Pin-Yu Chen; Eng Siong Chng; Chao Zhang* · [Proceedings](https://proceedings.neurips.cc/paper_files/paper/2024/hash/347110fb894281e5e937f6ccd998a6eb-Abstract-Conference.html) | 2024 NeurIPS | D3 P: 3.1,3.2,3.3 | Token-quality pseudo-label adaptation. STAR source-free adaptation estimates reliability at token level; no new denoising frontend. |
| R09 | [Continual Test-time Adaptation for End-to-end Speech Recognition on Noisy Speech](https://aclanthology.org/2024.emnlp-main.1116/). *Guan-Ting Lin; Wei Ping Huang; Hung-yi Lee* | 2024 EMNLP main | D3 P: 3.2,3.3,3.4 | Fast/slow continual adaptation/reset. Explicit DSUTA extension of F15; fast/slow adaptation and dynamic reset. |
| R10 | [Dual-path Adaptation of Pretrained Feature Extraction Module for Robust Automatic Speech Recognition](https://doi.org/10.21437/Interspeech.2024-270). *Hao Shi; Tatsuya Kawahara* · [Proceedings](https://www.isca-archive.org/interspeech_2024/shi24b_interspeech.html) | 2024 Interspeech | D3 P: 3.3 | Parallel frontend adaptation path. Parallel adaptation path, parameter-scope alternative to full fine-tuning. |
| R11 | [Large Language Models are Efficient Learners of Noise-Robust Speech Recognition](https://arxiv.org/abs/2401.10446). *Yuchen Hu; Chen Chen; Chao-Han Huck Yang; Ruizhe Li; Chao Zhang; Pin-Yu Chen; Eng Siong Chng* · [Proceedings](https://proceedings.iclr.cc/paper_files/paper/2024/hash/13f80f05afe56daf8b65fc4384ab6d09-Abstract-Conference.html) | 2024 ICLR | D4 P: 4.1,4.3 | Noise-conditioned N-best correction. RobustGER extends F19 to noisy conditions; acoustic noise information distilled into language-space embedding. |
| R12 | [A Transcription Prompt-based Efficient Audio Large Language Model for Robust Speech Recognition](https://doi.org/10.21437/Interspeech.2024-968). *Yangze Li; Xiong Wang; Songjun Cao; Yike Zhang; Long Ma; Lei Xie* · [Proceedings](https://www.isca-archive.org/interspeech_2024/li24t_interspeech.html) | 2024 Interspeech | D4 P: 4.1,4.3,4.4 | ASR-expert-conditioned Audio-LLM. Expert transcription and AR/NAR combination; alternative to unconstrained audio-to-LLM generation. |
| R13 | [XLAVS-R: Cross-Lingual Audio-Visual Speech Representation Learning for Noise-Robust Speech Perception](https://aclanthology.org/2024.acl-long.697/). *HyoJung Han; Mohamed Anwar; Juan Pino; Wei-Ning Hsu; Marine Carpuat; Bowen Shi; Changhan Wang* | 2024 ACL main | D2 S: 2.2,2.3; D5 P: 5.1,5.3 | Multilingual AV learning. Cross-lingual AV representations on multilingual audio-only pretraining; addresses data scarcity. |
| R14 | [A Study of Dropout-Induced Modality Bias on Robustness to Missing Video Frames for Audio-Visual Speech Recognition](https://openaccess.thecvf.com/content/CVPR2024/html/Dai_A_Study_of_Dropout-Induced_Modality_Bias_on_Robustness_to_Missing_CVPR_2024_paper.html). *Yusheng Dai; Hang Chen; Jun Du; Ruoyu Wang; Shihao Chen; Haotian Wang; Chin-Hui Lee* | 2024 CVPR | D2 S: 2.3; D5 P: 5.3,5.4 | Missing-modality distillation. MDA-KD analyzes dropout-induced audio bias; distribution approximation, distillation and missing-modality adapters; adapter use alone not D3. |
| R15 | [Whisper-Flamingo: Integrating Visual Features into Whisper for Audio-Visual Speech Recognition and Translation](https://doi.org/10.21437/Interspeech.2024-322). *Andrew Rouditchenko; Yuan Gong; Samuel Thomas; Leonid Karlinsky; Hilde Kuehne; Rogerio Feris; James Glass* · [Proceedings](https://www.isca-archive.org/interspeech_2024/rouditchenko24_interspeech.html) | 2024 Interspeech | D2 U; D5 P: 5.1,5.3 | Visual gated cross-attention. Explicit Whisper reuse, Flamingo-inspired gated cross-attention; not target-time adaptation. |
| R16 | [LipGER: Visually-Conditioned Generative Error Correction for Robust Automatic Speech Recognition](https://doi.org/10.21437/Interspeech.2024-1918). *Sreyan Ghosh; Sonal Kumar; Ashish Seth; Purva Chiniya; Utkarsh Tyagi; Ramani Duraiswami; Dinesh Manocha* · [Proceedings](https://www.isca-archive.org/interspeech_2024/ghosh24b_interspeech.html) · [arXiv](https://arxiv.org/abs/2406.04432) | 2024 Interspeech | D4 P: 4.1,4.3; D5 P: 5.1,5.3 | Visually conditioned text correction. Lip-conditioned N-best correction and LipHyp; D4/D5 architectural bridge. |
| R17 | [CleanMel: Mel-Spectrogram Enhancement for Improving Both Speech Quality and ASR](https://doi.org/10.1109/TASLPRO.2025.3592333). *Nian Shao; Rui Zhou; Pengyu Wang; Xian Li; Ying Fang; Yujie Yang; Xiaofei Li* · [arXiv](https://arxiv.org/abs/2502.20040) | 2025 TASLP | D1 P: 1.1,1.3,1.4; D2 S: 2.4 | Mel repair and joint fine-tuning study. Direct Mel restoration and optional vocoder; D2 secondary credit for explicit frontend/backend/joint fine-tuning ablation. |
| R18 | [VINP: Variational Bayesian Inference With Neural Speech Prior for Joint ASR-Effective Speech Dereverberation and Blind RIR Identification](https://doi.org/10.1109/TASLPRO.2025.3622947). *Pengyu Wang; Ying Fang; Xiaofei Li* · [arXiv](https://arxiv.org/abs/2502.07205) | 2025 TASLP | D1 P: 1.2,1.3 | Neural prior + probabilistic dereverberation. Neural anechoic prior with probabilistic convolution transfer function; inference is not parameter adaptation. |
| R19 | [SuperM2M: Supervised and Mixture-to-Mixture Co-Learning for Speech Enhancement and Noise-Robust ASR](https://doi.org/10.1016/j.neunet.2025.107408). *Zhong-Qiu Wang* · [arXiv](https://arxiv.org/abs/2403.10271) | 2025 Neural Networks | D1 P: 1.3; D3 S: 3.1,3.2,3.3 | Real mixture and simulated supervision. Explicit M2M/UNSSOR extension; alternates simulated supervision with real target mixture reconstruction; D3 frontend learning. |
| R20 | [SuPseudo: A Pseudo-supervised Learning Method for Neural Speech Enhancement in Far-field Speech Recognition](https://doi.org/10.21437/Interspeech.2025-1513). *Longjie Luo; Lin Li; Qingyang Hong* · [Proceedings](https://www.isca-archive.org/interspeech_2025/luo25c_interspeech.html) | 2025 Interspeech | D1 P: 1.3; D3 S: 3.1,3.2,3.3 | Close-talk pseudo-targets for far-field SE. Aligned direct-sound pseudo-targets from close-talk training recordings; FARNET far-field frontend adaptation, not free test input. |
| R21 | [Lightweight Front-end Enhancement for Robust ASR via Frame Resampling and Sub-Band Pruning](https://doi.org/10.21437/Interspeech.2025-1668). *Siyi Zhao; Wei Wang; Yanmin Qian* · [Proceedings](https://www.isca-archive.org/interspeech_2025/zhao25h_interspeech.html) | 2025 Interspeech | D1 P: 1.3 | Lightweight BSRNN frontend. Explicit BSRNN efficiency baseline; no D2 credit for evaluation with ASR. |
| R22 | [First Analyze Then Enhance: A Task-Aware System for Speech Separation, Denoising, and Dereverberation](https://doi.org/10.21437/Interspeech.2025-1424). *Shaoxiang Dang; Li Li; Shogo Seki; Hiroaki Kudo* · [Proceedings](https://www.isca-archive.org/interspeech_2025/dang25_interspeech.html) | 2025 Interspeech | D1 P: 1.2,1.3 | Degradation-aware routing. Classifies degradation and routes modules using ASR/SSL cues; recognizer pretraining not its contribution. |
| R23 | [HuBERT-VIC: Improving Noise-Robust Automatic Speech Recognition of Speech Foundation Model via Variance-Invariance-Covariance Regularization](https://doi.org/10.21437/Interspeech.2025-397). *Hyebin Ahn; Kangwook Jang; Hoirin Kim* · [Proceedings](https://www.isca-archive.org/interspeech_2025/ahn25_interspeech.html) | 2025 Interspeech | D2 P: 2.1,2.3 | Variance/invariance/covariance regularization. Explicit F12 extension; HuBERT-AGG comparison not direct inheritance. |
| R24 | [Calm-Whisper: Reduce Whisper Hallucination On Non-Speech By Calming Crazy Heads Down](https://doi.org/10.21437/Interspeech.2025-201). *Yingzhi Wang; Anas Alhmoud; Saad Alsahly; Muhammad Alqurishi; Mirco Ravanelli* · [Proceedings](https://www.isca-archive.org/interspeech_2025/wang25b_interspeech.html) | 2025 Interspeech | D2 P: 2.1,2.4 | Targeted nonspeech hallucination training. Whisper-large-v3 decoder head analysis and selective tuning for nonspeech hallucinations; not external LM correction. |
| R25 | [Dynamic Model-Bank Test-Time Adaptation for Automatic Speech Recognition](https://aclanthology.org/2025.emnlp-main.1107/). *Yanshuo Wang; Yanghao Zhou; Yukang Lin; Haoxing Chen; Jin Zhang; Wentao Zhu; Jie Hong; Xuesong Li* | 2025 EMNLP main | D3 P: 3.2,3.3,3.4 | Continual dynamic model bank. Continual SUTA lineage; confidence-based bank and removal of collapsed models. |
| R26 | [ZO-ASR: Zeroth-Order Fine-Tuning of Speech Foundation Models without Back-Propagation](https://arxiv.org/abs/2512.01267). *Yuezhang Peng; Yuxin Liu; Yao Li; Sheng Wang; Fei Wen; Xie Chen* | 2025 ASRU | D3 P: 3.2,3.3 | Zeroth-order adaptation. Forward-query updates in supervised/unsupervised settings; first-order baseline, memory savings not uniform WER gains. |
| R27 | [Parameter-efficient Adaptation with Multi-channel Adversarial Training for Far-field Speech Recognition](https://doi.org/10.1186/s13636-025-00406-5). *Tong Niu; Yaqi Chen; Dan Qu; Hengbo Hu; ChengRan Liu* | 2025 EURASIP JASMP | D2 S: 2.3; D3 P: 3.1,3.3 | PEFT and channel invariance. Speech prefix/LoRA and channel-invariant adversarial representation learning both studied. |
| R28 | [MOVER: Combining Multiple Meeting Recognition Systems](https://doi.org/10.21437/Interspeech.2025-1614). *Naoyuki Kamo; Tsubasa Ochiai; Marc Delcroix; Tomohiro Nakatani* · [Proceedings](https://www.isca-archive.org/interspeech_2025/kamo25_interspeech.html) | 2025 Interspeech | D4 P: 4.2,4.4 | Meeting-system output combination. Generalizes separate ROVER and DOVER combinations; aligns speakers, segments, words and timing. |
| R29 | [DeRAGEC: Denoising Named Entity Candidates with Synthetic Rationale for ASR Error Correction](https://aclanthology.org/2025.findings-acl.786/). *Solee Im; Wonjun Lee; JinMyeong An; Yunsu Kim; Jungseul Ok; Gary Geunbae Lee* | 2025 Findings ACL | D4 P: 4.2,4.3 | Entity retrieval/correction. Explicit RAGEC extension; candidate noise is not acoustic noise. |
| R30 | [Contextual ASR Error Handling with LLMs Augmentation for Goal-Oriented Conversational AI](https://aclanthology.org/2025.coling-industry.32/). *Yuya Asano; Sabit Hassan; Paras Sharma; Anthony B. Sicilia; Katherine Atwell; Diane Litman; Malihe Alikhani* | 2025 COLING Industry | D4 P: 4.1,4.2,4.3 | Dialogue context hypothesis ranking. Task/dialogue context, semantic similarity and phonetic matching; not general acoustic-noise SOTA. |
| R31 | [Multi-Task Corrupted Prediction for Learning Robust Audio-Visual Speech Representation](https://proceedings.iclr.cc/paper_files/paper/2025/hash/a452a7c6c463e4ae8fbdc614c6e983e6-Abstract-Conference.html). *Sungnyun Kim; Sungwoo Cho; Sangmin Bae; Kangwook Jang; Se-Young Yun* | 2025 ICLR | D2 P: 2.1,2.2,2.3; D5 P: 5.3,5.4 | Corrupted audiovisual prediction. CAV2vec predicts clean cross-modal teacher targets from corrupted audio/video; self-distillation family. |
| R32 | [Visually-Adaptive Guided Robust Speech Recognition with Parameter-Efficient Adaptation](https://doi.org/10.21437/Interspeech.2025-606). *Zhao Yang; Rui Jiang; Yue Heng Yeo; Xiao Fu; Wei Xi; Jizhong Zhao* · [Proceedings](https://www.isca-archive.org/interspeech_2025/yang25e_interspeech.html) | 2025 Interspeech | D2 U; D3 S: 3.3; D5 P: 5.1,5.3 | AV fusion and offline PEFT. Whisper visual injection and explicitly studied LoRA; offline multimodal adaptation, not TTA. |
| R33 | [Latent-Level Enhancement With Flow Matching for Robust Automatic Speech Recognition](https://doi.org/10.1109/LSP.2026.3653238). *Da-Hee Yang; Joon-Hyuk Chang* · [arXiv](https://arxiv.org/abs/2601.04459) | 2026 SPL | D1 P: 1.3,1.4; D2 U | Flow-matching latent repair. Separately trained refiner repairs fixed encoder latents; complements waveform SE; no ASR parameter updates. |
| R34 | [Training-Free Intelligibility-Guided Observation Addition for Noisy ASR](https://arxiv.org/abs/2602.20967). *Haoyang Li; Changsong Liu; Wei Rao; Hao Shi; Sakriani Sakti; Eng Siong Chng* · [Proceedings](https://www.isca-archive.org/interspeech_2026/li26s_interspeech.html) · [DOI](https://doi.org/10.21437/Interspeech.2026-1096) | 2026 Interspeech | D1 P: 1.2,1.4; D2 U; D4 U | Confidence-guided original/enhanced fusion. Explicit F22 OA extension; ASR confidence determines fusion, not new LM or trained weight predictor. |
| R35 | [Position-Invariant Fine-Tuning of Speech Enhancement Models With Self-Supervised Speech Representations](https://arxiv.org/abs/2601.21084). *Amit Meghanani; Thomas Hain* | 2026 ICASSP | D1 P: 1.3,1.4; D2 U | Speed perturbation and soft-DTW loss. Speed perturbation and soft-DTW counter positional shortcuts in fixed SSL-guided frontend losses. |
| R36 | [Mixture To Beamformed Mixture: Leveraging Beamformed Mixture As Weak-Supervision for Speech Enhancement and Noise-Robust ASR](https://doi.org/10.1109/ICASSP55912.2026.11462226). *Zhong-Qiu Wang; Ruizhe Pang* | 2026 ICASSP | D1 P: 1.3; D3 S: 3.1,3.2 | Real beamformed mixture constraints. Explicit M2M/SuperM2M extension; real beamformed constraints plus simulated supervision, no clean test references. |
| R37 | [An End-to-End Integration of Speech Separation and Recognition with Self-Supervised Learning Representation](https://doi.org/10.1016/j.csl.2025.101813). *Yoshiki Masuyama; Xuankai Chang; Wangyou Zhang; Samuele Cornell; Zhong-Qiu Wang; Nobutaka Ono; Yanmin Qian; Shinji Watanabe* | 2026 CSL; online 2025 | D1 P: 1.3,1.4; D2 P: 2.4 | TF-GridNet + WavLM + joint ASR. Explicit TF-GridNet F23 and WavLM F13 reuse, end-to-end ASR-criterion fine-tuning; journal version once. |
| R38 | [Mega-ASR: Towards In-the-wild^2 Speech Recognition via Scaling up Real-world Acoustic Simulation](https://arxiv.org/abs/2605.19833). *Zhifei Xie; Kaiyu Pang; Haobin Zhang; Deheng Ye; Xiaobin Hu; Shuicheng Yan; Chunyan Miao* | 2026 preprint | D2 P: 2.1,2.4 | Compound acoustic simulation, policy training. Compound simulation and progressive supervised/WER-gated policy training; preprint comparisons, no universal SOTA. |
| R39 | [DASH: Dual-View Self-Distillation with Multi-Layer Hidden Representations for Robust Speech Recognition](https://arxiv.org/abs/2606.19203). *Jaeeun Baik; Ui-Hyeop Shin; Jiwon Lee; Woocheol Jeong; Hyung-Min Park* · [Proceedings](https://www.isca-archive.org/interspeech_2026/baik26_interspeech.html) · [DOI](https://doi.org/10.21437/Interspeech.2026-3232) | 2026 Interspeech | D2 P: 2.1,2.2,2.3 | Clean/noisy multilayer self-distillation. Multi-layer clean/noisy distillation and prototype stabilization; architectural similarity to consistency methods, not direct lineage claim. |
| R40 | [Boosting ASR Robustness via Test-Time Reinforcement Learning with Audio-Text Semantic Rewards](https://doi.org/10.1609/aaai.v40i36.40323). *Linghan Fang; Tianxin Xie; Li Liu* · [Proceedings](https://ojs.aaai.org/index.php/AAAI/article/view/40323) · [arXiv](https://arxiv.org/abs/2603.05231) | 2026 AAAI | D3 P: 3.2,3.3,3.4; D4 U | Audio-text reward for episodic TTA. Episodic sampled hypotheses and audio/text reward for model/prompt updates; SUTA/SGEM baselines. |
| R41 | [Rethinking Entropy Minimization in Test-Time Adaptation for Autoregressive Models](https://doi.org/10.21437/Interspeech.2026-944). *Wei-Ping Huang; Chee-En Yu; Guan-Ting Lin; Hung-yi Lee* · [Proceedings](https://www.isca-archive.org/interspeech_2026/huang26c_interspeech.html) | 2026 Interspeech Long Track | D3 P: 3.2,3.3 | Autoregressive entropy derivation. Theoretical reinterpretation of heuristic TTA objectives with token policy-gradient and entropy terms. |
| R42 | [Graph-Based Phonetic Error Correction of Noisy ASR](https://aclanthology.org/2026.acl-industry.151/). *Pratik Rakesh Singh; Mohammadi Zaki; Aneesh Mukkamla; Pankaj Wasnik* | 2026 ACL Industry | D4 P: 4.2,4.3,4.4 | Phonetic graph and reranking. Phonetic candidate graph, MLM score and LLM reranking; constrained rather than free GER. |
| R43 | [COALA: Robust Contextualized Speech-augmented Language Modeling for ASR via Contrastive Regularizer and Biasing Score Estimation](https://doi.org/10.21437/Interspeech.2026-1097). *Jhih-Rong Guo; Bi-Cheng Yan; Tien-Hong Lo; Berlin Chen* · [Proceedings](https://www.isca-archive.org/interspeech_2026/guo26b_interspeech.html) | 2026 Interspeech | D4 P: 4.2,4.3 | Context entity scoring. Audio/entity matching and multi-entity collapse mitigation; not additive-noise evidence alone. |
| R44 | [UGPCB: Uncertainty-Gated Phonetic Contextual Biasing for Improving Hotword Recognition in Large Speech Models](https://doi.org/10.21437/Interspeech.2026-1577). *Yong-Jie Hou; Yun-Fei Shao; Wei-Qiang Zhang* · [Proceedings](https://www.isca-archive.org/interspeech_2026/hou26_interspeech.html) | 2026 Interspeech | D4 P: 4.2,4.3,4.4 | Uncertainty-gated phonetic biasing. Uncertainty gate and confusable-candidate penalty; training-free decoding not D3. |
| R45 | [Purification Before Fusion: Toward Mask-Free Speech Enhancement for Robust Audio-Visual Speech Recognition](https://arxiv.org/abs/2601.12436). *Linzhi Wu; Xingyu Zhang; Hao Yuan; Yakun Zhang; Changyan Zheng; Liang Xie; Tiejun Liu; Erwei Yin* | 2026 ICASSP acceptance reported | D1 S: 1.3; D5 P: 5.3 | Video-assisted feature purification. Video-assisted bottleneck purification without explicit masks; D1 inside AV fusion, not automatically D2. |
| R46 | [Cross-Modal Bottleneck Fusion For Noise Robust Audio-Visual Speech Recognition](https://arxiv.org/abs/2602.08293). *Seaone Ok; Min Jun Choi; Eungbeom Kim; Seungu Han; Kyogu Lee* | 2026 ICASSP acceptance reported | D5 P: 5.3 | Cross-modal bottleneck fusion. Compact learnable bottlenecks regulate exchange; distinct from R45, not target-time adaptation. |
| R47 | [Reliability-Aware Gradient Surgery for Test-Time Adaptation in Audio-Visual Speech Recognition](https://doi.org/10.1109/LSP.2026.3730396). *Jin-Seong Choi; Jae-Hong Lee; Joon-Hyuk Chang* | 2026 SPL | D3 P: 3.2,3.3; D5 S: 5.3 | Modality-aware adaptation gradients. Suppress harmful modality gradients; update reliability complementary to feature fusion. |
| R48 | [Multi-Channel Differential ASR for Robust Wearer Speech Recognition on Smart Glasses](https://doi.org/10.21437/Interspeech.2026-127). *Yufeng Yang; Yiteng Huang; Yong Xu; Li Wan; Suwon Shon; Yang Liu; Yifeng Fan; Zhaojun Yang; Olivier Siohan; Yue Liu; Ming Sun; Florian Metze* · [Proceedings](https://www.isca-archive.org/interspeech_2026/yang26_interspeech.html) | 2026 Interspeech | D1 P: 1.2,1.4; D2 S: 2.4 | Wearer-focused mic-derived evidence. Complementary differential frontend outputs and wearer-focused recognition; beamforming, mic selection, side-talk detection; no camera-based D5 credit. |
| R49 | [The SUSTech AILab System Description for CHiME-9 MCoRec Challenge](https://doi.org/10.21437/CHiME.2026-3). *Tongtao Ling; Pengjie Shen; Zhong-Qiu Wang* · [Proceedings](https://www.isca-archive.org/chime_2026/ling26_chime.html) | 2026 CHiME workshop | D1 P: 1.3; D3 S: 3.1,3.2,3.3; D5 P: 5.1,5.3 | AV target extraction and pseudo-label adaptation. Cleaned close-talk pseudo-labels adapt AV target-speaker extraction on real far-field conversations; training-only close-talk. |
| R50 | [Conversation Clustering by Mutual Gaze Estimation and AV-ASR by Dual Model Output Fusion](https://doi.org/10.21437/CHiME.2026-4). *Zhengyang Li; Aziz Hakiri; Zehang Wu; Thomas Graave; Ernst Seidel; Yihui Fu; Björn Möller; Patrick Blumenberg; Tim Fingscheidt* · [Proceedings](https://www.isca-archive.org/chime_2026/li26_chime.html) | 2026 CHiME workshop | D4 S: 4.2,4.4; D5 P: 5.1,5.3,5.4 | Gaze and AV output combination. Gaze/speech clustering and complementary AV recognizer combination; evaluation rather than development results. |
| R51 | [UltraM2M: Leveraging Text Transcripts and Mixture Constraints for Weakly-Supervised Speech Enhancement](https://arxiv.org/abs/2610.05155). *Jiachen Liu; Fulin Wu; Zhong-Qiu Wang* | 2026 preprint | D1 P: 1.3; D2 U; D3 S: 3.1,3.2 | Mixture constraints and frozen-ASR transcript loss. Explicit M2M/SuperM2M extension; frozen ASR transcript loss is training supervision, not D2 or D4. |

### Reconciled additions (8)

| ID | Paper / primary source | Year · venue/status | Provisional contribution tags / stages | Mechanism and evidence boundary |
|---|---|---|---|---|
| R52 | [Towards decoupling frontend enhancement and backend recognition in monaural robust ASR](https://doi.org/10.1016/j.csl.2025.101821) | 2026 CSL vol. 95; online 2025 | D1 P: 1.3,1.4; D2 S: 2.4 | Yang, Pandey, Wang: compare decoupled SE and clean-trained recognition with robust backends; ASR-specific evidence |
| R53 | [PixIT](https://doi.org/10.21437/odyssey.2024-17) | 2024 Odyssey | D1 P: 1.2,1.3 | Kalda et al.: PIT diarization + MixIT separation, long-form source stitching; downstream ASR evaluation, not ASR training |
| R54 | [ClearerVoice-Studio](https://www.isca-archive.org/interspeech_2025/zhao25f_interspeech.html) | 2025 Interspeech | D1 P: 1.3 (enabler) | Zhao, Pan, Ma: toolkit for restoration, separation, super-resolution and target extraction; model quality does not by itself establish robust ASR gains |
| R55 | [UniSE](https://arxiv.org/abs/2510.20441) | 2026 Interspeech (proceedings index; preprint 2025) | D1 P: 1.3 | Yan et al.: autoregressive codec-token generation for restoration, extraction, separation; content fidelity, artifacts and inference cost need ASR-specific assessment |
| R56 | [QuarkAudio Technical Report](https://arxiv.org/abs/2512.20151) | 2025 technical report/preprint | D1 P: 1.1,1.3 (enabler) | Liu et al.: shared H-Codec and conditional decoder-only audio generation; related to UniSE but distinct report, not independent replication; not a D4 transcript LM |
| R57 | [Elevating Robust Multi-Talker ASR by Decoupling Speaker Separation and Speech Recognition](https://doi.org/10.1016/j.specom.2026.103427) · [preprint](https://arxiv.org/abs/2503.17886) | 2026 Speech Communication; preprint 2025 | D1 P: 1.3,1.4; D2 S: 2.4 | Yang et al.: separate speakers, recognize with clean-trained backend; related to R52 but distinct problem and study |
| R58 | [Speaker Targeting via Self-Speaker Adaptation for Multi-talker ASR](https://www.isca-archive.org/interspeech_2025/wang25y_interspeech.html) | 2025 Interspeech | D2 P: 2.4; D1 S: 1.2 (internal speaker selection) | Wang et al.: speaker-activity-conditioned encoder kernels and direct multi-talker recognition without explicit enrollment. Dynamic conditioning, not automatically D3 TTA |
| R59 | [E-BATS](https://proceedings.neurips.cc/paper_files/paper/2025/hash/ce6326ac4794bb04d5eb16f597446baf-Abstract-Conference.html) | 2025 NeurIPS | D3 P: 3.2,3.3,3.4 | Dong et al.: forward-only prompt adaptation, multiscale objective and moving-average stability; distinct from ZO-ASR |

The new year distribution follows the verified venue/volume year: R52/R55/R57 in 2026; R53 in 2024; R54/R56/R58/R59 in 2025. Original 16/16/19 recent counts become 17/20/22. Original 97 credited P/S assignments become 108 with the proposed tags (not paper counts). New D1/D2 assignments may change when taxonomy is reviewed.

## 3. Shortlist and implementation references (single source of truth)

The 11-item shortlist is unchanged from the handoff. It is not ranked, not a final taxonomy and not a restriction on candidates. Availability is the prior 29 November paper/README/model-card review, supplemented by targeted source checks; no successful runtime execution or exhaustive negative search is claimed.

| Catalog ID | Shortlist item | Implementation / checkpoints / evaluation access |
|---|---|---|
| R52 | Decoupled Monaural Robust ASR | Full implementation not identified; cited [WRConformer/ESPnet](https://github.com/yfyangseu/espnet) |
| R17 | CleanMel | [Code](https://github.com/Audio-WestlakeU/CleanMel), [ASR inference branch](https://github.com/Audio-WestlakeU/CleanMel/tree/asr_infer), [checkpoints](https://huggingface.co/WestlakeAudioLab/CleanMel), [demo](https://huggingface.co/spaces/SaoYear/CleanMel) |
| R34 | Conf-OA | Official code not identified; inference fusion needs no additional OA weight-predictor training |
| R54 | ClearerVoice-Studio | [Toolkit](https://github.com/modelscope/ClearerVoice-Studio), [models/API](https://github.com/modelscope/ClearerVoice-Studio/tree/main/clearvoice); FRCRN, MossFormerGAN, MossFormer2 etc. |
| R53 | PixIT | [Author companion repo](https://github.com/joonaskalda/PixIT), [pyannote evaluation notebook](https://github.com/pyannote/pyannote-audio/blob/main/tutorials/community/eval_separation_pipeline.ipynb), [pipeline](https://huggingface.co/pyannote/speech-separation-ami-1.0), [model](https://huggingface.co/pyannote/separation-ami-1.0); access terms may apply. Notebook uses Whisper/WhisperX, AMI, DER, cpWER, SI-SDR according to earlier review |
| R55 | UniSE | [Code](https://github.com/alibaba/unified-audio/tree/main/QuarkAudio-UniSE), [checkpoint](https://huggingface.co/QuarkAudio/QuarkAudio-UniSE); training/inference scripts |
| R56 | QuarkAudio Technical Report | [Repository](https://github.com/alibaba/unified-audio), [demo](https://alibaba.github.io/unified-audio/), [models](https://huggingface.co/QuarkAudio); verify each component's release separately |
| R57 | Elevating Robust Multi-Talker ASR | Full implementation not identified; [WRConformer/ESPnet](https://github.com/yfyangseu/espnet), public recipe references |
| R58 | SSA | [Preprint](https://arxiv.org/abs/2506.22646), [NeMo](https://github.com/NVIDIA/NeMo), [Multitalker Parakeet Streaming 0.6B](https://huggingface.co/nvidia/multitalker-parakeet-streaming-0.6b-v1); inference/fine-tuning support per prior review |
| B4 | Who Spoke What When? | [tcpSemER implementation](https://github.com/popcornell/tcpsemer), not a full experimental pipeline; evaluation paper, not a central algorithm |
| R11 | RobustGER | [Code](https://github.com/YUCHEN005/RobustGER), [adapters](https://huggingface.co/PeacefulData/RobustGER), [Robust HyPoradise](https://huggingface.co/datasets/PeacefulData/Robust-HyPoradise) |

**Survey-only / reference by current preference:** R39 DASH (official code/model not identified; prior full-text access limitation), R59 E-BATS ([preprint](https://arxiv.org/abs/2506.07078), [implementation](https://github.com/JiahengDong/E-BATS), benchmark and standalone implementation), R23 HuBERT-VIC, R25 DMSUTA, audiovisual ASR (e.g. R31), microphone-array/additional-sensor approaches. Keep all in the survey; this reading priority is not evidence that they are inferior. No implementation-based exclusion without checking the actual candidate.

**Additional Vietnamese implementation reference (not a shortlist change):** VN3 PhoASR — [data-pipeline code](https://github.com/Qualcomm-AI-Research/PhoASR), [released Whisper-small checkpoint and inference example](https://huggingface.co/Qualcomm-AI-Research/PhoASR-whisper-small). Candidate fixed backend for Vietnamese experiments, not a demonstrated acoustic-noise intervention. See §6 for checkpoint/evaluation distinctions.

**Related work not counted in method totals:** C1 [CleanMel+: Narrow-Band and Full-Band Sequence Modeling for Mel-Spectrogram Enhancement](https://github.com/Audio-WestlakeU/CleanMelPlus). Full-band Mamba modeling, related to R17; README/audio samples available, prior review did not find demo/training code released. Treat as repository-linked work pending paper/venue confirmation; do not assume it has been benchmarked against R17 under identical conditions.

## 4. Surveys and evaluation references (9, outside method count)

| ID | Paper | Role |
|---|---|---|
| S1 | [An Overview of Noise-Robust Automatic Speech Recognition](https://doi.org/10.1109/TASLP.2014.2304637) (2014 TASLP). *Jinyu Li; Li Deng; Yifan Gong; Reinhold Haeb-Umbach* · [Publisher](https://ieeexplore.ieee.org/document/6732927/) | Classical feature/model compensation, uncertainty, robust training |
| S2 | [Multichannel Speech Enhancement for Automatic Speech Recognition: A Literature Review](https://doi.org/10.7717/peerj-cs.2772) (2025 PeerJ CS). *Zubair Zaland; Mumtaz Begum Mustafa; Miss Laiha Mat Kiah; Hua-Nong Ting; Mansoor Ali Mohamed Yusoof; Zuraidah Mohd Don; Saravanan Muthaiyah* · [Full text](https://pmc.ncbi.nlm.nih.gov/articles/PMC12190416/) | Multichannel mechanisms/interfaces |
| S3 | [Recent Trends in Distant Conversational Speech Recognition: A Review of CHiME-7 and 8 DASR Challenges](https://doi.org/10.1016/j.csl.2025.101901) (2026 CSL). *Samuele Cornell; Christoph Boeddeker; Taejin Park; He Huang; Desh Raj; Matthew Wiesner; Yoshiki Masuyama; Xuankai Chang; Zhong-Qiu Wang; Stefano Squartini; Paola Garcia; Shinji Watanabe* · [Publisher](https://www.sciencedirect.com/science/article/pii/S0885230825001263) | System composition, diarization and distant ASR |
| B1 | [Speech Robust Bench](https://arxiv.org/abs/2403.07937) (2025 ICLR). *Muhammad Shah; David Solans Noguero; Mikko Heikkilä; Bhiksha Raj; Nicolas Kourtellis* · [Proceedings](https://proceedings.iclr.cc/paper_files/paper/2025/hash/605e02ae04cba1ebf6a08206299e76b9-Abstract-Conference.html) | Cross-corruption ASR robustness benchmark; 114 perturbations and demographic subgroups; no universal model-size guarantee |
| B2 | [Speech Recognition in Adverse Conditions: Synthetic Transformations and Real Environmental Noise](https://doi.org/10.1186/s13636-026-00458-1) (2026 JASMP). *Sergei Katkov; Antonio Liotta; Alessandro Vietti* · [Full text](https://link.springer.com/article/10.1186/s13636-026-00458-1) | Synthetic versus real noise; Common Voice 17 English/Italian/German, off-the-shelf checkpoints and bootstrap uncertainty |
| B3 | [Assessing True Generalisability of Audio-Visual Speech Recognisers](https://doi.org/10.21437/Interspeech.2026-2583) (2026 Interspeech Long Track). *Zhaofeng Lin; Stavros Petridis; Maja Pantic; Naomi Harte* · [Proceedings](https://www.isca-archive.org/interspeech_2026/lin26m_interspeech.html) | Matched unseen MultiVSR evaluation questions whether standard LRS3 accuracy establishes generalization |
| B4 | [Who Spoke What When?](https://arxiv.org/abs/2603.22709) (2026 Interspeech, proceedings index [here](https://www.isca-archive.org/interspeech_2026)) | tcpSemER, overlapping/non-overlapping tcpWER; tests direct spoken LMs against modular systems with varying speakers/inputs. In shortlist for evaluation |
| S4 | [End-to-End Speech Recognition: A Survey](https://doi.org/10.1109/TASLP.2023.3328283) (2024 TASLP) | ASR architecture/training/decoding foundations |
| S5 | [Survey of End-to-End Multi-Speaker Automatic Speech Recognition for Monaural Audio](https://doi.org/10.1016/j.csl.2025.101925) (2026 CSL; online 2025) | Multi-speaker ASR taxonomy, attribution and output objectives |

## 5. Supplementary architectural leads (not shortlisted or counted in mapped total)

These fill gaps in the earlier discussion; they are not deeply audited or automatically recommended for implementation.

| ID | Paper / source | Relevance |
|---|---|---|
| A1 | [Serialized Output Training for End-to-End Overlapped Speech Recognition](https://www.isca-archive.org/interspeech_2020/kanda20b_interspeech.html) (2020 Interspeech) | Direct multi-talker ASR foundation; utterance-level SOT |
| A2 | [Streaming Multi-Talker ASR with Token-Level Serialized Output Training](https://doi.org/10.21437/Interspeech.2022-7) (2022 Interspeech) | Token-level SOT for streaming |
| A3 | [Improving Practical Aspects of End-to-End Multi-Talker Speech Recognition for Online and Offline Scenarios](https://arxiv.org/abs/2506.14204) (2025; venue not rechecked) | Practical CSS + SOT and offline/online trade-offs; previous decision: survey-only, not a blanket exclusion of multi-talker ASR |
| A4 | [VibeVoice-ASR Technical Report](https://arxiv.org/abs/2601.18184) (2026) · [code](https://github.com/microsoft/VibeVoice) · [model](https://huggingface.co/microsoft/VibeVoice-ASR) | Long-form direct structured speaker/time/content ASR; inspect actual overlap/noise results |
| A5 | [VibeVoice-ASR-Streaming Technical Report](https://arxiv.org/abs/2609.02812) (2026) | Streaming direct speaker-attributed ASR |
| A6 | [VibeVoice-ASR-BitNet Technical Report](https://arxiv.org/abs/2607.21075) (2026) | Low-precision long-form ASR deployment lead; verify quality and real hardware compatibility |

## 6. Vietnam-specific evidence (separate, targeted initial coverage)

The original landscape did not establish domestic literature coverage. These are initial verified leads, not a comprehensive survey of Vietnam and not necessarily eligible Q1/Q2/A/A* papers. Distinguish work in Vietnamese from work conducted by Vietnamese institutions, and direct ASR robustness evidence from adjacent datasets.

| ID | Paper / source | Relevance |
|---|---|---|
| VN1 | [Improving acoustic modeling for Vietnamese speech recognition via noise modeling](https://vujs.vn/all-issues/copy/A.0118-2025) (Nguyen Phuong Thu, Vinh University Journal of Science, 2025) | Direct noise modeling/augmentation of Vietnamese ASR; publisher abstract reports noise tags and TDNN-LSTM; full protocol/ranking not checked |
| VN2 | [Optimizing Vietnamese Speech Recognition Models Through Dataset-Level Audio and Speech Characteristics](https://doi.org/10.1145/3797912) (2026) | Directly relevant SNR/reverberation and dataset characteristics; publisher search excerpt available, full page blocked in review; verify affiliation, venue and experimental details |
| VN3 | [Vietnamese Automatic Speech Recognition: A Revisit (PhoASR)](https://aclanthology.org/2026.findings-eacl.345/) · [DOI](https://doi.org/10.18653/v1/2026.findings-eacl.345) (Thi Vu; Linh The Nguyen; Dat Quoc Nguyen, Qualcomm AI Research / Qualcomm Vietnam, 2026 Findings EACL) | Data curation and Whisper fine-tuning (adjacent D2 enabler, especially training targets and recognition objectives); [pipeline code](https://github.com/Qualcomm-AI-Research/PhoASR) and [PhoASR-whisper-small checkpoint](https://huggingface.co/Qualcomm-AI-Research/PhoASR-whisper-small). No controlled acoustic-noise robustness evidence or automatic main-conference rank attribution. |
| VN4 | [ViSQA: A benchmark dataset and baseline models for Vietnamese spoken question answering](https://doi.org/10.1371/journal.pone.0340771) (2026 PLOS ONE) | Noise-degraded Vietnamese speech and downstream ASR-error effects; adjacent evaluation rather than ASR robustness method |

### VN3 — PhoASR: data quality and a Vietnamese ASR backend

**Mechanism and relationship.** [Paper, §§3–4](https://aclanthology.org/2026.findings-eacl.345.pdf): aggregates 11 corpora, normalizes audio, checks transcript agreement with pretrained ASR (5% WER threshold), restores formatting and generates timestamp targets via forced alignment. The curated corpus totals 502.67 h (468.60 train / 18.70 validation / 15.37 test); an extended 3,100 h training mixture combines curated and minimally processed samples. Explicit reuse of Whisper (F14), and PhoWhisper-large for transcript verification. This is training-data curation and supervised fine-tuning, not waveform enhancement, test-time adaptation, or inference-time text correction. Filtering may preferentially discard difficult acoustic conditions or accents (authors' Limitations).

**Reported general ASR evidence (not a noise robustness benchmark).** [Table 6 and Appendix B](https://aclanthology.org/2026.findings-eacl.345.pdf), refined PhoASR test split; reported overall WER (%):

| Model | O-WER | N-WER |
|---|---:|---:|
| Whisper-small (pretrained) | 70.16 | 64.07 |
| PhoWhisper-small (844 h) | 33.90 | 8.97 |
| ChunkFormer-large-vi (25K h) | 32.43 | 6.89 |
| PhoASR-whisper-small-469h | 12.46 | 8.69 |
| PhoASR-whisper-small-3100h | 11.70 | 8.20 |

Here N-WER means **normalized WER**, not noise-averaged WER as in E4/E6; O-WER retains punctuation and case. The 469 h and 3100 h models were trained for 40 and 15 epochs respectively; comparisons do not isolate data cleaning or training scale. The paper studies timestamp-ratio ablation (§5.3, Table 5), but does not report controlled SNR/noise-type/reverberation sweeps.

**Released model and use in this project.** The [official model card](https://huggingface.co/Qualcomm-AI-Research/PhoASR-whisper-small) describes a Whisper-small checkpoint fine-tuned on PhoASR-3000h, excluding 100 h of CC-BY-NC-ND 4.0 data from the paper's 3100 h version. Do not attribute Table 6's 3100 h results to this released checkpoint. The card provides Transformers inference (30 s chunks, Vietnamese language, word timestamps) and low-level inference code; chunking is not evidence of causal streaming. The [official repository](https://github.com/Qualcomm-AI-Research/PhoASR) provides data preparation code, including a paper-specific configuration. Check BSD-3-Clause-Clear and Qualcomm Responsible AI license terms; the model card specifies research/education use and warns of underrepresented Central accents and rare vocabulary. No runtime or full dataset reconstruction was tested.

**Evaluation implication (project interpretation).** Use the public checkpoint as an optional fixed Vietnamese recognizer for raw-versus-processed audio comparisons (e.g., D1 / R17 / R34 where interfaces permit). Compare it with unmodified Whisper-small or PhoWhisper-small only under identical audio, decoding and text-normalization settings; measure WER/CER on held-out recordings across specified corruptions and SNRs. Check source overlap with the training corpora before choosing evaluation data. Report timestamp accuracy separately if relevant. No change to the language-agnostic research scope, taxonomy, or 11-item shortlist.

## 7. Selected quantitative evidence retained from the original landscape

All values are paper-reported, not reproduced here. Compare only within a row/protocol. The protocol cards in this section specify training resources, split, decoding, averaging and caveats. No global leaderboard or universal SOTA.

| Evidence | Within-paper comparison | Reported WER / metric | Main limitation |
|---|---|---|---|
| E1 [R17 Table VI](https://arxiv.org/html/2502.20040v2) | CHiME-4 single-channel, raw vs CleanMel-L-mask, fixed E-Branchformer | real 13.1→7.7%; simulated 15.3→9.6% | Direct Mel interface; not E3's backend |
| E2 [R33 Table I](https://arxiv.org/html/2601.04459v1) | WSJ + CHiME-4 noises, fixed Transformer-CTC, six SNR mean; raw vs refiner; Conv-TasNet vs +refiner | 65.60→59.58%; 38.75→36.10% | Synthetic test; three refinement steps; some decoding details unspecified |
| E3 [R34 Tables 1–2](https://arxiv.org/html/2602.20967v2) | CHiME-4 real channel 5; Whisper-large; raw/enhanced/fused GR-KAN MP-SENet | 6.48/15.75/5.86%; Demucs fusion 6.60%; WER-OA oracle 5.36% | Fusion not uniformly beneficial; oracle uses test references; precise Whisper subversion unresolved |
| E4 [R23 Table 1](https://www.isca-archive.org/interspeech_2025/ahn25_interspeech.pdf) | Corrupted LibriSpeech noisy-pretrained HuBERT vs VIC | N-WER clean split 7.3→5.6%; other split 17.4→15.1% | Average over noise conditions; same 4-gram/beam protocol |
| E5 [R40 Table 1](https://arxiv.org/html/2603.05231v1) | Whisper-Tiny on LibriSpeech test-other + 8 MS-SNSD noises at 10 dB; raw/SUTA/SGEM/ASR-TRA | mean WER 32.71/32.27/30.22/28.64% | Episodic adaptation/reset; not best on every noise; Vietnamese L1 in L2-Arctic is English speech |
| E6 [R31 Table 1(a)](https://proceedings.iclr.cc/paper_files/paper/2025/file/a452a7c6c463e4ae8fbdc614c6e983e6-Paper-Conference.pdf) | AV-HuBERT vs CAV2vec, LRS3 joint corruption | N-WER 6.0→5.1% | Extra video input; not clean LRS3 result |
| E7 [R50 Tables 1–3](https://www.isca-archive.org/chime_2026/li26_chime.pdf) | CHiME-9 MCoRec evaluation, composed AV system vs baseline | WER 51.99→48.67%, F1 0.834→0.910, joint error 0.373→0.289 | Different system resources; not equal-resource one-module ablation or verified leaderboard rank |

New mapped records' performance tables are **not** re-audited here. VN3 general ASR evidence is separately documented in §6. The fact that a paper claims SOTA, or a pretrained model exists, is not an empirical comparison under our proposed protocol.

### Experimental protocol cards (E1–E7)

“Direct” means the comparison was controlled within the paper, not independently reproduced. WER is lower-is-better, but pooled WER, condition-average WER, speaker-averaged WER and time-constrained meeting metrics differ. CER depends on tokenization/script; MOS/PESQ/SI-SDR are not ASR scores.

| Evidence | Benchmark, split, corruption, input | Training and backbone | Adaptation, decoding and measurement | Source |
|---|---|---|---|---|
| E1 | CHiME-4 isolated one-channel test; simulated and real partitions, environmental noise | CleanMel trained on Chinese/English clean speech, measured RIRs, DNS/RealMAN noise; ESPnet CHiME-4 E-Branchformer | Table VI direct enhanced Mel, no extra joint fine-tuning in this comparison; backend recipe referenced to ESPnet, not fully restated | [R17 Table VI and §IV](https://arxiv.org/html/2502.20040v2) |
| E2 | WSJ test utterances + CHiME-4 noise, mono; SNR −5, −2, 0, 2, 5, 10 dB | WSJ-trained 12-layer Transformer-CTC; frontend/refiner trained on WSJ/CHiME-4 mixtures and clean latents | fixed ASR, three refinement steps, arithmetic mean of six SNR WERs; exact WSJ subset and all decoding settings not specified in retrieved text | [R33 Table I and §III](https://arxiv.org/html/2601.04459v1) |
| E3 | CHiME-4 test-real channel 5, 1,320 utterances; bus/café/pedestrian/street noise | GR-KAN MP-SENet or causal Demucs trained on VoiceBank-DEMAND; Whisper-large (precise checkpoint subversion unresolved) | no parameter update; utterance-level confidence OA; backend token distributions supply confidence; WER-OA uses reference transcripts | [R34 Tables 1–2 and §3](https://arxiv.org/html/2602.20967v2) |
| E4 | LibriSpeech test-clean/test-other corrupted with MUSAN babble/music/natural at 0, 5, 10, 15 dB, mono | HuBERT-BASE; unlabeled LibriSpeech 960h robust pretraining, supervised clean train-clean-100 fine-tuning | 4-gram LibriSpeech LM, beam 1,500; N-WER average across noise types/SNRs; compare noisy-pretrained HuBERT under matched protocol | [R23 Table 1 and §3](https://www.isca-archive.org/interspeech_2025/ahn25_interspeech.pdf) |
| E5 | LibriSpeech test-other + eight MS-SNSD noises at 10 dB, mono | Whisper-Tiny (~39M); no target reference labels for adaptation | episodic model + 4-token prompt, four sampled candidates, audio-text reward; restore per utterance; WER mean across eight conditions, latency on RTX 6000 Ada | [R40 Table 1 and algorithm](https://arxiv.org/html/2603.05231v1) |
| E6 | LRS3 test; MUSAN + held-out LRS3 speech at −10, −5, 0, 5, 10 dB; object occlusion and visual noise | AV-HuBERT-Large-based 325M; noise-augmented LRS3 + VoxCeleb2 initialization; LRS3 AV fine-tuning | Table 1(a), matched baseline fine-tuning but distinct pretraining/uptraining; N-WER average of four audio noise types × five SNRs; synchronized video extra input | [R31 Table 1(a) and §5](https://proceedings.iclr.cc/paper_files/paper/2025/file/a452a7c6c463e4ae8fbdc614c6e983e6-Paper-Conference.pdf) |
| E7 | CHiME-9 MCoRec eval split, concurrent conversations/strong overlap, far-field audio and video/face tracks | baseline AV-HuBERT CTC/attention; Whisper-medium-derived dual-use AVSR fine-tuned on LRS2, VoxCeleb2, AVYT, AVYT-mix and challenge train | beam 8, length penalty 0.4 for dual-use; development-selected checkpoint/policies; macro F1, speaker-averaged WER, joint ASR/clustering metric; different resources | [R50 Tables 1–3 and §3](https://www.isca-archive.org/chime_2026/li26_chime.pdf) |

### Interpretation and oracle evidence

- E1 supports direct Mel recovery for the tested E-Branchformer, not a direct comparison with E3's Whisper. E2 shows latent repair can complement waveform processing, not that it always does. E3 shows enhancement can hurt a strong backend; raw 6.48%, GR-KAN enhanced 15.75%, fused 5.86%; Demucs fused 6.60% worsens raw. Conf-OA soft versus hard switching, utterance versus frame-level fusion, confidence miscalibration and added inference cost are meaningful research issues, not guaranteed gains.
- E4's split names denote corrupted versions, not clean WER. E5's mean is not the Gaussian-noise ablation or highest-confidence subset; L2-Arctic Vietnamese L1 means English spoken by Vietnamese-L1 speakers. E6's 5.1% is joint-corruption N-WER, not clean LRS3 WER. E7 uses the evaluation split; strong dev gaze results do not guarantee eval F1.
- E3 WER-OA oracle 5.36% uses reference transcripts for weights, unlike Conf-OA 5.86%. Clean Mel/reference signals in R17 are diagnostic ceilings, not deployable input. Oracle diarization in R03 comparison is privileged. F19 best-N candidate selected using reference bounds only candidate selection. R20/R49 close-talk/timestamps are legitimate declared training supervision, not inference inputs.

### What evidence can support about SOTA

| Setting | Supported reading and limit |
|---|---|
| Fixed audio-only recognizer | D1 can improve interfaces; no universal frontend winner |
| Broad audio-only ASR | D2 supplies base robustness; B1 covers many perturbations, not all checkpoints/domains |
| Far-field overlap | S3 demonstrates composed systems; not current CHiME-9 rankings |
| Target-domain/streaming shift | R40 best among tested mean baselines, R41 newer objective; no unified TTA protocol |
| Audio + video | D5 helps controlled AV settings; B3 questions generalization, inputs unequal to audio-only |
| Contextual terminology | D4 may improve critical words; also assess entity/false-correction errors, not universal acoustic SOTA |

At the original cutoff the [CHiME-9 MCoRec results page](https://www.chimechallenge.org/challenges/chime9/task1/results) exposed metric definitions but no populated leaderboard rows to the retrieval reader. E7's 0.289 is a paper result, not a verified winning rank. R38 remains a paper-reported preprint claim. No current universal SOTA is verified.

### Evaluation discipline

Define the output first: single-target transcript, all speakers' text, speaker-attributed or timestamped text. Ordinary WER/CER, cpWER/tcpWER, DER, tcpSemER, SI-SDR and perceptual quality answer different questions. Do not collapse speaker assignment and transcription errors. Compare raw versus processed under matched recognizer/test inputs; distinguish robustness across noise/SNR/reverb/overlap from ablation of a component. Report inference costs when material. No test-reference selection or undeclared oracle diarization/clean targets. N-best oracle bounds candidate selection only. No assumption that perceptual or separation gains imply ASR gains. For generative restoration, assess phonetic/content preservation and hallucination as appropriate. For TTA, declare update/reset policy and target labels. Report limitations of synthetic vs real environments.

### Venue and source verification

Original ranking snapshots: [ICLR](https://portal.core.edu.au/conf-ranks/2273/), [NeurIPS](https://portal.core.edu.au/conf-ranks/98/), [CVPR](https://portal.core.edu.au/conf-ranks/604/) ICORE2026 A*; [NAACL](https://portal.core.edu.au/conf-ranks/1648/) and [Interspeech](https://portal.core.edu.au/conf-ranks/494/) ICORE2026 A; [ACL/EMNLP](https://portal.core.edu.au/conf-ranks/?by=rank&page=1&search=A%2A&sort=atitle&source=CORE2023) CORE2023 A*; [ICASSP](https://portal.core.edu.au/conf-ranks/2042/) ICORE2026 Multiconference / CORE2023 B. Inherited, not independently rechecked this revision. Do not transfer main-venue rank to Findings/Industry/workshops or count preprints as peer-reviewed. Verify year/category/title and ranking source for each paper used to satisfy the rubric; journal quartiles are not established by this catalog. The [IEEE January 2026 title list](https://open.ieee.org/wp-content/uploads/IEEE-Title-List-January-2026.pdf) Q1 snapshot referred to a predecessor journal title/ISSNs, not every renamed TASLP title/year. Ranking subject fields: ICLR/NeurIPS 4611 (machine learning), CVPR/ICASSP 4603 (computer vision and multimedia computation), ACL/EMNLP/NAACL/Interspeech 4602. ICORE2026 and CORE2023 ranks are snapshots rather than retroactive rankings of every edition.

## 8. Audit record and remaining gaps

- The 75 original mapped works and six original survey/evaluation references were reconciled by stable ID, not re-read. Eight missing mapped works, one evaluation work, two surveys and one repository-linked record reconcile the handoff. ClearerVoice and QuarkAudio are kept as enabling contributions; the evaluation paper is separate. The shortlist remains 11.
- Additional prior-discussion/architecture leads and Vietnam-related sources are clearly distinguished; no full new search, no exhaustive systematic review, no complete old 43-paper historical delta, no independent reproduction. The original search used bounded OpenAlex expansion and had Semantic Scholar rate limits and other retrieval/audit limitations. Do not infer that an omitted paper does not exist.
- Publication-year corrections: R52 2026 volume (online 2025), R57 2026 journal version (2025 preprint), R55 2026 Interspeech (2025 preprint); R59 NeurIPS 2025. B4 is listed in the 2026 Interspeech official index even though the arXiv comment still says submitted. R53 companion repo identified. R55 and B4 individual proceedings pages were not retrieved successfully; official index and arXiv/author evidence were used. Negative code-availability claims are provisional.
- **30 November targeted update:** expanded existing VN3 with paper/model identity, data pipeline, Table 6 results, public checkpoint, license and evaluation boundaries. The public 3000 h checkpoint differs from the 3100 h paper model. No new paper IDs, P/S assignments or shortlist items were added; inventory remains unchanged.
- This document is self-contained: protocol cards, diagrams, contribution relationships, application map and search limitations are incorporated. The catalog is a working index for selection, not a frozen taxonomy. Further high-value searches should target unresolved questions and actual feasibility rather than recreate the entire survey.

### Retrieval and verification history

**6 November 2026 (Asia/Ho_Chi_Minh):** foundational search and 51 recent mapped papers. **29 November 2026:** targeted reconciliation of handoff papers and related leads; no exhaustive updated search. **30 November 2026:** targeted VN3/PhoASR check of ACL Anthology, paper §§3–6/Table 6, the Hugging Face model card and repository README search result; no runtime test. The original retrieval was guided by [research-lit](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep/blob/main/skills/research-lit/SKILL.md), [semantic-scholar](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep/blob/main/skills/semantic-scholar/SKILL.md), [openalex](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep/blob/main/skills/openalex/SKILL.md), [deepxiv](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep/blob/main/skills/deepxiv/SKILL.md), [mermaid-diagram](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep/blob/main/skills/mermaid-diagram/SKILL.md), and [citation-audit](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep/blob/main/skills/citation-audit/SKILL.md). No idea generation, training or experiments were performed in that search.

| Retrieval layer | Executed work | Limitation |
|---|---|---|
| Surveys/evaluation | S2, S3, B1–B3 for complementary scopes | No canonical taxonomy or universal leaderboard established |
| Broad discovery | noise/adverse/robust ASR, enhancement, dereverberation, spatial filtering, separation, target speaker, denoising SSL, consistency, PEFT, TTA, GER, contextual biasing, missing modalities | Curated search; no systematic screening denominator |
| Venue search | ISCA 2024–2026, ACL Anthology, ICLR/NeurIPS/PMLR, CVF, IEEE/publishers | Some reader failures; direct primary pages/PDFs where available |
| Semantic Scholar | Public graph query attempted | HTTP 429; no completed citation graph or citation-count ranking |
| OpenAlex | API search and bounded forward-citation expansion for CleanMel, R-Spin, CAV2vec, DSUTA | At most 25 citing records per seed; some incomplete reference lists |
| Backward search | PIT→GPIT, HyPoradise→RobustGER, OA→Conf-OA, M2M/SuperM2M→later mixture methods | Co-citation is not method inheritance |
| Deep reading | Selected original methods, sections, tables, author PDFs | DeepXiv CLI unavailable; progressive reading via primary sources |
| Metadata audit | Original titles, authors, status, selected Crossref records and author repositories | No independent cross-model citation-audit service; formal ARIS LaTeX audit not certified |

The initial 75-work search had checked primary identities or original papers; most mechanism tags derive from abstracts/method descriptions, with targeted checks for E1–E7. R45/R46 acceptance was supported by author records, not independently inspected publisher versions. R38/R51 were preprints at the cutoff. Preprint/publication versions were merged by DOI/arXiv identity, title, authors and explicit version information; a DataCite arXiv DOI does not establish peer review. Volume/venue year takes precedence over first preprint (R19, R37, R52, R55, R57); R37 and R52 were online in 2025. No complete historical set difference against the earlier unidentified 43-paper catalog was available; this is an inherited historical limitation, not an omission of any of the 75 supplied records.

### Inventory reconciliation

P/S counts are credited paper–direction relations, not papers; U-only uses are excluded. The original recent carry-over set visible during the 6 November search was R09, R11, R17, R31, R33, R34, R39, R40, R42. The reported 42 other records were new relative to that visible baseline only, not necessarily to every entry of the earlier 43-paper catalog.

| Corpus/year | Unique mapped papers | D1 | D2 | D3 | D4 | D5 | Assignments |
|---|---:|---:|---:|---:|---:|---:|---:|
| Original 2024 | 16 | 5 | 5 | 3 | 3 | 4 | 20 |
| Original 2025 | 16 | 6 | 5 | 6 | 3 | 2 | 22 |
| Original 2026 | 19 | 9 | 4 | 6 | 4 | 5 | 28 |
| Consolidated 2024 | 17 | 6 | 5 | 3 | 3 | 4 | 21 |
| Consolidated 2025 | 20 | 9 | 6 | 7 | 3 | 2 | 27 |
| Consolidated 2026 | 22 | 12 | 6 | 6 | 4 | 5 | 33 |
| Consolidated all years | 83 | 38 | 26 | 18 | 13 | 13 | 108 |

24 foundation papers and their 27 assignments are unchanged; original total 75/97. Nine visible carry-over and 42 new-to-visible records comprised the original 51 recent records. The consolidated count is independent of the additional surveys, architecture leads, repository-only entry and Vietnam leads. The earlier five Mermaid sources had structural checks but image rendering failed because a headless browser was unavailable. Five editable diagrams are retained; no new rendered-image QA is claimed.
