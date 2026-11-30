"""Raw / enhanced / fused decoding for the fusion study (one recognizer per run; same decoding for every row). Resumable, dev items first.
For each (condition, utterance): decode raw y and enhanced x_hat, derive Conf-OA weight S' = c(y)/(c(y)+c(x_hat)+1e-8) (paper Eq. 3, conf = Whisper exp(mean token logprob) or wav2vec2 Eq. 5), the alpha-sharpened
weights c_y^a/(c_y^a+c_x^a) (a in 2,4,8,16; a=1 is Conf-OA; TENTATIVE idea, not an established method), then decode fused signals w*y+(1-w)*x_hat for the fixed grid w in {0.25,0.5,0.75}
(w=1 -> raw, w=0 -> enhanced reuse the base decodes), Conf-OA, each alpha, plus gain controls: enhanced scaled to raw RMS ('enh_lm') and level-matched 0.5 mix ('fixed_0.5_lm').
Switching (argmax conf, Eq. 6) needs no extra decode. Alignment is only checked (xcorr lag logged), never corrected.
Usage: python experiments/A_se_control/decode.py KEY [--enh MossFormerGAN_SE_16K] [--limit N]   KEY in: lv3 (whisper-large-v3 bf16) | small (whisper-small bf16) | w2v (wav2vec2-large-960h fp32)
Output: data/gold/A/dec_KEY_ENH.jsonl"""
import json, sys, time
from common import *
from confoa import lag  # spikes/confoa.py (cross-correlation lag)

key = sys.argv[1]; enh = sys.argv[sys.argv.index("--enh") + 1] if "--enh" in sys.argv else "MossFormerGAN_SE_16K"
limit = int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else 0
ALPHAS = (2, 4, 8, 16); FIXED = (0.25, 0.5, 0.75); CHUNK = 4
if key == "w2v":
    from w2v import W2V
    m = W2V("facebook/wav2vec2-large-960h")
    def dec(wavs):
        o = [m.run(w) for w in wavs]; return [dict(text=a["text"], conf=a["conf"], n_tokens=a["n_tokens"]) for a in o]
else:
    asr = BatchAsr({"lv3": "openai/whisper-large-v3", "small": "openai/whisper-small"}[key])
    dec = lambda wavs: asr.transcribe_batch(wavs, "en", 8 if key == "lv3" else 16)
rms = lambda a: float(np.sqrt(np.mean(a ** 2)) + 1e-12)
mf = {(r["cfg"], r["id"]): r for r in map(json.loads, open(A_DIR / f"enh_{enh}_manifest.jsonl"))}
ref = {r["id"]: r["text"] for r in sel_rows()}
out_p = G_DIR / f"dec_{key}_{enh}.jsonl"; G_DIR.mkdir(parents=True, exist_ok=True)
done = {(r["cfg"], r["id"]) for r in map(json.loads, open(out_p))} if out_p.exists() else set()
order = {r["id"]: i for i, r in enumerate(interleaved(sel_rows()))}
todo = sorted((v for k, v in mf.items() if k not in done), key=lambda r: (order[r["id"]], r["cfg"]))
todo = todo[:limit] if limit else todo
t0 = time.time()
for c in range(0, len(todo), CHUNK):
    items = todo[c:c + CHUNK]; ys = [load_wav(r["raw"]) for r in items]; xs = [load_wav(r["enh"]) for r in items]
    base = dec(ys + xs); by, bx = base[:len(items)], base[len(items):]
    sigs, meta = [], []
    for i, (r, y, x) in enumerate(zip(items, ys, xs)):
        cy, cx = by[i]["conf"], bx[i]["conf"]; W = {"oa": cy / (cy + cx + 1e-8)}
        for a in ALPHAS: W[f"oa_a{a}"] = cy ** a / (cy ** a + cx ** a + 1e-30)
        for k, w in W.items(): sigs.append(w * y + (1 - w) * x); meta.append((i, k))
        for w in FIXED: sigs.append(w * y + (1 - w) * x); meta.append((i, f"fixed_{w}"))
        xm = x * (rms(y) / rms(x)); sigs.append(xm); meta.append((i, "enh_lm")); sigs.append(0.5 * y + 0.5 * xm); meta.append((i, "fixed_0.5_lm"))
        r["_W"] = W
    fd = dec(sigs); fused = [dict() for _ in items]
    for (i, k), d in zip(meta, fd): fused[i][k] = d
    with open(out_p, "a") as f:
        for i, r in enumerate(items):
            f.write(json.dumps(dict(id=r["id"], cfg=r["cfg"], split=r["split"], speaker=r["speaker"], ref=ref[r["id"]], rms_ratio=r["rms_ratio"], lag=lag(ys[i], xs[i]), weights=r["_W"],
                                    raw=by[i], enh=bx[i], **fused[i]), ensure_ascii=False) + "\n")
    print(f"{c + len(items)}/{len(todo)} {time.time() - t0:.0f}s", flush=True)
