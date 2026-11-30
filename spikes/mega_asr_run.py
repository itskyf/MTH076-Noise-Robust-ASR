"""Mega-ASR spike (inference only, official Transformers wrapper): Qwen3-ASR-1.7B base vs Mega-ASR LoRA always-on vs Mega-ASR with the audio-quality router.
Passes run in this order to avoid LoRA switching noise: base -> lora -> routed (router decision recorded; routed output is a *real* infer(return_route=True) call).
Language is forced from the item language (English/Vietnamese/Chinese) for all three systems; Vietnamese is NOT in the Mega-ASR LoRA training languages (HF tags: en, zh; Qwen3-ASR base supports vi).
Usage (A4000, venv_mega, cwd /workspace/Mega-ASR):  python /workspace/p/spikes/mega_asr_run.py ITEMS.jsonl OUT_TAG [limit]  -> data/gold/mega/OUT_TAG.jsonl + timing/memory summary"""
import json, os, sys, time
from pathlib import Path

import soundfile as sf
import torch

sys.path.insert(0, "src")
from MegaASR.model.megaASR import MegaASR

items_f, tag = sys.argv[1], sys.argv[2]; limit = int(sys.argv[3]) if len(sys.argv) > 3 else 0
items = [json.loads(l) for l in open(items_f)]; items = items[:limit] if limit else items
LANG = {"en": "English", "vi": "Vietnamese", "zh": "Chinese"}
ck = Path("/workspace/ckpt/Mega-ASR")
t0 = time.perf_counter()
m = MegaASR(model_path=ck / "Qwen3-ASR-1.7B", lora_dir=ck / "mega-asr-merged", router_checkpoint=ck / "audio_quality_router/best_acc_model.safetensors", routing_enabled=True, device_map="cuda:0", backend="transformers",
               keep_delta_on_gpu=os.environ.get("MEGA_KEEP_DELTA", "1") == "1")  # default True = official default; 0 keeps LoRA deltas on CPU (8 GB-class GPUs)
torch.cuda.synchronize(); load_s = time.perf_counter() - t0; mem_after_load = torch.cuda.memory_allocated() / 2**30
unwrap = lambda x: " ".join(map(str, x)) if isinstance(x, list) else str(x)
res = [dict(**i) for i in items]; torch.cuda.reset_peak_memory_stats()
for name, fn in (("base", lambda p, l: m.infer_without_lora(p, language=l)), ("lora", lambda p, l: m.infer_with_lora(p, language=l)), ("routed", lambda p, l: m.infer(p, language=l, return_route=True))):
    for r in res:
        dur = sf.info(r["audio"]).duration; torch.cuda.synchronize(); t = time.perf_counter()
        try: out = fn(r["audio"], LANG.get(r["lang"]))
        except Exception as e: out = f"ERROR {e!r}"
        torch.cuda.synchronize(); r[name + "_sec"] = time.perf_counter() - t; r["dur_s"] = dur
        if name == "routed" and isinstance(out, dict): r["route_use_lora"] = out["use_lora"]; r["route_prob_degraded"] = out["degraded_prob"]; out = out["text"]
        r[name] = unwrap(out).strip()
peak = torch.cuda.max_memory_allocated() / 2**30
Path("data/gold/mega").mkdir(parents=True, exist_ok=True); Path(f"data/gold/mega/{tag}.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in res) + "\n")
tot = sum(r["dur_s"] for r in res)
print(json.dumps(dict(n=len(res), load_s=load_s, mem_after_load_gb=mem_after_load, peak_alloc_gb=peak, RTF_base=sum(r["base_sec"] for r in res) / tot, RTF_lora=sum(r["lora_sec"] for r in res) / tot, RTF_routed=sum(r["routed_sec"] for r in res) / tot,
                  switch_times=m.switch_times[:6], n_switches=len(m.switch_times), stats=m.stats)))
