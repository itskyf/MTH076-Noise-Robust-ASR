#!/bin/bash
# NeMo multitalker-parakeet-streaming-0.6b-v1 + streaming Sortformer v2.1 on the Track C mixtures (system-level reference; own recognizer + own diarizer). ~6 GB GPU: run alone.
# Usage (repo root): bash experiments/C_pixit/run_nemo.sh ; then data/envs/me/bin/python experiments/C_pixit/nemo_score.py
mkdir -p data/gold/C/nemo
data/envs/nemo/bin/python data/bronze/repos/NeMo/examples/asr/asr_cache_aware_streaming/speech_to_text_multitalker_streaming_infer.py \
  asr_model=data/models/nemo_multitalker-parakeet-streaming-0.6b-v1.nemo diar_model=data/models/nemo_diar_streaming_sortformer_4spk-v2.1.nemo \
  att_context_size="[70,13]" manifest_file=data/silver/C/nemo_in/manifest.jsonl output_path=data/gold/C/nemo/seglst.json diar_output_rttm_dir=data/gold/C/nemo/rttm colored_text=false batch_size=1
