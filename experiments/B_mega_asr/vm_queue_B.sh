#!/usr/bin/env bash
# Track B: exact VM command sequence (cwd /workspace/Mega-ASR, venv_mega). Items files were uploaded to /workspace/p/data/silver/B (items_run.jsonl = 816 shuffled items; items_run2.jsonl = 96 second-batch VitW; items_orig224.jsonl = spike items).
# 1) main passes, three separate processes (run concurrently on one A4000):
#    python b_pass.py router $I router.jsonl --remap "$RM" ; python b_pass.py base $I base.jsonl --remap "$RM" ; python b_pass.py lora $I lora.jsonl --remap "$RM"
#    (same three for items_run2.jsonl -> router2/base2/lora2.jsonl); determinism: base/lora again with --limit 300 -> base_rep/lora_rep.jsonl; old 224 items: base/lora/router -> orig_base/orig_lora/orig_router.jsonl
# 2) drift / replay queue (this file as run): hash test, replay of the original 3-pass script, three routed variants, routed pass on the 816 new items.
cd /workspace/Mega-ASR; source /workspace/venv_mega/bin/activate; export HF_HOME=/workspace/hf
RM="/var/home/itskyf/Projects/itskyf/MTH076-Noise-Robust-ASR/=/workspace/p/"; I=/workspace/p/data/silver/B/items_run.jsonl; O=/workspace/p/data/gold/B; X=/workspace/p/data/silver/B/items_orig224.jsonl
python b_drift.py $O/drift_gpu.json 1000 True > $O/drift_gpu.log 2>&1; echo DRIFT_GPU_DONE $(date)
python b_pass.py lora $X $O/orig_lora.jsonl --remap "$RM" > $O/orig_lora.log 2>&1 &
python b_pass.py router $X $O/orig_router.jsonl --remap "$RM" > $O/orig_router.log 2>&1 &
python b_drift.py $O/drift_cpu.json 100 False > $O/drift_cpu.log 2>&1 &
wait; echo ORIGFIX_DONE $(date)
sed "s#/var/home/itskyf/Projects/itskyf/MTH076-Noise-Robust-ASR/#/workspace/p/#g" $X > /workspace/x_vm.jsonl; mkdir -p data/gold/mega
MEGA_KEEP_DELTA=1 python orig_mega_asr_run.py /workspace/x_vm.jsonl replay_orig > $O/replay_orig.log 2>&1; echo REPLAY_DONE $(date)
python b_pass.py routed $X $O/orig_routed_fwd.jsonl --remap "$RM" > $O/orig_routed_fwd.log 2>&1; echo ROUTED_FWD_DONE $(date)
python b_pass.py routed $X $O/orig_routed_rev.jsonl --remap "$RM" --order reverse > $O/orig_routed_rev.log 2>&1; echo ROUTED_REV_DONE $(date)
python b_pass.py routed $X $O/orig_routed_reload.jsonl --remap "$RM" --reload > $O/orig_routed_reload.log 2>&1; echo ROUTED_RELOAD_DONE $(date)
python b_pass.py routed $I $O/new_routed.jsonl --remap "$RM" > $O/new_routed.log 2>&1; echo ALL_DONE $(date)
