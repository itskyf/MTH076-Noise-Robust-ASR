#!/usr/bin/env bash
# Record (not a polished installer) of the round-2 VM/local environments. All envs are isolated uv/venv environments; the main pixi environment was not modified.
# Vast.ai image vastai/pytorch (system py3.12); uv venvs use python 3.13. rsync/ssh syncing of data/silver and spikes/ to /workspace/p is done from the repo root.
set -euo pipefail; export PATH=$HOME/.local/bin:$PATH; export HF_HOME=/workspace/hf; cd /workspace

# --- RobustGER (3090): torch 2.15 + lightning; NousResearch/Llama-2-7b-hf (hash-identical to meta-llama), adapters PeacefulData/RobustGER, test files PeacefulData/Robust-HyPoradise
uv venv --python 3.13 venv; source venv/bin/activate; uv pip install torch lightning sentencepiece tokenizers huggingface_hub safetensors jsonargparse typing_extensions numpy
# python -c "snapshot_download('NousResearch/Llama-2-7b-hf', allow_patterns=['*.safetensors','*.json','tokenizer.model','LICENSE.txt'], local_dir='RobustGER/checkpoints/Llama-2-7b-hf')" ; adapters+tests via snapshot_download
# python spikes/robustger_convert.py RobustGER RobustGER/checkpoints/Llama-2-7b-hf ; python spikes/robustger_infer.py RobustGER <ckpt> <adapter.pth> <test.pt> out.json N
deactivate

# --- CleanMel (3090): torch 2.10 + prebuilt mamba_ssm 2.3.2.post1 (cu12 torch2.10 cp313 wheel, no source build)
uv venv --python 3.13 venv_cm; source venv_cm/bin/activate
uv pip install "torch==2.10.*" "torchaudio==2.10.*"
uv pip install "https://github.com/state-spaces/mamba/releases/download/v2.3.2.post1/mamba_ssm-2.3.2.post1%2Bcu12torch2.10cxx11abiTRUE-cp313-cp313-linux_x86_64.whl" \
  einops lightning "jsonargparse[signatures]" librosa soundfile numpy scipy huggingface_hub torchmetrics matplotlib pandas pyyaml tqdm typeguard humanfriendly sentencepiece torch_complex \
  onnxruntime pystoi requests encodec tensorboard pytorch-wpe hydra-core omegaconf opt-einsum configargparse setuptools
# stub module for pesq (training metrics only): printf 'def pesq(*a, **k):\n    raise RuntimeError("stub")\n' > stubs/pesq.py ; export PYTHONPATH=/workspace/stubs
# patches in the CleanMel clone: data_loader/utils/my_distributed_sampler.py: replace 'from torch.utils.data.distributed import DistributedSampler, T_co' by DistributedSampler + T_co = TypeVar("T_co", covariant=True);
#   model/CleanMelTrainer_map.py predict_step: threshold of the broken chunk_forward path (> 20 s) set to a huge value (full-length inference).
# inference: python -m model.CleanMelTrainer_map predict --config ./configs/model/cleanmel_offline.yaml --config ./configs/dataset/inference.yaml --trainer.devices=0, \
#   --model.vocos_ckpt ckpts/Vocos/vocos_offline.pt --model.vocos_config ./configs/model/vocos_offline.yaml --model.arch.init_args.n_layers=16 --model.arch.init_args.dim_hidden=144 \
#   --data.speech_dir <wavs> --model.output_path <out> --model.arch_ckpt=ckpts/CleanMel/offline_CleanMel_L_map.ckpt
# ASR: asr_infer branch code + Zenodo 4441309 REVERB Transformer/LM: python spikes/cleanmel_asr.py ... (autocast disabled inside the script)
deactivate

# --- NeMo multitalker (VM or local): NeMo main installed editable with bring-your-own torch (VM: torch 2.15 cu132; local: venv --system-site-packages of the pixi env)
uv venv --python 3.13 venv_nemo; source venv_nemo/bin/activate; uv pip install torch torchaudio Cython packaging && uv pip install -e "./nemo_src[asr]"
# python nemo_src/examples/asr/asr_cache_aware_streaming/speech_to_text_multitalker_streaming_infer.py asr_model=<.nemo> diar_model=<.nemo> att_context_size="[70,13]" manifest_file=<jsonl from spikes/build_manifests.py nemo> output_path=<seglst.json> diar_output_rttm_dir=<dir> colored_text=false batch_size=1
deactivate

# --- ASR / wav2vec2 / controls venv: torch transformers soundfile typer accelerate numpy ; run spikes/asr.py, confoa.py, confoa_controls.py, w2v.py, ms_asr.py, ms_asr_ts.py with data/models/hf -> $HF_HOME symlink
uv venv --python 3.13 venv_asr; source venv_asr/bin/activate; uv pip install torch transformers soundfile typer accelerate numpy; deactivate

# --- Mega-ASR (A4000): torch 2.10 (repo pin) + qwen-asr (pins transformers 4.57.6); keep huggingface-hub<1.0 (datasets>=4 pulls hub 2.x and breaks transformers 4.57)
uv venv --python 3.13 venv_mega; source venv_mega/bin/activate
uv pip install "torch==2.10.*" "torchaudio==2.10.*" qwen-asr peft safetensors soundfile librosa datasets editdistance whisper_normalizer jiwer "huggingface-hub>=0.34,<1.0"
# python -c "snapshot_download('zhifeixie/Mega-ASR', local_dir='/workspace/ckpt/Mega-ASR')" ; git clone xzf-thu/Mega-ASR and Voices-in-the-Wild-Bench
# cd /workspace/Mega-ASR && python /workspace/p/spikes/mega_items.py 3 && python /workspace/p/spikes/mega_asr_run.py /workspace/p/data/silver/mega_items.jsonl mega_all   (MEGA_KEEP_DELTA=0 keeps LoRA deltas on CPU)
deactivate
# --- local isolated envs (data/envs, python -m venv --system-site-packages of the pixi python): pya = pyannote.audio[separation] + speechbrain (+4 line patch of pyannote/audio/pipelines/speaker_verification.py, see round 1);
#     nemo = NeMo main editable; me = meeteval (built from sdist with the pixi conda C++ compiler on PATH/g++ symlink) + simplejson + sentence-transformers (tcpsemer, TCPSEMER_BACKEND=python, repo clone on PYTHONPATH).
