#!/usr/bin/env bash
# Run after vm_setup_D.sh reverb-only. The repo and Track D inputs are in /workspace/p.
set -euo pipefail
split=${1:?pass dev or test}
cd /workspace/p
track=experiments/D_cleanmel
silver="$PWD/data/silver/D/motion/$split"
gold="data/gold/D/motion/$split"
tag="motion_$split"
enhanced="/workspace/out/$tag"
shopt -s nullglob
asr=(/workspace/asr_models/reverb/exp2/*)
lm=(/workspace/asr_models/reverb/exp3/*)
[[ ${#asr[@]} == 1 && ${#lm[@]} == 1 ]]
mkdir -p "$gold"
source /workspace/venv_cm/bin/activate
export OMP_NUM_THREADS=2 OPENBLAS_NUM_THREADS=2 MPLBACKEND=Agg
python "$track/motion/prep.py" "$split"
python "$track/cm_patch_D.py" /workspace/CleanMel
if [[ ! -f "$enhanced/.complete" ]]; then
  CM_REFMAP="$silver/refmap.json" bash "$track/cm_infer_D.sh" "$tag" offline L map "$silver/wav_in"
  touch "$enhanced/.complete"
fi
shards=1
[[ $split != test ]] || shards=3
pids=()
predictions=()
for ((index=0; index<shards; index++)); do
  result="$gold/predictions_$index.jsonl"
  python "$track/espnet_asr_D.py" /workspace/CleanMel_asr "${asr[0]}" "${lm[0]}" \
    "$silver/wav_in" "$enhanced" "$silver/names.txt" "$result" --kinds raw,mel --shard "$index/$shards" \
    >"$gold/espnet_$index.log" 2>&1 &
  pids+=("$!")
  predictions+=("$result")
done
status=0
for pid in "${pids[@]}"; do
  wait "$pid" || status=1
done
[[ $status == 0 ]]
python "$track/motion/score.py" "$split" "${predictions[@]}"
