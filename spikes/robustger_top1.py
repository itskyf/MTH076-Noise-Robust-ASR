"""RobustGER released test file: Whisper top-1 WER vs best-of-5 oracle (diagnostic, uses references). No LLM correction is run here.
  python -I spikes/robustger_top1.py   (file: data/bronze/robust_hyporadise/test_lf_ACVacuum_0dB.pt = HF test_lf/ACVacuum_0dB.pt; loaded weights_only=True)"""
import sys; sys.path.insert(0, "spikes")
import torch
from asr import edit_distance, error_rates, normalizer_for

d = torch.load("data/bronze/robust_hyporadise/test_lf_ACVacuum_0dB.pt", weights_only=True); n = normalizer_for("en")
print("top1", error_rates([(x["ground_truth"], x["input"][0]) for x in d], n))
best = lambda x: min(x["input"], key=lambda h: edit_distance(n(x["ground_truth"]).split(), n(h).split()))
print("oracle best-of-N (diagnostic only)", error_rates([(x["ground_truth"], best(x)) for x in d], n))
