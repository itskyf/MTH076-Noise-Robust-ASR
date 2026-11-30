#!/usr/bin/env bash
# Run CleanMel (patched predict) over data wavs. Usage on VM: bash cm_infer_D.sh TAG MODE SIZE OUTPUT [WAV_DIR]
#   TAG: output dir name under /workspace/out ; MODE offline|online ; SIZE S|L ; OUTPUT map|mask. Mirrors CleanMel/shell/inference.sh (local ckpts from the HF snapshot).
set -euo pipefail; TAG=$1; MODE=$2; SIZE=$3; OUTPUT=$4; WAV=${5:-/workspace/p/data/silver/D/wav_in}
cd /workspace/CleanMel; source /workspace/venv_cm/bin/activate; export PYTHONPATH=/workspace/stubs:/workspace/CleanMel
export CM_REFMAP=${CM_REFMAP:-/workspace/p/data/silver/D/refmap.json} CM_DIR=$WAV
if [ $MODE = offline ] && [ $SIZE = L ]; then NL=16; DH=144; elif [ $MODE = offline ]; then NL=8; DH=96; else NL=16; DH=96; fi
rm -rf /workspace/out/$TAG
python -m model.CleanMelTrainer_$OUTPUT predict --config ./configs/model/cleanmel_$MODE.yaml --config ./configs/dataset/inference.yaml --trainer.devices=0, \
  --model.vocos_ckpt ckpts/Vocos/vocos_$MODE.pt --model.vocos_config ./configs/model/vocos_$MODE.yaml \
  --model.arch.init_args.n_layers=$NL --model.arch.init_args.dim_hidden=$DH --data.speech_dir $WAV --model.output_path /workspace/out/$TAG \
  --model.arch_ckpt=ckpts/CleanMel/${MODE}_CleanMel_${SIZE}_${OUTPUT}.ckpt
cd /workspace/out/$TAG && mv version_*/* . && rmdir version_* ; ls /workspace/out/$TAG | head
