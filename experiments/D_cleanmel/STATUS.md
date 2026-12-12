# Track D (CleanMel / CleanMel+) status

Done. The full report (problem, provenance, tables with CIs, controls, ablations, mechanisms, limitations) is `RESULTS.md`; figures are in `figures/`; per-utterance data in `data/gold/D/`, manifests in `data/silver/D/`.

- Speaker-motion follow-up complete on Google Colab. The [acoustic spike](../../spikes/RESULTS.md#18-cleanmel-motion-feasibility-2026-12-12) passed and the [paired experiment](motion/RESULTS.md) decoded all 504 inputs from 84 test utterances.
- CleanMel+: code and checkpoints are not released (repo has a README and a demo page only); studied from the demo page, nothing reproduced.
- Compute: one Vast.ai RTX 3090 (instance 63254985, $0.22/h), about 3.8 h of rental (about $0.85); destroyed after all artifacts were copied to `data/gold/D/`. No credentials were sent to the VM.
- Completed: vocoder-isolating controls (two recognizers), checkpoint ablations (map/mask, S/L, online), Mel-quality vs WER, Mel-floor mechanism test, second recognizer on real noisy Mandarin.
- Not done: ESPnet decoding of the dev split, PESQ, joint fine-tuning.
