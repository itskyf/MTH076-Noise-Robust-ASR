#!/usr/bin/env bash
# Run a command and report peak *total* GPU memory used (nvidia-smi, includes CUDA context + other processes) and the baseline before start.
# Usage: spikes/gpu_peak.sh CMD ARGS...   (distinguish from torch.cuda.max_memory_allocated, which excludes context/cache)
base=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1); log=$(mktemp)
( while true; do nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1 >> "$log"; sleep 0.5; done ) & sp=$!
s=$(date +%s.%N); "$@"; rc=$?; e=$(date +%s.%N); kill $sp 2>/dev/null
echo "NVML_PEAK_MIB=$(sort -n "$log" | tail -1) BASELINE_MIB=$base WALL_SEC=$(echo "$e - $s" | bc 2>/dev/null || echo ?)"; rm -f "$log"; exit $rc
