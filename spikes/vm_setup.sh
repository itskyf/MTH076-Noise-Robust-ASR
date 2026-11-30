#!/usr/bin/env bash
# Record of the Vast.ai VM (RTX A4000 16 GB, vastai/pytorch image, system py3.12) setup + runs used in this spike. Not a polished installer.
# Every venv: uv, python 3.13, torch 2.15.0+cu132 from PyPI. Data synced with rsync to /workspace/p (data/silver, spikes/).
set -euo pipefail; export PATH=$HOME/.local/bin:$PATH; export HF_HOME=/workspace/hf; cd /workspace
curl -LsSf https://astral.sh/uv/install.sh | sh
# --- ClearerVoice (SE + SS): source on PYTHONPATH, deps unpinned (package pins numpy<2 etc. have no cp313 wheels)
git clone --depth 1 https://github.com/modelscope/ClearerVoice-Studio.git cv; uv venv --python 3.13 venv; source venv/bin/activate
uv pip install torch torchaudio einops gdown huggingface-hub joblib librosa numpy pydub audioop-lts python_speech_features rotary_embedding_torch scipy soundfile scikit-learn torchinfo tqdm yamlargparse
(cd p && PYTHONPATH=/workspace/cv/clearvoice python spikes/enhance_clearvoice.py MossFormerGAN_SE_16K && PYTHONPATH=/workspace/cv/clearvoice python spikes/separate_clearvoice.py); deactivate
# --- NeMo multitalker: PyPI nemo-toolkit 3.0.0 lacks the multitalker API -> editable install of GitHub main (3.1.0+085f576 at the time)
git clone --depth 1 https://github.com/NVIDIA-NeMo/Speech.git nemo_src; uv venv --python 3.13 venv_nemo; source venv_nemo/bin/activate
uv pip install torch torchaudio Cython packaging && uv pip install -e "./nemo_src[asr]"
python - <<'EOF'
from huggingface_hub import hf_hub_download as d
print(d('nvidia/multitalker-parakeet-streaming-0.6b-v1','multitalker-parakeet-streaming-0.6b-v1.nemo')); print(d('nvidia/diar_streaming_sortformer_4spk-v2.1','diar_streaming_sortformer_4spk-v2.1.nemo'))
EOF
# (run build_manifests.py nemo locally first, rsync data/silver/mix_manifest.jsonl). bf16 is the script default (precision=bf16).
AM=$(ls /workspace/hf/hub/models--nvidia--multitalker-parakeet-streaming-0.6b-v1/snapshots/*/*.nemo); DM=$(ls /workspace/hf/hub/models--nvidia--diar_streaming_sortformer_4spk-v2.1/snapshots/*/*.nemo)
python nemo_src/examples/asr/asr_cache_aware_streaming/speech_to_text_multitalker_streaming_infer.py asr_model=$AM diar_model=$DM att_context_size="[70,13]" \
  manifest_file=/workspace/p/data/silver/mix_manifest.jsonl output_path=/workspace/p/data/gold/nemo/mix.seglst.json colored_text=false batch_size=1; deactivate
# --- UniSE: code needs transformers<=4.52 (LlamaModel._update_causal_mask); ckpt pickles a PosixPath (allow-listed inside unise_run.py)
git clone --depth 1 https://github.com/alibaba/unified-audio.git ua; uv venv --python 3.13 venv_unise; source venv_unise/bin/activate
uv pip install torch torchaudio pytorch-lightning librosa soundfile einops einx x_transformers omegaconf safetensors soxr scipy pyyaml tqdm numpy huggingface_hub "transformers==4.52.4"
(cd ua/QuarkAudio-UniSE && python - <<'EOF'
from huggingface_hub import snapshot_download as s
s('SparkAudio/Spark-TTS-0.5B', allow_patterns=['BiCodec/*','config.yaml','wav2vec2-large-xlsr-53/*'], local_dir='checkpoints'); s('QuarkAudio/QuarkAudio-UniSE', local_dir='checkpoints')
EOF
python /workspace/p/spikes/unise_run.py se; python /workspace/p/spikes/unise_run.py ss); deactivate
# --- PixIT: pyannote.audio 4.1.1 + speechbrain 1.1.2 (latest) are API-incompatible; patched in site-packages/pyannote/audio/pipelines/speaker_verification.py:
#     deleted kwargs token=, huggingface_cache_dir=, revision= in SpeechBrain_EncoderClassifier.from_hparams, and run_opts={"device": str(device)} (2 places).
# HF token (gated repos) was copied to /workspace/.hf_token by the user's explicit instruction; rotate it.
uv venv --python 3.13 venv_pya; source venv_pya/bin/activate; uv pip install torch torchaudio "pyannote.audio[separation]" speechbrain
(cd p && python spikes/pixit_run.py)
