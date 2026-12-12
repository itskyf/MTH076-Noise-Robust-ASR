"""Vector diagrams for the literature survey (run: python3 diagrams.py)."""
from pathlib import Path

OUT = Path(__file__).parent
FONT = 'font-family="Noto Sans, sans-serif" fill="#203242"'
STY = {
    "in": ("#edf3f7", "#a4bac9"),   # tín hiệu / thành phần có sẵn
    "do": ("#e6f0ed", "#7da99a"),   # thành phần mà hướng này thêm vào chuỗi nhận dạng
    "aux": ("#f4f1e9", "#c4b58c"),  # thông tin hoặc bước ngoài đường suy luận
}
DEFS = ('<defs><marker id="arrow" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto">'
        '<path d="M0 0 L8 4 L0 8 Z" fill="#506678"/></marker></defs>')


def box(x, y, w, h, lines, kind="in", size=15, bold=False):
    fill, stroke = STY[kind]
    n = len(lines)
    top = y + h / 2 - (n - 1) * 9 + 5
    t = "".join(
        f'<text x="{x + w / 2}" y="{top + i * 18}" text-anchor="middle" font-size="{size}"'
        f'{" font-weight=\"bold\"" if bold else ""}>{s}</text>' for i, s in enumerate(lines))
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{fill}" stroke="{stroke}" stroke-width="1.4"/>' + t)


def arrow(d, dash=False, head=True):
    return (f'<path d="{d}" fill="none" stroke="#506678" stroke-width="1.5"'
            f'{" stroke-dasharray=\"5 4\"" if dash else ""}{" marker-end=\"url(#arrow)\"" if head else ""}/>')


def label(x, y, s, size=13.5, anchor="start", bold=False, color="#506678"):
    return (f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" fill="{color}"'
            f'{" font-weight=\"bold\"" if bold else ""}>{s}</text>')


def legend(y, items):
    out, x = [], 18
    for kind, text, w in items:
        fill, stroke = STY[kind]
        out.append(f'<rect x="{x}" y="{y - 11}" width="16" height="12" rx="3" fill="{fill}" stroke="{stroke}" stroke-width="1.2"/>')
        out.append(label(x + 22, y, text, 13.5))
        x += w
    return "".join(out)


def save(name, w, h, body, vb=None):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{vb or f"0 0 {w} {h}"}">{DEFS}'
           f'<g {FONT} font-size="15">{body}</g></svg>')
    (OUT / name).write_text(svg, encoding="utf-8")


def interventions():
    b = [label(18, 18, "HUẤN LUYỆN / THÍCH NGHI", 14, bold=True),
         box(260, 29, 165, 50, ["Huấn luyện bền vững", "(3)"], "aux"),
         box(450, 29, 168, 50, ["Thích nghi miền đích", "(4)"], "aux"),
         arrow("M342 79 V94 H510 V113", True), arrow("M534 79 V113", True),
         label(18, 103, "LÚC NHẬN DẠNG", 14, bold=True),
         box(18, 114, 104, 65, ["Âm thanh", "thu"]),
         box(146, 114, 153, 65, ["Phục hồi / tách", "nguồn (1, 2)"], "do"),
         box(323, 114, 100, 65, ["Biểu diễn", "âm học"]),
         box(447, 114, 124, 65, ["Encoder", "ASR (2)"]),
         box(595, 114, 103, 65, ["Giải mã"]),
         box(722, 114, 100, 65, ["Bản chép"])]
    for x0, x1 in [(122, 146), (299, 323), (423, 447), (571, 595), (698, 722)]:
        b.append(arrow(f"M{x0} 146 L{x1} 146"))
    b += [box(18, 216, 200, 50, ["Video, mảng micro (6)"], "aux"),
          arrow("M118 216 V196 H222 V179", True), label(126, 211, "mảng micro", 13),
          arrow("M218 241 H300 V198 H509 V179", True), label(380, 216, "video", 13),
          box(495, 216, 203, 50, ["Sửa lỗi ngôn ngữ (5)"], "do"),
          arrow("M646 179 V216", True), arrow("M698 241 H772 V179", True),
          legend(292, [("do", "thêm vào chuỗi nhận dạng", 205), ("aux", "tác động ngoài chuỗi nhận dạng", 235),
                       ("in", "thành phần có sẵn", 0)])]
    save("asr-interventions.svg", 840, 306, "".join(b))


def multi_talker():
    b = [label(18, 20, "Tách nguồn rồi nhận dạng (PixIT)", 15, bold=True),
         box(18, 34, 120, 60, ["Hỗn hợp", "nhiều người"]),
         box(166, 34, 215, 60, ["Tách nguồn cục bộ", "+ nối luồng theo người"], "do"),
         box(409, 27, 120, 32, ["ASR luồng 1"]), box(409, 69, 120, 32, ["ASR luồng 2"]),
         box(590, 34, 232, 60, ["Bản chép của từng người"]),
         arrow("M138 64 L166 64"), arrow("M381 64 H395 V43 H409"), arrow("M381 64 H395 V85 H409"),
         arrow("M529 43 H560 V64 H590", head=False), arrow("M529 85 H560 V64 H590"),
         label(166, 116, "ASR nhận waveform đã tách của từng người", 13.5),
         f'<path d="M18 132 H822" stroke="#ccd5dc"/>',
         label(18, 156, "Nhận dạng có điều kiện theo người nói (SSA)", 15, bold=True, color="#506678"),
         box(18, 172, 120, 60, ["Hỗn hợp", "nhiều người"]),
         box(166, 168, 216, 34, ["Dự đoán hoạt động từng người"], "aux", size=14),
         box(409, 172, 120, 60, ["ASR theo người", "đích"], "do"),
         box(590, 172, 232, 60, ["Bản chép của từng người"]),
         arrow("M138 190 H152 V185 H166"), arrow("M138 217 H409"),
         arrow("M382 185 H409", True), arrow("M529 202 H590"),
         label(166, 254, "ASR nhận trực tiếp hỗn hợp; kernel theo người nói được chèn vào một số tầng encoder", 13.5),
         legend(282, [("do", "thêm vào chuỗi nhận dạng", 205), ("aux", "thông tin bổ trợ", 160), ("in", "thành phần có sẵn", 0)])]
    save("multi-talker.svg", 840, 296, "".join(b))


def representations():
    def row(y, title, mid, asr, note, mid_kind="do"):
        out = [label(18, y, title, 15, bold=True),
               box(18, y + 12, 100, 52, ["Âm thanh", "nhiễu y"]),
               box(500, y + 12, 140, 52, asr),
               arrow(f"M118 {y + 38} H146"),
               f'<path d="M656 {y + 12} V{y + 64}" stroke="#ccd5dc"/>']
        out += [label(668, y + 33 + i * 17, s, 14, color="#203242") for i, s in enumerate(note)]
        return out

    b = [label(668, 20, "Đầu vào của ASR", 13.5, bold=True)]
    # hàng 1: phục hồi waveform
    b += row(20, "Phục hồi waveform", None, ["Trích đặc trưng,", "encoder, giải mã"], ["waveform", "đã tăng cường x̂"])
    b += [box(146, 32, 130, 52, ["Bộ tăng cường", "waveform"], "do"), arrow("M276 58 H500"), label(388, 52, "x̂ (waveform)", 13, "middle")]
    b += ['<path d="M18 108 H822" stroke="#ccd5dc"/>']
    # hàng 2: phục hồi đặc trưng
    b += row(126, "Phục hồi đặc trưng (CleanMel)", None, ["Encoder,", "giải mã"], ["log-Mel", "đã phục hồi"])
    b += [box(146, 138, 200, 52, ["Mạng dự đoán", "log-Mel sạch"], "do"), arrow("M346 164 H500"), label(423, 158, "log-Mel sạch", 13, "middle")]
    b += ['<path d="M18 214 H822" stroke="#ccd5dc"/>']
    # hàng 3: OA
    b += row(232, "Kết hợp tín hiệu (OA)", None, ["Trích đặc trưng,", "encoder, giải mã"], ["tổng có trọng số", "của y và x̂", "(waveform)"])
    b += [box(146, 244, 130, 52, ["Bộ tăng cường", "waveform"], "do"),
          box(304, 244, 170, 52, ["z = w·y + (1−w)·x̂"], "do", size=14),
          arrow("M276 270 H304"), arrow("M474 270 H500"),
          arrow("M68 296 V312 H389 V296")]
    b += [legend(340, [("do", "thêm vào chuỗi nhận dạng", 205), ("in", "thành phần có sẵn", 0)])]
    save("signal-representations.svg", 840, 354, "".join(b))


def oa_pipeline():
    """Hai cách tạo tín hiệu kết hợp: OA cố định (A) và Conf-OA (B)."""
    b = [label(18, 20, "A · OA cố định: một lần nhận dạng", 15, bold=True),
         box(18, 34, 86, 52, ["Tín hiệu", "nhiễu y"]),
         box(128, 34, 112, 52, ["Bộ tăng cường"], "do", size=14),
         box(276, 34, 190, 52, ["z = w·y + (1−w)·x̂", "w cố định, chọn trên dev"], "do", size=14),
         box(504, 34, 80, 52, ["ASR"]),
         box(622, 34, 100, 52, ["Bản chép"]),
         arrow("M104 60 H128"), arrow("M240 60 H276"), label(250, 52, "x̂", 14),
         arrow("M61 86 V112 H371 V86"), label(210, 106, "y", 14),
         arrow("M466 60 H504"), arrow("M584 60 H622"),
         '<path d="M18 134 H822" stroke="#ccd5dc"/>',
         label(18, 158, "B · Conf-OA: ba lần nhận dạng", 15, bold=True),
         box(18, 238, 86, 52, ["Tín hiệu", "nhiễu y"]),
         box(128, 238, 112, 52, ["Bộ tăng cường"], "do", size=14),
         box(276, 176, 80, 40, ["ASR"]), box(276, 312, 80, 40, ["ASR"]),
         box(396, 232, 180, 64, ["Trọng số theo confidence", "w = c(y) / (c(y) + c(x̂) + ε)"], "do", size=13),
         box(604, 238, 120, 52, ["z = w·y + (1−w)·x̂"], "do", size=13),
         box(748, 238, 74, 52, ["ASR"]),
         arrow("M104 264 H128"), arrow("M240 264 H260", head=False),
         arrow("M61 238 V196 H276"), arrow("M260 264 V332 H276"),
         arrow("M356 196 H486 V232", False), arrow("M356 332 H486 V296", False),
         label(372, 189, "c(y)", 14), label(372, 325, "c(x̂)", 14),
         arrow("M576 264 H604"), label(580, 256, "w", 14),
         arrow("M724 264 H748"),
         arrow("M786 290 V312"), label(786, 332, "Bản chép", 14, "middle", color="#203242"),
         arrow("M61 290 V388 H664 V290"), label(120, 382, "y", 14),
         arrow("M260 264 V370 H694 V290"), label(300, 364, "x̂", 14),
         ]
    save("oa-pipeline-report.svg", 840, 402, "".join(b))


def opd():
    """Phân rã OPD: ba thành phần trực giao của đầu ra tăng cường."""
    cols = {"t": ("#e6f0ed", "#2f8f7a"), "N": ("#e8f0fa", "#3b78c4"), "A": ("#fbece4", "#c4552b")}
    defs = "".join(
        f'<marker id="m{k}" markerWidth="8" markerHeight="8" refX="6" refY="4" orient="auto">'
        f'<path d="M0 0 L8 4 L0 8 Z" fill="{c[1]}"/></marker>' for k, c in cols.items())
    def cbox(x, w, k, name):
        f, s = cols[k]
        return (f'<rect x="{x}" y="34" width="{w}" height="50" rx="6" fill="{f}" stroke="{s}" stroke-width="1.5"/>'
                f'<text x="{x + w / 2}" y="55" text-anchor="middle" font-size="15" font-weight="bold" fill="{s}">{k}</text>'
                f'<text x="{x + w / 2}" y="75" text-anchor="middle" font-size="14">{name}</text>')
    def note(x, lines):
        return "".join(label(x, 108 + i * 17, s, 13.5) for i, s in enumerate(lines))
    def vec(x0, y0, x1, y1, k, w=2.6):
        return (f'<path d="M{x0} {y0} L{x1} {y1}" stroke="{cols[k][1]}" stroke-width="{w}" fill="none" marker-end="url(#m{k})"/>')
    b = [label(18, 20, "Đầu ra tăng cường x̂ gồm ba thành phần vuông góc", 15, bold=True),
         label(18, 64, "x̂ =", 17, color="#203242"),
         cbox(62, 230, "t", "thành phần đích"), label(300, 64, "+", 17, color="#203242"),
         cbox(322, 230, "N", "nhiễu dư"), label(560, 64, "+", 17, color="#203242"),
         cbox(582, 240, "A", "artifact"),
         note(62, ["hình chiếu của x̂ lên không gian", "sinh bởi các bản trễ của s"]),
         note(322, ["phần chiếu thêm khi mở rộng", "bằng các bản trễ của n"]),
         note(582, ["phần còn lại, vuông góc với", "cả hai không gian trên"]),
         label(18, 178, "Cách hiểu bằng hình học", 15, bold=True),
         '<path d="M100 330 L520 330 L620 260 L200 260 Z" fill="#edf3f7" stroke="#a4bac9" stroke-width="1.3"/>',
         vec(160, 315, 420, 315, "t"), vec(420, 315, 490, 265, "N"), vec(490, 265, 490, 125, "A"),
         '<path d="M160 315 L490 125" stroke="#506678" stroke-width="1.6" stroke-dasharray="5 4" fill="none" marker-end="url(#arrow)"/>',
         label(285, 308, "t", 15, bold=True, color="#2f8f7a"), label(462, 304, "N", 15, bold=True, color="#3b78c4"),
         label(502, 205, "A", 15, bold=True, color="#c4552b"), label(262, 232, "x̂", 15, bold=True, color="#506678"),
         label(536, 190, "DSA: giữ t, đổi biên độ", 13.5), label(536, 208, "của N hoặc A", 13.5),
         label(640, 300, "Mặt phẳng: tổ hợp", 13.5), label(640, 318, "tuyến tính của các bản", 13.5), label(640, 336, "trễ của s và n", 13.5)]
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="840" height="350" viewBox="0 0 840 350">{DEFS[:-7]}{defs}</defs>'
           f'<g {FONT} font-size="15">{"".join(b)}</g></svg>')
    (OUT / "opd-decomposition.svg").write_text(svg, encoding="utf-8")
    # bản cắt phần trên (ba thành phần) cho slide
    (OUT / "opd-components.svg").write_text(svg.replace('width="840" height="350" viewBox="0 0 840 350"', 'width="840" height="150" viewBox="0 0 840 150"', 1), encoding="utf-8")


def representations_restore():
    """Hai hàng đầu của representations(): chỉ các cách phục hồi (không có OA), dùng cho slide."""
    b = [label(668, 20, "Đầu vào của ASR", 13.5, bold=True)]
    for y, title, mid, mid_w, edge, asr, note in [
        (20, "Phục hồi waveform", ["Bộ tăng cường", "waveform"], 130, "x̂ (waveform)", ["Trích đặc trưng,", "encoder, giải mã"], ["waveform", "đã tăng cường x̂"]),
        (126, "Phục hồi đặc trưng (CleanMel)", ["Mạng dự đoán", "log-Mel sạch"], 200, "log-Mel sạch", ["Encoder,", "giải mã"], ["log-Mel", "đã phục hồi"]),
    ]:
        b += [label(18, y, title, 15, bold=True), box(18, y + 12, 100, 52, ["Âm thanh", "nhiễu y"]),
              arrow(f"M118 {y + 38} H146"), box(146, y + 12, mid_w, 52, mid, "do"),
              arrow(f"M{146 + mid_w} {y + 38} H500"), label((146 + mid_w + 500) / 2, y + 32, edge, 13, "middle"),
              box(500, y + 12, 140, 52, asr), f'<path d="M656 {y + 12} V{y + 64}" stroke="#ccd5dc"/>']
        b += [label(668, y + 33 + i * 17, s, 14, color="#203242") for i, s in enumerate(note)]
    b += ['<path d="M18 108 H822" stroke="#ccd5dc"/>', legend(214, [("do", "thêm vào chuỗi nhận dạng", 205), ("in", "thành phần có sẵn", 0)])]
    save("signal-representations-restore.svg", 840, 228, "".join(b))


def oa_branch():
    """OA: tín hiệu gốc đi hai đường (giữ nguyên / qua bộ tăng cường), cộng có trọng số rồi vào ASR."""
    b = [box(18, 80, 100, 60, ["Tín hiệu", "nhiễu y"], size=16),
         box(160, 10, 170, 50, ["Giữ nguyên y"], size=16),
         box(160, 160, 170, 50, ["Bộ tăng cường"], "do", size=16),
         box(364, 11, 80, 48, ["× w"], "do", size=17), box(364, 161, 80, 48, ["× (1 − w)"], "do", size=17),
         f'<circle cx="490" cy="110" r="20" fill="{STY["do"][0]}" stroke="{STY["do"][1]}" stroke-width="1.4"/>',
         '<text x="490" y="118" text-anchor="middle" font-size="24">+</text>',
         box(530, 80, 110, 60, ["Tín hiệu", "kết hợp z"], "do", size=16),
         box(670, 80, 70, 60, ["ASR"], size=16), box(760, 80, 70, 60, ["Bản", "chép"], size=16),
         arrow("M118 100 H139 V35 H160"), arrow("M118 120 H139 V185 H160"),
         arrow("M330 35 H364"), arrow("M330 185 H364"), label(340, 177, "x̂", 14, "middle"),
         arrow("M444 35 H490 V90"), arrow("M444 185 H490 V130"), arrow("M510 110 H530"),
         arrow("M640 110 H670"), arrow("M740 110 H760"),
         label(160, 76, "không xử lý", 13.5), label(160, 226, "đã khử nhiễu, có thể có artifact", 13.5),
         label(530, 166, "z = w·y + (1 − w)·x̂", 16, color="#203242")]
    save("oa-branch.svg", 840, 238, "".join(b))


def proposal():
    """Quy trình đề xuất: chọn trọng số theo lỗi ước lượng của các bản chép ứng viên."""
    xs = [10, 178, 346, 514, 682]
    labels = [["Tín hiệu gốc y", "và tăng cường x̂"], ["Tạo tối đa 3", "ứng viên: w₀,", "w₀ ± 0,25"], ["ASR trên từng", "ứng viên"],
              ["Ước lượng lỗi", "của từng bản chép"], ["Chọn ứng viên", "ít lỗi ước lượng", "nhất, hoặc giữ w₀"]]
    kinds = ["in", "do", "in", "do", "do"]
    b = []
    for i, (x, l, k) in enumerate(zip(xs, labels, kinds)):
        b.append(box(x, 10, 148, 76, l, k, size=14))
        if i < 4:
            b.append(arrow(f"M{x + 148} 48 H{xs[i + 1]}"))
    b += [label(514, 112, "bộ ước lượng: huấn luyện và hiệu chỉnh", 13.5),
          label(10, 112, "lúc suy luận không cần bản chép tham chiếu", 13.5),
          legend(142, [("do", "thêm vào chuỗi nhận dạng", 205), ("in", "thành phần có sẵn", 0)])]
    save("proposal.svg", 840, 158, "".join(b))


if __name__ == "__main__":
    interventions(); multi_talker(); representations(); representations_restore(); oa_pipeline(); oa_branch(); opd(); proposal()
