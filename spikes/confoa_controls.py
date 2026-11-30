"""Fixed-weight OA controls + per-utterance confidence audit for Conf-OA (reuses cached raw/enhanced decodes from confoa.py).
Adds: fixed OA with raw-signal weight w in {0.25, 0.5, 0.75}; level-matched 0.5 OA (enhanced scaled to raw RMS) as an amplitude ablation;
exploratory entropy-confidence OA (conf_H = exp(-mean Shannon entropy of decoding steps), same weight formula) -- NOT the paper's formulation.
Ranking audit: does conf(y)>conf(x_hat) pick the lower-error hypothesis? correct / incorrect / error-tie (uninformative) / conf-tie reported separately.
Usage: python spikes/confoa_controls.py MODEL LANG CONFOA_TAG [--manifest data/silver/manifest_enh_X.jsonl]  -> data/gold/confoa/CONFOA_TAG.controls.{jsonl,metrics.json}"""
import json
from pathlib import Path

import soundfile as sf
import torch
import typer

from asr import Asr, edit_distance, error_rates, normalizer_for

app = typer.Typer(add_completion=False)
rms = lambda a: float(a.pow(2).mean().sqrt().clamp_min(1e-9))


@app.command()
def main(model: str, lang: str, tag: str, manifest: str = "data/silver/manifest_enh_MossFormerGAN_SE_16K.jsonl", limit: int = 0):
    cached = {r["id"]: r for r in map(json.loads, open(f"data/gold/confoa/{tag}.jsonl"))}
    rows = [r for r in map(json.loads, open(manifest)) if r["id"] in cached]; rows = rows[:limit] if limit else rows
    asr, norm, out = Asr(model), normalizer_for(lang), []
    ed = lambda ref, hyp: edit_distance(norm(ref).split(), norm(hyp).split())
    for r in rows:
        c = cached[r["id"]]; ref = r["ref_norm"]
        y = torch.as_tensor(sf.read(r["raw_audio"], dtype="float32")[0]); x = torch.as_tensor(sf.read(r["audio"], dtype="float32")[0])
        res = dict(id=r["id"], condition=r["condition"], ref=ref, raw=c["raw"], enh=c["enh"], oa=c["oa"], switch=c["switch"], oracle_oa=c["oracle_oa"], s_conf=c["s_conf"],
                   rms_ratio=rms(x) / rms(y))
        for w in (0.25, 0.5, 0.75): res[f"fixed_{w}"] = asr.transcribe(w * y + (1 - w) * x, lang)
        xm = x * (rms(y) / rms(x)); res["fixed_0.5_levelmatched"] = asr.transcribe(0.5 * y + 0.5 * xm, lang)
        a, b = asr.transcribe(y, lang), asr.transcribe(x, lang)  # re-decode to obtain entropies (deterministic: text/conf identical to cached)
        res["raw_ent"], res["enh_ent"] = a["mean_entropy"], b["mean_entropy"]; res["decode_identical"] = a["text"] == c["raw"]["text"] and b["text"] == c["enh"]["text"]
        ca, cb = torch.exp(torch.tensor(-a["mean_entropy"])).item(), torch.exp(torch.tensor(-b["mean_entropy"])).item()
        res["s_ent"] = ca / (ca + cb + 1e-8); res["ent_oa"] = asr.transcribe(res["s_ent"] * y + (1 - res["s_ent"]) * x, lang)
        res["ent_switch"] = a if ca >= cb else b
        res["err_raw"], res["err_enh"] = ed(ref, c["raw"]["text"]), ed(ref, c["enh"]["text"])
        out.append(res)
    d = Path("data/gold/confoa"); (d / f"{tag}.controls.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in out) + "\n")
    keys = ["raw", "enh", "fixed_0.25", "fixed_0.5", "fixed_0.75", "fixed_0.5_levelmatched", "oa", "switch", "ent_oa", "ent_switch", "oracle_oa"]
    met = {}
    for cnd in sorted({o["condition"] for o in out}) + ["ALL"]:
        sub = [o for o in out if cnd == "ALL" or o["condition"] == cnd]
        m = {k: round(100 * error_rates([(o["ref"], o[k]["text"]) for o in sub], norm)["wer"], 1) for k in keys}; m["n"] = len(sub); met[cnd] = m
    def rank(sub, ck):
        r = dict(correct=0, incorrect=0, error_tie=0, conf_tie=0)
        for o in sub:
            cy, cx = (o["raw"]["conf"], o["enh"]["conf"]) if ck == "conf" else (2.718281828 ** -o["raw_ent"], 2.718281828 ** -o["enh_ent"])
            if o["err_raw"] == o["err_enh"]: r["error_tie"] += 1
            elif abs(cy - cx) < 1e-6: r["conf_tie"] += 1
            elif (cy > cx) == (o["err_raw"] < o["err_enh"]): r["correct"] += 1
            else: r["incorrect"] += 1
        return r
    s = torch.tensor([o["s_conf"] for o in out]); q = torch.quantile(s, torch.tensor([0.0, 0.25, 0.5, 0.75, 1.0])).tolist()
    met["_audit"] = dict(rank_conf=rank(out, "conf"), rank_entropy=rank(out, "ent"), s_conf_quantiles_min_q1_med_q3_max=[round(v, 3) for v in q],
                         s_ent_mean=round(sum(o["s_ent"] for o in out) / len(out), 3), rms_ratio_quantiles=[round(v, 2) for v in torch.quantile(torch.tensor([o["rms_ratio"] for o in out]), torch.tensor([0.0, 0.5, 1.0])).tolist()],
                         decode_identical_all=all(o["decode_identical"] for o in out))
    (d / f"{tag}.controls.metrics.json").write_text(json.dumps(met, indent=1))
    for k, v in met.items(): print(k, v)


if __name__ == "__main__":
    app()
