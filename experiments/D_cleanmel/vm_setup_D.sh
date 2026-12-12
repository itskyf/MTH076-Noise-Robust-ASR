#!/usr/bin/env bash
# Track D VM setup (Vast RTX 3090, image vastai/pytorch, no credentials). Condensed from spikes/vm_setup_round2.sh (proven recipe).
# Usage on the VM: bash vm_setup_D.sh [reverb-only]   (then sync the data and scripts to /workspace/p)
set -euo pipefail; export PATH=$HOME/.local/bin:$PATH; export HF_HOME=/workspace/hf; cd /workspace
command -v uv >/dev/null || pip install -q uv
test -x venv_cm/bin/python || uv venv --python 3.13 venv_cm -q
cm_python=/workspace/venv_cm/bin/python
uv pip install --python "$cm_python" -q "torch==2.10.*" "torchaudio==2.10.*"
uv pip install --python "$cm_python" -q "https://github.com/state-spaces/mamba/releases/download/v2.3.2.post1/mamba_ssm-2.3.2.post1%2Bcu12torch2.10cxx11abiTRUE-cp313-cp313-linux_x86_64.whl" \
  einops lightning "jsonargparse[signatures]" librosa soundfile numpy scipy huggingface_hub torchmetrics matplotlib pandas pyyaml tqdm typeguard humanfriendly sentencepiece torch_complex \
  onnxruntime pystoi requests encodec tensorboard pytorch-wpe hydra-core omegaconf opt-einsum configargparse setuptools transformers accelerate typer
mkdir -p stubs && printf 'def pesq(*a, **k):\n    raise RuntimeError("stub")\n' > stubs/pesq.py
test -d CleanMel/.git || git clone -q https://github.com/Audio-WestlakeU/CleanMel.git CleanMel
test -d CleanMel_asr/.git || git clone -q --branch asr_infer https://github.com/Audio-WestlakeU/CleanMel.git CleanMel_asr
if [[ ${1:-} == reverb-only ]]; then
  export D_REVERB_ONLY=1
  git -C CleanMel checkout -q 7a58c218ee57ff7d22cf29361f0fd64fda55727f
  git -C CleanMel_asr checkout -q d1f0ed42568900974ed5433432d207a87d3cccb2
fi
"$cm_python" - <<'PY'
import re
p = "CleanMel/data_loader/utils/my_distributed_sampler.py"; s = open(p).read()
s = s.replace("from torch.utils.data.distributed import DistributedSampler, T_co", "from typing import TypeVar\nfrom torch.utils.data.distributed import DistributedSampler\nT_co = TypeVar('T_co', covariant=True)")
open(p, "w").write(s)
PY
"$cm_python" - <<'PY'
import os
from huggingface_hub import snapshot_download
patterns = ['ckpts/*']
if os.getenv('D_REVERB_ONLY'):
    patterns = ['ckpts/CleanMel/offline_CleanMel_L_map.ckpt', 'ckpts/Vocos/vocos_offline.pt']
snapshot_download('WestlakeAudioLab/CleanMel', allow_patterns=patterns, local_dir='CleanMel')
PY
# ASR models (Zenodo returns 403 to Vast IPs: use the HF mirrors; REVERB files are sha256-identical to Zenodo 4441309)
"$cm_python" - <<'PY'
from huggingface_hub import snapshot_download
import os
snapshot_download("espnet/kamo-naoyuki_reverb_asr_train_asr_transformer2_raw_en_char_rir_scpdata-truncated-0e9753",
                  allow_patterns=["exp2/*/config.yaml", "exp2/*/*.pth", "exp3/*/config.yaml", "exp3/*/*.pth", "meta.yaml"], local_dir="/workspace/asr_models/reverb")
if not os.getenv("D_REVERB_ONLY"):
    snapshot_download("espnet/pengcheng_guo_wenetspeech_asr_train_asr_raw_zh_char",
                      allow_patterns=["exp/*/config.yaml", "exp/*/*.pth", "exp/asr_stats_raw_zh_char/train/feats_stats.npz", "README.md"], local_dir="/workspace/asr_models/zh")
PY
# the zh config holds an absolute stats_file path of the authors' machine
if [[ ${1:-} != reverb-only ]]; then
  sed -i "s|stats_file: .*feats_stats.npz|stats_file: /workspace/asr_models/zh/exp/asr_stats_raw_zh_char/train/feats_stats.npz|" /workspace/asr_models/zh/exp/asr_train_asr_raw_zh_char/config.yaml
fi
