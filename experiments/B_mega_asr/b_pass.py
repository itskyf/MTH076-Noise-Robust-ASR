"""Track B decoding passes (run on the VM; official Mega-ASR code in /workspace/Mega-ASR, checkpoint in /workspace/ckpt/Mega-ASR).  One process = one pass.
Usage (cwd /workspace/Mega-ASR, venv_mega):
  python b_pass.py MODE ITEMS.jsonl OUT.jsonl [--remap OLD=NEW] [--limit N] [--order reverse] [--reload]
MODE:
  base    : Qwen3ASR only (the repo's Qwen3ASR class). No LoRA is ever loaded, merged or switched => the true base branch.
  lora    : MegaASR wrapper, infer_with_lora for every item, LoRA merged once at load and NEVER switched (deltas kept on CPU; identical outputs to GPU deltas, see spikes/RESULTS.md 13).
  router  : standalone AudioQualityRouter (no ASR): p(degraded) and the two raw logits per item (threshold 0.5 applied offline).
  routed  : MegaASR.infer(return_route=True) per item with the sequential in-place LoRADeltaSwitch (the original 'routed' system; used only for the drift/replay test).
            --reload restores exact weights after every switch: pristine base (separate never-LoRA'd copy) / fresh merged state (removes any in-place drift).
Language is forced from the item language (en/vi/zh).  Greedy decoding, max_new_tokens 256, bf16 (official defaults).  Output is appended per item (resumable); no credentials needed.
"""
import argparse, json, os, sys, time
from pathlib import Path

import soundfile as sf
import torch

ap = argparse.ArgumentParser(); ap.add_argument("mode"); ap.add_argument("items"); ap.add_argument("out")
ap.add_argument("--remap", default=""); ap.add_argument("--limit", type=int, default=0); ap.add_argument("--order", default="fwd"); ap.add_argument("--reload", action="store_true")
a = ap.parse_args()
sys.path.insert(0, "src")
CK = Path("/workspace/ckpt/Mega-ASR"); LANG = {"en": "English", "vi": "Vietnamese", "zh": "Chinese"}
items = [json.loads(l) for l in open(a.items)]
if a.remap: o, n = a.remap.split("="); [i.update(audio=i["audio"].replace(o, n)) for i in items]
if a.limit: items = items[:a.limit]
if a.order == "reverse": items = items[::-1]
done = {json.loads(l)["id"] for l in open(a.out)} if os.path.exists(a.out) else set()
fout = open(a.out, "a"); torch.manual_seed(0)
unwrap = lambda x: " ".join(map(str, x)) if isinstance(x, list) else str(x)
def emit(r): fout.write(json.dumps(r, ensure_ascii=False) + "\n"); fout.flush()
t_load = time.perf_counter()

if a.mode == "router":
    from MegaASR.model.router import AudioQualityRouter
    R = AudioQualityRouter(checkpoint_path=CK / "audio_quality_router/best_acc_model.safetensors", threshold=0.5)
    for it in items:
        if it["id"] in done: continue
        with torch.no_grad():
            w = R._load_audio(it["audio"]); mel = R.mel_extractor(w).squeeze(0).transpose(0, 1).unsqueeze(0); lg = R.model(mel, mask=None)[0].float().cpu().tolist()
        e = [torch.tensor(lg).softmax(-1)[1].item()][0]
        emit(dict(id=it["id"], p_degraded=e, logit_clean=lg[0], logit_degraded=lg[1], dur_s=sf.info(it["audio"]).duration))
    sys.exit(0)

if a.mode == "base":
    from MegaASR.model.Qwen3_ASR import Qwen3ASR
    m = Qwen3ASR(model_path=CK / "Qwen3-ASR-1.7B", device_map="cuda:0", max_inference_batch_size=32, max_new_tokens=256)
    fn = lambda p, l: m.infer(p, language=l)
else:
    from MegaASR.model.megaASR import MegaASR
    m = MegaASR(model_path=CK / "Qwen3-ASR-1.7B", lora_dir=CK / "mega-asr-merged", router_checkpoint=CK / "audio_quality_router/best_acc_model.safetensors", routing_enabled=(a.mode == "routed"),
                device_map="cuda:0", backend="transformers", keep_delta_on_gpu=os.environ.get("MEGA_KEEP_DELTA", "0" if a.mode == "lora" else "1") == "1")
    if a.mode == "lora": fn = lambda p, l: m.infer_with_lora(p, language=l)
    else:
        if a.reload:  # exact states: LoRA = fresh merged state (cloned right after load, before any switch); base = PRISTINE weights from a separate CPU copy of Qwen3-ASR that never saw the LoRA
            from MegaASR.model.Qwen3_ASR import Qwen3ASR
            ws = [it["weight"] for it in m.lora_switch.items]; merged = [w.data.clone().cpu() for w in ws]
            b0 = Qwen3ASR(model_path=CK / "Qwen3-ASR-1.7B", device_map="cpu", dtype=torch.bfloat16); mods = dict(b0.model.model.named_modules())
            basew = [mods[it["module_name"]].weight.data.clone() for it in m.lora_switch.items]; del b0, mods
            def restore():
                st = merged if m.lora_switch.active else basew
                for w, s_ in zip(ws, st): w.data.copy_(s_.to(w.device))
        def fn(p, l):
            out = m.infer(p, language=l, return_route=True)
            if a.reload: restore()
            return out
print("loaded", round(time.perf_counter() - t_load, 1), "s", flush=True)
for k, it in enumerate(items):
    if it["id"] in done: continue
    torch.cuda.synchronize(); t = time.perf_counter()
    try: out = fn(it["audio"], LANG.get(it["lang"]))
    except Exception as e: out = f"ERROR {e!r}"
    torch.cuda.synchronize(); r = dict(id=it["id"], sec=time.perf_counter() - t, dur_s=sf.info(it["audio"]).duration)
    if isinstance(out, dict): r.update(use_lora=out["use_lora"], p_degraded=out["degraded_prob"]); out = out["text"]
    r["text"] = unwrap(out).strip(); emit(r)
    if k % 50 == 0: print(k, len(items), flush=True)
print(json.dumps(dict(mode=a.mode, n=len(items), switches=len(getattr(m, "switch_times", [])), peak_gb=torch.cuda.max_memory_allocated() / 2**30)))
