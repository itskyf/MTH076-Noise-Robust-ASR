# Track C follow-up · 30 November 2026 (+07)

This follow-up starts from `551ac5a`. The [formal comparison](../../../COMPARISON.md), [Track C results](../../RESULTS.md), and accepted [offline demos](../DEMO_INDEX.md) remain the baseline for report writing.

## Questions and frozen checks

- **Vietnamese transfer.** Does local separation preserve both voices while V0 loses their global assignment, and which frozen intervention changes that outcome? Split eight disjoint evaluation speaker pairs (16 speakers, 32 utterances, 32 mixtures) from a separate smoke pair. Each pair contributes two distinct source-utterance pairs, each rendered with a 250 ms gap and with aligned starts. Selection uses official speaker metadata, duration and seed `20261130`. Same source recordings and decoder across V0, V3, V8 and V9. Bit-exact comparison to the official V0 pipeline on two smoke inputs. Isolated-source ASR is an oracle anchor. Conditions are 0% and 77.2–100% overlap of utterance intervals (gaps within a recording are unavailable). Source-window RMS matched for about 0 dB SIR, whole-signal SIR −1.12 to +1.11 dB. No reference speaker count at inference.
- **Additive-noise scope.** Does the V0/V9 contrast persist when the same RIRS point-source noise is raised from +5 to 0 dB SNR? Use the 48 main English test mixtures at four nominal overlap levels, with matching noise file, offset, recipe and speaker sources across SNRs. Replayed clean and +5 controls on the same host address environment differences. This is a paired follow-up on previously viewed mixtures. Speakers recur among mixtures.
- **Low-overlap routing.** CPU replay of a simple reference-free switch. Choose V9 when the fraction of predicted frames with at least two speakers is at least a threshold, otherwise V0. Fit threshold on 16 main dev cases only. Inspect saved main, confirmation and +5 dB outputs as replays of the new policy.

## Data and readiness

The pinned VIVOS archive (1,474,408,300 bytes) took 504.75 s at 2.92 MB/s and passed the official SHA-256. The separate test prompts also passed SHA-256. The archive/metadata join yielded 760 recordings from 19 speaker IDs. ID scan found zero prior VIVOS IDs. This verifies recoverable IDs, and Whisper training membership remains unknown. The earlier partial archive is intact. The CPU stimulus script took 7.4 s for VIVOS. Audio is CC BY-NC-SA 4.0, and local artifacts retain IDs and hashes. [VIVOS](https://huggingface.co/datasets/AILAB-VNUHCM/vivos) · [Pinned files](https://huggingface.co/datasets/AILAB-VNUHCM/vivos/tree/3cbfb2502e5e84776b4b778b020a09759f723f52/data)

Two Vast RTX 3090 hosts, total quoted compute and storage rate $0.4178/h. The local GPU was unused. The compatible setup uses the image Torch 2.14.1+cu132, Pyannote 4.1.1, SpeechBrain 1.1.2, Transformers 5.24.1, cached gated PixIT files and pinned public Whisper/WavLM files. SSH access was restored by attaching the existing public key to each rental. The separation extra conflicted with the current TorchMetrics dependency. The run uses the inference-only Asteroid wheel and the prior SpeechBrain loader compatibility patch. VIVOS smoke took 9.0 s for separation/diagnostics and 12.1 s for ASR, including 6.1 s and 3.1 s of model load. English smoke took 4.2 s and 5.7 s. The replica matched official V0 bit-for-bit on all four smoke inputs.

Both follow-ups were complete ahead of the 15:30 gate. VIVOS evaluation took 28.8 s for separation and 154.5 s for decoding. The English primary run took 27.7 s and 88.2 s, with 50.2 s and 182.7 s for same-host controls. Maximum measured Torch allocation was 3.37 GiB. The export verified all 180 evaluation and smoke rows and all 948 stream-waveform hashes. The VI host was released at 14:54 and the EN host at 14:58 after export. Estimated compute and storage cost was about $0.15 from the quoted rates and contract lifetimes. A final invoice was unavailable at the handoff.

## Observed · Vietnamese VIVOS transfer (exploratory)

| Overlap by utterance intervals | V0 default | V3 separated embeddings | V8 active-frame filter | V9 both changes | Isolated-source ASR (oracle) |
| --- | --- | --- | --- | --- | --- |
| 0%, 16 mixtures | 40.1% (142/354) | 59.0% (209/354) | 40.1% (142/354) | 59.0% (209/354) | 10.2% (36/354) |
| 77.2–100%, 16 mixtures | 80.5% (285/354) | 80.5% (285/354) | 78.8% (279/354) | 41.0% (145/354) | 10.2% (36/354) |

All 32 mixtures scored. Entries are pooled cpWER with explicit token edit counts. The isolated-source anchor uses the assigned source directly and gives the same token count under known correspondence. Isolated-source CER is 85/1,524 (5.6%) for each condition. Three high-overlap mixtures were longer than 5 s. Simultaneous and staggered scheduling also affect duration and chunk count.

The default filter admitted 0.44 embeddings per high-overlap mixture on average and V0 produced one cluster in 16/16. V3 alone left this unchanged. V8 admitted 2.38 embeddings per mixture and produced one cluster in 11/16. With the same active-frame filter and separated-source embeddings, V9 produced one cluster in 2/16. Dummy streams fell from 17 to 3. At zero overlap, V3 and V9 each produced more than two clusters in 6/16 mixtures versus 1/16 for V0 and V8. This replicates both the high-overlap mechanism and a low-overlap failure mode on a second corpus. The remaining 30.8-point gap between V9 and the isolated-source anchor at high overlap constrains any performance claim.

High-overlap diagnostics with reference matching show **+1.86 dB local SI-SDRi** over the input mixture (40/40 source–chunk matches). Mean same-chunk cosine between the two reference-matched speakers was **0.684** on mixture crops and **0.254** on separated crops, over 15 mixtures with a valid comparison. Reference-matched assignment collisions fell from 20 to 2 chunks. This shows stronger global assignment after V9 alongside modest local separation on this corpus.

At high overlap V9 helped 11 mixtures, hurt three and tied two. Seven of eight disjoint speaker pairs improved in pooled edits. For `pair03_1/high`, V9 increased the cluster count from one to two while increasing errors from 11 to 17 of 19 reference tokens, with a generic subscription phrase on one output. At zero overlap `pair02_1/low` went from two to five clusters and from 1 to 19 edits over 24 tokens. Causal language claims and generalization to real meetings are outside this design. The eight speaker pairs support descriptive deltas only. In the digit-free subset high-overlap edits still fell (215 → 115 / 267 tokens), and low-overlap edits still rose (126 → 194 / 292).

## Observed · matched English additive-noise follow-up

| Nominal overlap · 12 mixtures each | Reference tokens per SNR | Clean V0 → V9 | RIRS +5 dB V0 → V9 | RIRS 0 dB V0 → V9 |
| --- | ---: | --- | --- | --- |
| 0% | 387 | 21.7 → 23.3% (84 → 90 edits) | 52.5 → 55.8% (203 → 216) | 59.9 → 58.4% (232 → 226) |
| 20% | 342 | 43.6 → 28.7% (149 → 98) | 36.0 → 39.2% (123 → 134) | 36.5 → 40.4% (125 → 138) |
| 60% | 359 | 52.6 → 7.8% (189 → 28) | 66.0 → 23.1% (237 → 83) | 69.4 → 46.5% (249 → 167) |
| 100% | 339 | 59.3 → 5.9% (201 → 20) | 59.6 → 27.7% (202 → 94) | 69.0 → 47.2% (234 → 160) |

All 144 mixture-condition rows scored on the same remote host with the same English Whisper decoder and fixed pipeline settings. Clean and +5 dB edit totals differ from the historical local outputs in 14 of 192 system-case entries, so use the same-host rows in this table. Across 60% and 100%, V9's cpWER gain survives at 0 dB but shrinks to 22.8 and 21.8 percentage points. The noisy 20% cells favor V0.

At nominal 100% overlap, reference-matched local SI-SDRi over the corresponding mixture drops from +10.80 dB clean (96/96 matches) to +6.72 dB at +5 dB (96/96) and +5.86 dB at 0 dB (94/96). At 0 dB V9 still reduces one-cluster outcomes from 9 to 4 and dummy streams from 11 to 5 at 100%. At 60% the corresponding reductions are 10 to 4 and 12 to 5. Both local separation quality and residual global assignment failure coexist as SNR falls.

The additive corruption uses the existing RIRS point-source noise clip and offset for each mixture. Measured RMS SNR after encoding was 0.00023–0.00029 dB for the new condition. The peak cap changes gain in five of 48 mixtures at 0 dB. On the matched unity-gain subset, V9 still saves 58 of 296 reference-token edits at 60% and 74 of 339 at 100% at 0 dB. This follows one noise recipe on 48 previously studied mixtures from 28 speakers. Renders at the three SNR settings are repeated observations. Report descriptive differences without a new confirmation or confidence interval.

## Observed · cached routing replay

On dev, the threshold grid `[0,.02,.05,.1,.2,.3,.5,1.01]` had pooled edit counts `[47,62,62,62,74,76,112,139]` over 362 reference words. Dev selected 0.0, which routes every case to V9. At 0% overlap in dev, V9 made 14 edits and V0 made 29 on 78 reference words. In the previously viewed confirmation replay at 0%, V9 made 20 more edits than V0 across 12 mixtures. The simple switch gives no dev-supported solution to over-clustering. Predicted overlap in the English 0% group averages 0.0% on the main clean test and 6.8% at +5 dB, a further limitation on transferring this gate.

Run `python3 experiments/C_pixit/vi_transfer/redirect/cached_policy.py`. Per-case rows and threshold scores are in `data/gold/C/vi_transfer_redirect/cached_policy.json`.

## For the report and slides

> Với cùng Whisper-large-v3, V9 giảm cpWER từ 80,5% xuống 41,0% trên 16 hỗn hợp VIVOS chồng lấn cao. Số ca chỉ có một cụm giảm từ 16 xuống 2. Ở 16 hỗn hợp không chồng lấn, cpWER tăng từ 40,1% lên 59,0%. Trên tiếng Anh với nhiễu RIRS ở 0 dB, V9 vẫn giảm khoảng 22 điểm phần trăm ở hai mức chồng lấn danh định 60% và 100%, nhưng lợi ích thu hẹp khi tăng nhiễu từ +5 xuống 0 dB.

This strengthens C if the project centers on speaker interference and the conditions under which assignment repair survives environmental noise. A is the more direct evidence for single-speaker additive noise and whether confidence improves fusion. The formal A–D results remain the basis for the course ablations, and the choice of central direction stays with the orchestrator. A fresh A-VI pilot and changes to B/D were lower priority than resolving these two C scope gaps. The report agent can reuse the table and paragraph now. Herdr exposed only this agent, so the handoff is through the orchestrator.

## Regenerate and audit

From the same experiment checkout, place the pinned audio archive and test prompts under `data/silver/C/vi_transfer_redirect/`. The preparation code validates both hashes before reading the archive and never extracts the train split.

```bash
p=experiments/C_pixit/vi_transfer/redirect
inputs=data/silver/C/vi_transfer_redirect
results=data/gold/C/vi_transfer_redirect
url=https://huggingface.co/datasets/AILAB-VNUHCM/vivos/resolve/3cbfb2502e5e84776b4b778b020a09759f723f52/data
mkdir -p "$inputs"
curl -fLsS "$url/vivos.tar.gz?download=true" -o "$inputs/vivos.tar.gz"
curl -fLsS "$url/prompts-test.txt.gz" -o "$inputs/prompts-test.txt.gz"
data/envs/prep/bin/python "$p/prepare.py" vi
data/envs/prep/bin/python "$p/prepare.py" en
python3 "$p/cached_policy.py"
```

Copy the runner, `experiments/C_pixit/pixit_stages.py`, `spikes/{asr,ms_metrics,sisdr}.py`, the chosen manifest and its `audio`/`sources` files preserving repository-relative paths onto the CUDA 13.2 Vast PyTorch image. Under `hf/hub`, copy the PixIT pipeline config checkpoint `9486b106945ae0cc0784041a08bfcdba5edadfb9`, separation checkpoint `4d38e95cfd067c894b8b60b00761831fb01e4a8c` and ECAPA `0f99f2d0ebe89ac095bcc5903c4dd8f72b367286` from an authorized cache, including snapshot files and `refs/main`. Resolve any external symlinks during copy. The loader compatibility patch uses that cached ECAPA revision, as in the preceding local setup. The public models are pinned in `vast_setup.sh`. Run from the VM project root.

```bash
p=experiments/C_pixit/vi_transfer/redirect
inputs=data/silver/C/vi_transfer_redirect
results=data/gold/C/vi_transfer_redirect
bash "$p/vast_setup.sh"
export HF_HOME="$PWD/hf" HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 OMP_NUM_THREADS=2 MKL_NUM_THREADS=2
py=/venv/main/bin/python
for suite in vi_smoke vi_eval en_smoke en_eval en_controls; do
  variants=V0_auto,V9_filt_sep
  if [[ "$suite" == vi_* ]]; then variants=V0_auto,V3_sepemb,V8_filt_mix,V9_filt_sep; fi
  args=()
  if [[ "$suite" == *_smoke ]]; then args+=(--check); fi
  "$py" "$p/run.py" stage "$inputs/$suite.jsonl" "$results/$suite" --variants "$variants" "${args[@]}"
  "$py" "$p/run.py" decode "$inputs/$suite.jsonl" "$results/$suite" --variants "$variants"
  "$py" "$p/run.py" score "$inputs/$suite.jsonl" "$results/$suite"
done
```

After export back to the experiment checkout, regenerate the tables.

```bash
python3 "$p/summarize.py" "$inputs/vi_eval.jsonl" "$results/vi_eval" > "$results/vi_summary.json"
python3 "$p/summarize.py" "$inputs/en_eval.jsonl" "$results/en_eval" \
  "$inputs/en_controls.jsonl" "$results/en_controls" > "$results/en_summary.json"
```

`stage.json` and WAVs preserve local-to-global diagnostics and streams. `decode.json` preserves raw hypotheses and the near-silent-stream guard. `scores.json` preserves normalized texts, token edits, denominators, assignment permutation and missed-case list. Runtime JSON records wall time and GPU memory. The Vietnamese scorer runs NFC, lowercase, punctuation removal and whitespace normalization while preserving `mã/má/mạ` and `đ/d`. The error unit is a whitespace-delimited orthographic token. Character counts for the isolated-source anchor include normalized spaces. Counts pool edits over reference tokens, including extra and missing streams. No DER was estimated from Vietnamese whole-utterance intervals.
