# Track D follow-up · CleanMel under speaker motion

**Question.** How does speaker speed change the WER reduction from CleanMel at a fixed
microphone distance and reverberation level? CleanMel models a time-invariant RIR and reports
ASR on the static RealMAN subset. RealMAN also records moving sources and describes artifacts
from coarse simulation of source motion. [CleanMel §II and §IV](https://arxiv.org/pdf/2502.20040) · [RealMAN §1](https://arxiv.org/pdf/2406.19959)

## Adapted protocol

- **Speech and noise.** Reuse the 84 Track D LibriSpeech test utterances from 28 speakers with
  their original transcripts. Before testing, run a separate inference check on two Track D
  development utterances. For each test utterance, render all three speeds in quiet and at
  0 dB SNR. In the noisy condition, reuse the original Track D MS-SNSD file assignment and
  tile from sample zero. Match wet speech RMS to dry speech RMS so the same noise samples and
  level apply at all speeds. Use one peak-limiting gain across the six versions.
- **Geometry and reverberation.** The source follows a horizontal circle of radius 1.5 m about
  the microphone at 0, 0.5 or 1.5 m/s. Each utterance has a seeded midpoint angle and direction
  shared across speeds. The static source stays at that angle. Direct-path alignment preserves
  the dry timing. Six first-order reflections vary in delay and relative gain, with fixed
  summed squared path gain. All poses use the same diffuse late tail with nominal RT60 of
  0.45 s and the same room, 6 × 5 × 3.2 m. The simulator varies early reflections while fixing
  microphone distance and tightly matching snapshot DRR and decay. [Acoustic spike](../../../spikes/RESULTS.md#18-cleanmel-motion-feasibility-2026-12-12)
- **Recognition.** Compare raw audio with direct enhanced log-Mel from the original Track D
  offline L-map checkpoint. Use ESPnet REVERB Transformer with its character LM in FP32 for
  both paths, beam 20, CTC weight 0.3 and LM weight 1.2. The direct-Mel path bypasses Vocos in
  the recognizer. The clean waveform is used to render the input and compute the frontend's
  diagnostics. Score with the same Whisper English text normalizer as Track D.
- **Primary comparison.** In each noise condition, compute corpus WER from total edits and
  reference words. CleanMel gain is raw WER minus direct-Mel WER. Subtract the static gain from
  each moving gain. A positive difference means a larger enhancement benefit under motion.
  Resample speakers jointly across speeds and recognition paths 10,000 times for paired 95%
  percentile intervals. The intervals describe this speaker sample under the chosen simulation.

The circular path excludes radial motion and keeps direct-path delay fixed. The model omits
changes in source directivity, higher-order moving reflections and variation in the diffuse
tail. It tests a controlled early-reflection effect with one room and one recognizer whose
training domain differs from LibriSpeech. RealMAN provides a possible external validity check
for recorded motion.

## Observations

The acoustic feasibility spike passed on Google Colab CPU. On Colab T4, the inference
smoke test produced raw and enhanced hypotheses for all 12 inputs from the two development
utterances. The full Colab L4 test completed all 504 pairs across the six conditions, with
84 utterances and 1,513 reference words per condition.

**Input checks on the test set.** All 504 enhanced Mel arrays were finite and matched the
expected 80 bins and 128-sample hop. The maximum waveform peak was 0.95. For every noisy
input, the SNR measured from the saved waveforms was within 5 × 10⁻⁸ dB of 0 dB. Across the
three speeds, reconstructed noise differed by less than 7 × 10⁻⁸ relative RMS. The
within-utterance DRR range across speeds was 0.31 dB at the median, 0.73 dB at the 95th
percentile and 1.17 dB at the maximum. This speech-dependent DRR reflects interference among
the simulated reflections.
The input checks, package versions and checkpoint hashes are in
`data/gold/D/motion/test/audit.json`.

**Observed ASR results.** WER is in percent. Gain is the WER reduction from CleanMel in
percentage points (pp). Brackets give the paired 95% speaker-bootstrap interval. Each
motion contrast uses the stationary gain at the same noise level.

| Condition | Speed (m/s) | Raw WER (%) | Direct Mel WER (%) | Gain (pp) | Gain minus static (pp) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Reverb only | 0 | 35.29 | 22.93 | +12.36 [9.57, 15.22] | Baseline |
| Reverb only | 0.5 | 35.23 | 23.79 | +11.43 [8.96, 14.08] | −0.93 [−2.93, +1.14] |
| Reverb only | 1.5 | 35.16 | 24.06 | +11.10 [8.36, 13.84] | −1.26 [−3.41, +0.88] |
| Reverb + noise, 0 dB | 0 | 92.27 | 41.44 | +50.83 [45.37, 56.20] | Baseline |
| Reverb + noise, 0 dB | 0.5 | 89.36 | 45.60 | +43.75 [37.89, 49.40] | −7.07 [−10.30, −3.88] |
| Reverb + noise, 0 dB | 1.5 | 90.22 | 43.16 | +47.06 [40.77, 53.11] | −3.77 [−7.51, +0.06] |

CleanMel reduced WER in all six cells. With reverberation alone, both motion contrasts
included zero. With 0 dB noise, the 0.5 m/s contrast showed a reduction in gain and the
1.5 m/s interval included zero. The 0 dB point estimates put the largest reduction in gain
at 0.5 m/s, leaving the relationship between speed and gain unresolved.

At 0 dB and 0.5 m/s, raw WER was 2.91 pp lower and enhanced WER was 4.16 pp higher than in
the static cell. Both shifts contributed to the 7.07 pp reduction in gain. The paired
intervals are reported per contrast. Their scope is the chosen room model, corpus and
recognizer.

## Reproduce on Colab

Stage the repo scripts, original `data/silver/D/manifest.jsonl` and `wav_in/clean__*.wav`,
and `data/bronze/ms_snsd/` in `/workspace/p` on Colab. With Colab's default layout, make
`/workspace` point to a writable directory under `/content`. This recipe uses Python 3.13, the
Track D torch 2.10 / Mamba 2.3.2 wheel and the public Track D checkpoint mirrors.

```bash
cd /workspace/p
python spikes/cleanmel_motion.py
bash experiments/D_cleanmel/vm_setup_D.sh reverb-only
bash experiments/D_cleanmel/motion/run_colab.sh dev
bash experiments/D_cleanmel/motion/run_colab.sh test
```

Inputs and manifests are under `data/silver/D/motion/{dev,test}/`. Predictions, edits and metrics
are under `data/gold/D/motion/{dev,test}/`. The decoder resumes from completed rows when rerun
in the same runtime with the same inputs. Scoring requires raw and enhanced predictions for
every manifest row.
