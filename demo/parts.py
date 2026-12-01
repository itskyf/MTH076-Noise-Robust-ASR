"""Thành phần HTML/SVG dùng chung: audio, bảng so sánh, thanh WER, sơ đồ cơ chế."""

from html import escape
from pathlib import Path

from words import highlight

FILE_ROUTE = "/gradio_api/file="
PIXIT_LABELS = ("PixIT — cấu hình mặc định", "PixIT — điều chỉnh gom cụm")


def num(x: float, digits: int = 1) -> str:
    """Số hiển thị theo quy ước báo cáo (dấu phẩy thập phân). Không dùng cho style hay tọa độ SVG."""
    return f"{x:.{digits}f}".replace(".", ",")


def pct(x: float, digits: int = 1) -> str:
    return f"{x * 100:.{digits}f}%".replace(".", ",")


def asset(folder: Path, name: str | None) -> str | None:
    if name:
        path = (folder / name).resolve()
        if path.is_relative_to(folder) and path.is_file():
            return str(path)
    return None


def audio_el(folder: Path, name: str | None, label: str) -> str:
    path = asset(folder, name)
    if not path:
        return '<span class="miss">Thiếu tệp âm thanh trong gói demo</span>'
    return f'<audio controls preload="metadata" src="{FILE_ROUTE}{escape(path)}" aria-label="{escape(label)}"></audio>'


def score_text(output: dict) -> str:
    if output["edits"] is None or not output["words"]:
        return ""
    return f"{output['edits']}/{output['words']} · {pct(output['edits'] / output['words'])}"


def transcript(output: dict, reference_norm: str | None) -> str:
    """Một transcript chính: bản đã chuẩn hóa có tô lỗi so với reference; nếu không có norm thì chữ gốc."""
    if reference_norm and output.get("norm") is not None:
        return highlight(reference_norm, output["norm"]) or "∅"
    return escape(output["text"]) if output["text"] else "∅"


def wer_bar(output: dict, scale: float, kind: str = "proc") -> str:
    if output["edits"] is None or not output["words"]:
        return ""
    width = output["edits"] / output["words"] / scale * 100 if scale else 0
    return f'<span class="bar"><i class="{kind}" style="width:{width:.1f}%"></i></span>'


def table(
    rows: list[dict],
    reference_norm: str | None,
    *,
    metric: str = "WER (%)",
) -> str:
    """Mỗi dòng: title, val (giá trị động, nổi bật), sub (mô tả), kind (raw|proc|ref), audio (html), output (dict) hoặc text (html)."""
    scored = [r["output"] for r in rows if r.get("output") and r["output"]["words"]]
    scale = max((o["edits"] / o["words"] for o in scored), default=0) or 1
    head = ("Phương pháp", "Nghe", "Bản chép", f"Lỗi / token · {metric}")
    cells = "".join(f'<div class="h">{escape(h)}</div>' for h in head)
    for r in rows:
        output = r.get("output")
        body = r.get("text") if output is None else transcript(output, reference_norm)
        score = ""
        if output and output["words"]:
            score = f'<b class="val">{score_text(output)}</b>{wer_bar(output, scale, r["kind"])}'
        pill = {"proc": " wpill", "fixed": " wpill fixed"}.get(r.get("pill"), "")
        val = f'<span class="val{pill}">{escape(r["val"])}</span>' if r.get("val") else ""
        sub = f"<small>{escape(r['sub'])}</small>" if r.get("sub") else ""
        extra = f'<small class="note">{r["note"]}</small>' if r.get("note") else ""
        cells += (
            f'<div class="r {r["kind"]}"><div class="m"><b>{escape(r["title"])}</b>{val}{sub}</div>'
            f'<div class="a">{r.get("audio", "")}</div>'
            f'<div class="t"><p>{body}</p>{extra}</div><div class="s">{score}</div></div>'
        )
    return f'<div class="cmp">{cells}</div>'


def legend_errors(
    basis: str = "đơn vị chấm là token đã chuẩn hóa, tách theo khoảng trắng",
) -> str:
    return (
        '<p class="legend"><mark class="word-error">từ</mark> thay/chèn so với tham chiếu · '
        f'<del class="word-error">từ</del> bị bỏ · {basis}</p>'
    )


def weight_bar(w: float) -> str:
    a, b = w * 100, (1 - w) * 100
    label = f"Trọng số của hai waveform: gốc {num(a)}%, tăng cường {num(b)}%"
    return (
        f'<p class="wcap">Conf-OA kết hợp hai waveform với <span class="val wpill">w = {num(w, 3)}</span> vừa tính ở sơ đồ:</p>'
        f'<div class="wbar" role="img" aria-label="{label}">'
        f'<span class="raw" style="flex:{a:.1f}"></span><span class="enh" style="flex:{b:.1f}"></span></div>'
        '<div class="wleg">'
        f'<span><i class="sw raw"></i>Tín hiệu gốc y <b class="val">{num(a)}%</b></span>'
        f'<span><i class="sw enh"></i>Tín hiệu tăng cường x̂ <b class="val">{num(b)}%</b></span></div>'
        '<p class="legend">Thanh cho thấy hệ số nhân biên độ của từng waveform, không phải tỷ lệ năng lượng.</p>'
    )


def oa_diagram(c_raw: float, c_enh: float, w: float) -> str:
    """Sơ đồ phân nhánh/hợp nhất của Conf-OA. Nét liền = waveform, nét đứt = confidence/hệ số."""
    return f"""<div class="dg oa"><svg viewBox="0 0 1000 255" role="img" aria-label="Sơ đồ Conf-OA">
<defs>
<marker id="ar" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" class="mk"/></marker>
</defs>
<g class="wave" fill="none">
<path d="M110,110 H130 V35 H150" marker-end="url(#ar)"/>
<path d="M300,35 H360" marker-end="url(#ar)"/>
<path d="M110,110 H130 V185 H360" marker-end="url(#ar)"/>
<path d="M330,35 V7 H900 V75" marker-end="url(#ar)"/>
<path d="M60,135 V245 H790 V135 H810" marker-end="url(#ar)"/>
<path d="M900,145 V165" marker-end="url(#ar)"/>
</g>
<g class="conf" fill="none">
<path d="M430,35 H455"/><path d="M430,185 H455"/>
<path d="M585,35 H600 L620,95" marker-end="url(#ar)"/>
<path d="M585,185 H600 L620,125" marker-end="url(#ar)"/>
<path d="M770,110 H810" marker-end="url(#ar)"/>
</g>
<g class="node">
<rect x="0" y="85" width="110" height="50" rx="8"/>
<rect x="150" y="10" width="150" height="50" rx="8" class="hot"/>
<rect x="360" y="10" width="70" height="50" rx="8"/>
<rect x="360" y="160" width="70" height="50" rx="8"/>
<rect x="620" y="75" width="150" height="70" rx="8"/>
<rect x="810" y="75" width="180" height="70" rx="8" class="hot"/>
<rect x="810" y="165" width="180" height="50" rx="8"/>
</g>
<g class="pill"><rect x="455" y="20" width="130" height="30" rx="15"/><rect x="455" y="170" width="130" height="30" rx="15"/></g>
<g class="lbl" text-anchor="middle">
<text x="55" y="106">Tiếng nói</text><text x="55" y="124">có nhiễu y</text>
<text x="225" y="31">Speech</text><text x="225" y="49">Enhancement</text>
<text x="395" y="41">ASR</text><text x="395" y="191">ASR</text>
<text x="520" y="40" class="val">c(x̂) = {num(c_enh, 3)}</text><text x="520" y="190" class="val">c(y) = {num(c_raw, 3)}</text>
<text x="695" y="94">tính w</text><rect x="633" y="100" width="124" height="26" rx="13" class="wpill"/><text x="695" y="119" class="val key">w = {num(w, 3)}</text><text x="695" y="140" class="sm">c(y)/(c(y)+c(x̂)+ε)</text>
<text x="900" y="101">OA</text><text x="900" y="122" class="num">z = w·y + (1−w)·x̂</text>
<text x="900" y="195">ASR trên z</text>
</g>
<g class="sm" text-anchor="middle">
<text x="336" y="26" text-anchor="start">x̂</text>
<text x="138" y="75" class="tag" text-anchor="start">y</text>
<text x="450" y="238" class="val">× {num(w, 3)}</text>
<text x="780" y="20" class="val">× {num(1 - w, 3)}</text>
</g></svg>
<p class="legend"><span class="ln"></span> waveform · <span class="ln dash"></span> confidence / trọng số · ε = 10⁻⁸ · Điểm và trọng số lấy từ ca đang chọn. OA cố định dùng trọng số chọn trước và chỉ một lượt ASR.</p></div>"""


def nice_step(span: float) -> float:
    for step in (0.5, 1, 2, 5, 10, 20, 30):
        if span / step <= 10:
            return step
    return 60


def timeline_svg(
    tracks: list[dict],
    axis_end: float,
    duration: float | None = None,
    width: int = 1000,
    label_w: int = 150,
) -> str:
    """Timeline dùng chung một trục thời gian. Mỗi track: label, intervals [(start, end)], color (CSS); tùy chọn: tags (số trong thanh),
    heat (xác suất từng frame, frame_sec) vẽ thành dải đậm nhạt, outline (vẽ intervals dạng khung thay vì tô).

    Dữ liệu vẽ đúng timestamp model xuất; nếu vượt `duration` thì giữ nguyên và đánh dấu vạch kết thúc audio.
    """
    row, top = 30, 22
    plot = width - label_w - 10
    height = top + row * len(tracks) + 34
    x = lambda t: label_w + plot * t / axis_end
    body = []
    step = nice_step(axis_end)
    t = 0.0
    while t <= axis_end + 1e-9:
        body.append(
            f'<line x1="{x(t):.1f}" x2="{x(t):.1f}" y1="{top}" y2="{height - 28}" class="grid"/>'
            f'<text x="{x(t):.1f}" y="{height - 10}" text-anchor="middle" class="sm">{f"{t:g}".replace(".", ",")}</text>'
        )
        t += step
    body.append(
        f'<text x="{label_w - 8}" y="{height - 10}" text-anchor="end" class="sm">thời gian (giây)</text>'
    )
    for i, track in enumerate(tracks):
        y = top + i * row
        body.append(
            f'<text x="{label_w - 8}" y="{y + 19}" text-anchor="end" class="sm lab">{escape(track["label"])}</text>'
        )
        if track.get("heat"):
            probs, fs = track["heat"]
            fw = plot * fs / axis_end + 0.4  # chồng nhẹ để không hở giữa các frame
            body.extend(
                f'<rect x="{x(i * fs):.1f}" y="{y + 4}" width="{fw:.1f}" height="{row - 8}" style="fill:{track["color"]}" opacity="{p:.2f}"/>'
                for i, p in enumerate(probs)
                if p >= 0.02
            )
        for k, (start, end) in enumerate(track["intervals"]):
            w = max(plot * (end - start) / axis_end, 1.2)
            fill = f'fill:none;stroke:{track["color"]};stroke-width:2' if track.get("outline") else f'fill:{track["color"]}'
            body.append(
                f'<rect x="{x(start):.1f}" y="{y + 4}" width="{w:.1f}" height="{row - 8}" rx="3" style="{fill}"'
                f"{' opacity=".55"' if track.get('faint') else ''}/>"
            )
            tag = track.get("tags", {}).get(k)
            if tag and w > 18:
                body.append(
                    f'<text x="{x(start) + w / 2:.1f}" y="{y + 20}" text-anchor="middle" class="tg">{escape(str(tag))}</text>'
                )
    if duration is not None:
        body.append(
            f'<line x1="{x(duration):.1f}" x2="{x(duration):.1f}" y1="{top}" y2="{height - 28}" class="endl"/>'
            f'<text x="{x(duration) + (-4 if x(duration) > width - 110 else 4):.1f}" y="{top - 8}" text-anchor="{"end" if x(duration) > width - 110 else "start"}" class="sm">hết audio {f"{duration:g}".replace(".", ",")}s</text>'
        )
    return f'<div class="dg tl"><svg viewBox="0 0 {width} {height}" role="img" aria-label="Timeline">{"".join(body)}</svg></div>'


def ger_flow() -> str:
    """Luồng RobustGER: tác giả đã chuẩn bị N-best và embedding; nhóm chỉ chạy khâu hiệu chỉnh. Schematic."""
    step = lambda title, sub: f'<span class="stage"><b>{escape(title)}</b><small>{escape(sub)}</small></span>'
    arrow = '<span class="arrow" aria-hidden="true">→</span>'
    return (
        '<div class="ger-flow">'
        '<div class="grp"><div class="gl">Có sẵn trong bộ dữ liệu phát hành</div><div class="gr">'
        + step("Audio có nhiễu", "Babble · 0 dB")
        + arrow
        + step("Whisper large-v2", "beam search, beam 50")
        + arrow
        + step("N-best", "5 giả thuyết")
        + arrow
        + step("Sai khác embedding", "giữa các cặp giả thuyết")
        + '</div></div><span class="arrow" aria-hidden="true">→</span>'
        '<div class="grp hot"><div class="gl">Phần nhóm chạy</div><div class="gr">'
        + step("Llama-2-7B + adapter RobustGER", "sinh lại bản chép từ N-best và sai khác embedding")
        + "</div></div></div>"
    )


def pixit_diagram() -> str:
    boxes = [
        ("Hỗn hợp", "một waveform", False),
        ("Tách + diarization", "từng chunk, 3 slot", False),
        ("Embedding", "mỗi slot đang hoạt động", True),
        ("Lọc embedding", "chọn slot để gom cụm", True),
        ("Gom cụm", "nối slot giữa các chunk", False),
        ("Ghép nguồn", "theo cụm → Whisper", False),
    ]
    out, notes = [], []
    for i, (title, sub, hot) in enumerate(boxes):
        x = i * 170
        out.append(
            f'<rect x="{x}" y="14" width="150" height="62" rx="8" class="{"hot" if hot else ""}"/>'
            f'<text x="{x + 75}" y="40" text-anchor="middle" class="num">{escape(title)}</text>'
            f'<text x="{x + 75}" y="60" text-anchor="middle" class="sm">{escape(sub)}</text>'
        )
        if i:
            out.append(f'<path d="M{x - 18},45 H{x - 2}" marker-end="url(#ar2)"/>')
    notes = [(75 + 170 * 2, "thay đổi ①"), (75 + 170 * 3, "thay đổi ②")]
    tags = "".join(f'<text x="{x}" y="100" text-anchor="middle" class="tag">{t}</text>' for x, t in notes)
    return f"""<div class="dg"><svg viewBox="0 0 1000 112" role="img" aria-label="Pipeline PixIT, thay đổi ① ở khối embedding và ② ở khối lọc">
<defs><marker id="ar2" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" class="mk"/></marker></defs>
<g class="node wave">{"".join(out)}</g>{tags}</svg>
<p class="legend">Sơ đồ minh họa pipeline (schematic), không phải trace của ca đang chọn. Viền teal đánh dấu hai khâu được thay đổi.</p></div>"""


def ssa_diagram() -> str:
    def box(x, y, w, h, title, sub="", cls=""):
        text = f'<text x="{x + w / 2}" y="{y + (18 if sub else h / 2 + 5)}" text-anchor="middle" class="num">{escape(title)}</text>'
        if sub:
            text += f'<text x="{x + w / 2}" y="{y + 37}" text-anchor="middle" class="sm">{escape(sub)}</text>'
        return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" class="{cls}"/>{text}'

    return f"""<div class="dg"><svg viewBox="0 0 1000 330" role="img" aria-label="So sánh PixIT và SSA">
<defs><marker id="ar3" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" class="mk"/></marker></defs>
<g class="wave" fill="none">
<path d="M440,46 L170,86" marker-end="url(#ar3)"/><path d="M560,46 L830,86" marker-end="url(#ar3)"/>
<path d="M170,132 V148" marker-end="url(#ar3)"/><path d="M170,190 V206" marker-end="url(#ar3)"/>
<path d="M500,52 V208 H680" marker-end="url(#ar3)" stroke-width="3"/>
<path d="M830,236 V262" marker-end="url(#ar3)"/>
</g>
<g class="conf" fill="none"><path d="M830,132 V172" marker-end="url(#ar3)"/></g>
<g class="node">
{box(400, 8, 200, 44, "Hỗn hợp", "một waveform")}
{box(20, 88, 300, 44, "PixIT", "tách nguồn + gom cụm")}
{box(20, 150, 300, 40, "Waveform riêng từng người")}
{box(20, 208, 300, 52, "Whisper từng luồng", "transcript theo luồng")}
{box(680, 88, 300, 44, "Sortformer", "xác suất hoạt động từng frame 80 ms", "hot")}
{box(680, 174, 300, 62, "Multitalker Parakeet", "mỗi speaker một lượt giải mã", "hot")}
{box(680, 264, 300, 54, "Transcript theo speaker", "xuất SegLST · không tách waveform")}
</g>
<g class="sm"><text x="515" y="230" text-anchor="start">hỗn hợp gốc đi thẳng,</text><text x="515" y="247" text-anchor="start">không tách waveform</text>
<text x="820" y="150" text-anchor="end" class="tag">activity theo frame</text>
<text x="820" y="167" text-anchor="end">lấy ngưỡng 0,5 ở từng frame</text></g>
</svg>
<p class="legend">Sơ đồ minh họa (schematic) cho thấy mỗi hệ thống tác động vào khâu nào. PixIT tách waveform trước khi nhận dạng; SSA giữ nguyên hỗn hợp và đưa activity của từng speaker vào encoder làm điều kiện. Đây là so sánh ở cấp hệ thống (khác cả diarizer lẫn recognizer), không phải ablation chỉ thay separator.</p></div>"""


def cleanmel_diagram() -> str:
    def box(x, y, w, h, title, sub="", cls=""):
        t = f'<text x="{x + w / 2}" y="{y + (h / 2 - 2 if sub else h / 2 + 5)}" text-anchor="middle" class="num">{escape(title)}</text>'
        if sub:
            t += f'<text x="{x + w / 2}" y="{y + h / 2 + 15}" text-anchor="middle" class="sm">{escape(sub)}</text>'
        return (
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" class="{cls}"/>{t}'
        )

    return f"""<div class="dg"><svg viewBox="0 0 1000 290" role="img" aria-label="Ba đường xử lý của CleanMel">
<defs><marker id="ar4" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" class="mk"/></marker></defs>
<g class="wave" fill="none">
<path d="M130,135 H150 V38 H590" marker-end="url(#ar4)"/>
<path d="M130,135 H160" marker-end="url(#ar4)"/>
<path d="M300,135 H340" marker-end="url(#ar4)"/>
<path d="M790,38 H870" marker-end="url(#ar4)"/>
<path d="M670,230 H710" marker-end="url(#ar4)"/>
<path d="M860,230 H870" marker-end="url(#ar4)"/>
</g>
<g class="wave" fill="none">
<path d="M515,135 H870" marker-end="url(#ar4)" style="stroke:var(--proc);stroke-width:3.2"/>
<path d="M430,165 V230 H530" marker-end="url(#ar4)"/>
</g>
<g class="node">
{box(0, 105, 130, 60, "Waveform", "có nhiễu")}
{box(160, 105, 140, 60, "CleanMel", "khử nhiễu trên Mel", "hot")}
{box(340, 105, 175, 60, "log-Mel phục hồi", "80 bin Mel", "hot")}
{box(590, 10, 200, 56, "Frontend ASR", "trích log-Mel")}
{box(530, 205, 140, 50, "Vocos", "Mel → waveform")}
{box(710, 205, 150, 50, "Frontend ASR", "trích log-Mel")}
{box(870, 10, 130, 250, "ESPnet REVERB", "cùng một ASR")}
</g>
<g class="lbl" text-anchor="start">
<text x="170" y="30" class="tag">1 · Raw</text>
<text x="560" y="124" class="tag">2 · Direct Mel</text><text x="560" y="152" class="sm">thay đầu ra frontend, không tạo waveform</text>
<text x="450" y="197" class="tag">3 · Qua Vocos</text>
</g></svg>
<p class="legend">Sơ đồ minh họa (schematic). Đường 2 bỏ qua frontend ASR nhưng vẫn đi qua encoder ASR; đường 3 tái tạo waveform rồi trích lại feature. Giả thuyết cần kiểm chứng là bỏ bước tổng hợp waveform có thể làm feature ít bị lệch hơn. Điều này không đảm bảo direct Mel luôn tốt hơn, và không suy rộng sang Whisper vì Whisper nhận feature đầu vào ở định dạng khác.</p></div>"""
