#!/usr/bin/env bash
# Track A VM setup (Vast.ai RTX A4000, vastai/pytorch image). Single venv: ClearerVoice (source on PYTHONPATH, deps unpinned) + transformers + pyarrow. No credentials on the VM.
# Run on the VM after rsync of spikes/ experiments/ data/silver/A/manifest_sel.jsonl into /workspace/p. torch>=2.6 weights_only note: see spikes/NOTES.md (ClearerVoice torch.load).
set -euo pipefail; export PATH=$HOME/.local/bin:$PATH; export HF_HOME=/workspace/hf; cd /workspace
curl -LsSf https://astral.sh/uv/install.sh | sh
git clone --depth 1 https://github.com/modelscope/ClearerVoice-Studio.git cv
uv venv --python 3.13 venv; source venv/bin/activate
uv pip install torch torchaudio einops gdown huggingface-hub joblib librosa numpy pydub audioop-lts python_speech_features rotary_embedding_torch scipy soundfile scikit-learn torchinfo tqdm yamlargparse transformers typer pyarrow accelerate
# driver 12.2 on this host: reinstall torch from https://download.pytorch.org/whl/cu126 (2.14.1+cu126)
