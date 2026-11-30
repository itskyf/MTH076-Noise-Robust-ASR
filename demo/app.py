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
    cleanmel_diagram,
    flow_chips,
    legend_errors,
    oa_diagram,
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
        gr.Markdown(f"**{label}** · Thiếu tệp âm thanh trong bundle.")


def score(output):
    if output["edits"] is None or not output["words"]:
        return ""
    return f"{output['edits']}/{output['words']} lỗi · WER {output['edits'] / output['words']:.1%}"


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
            details.append(f"Confidence {output['confidence']:.3f}")
        if output["weight"] is not None:
            details.append(f"w = {output['weight']:.3f}")
    marked = (
        highlight(reference_norm, output["norm"])
        if reference_norm and output["norm"] is not None
        else None
    )
    return text_card(
        output["label"], output["text"], "  ·  ".join(filter(None, details)), marked
    )


def pct(weight):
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
                "title": "Fixed OA 50/50",
                "sub": "w cố định = 0,5 (đối chứng)",
                "kind": "proc",
                "audio": audio_el(folder, main_fixed["audio"], "Fixed OA 50/50"),
                "output": main_fixed,
            }
        )
    rows.append(
        {
            "title": "Conf-OA",
            "sub": f"w = {w:.3f} theo confidence",
            "kind": "proc hero",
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
        known = {pct(f["weight"]): f for f in fixed}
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
            gr.Markdown("Thiếu hình phổ trong bundle.")
    with gr.Accordion("Chi tiết bản chép và confidence", open=False):
        clean = sample.get("clean")
        lines = [
            f"<li><b>Tham chiếu sạch → ASR</b> · lỗi / token và tỷ lệ lỗi token: {escape(score_text(clean))} · confidence {clean['confidence']:.3f}</li>"
            if clean
            else "",
            f"<li><b>Confidence trên tín hiệu kết hợp</b> (không dùng để tính w): Conf-OA {conf['confidence']:.3f}"
            + (
                f" · Fixed OA 50/50 {main_fixed['confidence']:.3f}"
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
            f"Khoảng cách Mel tới log-Mel sạch (L1, bỏ trung bình theo bin): raw {d['raw']:.2f} → direct {d['mel']:.2f} → Vocos {d['voc']:.2f}. "
            f"Lỗi trên {n} từ: raw {r}, direct Mel {m}, Vocos {v}."
        )
    ]
    detail = []
    if d["mel"] < d["raw"]:
        gain = (d["raw"] - d["mel"]) / d["raw"]
        detail.append(
            f"CleanMel đưa Mel gần sạch hơn raw (giảm {gain:.0%} khoảng cách)"
        )
    else:
        detail.append("CleanMel không đưa Mel gần sạch hơn raw")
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
        return f'<span class="miss">Thiếu hình {escape(alt)} trong bundle</span>'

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
            f'<div class="vbox{" hero" if key == "mel" else ""}"><div class="vhead"><h3>{title}</h3>'
            f'<span class="big">{o["edits"] / o["words"]:.1%}</span></div>'
            f'<div class="sub">{sub} · {o["edits"]}/{o["words"]} lỗi · WER càng thấp càng tốt</div>'
            f"{img(key, 'Log-Mel ' + title)}"
            f'<div class="sub">Khoảng cách Mel tới sạch: <b>{d[key]:.2f}</b></div>'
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


VARIANT_COLORS = (
    ("#475569", "#2563eb", "#0369a1", "#334155", "#64748b"),
    ("#0f766e", "#7c3aed", "#0d9488", "#6d28d9", "#115e59"),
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


def variant_box(sample, folder, index, axis_end):
    v = sample["variants"][index]
    refs = len(sample["references"])
    mech = sample["mechanism"]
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
    streams = v["streams"]
    flow = flow_chips(
        [
            (f"{mech['n_active_local']} slot cục bộ", False),
            (
                f"{v['n_clusters']} cụm (có {refs} nguồn thật)",
                v["n_clusters"] != refs,
            ),
            (
                f"{len(streams)} luồng"
                + (f" · {v['n_dummy']} dummy" if v["n_dummy"] else ""),
                False,
            ),
        ]
    )
    rows = []
    for i, stream in enumerate(streams):
        text = (
            '<span class="none">im lặng / dummy toàn số 0 — không có bản chép</span>'
            if stream["silent"]
            else escape(stream["text"]) or '<span class="none">∅ (bản chép rỗng)</span>'
        )
        player = audio_el(folder, stream["audio"], f"{v['label']} luồng {i}")
        if i >= 2:
            player = f"<details><summary>nghe</summary>{player}</details>"
        rows.append(
            f'<div class="stream"><b>Luồng {i}</b><div>{player}</div><div>{text}</div></div>'
        )
    extra = (
        f'<p class="legend">Có {len(streams)} luồng đầu ra và {refs} nguồn tham chiếu.</p>'
        if len(streams) > refs
        else ""
    )
    return (
        f'<div class="vbox{" hero" if index else ""}">'
        f'<div class="vhead"><h3>{escape(v["label"])}</h3><span class="big" title="cpWER">{v["cpwer"]:.1%}</span></div>'
        f'<div class="sub"><b>cpWER</b> {v["errors"]}/{v["words"]} lỗi · càng thấp càng tốt · DER {v["der"]:.2%}</div>'
        f"{flow}"
        f"{timeline_svg(tracks, axis_end, sample['duration'], width=620, label_w=110)}"
        f"<div>{''.join(rows)}</div>{extra}</div>"
    )


def observe_c(sample):
    v0, v9 = sample["variants"]
    refs, mech = len(sample["references"]), sample["mechanism"]
    lines = [
        (
            f"PixIT gốc: {v0['n_clusters']} cụm cho {refs} nguồn tham chiếu → cpWER {v0['cpwer']:.1%} ({v0['errors']}/{v0['words']}). "
            f"PixIT điều chỉnh: {v9['n_clusters']} cụm → cpWER {v9['cpwer']:.1%} ({v9['errors']}/{v9['words']})."
        )
    ]
    detail = []
    if v0["n_clusters"] < refs:
        detail.append(
            f"PixIT gốc gom {refs} nguồn vào {v0['n_clusters']} cụm (bộ lọc giữ {mech['n_emb_pass_filter']}/{mech['n_active_local']} embedding)"
        )
    if v9["n_clusters"] > refs:
        detail.append(
            f"PixIT điều chỉnh tách thành {v9['n_clusters']} cụm trong khi tham chiếu có {refs} nguồn (over-clustering)"
        )
    if v9["cpwer"] > v0["cpwer"]:
        detail.append("PixIT điều chỉnh không tốt hơn PixIT gốc ở ca này")
    elif v9["cpwer"] < v0["cpwer"]:
        detail.append("PixIT điều chỉnh giảm cpWER ở ca này")
    if detail:
        lines.append("; ".join(detail) + ".")
    lines.append(
        "DER đo hoạt động và nhãn theo thời gian, còn cpWER đo nội dung từng luồng sau khi ghép luồng với nguồn theo hoán vị tốt nhất (tính cả luồng thừa hoặc thiếu), nên "
        "DER thấp không đảm bảo nội dung được gán đúng. Hai ca này được chọn sau khi xem kết quả, và PixIT điều chỉnh không phải lúc nào cũng tốt hơn."
    )
    return "".join(f"<p>{escape(x)}</p>" for x in lines)


def pixit_why(sample):
    m = sample["mechanism"]
    mix, sep = (
        m["emb_mix"]["cos_two_refs_same_chunk"],
        m["emb_sep"]["cos_two_refs_same_chunk"],
    )
    cos = "".join(
        f'<div class="cosbar"><span>{name}</span><span class="bar"><i class="{kind}" style="width:{max(value, 0) * 100:.1f}%"></i></span><b>{value:.3f}</b></div>'
        for name, value, kind in (
            ("Embedding từ mixture crop", mix, "raw"),
            ("Embedding từ tín hiệu đã tách", sep, "proc"),
        )
    )
    abl = m["ablation_clusters"]
    tick = lambda on: "✓" if on else "—"
    table_rows = "".join(
        f"<tr><td>{name}</td><td>{tick(f)}</td><td>{tick(e)}</td><td>{abl[key]}</td></tr>"
        for name, key, f, e in (
            ("PixIT gốc", "V0_auto", 0, 0),
            ("Chỉ đổi bộ lọc", "V8_filt_mix", 1, 0),
            ("Chỉ đổi nguồn embedding", "V3_sepemb", 0, 1),
            ("PixIT điều chỉnh", "V9_filt_sep", 1, 1),
        )
    )
    slots = "".join(
        f"<tr><td>{c['chunk']}</td><td>{s['slot']}</td>"
        + (
            f"<td>hoạt động</td><td>{' / '.join(f'{x:+.1f}' for x in s['sisdr'])}</td><td>nguồn {s['oracle_ref'] + 1}</td><td>cụm {s['v0_cluster']}</td>"
            if s["active"]
            else "<td>không hoạt động</td><td></td><td></td><td></td>"
        )
        + "</tr>"
        for c in m["chunks"]
        for s in c["slots"]
    )
    return f"""
<p><b>① Lọc embedding.</b> PixIT gốc {"chỉ " if m["n_emb_pass_filter"] < m["n_active_local"] else ""}giữ <b>{m["n_emb_pass_filter"]}/{m["n_active_local"]}</b> embedding cục bộ đang hoạt động qua bộ lọc
(tỉ lệ frame có ≥2 người nói đồng thời: {m["overlap_frame_frac"]:.0%}). PixIT điều chỉnh tính cả frame có chồng lấn khi lọc để giữ đủ embedding cho clustering.</p>
<p><b>② Nguồn embedding.</b> PixIT điều chỉnh lấy embedding từ tín hiệu đã tách thay vì mixture crop. Cosine giữa hai nguồn trong cùng chunk
(càng thấp thì hai nguồn càng ít giống nhau, dễ phân biệt hơn; đây không phải quy luật khiến clustering luôn tốt hơn):</p>{cos}
<p><b>Mỗi lần chỉ đổi một yếu tố</b> (cùng mixture; bảng chỉ báo số cụm):</p>
<table class="mini"><tr><th>Biến thể</th><th>① lọc có chồng lấn</th><th>② embedding từ tín hiệu tách</th><th>Số cụm</th></tr>{table_rows}</table>
<details><summary>Slot cục bộ → cụm toàn cục của PixIT gốc (lượt chạy thật) và SI-SDR so với nguồn oracle</summary>
<table class="mini"><tr><th>chunk</th><th>slot</th><th>trạng thái</th><th>SI-SDR vs nguồn 1 / 2 (dB)</th><th>khớp oracle</th><th>cụm PixIT gốc</th></tr>{slots}</table>
<p class="legend">SI-SDR chỉ dùng để chẩn đoán so với oracle, không phải đầu vào của hai cấu hình PixIT.</p></details>"""


def pixit(sample, folder):
    gr.HTML(sources_html(sample, folder))
    gr.HTML(pixit_diagram())
    ends = [end for v in sample["variants"] for _, end, _ in v["turns"]]
    axis_end = max([sample["duration"], *ends])
    gr.HTML(
        '<div class="duo">'
        + "".join(variant_box(sample, folder, i, axis_end) for i in range(2))
        + "</div>"
        '<p class="legend">Timeline vẽ hoạt động theo nhãn của model, đúng timestamp đã lưu và cùng trục thời gian. Màu chỉ phân biệt nhãn trong từng hệ thống '
        "và không có nghĩa là nhãn hay luồng của PixIT gốc và PixIT điều chỉnh là cùng một người hoặc cùng một nguồn LibriSpeech.</p>"
    )
    gr.HTML(f'<div class="obs">{observe_c(sample)}</div>')
    with gr.Accordion("Vì sao PixIT điều chỉnh thay đổi kết quả?", open=False):
        gr.HTML(pixit_why(sample))


def ssa(sample, folder):
    gr.HTML(sources_html(sample, folder, with_audio=False))
    gr.HTML(ssa_diagram())
    duration = sample["duration"]
    segments = sorted(sample["segments"], key=lambda seg: seg["start_time"])
    activity_speakers = {lab for _, _, lab in sample["turns"]}
    transcript_speakers = {seg["speaker"] for seg in segments}
    speakers = sorted(activity_speakers | transcript_speakers)
    color = {sp: f"var(--spk{i % 3})" for i, sp in enumerate(speakers)}
    number = {id(seg): i for i, seg in enumerate(segments, 1)}
    tracks = []
    for sp in speakers:
        mine = [seg for seg in segments if seg["speaker"] == sp]
        tracks.append(
            {
                "label": f"{sp} · hoạt động",
                "intervals": [(a, b) for a, b, lab in sample["turns"] if lab == sp],
                "color": color[sp],
                "faint": True,
            }
        )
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
        + '<p class="legend">Hàng mờ là hoạt động Sortformer ước lượng (RTTM); hàng đậm có đánh số là các segment ASR của Parakeet (SegLST). '
        "Start/end giữ nguyên như model xuất, không cắt hay sửa. Nhãn speaker do model ước lượng, không gắn với ID LibriSpeech hay luồng của PixIT.</p>"
    )
    rows = "".join(
        f'<div class="seg" style="border-left-color:{color[seg["speaker"]]}"><b>{number[id(seg)]}</b>'
        f'<span class="sub">{escape(seg["speaker"])} · {seg["start_time"]:.2f}–{seg["end_time"]:.2f} s</span>'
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
        lines.append(
            f"{names} chỉ xuất hiện trong kết quả phát hiện hoạt động. Nhãn do mô hình ước lượng."
        )
    if over:
        lines.append(
            f"{len(over)} segment kết thúc sau mốc cuối audio ({duration:g} s); timestamp được giữ nguyên như model xuất."
        )
    lines.append(
        "PixIT và SSA dùng cùng hỗn hợp nhưng khác bộ gán hoạt động và bộ nhận dạng."
    )
    gr.HTML(
        '<div class="obs">' + "".join(f"<p>{escape(x)}</p>" for x in lines) + "</div>"
    )
    with gr.Accordion("Định dạng đầu ra và lưu ý", open=False):
        gr.HTML(
            "<ul class='detail'><li><b>RTTM</b> = hoạt động speaker do Sortformer ước lượng — không phải audio.</li>"
            "<li><b>SegLST</b> = output nhận dạng của Parakeet có speaker, start/end và words — không có audio riêng cho từng speaker nên chỉ cần một player phát mixture.</li>"
            "<li>SSA điều kiện hóa nhận dạng theo hoạt động người nói và giữ nguyên tham số khi suy luận. Dùng cùng mixture và cùng thời lượng với PixIT.</li>"
            "<li>Giao diện hiển thị nhãn hoạt động, thời điểm và bản chép đã lưu.</li></ul>"
        )


def mega(sample, folder):
    with gr.Row():
        with gr.Column(min_width=260, scale=2):
            gr.Markdown("### Đầu vào và quyết định router")
            audio(folder, sample["audio"], "Waveform đầu vào")
            gr.HTML(
                text_card(
                    "p(degraded) của classifier",
                    f"{sample['score']:.4f} · Chọn {sample['route']}",
                    "Ngưỡng chọn LoRA 0,5 · điểm không dự báo lợi ích của LoRA",
                )
            )
            gr.HTML(text_card("Bản chép tham chiếu", sample["reference"]))
        with gr.Column(min_width=300, scale=3):
            gr.Markdown("### Kết quả nhận dạng")
            for output in sample["outputs"]:
                gr.HTML(scored_card(output))


def nbest_rows(sample):
    """Năm giả thuyết theo thứ tự gốc: top-1 tô lỗi so với ground truth; rank 2–5 tô từ khác top-1."""
    top = sample["nbest"][0]["norm"]
    seen, rows = {}, []
    for rank, hyp in enumerate(sample["nbest"], 1):
        first = seen.setdefault(hyp["norm"], rank)
        if rank == 1:
            body = escape(hyp["norm"])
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
        dup = (
            f'<span class="tagc">trùng rank {first}</span>'
            if first != rank
            else '<span class="tagc">top-1 · baseline</span>'
            if rank == 1
            else ""
        )
        rows.append(
            f'<div class="nb-row{" top" if rank == 1 else ""}"><b>{rank}</b><span>{body}</span>{dup}</div>'
        )
    return "".join(rows)


def observe_f(sample):
    top, fixed = sample["outputs"]
    a, b = top["edits"], fixed["edits"]
    if b < a:
        first = (
            f"RobustGER giảm số lỗi từ {a} xuống {b} trên {top['words']} từ ở ca này."
        )
    elif b > a:
        first = (
            f"RobustGER làm phát sinh thêm lỗi (từ {a} lên {b} trên {top['words']} từ): "
            "hiệu chỉnh bằng language model không đảm bảo bản chép trung thực hơn với lời nói gốc."
        )
    else:
        first = f"Số lỗi không đổi ({a} trên {top['words']} từ)."
    ranks = [i for i, h in enumerate(sample["nbest"], 1) if h["norm"] == fixed["norm"]]
    second = (
        "Bản chép mới trùng giả thuyết rank "
        + ", ".join(map(str, ranks))
        + " (RobustGER sinh văn bản, không bỏ phiếu)."
        if ranks
        else "Bản chép mới không có trong N-best: RobustGER sinh văn bản mới thay vì chọn một trong năm câu."
    )
    return "".join(
        f"<p>{escape(x)}</p>"
        for x in (
            first,
            second,
            "Hai ca này được chọn sau khi xem kết quả (một tốt, một xấu), nên không suy rộng hiệu quả ra toàn bộ dataset.",
        )
    )


def robustger(sample, _folder):
    reference = sample["reference_norm"]
    top, fixed = sample["outputs"]
    gr.HTML(
        f'<div class="setup"><div><b>Ground truth</b><div>{escape(sample["reference"])}</div></div>'
        '<div class="src"><small class="sub">Ca này minh họa cách xử lý bản chép, lấy từ dữ liệu Robust-HyPoradise đã phát hành. '
        "Bundle không có âm thanh đúng ID của ca này.</small></div></div>"
    )
    gr.HTML(
        '<div class="nb"><div><div class="nbh">Whisper N-best (thứ tự gốc của một lần giải mã)</div>'
        f"{nbest_rows(sample)}</div>"
        '<div class="nbm"><span class="arrow">→</span><div class="vbox hero"><b>RobustGER</b>'
        '<small class="sub">Llama-2-7B + adapter · sinh văn bản mới, không bỏ phiếu hay chọn một câu</small>'
        '<small class="sub">+ thông tin sai khác embedding SBERT giữa các giả thuyết</small></div><span class="arrow">→</span></div>'
        f'<div><div class="nbh">Đầu ra</div><div class="nb-row top"><b>★</b><span>Bản chép mới do RobustGER sinh ra (so sánh với top-1 ở dưới)</span></div></div></div>'
        '<p class="legend"><mark class="diff">từ</mark> khác top-1 (rank 2–5; lỗi so với ground truth tô ở kết quả bên dưới) · năm giả thuyết là năm vị trí N-best của Whisper, không phải năm model hay năm lần enhancement.</p>'
    )
    scale = max(o["edits"] / o["words"] for o in (top, fixed)) or 1
    boxes = "".join(
        f'<div class="vbox{" hero" if i else ""}"><div class="vhead"><h3>{title}</h3><span class="big">{o["edits"]} lỗi</span></div>'
        f'<div class="sub">{o["edits"]}/{o["words"]} từ · WER {o["edits"] / o["words"]:.1%} · càng thấp càng tốt</div>'
        f'<div class="t"><p>{transcript(o, reference)}</p></div>{wer_bar(o, scale, "proc" if i else "raw")}</div>'
        for i, (title, o) in enumerate((("Whisper top-1", top), ("RobustGER", fixed)))
    )
    gr.HTML(f'<div class="duo">{boxes}</div>' + legend_errors())
    gr.HTML(f'<div class="obs">{observe_f(sample)}</div>')
    with gr.Accordion("Chi tiết embedding và score", open=False):
        pairs = [f"{i + 1}–{j + 1}" for i, j in sample["emb_pairs"]]
        norms = "".join(
            f"<tr><td>{p}</td><td>{x:.2f}</td><td>{y:.2f}</td></tr>"
            for p, x, y in zip(pairs, *sample["emb_norms"], strict=True)
        )
        scores = "".join(
            f"<tr><td>{i}</td><td>{h['am_score']:.3f}</td></tr>"
            for i, h in enumerate(sample["nbest"], 1)
        )
        gr.HTML(
            f"<p><b>Input 1</b> · prompt N-best (<code>input_ids_no_response</code>): {sample['prompt_tokens']} token cho sample này. "
            f"<b>Input 2</b> · <code>emb_diff</code> {sample['emb_shape'][0]}×{sample['emb_shape'][1]}: sai khác embedding SBERT lưu sẵn trong bộ phát hành.</p>"
            "<p><code>am_score</code> là điểm raw lưu sẵn trong Robust-HyPoradise; dataset card không định nghĩa nên không diễn giải là confidence hay xác suất, "
            "không đổi sang softmax, và nhóm không tạo lại score này.</p>"
            f'<div class="duo"><table class="mini"><tr><th>rank</th><th>am_score (raw)</th></tr>{scores}</table>'
            f'<table class="mini"><tr><th>cặp</th><th>‖Δ‖ khối 1</th><th>‖Δ‖ khối 2</th></tr>{norms}</table></div>'
            "<p class='legend'>20 hàng = 2 khối × 10 cặp (i&lt;j); hàng bằng 0 đúng ở các cặp văn bản trùng (đã kiểm). "
            "Ý nghĩa hai khối và dấu của hiệu chưa được xác minh từ artifact nên không đặt tên. ‖Δ‖ là độ lớn sai khác embedding, không phải ASR confidence.</p>"
            "<p class='legend'>Lượt chạy của nhóm: Llama-2-7B + <code>lf_adapter</code>, sinh từng token với <code>top_k=1</code> (greedy, temperature 0,2) "
            "trên input đã phát hành; N-best không được tạo lại bằng Whisper.</p>"
        )


def tab_content(tab, samples, bundle, renderer):
    name, question = TABS[tab]
    with gr.Tab(f"{tab} · {name}"):
        gr.HTML(
            f'<div class="tab-head"><h2>{escape(name)}</h2><p>{escape(question)}</p></div>'
        )
        if not samples:
            gr.Markdown(
                "**Chưa có tình huống trong bundle.** Chạy `pixi run demo-prepare` với cache thực nghiệm để bổ sung."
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
                gr.Markdown("Đường dẫn tình huống nằm ngoài bundle.")
                return
            meta = f"<span>{escape(sample['dataset'])}</span>"
            if sample.get("backend"):
                meta += f"<span>ASR {escape(sample['backend'])}</span>"
            meta += f"<span>ID <code>{escape(sid)}</code></span>"
            gr.HTML(f'<div class="sample-meta">{meta}</div>')
            renderer(sample, folder, cond) if tab == "A" else renderer(sample, folder)
            with gr.Accordion("Cấu hình và nguồn kết quả", open=False):
                detail = f"**Mô hình:** {sample['model']}\n\n"
                if sample.get("condition"):
                    detail += f"**Điều kiện:** {sample['condition']}\n\n"
                gr.Markdown(detail + f"**Nguồn:** `{sample['source']}`")


def build(bundle):
    manifest = bundle / "manifest.json"
    samples = (
        json.loads(manifest.read_text(encoding="utf-8")) if manifest.is_file() else {}
    )
    renderers = (enhancement, cleanmel, pixit, ssa, mega, robustger)
    with gr.Blocks(title="Noise-Robust ASR · MTH076", analytics_enabled=False) as demo:
        gr.HTML(
            '<div class="topbar"><b>Noise-Robust ASR · MTH076 Nhóm 6</b>'
            "<span>Kết quả suy luận đã lưu · chạy ngoại tuyến (đổi tình huống không chạy lại mô hình)</span></div>"
        )
        if not samples:
            gr.Markdown(
                "**Chưa tìm thấy bundle.** Chuẩn bị sample theo hướng dẫn trong `demo/README.md`."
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
