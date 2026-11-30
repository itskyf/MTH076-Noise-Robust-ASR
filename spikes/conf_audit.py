"""Audit of the Whisper utterance confidence against the paper's Eq. 4 (conf(x) = sum_k T_k exp(avg_logprob_k) / sum_k T_k, avg_logprob = openai-whisper segment statistic).
Our asr.py uses exp(mean token log-prob) with HF decoding WITHOUT timestamps (<|notimestamps|>), scored tokens = text tokens + <|endoftext|>.
openai-whisper's default decoding keeps timestamp tokens, so here the same utterances are decoded with return_timestamps=True and conf_ts = exp(mean log-prob over all generated tokens
incl. timestamp tokens and EOT; K = number of <|t|>-delimited segments). Reports token counts, segments K, how conf/ranking/switch decisions change.
Usage: python spikes/conf_audit.py  -> data/gold/confoa/conf_audit_lv3_en.json"""
import json
from pathlib import Path

import soundfile as sf
import torch

from asr import Asr, edit_distance, normalizer_for

asr = Asr("openai/whisper-large-v3"); norm = normalizer_for("en")
cached = {r["id"]: r for r in map(json.loads, open("data/gold/confoa/lv3_en.jsonl"))}
rows = [r for r in map(json.loads, open("data/silver/manifest_enh_MossFormerGAN_SE_16K.jsonl")) if r["lang"] == "en"]
tsb = asr.proc.tokenizer.convert_tokens_to_ids("<|0.00|>")


@torch.inference_mode()
def dec_ts(wav):
    f = asr.proc(wav, sampling_rate=16000, return_tensors="pt").input_features.to("cuda", torch.bfloat16)
    o = asr.model.generate(f, language="en", task="transcribe", num_beams=1, do_sample=False, max_new_tokens=200, return_timestamps=True, return_dict_in_generate=True, output_scores=True)
    r = o["segments"][0][0]["result"]; sc = torch.stack([s.reshape(-1, s.shape[-1])[0] for s in r["scores"]]).float().log_softmax(-1); seq = r["sequences"].reshape(-1)  # processed logits, as in short-form generate
    n = sc.shape[0]; ids = seq[-n:] if len(seq) >= n else torch.cat([seq, torch.tensor([asr.proc.tokenizer.eos_token_id], device=seq.device)])[-n:]
    lp = sc[torch.arange(n), ids.to(sc.device)]
    ts = (ids >= tsb); text = asr.proc.batch_decode(o["sequences"], skip_special_tokens=True)[0].strip()
    return dict(conf=float(lp.mean().exp()), n_tokens=lp.numel(), n_ts=int(ts.sum()), n_text=int((~ts).sum()) - 1, K=max(1, int(ts.sum()) // 2), text=text)


out = []
for r in rows:
    c = cached[r["id"]]; y = sf.read(r["raw_audio"], dtype="float32")[0]; x = sf.read(r["audio"], dtype="float32")[0]; a, b = dec_ts(y), dec_ts(x)
    er = lambda t: edit_distance(norm(r["ref_norm"]).split(), norm(t).split())
    out.append(dict(id=r["id"], condition=r["condition"], conf_raw=c["raw"]["conf"], conf_enh=c["enh"]["conf"], conf_raw_ts=a["conf"], conf_enh_ts=b["conf"], n_tok_notimestamps=c["raw"]["n_tokens"], n_tok_ts=a["n_tokens"], n_ts_tokens=a["n_ts"], K=a["K"],
                    text_same_raw=a["text"].strip() == c["raw"]["text"].strip(), text_same_enh=b["text"].strip() == c["enh"]["text"].strip(), err_raw=er(c["raw"]["text"]), err_enh=er(c["enh"]["text"]),
                    err_raw_ts=er(a["text"]), err_enh_ts=er(b["text"]), K_enh=b["K"]))
n = len(out); dec = lambda o, k: o["conf_raw" + k] >= o["conf_enh" + k]
s = lambda o, k: o["conf_raw" + k] / (o["conf_raw" + k] + o["conf_enh" + k])
res = dict(n=n, K_values=sorted({o["K"] for o in out}), mean_tokens_notimestamps=sum(o["n_tok_notimestamps"] for o in out) / n, mean_tokens_ts=sum(o["n_tok_ts"] for o in out) / n,
           mean_ts_tokens=sum(o["n_ts_tokens"] for o in out) / n, text_identical_frac=sum(o["text_same_raw"] and o["text_same_enh"] for o in out) / n,
           switch_decision_agreement=sum(dec(o, "") == dec(o, "_ts") for o in out) / n, mean_abs_diff_S=sum(abs(s(o, "") - s(o, "_ts")) for o in out) / n,
           mean_S_notimestamps=sum(s(o, "") for o in out) / n, mean_S_ts=sum(s(o, "_ts") for o in out) / n, rows=out)
for key, k, ek in (("ranking_notimestamps", "", ""), ("ranking_ts", "_ts", "_ts")):  # each mode is ranked against the errors of ITS OWN transcripts
    r = dict(correct=0, incorrect=0, error_tie=0, conf_tie=0)
    for o in out:
        er_, ee_ = o["err_raw" + ek], o["err_enh" + ek]
        if er_ == ee_: r["error_tie"] += 1
        elif abs(o["conf_raw" + k] - o["conf_enh" + k]) < 1e-6: r["conf_tie"] += 1
        elif (o["conf_raw" + k] > o["conf_enh" + k]) == (er_ < ee_): r["correct"] += 1
        else: r["incorrect"] += 1
    res[key] = r
res["note"] = ("conf_ts = exp(global mean log-prob over all generated tokens incl. timestamp tokens and EOT) is a PROXY of Eq. 4 (sum_k T_k exp(avg_logprob_k)/sum_k T_k); "
               "it equals Eq. 4 only when K=1 (one segment). K>1 for %d/%d utterances (K_raw) / %d (K_enh). switch_decision_agreement is a separate descriptive cross-mode measure."
               % (sum(o["K"] > 1 for o in out), n, sum(o["K_enh"] > 1 for o in out)))
Path("data/gold/confoa/conf_audit_lv3_en.json").write_text(json.dumps(res, indent=1)); print({k: v for k, v in res.items() if k != "rows"})
