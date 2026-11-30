"""HF Llama-2-7b-hf (safetensors) -> Lit-GPT lit_model.pth + lit_config.json, reusing RobustGER's own weight-mapping (scripts/convert_hf_checkpoint.py:
copy_weights_hf_llama). Only the *loader* is replaced (the repo's lazy_load/incremental_save hack needs the legacy .bin pickles + old torch internals).
Usage (VM): python robustger_convert.py /workspace/RobustGER /workspace/RobustGER/checkpoints/Llama-2-7b-hf"""
import json, sys
from pathlib import Path

import torch
from safetensors import safe_open

repo, ckpt = Path(sys.argv[1]), Path(sys.argv[2])
sys.path.insert(0, str(repo)); sys.path.insert(0, str(repo / "scripts"))
from convert_hf_checkpoint import copy_weights_hf_llama
from lit_gpt import Config

config = Config.from_name(ckpt.name)  # 'Llama-2-7b-hf'
json.dump(config.__dict__, open(ckpt / "lit_config.json", "w"))
sd, qkv = {}, {}
files = sorted(ckpt.glob("model-*.safetensors"))
for f in files:
    with safe_open(f, "pt") as fh:
        hf = {k: fh.get_tensor(k) for k in fh.keys()}  # shard-wise, ~10 GB peak CPU RAM
    copy_weights_hf_llama(config, qkv, sd, hf)
    del hf
print(len(sd), "tensors; dtype", next(iter(sd.values())).dtype, "missing qkv:", [i for i, v in qkv.items() if None in v])
torch.save(sd, ckpt / "lit_model.pth")
