#!/usr/bin/env bash
# Track B VM setup (Vast.ai RTX A4000, vastai/pytorch image, NO credentials). Recipe = spikes/vm_setup_round2.sh Mega-ASR block.
# Usage (from repo root):  rsync -a --exclude .git data/bronze/repos/Mega-ASR/ VM:/workspace/Mega-ASR/ ; scp this script ; ssh VM 'bash /workspace/vm_setup_B.sh'
set -euo pipefail; export PATH=$HOME/.local/bin:$PATH; export HF_HOME=/workspace/hf; cd /workspace
pip install -q uv
uv venv --python 3.13 venv_mega; source venv_mega/bin/activate
uv pip install "torch==2.10.*" "torchaudio==2.10.*" qwen-asr peft safetensors soundfile librosa scipy numpy "huggingface-hub>=0.34,<1.0"
python -c "from huggingface_hub import snapshot_download as s; s('zhifeixie/Mega-ASR', local_dir='/workspace/ckpt/Mega-ASR')"
python -c "import torch,transformers,qwen_asr;print(torch.__version__,transformers.__version__)"; echo SETUP_DONE
