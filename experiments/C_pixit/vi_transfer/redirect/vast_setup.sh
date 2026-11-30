#!/usr/bin/env bash
# Run from the copied project root on a Vast PyTorch CUDA 13.2 image.
set -euo pipefail
export HF_HOME="$PWD/hf"
py=/venv/main/bin/python
uv pip install --python "$py" --only-binary=:all: \
  'torch==2.14.1' 'torchaudio==2.11.1' 'pyannote.audio==4.1.1' \
  'speechbrain==1.1.2' 'transformers==5.24.1' soundfile typer
# PixIT inference uses Asteroid DPRNN. The separation extra's training dependencies conflict.
uv pip install --python "$py" --only-binary=:all: --no-deps 'asteroid==0.5.2'
"$py" - <<'PY'
import inspect
import re
from pathlib import Path
from pyannote.audio.pipelines import speaker_verification
p = Path(inspect.getfile(speaker_verification))
text = p.read_text()
assert text.count("source=self.embedding,") >= 2
# Match the prior local patch. SpeechBrain 1.1.2 has a different from_hparams API.
for name, expression in (("token","self.token"), ("huggingface_cache_dir","self.cache_dir"), ("revision","self.revision")):
    text = re.sub(rf"(?m)^\s*{name}={re.escape(expression)},\n", "", text)
for expression in ("self.device", "device"):
    text = text.replace(f'run_opts={{"device": {expression}}}', f'run_opts={{"device": str({expression})}}')
p.write_text(text)
PY
fetch() {
  local model=$1 rev=$2 dest=$3
  shift 3
  mkdir -p "$dest/snapshots/$rev" "$dest/refs"
  for file in "$@"; do
    local out="$dest/snapshots/$rev/$file"
    if [[ ! -s "$out" ]]; then
      curl -fLsS --connect-timeout 20 --max-time 1800 -o "$out.part" "https://huggingface.co/$model/resolve/$rev/$file?download=true"
      mv "$out.part" "$out"
    fi
  done
  printf '%s' "$rev" > "$dest/refs/main"
}
fetch openai/whisper-large-v3 06f233fe06e710322aca913c1bc4249a0d71fce1 data/models/hf/models--openai--whisper-large-v3 \
    model.safetensors config.json generation_config.json tokenizer.json tokenizer_config.json preprocessor_config.json \
    added_tokens.json merges.txt normalizer.json special_tokens_map.json vocab.json &
whisper=$!
fetch microsoft/wavlm-large c1423ed94bb01d80a3f5ce5bc39f6026a0f4828c hf/hub/models--microsoft--wavlm-large pytorch_model.bin config.json &
wavlm=$!
wait "$wavlm"
wait "$whisper"
