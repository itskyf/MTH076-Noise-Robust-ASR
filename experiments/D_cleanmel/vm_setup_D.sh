#!/usr/bin/env bash
# Track D VM setup (Vast RTX 3090, image vastai/pytorch, no credentials). Condensed from spikes/vm_setup_round2.sh (proven recipe).
# Usage on the VM: bash vm_setup_D.sh   (then rsync data/silver/D + experiments/D_cleanmel + spikes/asr.py to /workspace/p)
set -euo pipefail; export PATH=$HOME/.local/bin:$PATH; export HF_HOME=/workspace/hf; cd /workspace
command -v uv >/dev/null || pip install -q uv
uv venv --python 3.13 venv_cm -q; source venv_cm/bin/activate
uv pip install -q "torch==2.10.*" "torchaudio==2.10.*"
uv pip install -q "https://github.com/state-spaces/mamba/releases/download/v2.3.2.post1/mamba_ssm-2.3.2.post1%2Bcu12torch2.10cxx11abiTRUE-cp313-cp313-linux_x86_64.whl" \
  einops lightning "jsonargparse[signatures]" librosa soundfile numpy scipy huggingface_hub torchmetrics matplotlib pandas pyyaml tqdm typeguard humanfriendly sentencepiece torch_complex \
  onnxruntime pystoi requests encodec tensorboard pytorch-wpe hydra-core omegaconf opt-einsum configargparse setuptools transformers accelerate typer
mkdir -p stubs && printf 'def pesq(*a, **k):\n    raise RuntimeError("stub")\n' > stubs/pesq.py
git clone -q https://github.com/Audio-WestlakeU/CleanMel.git CleanMel
git clone -q --branch asr_infer https://github.com/Audio-WestlakeU/CleanMel.git CleanMel_asr
python - <<'PY'
import re
p = "CleanMel/data_loader/utils/my_distributed_sampler.py"; s = open(p).read()
s = s.replace("from torch.utils.data.distributed import DistributedSampler, T_co", "from typing import TypeVar\nfrom torch.utils.data.distributed import DistributedSampler\nT_co = TypeVar('T_co', covariant=True)")
open(p, "w").write(s)
PY
python -c "
from huggingface_hub import snapshot_download
snapshot_download('WestlakeAudioLab/CleanMel', allow_patterns=['ckpts/*'], local_dir='CleanMel')"
# ASR models (Zenodo returns 403 to Vast IPs: use the HF mirrors; REVERB files are sha256-identical to Zenodo 4441309)
python - <<'PY'
from huggingface_hub import snapshot_download
snapshot_download("espnet/kamo-naoyuki_reverb_asr_train_asr_transformer2_raw_en_char_rir_scpdata-truncated-0e9753",
                  allow_patterns=["exp2/*/config.yaml", "exp2/*/*.pth", "exp3/*/config.yaml", "exp3/*/*.pth", "meta.yaml"], local_dir="/workspace/asr_models/reverb")
snapshot_download("espnet/pengcheng_guo_wenetspeech_asr_train_asr_raw_zh_char",
                  allow_patterns=["exp/*/config.yaml", "exp/*/*.pth", "exp/asr_stats_raw_zh_char/train/feats_stats.npz", "README.md"], local_dir="/workspace/asr_models/zh")
PY
# the zh config holds an absolute stats_file path of the authors' machine
sed -i "s|stats_file: .*feats_stats.npz|stats_file: /workspace/asr_models/zh/exp/asr_stats_raw_zh_char/train/feats_stats.npz|" /workspace/asr_models/zh/exp/asr_train_asr_raw_zh_char/config.yaml
