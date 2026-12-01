"""Tạo bundle offline bằng CPU từ các sample được chọn trong samples.json."""

import argparse
import hashlib
import io
import json
import tarfile
from pathlib import Path

import numpy as np
import plots
import soundfile as sf
from parts import PIXIT_LABELS, num, pct
from words import alignment

HERE = Path(__file__).resolve().parent
DATA = HERE.parent / "data"
VIVOS = "A/followup/demo"
PIXIT = "C/vi_transfer_demo"
NEMO_INPUT = "C/nemo_in"
NEMO_OUTPUT = "C/nemo"


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def jsonl(path):
    return [
        json.loads(line)
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]


def row(rows, field, value):
    match = next((record for record in rows if record[field] == value), None)
    if match is None:
        raise ValueError(f"No cached row with {field}={value}")
    return match


def wave(path):
    if not path.is_file():
        raise FileNotFoundError(path)
    samples, rate = sf.read(path, dtype="float32")
    if (
        rate != plots.RATE
        or samples.ndim != 1
        or not samples.size
        or not np.isfinite(samples).all()
    ):
        raise ValueError(f"Expected nonempty finite mono audio at 16 kHz: {path}")
    return samples


def pcm(path, samples):
    if np.max(np.abs(samples)) > 1:
        raise ValueError(f"PCM playback would clip: {path}")
    sf.write(path, samples, plots.RATE, subtype="PCM_16")


def scored(
    label,
    text,
    *,
    method=None,
    norm=None,
    edits=None,
    words=None,
    confidence=None,
    weight=None,
    audio=None,
):
    return {
        "method": method,
        "label": label,
        "text": text,
        "norm": norm,
        "edits": edits,
        "words": words,
        "confidence": confidence,
        "weight": weight,
        "audio": audio,
    }


def check_conf_oa(raw_conf, enh_conf, weight):
    """Conf-OA: w = c_raw / (c_raw + c_enh + eps), w áp lên waveform có nhiễu."""
    if abs(weight - raw_conf / (raw_conf + enh_conf + 1e-8)) > 1e-5:
        raise ValueError(f"Conf-OA weight {weight} != c_raw/(c_raw+c_enh+epsilon)")


def vivos_condition(folder, key, dest):
    labels = {"white0": "Nhiễu trắng · 0 dB", "rirs0": "Nhiễu điểm RIRS · 0 dB"}
    (item,) = jsonl(folder / "case.jsonl")
    sub = dest / key
    sub.mkdir(exist_ok=True)
    outputs, signals = [], []
    names = {
        "raw": "Có nhiễu",
        "enh": "Speech Enhancement",
        "fixed": "Fixed OA",
        "conf": "Conf-OA",
    }
    for method in ("raw", "enh", "fixed", "conf", "clean"):
        output = item["outputs"][method]
        samples = wave(folder / f"{method}.wav")
        digest = hashlib.sha256(samples.astype("<f4", copy=False).tobytes()).hexdigest()
        if digest != output["hash"]:
            raise ValueError(f"Waveform hash mismatch: {key}/{method}")
        if method == "clean":
            continue
        pcm(sub / f"{method}.wav", samples)
        signals.append((names[method], samples))
        outputs.append(
            scored(
                names[method],
                output["text"],
                method=method,
                norm=output["text_norm"],
                edits=output["word_edits"],
                words=item["ref_tokens"],
                confidence=output["conf"],
                weight=item["weights"].get(method),
                audio=f"{key}/{method}.wav",
            )
        )
    by = {o["method"]: o for o in outputs}
    # Fixed OA dùng w=0.5 (đối chứng); Conf-OA dùng weight cho waveform có nhiễu.
    if item["weights"]["fixed"] != 0.5:
        raise ValueError("Unexpected Fixed OA weight")
    check_conf_oa(
        by["raw"]["confidence"], by["enh"]["confidence"], item["weights"]["conf"]
    )
    plots.spectrograms(sub / "spectrogram.png", signals)
    clean = item["outputs"]["clean"]
    return (
        item,
        {
            "key": key,
            "label": labels[key],
            "outputs": outputs,
            "figure": f"{key}/spectrogram.png",
        },
        scored(
            "Waveform sạch → ASR",
            clean["text"],
            method="clean",
            norm=clean["text_norm"],
            edits=clean["word_edits"],
            words=item["ref_tokens"],
            confidence=clean["conf"],
        ),
        clean["hash"],
    )


def enhancement(data, sid, dest):
    if sid.startswith("VIVOS"):
        root = data / "silver" / VIVOS / sid
        conditions, items, cleans, hashes = [], [], [], set()
        for key in ("white0", "rirs0"):
            item, condition, clean, digest = vivos_condition(root / key, key, dest)
            items.append(item)
            conditions.append(condition)
            cleans.append(clean)
            hashes.add(digest)
        if len(hashes) != 1 or len({i["ref_norm"] for i in items}) != 1:
            raise ValueError("VIVOS conditions do not share the same clean utterance")
        if len({c["text"] for c in cleans}) != 1:
            raise ValueError("Clean ASR output differs between conditions")
        pcm(dest / "clean.wav", wave(root / "white0" / "clean.wav"))
        item = items[0]
        return {
            "dataset": "VIVOS test",
            "model": "MossFormerGAN_SE_16K · Whisper-large-v3 (greedy, vi)",
            "backend": "Whisper-large-v3",
            "source": f"data/silver/{VIVOS}/{sid}/{{white0,rirs0}}/case.jsonl",
            "reference": item["ref"],
            "reference_norm": item["ref_norm"],
            "clean_audio": "clean.wav",
            "clean": cleans[0],
            "conditions": conditions,
        }
    folder = data / "silver/A/vi_transfer_demo" / sid
    item = read(folder / "case.json")
    names = {"raw": "Có nhiễu", "enh": "Speech Enhancement", "oa": "Conf-OA"}
    outputs, signals = [], []
    for clip in item["playback"]:
        stem = Path(clip["file"]).stem
        method = {"oa": "conf"}.get(stem, stem.split("_")[0])
        weight = clip["weight_raw"]
        label = names.get(stem, "Fixed OA")
        copy_verified_wav(folder, dest, clip)
        signals.append(
            (
                f"{label} · {weight:g} gốc" if method == "fixed" else label,
                wave(dest / clip["file"]),
            )
        )
        outputs.append(
            scored(
                label,
                clip["hyp"],
                method=method,
                norm=clip["hyp_norm"],
                edits=clip["edits"],
                words=clip["n_ref"],
                confidence=clip["decoder"]["conf"],
                weight=weight if method in ("fixed", "conf") else None,
                audio=clip["file"],
            )
        )
    by = {o["method"]: o for o in outputs}
    check_conf_oa(
        by["raw"]["confidence"], by["enh"]["confidence"], by["conf"]["weight"]
    )
    plots.spectrograms(dest / "spectrogram.png", signals)
    pcm(
        dest / "clean.wav",
        wave(data / Path(item["source"]["clean_audio"]).relative_to("data")),
    )
    return {
        "dataset": "FLEURS vi_vn test",
        "model": "MossFormerGAN_SE_16K · PhoASR-whisper-small (greedy, vi)",
        "backend": "PhoASR-whisper-small",
        "source": f"data/silver/A/vi_transfer_demo/{sid}/case.json",
        "reference": item["source"]["ref_raw"],
        "reference_norm": item["ref_norm"],
        "clean_audio": "clean.wav",
        "clean": None,
        "conditions": [
            {
                "key": "rirs-5",
                "label": f"Nhiễu điểm RIRS · {item['measured_snr_db']:.0f} dB ({item['source']['noise_file']})",
                "outputs": outputs,
                "figure": "spectrogram.png",
            }
        ],
    }


def cleanmel(data, sid, dest):
    silver, gold = data / "silver/D", data / "gold/D"
    item = row(jsonl(silver / "manifest.jsonl"), "id", sid)
    decoded = row(jsonl(gold / "espnet_main.jsonl"), "name", sid)
    metric = row(jsonl(gold / "mel_metrics_main.jsonl"), "name", sid)
    scores = {
        r["path"]: r
        for r in jsonl(gold / "perutt_main_all.jsonl")
        if r["id"] == sid and r["backend"] == "espnet"
    }
    raw = wave(silver / "wav_in" / f"{sid}.wav")
    # L_map_rerun: cùng checkpoint chạy lại 2026-12-01 cho các câu Track D không giữ Mel/Vocos (khớp từng bit ở câu trùng)
    lmap = next(
        d for d in (gold / "L_map", gold / "L_map_rerun") if (d / "logmel" / f"{sid}.npy").is_file()
    )
    voc = wave(lmap / "wav" / f"{sid}.wav")
    direct = np.load(lmap / "logmel" / f"{sid}.npy")
    clean = np.load(lmap / "logmel_ref" / f"{sid}.npy")  # tham chiếu sạch ở gain của đầu vào có nhiễu
    gain = plots.input_gain(raw)
    raw_mel, voc_mel = plots.logmel(raw, gain), plots.logmel(voc, gain)
    if not (
        raw_mel.shape == direct.shape == clean.shape == voc_mel.shape
        and direct.shape[1] == metric["n_frames"]
    ):
        raise ValueError(f"Mel shapes do not match cached metrics: {sid}")
    # Mel đã tính lại phải tái tạo khoảng cách (l1_cmn) đã lưu cho cùng sample.
    cmn = lambda m: m - m.mean(-1, keepdims=True)
    dist = {
        key: float(np.abs(cmn(mel) - cmn(clean)).mean())
        for key, mel in (("raw", raw_mel), ("mel", direct), ("voc", voc_mel))
    }
    cached = {
        "raw": metric["raw"]["l1_cmn"],
        "mel": metric["enh"]["l1_cmn"],
        "voc": metric["voc"]["l1_cmn"],
    }
    if any(abs(dist[k] - cached[k]) > 0.05 for k in dist):
        raise ValueError(f"Recomputed Mel distance {dist} != cached {cached}")
    pcm(dest / "raw.wav", raw)
    pcm(dest / "vocoder.wav", voc)
    vmax = max(m.max() for m in (raw_mel, direct, voc_mel, clean))
    panels = {
        "raw": ("mel_raw.png", raw_mel),
        "mel": ("mel_direct.png", direct),
        "voc": ("mel_voc.png", voc_mel),
        "clean": ("mel_clean.png", clean),
    }
    for name, mel in panels.values():
        plots.mel_panel(dest / name, mel, vmax)
    condition = (
        f"Nhiễu môi trường MS-SNSD · {item['noise_file']} · {item['snr_db']} dB"
        if "noise_file" in item
        else f"Tiếng vang phòng RWCP · {item['rir_file']}"
    )
    outputs = [
        scored(
            label,
            decoded[key],
            method=key,
            edits=scores[key]["edits"],
            words=scores[key]["nref"],
        )
        for key, label in (
            ("raw", "Waveform có nhiễu → frontend log-Mel của ASR → ASR"),
            ("mel", "CleanMel → log-Mel phục hồi (direct, không qua vocoder) → ASR"),
            (
                "voc",
                "CleanMel → log-Mel → Vocos → waveform → frontend log-Mel của ASR → ASR",
            ),
        )
    ]
    return {
        "dataset": "LibriSpeech test-clean",
        "condition": condition,
        "model": "CleanMel offline L-map · Vocos · ESPnet REVERB Transformer + char LM (beam 20)",
        "source": "data/gold/D/{L_map,espnet_main.jsonl,perutt_main_all.jsonl,mel_metrics_main.jsonl}",
        "reference": item["ref"],
        "audio": "raw.wav",
        "vocoder_audio": "vocoder.wav",
        "panels": {key: name for key, (name, _) in panels.items()},
        "mel_l1": cached,
        "outputs": outputs,
    }


def mixture(item):
    source = item["source"]
    return {
        "dataset": "SparseLibriMix · LibriSpeech test-clean",
        "condition": f"Chồng lấn {pct(source['overlap_ratio'])} (thực), {pct(source['overlap_ratio_nominal'], 0)} (danh định) · SIR {num(source['sir_db'], 2)} dB · clean",
        "references": [
            {"speaker": speaker, "text": ref}
            for speaker, ref in zip(source["speakers"], source["refs"], strict=True)
        ],
        "audio": "mix_single_0.wav",
        "duration": source["dur_s"],
    }


def copy_verified_wav(folder, dest, clip):
    name = clip["file"]
    if Path(name).name != name or Path(name).suffix != ".wav":
        raise ValueError(f"Invalid playback filename: {name}")
    src = folder / name
    content = src.read_bytes()
    if hashlib.sha256(content).hexdigest() != clip["playback_sha256"]:
        raise ValueError(f"Playback hash mismatch: {name}")
    (dest / name).write_bytes(content)


def pixit(data, sid, dest):
    folder = data / "silver" / PIXIT / sid
    item = read(folder / "case.json")
    for clip in item["playback"]:
        copy_verified_wav(folder, dest, clip)
    variants = []
    for key, label in zip(("V0_auto", "V9_filt_sep"), PIXIT_LABELS, strict=True):
        variant, score = item["variants"][key], item["scores"][key]
        streams = [
            {"audio": c["file"], "text": c["hyp"], "silent": c["silence_guard"]}
            for c in item["playback"]
            if c["file"].startswith(key + "_")
        ]
        if len(streams) != variant["n_streams"]:
            raise ValueError(f"Unexpected stream count for {key}")
        figure = f"{key}.png" if variant["turns"] else None
        if figure:
            plots.timeline(dest / figure, variant["turns"], item["source"]["dur_s"])
        der = score[
            "der"
        ]  # "total" là tổng thời lượng tham chiếu (giây), không phải DER
        debug = variant["dbg"]
        variants.append(
            {
                "label": label,
                "streams": streams,
                "figure": figure,
                "turns": variant["turns"],
                "errors": score["errors"],
                "words": score["n_ref"],
                "cpwer": score["cpwer"],
                "der": (der["fa"] + der["miss"] + der["conf"]) / der["total"],
                "n_clusters": debug["n_clusters"],
                "n_dummy": debug["n_dummy_padded"],
                "n_empty": score["n_empty_streams"],
            }
        )
    # diagnostics[0] = stage_diag.jsonl (V0…V7); [1] = stage_diag_filt.jsonl (V8…V11, bộ lọc đã đổi).
    diag, diag_filt = item["diagnostics"]
    if {diag["id"], diag_filt["id"]} != {item["source"]["id"]}:
        raise ValueError("PixIT diagnostics belong to another mixture")
    clusters = {
        name: dbg["n_clusters"]
        for d in (diag, diag_filt)
        for name, dbg in d["variants_dbg"].items()
    }
    if (
        clusters["V0_auto"] != item["variants"]["V0_auto"]["dbg"]["n_clusters"]
        or clusters["V9_filt_sep"]
        != item["variants"]["V9_filt_sep"]["dbg"]["n_clusters"]
    ):
        raise ValueError("PixIT diagnostics disagree with the packed variants")
    sisdr, active = item["local_sisdr"]["sisdr"], item["local_sisdr"]["active"]
    if len(sisdr) != diag["n_chunks"] or len(diag["auto_clusters"]) != diag["n_chunks"]:
        raise ValueError("PixIT diagnostics chunk count mismatch")
    chunks = [
        {
            "chunk": c,
            "slots": [
                {
                    "slot": k,
                    "active": active[c][k],
                    "sisdr": sisdr[c][k],
                    "oracle_ref": diag["oracle_map"][c][k],
                    "v0_cluster": diag["auto_clusters"][c][k],
                }
                for k in range(len(active[c]))
            ],
        }
        for c in range(diag["n_chunks"])
    ]
    # Trace slot → cụm của cả hai cấu hình (trace_demo.py chạy lại trên GPU và đã khớp số cụm, timeline với case.json).
    trace_path = folder / "trace.json"
    if trace_path.is_file():
        trace = read(trace_path)
        v0 = trace["V0_auto"]
        if v0["n_kept"] != diag["n_emb_pass_filter"] or any(
            v0["cluster"][c][k] != diag["auto_clusters"][c][k]
            for c in range(diag["n_chunks"])
            for k in range(len(active[c]))
            if active[c][k]
        ):
            raise ValueError("PixIT trace disagrees with the cached diagnostics")
        for variant, key in zip(variants, ("V0_auto", "V9_filt_sep"), strict=True):
            if trace[key]["n_clusters"] != variant["n_clusters"]:
                raise ValueError(f"PixIT trace cluster count differs for {key}")
            variant["trace"] = {"kept": trace[key]["kept"], "cluster": trace[key]["cluster"], "n_kept": trace[key]["n_kept"]}
    mechanism = {
        "chunks": chunks,
        "n_emb_pass_filter": diag["n_emb_pass_filter"],
        "n_active_local": diag["n_active_local"],
        "max_simultaneous": diag["frame_count_max"],
        "overlap_frame_frac": diag["frame_count_frac_ge2"],
        "emb_mix": diag["emb_mix"],
        "emb_sep": diag["emb_sep"],
        "ablation_clusters": {
            key: clusters[key]
            for key in ("V0_auto", "V8_filt_mix", "V3_sepemb", "V9_filt_sep")
        },
    }
    result = mixture(item)
    for index, ref in enumerate(result["references"]):
        ref["audio"] = f"oracle_sources_{index}.wav"
    return dict(
        result,
        model="pyannote/speech-separation-ami-1.0 · ECAPA · Whisper-large-v3",
        source=f"data/silver/{PIXIT}/{sid}/case.json",
        variants=variants,
        mechanism=mechanism,
    )


def sortformer_probs(gold, session, turns):
    """Xác suất hoạt động theo frame của Sortformer (nemo_dump_probs.py, chạy lại cho ra RTTM/SegLST giống hệt). Cột k = speaker_k."""
    path = gold / "sortformer_probs_demo.json"
    if not path.is_file() or session not in (runs := read(path)):
        return {}
    run = runs[session]
    probs, step = run["probs"], run["frame_sec"]
    for start, end, label in turns:
        k = int(label.rsplit("_", 1)[1])
        frames = [p[k] for p in probs[int(start / step + 1e-6) : max(int(start / step + 1e-6) + 1, round(end / step))]]
        if sum(frames) / len(frames) < 0.5:
            raise ValueError(f"Sortformer probabilities do not support RTTM turn {label} {start}-{end}")
    return {"probs": probs, "frame_sec": step}


def ssa(data, sid, dest):
    folder = data / "silver" / PIXIT / sid
    item = read(folder / "case.json")
    session = item["source"]["id"].replace("/", "__")
    model_input = row(
        jsonl(data / "silver" / NEMO_INPUT / "manifest.jsonl"), "uniq_id", session
    )
    link = data / "silver" / NEMO_INPUT / "links" / f"{session}.wav"
    original = data / Path(item["source"]["audio"]).relative_to("data")
    clip = row(item["playback"], "file", "mix_single_0.wav")
    signal_hash = hashlib.sha1(
        wave(link).astype("<f4", copy=False).tobytes()
    ).hexdigest()
    if (
        Path(model_input["audio_filepath"]).name != link.name
        or not link.samefile(original)
        or model_input["offset"] != 0
        or abs(model_input["duration"] - item["source"]["dur_s"]) > 0.001
        or signal_hash != clip["input_waveform_sha1"]
    ):
        raise ValueError("PixIT and NeMo inputs do not match")
    copy_verified_wav(folder, dest, clip)
    gold = data / "gold" / NEMO_OUTPUT
    segments = [r for r in read(gold / "seglst.json") if r["session_id"] == session]
    if not segments:
        raise ValueError(f"No NeMo SegLST segments for {session}")
    turns = []
    for line in (gold / "rttm" / f"{session}.rttm").read_text().splitlines():
        fields = line.split()
        if fields:
            start, duration = map(float, fields[3:5])
            turns.append((start, start + duration, fields[7]))
    if not turns:
        raise ValueError(f"No RTTM activity for {session}")
    plots.timeline(dest / "sortformer.png", turns, item["source"]["dur_s"])
    return dict(
        mixture(item),
        model="NeMo Multitalker Parakeet Streaming 0.6B v1 · Streaming Sortformer 4spk v2.1",
        source=f"data/gold/{NEMO_OUTPUT}/seglst.json · rttm/{session}.rttm",
        segments=segments,
        **sortformer_probs(gold, session, turns),
        turns=turns,
        activity_only=sorted(
            {s for _, _, s in turns} - {r["speaker"] for r in segments}
        ),
        figure="sortformer.png",
    )


def mega(data, sid, dest):
    item = row(jsonl(data / "silver/B/items.jsonl"), "id", sid)
    r = row(jsonl(data / "gold/B/per_item.jsonl"), "id", sid)
    if (
        r["ref"] != item["ref"]
        or item["condition"] != r["cond"]
        or not 0 <= r["p"] <= 1
    ):
        raise ValueError("Mega-ASR input and cached result do not match")
    pcm(dest / "input.wav", wave(data / "silver/B" / f"{sid}.wav"))
    base = scored("Base", r["base"], edits=r["eb"], words=r["n"])
    lora = scored("LoRA", r["lora"], edits=r["el"], words=r["n"])
    chosen = lora if r["p"] >= 0.5 else base
    conditions = {
        "clean": "Sạch",
        "compound": "Nhiễu điểm 0 dB + xa mic + tiếng vọng",
        "snr-5": "Nhiễu điểm RIRS · −5 dB",
    }
    return {
        "dataset": item["src"],
        "condition": conditions[item["condition"]],
        "reference": r["ref"],
        "audio": "input.wav",
        "model": "Mega-ASR · Qwen3-ASR-1.7B · LoRA mega-asr-merged · audio_quality_router",
        "source": "data/gold/B/per_item.jsonl · router, base và LoRA chạy riêng",
        "score": r["p"],
        "route": chosen["label"],
        "outputs": [base, lora, dict(chosen, label="Routed")],
    }


LIBRISPEECH = "bronze/librispeech/test-clean.tar.gz"


def librispeech_clean(data, utt, expected):
    """Âm thanh sạch và transcript của một utterance LibriSpeech test-clean, đọc thẳng từ tar.gz (không giải nén cả kho)."""
    speaker, chapter, _ = utt.split("-")
    base = f"LibriSpeech/test-clean/{speaker}/{chapter}/"
    flac, trans = f"{base}{utt}.flac", f"{base}{speaker}-{chapter}.trans.txt"
    found = {}
    with tarfile.open(data / LIBRISPEECH, "r:gz") as tar:
        for member in tar:
            if member.name in (flac, trans):
                found[member.name] = tar.extractfile(member).read()
                if len(found) == 2:
                    break
    if len(found) != 2:
        raise FileNotFoundError(f"{utt} not found in {LIBRISPEECH}")
    text = dict(l.split(" ", 1) for l in found[trans].decode().splitlines())[utt]
    if expected(text) is False:
        raise ValueError(f"LibriSpeech transcript of {utt} differs from the released ground truth")
    samples, rate = sf.read(io.BytesIO(found[flac]), dtype="float32")
    if rate != plots.RATE or samples.ndim != 1 or not np.isfinite(samples).all():
        raise ValueError(f"Expected mono 16 kHz audio for {utt}")
    return samples


def robustger(data, sid, dest):
    import itertools

    import torch
    from transformers.models.whisper.english_normalizer import EnglishTextNormalizer

    path = "robustger/rgfull_lf_Babble_0dB.json"
    r = row(read(data / "gold" / path)["rows"], "id", sid)
    test = data / "bronze/robust_hyporadise/test_lf_Babble_0dB.pt"
    released = row(torch.load(test, weights_only=True), "id", sid)
    emb = released["emb_diff"]
    if (
        released["input"] != r["nbest"]
        or released["ground_truth"] != r["ground_truth"]
        or len(r["nbest"]) != 5
        or tuple(emb.shape) != (20, 384)
        or len(released["am_score"]) != 5
    ):
        raise ValueError("RobustGER released inputs and cached run do not match")
    # emb_diff = 2 khối × 10 hàng; mỗi khối theo thứ tự combinations(range(5), 2).
    # Kiểm chứng: hàng zero ⇔ hai giả thuyết trùng văn bản (không cần SBERT).
    pairs = list(itertools.combinations(range(5), 2))
    norms = [
        [float(x) for x in emb[k * 10 : (k + 1) * 10].norm(dim=-1)] for k in range(2)
    ]
    for block in norms:
        for (i, j), size in zip(pairs, block, strict=True):
            if (size < 1e-6) != (r["nbest"][i] == r["nbest"][j]):
                raise ValueError(
                    "emb_diff row order does not match identical-text pairs"
                )
    normalize = EnglishTextNormalizer({})
    ref = normalize(r["ground_truth"])
    # Chỉ có LibriSpeech sạch cùng utterance; audio có nhiễu đúng ID (LibriSpeech-FreeSound) không lấy được nên không dựng lại.
    clean, clean_source = None, None
    try:
        samples = librispeech_clean(data, sid.split("_")[0], lambda text: normalize(text) == ref)
        pcm(dest / "clean.wav", samples)
        clean = "clean.wav"
        utt = sid.split("_")[0]
        clean_source = f"{LIBRISPEECH} · LibriSpeech/test-clean/{utt.split('-')[0]}/{utt.split('-')[1]}/{utt}.flac · sha1(clean.wav)={hashlib.sha1((dest / clean).read_bytes()).hexdigest()}"
    except (FileNotFoundError, ValueError) as error:
        print(f"F · {sid} · no clean audio · {error}")
    outputs = []
    for key, label in (
        ("top1", "Whisper Top-1 (rank 1) trước hiệu chỉnh"),
        ("corrected", "Sau RobustGER (greedy, top_k=1)"),
    ):
        norm = normalize(r[key])
        edits = sum(kind != "same" for kind, _, _ in alignment(ref, norm))
        outputs.append(
            scored(
                label,
                r[key],
                norm=norm,
                edits=edits,
                words=len(ref.split()),
                method=key,
            )
        )
    nbest = [
        {"text": text, "am_score": score, "norm": normalize(text)}
        for text, score in zip(r["nbest"], released["am_score"], strict=True)
    ]
    return {
        "dataset": "Robust-HyPoradise · LibriSpeech",
        "condition": "Babble · 0 dB",
        "model": "Whisper N-best · Llama-2-7B + RobustGER lf_adapter",
        "source": f"data/gold/{path} · data/bronze/robust_hyporadise/test_lf_Babble_0dB.pt"
        + (f" · âm thanh sạch: data/{clean_source}" if clean_source else ""),
        "reference": r["ground_truth"],
        "reference_norm": ref,
        "clean_audio": clean,
        "nbest": nbest,
        "prompt_tokens": int(released["input_ids_no_response"].numel()),
        "emb_shape": list(emb.shape),
        "emb_pairs": pairs,
        "emb_norms": norms,
        "corrected_in_nbest": r["corrected"] in r["nbest"],
        "outputs": outputs,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--data", type=Path, default=DATA, help="Directory containing silver/ and gold/"
    )
    parser.add_argument(
        "--bundle",
        type=Path,
        default=DATA / "demo",
        help="Output directory for offline playback",
    )
    args = parser.parse_args()
    if not (args.data / "silver").is_dir() or not (args.data / "gold").is_dir():
        parser.error(f"Expected silver/ and gold/ under {args.data}")
    args.bundle.mkdir(parents=True, exist_ok=True)
    builders = {
        "A": enhancement,
        "B": cleanmel,
        "C": pixit,
        "D": ssa,
        "E": mega,
        "F": robustger,
    }
    manifest = {}
    for tab, samples in read(HERE / "samples.json").items():
        manifest[tab] = []
        for selection in samples:
            sid = selection["id"]
            folder = Path(tab) / sid
            dest = args.bundle / folder
            dest.mkdir(parents=True, exist_ok=True)
            try:
                sample = builders[tab](args.data, sid, dest)
            except (
                FileNotFoundError,
                ImportError,
                KeyError,
                StopIteration,
                ValueError,
            ) as error:
                print(f"{tab} · {sid} · unavailable · {type(error).__name__}: {error}")
                continue
            manifest[tab].append(dict(selection, **sample, folder=str(folder)))
            print(f"{tab} · {sid} · ready")
    if not any(manifest.values()):
        parser.exit(1, "No samples available. Existing manifest was preserved.\n")
    path = args.bundle / "manifest.json"
    tmp = path.with_suffix(".tmp")
    tmp.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    tmp.replace(path)


if __name__ == "__main__":
    main()
