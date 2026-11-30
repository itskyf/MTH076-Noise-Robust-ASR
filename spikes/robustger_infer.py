"""RobustGER released-adapter inference (original Lit-GPT model/generate code; only the Fabric/lazy_load plumbing of inference/robust_ger.py is replaced).
Language-space denoising input = the released test file's precomputed N-best SBERT 'emb_diff' (20x384), consumed by lit_gpt/robust_ger.py attention (ef_key/ef_value).
Backbone: Llama-2-7b-hf converted to lit_model.pth (NousResearch mirror, hash-identical to meta-llama), bf16-true like the original (Fabric bf16-true on CUDA);
decoding as the original: temperature 0.2, top_k=1 (=> greedy), eos = tokenizer.eos_id, max_returned_tokens = prompt + 150.
Strict state-dict loading (backbone + adapter) is the adapter-compatibility check.
Usage: python robustger_infer.py REPO CKPT_DIR ADAPTER.pth TEST.pt OUT.json [N]"""
import json, sys, time
from pathlib import Path

import torch

repo, ckpt, adapter, test, out = map(Path, sys.argv[1:6]); n = int(sys.argv[6]) if len(sys.argv) > 6 else 10
sys.path.insert(0, str(repo))
from generate.robust_ger import generate
from lit_gpt import Tokenizer
from lit_gpt.robust_ger import GPT, Config

config = Config(**json.load(open(ckpt / "lit_config.json")))
with torch.device("meta"): model = GPT(config)
sd = torch.load(ckpt / "lit_model.pth", map_location="cpu", mmap=True, weights_only=True)
ad = torch.load(adapter, map_location="cpu", weights_only=True); ad = ad.get("model", ad)
overlap = set(sd) & set(ad)
sd = {**sd, **ad}
res = model.load_state_dict(sd, strict=True, assign=True)  # strict: every backbone+adapter key/shape must match
print("adapter keys:", len(ad), "overlap with backbone keys:", len(overlap), "load:", res)
model = model.to("cuda", dtype=torch.bfloat16).eval()
model.max_seq_length = config.block_size
tok = Tokenizer(ckpt)
data = torch.load(test, weights_only=True)[:n]
torch.cuda.reset_peak_memory_stats(); rows = []
for d in data:
    enc = d["input_ids_no_response"].to("cuda"); emb = d["emb_diff"].to("cuda", torch.bfloat16)
    t0 = time.perf_counter()
    y = generate(model=model, emb_diff=emb, idx=enc, max_returned_tokens=enc.size(0) + 150, max_seq_length=enc.size(0) + 150, temperature=0.2, top_k=1, eos_id=tok.eos_id)
    torch.cuda.synchronize(); sec = time.perf_counter() - t0
    model.reset_cache()
    text = tok.decode(y)[len(tok.decode(enc)):].split("\n")[0].strip()
    rows.append(dict(id=d["id"], nbest=d["input"], top1=d["input"][0], corrected=text, ground_truth=d["ground_truth"], sec=sec, n_new_tokens=int(y.size(0) - enc.size(0))))
out.write_text(json.dumps(dict(rows=rows, peak_alloc_gb=torch.cuda.max_memory_allocated() / 2**30, adapter=str(adapter), test=str(test), load=str(res)), indent=1, ensure_ascii=False))
print("peak GPU alloc GB", torch.cuda.max_memory_allocated() / 2**30); [print(r["ground_truth"], "|", r["top1"], "|", r["corrected"]) for r in rows[:5]]
