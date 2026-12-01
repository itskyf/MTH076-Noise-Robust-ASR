"""MTH076 · giao diện Gradio cho các kết quả ASR đã lưu."""

import argparse
import json
from html import escape
from pathlib import Path

import gradio as gr
from parts import (
    FILE_ROUTE,
    asset,
    audio_el,
    PIXIT_LABELS,
    cleanmel_diagram,
    ger_flow,
    legend_errors,
    num,
    oa_diagram,
    pct,
    pixit_diagram,
    score_text,
    ssa_diagram,
    table,
    timeline_svg,
    transcript,
    weight_bar,
    wer_bar,
)
from words import alignment, highlight

# Mega-ASR (tab E) ẩn khỏi luồng demo chính; builder và artifact vẫn giữ trong prepare.py.
HIDDEN = {"E"}
BUNDLE = Path(__file__).resolve().parent.parent / "data/demo"

TABS = {
    "A": (
        "Speech Enhancement & Conf-OA",
        "Khử nhiễu rồi đưa lại một phần tín hiệu gốc có giúp ASR nhận dạng tốt hơn không?",
    ),
    "B": (
        "CleanMel",
        "ASR vốn dùng đặc trưng âm học, vậy có cần tái tạo waveform sau khi khử nhiễu không?",
    ),
    "C": (
        "PixIT",
        "Làm thế nào tách và giữ đúng lời nói của từng người khi họ nói đồng thời?",
    ),
    "D": (
        "SSA · NeMo Multitalker",
        "Có thể nhận dạng riêng từng người mà không cần tách waveform không?",
    ),
    "E": (
        "Mega-ASR",
        "p(degraded) là điểm phân loại tình trạng âm học. Ngưỡng 0,5 chọn mô hình gốc hoặc nhánh LoRA. Routed áp dụng lại quy tắc này trên hai bản chép đã lưu.",
    ),
    "F": (
        "RobustGER",
        "ASR có nhiều giả thuyết cho cùng một câu nói. Có thể dùng các giả thuyết chưa được chọn để sửa top-1 không?",
    ),
}


def audio(folder, name, label):
    path = asset(folder, name)
    if path:
        gr.Audio(path, label=label, interactive=False, editable=False, buttons=[])
    else:
        gr.Markdown(f"**{label}** · Thiếu tệp âm thanh trong gói demo.")


def score(output):
    if output["edits"] is None or not output["words"]:
        return ""
    return f"{output['edits']}/{output['words']} lỗi · WER {pct(output['edits'] / output['words'])}"


def text_card(title, text, details="", marked=None):
    info = f'<p class="asr-detail">{escape(details)}</p>' if details else ""
    diff = f'<p class="asr-diff">{marked}</p>' if marked else ""
    return (
        f'<div class="asr-card"><h3>{escape(title)}</h3>{info}'
        f'<p class="asr-text">{escape(text) if text else "∅"}</p>{diff}</div>'
    )


def scored_card(output, reference_norm=None, note=None):
    details = [score(output)]
    if note:
        details.append(note)
    else:
        if output["confidence"] is not None:
            details.append(f"Confidence {num(output['confidence'], 3)}")
        if output["weight"] is not None:
            details.append(f"w = {num(output['weight'], 3)}")
    marked = (
        highlight(reference_norm, output["norm"])
        if reference_norm and output["norm"] is not None
        else None
    )
    return text_card(
        output["label"], output["text"], "  ·  ".join(filter(None, details)), marked
    )


def mix_name(weight):
    raw = round(weight * 100)
    return f"{raw}% tín hiệu gốc + {100 - raw}% tín hiệu tăng cường"


def observe_a(sample, by):
    """Nhận xét dựng từ số lỗi của chính sample/điều kiện đang chọn, không gắn câu chữ theo ID."""
    r, e, c = (by[m]["edits"] for m in ("raw", "enh", "conf"))
    f = by["fixed50"]["edits"] if by.get("fixed50") else None
    if e < r:
        se = f"SE giảm số lỗi từ {r} xuống {e}"
    elif e == r:
        se = f"SE giữ nguyên số lỗi ({r} → {e})"
    else:
        se = f"SE làm tăng số lỗi từ {r} lên {e}"
    if c < min(r, e):
        mix = f"Conf-OA, kết hợp tín hiệu gốc và tín hiệu tăng cường, giảm xuống {c} lỗi"
    elif c > max(r, e):
        mix = f"Conf-OA, kết hợp lại tín hiệu gốc, làm số lỗi tăng lên {c}"
    else:
        mix = f"Conf-OA đạt {c} lỗi, nằm giữa tín hiệu gốc ({r}) và tín hiệu sau tăng cường ({e})"
    tie = ""
    if f is not None:
        tie = (
            f" Conf-OA và Fixed OA 50/50 cùng {c} lỗi."
            if f == c
            else f" Conf-OA {c} lỗi, Fixed OA 50/50 {f} lỗi."
        )
    lines = [f"{se}; {mix}.{tie}"]
    if sample["backend"] == "Whisper-large-v3":
        delta = ", ".join(
            f"{cond['label'].split(' · ')[0]} "
            + f"{next(o for o in cond['outputs'] if o['method'] == 'conf')['edits'] - next(o for o in cond['outputs'] if o['method'] == 'raw')['edits']:+d}".replace(
                "-", "−"
            )
            for cond in sample["conditions"]
        )
        lines.append(
            f"Cùng câu và SNR, số lỗi đổi theo loại nhiễu (Conf-OA − tín hiệu gốc: {delta}). "
            "Hai điều kiện được chọn để minh họa sau khi xem kết quả."
        )
    else:
        lines.append(
            "Ca FLEURS dùng đầu ra của checkpoint PhoASR-whisper-small công khai, còn VIVOS dùng Whisper-large-v3. "
            "Ca này được chọn sau khi xem kết quả, nên chỉ để minh họa."
        )
    return "".join(f"<p>{escape(x)}</p>" for x in lines)


AGG_A = (
    '<div class="strip"><b>Kết quả chính thức · SRB tiếng Anh</b> (Whisper-large-v3, test gộp 7 điều kiện gồm sạch). '
    "WER của Fixed 0,5 là 4,28%, của Conf-OA là 4,24%; chênh −0,04 điểm %, KTC 95% [−0,16; +0,07] chứa 0 "
    "nên phép so sánh chưa phát hiện khác biệt.</div>"
)


def enhancement(sample, folder, cond=None):
    conditions = {c["key"]: c for c in sample["conditions"]}
    condition = conditions.get(cond) or sample["conditions"][0]
    by = {}
    for output in condition["outputs"]:
        by.setdefault(output["method"], []).append(output)
    raw, enh, conf = by["raw"][0], by["enh"][0], by["conf"][0]
    fixed = by.get("fixed", [])
    main_fixed = next((f for f in fixed if abs(f["weight"] - 0.5) < 1e-9), None)
    reference = sample["reference_norm"]
    w = conf["weight"]
    is_vivos = sample["dataset"] == "VIVOS test"
    gr.HTML(
        '<p class="lead">Conf-OA chạy ASR trên tín hiệu gốc và tín hiệu tăng cường, lấy điểm confidence của hai lượt đó để tính w, '
        "rồi chạy lượt ASR thứ ba trên tín hiệu kết hợp z để lấy bản chép cuối.</p>"
        + oa_diagram(raw["confidence"], enh["confidence"], w)
        + weight_bar(w)
    )
    rows = [
        {
            "title": "Tham chiếu",
            "sub": "oracle · âm thanh sạch",
            "kind": "ref",
            "audio": audio_el(
                folder, sample["clean_audio"], "Âm thanh sạch tham chiếu"
            ),
            "text": escape(reference),
        },
        {
            "title": "Tín hiệu gốc có nhiễu",
            "sub": "y → ASR",
            "kind": "raw",
            "audio": audio_el(folder, raw["audio"], "Có nhiễu"),
            "output": raw,
        },
        {
            "title": "Tín hiệu sau tăng cường",
            "sub": "x̂ → ASR",
            "kind": "proc",
            "audio": audio_el(folder, enh["audio"], "Speech Enhancement"),
            "output": enh,
        },
    ]
    if main_fixed:
        rows.append(
            {
                "title": "Fixed OA",
                "val": f"w = {num(main_fixed['weight'], 3)}",
                "pill": "fixed",
                "sub": "cố định cho mọi câu · đối chứng",
                "kind": "proc",
                "audio": audio_el(folder, main_fixed["audio"], "Fixed OA 50/50"),
                "output": main_fixed,
            }
        )
    rows.append(
        {
            "title": "Conf-OA",
            "val": f"w = {num(w, 3)}",
            "pill": "proc",
            "sub": "w của câu này, tính ở sơ đồ trên",
            "kind": "proc",
            "audio": audio_el(folder, conf["audio"], "Conf-OA"),
            "output": conf,
        }
    )
    gr.HTML(table(rows, reference, metric="Tỷ lệ lỗi token (%)") + legend_errors())
    picks = {"raw": raw, "enh": enh, "conf": conf, "fixed50": main_fixed}
    gr.HTML(f'<div class="obs">{observe_a(sample, picks)}</div>')
    gr.HTML(AGG_A)
    with gr.Accordion("Đối chứng Fixed OA", open=False):
        gr.HTML(
            '<p class="legend">Mỗi mức Fixed OA có âm thanh và bản chép đã giải mã riêng. '
            + (
                "VIVOS dùng w = 0,50, mức lấy từ dev tiếng Anh."
                if is_vivos
                else "Với FLEURS, demo cho xem hai mức cố định 0,25 và 0,50 của checkpoint PhoASR."
            )
            + "</p>"
        )
        known = {mix_name(f["weight"]): f for f in fixed}
        names = list(known)

        def fixed_html(label):
            result = known[label]
            return table(
                [
                    {
                        "title": label,
                        "kind": "proc",
                        "audio": audio_el(folder, result["audio"], label),
                        "output": result,
                    }
                ],
                reference,
                metric="Tỷ lệ lỗi token (%)",
            )

        choice = gr.Radio(
            names,
            value=names[0],
            label="Mức Fixed OA đã giải mã",
            visible=len(names) > 1,
        )
        card = gr.HTML(fixed_html(names[0]))
        choice.change(fixed_html, choice, card, queue=False, api_visibility="private")
    with gr.Accordion("Quan sát phổ", open=False):
        levels = ", ".join(
            f"{round(f['weight'] * 100)}/{100 - round(f['weight'] * 100)}"
            for f in fixed
        )
        gr.HTML(
            f'<p class="legend">Hình gồm {len(fixed) + 3} phổ dựng từ âm thanh đã lưu, cùng thang dBFS và cùng trục: tín hiệu gốc, SE, '
            f"Fixed OA ({levels}) và Conf-OA. Hình luôn vẽ mọi mức Fixed OA đã giải mã nên không đổi theo mức chọn ở mục đối chứng.</p>"
        )
        path = asset(folder, condition["figure"])
        if path:
            gr.Image(
                path,
                show_label=False,
                alt_text="Phổ của tín hiệu gốc, SE, các mức OA cố định đã lưu và Conf-OA",
                interactive=False,
                buttons=["fullscreen"],
            )
        else:
            gr.Markdown("Thiếu hình phổ trong gói demo.")
    with gr.Accordion("Chi tiết bản chép và confidence", open=False):
        clean = sample.get("clean")
        lines = [
            f"<li><b>Tham chiếu sạch → ASR</b> · lỗi / token và tỷ lệ lỗi token: {escape(score_text(clean))} · confidence {num(clean['confidence'], 3)}</li>"
            if clean
            else "",
            f"<li><b>Confidence trên tín hiệu kết hợp</b> (không dùng để tính w): Conf-OA {num(conf['confidence'], 3)}"
            + (
                f" · Fixed OA 50/50 {num(main_fixed['confidence'], 3)}"
                if main_fixed
                else ""
            )
            + "</li>",
            "<li><b>Bản chép gốc (chưa chuẩn hóa)</b>:<ul>"
            + "".join(
                f"<li>{escape(o['label'])}: {escape(o['text']) or '∅'}</li>"
                for o in condition["outputs"]
            )
            + "</ul></li>",
            "<li>SE: MossFormerGAN_SE_16K (ClearerVoice) · ASR: "
            + escape(sample["backend"])
            + " · Confidence là điểm của bộ giải mã, chưa được hiệu chuẩn thành xác suất bản chép đúng.</li>",
        ]
        gr.HTML("<ul class='detail'>" + "".join(lines) + "</ul>")


AGG_B = (
    "<ul class='detail'><li><b>MS-SNSD 0 dB</b> (mẫu và quy trình đo khác ca đang chọn): direct Mel giảm WER 37,0 điểm % so với raw, Vocos giảm 36,0; "
    "Vocos − direct = +1,1 pp [−0,4; +2,5].</li>"
    "<li><b>Mandarin, 80 clip nhiễu thật</b>: CER raw/direct/Vocos = 12,6/7,3/8,9%; Vocos − direct +1,6 pp [0,8; 2,5].</li>"
    "<li>Đây là kết quả tổng hợp theo quy trình đo riêng, không phải kết quả của ca đang chọn và không phải kết luận chung.</li></ul>"
)


def observe_b(sample, outputs):
    d = sample["mel_l1"]
    r, m, v = (outputs[k]["edits"] for k in ("raw", "mel", "voc"))
    n = outputs["raw"]["words"]
    lines = [
        (
            f"Khoảng cách Mel tới log-Mel sạch (L1, bỏ trung bình theo bin): raw {num(d['raw'], 2)} → direct {num(d['mel'], 2)} → Vocos {num(d['voc'], 2)}. "
            f"Lỗi trên {n} từ: raw {r}, direct Mel {m}, Vocos {v}."
        )
    ]
    detail = []
    if d["mel"] < d["raw"]:
        gain = (d["raw"] - d["mel"]) / d["raw"]
        detail.append(
            f"Mel của CleanMel gần log-Mel sạch hơn raw (giảm {gain:.0%} khoảng cách)"
        )
    else:
        detail.append("Mel của CleanMel không gần log-Mel sạch hơn raw")
    if m < r:
        detail.append(f"direct Mel giảm số lỗi từ {r} xuống {m}")
    elif m > r:
        detail.append(f"direct Mel làm số lỗi tăng từ {r} lên {m}")
    else:
        detail.append(f"số lỗi direct Mel bằng raw ({r})")
    lines.append(". ".join(detail) + ". L1 Mel và WER đo hai đại lượng khác nhau.")
    lines.append(
        "Đây là một câu LibriSpeech, chọn sau khi xem kết quả. Cả ba đường dùng cùng bộ nhận dạng. Mel của tín hiệu gốc và của Vocos được tính lại theo quy ước CleanMel, nên "
        "có thể khác đặc trưng mà frontend ESPnet dùng khi giải mã."
    )
    return "".join(f"<p>{escape(x)}</p>" for x in lines)


def cleanmel(sample, folder):
    reference = sample["reference"]
    # Bộ chấm điểm đã lưu tách dấu nháy (I'M → I M); chỉ tô khi số lỗi và số từ tính lại khớp số đã lưu.
    ref_tokens = reference.replace("'", " ")
    by, unmarked = {}, []
    for o in sample["outputs"]:
        hyp = o["text"].replace("'", " ")
        edits = sum(k != "same" for k, *_ in alignment(ref_tokens, hyp))
        ok = (edits, len(ref_tokens.split())) == (o["edits"], o["words"])
        by[o["method"]] = dict(o, norm=hyp if ok else None)
        if not ok:
            unmarked.append(o["method"])
    panels = sample["panels"]

    def img(key, alt):
        path = asset(folder, panels[key])
        if path:
            return f'<img src="{FILE_ROUTE}{escape(path)}" alt="{escape(alt)}">'
        return f'<span class="miss">Thiếu hình {escape(alt)} trong gói demo</span>'

    gr.HTML(
        '<div class="setup two"><div><b>Đầu vào chung: waveform có nhiễu</b>'
        f"{audio_el(folder, sample['audio'], 'Waveform có nhiễu')}"
        f'<div class="src"><small class="sub">Tham chiếu</small><div>{escape(reference)}</div>'
        f"<small class='sub'>{escape(sample['condition'])}</small></div></div>"
        f'<div><small class="sub">Log-Mel sạch dùng làm tham chiếu</small>{img("clean", "Log-Mel sạch")}</div></div>'
    )
    gr.HTML(cleanmel_diagram())
    scale = max(o["edits"] / o["words"] for o in by.values()) or 1
    d = sample["mel_l1"]
    cols = []
    for key, title, sub, audio_html in (
        (
            "raw",
            "1 · Raw",
            "ASR tự trích log-Mel từ waveform có nhiễu",
            "<small class='sub'>Dùng audio đầu vào chung ở trên</small>",
        ),
        (
            "mel",
            "2 · Direct Mel",
            "log-Mel phục hồi đưa thẳng vào ASR",
            "<small class='sub'>Không tạo waveform nên không có audio để nghe</small>",
        ),
        (
            "voc",
            "3 · Qua Vocos",
            "Mel → waveform → ASR trích lại",
            audio_el(folder, sample["vocoder_audio"], "Waveform Vocos"),
        ),
    ):
        o = by[key]
        cols.append(
            f'<div class="vbox {"raw" if key == "raw" else "proc"}"><div class="vhead"><h3>{title}</h3>'
            f'<span class="big">{pct(o["edits"] / o["words"])}</span></div>'
            f'<div class="sub">{sub}</div><div><b class="val">{o["edits"]}/{o["words"]} lỗi</b> · WER càng thấp càng tốt</div>'
            f"{img(key, 'Log-Mel ' + title)}"
            f'<div class="sub">Khoảng cách Mel tới sạch: <b class="val">{num(d[key], 2)}</b></div>'
            f"<div>{audio_html}</div>"
            f'<div class="t"><p>{transcript(o, ref_tokens)}</p></div>'
            f"{wer_bar(o, scale, 'raw' if key == 'raw' else 'proc')}</div>"
        )
    gr.HTML(
        f'<div class="trio">{"".join(cols)}</div>'
        + legend_errors(
            "so theo từ; giữ chữ hoa như ESPnet xuất và tách dấu nháy như bộ chấm điểm đã lưu"
            + (
                f" · chưa tô được cột {', '.join(unmarked)} (số lỗi tính lại khác số đã lưu)"
                if unmarked
                else ""
            )
        )
    )
    gr.HTML(f'<div class="obs">{observe_b(sample, by)}</div>')
    with gr.Accordion("Kết quả tổng hợp trên toàn tập", open=False):
        gr.HTML(AGG_B)


# Hai bảng màu theme-aware (xem style.css): màu chỉ phân biệt nhãn trong từng hệ thống, không nối danh tính giữa hai hệ thống.
VARIANT_COLORS = (
    tuple(f"var(--va{i})" for i in range(5)),
    tuple(f"var(--vb{i})" for i in range(5)),
)


def sources_html(sample, folder, with_audio=True):
    """Hỗn hợp + tham chiếu (oracle) một lần."""
    refs = "".join(
        f"<div><b>Nguồn {i} · LibriSpeech {escape(ref['speaker'])}</b>: {escape(ref['text'])}</div>"
        for i, ref in enumerate(sample["references"], 1)
    )
    oracle = ""
    if with_audio:
        players = "".join(
            f"<div>Nguồn {i}: {audio_el(folder, ref.get('audio'), f'Nguồn sạch {i}')}</div>"
            for i, ref in enumerate(sample["references"], 1)
        )
        oracle = f"<details><summary>Nghe từng nguồn sạch (oracle để đối chiếu, không phải đầu vào của hệ thống nào)</summary>{players}</details>"
    return (
        '<div class="setup"><div><b>Hỗn hợp (đầu vào)</b>'
        f"{audio_el(folder, sample['audio'], 'Hỗn hợp')}"
        f"<small class='sub'>{escape(sample['condition'])}</small></div>"
        f'<div class="src"><small class="sub">Tham chiếu theo nguồn (oracle)</small>{refs}{oracle}</div></div>'
    )


def voiced(v):
    return sum(not s["silent"] for s in v["streams"])


def streams_text(v):
    text = f"{len(v['streams'])} luồng ({voiced(v)} có tiếng"
    return text + (f", {v['n_dummy']} dummy toàn số 0)" if v["n_dummy"] else ")")


def slot_map(v):
    """Slot cục bộ → cụm theo từng chunk; viền liền = embedding được dùng để gom cụm."""
    trace = v.get("trace")
    if not trace:
        return "—"
    groups = []
    for c, (kept, clusters) in enumerate(zip(trace["kept"], trace["cluster"], strict=True)):
        chips = "".join(
            f'<span class="slot{" kept" if kept[k] else ""}">slot {k} → cụm {cl}</span>'
            for k, cl in enumerate(clusters)
            if cl >= 0
        )
        groups.append(f'<span class="chunkg"><small>chunk {c}</small>{chips}</span>')
    return "".join(groups)


def mechanism_table(sample):
    """So sánh hai cấu hình đúng tại hai khâu bị đổi, kèm số đếm và trace thật của ca đang chọn."""
    v0, v9 = sample["variants"]
    mech, refs = sample["mechanism"], len(sample["references"])
    kept = lambda v: f'<b class="val">{v["trace"]["n_kept"] if v.get("trace") else mech["n_emb_pass_filter"]}/{mech["n_active_local"]} embedding</b> qua lọc'
    rows = [
        ("① Nguồn embedding", "Cắt từ hỗn hợp, theo vùng slot hoạt động", "Lấy từ tín hiệu đã tách của slot, cùng vùng hoạt động"),
        ("② Embedding đưa vào gom cụm", "Slot nói một mình ≥ 20% số frame của chunk", "Slot hoạt động ≥ 20% số frame của chunk, tính cả frame chồng lấn"),
    ]
    rows = [(k, escape(a), escape(b)) for k, a, b in rows]
    rows.append(("Qua bộ lọc ở ca này", kept(v0), kept(v9) if v9.get("trace") else "—"))
    if v0.get("trace"):
        rows.append(("Slot cục bộ → cụm", slot_map(v0), slot_map(v9)))
    rows += [
        ("Cụm ước lượng", f'<b class="val">{v0["n_clusters"]} cụm</b>', f'<b class="val">{v9["n_clusters"]} cụm</b>'),
        ("Luồng đầu ra", escape(streams_text(v0)), escape(streams_text(v9))),
    ]
    body = "".join(f'<div class="mk">{escape(k)}</div><div>{a}</div><div>{b}</div>' for k, a, b in rows)
    return (
        f'<div class="mech"><div></div><div class="mh">{escape(PIXIT_LABELS[0])}</div><div class="mh">{escape(PIXIT_LABELS[1])}</div>{body}</div>'
        '<p class="legend">'
        + ('<span class="slot kept">viền liền</span> embedding được dùng để gom cụm · <span class="slot">viền đứt</span> bị lọc, sau đó vẫn được gán vào một cụm. ' if v0.get("trace") else "")
        + f'Ca này có <b>{refs} nguồn tham chiếu</b> (oracle, chỉ để chấm điểm); số cụm và số luồng do hệ thống ước lượng. '
        f'Theo frame, tối đa {mech["max_simultaneous"]} người hoạt động cùng lúc.</p>'
    )


ATTRIBUTION_C = (
    '<p class="legend">PixIT là của <a href="https://arxiv.org/abs/2403.02288">Kalda và cộng sự (Odyssey 2024)</a>. '
    "Cấu hình điều chỉnh đổi hai khâu trên pipeline có sẵn <code>pyannote/speech-separation-ami-1.0</code>; "
    'lấy embedding từ tín hiệu đã tách là cách Kalda và cộng sự đã dùng ở '
    '<a href="https://www.isca-archive.org/interspeech_2024/kalda24_interspeech.html">DISPLACE 2024</a>. '
    "Nhóm chỉ cài đặt hai thay đổi trên checkpoint có sẵn và đo trên SparseLibriMix, không huấn luyện lại.</p>"
)


def variant_box(sample, folder, index, axis_end):
    v = sample["variants"][index]
    palette = VARIANT_COLORS[index]
    labels = sorted({label for _, _, label in v["turns"]})
    tracks = [
        {
            "label": label,
            "intervals": [(a, b) for a, b, lab in v["turns"] if lab == label],
            "color": palette[i % len(palette)],
        }
        for i, label in enumerate(labels)
    ]
    label = PIXIT_LABELS[index]
    rows = []
    for i, stream in enumerate(v["streams"]):
        text = (
            '<span class="none">im lặng / dummy toàn số 0 — không có bản chép</span>'
            if stream["silent"]
            else escape(stream["text"]) or '<span class="none">∅ (bản chép rỗng)</span>'
        )
        player = audio_el(folder, stream["audio"], f"{label} luồng {i}")
        if i >= 2:
            player = f"<details><summary>nghe</summary>{player}</details>"
        rows.append(
            f'<div class="stream"><b>Luồng {i}</b><div>{player}</div><div>{text}</div></div>'
        )
    return (
        f'<div class="vbox {"proc" if index else "raw"}">'
        f'<div class="vhead"><h3>{escape(label)}</h3><span class="big" title="cpWER">{pct(v["cpwer"])}</span></div>'
        f'<div class="sub"><b class="val">cpWER {v["errors"]}/{v["words"]} lỗi</b> · càng thấp càng tốt · DER {pct(v["der"], 2)}</div>'
        f"{timeline_svg(tracks, axis_end, sample['duration'], width=620, label_w=110)}"
        f"<div>{''.join(rows)}</div></div>"
    )


def local_sisdr(mech):
    """SI-SDR (dB, theo nguồn oracle khớp) của các slot đang hoạt động trong chunk đầu tiên có từ hai slot hoạt động."""
    for chunk in mech["chunks"]:
        active = [s for s in chunk["slots"] if s["active"] and s["oracle_ref"] >= 0]
        if len(active) >= 2:
            return [s["sisdr"][s["oracle_ref"]] for s in active]
    return []


def observe_c(sample):
    v0, v9 = sample["variants"]
    refs, mech = len(sample["references"]), sample["mechanism"]
    default, tuned = "Cấu hình mặc định", "Cấu hình điều chỉnh"
    lines = [
        f"{default}: {v0['n_clusters']} cụm cho {refs} nguồn tham chiếu, cpWER {pct(v0['cpwer'])} ({v0['errors']}/{v0['words']}). "
        f"{tuned}: {v9['n_clusters']} cụm, cpWER {pct(v9['cpwer'])} ({v9['errors']}/{v9['words']})."
    ]
    detail = []
    if v0["n_clusters"] < refs:
        gains = local_sisdr(mech)
        if gains:
            detail.append(
                "Mạng tách cục bộ vẫn xuất hai tín hiệu chứa lời nói "
                f"(SI-SDR so với nguồn oracle: {' và '.join(num(g) for g in gains)} dB)"
            )
        detail.append(
            f"bộ lọc mặc định giữ {mech['n_emb_pass_filter']}/{mech['n_active_local']} embedding nên các slot rơi vào {v0['n_clusters']} cụm"
        )
        if v0["n_dummy"]:
            detail.append(
                f"theo frame có tối đa {mech['max_simultaneous']} người hoạt động cùng lúc nhưng chỉ có {v0['n_clusters']} cụm, nên pipeline đệm thêm một luồng dummy toàn số 0"
            )
    if v9["n_clusters"] > refs:
        detail.append(
            f"{tuned} chia thành {v9['n_clusters']} cụm trong khi tham chiếu có {refs} nguồn (over-clustering), nên lời của một nguồn có thể rơi vào nhiều luồng"
        )
    if detail:
        joined = "; ".join(detail)
        lines.append(joined[0].upper() + joined[1:] + ".")
    if v9["cpwer"] > v0["cpwer"]:
        lines.append(f"{tuned} không tốt hơn {default.lower()} ở ca này.")
    elif v9["cpwer"] < v0["cpwer"]:
        lines.append(f"{tuned} giảm cpWER ở ca này.")
    lines.append(
        "DER đo thời điểm và nhãn người nói; cpWER đo lời trong từng luồng sau khi ghép luồng với nguồn theo hoán vị tốt nhất, kể cả luồng thừa hoặc thiếu. "
        "Vì vậy DER thấp chưa bảo đảm lời được gán đúng người. Hai ca này được chọn sau khi xem kết quả; kết quả tổng hợp lấy từ tập xác nhận 48 hỗn hợp riêng."
    )
    return "".join(f"<p>{escape(x)}</p>" for x in lines)


def pixit_ablation(sample):
    m = sample["mechanism"]
    mix, sep = (
        m["emb_mix"]["cos_two_refs_same_chunk"],
        m["emb_sep"]["cos_two_refs_same_chunk"],
    )
    cos = "".join(
        f'<div class="cosbar"><span>{name}</span><span class="bar"><i class="{kind}" style="width:{max(value, 0) * 100:.1f}%"></i></span><b class="val">{num(value, 3)}</b></div>'
        for name, value, kind in (
            ("Embedding từ hỗn hợp", mix, "raw"),
            ("Embedding từ tín hiệu đã tách", sep, "proc"),
        )
        if value is not None
    )
    abl = m["ablation_clusters"]
    tick = lambda on: "✓" if on else "—"
    table_rows = "".join(
        f"<tr><td>{name}</td><td>{tick(e)}</td><td>{tick(f)}</td><td><b>{abl[key]}</b></td></tr>"
        for name, key, e, f in (
            ("Mặc định", "V0_auto", 0, 0),
            ("Chỉ đổi ② (lọc)", "V8_filt_mix", 0, 1),
            ("Chỉ đổi ① (nguồn embedding)", "V3_sepemb", 1, 0),
            ("Điều chỉnh gom cụm (①+②)", "V9_filt_sep", 1, 1),
        )
    )
    return f"""
<p>Mỗi lần chỉ đổi một khâu, cùng hỗn hợp. Bảng chỉ có số cụm của ca này; chưa có cpWER cho hai cấu hình đổi một khâu.</p>
<table class="mini"><tr><th>Cấu hình</th><th>① tín hiệu tách</th><th>② lọc có chồng lấn</th><th>Số cụm</th></tr>{table_rows}</table>
<p>Cosine giữa embedding của hai nguồn tham chiếu trong cùng chunk. Cosine thấp nghĩa là hai embedding ít giống nhau, dễ phân biệt hơn. Đây chỉ là chẩn đoán trên một chunk, không bảo đảm gom cụm luôn đúng hơn:</p>{cos}
<p class="legend">Khi hai người nói chồng lấn, embedding lấy từ hỗn hợp bị lẫn đặc trưng của cả hai. Tín hiệu đã tách ít bị lẫn hơn, nhưng có thể mang artifact mà mô hình embedding chưa gặp lúc huấn luyện (Kalda và cộng sự, 2024). Nhóm cũng quan sát hiện tượng chia quá nhiều cụm (xem ca không chồng lấn).</p>"""


def pixit_chunks(sample):
    m = sample["mechanism"]
    tuned = sample["variants"][1].get("trace")
    rows = ""
    for c in m["chunks"]:
        for s in c["slots"]:
            rows += f"<tr><td>{c['chunk']}</td><td>{s['slot']}</td>"
            if s["active"]:
                rows += (
                    f"<td>hoạt động</td><td>{' / '.join(f'{x:+.1f}'.replace('.', ',') for x in s['sisdr'])}</td><td>nguồn {s['oracle_ref'] + 1}</td>"
                    f"<td>cụm {s['v0_cluster']}</td><td>{f'cụm {tuned["cluster"][c["chunk"]][s["slot"]]}' if tuned else '—'}</td>"
                )
            else:
                rows += "<td>không hoạt động</td><td></td><td></td><td></td><td></td>"
            rows += "</tr>"
    return (
        '<table class="mini"><tr><th>chunk</th><th>slot</th><th>trạng thái</th><th>SI-SDR so với nguồn 1 / 2 (dB)</th><th>khớp oracle</th>'
        "<th>cụm · mặc định</th><th>cụm · điều chỉnh</th></tr>"
        f"{rows}</table>"
        '<p class="legend">SI-SDR so với nguồn oracle chỉ để chẩn đoán, không phải đầu vào của hai cấu hình. Số hiệu cụm của hai cấu hình độc lập với nhau.</p>'
    )


def pixit(sample, folder):
    gr.HTML(sources_html(sample, folder))
    gr.HTML(
        '<p class="lead">Embedding người nói là vector giúp biết hai đoạn tiếng nói có cùng một người hay không. '
        "Gom cụm dùng chúng để nối các slot cục bộ của từng chunk thành người nói của cả bản ghi.</p>"
        + pixit_diagram()
        + mechanism_table(sample)
        + ATTRIBUTION_C
    )
    ends = [end for v in sample["variants"] for _, end, _ in v["turns"]]
    axis_end = max([sample["duration"], *ends])
    gr.HTML(
        '<div class="duo">'
        + "".join(variant_box(sample, folder, i, axis_end) for i in range(2))
        + "</div>"
        '<p class="legend">Timeline vẽ hoạt động theo nhãn của model, đúng timestamp model xuất và cùng trục thời gian. Màu chỉ phân biệt nhãn trong từng hệ thống '
        "và không có nghĩa là nhãn hay luồng của hai cấu hình là cùng một người hoặc cùng một nguồn LibriSpeech.</p>"
    )
    gr.HTML(f'<div class="obs">{observe_c(sample)}</div>')
    with gr.Accordion("Đối chứng từng thay đổi", open=False):
        gr.HTML(pixit_ablation(sample))
    with gr.Accordion("Chi tiết từng chunk và slot", open=False):
        gr.HTML(pixit_chunks(sample))


SSA_MODELS = (
    '<div class="duo"><div class="vbox"><h3>Sortformer học gì</h3>'
    "<p>Dự đoán, theo từng frame 80 ms, xác suất từng slot trong 4 slot speaker đang nói. Đầu ra của mạng là ma trận T × 4 xác suất "
    "(dải đậm nhạt trên timeline bên dưới); đoạn hoạt động (khung viền) có được sau bước hậu xử lý.</p></div>"
    '<div class="vbox"><h3>Parakeet học gì, nhận điều kiện nào</h3>'
    "<p>Học chép lời của một speaker đích trong hỗn hợp khi biết speaker đó nói lúc nào. Activity của speaker được nhân vào đặc trưng ở một lớp của encoder, "
    "đi qua mạng truyền thẳng nhỏ rồi cộng lại (speaker kernel injection). Huấn luyện trên hỗn hợp với transcript của speaker đích. "
    "Khi chạy, activity lấy từ xác suất Sortformer, cắt ngưỡng 0,5 ở từng frame; tham số không đổi, không cần đoạn giọng mẫu và không tách waveform. "
    "Mỗi speaker là một lượt giải mã trên cùng hỗn hợp.</p></div></div>"
    '<p class="legend">Cơ chế theo <a href="https://arxiv.org/abs/2506.22646">Wang và cộng sự (Interspeech 2025)</a>, mô hình trong paper có 238M tham số. '
    'Checkpoint nhóm chạy là bản 0,6B của NVIDIA, dữ liệu huấn luyện khác paper (theo model card '
    '<a href="https://huggingface.co/nvidia/multitalker-parakeet-streaming-0.6b-v1">Parakeet</a>, '
    '<a href="https://huggingface.co/nvidia/diar_streaming_sortformer_4spk-v2.1">Sortformer</a>).</p>'
)

def ssa(sample, folder):
    gr.HTML(sources_html(sample, folder, with_audio=False))
    gr.HTML(ssa_diagram() + SSA_MODELS)
    duration = sample["duration"]
    segments = sorted(sample["segments"], key=lambda seg: seg["start_time"])
    activity_speakers = {lab for _, _, lab in sample["turns"]}
    transcript_speakers = {seg["speaker"] for seg in segments}
    speakers = sorted(activity_speakers | transcript_speakers)
    color = {sp: f"var(--spk{i % 3})" for i, sp in enumerate(speakers)}
    number = {id(seg): i for i, seg in enumerate(segments, 1)}
    probs = sample.get("probs")
    column = lambda sp: [p[int(sp.rsplit("_", 1)[1])] for p in probs]
    tracks = []
    for sp in speakers:
        mine = [seg for seg in segments if seg["speaker"] == sp]
        turns = [(a, b) for a, b, lab in sample["turns"] if lab == sp]
        if probs:
            tracks.append(
                {"label": f"{sp} · Sortformer", "intervals": turns, "color": color[sp], "outline": True, "heat": (column(sp), sample["frame_sec"])}
            )
        else:
            tracks.append({"label": f"{sp} · hoạt động", "intervals": turns, "color": color[sp], "faint": True})
        tracks.append(
            {
                "label": f"{sp} · ASR" if mine else f"{sp} · không có bản chép",
                "intervals": [(seg["start_time"], seg["end_time"]) for seg in mine],
                "color": color[sp],
                "tags": {k: number[id(seg)] for k, seg in enumerate(mine)},
            }
        )
    ends = [e for _, e, _ in sample["turns"]] + [seg["end_time"] for seg in segments]
    gr.HTML(
        timeline_svg(tracks, max([duration, *ends]), duration, width=1000, label_w=210)
        + (
            '<p class="legend">Hàng Sortformer: mỗi ô là một frame 80 ms, càng đậm thì xác suất speaker đó đang nói càng cao; khung viền là đoạn hoạt động sau hậu xử lý. '
            if probs
            else '<p class="legend">Hàng mờ là đoạn hoạt động Sortformer ước lượng. '
        )
        + "Hàng ASR có đánh số là các segment Parakeet chép được. Mốc thời gian giữ nguyên như model xuất. Nhãn speaker do model ước lượng, không gắn với ID LibriSpeech hay luồng của PixIT.</p>"
    )
    rows = "".join(
        f'<div class="seg" style="border-left-color:{color[seg["speaker"]]}"><b>{number[id(seg)]}</b>'
        f'<span class="sub">{escape(seg["speaker"])} · {num(seg["start_time"], 2)}–{num(seg["end_time"], 2)} s</span>'
        f"<span>{escape(seg['words'])}</span></div>"
        for seg in segments
    )
    gr.HTML(f'<div class="segs">{rows}</div>')
    over = [seg for seg in segments if seg["end_time"] > duration]
    lines = [
        (
            f"Sortformer ghi nhận hoạt động của {len(activity_speakers)} nhãn; Parakeet xuất {len(segments)} đoạn có bản chép cho "
            f"{len(transcript_speakers)} nhãn."
        )
    ]
    activity_only = activity_speakers - transcript_speakers
    if activity_only:
        names = ", ".join(sorted(activity_only))
        peak = ""
        if probs:
            peak = " (" + "; ".join(
                (f"{sp}: " if len(activity_only) > 1 else "")
                + f"xác suất cao nhất {num(max(column(sp)), 2)}, {sum(p > 0.5 for p in column(sp))} frame trên 0,5"
                for sp in sorted(activity_only)
            ) + ")"
        lines.append(
            f"{names} chỉ có hoạt động ngắn{peak} và không có bản chép. Đây là ước lượng của Sortformer, chưa chứng tỏ có thêm một người nói thật."
        )
    if over:
        lines.append(
            f"{len(over)} segment kết thúc sau mốc cuối audio ({f"{duration:g}".replace(".", ",")} s); timestamp được giữ nguyên như model xuất."
        )
    lines.append(
        "PixIT và SSA dùng cùng hỗn hợp nhưng khác bộ gán hoạt động và bộ nhận dạng."
    )
    gr.HTML(
        '<div class="obs">' + "".join(f"<p>{escape(x)}</p>" for x in lines) + "</div>"
    )


def mega(sample, folder):
    with gr.Row():
        with gr.Column(min_width=260, scale=2):
            gr.Markdown("### Đầu vào và quyết định router")
            audio(folder, sample["audio"], "Waveform đầu vào")
            gr.HTML(
                text_card(
                    "p(degraded) của classifier",
                    f"{num(sample['score'], 4)} · Chọn {sample['route']}",
                    "Ngưỡng chọn LoRA 0,5 · điểm không dự báo lợi ích của LoRA",
                )
            )
            gr.HTML(text_card("Bản chép tham chiếu", sample["reference"]))
        with gr.Column(min_width=300, scale=3):
            gr.Markdown("### Kết quả nhận dạng")
            for output in sample["outputs"]:
                gr.HTML(scored_card(output))


def nbest_rows(sample):
    """Năm giả thuyết theo thứ tự trong bộ phát hành: top-1 tô lỗi so với ground truth; rank 2–5 tô từ khác top-1."""
    top = sample["nbest"][0]["norm"]
    first_out = sample["outputs"][0]
    seen, rows = {}, []
    for rank, hyp in enumerate(sample["nbest"], 1):
        first = seen.setdefault(hyp["norm"], rank)
        if rank == 1:
            body = highlight(sample["reference_norm"], first_out["norm"]) or "∅"
            tag = f'<span class="tagc">top-1 · {first_out["edits"]}/{first_out["words"]} lỗi</span>'
        else:
            body = (
                " ".join(
                    escape(h)
                    if kind == "same"
                    else f'<mark class="diff">{escape(h)}</mark>'
                    for kind, _, h in alignment(top, hyp["norm"])
                    if h
                )
                or "∅"
            )
            tag = f'<span class="tagc">trùng rank {first}</span>' if first != rank else ""
        rows.append(
            f'<div class="nb-row{" top" if rank == 1 else ""}"><b>{rank}</b><span>{body}</span>{tag}</div>'
        )
    return "".join(rows)


def observe_f(sample):
    top, fixed = sample["outputs"]
    a, b = top["edits"], fixed["edits"]
    if b < a:
        first = f"RobustGER giảm số lỗi từ {a} xuống {b} trên {top['words']} từ ở ca này."
    elif b > a:
        first = (
            f"RobustGER làm tăng số lỗi (từ {a} lên {b} trên {top['words']} từ): "
            "hiệu chỉnh bằng language model không bảo đảm bản chép trung thực hơn với lời nói gốc."
        )
    else:
        first = f"Số lỗi không đổi ({a} trên {top['words']} từ)."
    ranks = [i for i, h in enumerate(sample["nbest"], 1) if h["norm"] == fixed["norm"]]
    second = (
        "Bản chép mới trùng giả thuyết rank "
        + ", ".join(map(str, ranks))
        + " (RobustGER sinh văn bản, không bỏ phiếu)."
        if ranks
        else "Bản chép mới không có trong N-best: RobustGER sinh văn bản mới thay vì chọn một trong năm câu. Điều đó không có nghĩa là bản mới đúng."
    )
    return "".join(
        f"<p>{escape(x)}</p>"
        for x in (
            first,
            second,
            "Hai ca này được chọn sau khi xem kết quả (một tốt, một xấu), nên không suy rộng hiệu quả ra toàn bộ dataset.",
        )
    )


GER_SCRIPT = "https://huggingface.co/datasets/PeacefulData/Robust-HyPoradise/blob/main/generate_robust_hp.py"


def robustger(sample, folder):
    reference = sample["reference_norm"]
    top, fixed = sample["outputs"]
    n_total = sample["emb_shape"][0]
    if sample.get("clean_audio"):
        setup = (
            f'<div class="setup"><div><b>Nghe bản sạch</b>{audio_el(folder, sample["clean_audio"], "Tham chiếu sạch")}'
            '<small class="sub">LibriSpeech test-clean. Đây không phải audio có nhiễu đã dùng để sinh N-best.</small></div>'
            f'<div class="src"><small class="sub">Ground truth</small><div>{escape(sample["reference"])}</div>'
            f'<small class="sub">{escape(sample["condition"])} · không có audio có nhiễu đúng ID, nên ca này chỉ minh họa ở mức văn bản</small></div></div>'
        )
    else:
        setup = (
            f'<div class="setup"><div><b>Ground truth</b><div>{escape(sample["reference"])}</div></div>'
            '<div class="src"><small class="sub">Ca này minh họa cách xử lý bản chép, lấy từ dữ liệu Robust-HyPoradise đã phát hành. '
            "Gói demo không có âm thanh đúng ID của ca này.</small></div></div>"
        )
    gr.HTML(setup)
    gr.HTML(
        ger_flow()
        + '<p class="legend">Sơ đồ minh họa (schematic). Khi suy luận, adapter chỉ nhận văn bản N-best và sai khác embedding; audio chỉ xuất hiện lúc tác giả huấn luyện (chưng cất thông tin nhiễu). '
        "Llama-2 viết lại bản chép, không bỏ phiếu và không chọn một trong năm câu. Whisper và embedding do tác giả chuẩn bị; nhóm không chạy lại hai bước này.</p>"
    )
    gr.HTML(
        '<div class="nb"><div><div class="nbh">Whisper N-best (thứ tự trong bộ phát hành)</div>'
        f"{nbest_rows(sample)}</div>"
        '<div class="nbm"><span class="arrow">→</span></div>'
        '<div><div class="nbh">Bản chép do RobustGER sinh</div>'
        '<div class="vbox proc"><div class="vhead"><h3>RobustGER</h3>'
        f'<span class="big">{fixed["edits"]} lỗi</span></div>'
        f'<div class="sub"><b class="val">{fixed["edits"]}/{fixed["words"]} từ</b> · WER {pct(fixed["edits"] / fixed["words"])} · càng thấp càng tốt</div>'
        f'<div class="t"><p>{transcript(fixed, reference)}</p></div></div></div></div>'
        + legend_errors("tô theo ground truth đã chuẩn hóa")
        + '<p class="legend"><mark class="diff">từ</mark> khác top-1 (rank 2–5). Beam search giữ nhiều chuỗi ứng viên ở mỗi bước sinh token, khác greedy chỉ giữ một chuỗi, rồi lấy tối đa 5 giả thuyết. '
        "Năm vị trí là năm giả thuyết của một lần giải mã, không phải năm model hay năm lần tăng cường. Vị trí trùng văn bản được giữ nguyên như trong bộ phát hành.</p>"
    )
    gr.HTML(f'<div class="obs">{observe_f(sample)}</div>')
    with gr.Accordion("Chi tiết embedding và score", open=False):
        pairs = [f"{i + 1}–{j + 1}" for i, j in sample["emb_pairs"]]
        norms = "".join(
            f"<tr><td>{p}</td><td>{num(x, 2)}</td><td>{num(y, 2)}</td></tr>"
            for p, x, y in zip(pairs, *sample["emb_norms"], strict=True)
        )
        scores = "".join(
            f"<tr><td>{i}</td><td>{num(h['am_score'], 3)}</td></tr>"
            for i, h in enumerate(sample["nbest"], 1)
        )
        gr.HTML(
            f"<p><b>Đầu vào của adapter</b> · prompt N-best (<code>input_ids_no_response</code>): {sample['prompt_tokens']} token; "
            f"sai khác embedding <code>emb_diff</code> {sample['emb_shape'][0]}×{sample['emb_shape'][1]}.</p>"
            f'<p><code>emb_diff</code> theo <a href="{GER_SCRIPT}">script sinh dữ liệu đã công bố</a>: hàng 1–10 là khối mức từ, hàng 11–20 là khối mức câu; '
            "mỗi khối có 10 cặp giả thuyết (i&lt;j), Δ = embedding(i) − embedding(j), embedding SBERT <code>all-MiniLM-L6-v2</code> 384 chiều. "
            "Script công bố có một biến chưa khai báo, nên chưa thể khẳng định nó đã sinh đúng các tệp này. Hai điểm khớp: shape 20×384 và hàng bằng 0 đúng ở các cặp văn bản trùng. "
            "‖Δ‖ là độ lớn sai khác embedding, không phải ASR confidence.</p>"
            "<p><code>am_score</code> là điểm script lưu cùng mỗi giả thuyết. Dataset card không định nghĩa nó, và theo script có thể kết hợp điểm beam search với <code>avg_logprob</code> của giả thuyết lấy mẫu thêm. "
            "Vì vậy không diễn giải là confidence hay xác suất, không so sánh giữa các vị trí và không đổi sang softmax.</p>"
            f'<div class="duo"><table class="mini"><tr><th>rank</th><th>am_score (raw)</th></tr>{scores}</table>'
            f'<table class="mini"><tr><th>cặp</th><th>‖Δ‖ mức từ</th><th>‖Δ‖ mức câu</th></tr>{norms}</table></div>'
            "<p class='legend'>Bộ phát hành tạo N-best bằng Whisper large-v2, beam 50 (Hu và cộng sự, ICLR 2024, Phụ lục A.1). "
            "Lượt chạy của nhóm: Llama-2-7B + <code>lf_adapter</code>, sinh từng token với <code>top_k=1</code> (greedy), temperature 0,2 theo mã gốc, "
            "khác với beam search của Whisper khi tạo N-best.</p>"
        )


def tab_content(tab, samples, bundle, renderer):
    name, question = TABS[tab]
    with gr.Tab(f"{tab} · {name}"):
        gr.HTML(
            f'<div class="tab-head"><h2>{escape(name)}</h2><p>{escape(question)}</p></div>'
        )
        if not samples:
            gr.Markdown(
                "**Chưa có tình huống trong gói demo.** Chạy `pixi run demo-prepare` với cache thực nghiệm để bổ sung."
            )
            return
        choices = {sample["id"]: sample for sample in samples}
        with gr.Row():
            selector = gr.Radio(
                [(s["label"], s["id"]) for s in samples],
                value=samples[0]["id"],
                label="Tình huống",
                interactive=len(samples) > 1,
                scale=3,
            )
            inputs = [selector]
            if tab == "A":

                def options(sample):
                    return [(c["label"], c["key"]) for c in sample["conditions"]]

                first = samples[0]
                cond = gr.Radio(
                    options(first),
                    value=first["conditions"][0]["key"],
                    label="Loại nhiễu (cùng câu nói)",
                    visible=len(first["conditions"]) > 1,
                    scale=2,
                )

                def switch(sid):
                    sample = choices[sid]
                    return gr.update(
                        choices=options(sample),
                        value=sample["conditions"][0]["key"],
                        visible=len(sample["conditions"]) > 1,
                    )

                selector.change(
                    switch, selector, cond, queue=False, api_visibility="private"
                )
                inputs.append(cond)

        @gr.render(inputs=inputs, queue=False, show_progress="hidden")
        def display(sid, cond=None):
            if sid is None:
                gr.Markdown("Chọn một tình huống để xem kết quả.")
                return
            sample = choices[sid]
            folder = (bundle / sample["folder"]).resolve()
            if not folder.is_relative_to(bundle):
                gr.Markdown("Đường dẫn tình huống nằm ngoài gói demo.")
                return
            meta = f"<span>{escape(sample['dataset'])}</span>"
            if sample.get("backend"):
                meta += f"<span>ASR {escape(sample['backend'])}</span>"
            meta += f"<span>ID <code>{escape(sid)}</code></span>"
            gr.HTML(f'<div class="sample-meta">{meta}</div>')
            renderer(sample, folder, cond) if tab == "A" else renderer(sample, folder)
            with gr.Accordion("Mô hình và điều kiện", open=False):
                detail = f"**Mô hình:** {sample['model']}"
                if sample.get("condition"):
                    detail += f"\n\n**Điều kiện:** {sample['condition']}"
                gr.Markdown(detail)


def build(bundle):
    manifest = bundle / "manifest.json"
    samples = (
        json.loads(manifest.read_text(encoding="utf-8")) if manifest.is_file() else {}
    )
    renderers = (enhancement, cleanmel, pixit, ssa, mega, robustger)
    with gr.Blocks(title="Noise-Robust ASR · MTH076", analytics_enabled=False) as demo:
        gr.HTML(
            '<div class="topbar"><b>Noise-Robust ASR · MTH076 Nhóm 6</b>'
            "<span>Phát lại kết quả suy luận · chạy ngoại tuyến, đổi tình huống không chạy lại mô hình</span></div>"
        )
        if not samples:
            gr.Markdown(
                "**Chưa tìm thấy gói demo.** Chuẩn bị sample theo hướng dẫn trong `demo/README.md`."
            )
        with gr.Tabs():
            for tab, renderer in zip(TABS, renderers, strict=True):
                if tab in HIDDEN:
                    continue
                tab_content(tab, samples.get(tab, []), bundle, renderer)
    return demo


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bundle",
        type=Path,
        default=BUNDLE,
        help="Directory with prepared manifest.json and playback assets",
    )
    parser.add_argument("--port", type=int, default=7860)
    parser.add_argument(
        "--with-mega", action="store_true", help="Hiện tab phụ lục Mega-ASR"
    )
    options = parser.parse_args()
    if options.with_mega:
        HIDDEN.clear()
    bundle = options.bundle.resolve()
    theme = gr.themes.Default(
        primary_hue="teal",
        neutral_hue="slate",
        font=["system-ui", "sans-serif"],
        font_mono=["monospace"],
    )
    build(bundle).launch(
        server_name="127.0.0.1",
        server_port=options.port,
        share=False,
        ssr_mode=False,
        footer_links=[],
        allowed_paths=[str(bundle)],
        theme=theme,
        css_paths=[Path(__file__).with_name("style.css")],
    )


if __name__ == "__main__":
    main()
