#!/usr/bin/env bash
# Run from the synced project root on the Vast 13.2 PyTorch image.
set -euo pipefail
py=/venv/main/bin/python
export HF_HUB_DISABLE_IMPLICIT_TOKEN=1
whisper=06f233fe06e710322aca913c1bc4249a0d71fce1
moss=dcb1b20e1e44d435090072ab9b223c792ea1f624
fetch() {
    local model=$1 rev=$2 dest=$3 file=$4
    mkdir -p "$dest"
    if [[ ! -s "$dest/$file" ]]; then
        curl --retry 2 -fLsS --connect-timeout 15 --max-time 600 \
            "https://huggingface.co/$model/resolve/$rev/$file?download=true" -o "$dest/$file.part"
        mv "$dest/$file.part" "$dest/$file"
    fi
}
models() {
    local dest="data/models/hf/models--openai--whisper-large-v3"
    fetch openai/whisper-large-v3 "$whisper" "$dest/snapshots/$whisper" model.safetensors &
    local weights=$!
    for f in config.json generation_config.json preprocessor_config.json tokenizer.json tokenizer_config.json \
        added_tokens.json merges.txt normalizer.json special_tokens_map.json vocab.json; do
        fetch openai/whisper-large-v3 "$whisper" "$dest/snapshots/$whisper" "$f"
    done
    mkdir -p "$dest/refs"
    printf '%s' "$whisper" > "$dest/refs/main"
    for f in last_best_checkpoint last_best_checkpoint.pt; do
        fetch alibabasglab/MossFormerGAN_SE_16K "$moss" checkpoints/MossFormerGAN_SE_16K "$f"
    done
    wait "$weights"
    test "$(cat checkpoints/MossFormerGAN_SE_16K/last_best_checkpoint)" = last_best_checkpoint.pt
}
models &
assets=$!
uv pip install --python "$py" --only-binary=:all: \
    transformers==5.24.1 accelerate soundfile typer scipy pyarrow librosa einops gdown joblib \
    pydub rotary_embedding_torch scikit-learn torchinfo tqdm yamlargparse tiktoken
uv pip install --python "$py" --only-binary=:all: --no-deps torchaudio==2.11.1
wait "$assets"
"$py" -c 'import torch, transformers, scipy, soundfile; print(torch.__version__, torch.version.cuda, transformers.__version__, scipy.__version__, soundfile.__version__); print(torch.randn(10,device="cuda").sum().item())'
PYTHONPATH="$PWD/cv" "$py" -c 'from clearvoice import ClearVoice'
date -Iseconds
