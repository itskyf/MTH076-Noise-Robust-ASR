"""Track B drift hash test (VM, GPU): does LoRADeltaSwitch.set_active (in-place bf16 weight.data.add_(delta, alpha=+-1)) restore weights exactly?
Usage (cwd /workspace/Mega-ASR, venv_mega):  python b_drift.py OUT.json [N=1000] [KEEPS=False,True]   (reference copies live on CPU to fit 16 GB)
For keep_delta_on_gpu in {True, False}: load the wrapper (LoRA merged at init), snapshot S_merged0 (= 'fresh load' LoRA state), then run N cycles base<->LoRA and, at N in {1,10,100,1000},
compare (a) the LoRA-active state with S_merged0 and (b) the base state with W0 = pristine base weights (a separate Qwen3ASR copy that never saw the LoRA, on CPU, bf16).
Reports per snapshot: sha256 of 4 representative tensors (first/mid/last layer q_proj + down_proj) and of all touched tensors, number of differing elements, max |diff|,
and the size of the intended LoRA update for scale.  Also reports the first base state (one switch after load) because MegaASR.__init__ already calls set_active(True).
"""
import hashlib, json, sys, time

import torch

sys.path.insert(0, "src")
from MegaASR.model.megaASR import MegaASR
from MegaASR.model.Qwen3_ASR import Qwen3ASR
from pathlib import Path

CK = Path("/workspace/ckpt/Mega-ASR"); out = sys.argv[1]; N = int(sys.argv[2]) if len(sys.argv) > 2 else 1000
SNAP = {1, 10, 100, 1000}; KEEPS = [k == 'True' for k in (sys.argv[3] if len(sys.argv) > 3 else 'False,True').split(',')]
sha = lambda t: hashlib.sha256(t.detach().contiguous().view(torch.int16).cpu().numpy().tobytes()).hexdigest()[:16]
res = {}
# pristine base weights on CPU (fp: bf16), never touched by any LoRA code
base0 = Qwen3ASR(model_path=CK / "Qwen3-ASR-1.7B", device_map="cpu", dtype=torch.bfloat16)
base0_mods = dict(base0.model.model.named_modules())
for keep in KEEPS:
    torch.cuda.empty_cache(); t0 = time.perf_counter()
    m = MegaASR(model_path=CK / "Qwen3-ASR-1.7B", lora_dir=CK / "mega-asr-merged", routing_enabled=False, device_map="cuda:0", backend="transformers", keep_delta_on_gpu=keep)
    sw = m.lora_switch; items = sw.items; ws = [it["weight"] for it in items]
    names = [it["module_name"] for it in items]; uniq = len({id(w) for w in ws})
    W0 = [base0_mods[n].weight.data for n in names]  # CPU, pristine
    rep = sorted({0, len(ws) // 2, len(ws) - 1} | {i for i, n in enumerate(names) if ".layers.0." in n or ".layers.27." in n})[:4]
    rep = [i for i, n in enumerate(names) if any(k in n for k in ("layers.0.self_attn.q_proj", "layers.14.self_attn.q_proj", "layers.27.mlp.down_proj"))][:4] or rep
    merged0 = [w.data.clone().cpu() for w in ws]  # fresh-load LoRA state (CPU copy)
    allhash = lambda L: hashlib.sha256("".join(sha(x) for x in L).encode()).hexdigest()[:16]
    def cmp(cur, ref):  # cur on GPU list; ref list (GPU or CPU)
        nd = 0; mx = 0.0; tot = 0
        for c, r in zip(cur, ref):
            r = r.to(c.device); d = (c.float() - r.float()).abs(); del r; nd += int((d > 0).sum()); mx = max(mx, float(d.max())); tot += c.numel()
        return dict(n_diff=nd, frac_diff=nd / tot, max_abs=mx, n_elem=tot)
    upd = cmp([w.data for w in ws], W0)  # size of the LoRA update itself (merged - pristine)
    R = dict(keep_delta_on_gpu=keep, n_items=len(items), n_unique_weights=uniq, n_elem=upd["n_elem"], lora_update_vs_pristine=upd, merged0_hash=allhash(merged0), rep_names=[names[i] for i in rep], snapshots=[])
    R["merged0_rep_hash"] = [sha(ws[i]) for i in rep]
    t1 = time.perf_counter(); times = []
    for c in range(1, N + 1):
        ts = time.perf_counter(); sw.set_active(False); torch.cuda.synchronize(); tb = time.perf_counter() - ts
        if c == 1: R["first_base_state_vs_pristine"] = cmp([w.data for w in ws], W0); R["first_base_rep_hash"] = [sha(ws[i]) for i in rep]; R["pristine_rep_hash"] = [sha(W0[i]) for i in rep]
        if c in SNAP: base_state = dict(vs_pristine=cmp([w.data for w in ws], W0), rep_hash=[sha(ws[i]) for i in rep], all_hash=allhash([w.data for w in ws]))
        ts = time.perf_counter(); sw.set_active(True); torch.cuda.synchronize(); times.append(tb + time.perf_counter() - ts)
        if c in SNAP:
            R["snapshots"].append(dict(cycles=c, base=base_state, lora=dict(vs_fresh_merged=cmp([w.data for w in ws], merged0), rep_hash=[sha(ws[i]) for i in rep], all_hash=allhash([w.data for w in ws]), same_as_fresh=allhash([w.data for w in ws]) == R["merged0_hash"])))
            print(keep, c, json.dumps(R["snapshots"][-1])[:400], flush=True)
    R["mean_cycle_s"] = sum(times) / len(times); res[f"keep_delta_on_gpu={keep}"] = R
    del m, sw, items, ws, W0, merged0; torch.cuda.empty_cache()
    json.dump(res, open(out, "w"), indent=1)
print("done")
