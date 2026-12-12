#import "@preview/calmly-touying:0.2.0": *
#import "@preview/touying:0.6.1": config-common, config-page
#import "../metadata.typ": members, submission-date
#import "charts.typ": *

#show: minimal-style-theme.with(
  aspect-ratio: "16-9",
  variant: "light",
  colortheme: "warm-amber",
  block-fill: false,
  config-common(
    handout: sys.inputs.at("handout", default: "false") == "true",
    zero-margin-header: false,
    zero-margin-footer: false,
  ),
  config-info(
    title: [Phục hồi đặc trưng âm học cho nhận dạng tiếng nói trong nhiễu và vang],
    subtitle: [CleanMel: hiệu quả, giới hạn và ảnh hưởng của điều kiện âm học · MTH076 · Nhóm 6],
    author: grid(
      columns: (auto, auto),
      column-gutter: 36pt,
      row-gutter: 8pt,
      align: left,
      ..members,
    ),
    date: submission-date,
  ),
)

#set document(author: "Nhóm 6, KHMT_K35")
#set text(font: "Noto Sans", lang: "vi")
#show raw: set text(font: "Noto Sans Mono")

#title-slide(
  layout: "centered",
  use-golden-ratio: false,
  config: config-page(
    margin: (x: 40pt, top: 68pt, bottom: 32pt),
    header: grid(
      columns: (auto, 1fr),
      align: horizon,
      image("assets/fit-hcmus-logo.png", height: 28pt),
      align(right)[
        #text(size: 13pt, weight: "semibold", fill: rgb("#101D7A"))[
          Đồ án môn học xử lý tiếng nói - KHMT_K35
        ]
      ],
    ),
  ),
)

// Thời lượng bài nói chính: 6 slide nội dung, tổng 180 giây; lời chào nằm trong slide 1, bìa 0 s.
// S1 25 s · S2 30 s · S3 30 s · S4 40 s · S5 25 s · S6 30 s = 180 s. Lời nói ở các dòng "// NÓI:" dưới tiêu đề.

#let fig-text(l, r) = grid(columns: (1.7fr, 1fr), column-gutter: 14pt, l, r)
#let split(l, r, ratio: (1fr, 1fr)) = grid(columns: ratio, column-gutter: 16pt, l, r)
#let box-note(body, fill: rgb("#f6ecd9")) = block(fill: fill, inset: 9pt, radius: 3pt, width: 100%, body)
#let err(x) = text(fill: rgb("#c0392b"), weight: "bold")[#x]
// Nhãn nguồn bằng chứng: paper công bố, nhóm đo, chẩn đoán dùng tham chiếu sạch, giả thuyết.
#let tag(kind) = {
  let (label, fill) = (
    paper: ([Paper công bố], rgb("#e6e0f5")),
    group: ([Nhóm đo], rgb("#dcefe6")),
    diag: ([Chẩn đoán], rgb("#fbe3c8")),
    hyp: ([Giả thuyết], rgb("#eeeeee")),
  ).at(kind)
  box(fill: fill, inset: (x: 4pt, y: 2pt), radius: 2pt, baseline: 2pt, text(size: 10pt, weight: "semibold")[#label])
}
#let goto(..targets) = text(size: 11pt, fill: ink2)[Chi tiết: #targets.pos().map(t => link(t.at(0))[#t.at(1)]).join([ · ])]
#let back = place(top + right, dy: -46pt, link(<appendix>)[#text(size: 10pt, fill: ink2)[↩ Mục lục phụ lục]])
// Ảnh có chú thích đặt chồng: notes = ((x, y, nội dung), ...) theo tỷ lệ chiều rộng/chiều cao ảnh.
#let overlay(path, w, h, ..notes) = box(width: w, height: h, {
  place(top + left, image(path, width: w, height: h))
  for n in notes.pos() { place(top + left, dx: n.at(0) * w, dy: n.at(1) * h, n.at(2)) }
})
#let mark(w, h, color: white) = rect(width: w, height: h, stroke: (paint: color, thickness: 1.6pt, dash: "dashed"), radius: 2pt)
#let callout(body, fill: rgb("#fffaf0")) = box(fill: fill.transparentize(8%), inset: (x: 4pt, y: 2pt), radius: 2pt, text(size: 10.5pt, fill: ink)[#body])
#let stage(body, fill: rgb("#f3f3f3")) = block(fill: fill, inset: (x: 7pt, y: 4pt), radius: 3pt, width: 100%, text(size: 11.5pt)[#body])
#let down = align(center, text(size: 10pt, fill: ink2)[↓])

// Kiểu khối dùng chung cho sơ đồ: biểu diễn tín hiệu (nền trắng, viền liền), khối học được (nền màu),
// phép biến đổi cố định (nền xám, viền đứt), nhánh tùy chọn (chữ xám, viền đứt mảnh).
#let nb = rgb("#dce8f5")
#let cb = rgb("#f8dccb")
#let k-repr(body, w: 100%, h: auto) = block(width: w, height: h, inset: 4pt, radius: 3pt, fill: white, stroke: 0.9pt + ink, align(center + horizon, text(size: 10pt)[#body]))
#let k-learn(body, fill: rgb("#dcefe6"), w: 100%, h: auto) = block(width: w, height: h, inset: 4pt, radius: 3pt, fill: fill, stroke: 0.6pt + fill.darken(25%), align(center + horizon, text(size: 10pt)[#body]))
#let k-fixed(body, w: 100%, h: auto) = block(width: w, height: h, inset: 4pt, radius: 3pt, fill: rgb("#eeeeee"), stroke: (paint: ink2, thickness: 0.8pt, dash: "dashed"), align(center + horizon, text(size: 10pt)[#body]))
#let c-cross = rgb("#b07d00")
#let c-narrow = rgb("#3f6280")
#let k-frozen(body, w: 100%, h: auto) = block(width: w, height: h, inset: 4pt, radius: 3pt, fill: rgb("#e6e6f2"), stroke: 0.6pt + rgb("#9d9dbb"), align(center + horizon, text(size: 10pt)[#body]))
#let k-opt(body, w: 100%, h: auto) = block(width: w, height: h, inset: 4pt, radius: 3pt, stroke: (paint: ink2, thickness: 0.6pt, dash: "dotted"), align(center + horizon, text(size: 10pt, fill: ink2)[#body]))
#let k-legend = text(size: 10pt)[#box(width: 10pt, height: 8pt, stroke: 0.9pt + ink, fill: white) biểu diễn tín hiệu #h(8pt) #box(width: 10pt, height: 8pt, fill: rgb("#dcefe6")) khối học được #h(8pt) #box(width: 10pt, height: 8pt, fill: rgb("#eeeeee"), stroke: (paint: ink2, dash: "dashed")) biến đổi cố định #h(8pt) #box(width: 10pt, height: 8pt, fill: rgb("#e6e6f2")) ASR có sẵn, giữ nguyên]
#let ar = align(center + horizon, text(size: 13pt, fill: ink)[⟶])

== Tạp âm che phổ, vang kéo dài phổ

// [thời lượng 25 s]
// NÓI: Em chào thầy cô, nhóm 6 trình bày về phục hồi đặc trưng âm học cho ASR. Micro không thu được lời nói sạch:
// lời nói s đi qua căn phòng h, rồi cộng thêm tạp âm n. Trên phổ, tạp âm lấp các khoảng lặng và dồn ở tần số thấp;
// vang kéo đuôi mỗi âm tràn sang khoảng lặng phía sau. Hai kiểu hỏng này làm mất thông tin theo hai cách khác nhau.
#grid(columns: (auto, 1fr), column-gutter: 16pt, align: top,
  {
    let w = 530pt
    let h = w * 1023 / 2070
    overlay("../assets/acoustic-conditions.png", w, h,
      (0.574, 0.07, mark(0.034 * w, 0.345 * h)),
      (0.615, 0.12, callout[khoảng lặng bị lấp]),
      (0.469, 0.385, mark(0.396 * w, 0.045 * h)),
      (0.60, 0.31, callout[tạp âm dồn ở tần số thấp]),
      (0.160, 0.52, mark(0.036 * w, 0.355 * h)),
      (0.16, 0.74, callout[đuôi vang tràn vào khoảng lặng]),
      (0.72, 0.74, callout[lời người thứ hai]),
    )
  },
  [
    #text(size: 15pt)[$ y(t) = (s * h)(t) + n(t) $]
    #text(size: 12pt)[$s$: lời nói nguồn \ $h$: đáp ứng xung của phòng \ $n$: tạp âm cộng]
    #v(2pt)
    #text(size: 12.5pt)[
      - *Tạp âm*: cộng năng lượng, che các ô thời gian–tần số yếu.
      - *Vang*: bản sao trễ của chính lời nói chồng lên âm sau.
      - *Nói chồng*: thêm một giọng cùng cấu trúc phổ; ASR phải biết chép lời của ai.
    ]
  ],
)

#fig-caption[Phổ của cùng một câu LibriSpeech, thang dB so với đỉnh phổ sạch · thực nghiệm của nhóm chỉ xét một micro, một người nói, tạp âm và vang]

== Mỗi hướng chống nhiễu can thiệp ở một chỗ khác

// [thời lượng 30 s]
// NÓI: Các nghiên cứu can thiệp ở ba chỗ. Ở waveform có tăng cường tiếng nói, cộng lại tín hiệu gốc như OA, hoặc tách người nói.
// Ở mô hình, Whisper học từ dữ liệu rất lớn, HuBERT-VIC học biểu diễn ít nhạy với nhiễu. Ở giữa là phục hồi đặc trưng:
// CleanMel sửa thẳng log-Mel mà ASR dùng. Nhóm chọn hướng này vì nó giữ nguyên ASR và đo riêng được bước phục hồi,
// rồi tách câu hỏi nghiên cứu thành bốn câu nhỏ cho bốn slide tiếp theo.
#let lane-head(body) = block(fill: rgb("#ece3d3"), inset: 5pt, radius: 3pt, width: 100%, below: 5pt, align(center, text(size: 12.5pt, weight: "semibold")[#body]))
#let card(title, what, plus, minus, fill: rgb("#f7f3ec")) = block(fill: fill, inset: 5pt, radius: 3pt, width: 100%, below: 4pt, spacing: 0pt)[
  #set par(leading: 0.45em)
  #text(size: 11pt, weight: "semibold")[#title] \
  #text(size: 10pt)[#what] \
  #text(size: 10pt, fill: rgb("#1d7a4f"))[\+ #plus] \
  #text(size: 10pt, fill: rgb("#a3352b"))[− #minus]
]
#grid(columns: (1fr, 1fr, 1fr), column-gutter: 14pt, align: top,
  [
    #lane-head[Can thiệp ở waveform]
    #card[Tăng cường tiếng nói (SE) · ConvTasNet, CMGAN][Ước lượng lại waveform sạch, trực tiếp hoặc qua STFT.][dùng được cho mọi ASR nhận waveform][artifact; nghe rõ hơn chưa chắc chép đúng hơn]
    #card[Kết hợp lúc suy luận · OA, Conf-OA][Cộng lại một phần tín hiệu gốc vào đầu ra SE.][không huấn luyện thêm][phụ thuộc trọng số; thêm lượt ASR]
    #card[Nhiều người nói · PixIT, SSA][Tách luồng theo người, hoặc báo cho ASR ai đang nói.][gán đúng lời cho từng người][lỗi tách nguồn, lỗi xác định người nói]
  ],
  [
    #lane-head[Can thiệp ở đặc trưng log-Mel]
    #card(fill: rgb("#dcefe6"))[Phục hồi đặc trưng · CleanMel][Từ STFT phức, ước lượng log-Mel của lời nói truyền thẳng.][không cần tạo lại waveform; đo được cả đặc trưng lẫn WER][phải khớp quy ước frontend; hàm mất mát không phải WER]
  ],
  [
    #lane-head[Can thiệp ở mô hình ASR]
    #card[Dữ liệu lớn · Whisper, Cohere Transcribe 2][Học thẳng tiếng nói → văn bản từ dữ liệu đa dạng.][tổng quát rộng, không cần frontend riêng][đắt; khó tách lợi ích từng yếu tố]
    #card[Biểu diễn bền · HuBERT-VIC][Kéo biểu diễn câu nhiễu về gần câu sạch.][học thẳng tính bất biến với nhiễu][phải tiền huấn luyện lại]
  ],
)
#v(2pt)
#box-note[
  #text(size: 13pt)[*Câu hỏi nghiên cứu.* Khi tiếng nói bị nhiễu và vang, việc phục hồi đặc trưng âm học có giúp ASR nhận dạng tốt hơn không? Hiệu quả này thay đổi thế nào khi điều kiện âm học thay đổi?]
  #v(-2pt)
  #text(size: 11pt)[RQ1 · Phục hồi waveform hay đặc trưng? #h(5pt) RQ2 · CleanMel ước lượng đặc trưng thế nào? #h(5pt) RQ3 · Có cần tạo lại waveform? #h(5pt) RQ4 · Người nói di chuyển thì sao? #h(5pt) #goto((<a-compare>, [A1]), (<a-whisper>, [A2]), (<a-oa>, [A4]))]
]

== CleanMel thắng baseline tuyến tính cùng kiểu khối

// [thời lượng 30 s]
// NÓI: SE thông thường ước lượng lại waveform sạch, rồi ASR tự tính log-Mel từ đó. CleanMel học thẳng log-Mel mà ASR dùng.
// Cùng bảng của paper, baseline cùng kiểu khối trên phổ tuyến tính đạt 13,7 phần trăm, kém cả bản chưa xử lý; CleanMel đạt 9,8 và 8,1.
// Qua vocoder vẫn quanh 8 đến 10, nên lợi ích không chủ yếu nhờ bỏ waveform. Hai bên còn khác cỡ mô hình, nên chưa phải so sánh cô lập.
#v(-8pt)
#text(size: 11.5pt, fill: ink2)[*RQ1* · ASR cần phục hồi waveform hay đặc trưng âm học?]
#v(-2pt)
#{
  let wav = image("assets/case-noisy-wave.png", width: 100%, height: 26pt)
  let mel = image("assets/cleanmel-case-direct-plot.png", width: 100%, height: 24pt)
  let lab(t, c) = align(left + horizon, text(size: 10pt, weight: "bold", fill: c)[#t])
  grid(columns: (48pt, 66pt, 16pt, 0.8fr, 16pt, 1.15fr, 16pt, 0.75fr, 16pt, 1fr, 16pt, 1.25fr, 16pt, 0.9fr, 16pt, 0.75fr), row-gutter: 6pt, align: horizon,
    lab([A \ SE], c-enh), grid.cell(rowspan: 2, k-repr[#wav Bản ghi nhiễu $y(t)$]), ar,
    k-fixed[STFT \ (tùy mạng)], ar, k-learn[*Mạng SE* \ waveform/phổ sạch], ar, k-fixed[iSTFT], ar,
    k-repr[waveform \ đã tăng cường], ar, k-fixed[Frontend \ của ASR], ar, k-repr[log-Mel], ar, k-frozen[ASR],
    lab([B \ CleanMel], c-mel), ar, k-fixed[STFT phức], ar, grid.cell(colspan: 7, k-learn[*CleanMel*: STFT phức → log-Mel; không qua iSTFT và frontend]), ar,
    k-repr[#mel log-Mel mới], ar, k-frozen[ASR],
  )
}
#v(-3pt)
#align(right, [#text(size: 10pt, fill: ink2)[Ảnh: tín hiệu thật, máy lạnh 0 dB; nhánh A là sơ đồ] #h(8pt) #k-legend])
#v(2pt)
#grid(columns: (1fr, auto), column-gutter: 18pt, align: top,
  text(size: 12pt)[
    - *SE thực sự làm gì?* Ước lượng lại waveform sạch (qua STFT hoặc trực tiếp miền thời gian), tối ưu độ giống tín hiệu trên toàn băng tần. ASR chỉ giữ 80 dải log-Mel, nên artifact ở phần đó vẫn gây hại.
    - *CleanMel* học thẳng đại lượng ASR dùng. Theo tác giả, 80 dải Mel dễ học hơn phổ tuyến tính (loss kiểm định, Hình 5) #tag("paper").
    - *Đổi lại*, CleanMel phải khớp quy ước frontend của ASR: STFT, số dải, cơ số log, ngưỡng cắt (#link(<d-clip>)[D6]).
    - Qua Vocos, CleanMel vẫn đạt 10,1 (S-mask) và 8,4 (L-mask), Bảng VIII: phần lớn lợi ích *không* đến từ việc bỏ waveform.
  ],
  [
    #text(size: 10.5pt, fill: ink2)[WER (%) CHiME-4 thật · ↓ tốt hơn · *chưa cô lập*] #tag("paper")
    #block(simple-bars((
      (13.1, "13,1", c-raw, [Chưa \ xử lý]),
      (13.7, "13,7", c-enh, [SpatialNet- \ Mamba]),
      (9.8, "9,8", c-mel, [CleanMel \ S-map]),
      (8.1, "8,1", c-mel, [CleanMel \ L-map]),
    ), ymax: 15.0, h: 50pt, bw: 62pt, g: 12pt))
  ],
)
#text(size: 10pt, fill: ink2)[Shao và cộng sự (2025), Bảng VI, VIII, X, Mục V-A2, V-B · SpatialNet-Mamba: baseline tần số tuyến tính cùng kiến trúc do tác giả dựng · khác cả miền xử lý, đầu ra và số tham số (1,7 / 2,5 / 7,2 M; 35 / 33 / 128 GFLOPs/s) nên *không phải so sánh cô lập* · paper không báo KTC · #link(<b-models>)[B2]]

== CleanMel đọc phổ theo hàng và theo cột

// [thời lượng 40 s]
// NÓI: CleanMel bắt đầu từ phổ STFT phức của tín hiệu nhiễu, nhận cả phần thực và phần ảo; pha chỉ dùng bên trong mạng.
// Một cặp khối xử lý trên 257 dải tần tuyến tính để tận dụng chi tiết, rồi bộ lọc Mel cố định gộp trục tần số còn 80 dải;
// phần lớn xử lý diễn ra ở miền Mel, rẻ hơn. Khối narrow-band dùng Mamba đọc một hàng của phổ: một dải tần theo thời gian.
// Khối cross-band đọc một cột: mọi dải tần trong cùng một khung, như chuỗi họa âm. Cuối cùng một lớp tuyến tính
// xuất thẳng log-Mel sạch. Kết quả đưa thẳng vào ASR tương thích, hoặc qua Vocos nếu cần âm thanh.
#v(-8pt)
#text(size: 11.5pt, fill: ink2)[*RQ2* · CleanMel học phục hồi phổ tiếng nói như thế nào?]
#v(-2pt)
#{
  let pair(n, dom) = k-learn[#text(fill: c-cross, weight: "bold")[Cross] → #text(fill: c-narrow, weight: "bold")[Narrow] \ #n · #dom]
  grid(columns: (0.65fr, 14pt, 0.65fr, 14pt, 0.95fr, 14pt, 0.8fr, 14pt, 1.3fr, 14pt, 0.85fr, 14pt, 1.2fr, 14pt, 0.85fr, 14pt, 0.7fr), align: horizon,
    k-repr[$y(t)$ \ waveform], ar, k-fixed[STFT \ 512 điểm], ar,
    k-repr[$[Re(Y), Im(Y)]$ \ $257 × T × 2$], ar, k-learn[T-Conv1d \ → $H$ kênh], ar,
    pair([× 1], [257 tần số tuyến tính]), ar,
    k-fixed[*Bộ lọc Mel* \ trục tần số \ 257 → 80], ar,
    pair([× $L$], [80 dải Mel]), ar,
    k-learn[Linear $H$→1 \ (học được)], ar, k-repr[*log-Mel* \ $80 × T$],
  )
}
#v(-4pt)
#k-legend \
#text(size: 10pt, fill: ink2)[$T$: số khung · $H$: số kênh ẩn · $L$: số cặp khối ở miền Mel (S: 7, L: 15)]
#v(-4pt)
#align(right, text(size: 10pt)[Chọn một mục tiêu khi huấn luyện: *mapping* xuất thẳng log-Mel (MAE) · *masking* xuất mặt nạ $hat(M)$, rồi $ln max(hat(M)^2 Y_"mel", epsilon)$ (MSE) #link(<b-target>)[B5] \
log-Mel phục hồi → #box(stroke: 0.6pt + ink2, fill: rgb("#e6e6f2"), inset: 2pt)[ASR tương thích, giữ nguyên] #h(4pt) #box(stroke: (paint: ink2, thickness: 0.6pt, dash: "dotted"), inset: 2pt, text(fill: ink2)[hoặc → Vocos → waveform khi cần nghe])])
#v(-2pt)
#grid(columns: (auto, 1fr), column-gutter: 12pt, align: top,
  {
    let w = 165pt
    let h = w * 213 / 514
    stack(dir: ltr, spacing: 6pt,
      stack(spacing: 2pt,
        overlay("assets/cleanmel-case-raw-plot.png", w, h,
          (0.0, 0.70, rect(width: w, height: 0.055 * h, stroke: 2pt + c-narrow)),
          (0.385, 0.0, rect(width: 0.025 * w, height: h, stroke: 2pt + c-cross)),
        ),
        block(width: w, text(size: 9.5pt)[Bản ghi nhiễu, vẽ dạng log-Mel \ (mạng nhận STFT phức)]),
      ),
      stack(spacing: 2pt,
        image("assets/cleanmel-case-direct-plot.png", width: w, height: h),
        block(width: w, text(size: 9.5pt)[log-Mel phục hồi (L-map) \ 80 dải × thời gian]),
      ),
    )
  },
  text(size: 11pt)[
    #text(fill: c-narrow, weight: "bold")[Hàng · narrow-band]: mỗi dải tần là một chuỗi theo thời gian; Mamba học sự liên tục của lời nói, tính dừng của tạp âm, vang như tích chập theo thời gian. \
    #text(fill: c-cross, weight: "bold")[Cột · cross-band]: mỗi khung là một vector theo tần số; tích chập nối dải lân cận, phép chiếu toàn dải học mẫu phổ như chuỗi họa âm. \
    *Vì sao ở cả hai miền?* Một cặp ở 257 tần số khai thác chi tiết tích chập; sau bộ lọc Mel, xử lý rẻ hơn ($F^2 → F_"mel"^2$). Vai trò là trực giác thiết kế, không phải phân công tuyệt đối.
  ],
)
#text(size: 10pt)[*Hai phép đổi khác nhau*: bộ lọc Mel đổi *trục tần số* (dày ở tần số thấp, thưa ở tần số cao; áp lên đặc trưng ẩn); log đổi *thang năng lượng*. Pha chỉ dùng bên trong mạng, không tới đầu ra. #goto((<b-signal>, [B1]), (<b-arch>, [B3]), (<b-blocks>, [B4]))]

#fig-caption[Sơ đồ rút gọn theo Shao và cộng sự (2025), Hình 2 và Mục III-B · hai ảnh phổ: cùng câu có tiếng máy lạnh 0 dB, CleanMel offline L-map]

== Với ESPnet, phục hồi Mel giảm nửa WER ở 0 dB

// [thời lượng 25 s]
// NÓI: Nhóm giữ nguyên ASR ESPnet. Ở nhiễu môi trường 0 dB, log-Mel phục hồi làm WER giảm từ 72,2 xuống 35,2 phần trăm.
// Qua Vocos được 36,2: chênh 1,1 điểm, khoảng tin cậy chứa 0, nên chưa thể nói bỏ vocoder thì tốt hơn.
// Nhóm cũng chưa so với SE waveform trên cùng ASR.
#v(-8pt)
#text(size: 11.5pt, fill: ink2)[*RQ3* · Sau khi phục hồi Mel, có cần tái tạo waveform cho ASR?]
#v(-2pt)
#grid(columns: (auto, 1fr), column-gutter: 56pt, align: top,
  [
    #text(size: 12pt, fill: ink2)[WER (%) · thấp hơn là tốt]
    #ci-bars(
      ((none, (
        (72.2, "72,2", c-raw, 64.1, 80.6, [Gốc]),
        (35.2, "35,2", c-mel, 29.8, 41.1, [Mel trực tiếp]),
        (36.2, "36,2", c-voc, 30.7, 42.3, [Qua Vocos]),
      )),),
      ymax: 85.0, h: 175pt, bw: 70pt, g: 18pt, ref: (22.2, [câu sạch \ 22,2]), vsize: 16pt, lsize: 13pt,
    )
  ],
  [
    #text(size: 12pt)[
      #text(fill: c-raw, weight: "bold")[Gốc]: waveform nhiễu → frontend của ASR → ASR \
      #text(fill: c-mel, weight: "bold")[Mel trực tiếp]: → CleanMel → log-Mel → ASR \
      #text(fill: c-voc, weight: "bold")[Qua Vocos]: → CleanMel → Vocos → waveform → frontend → ASR
    ]
    #v(2pt)
    #text(size: 12.5pt)[
      - Mel trực tiếp − gốc: *−37,0 điểm* [−43,8; −30,4]. Lấy lại 96% / 74% / 64% phần WER mà nhiễu làm tăng (10 / 0 / −5 dB); chỉ vang RWCP: 23,7 → 22,2.
      - Qua Vocos − Mel trực tiếp: +1,1 [−0,4; +2,5], *chưa phân biệt được*. Gộp 4 điều kiện: +1,0 [−0,0; +2,0], cùng chiều paper Bảng VIII.
      - Whisper (chỉ nhận waveform), qua Vocos − gốc: −1,9 [−7,1; +3,1]; nhiễu trắng 0 dB +5,9 [2,6; 9,2].
    ]
    #v(1pt)
    #text(size: 11pt, fill: ink2)[Chưa trả lời "CleanMel có hơn SE waveform không": SE waveform của nhóm (MossFormerGAN, #link(<a-oa-table>)[A5]) chạy trên ASR và tập khác.]
    #v(1pt)
    #tag("group") #goto((<d-wer>, [D2]), (<d-protocol>, [D1 vì sao câu sạch 22%]), (<d-case>, [D5 ví dụ]))
  ],
)

#fig-caption[ESPnet REVERB Transformer + LM ký tự · LibriSpeech test-clean, 84 câu, 28 người nói · nhiễu môi trường MS-SNSD 0 dB · CleanMel offline L-map · thanh lỗi: khoảng tin cậy (KTC) 95% từng cột; hiệu số dùng KTC ghép cặp (bootstrap theo người nói, 10.000 lần)]

== Di chuyển: CleanMel vẫn giúp, ít hơn rõ ở 1/4 so sánh

// [thời lượng 30 s]
// NÓI: Nhóm cho người nói đi vòng quanh micro, giữ nguyên khoảng cách và vang muộn, chỉ phản xạ sớm thay đổi.
// CleanMel vẫn giảm WER ở cả sáu điều kiện; mức giảm chỉ khác rõ ở một trong bốn so sánh: 0,5 mét mỗi giây có nhiễu, nhỏ hơn 7,1 điểm.
// Tóm lại, phục hồi Mel giúp rõ với ASR kém bền, tỉ lệ lấy lại giảm khi SNR giảm; phần di chuyển mới có trên một phòng mô phỏng và một ASR.
#v(-8pt)
#text(size: 11.5pt, fill: ink2)[*RQ4* · Hiệu quả này thay đổi thế nào khi người nói di chuyển?]
#v(-2pt)
#grid(columns: (auto, 1fr), column-gutter: 20pt, align: top,
  [
    #motion-geometry(k: 30pt)
    #v(2pt)
    #block(width: 186pt, text(size: 10.5pt)[
      Phòng 6 × 5 × 3,2 m, RT60 0,45 s, micro cách 1,5 m. Trong một câu dài trung vị 6,1 s, người nói đi #text(fill: c-fixed, weight: "bold")[≈ 1/3 vòng ở 0,5 m/s], #text(fill: c-conf, weight: "bold")[≈ 1 vòng ở 1,5 m/s]. #text(fill: ink2)[Nét đứt]: minh họa 2 trong 6 phản xạ bậc một; cả 6 đổi theo vị trí. Cố định: đường truyền thẳng, vang muộn, mẫu nhiễu.
    ])
  ],
  [
    #text(size: 12pt)[Mức giảm $= "WER"_"gốc" - "WER"_"Mel"$. Chênh lệch $=$ mức giảm khi di chuyển $-$ mức giảm khi đứng yên.]
    #v(2pt)
    #forest((
      ([Chỉ vang · 0,5 m/s], -0.93, -2.93, 1.14, c-fixed, [−0,93 [−2,93; +1,14]]),
      ([Chỉ vang · 1,5 m/s], -1.26, -3.41, 0.88, c-conf, [−1,26 [−3,41; +0,88]]),
      ([Vang + nhiễu 0 dB · 0,5 m/s], -7.07, -10.30, -3.88, c-fixed, [−7,07 [−10,30; −3,88]]),
      ([Vang + nhiễu 0 dB · 1,5 m/s], -3.77, -7.51, 0.06, c-conf, [−3,77 [−7,51; +0,06]]),
    ), -11, 3, (-10, -5, 0), lw: 165pt, pw: 190pt, nw: 140pt, rh: 22pt)
    #text(size: 10.5pt, fill: ink2)[Chênh lệch (điểm %), KTC 95% ghép cặp, chưa hiệu chỉnh đa so sánh · âm: CleanMel giúp ít hơn khi di chuyển · đứng yên CleanMel giảm 12,4 (chỉ vang) và 50,8 điểm (có nhiễu)]
    #v(2pt)
    #text(size: 12pt)[Chỉ 1 trong 4 so sánh loại trừ 0. Ở đó WER gốc giảm 2,91 điểm và WER Mel tăng 4,16 điểm: cả hai cùng góp phần. Ba tốc độ chưa đủ để kết luận đi càng nhanh càng tệ.]
    #tag("group") #box-note[#text(size: 11.5pt)[*Trả lời câu hỏi nghiên cứu.* Phục hồi Mel giúp rõ ASR kém bền (ESPnet lấy lại 57–96% phần WER do nhiễu), không rõ với Whisper qua Vocos; tỉ lệ lấy lại giảm khi SNR giảm. Di chuyển: một phòng mô phỏng, một ASR, WER gốc ≈ 90%; cần kiểm chứng trên RealMAN. #goto((<d-wer>, [D2 theo SNR, loại nhiễu]), (<d-motion>, [D8]))]]
  ],
)

// ---------------------------------------------------------------- Phụ lục: tổ chức theo câu hỏi

== Phụ lục theo câu hỏi <appendix>

#grid(columns: (1fr, 1fr), column-gutter: 20pt,
  text(size: 12pt)[
    *A. Bức tranh nghiên cứu*
    - #link(<a-compare>)[A1. Các paper khác nhau ở dữ liệu, backend, metric nào?]
    - #link(<a-whisper>)[A2. Whisper đã chịu nhiễu tốt, còn cần SE không?]
    - #link(<a-vic>)[A3. HuBERT-VIC học biểu diễn bền thế nào?]
    - #link(<a-oa>)[A4. Vì sao cộng lại tín hiệu nhiễu có thể giúp ASR?]
    - #link(<a-oa-table>)[A5. Conf-OA có hơn OA cố định? Vì sao wav2vec2 đổi dấu?]
    - #link(<a-multi>)[A6. Nhiều người nói: PixIT và SSA]
    - #link(<a-metrics>)[A7. Mỗi metric đo cái gì?]
    #v(3pt)
    *C. Nghiên cứu gần đây*
    - #link(<c-plus>)[C1. CleanMel+ thay đổi gì?]
    - #link(<c-huo>)[C2. Tăng cường hại nhận dạng ở biên độ hay pha?]
    #v(3pt)
    #box-note[#text(size: 11.5pt)[*Hỏi đáp ưu tiên:* #link(<d-clip>)[D6 ngưỡng cắt log-Mel] · #link(<b-models>)[B2 so sánh mô hình] · #link(<b-signal>)[B1 pha và Mel]]]
  ],
  text(size: 12pt)[
    *B. CleanMel (RQ1, RQ2)*
    - #link(<b-signal>)[B1. STFT, pha, Mel, log: pha đi đâu?]
    - #link(<b-models>)[B2. So sánh mô hình: WER, chất lượng, chi phí]
    - #link(<b-arch>)[B3. Kiến trúc kế thừa SpatialNet, kích thước tensor]
    - #link(<b-blocks>)[B4. Khối narrow-band và cross-band]
    - #link(<b-target>)[B5. Mapping và masking: hàm mục tiêu, ablation]
    - #link(<b-norm>)[B6. Chuẩn hóa offline/online, quy ước frontend]
    - #link(<b-paper>)[B7. Vocos, xử lý nhân quả, dữ liệu huấn luyện]
    #v(3pt)
    *D. Thực nghiệm của nhóm (RQ3, RQ4)*
    - #link(<d-protocol>)[D1. Protocol; vì sao câu sạch đã sai 22,2%?]
    - #link(<d-wer>)[D2. WER theo điều kiện và backend]
    - #link(<d-ckpt>)[D3. Checkpoint: S/L, mapping/masking]
    - #link(<d-mel>)[D4. Mel tốt hơn có đảm bảo nhận dạng tốt hơn?]
    - #link(<d-case>)[D5. Một ca giúp, một ca hại]
    - #link(<d-clip>)[D6. Ngưỡng cắt log-Mel lệch với ASR]
    - #link(<d-floor>)[D7. Chẩn đoán ngưỡng cắt: chi tiết]
    - #link(<d-motion>)[D8. Người nói di chuyển: protocol và phân rã]
  ],
)
#text(size: 10.5pt, fill: ink2)[Nhãn: #tag("paper") số liệu tác giả công bố · #tag("group") nhóm tự đo · #tag("diag") dùng tham chiếu sạch · #tag("hyp") chưa kiểm chứng]

== A1. Mỗi paper đo theo protocol riêng <a-compare>

#text(size: 11pt)[
#table(
  columns: (1.15fr, 1.5fr, 1.2fr, 1.7fr, 1.9fr),
  inset: 4.5pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Hướng · paper*], [*Dữ liệu đánh giá*], [*Backend*], [*Số liệu công bố*], [*Đánh đổi chính*]),
  [Dữ liệu lớn · Whisper], [LibriSpeech test-clean + nhiễu trắng, nhiễu quán], [Whisper (680.000 giờ)], [Đường WER theo SNR (Hình 5); hơn các mô hình LibriSpeech khi SNR < 10 dB], [rất đắt; khó tách lợi ích của từng yếu tố],
  [Dữ liệu lớn · Cohere Transcribe 2], [Far-field ASR Leaderboard], [Encoder FastConformer, đầu CTC phụ], [WER 8,13% (Bảng 17)], [không có ablation riêng cho nhiễu],
  [Biểu diễn bền · HuBERT-VIC], [LibriSpeech + MUSAN], [HuBERT, fine-tune CTC], [N-WER 5,6% (test-clean), 15,1% (test-other)], [tiền huấn luyện lại],
  [SE một kênh · ConvTasNet, FullSubNet, CMGAN, …], [CHiME-4 thật], [E-Branchformer (paper CleanMel)], [8 hệ thống cùng backend: 13,7–20,8% (chưa xử lý 13,1%)], [artifact làm hại ASR],
  [Phục hồi Mel · CleanMel], [CHiME-4, REVERB, RealMAN], [ESPnet, mỗi tập một ASR], [CHiME-4 thật: 13,1 → 7,7–9,8% (4 checkpoint)], [phải khớp frontend],
  [Kết hợp · Conf-OA], [VoiceBank, CHiME-4], [Whisper, Parakeet, wav2vec2], [CHiME-4 thật, Whisper: 6,48 → 15,75 (SE) → 5,86%], [phụ thuộc trọng số; thêm lượt ASR],
  [Nhiều người nói · PixIT · SSA], [AMI-SDM · CH109], [Whisper large-v2 · Parakeet], [cpWER 38,3 → 31,7% · 27,38 → 26,21%], [lỗi tách nguồn, lỗi xác định người nói],
)
]
#text(size: 11.5pt)[#tag("paper") *Không so sánh số giữa các dòng*: khác dữ liệu, backend và protocol. Chỉ so trong cùng một dòng, hoặc cùng một bảng (dòng SE waveform và CleanMel cùng Bảng VI).]
#back

== A2. SE giúp hay hại Whisper tùy điều kiện <a-whisper>

#split(
  [
    #image("assets/whisper-fig5.png", width: 100%, height: 255pt, fit: "contain")
    #fig-caption[Radford và cộng sự (2023), Hình 5: WER LibriSpeech test-clean theo SNR, nhiễu trắng (trái) và nhiễu quán (phải) #tag("paper")]
  ],
  [
    #text(size: 13pt)[
      *Paper:* mô hình huấn luyện trên LibriSpeech có WER tăng nhanh hơn Whisper khi SNR < 10 dB.

      *Nhóm đo* (84 câu, 28 người nói):
      - Nhiễu môi trường 0 dB: Whisper gốc 12,0%, ESPnet gốc 72,2%.
      - CleanMel qua Vocos *không* giúp Whisper: Vocos − gốc, gộp 4 điều kiện nhiễu, +1,1 điểm [−1,5; +3,7]; nhiễu trắng 0 dB +5,9 [2,6; 9,2].

      *Vậy vì sao vẫn nghiên cứu SE?*
      - ASR kém bền với nhiễu vẫn được lợi lớn (ở đây: ESPnet lệch miền, −37 điểm). Đổi lại, CleanMel-L tốn 128 GFLOPs/s.
      - Cần âm thanh sạch cho người nghe.
      - Giữ nguyên ASR cho phép đo riêng tác động của bước phục hồi.
    ]
  ],
  ratio: (1fr, 1.1fr),
)
#back

== A3. HuBERT-VIC: kéo biểu diễn nhiễu về bản sạch <a-vic>

#split(
  [
    #flow(([Câu sạch → *teacher* (đóng băng) → $Z$], [Câu nhiễu → *student* → $Z'$]), size: 12.5pt)
    #v(8pt)
    #text(size: 13pt)[$ cal(L)_"tot" = cal(L)_m + alpha cal(L)_"VIC" $ $ cal(L)_"VIC" = lambda s(Z, Z') + mu v(Z') + nu c(Z') $]
    #text(size: 13pt)[
      - *$s$ (invariance)*: MSE giữa $Z$ và $Z'$, kéo biểu diễn nhiễu về gần biểu diễn sạch.
      - *$v$ (variance)*: giữ độ lệch chuẩn từng chiều của $Z'$ đủ lớn, tránh sụp về hằng số.
      - *$c$ (covariance)*: giảm tương quan giữa các chiều, bớt dư thừa.
      - $cal(L)_m$: mất mát dự đoán khung bị che của HuBERT.
    ]
  ],
  [
    #text(size: 13pt)[
      *Dữ liệu:* LibriSpeech 960 giờ, nhiễu MUSAN (babble, nhạc, tự nhiên), SNR 5–10 dB khi tiền huấn luyện.

      *Kết quả* #tag("paper"): N-WER 5,6% (test-clean), 15,1% (test-other); cải thiện tương đối 23,3% và 13,2% so với HuBERT tiền huấn luyện trên dữ liệu nhiễu.

      *Khác với dữ liệu lớn:* cùng lượng dữ liệu, chỉ thêm ràng buộc lên thống kê của biểu diễn.

      *Khác với CleanMel:* không có frontend riêng; tính bền nằm trong mô hình, nên không đo được riêng phần "phục hồi".
    ]
  ],
)

#fig-caption[Ahn và cộng sự, Interspeech 2025, Mục 2.2 và Bảng 1 · N-WER là WER gộp theo protocol nhiễu của paper]
#back

== A4. Vì sao cộng lại tín hiệu nhiễu có thể giúp? <a-oa>

#split(
  [
    #text(size: 13pt)[
      $ z = w y + (1 - w) hat(x) $
      $y$: tín hiệu gốc, $hat(x)$: đầu ra SE. Trọng số $w$ giảm artifact của SE nhưng đưa nhiễu quay lại.

      Tách đầu ra SE thành ba phần (phép chiếu trực giao): thành phần đích $t$, nhiễu dư $N$, artifact $A$. Giữ $t$, thêm riêng $N$ hoặc $A$, rồi cân bằng năng lượng.

      *Kết quả:* khi cùng năng lượng với $A$, thêm artifact làm WER tăng hơn thêm nhiễu dư 3,64 điểm [2,79; 4,54]; ở mức năng lượng của $N$ thì chưa phân biệt được.
      Gợi ý vì sao cộng lại tín hiệu nhiễu có thể giúp: ở mức năng lượng đủ lớn, Whisper chịu nhiễu dư tốt hơn artifact.
    ]
    #v(2pt)
    #text(size: 11pt, fill: ink2)[Conf-OA: $w = c(y) / (c(y) + c(hat(x)))$, $c$ là độ tin cậy của ASR. Paper: CHiME-4 thật, Whisper 6,48 → 15,75 (SE) → 5,86% #tag("paper")]
  ],
  [
    #align(center)[#dsa-chart()]
    #fig-caption[Whisper-large-v3 · Speech Robust Bench 0 dB · 428 mẫu, 40 người nói · WER (%) · cần tham chiếu sạch #tag("diag")]
  ],
  ratio: (1fr, 1.2fr),
)
#back

== A5. Conf-OA không luôn hơn OA cố định <a-oa-table>

#text(size: 12.5pt)[
#table(
  columns: (2.3fr, 0.8fr, 1fr, 1.25fr, 0.85fr, 1.9fr),
  align: (left, right, right, right, right, right),
  inset: 5pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Bộ nhận dạng, lưới $w$*], [*Gốc*], [*SE*], [*OA cố định ($w$)*], [*Conf-OA*], [*Conf − cố định (điểm)*]),
  [Whisper-large-v3], [5,10], [5,79], [4,28 (0,5)], [4,24], [−0,04 [−0,16; +0,07]],
  [Whisper-small], [9,64], [9,42], [7,18 (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
  [wav2vec2, lưới thô (đặt trước)], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
  [wav2vec2, lưới mịn (sau khi xem test)], [26,49], [9,04], [7,93 (0,1)], [8,51], [+0,58 [+0,29; +0,85]],
)
]
#text(size: 12.5pt)[
  *Vì sao wav2vec2 đổi dấu?* wav2vec2 cần gần như toàn bộ tín hiệu tăng cường ($w$ nhỏ). Lưới thô ${0; "0,25"; ...}$ bỏ qua vùng $w approx "0,1"$, nên OA cố định bị đánh giá thấp. Khi làm mịn lưới sau khi xem test, OA cố định vượt Conf-OA. Kết luận phụ thuộc độ phân giải lưới, nên dòng 4 chỉ là đối chứng hậu nghiệm.

  *Nhất quán với Huo và cộng sự (#link(<c-huo>)[C2]):* cùng một SE, wav2vec2 đạt WER thấp nhất ở mức hiệu chỉnh biên độ mạnh ($alpha = "0,85"$), Whisper ở mức yếu ($alpha = "0,25"$). Đây là bằng chứng gián tiếp, chưa phải nguyên nhân đã chứng minh cho kết quả của nhóm. #tag("hyp")
]

#fig-caption[Speech Robust Bench test, WER (%) gộp 7 điều kiện, SE MossFormerGAN · $w$ chọn trên dev (13 người nói), chấm trên test (27 người nói khác) · KTC 95% theo người nói #tag("group")]
#back

== A6. Nhiều người nói: PixIT và SSA <a-multi>

#align(center)[
  #image("assets/multi-talker.svg", width: 100%, height: 200pt, fit: "contain")
]
#text(size: 13pt)[PixIT tách luồng rồi ghép theo người: cpWER 38,3% → 31,7% trên AMI-SDM (Whisper large-v2). SSA không tách waveform: đưa thông tin ai đang nói vào encoder, cpWER 26,21% so với 27,38% trên CH109. cpWER ghép bản chép theo người trước khi tính lỗi, nên *không so được* với WER một người nói.]

#fig-caption[Số liệu tác giả công bố (PixIT, Bảng 2; SSA, Bảng 5) #tag("paper")]
#back

== A7. Mỗi metric đo một tầng khác nhau <a-metrics>

#text(size: 12.5pt)[
#table(
  columns: (1fr, 2.6fr, 0.7fr, 2fr),
  inset: 5pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Metric*], [*Định nghĩa*], [*Tốt*], [*Đo tầng nào*]),
  [WER / CER], [(thay thế + xóa + chèn) / số từ (ký tự) tham chiếu, gộp trên cả tập], [↓], [bản chép, một người nói],
  [cpWER], [WER sau khi ghép bản chép với người nói theo hoán vị tốt nhất], [↓], [bản chép, nhiều người nói],
  [DER], [(báo nhầm + bỏ sót + nhầm người) / tổng thời lượng nói], [↓], [xác định ai nói lúc nào],
  [PESQ], [điểm chất lượng cảm nhận, cần tham chiếu sạch], [↑], [người nghe; nhóm chưa tính],
  [STOI], [độ dễ hiểu ước lượng từ tương quan đường bao], [↑], [người nghe],
  [Mel L1 (MAE)], [trung bình $|ln hat(X)_"mel" - ln X_"mel"|$, đã bỏ trung bình từng dải], [↓], [đặc trưng đưa vào ASR],
)
]
#text(size: 12.5pt)[Cải thiện ở tầng tín hiệu không bảo đảm cải thiện ở tầng bản chép: Huo và cộng sự thấy cả 6 bộ tăng cường đều tăng SI-SDR, PESQ, STOI trên VoiceBank, nhưng chỉ MossFormerGAN giảm WER của Whisper (#link(<c-huo>)[C2]).]
#back

== B1. Từ waveform đến log-Mel: pha đi đâu? <b-signal>

#split(
  [
    #text(size: 12.5pt)[
      $ y(t) = (s * h)(t) + n(t) $
      $h$: RIR (đường truyền thẳng $h_"dp"$ và phản xạ); $n$: tạp âm. *Đích*: Mel của $x = s * h_"dp"$, tức bỏ cả tạp âm lẫn phản xạ.

      Trong miền STFT (xấp xỉ hàm truyền tích chập):
      $ Y(f, t) approx S(f, t) * H(f, t) + N(f, t) $
      Tích chập theo thời gian thành tích chập *riêng từng tần số*: cơ sở của khối narrow-band.

      #table(columns: (auto, 1fr), inset: 4pt, stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        [STFT], [phức, 257 tần số tuyến tính × $T$ khung],
        [$|dot|^2$], [bỏ pha, còn công suất],
        [Bộ lọc Mel], [đổi *trục tần số*: 257 → 80 dải, cố định],
        [$ln max(dot, epsilon)$], [đổi *thang năng lượng*: nén dải động],
      )
    ]
  ],
  [
    #text(size: 12.5pt)[
      *Vì sao nhận pha?* Quan hệ tích chập trên chỉ đúng với hệ số phức; $|Y|$ không còn là tích chập của $|S|$ và $|H|$. Mạng xếp $[Re(Y), Im(Y)]$ thành 2 kênh thực rồi đưa qua T-Conv1d. Paper không có ablation dùng đầu vào chỉ biên độ.

      *Pha có tới đầu ra không?* Không. Đầu ra là log-Mel công suất; paper không ước lượng pha sạch. Cần waveform thì Vocos tự sinh hệ số STFT.

      *Vì sao giảm độ phân giải tần số lại giúp ASR?* Lập luận của tác giả: mạng chỉ phải đoán 80 giá trị mỗi khung, đúng những gì ASR dùng; loss kiểm định của mặt nạ giảm khi số tần số giảm (Hình 5, không đo WER). Bằng chứng WER chỉ có Bảng VI, chưa cô lập. Tác giả cho rằng điều này đúng với cross-band hơn narrow-band, có thể vì vậy lợi ích ở CHiME-4 (khử nhiễu) lớn hơn REVERB (khử vang).
    ]
  ],
)

#fig-caption[Shao và cộng sự (2025), Mục II, Pt. (1)–(2), Mục III-A và V-B #tag("paper")]
#back

== B2. So sánh ở mức mô hình (paper Bảng VI, X) <b-models>

#text(size: 10.5pt)[
#table(
  columns: (1.2fr, 1.45fr, 0.95fr, 0.95fr, 1fr, 0.6fr, 0.85fr),
  align: (left, left, left, left, left, right, right),
  inset: 4pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Mô hình*], [*Kiến trúc*], [*Miền xử lý*], [*Đầu ra*], [*Hàm mục tiêu*], [*WER*], [*Tham số · GFLOPs/s*]),
  [chưa xử lý], [—], [—], [—], [—], [13,1], [—],
  [ConvTasNet], [tích chập miền thời gian], [waveform], [waveform], [không nêu], [20,8], [5,0 M · 10],
  [FullSubNet], [LSTM toàn dải + dải con], [STFT tuyến tính], [STFT → waveform], [không nêu], [17,3], [14,6 M · 158],
  [SpatialNet-Mamba], [cross-band + narrow-band Mamba], [STFT tuyến tính], [STFT → waveform], [không nêu], [13,7], [1,7 M · 35],
  [CleanMel-S map / mask], [như trên, phần lớn ở miền Mel], [STFT → Mel ẩn], [log-Mel / mặt nạ Mel], [MAE log-Mel / MSE mặt nạ], [9,8 / 9,3], [2,5 M · 33],
  [CleanMel-L map / mask], [như trên, 16 lớp, $H = 144$], [STFT → Mel ẩn], [log-Mel / mặt nạ Mel], [như trên], [8,1 / 7,7], [7,2 M · 128],
  [Vocos (chỉ khi cần nghe)], [vocoder GAN], [Mel → STFT], [waveform], [GAN], [—], [\+13,2 M · \+3],
)
]
#v(-2pt)
#split(
  text(size: 11.5pt)[
    - WER: CHiME-4 thật, ASR E-Branchformer ESPnet huấn luyện sẵn, cùng backend cho mọi dòng #tag("paper").
    - Đưa thẳng log-Mel vào ASR chỉ tốn chi phí CleanMel; tạo lại waveform cộng thêm Vocos. Số GFLOPs/s là bản offline.
    - VoiceFixer cũng phục hồi Mel (26,4) nhưng dùng ASR huấn luyện lại riêng, nên không cùng backend.
  ],
  text(size: 11.5pt)[
    - Chất lượng nghe: Mel thắng baseline tuyến tính rõ ở DNSMOS, *không nhất quán* ở PESQ; tác giả cho rằng vocoder GAN làm giảm độ giống tín hiệu tham chiếu.
    - SpatialNet-Mamba → CleanMel-S đổi *cùng lúc* miền xử lý, đầu ra (bỏ tái tạo waveform) và cấu hình; paper quy lợi ích cho backbone narrow-band, miền Mel và cỡ mô hình. Tách được một phần: Bảng VIII (qua Vocos chỉ thêm 0,7–0,8 điểm), S → L (dung lượng), Hình 5 (miền, chỉ ở mức loss).
  ],
)
#fig-caption[Shao và cộng sự (2025), Mục V-A2, V-B, Bảng VI, VIII, X · không mô hình nào tốt nhất ở mọi metric và tập]
#back

== B3. Kiến trúc kế thừa SpatialNet <b-arch>

#image("assets/cleanmel-fig2.png", width: 100%, height: 165pt, fit: "contain")
#text(size: 12pt)[
  - *SpatialNet* (nhiều micro): cross-band học quan hệ giữa các kênh, ví dụ hiệu pha liên kênh. *Một micro* không có quan hệ đó, nên cross-band chuyển sang học mẫu phổ toàn dải.
  - Kích thước (ký hiệu Hình 2a): vào $F × (T × 2)$ → T-Conv1d: $F × T × H$ → cross-band xử lý $T × (F × H)$, narrow-band $F × (T × H)$ → bộ lọc Mel: $F → F_"mel"$ → Linear: $F_"mel" × T × 1$. Với STFT 512 điểm, $F = 257$ (suy ra, paper không ghi); $F_"mel" = 80$. Ở miền tuyến tính, cross-band nén kênh ẩn (ví dụ $H\/12$) trước F-Linear.
  - *Vì sao khối ở cả hai miền?* Tích chập narrow-band chỉ đúng ở độ phân giải tuyến tính, nên một cặp khối khai thác chi tiết đó trước khi gộp; sau bộ lọc Mel, cross-band rẻ hơn ($F^2 → F_"mel"^2$) và dễ học hơn (Mục III-B).
  - Offline S: 8 lớp, $H = 96$, 2,5 M tham số; offline L: 16 lớp, $H = 144$, 7,2 M; online S: 16 lớp, $H = 96$, 2,7 M.
]

#fig-caption[Shao và cộng sự (2025), Hình 2a, Mục III-B, Bảng III #tag("paper")]
#back

== B4. Khối narrow-band và cross-band <b-blocks>

#grid(columns: (1fr, 1.15fr), column-gutter: 18pt, align: top,
  [
    #image("assets/cleanmel-fig2b.png", width: 100%, height: 112pt, fit: "contain")
    #text(size: 12pt)[
      *Narrow-band* · mỗi tần số $f$ là một chuỗi $T$ vector $H$ chiều; mọi tần số dùng chung trọng số.
      - Online: chỉ Mamba xuôi, nên nhân quả.
      - Offline: Mamba xuôi và ngược, lấy trung bình (nét đứt).
      - Hợp với vang (tích chập theo thời gian ở từng tần số) và với tính dừng của tạp âm.
    ]
  ],
  [
    #image("assets/cleanmel-fig2c.png", width: 100%, height: 112pt, fit: "contain")
    #text(size: 12pt)[
      *Cross-band* · mỗi khung $t$ là một chuỗi $F$ vector $H$ chiều.
      - F-GConv1d: tích chập nhóm dọc trục tần số, nối các dải lân cận.
      - F-Linear: phép chiếu tuyến tính qua *mọi* tần số, học mẫu toàn dải như chuỗi họa âm.
      - Từng khung xử lý độc lập: không thấy mẫu phổ đổi theo thời gian. CleanMel+ nhắm vào chỗ này (#link(<c-plus>)[C1]).
    ]
  ],
)
#text(size: 11.5pt, fill: ink2)[Hai khối xen kẽ nên mỗi khối nhận đầu ra của khối kia. Paper không có ablation bỏ riêng một khối; vai trò trên là trực giác thiết kế của tác giả.]

#fig-caption[Shao và cộng sự (2025), Hình 2b–c, Mục III-B #tag("paper")]
#back

== B5. Mapping đoán giá trị, masking đoán hệ số <b-target>

#split(
  [
    #text(size: 13pt)[
      *Mapping* · đoán thẳng log-Mel sạch
      $ cal(L)_"MAE" = 1/(F_"mel" T) sum_(f,t) |hat(X)_"logmel"(f,t) - X_"logmel"(f,t)| $
      Có thể tạo năng lượng ở ô bị nhiễu che, nhưng cũng có thể bịa.

      *Masking* · đoán mặt nạ trong $[0, 1]$
      $ M(f,t) = min(sqrt(X_"mel"(f,t) / Y_"mel"(f,t)), 1) $
      $ cal(L)_"MRM" = 1/(F_"mel" T) sum_(f,t) (M(f,t) - hat(M)(f,t))^2 $
      $ hat(X)_"logmel" = ln(max(hat(M)^2 Y_"mel", epsilon)) $
      Chỉ được co tín hiệu nhiễu, không thêm năng lượng.
    ]
  ],
  [
    #text(size: 13pt)[
      *Paper* #tag("paper"): masking tốt hơn trên CHiME-4 thật (L: 7,7 so với 8,1) và RealMAN (14,4 so với 14,9), nhưng kém hơn trên REVERB thật xa (3,6 so với 3,3).

      *Nhóm đo* (ESPnet REVERB, checkpoint công bố) #tag("group"):
      - Nhiễu môi trường 0 dB: L-mask − L-map = −0,3 điểm [−2,7; +1,8].
      - −5 dB: +3,4 điểm [0,1; 6,9], masking *kém hơn*.
      - Sai số Mel L1 hai cách chênh ≤ 0,03.

      Ở −5 dB, lời nói bị che nhiều hơn; mặt nạ không thể thêm năng lượng cho các ô đó. Đây là giả thuyết, nhóm chưa kiểm chứng. #tag("hyp")

      Cả hai mục tiêu đều không tối ưu trực tiếp WER.
    ]
  ],
)

#fig-caption[Shao và cộng sự (2025), Pt. (3)–(7) · chi tiết checkpoint ở #link(<d-ckpt>)[D3]]
#back

== B6. Chuẩn hóa và ngưỡng cắt theo từng frontend <b-norm>

#text(size: 12pt)[
#table(
  columns: (1.3fr, 1fr, 0.7fr, 0.6fr, 1.6fr, 1.6fr),
  inset: 5pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Thành phần*], [*STFT (n_fft / hop)*], [*Mel*], [*log*], [*Ngưỡng cắt*], [*Chuẩn hóa mức*]),
  [CleanMel offline], [512 / 128], [80], [ln], [$10^(-5)$ sau chuẩn hóa đỉnh], [gain ngẫu nhiên −1…−6 dBFS khi huấn luyện, cùng gain cho đích],
  [CleanMel online], [512 / 256], [80], [ln], [$10^(-4)$], [chia cho $mu(t)$ đệ quy, trả gain trước iSTFT],
  [ESPnet REVERB], [512 / 128], [80], [ln], [$10^(-10)$ trên tín hiệu gốc], [trừ trung bình theo câu],
  [Whisper-large-v3], [400 / 160], [128], [log10], [$10^(-10)$ và đỉnh câu − 8], [co giãn cố định],
)
]
#text(size: 12.5pt)[
  - $mu(t) = alpha mu(t - 1) + (1 - alpha) 1/F sum_f |Y(f,t)|$: chuẩn hóa online theo biên độ trung bình chạy.
  - Gain toàn cục bị chuẩn hóa theo câu triệt tiêu; ngưỡng cắt tuyệt đối thì không. Whisper cắt *tương đối* theo đỉnh câu nên không phụ thuộc gain. Paper Bảng VII: log-Mel sạch cắt ở $10^(-5)$ thay vì $10^(-10)$ gần như không đổi WER trên câu sạch CHiME-4 (3,11 → 3,16); nhóm kiểm lại ở #link(<d-clip>)[D6].
  - Online CleanMel có hop 256, không đưa thẳng được vào ASR hop 128. Whisper khác STFT, số dải và log nên không nhận thẳng log-Mel của CleanMel.
]

#fig-caption[Shao và cộng sự (2025), Mục III-D #tag("paper") · ESPnet, Whisper: cấu hình frontend trong mã nguồn công bố]
#back

== B7. Vocos, xử lý nhân quả và dữ liệu <b-paper>

#split(
  [
    #text(size: 13pt)[
      *Vocos* (vocoder GAN, sinh hệ số STFT rồi iSTFT):
      - Đổi Mel biên độ thành Mel công suất cho khớp CleanMel và ASR.
      - Online: thay tích chập không nhân quả bằng nhân quả; giảm chồng khung STFT từ 75% xuống 50%.

      *Dữ liệu huấn luyện:* khoảng 200 giờ mỗi ngôn ngữ. Tiếng Anh: EARS, VoiceBank, DNS I; tiếng Trung: AISHELL-I, AISHELL-II, THCHS30. RIR đo thật; nhiễu DNS và RealMAN; SNR −5 đến 20 dB.
    ]
  ],
  [
    #text(size: 12.5pt)[
      #table(
        columns: (1.6fr, 1fr, 1fr, 1fr),
        align: (left, right, right, right),
        inset: 5pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*WER / CER (%)*], [*CHiME-4 thật*], [*REVERB thật xa*], [*RealMAN tĩnh*]),
        [chưa xử lý], [13,1], [6,3], [20,1],
        [CMGAN (SE waveform)], [14,7], [5,6], [21,0],
        [SpatialNet-Mamba (STFT tuyến tính)], [13,7], [4,9], [16,5],
        [CleanMel-L-map], [8,1], [3,3], [14,9],
        [CleanMel-L-mask], [7,7], [3,6], [14,4],
      )
    ]
    #text(size: 12pt)[Qua vocoder làm WER tăng nhẹ: CHiME-4 L-mask 9,6/7,7 → 10,2/8,4 (mô phỏng/thật, Bảng VIII).]
  ],
)

#fig-caption[Shao và cộng sự (2025), Mục III-C, IV-A, Bảng VI, VIII · ASR huấn luyện sẵn của ESPnet: CHiME-4 E-Branchformer, REVERB Transformer, RealMAN WenetSpeech Conformer #tag("paper") · không so với WER của nhóm vì khác protocol]
#back

== C1. CleanMel+: cross-band học cả chiều thời gian <c-plus>

#split(
  [
    #text(size: 13.5pt)[
      *Giới hạn của CleanMel:* phép chiếu tuyến tính theo tần số xử lý *từng khung độc lập*. Nó học được mẫu phổ toàn dải trong một khung, nhưng không học mẫu đó *diễn biến* qua các khung.

      *CleanMel+:* thay phép chiếu này bằng *Full-band Mamba*, mô hình hóa chuỗi các mẫu phổ toàn dải theo thời gian, kèm hệ số mở rộng chiều ẩn.

      *Tác giả báo trên trang demo*, chưa bình duyệt: CHiME-4 thật L 8,1 → 7,0, nhưng REVERB thật xa kém hơn (3,3 → 3,6).
    ]
  ],
  [
    #text(size: 13.5pt)[
      *Trạng thái:* README ghi mã huấn luyện và demo "sẽ công bố sau". Nhóm chưa chạy được CleanMel+ và không dùng số chưa công bố chính thức.

      *Liên hệ với thí nghiệm di chuyển:* khi người nói di chuyển, mẫu phổ do phản xạ tạo ra đổi theo thời gian. Mô hình hóa diễn biến toàn dải *có thể* giúp ở đây. #tag("hyp")

      Đây chỉ là giả thuyết cho hướng tiếp theo; nhóm không khẳng định CleanMel+ giải quyết được chuyển động.
    ]
  ],
)

#fig-caption[CleanMel+ (Audio-WestlakeU), tóm tắt và trang demo · mã nguồn: phép chiếu là CleanMelLayer.full trong model/arch/cleanmel.py của CleanMel]
#back

== C2. Mỗi ASR cần mức hiệu chỉnh khác nhau <c-huo>

#split(
  [
    #text(size: 13pt)[
      $ M_(alpha, gamma) = A^alpha e^(j gamma φ) $
      Giữ SE và ASR đóng băng; chỉ điều chỉnh mặt nạ STFT $M = A e^(j φ)$ lúc suy luận. $alpha$: mức hiệu chỉnh biên độ, $gamma$: mức hiệu chỉnh pha ước lượng. $(0, 0)$ là tín hiệu nhiễu, $(1, 1)$ là đầu ra SE gốc.
      - Hiệu chỉnh pha *không* cho cải thiện WER nhất quán.
      - Biên độ: WER tối ưu ở các $alpha$ khác nhau cho từng ASR.
    ]
  ],
  [
    #text(size: 12.5pt)[
      #table(
        columns: (1.35fr, 0.95fr, 0.5fr, 1.75fr),
        align: (left, left, right, right),
        inset: 5pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*SE*], [*ASR*], [*$alpha^*$*], [*WER: (0,0) → tốt nhất → (1,0)*]),
        [FRCRN], [wav2vec2], [0,85], [17,13 → 10,20 → 10,42],
        [FRCRN], [Whisper], [0,25], [6,44 → 5,57 → 6,46],
        [MossFormerGAN], [wav2vec2], [0,60], [17,15 → 9,43 → 9,56],
        [MossFormerGAN], [Whisper], [0,30], [6,50 → 5,27 → 5,69],
      )
    ]
    #text(size: 11.5pt, fill: ink2)["Tốt nhất" là cực tiểu trên lưới, chọn sau khi xem kết quả; paper nói rõ đây không phải cấu hình triển khai.]
  ],
)
#text(size: 12.5pt)[Cách chỉnh biên độ và pha này khác OA và CleanMel; đây là thêm bằng chứng rằng lợi ích của SE phụ thuộc backend.]

#fig-caption[Huo và cộng sự (2026), Bảng 1 và 3, VoiceBank-DEMAND #tag("paper")]
#back

== D1. Protocol; vì sao câu sạch đã sai 22,2%? <d-protocol>

#split(
  [
    #text(size: 12.5pt)[
      - *Dữ liệu:* LibriSpeech test-clean, 84 câu test của 28 người nói (3 câu/người, 4–10 s), 1.513 từ tham chiếu mỗi ô. 12 người nói khác làm tập dev, chỉ giải mã bằng Whisper để kiểm tra.
      - *Nhiễu:* nhiễu trắng 0 dB, MS-SNSD 10/0/−5 dB (−5 dB vượt dải của Speech Robust Bench), RIR đo thật RWCP.
      - *Phục hồi:* CleanMel offline L-map; ablation dùng S-map, L-mask, S-mask công bố sẵn.
      - *ASR:* ESPnet REVERB Transformer + LM ký tự (beam 20); Whisper-large-v3 (giải mã tham lam). Whisper chỉ đi qua waveform.
      - *Thống kê:* WER gộp = tổng lỗi / tổng từ; bootstrap ghép cặp theo người nói 10.000 lần.
      - *VoiceBank-DEMAND:* 48 cặp nhưng chỉ 2 người nói, KTC chỉ mô tả.
    ]
  ],
  [
    #text(size: 12.5pt)[
      *Vì sao câu sạch đã sai 22,2%?* #tag("hyp") ESPnet REVERB huấn luyện trên tiếng đọc kiểu WSJ, khác LibriSpeech về từ vựng và người đọc; nhóm chưa phân tích lỗi để kiểm chứng. Đây là mức lỗi nền do lệch miền, nên *chỉ so sánh tương đối* với cùng bộ nhận dạng.

      Hai số "sạch" khác nhau: 22,2% (84 câu, bảng chính) và 23,6% (28 câu, một câu mỗi người nói, thí nghiệm ngưỡng cắt).

      *Rủi ro trùng dữ liệu:* CleanMel huấn luyện với toàn bộ RIR RWCP (paper Bảng II), chính bộ RIR của điều kiện vang; nhiễu MS-SNSD và tiếng LibriSpeech chưa kiểm tra trùng với dữ liệu DNS.

      *Không làm:* fine-tune ASR trên log-Mel phục hồi (paper Bảng IX có làm), PESQ, online CleanMel (hop 256 không khớp ASR hop 128), CleanMel+ (chưa công bố).
    ]
  ],
)
#tag("group") #back

== D2. WER theo điều kiện và backend <d-wer>

#text(size: 12.5pt)[
#table(
  columns: (1.5fr, 1fr, 1fr, 1fr, 1fr, 1.1fr),
  align: (left, right, right, right, right, right),
  inset: 5pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Điều kiện*], text(fill: c-raw)[*ESPnet gốc*], text(fill: c-mel)[*Mel trực tiếp*], text(fill: c-voc)[*Qua Vocos*], text(fill: c-raw)[*Whisper gốc*], text(fill: c-voc)[*Whisper qua Vocos*]),
  [Sạch], [22,2], [22,4], [21,7], [1,6], [1,7],
  [Nhiễu trắng 0 dB], [76,2], [45,5], [45,8], [10,0], [15,9],
  [Môi trường 10 dB], [42,6], [22,9], [23,5], [2,0], [1,5],
  [Môi trường 0 dB], [72,2], [35,2], [36,2], [12,0], [10,0],
  [Môi trường −5 dB], [97,0], [49,0], [51,0], [22,7], [23,4],
  [Vang RWCP], [23,7], [22,2], [22,8], [1,5], [1,5],
)
]
#text(size: 12.5pt)[
  - ESPnet, Mel trực tiếp − gốc: −19,6 (10 dB), −37,0 (0 dB), −48,0 (−5 dB), −1,5 (vang) điểm, KTC đều loại trừ 0. Vang RWCP chỉ làm ESPnet tăng 1,5 điểm so với câu sạch, nên điều kiện này gần như không kiểm tra khả năng khử vang.
  - Qua Vocos − Mel trực tiếp, gộp 4 điều kiện nhiễu: +1,0 điểm [−0,0; +2,0]. Vocos trên log-Mel *sạch* gần như không đổi WER (+0,1 điểm), nhưng trên log-Mel phục hồi ESPnet chưa phân biệt được hai đường. Tiếng Trung thu thật (WenetSpeech Conformer, 80 câu, không rõ người nói nên KTC theo câu, chỉ mô tả; chưa kiểm tra trùng dữ liệu huấn luyện): CER 12,6 → 7,3 (Mel trực tiếp) → 8,9 (Vocos); Vocos − Mel +1,6 [0,8; 2,5].
  - Theo loại nhiễu: nhiễu máy móc, nhiễu dừng được phục hồi tốt (Mel trực tiếp 24–37%); nhiễu là tiếng nói vẫn khó (Neighbor 70%, AirportAnnouncements 48%).
  - Whisper qua Vocos, gộp 4 điều kiện nhiễu: +1,1 điểm [−1,5; +3,7]; nhiễu trắng 0 dB +5,9 [2,6; 9,2].
]

#fig-caption[WER (%) · 84 câu, 28 người nói, 1.513 từ mỗi ô #tag("group")]
#back

== D3. Bản L hơn bản S rõ nhất ở −5 dB <d-ckpt>

#split(
  [
    #text(size: 13pt)[
      #table(
        columns: (1.2fr, 1fr, 1fr),
        align: (left, right, right),
        inset: 6pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*Checkpoint*], [*Môi trường 0 dB*], [*Môi trường −5 dB*]),
        [Gốc (không phục hồi)], [72,2], [97,0],
        [L-map (chính)], [35,2], [49,0],
        [S-map], [38,4], [56,9],
        [L-mask], [34,8], [52,4],
        [S-mask], [37,5], [57,1],
      )
    ]
    #fig-caption[WER (%) · ESPnet REVERB, log-Mel trực tiếp · 84 câu #tag("group")]
  ],
  [
    #text(size: 13pt)[
      Hiệu ghép cặp so với L-map (điểm):
      - S-map: +3,2 [0,6; 5,7] ở 0 dB; +7,9 [4,6; 11,4] ở −5 dB.
      - L-mask: −0,3 [−2,7; +1,8] ở 0 dB; +3,4 [0,1; 6,9] ở −5 dB.
      - S-mask − S-map: −0,9 [−3,8; +2,1] và +0,2 [−3,2; +3,8].

      Hướng S → L giống paper. Paper báo masking hơn mapping trên CHiME-4 và RealMAN, nhưng kém hơn trên REVERB thật xa (3,6 so với 3,3). Nhóm không thấy masking hơn, có thể vì ASR khác: ASR của paper huấn luyện trong miền benchmark.

      Đây là ablation trên *checkpoint đã công bố*. Nhóm chưa huấn luyện lại để bỏ riêng narrow-band hoặc cross-band.
    ]
  ],
)
#back

== D4. Mel gần bản sạch chưa chắc chép đúng hơn <d-mel>

#split(
  [
    #text(size: 12.5pt)[
      #table(
        columns: (1.3fr, 1fr, 1fr),
        align: (left, right, right),
        inset: 5pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*Điều kiện*], [*Mel đầu vào*], [*Mel phục hồi*]),
        [Môi trường 0 dB], [1,738], [0,645],
        [Môi trường −5 dB], [1,935], [0,983],
        [Nhiễu trắng 0 dB], [2,026], [0,776],
        [Vang RWCP], [0,744], [0,417],
      )
    ]
    #fig-caption[Mel L1 (nat) so với log-Mel sạch, đã bỏ trung bình từng dải · 84 câu #tag("diag")]
  ],
  [
    #text(size: 12.5pt)[
      - CleanMel giảm 44–63% sai số Mel ở bốn điều kiện trong bảng (VoiceBank nhiễu: 74%).
      - Nhưng trong cùng một điều kiện, tương quan hạng giữa sai số Mel và WER từng câu chỉ 0,29 [0,15; 0,41] (ESPnet, Mel trực tiếp), không rõ hơn tín hiệu nhiễu (0,23).
      - Ví dụ vang RWCP: sai số Mel giảm 4% nhưng số lỗi tăng từ 3 lên 7 trên 21 từ (#link(<d-case>)[D5]).
      - Nhiễu có lời nói (Neighbor, thông báo sân bay) còn sai số Mel cao: 1,85 → 1,48; Whisper có thể chép nhầm lời nói nền.

      Sai số L1 đo mọi ô như nhau; ASR thì nhạy với một số vùng thời gian–tần số hơn vùng khác.
    ]
  ],
)
#back

== D5. Một ca CleanMel giúp, một ca CleanMel hại <d-case>

#text(size: 12pt)[*Tiếng máy lạnh 0 dB* · tham chiếu: «whatever lord chelford said miss brandon received it very graciously and even with a momentary smile»]
#grid(columns: (1fr, 1fr, 1fr), column-gutter: 8pt,
  [#image("assets/cleanmel-case-raw.png", width: 100%) #text(size: 10.5pt)[#text(fill: c-raw, weight: "bold")[Gốc · 8/16 lỗi] \ #err[but other large children] said #err[mr.] brandon received #err[a] very #err[preciously] and even with #err[the] momentary smile]],
  [#image("assets/cleanmel-case-direct.png", width: 100%) #text(size: 10.5pt)[#text(fill: c-mel, weight: "bold")[Mel trực tiếp · 4/16 lỗi] \ whatever #err[your children] said #err[ms.] brandon received #err[a] very graciously and even with a momentary smile]],
  [#image("assets/cleanmel-case-voc.png", width: 100%) #text(size: 10.5pt)[#text(fill: c-voc, weight: "bold")[Qua Vocos · 4/16 lỗi] \ cùng bản chép với Mel trực tiếp]],
)
#v(2pt)
#text(size: 12pt)[*Vang RWCP* · tham chiếu: «but suppose you said i'm fond of writing my people always say my letters home are good enough for punch» \
#text(fill: c-raw, weight: "bold")[Gốc · 3/21]: but suppose #err[he] said i'm #err[thought] of writing … home are good enough #err[or] punch \
#text(fill: c-mel, weight: "bold")[Mel trực tiếp · 7/21]: but suppose #err[he] said i'm #err[going to bring] my people always say my letters #err[were] good enough #err[or] punch (thiếu «are»)]

#fig-caption[ESPnet REVERB · log-Mel cùng thang màu · lỗi tô đỏ · ca được chọn để minh họa, có trong demo #tag("group")]
#back

== D6. Ngưỡng cắt lệch hại VoiceBank yên tĩnh <d-clip>

// Slide hỏi đáp ưu tiên. Ý chính: CleanMel cắt log-Mel ở 10 mũ trừ 5, ESPnet ở 10 mũ trừ 10. Nhóm giữ nguyên câu sạch,
// STFT, Mel và gain, chỉ đổi ngưỡng. VoiceBank yên tĩnh: WER tăng 4,4 điểm; đặt lại 10 mũ trừ 10 thì bản chép trùng từng từ với frontend gốc.
// LibriSpeech chỉ 27% ô ở sàn nên WER không đổi; paper cũng thấy gần như không đổi trên câu sạch CHiME-4 và REVERB.
#let c-native = rgb("#8f8f8f")
#let c-e5 = rgb("#d08a1e")
#let c-e10 = rgb("#c9c2b4")
#grid(columns: (auto, 1fr), column-gutter: 22pt, align: top,
  [
    #{
      let w = 300pt
      let h = w * 630 / 1133
      overlay("assets/cleanmel-fig1.png", w, h,
        (0.12, 0.60, callout[≈40% ô bị cắt ở $ln(10^(-5))$]),
      )
    }
    #block(width: 300pt)[#fig-caption[Shao và cộng sự (2025), Hình 1: ngưỡng $10^(-10)$ (trên) và $10^(-5)$ (dưới) #tag("paper")]]
    #block(width: 300pt)[#box-note[#text(size: 11pt)[*Vì sao?* #tag("hyp") Chuẩn hóa trung bình theo câu triệt tiêu gain: $ln(g X) - overline(ln(g X)) = ln X - overline(ln X)$. Phép cắt thì không: khi $g X < epsilon$, $ln max(g X, epsilon) = ln epsilon$ bất kể $X$. Ô nằm ở sàn làm lệch trung bình và độ trải của từng dải. Bản ghi VoiceBank yên tĩnh: 41% ô Mel sạch nằm ở sàn, LibriSpeech 27%.]]]
  ],
  [
    #text(size: 12pt, fill: ink2)[WER (%) trên câu *sạch* · thấp hơn là tốt]
    #ci-bars(
      (
        ([LibriSpeech · 28 câu], (
          (23.6, "23,6", c-native, 19.3, 28.2, none), (23.2, "23,2", c-e5, 18.7, 28.1, none), (23.6, "23,6", c-e10, 19.3, 28.2, none))),
        ([VoiceBank · 24 câu], (
          (18.7, "18,7", c-native, 12.0, 25.1, none), (23.1, "23,1", c-e5, 15.9, 30.1, none), (18.7, "18,7", c-e10, 12.0, 25.1, none))),
      ),
      ymax: 32.0, h: 90pt, bw: 40pt, g: 7pt, gg: 34pt, vsize: 13pt,
    )
    #v(-14pt)
    #legend((([frontend ESPnet], c-native), ([$epsilon = 10^(-5)$], c-e5), ([$epsilon = 10^(-10)$], c-e10)))
    #v(2pt)
    #text(size: 12pt)[Chỉ đổi $epsilon$; giữ câu, STFT, Mel, gain. VoiceBank: *+4,4 điểm* [1,5; 7,8]; $epsilon = 10^(-10)$ cho bản chép trùng từng từ với frontend gốc. LibriSpeech: −0,4 [−2,0; +1,1].]
    #v(1pt)
    #text(size: 11.5pt)[Paper Bảng VII (câu sạch CHiME-4 / REVERB): $10^(-10)$ → $10^(-5)$ cho WER 3,11 → 3,16 và 3,39 → 3,39 #tag("paper").]

    #tag("diag") #text(size: 10.5pt, fill: ink2)[VoiceBank chỉ có 2 người nói: KTC chỉ mô tả.] #goto((<d-floor>, [D7]), (<b-norm>, [B6]))
  ],
)

#back

== D7. Chẩn đoán ngưỡng cắt: chỉ đổi $epsilon$ <d-floor>

#split(
  [
    #text(size: 12.5pt)[
      #table(
        columns: (2fr, 1fr, 1fr),
        align: (left, right, right),
        inset: 5pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*Câu sạch → ESPnet*], [*LibriSpeech*], [*VoiceBank*]),
        [Frontend gốc của ESPnet], [23,6], [18,7],
        [Quy ước CleanMel, $epsilon = 10^(-5)$], [23,2], [23,1],
        [Quy ước CleanMel, $epsilon = 10^(-10)$], [23,6], [18,7],
        [Hiệu $10^(-5)$ − gốc (điểm)], [−0,4 [−2,0; +1,1]], [+4,4 [1,5; 7,8]],
        [% ô Mel sạch ở sàn], [27%], [41%],
      )
    ]
    #fig-caption[WER (%) · LibriSpeech 28 câu (1 câu/người nói), VoiceBank 24 câu · cùng STFT, Mel, gain −3 dBFS #tag("diag")]
  ],
  [
    #text(size: 12.5pt)[
      - $epsilon = 10^(-10)$ cho bản chép *giống từng từ* frontend gốc ở cả hai tập: STFT, Mel, log của hai bên đã khớp; khác biệt đo được duy nhất là ngưỡng cắt.
      - VoiceBank yên tĩnh trong khoảng lặng nên nhiều ô rơi xuống sàn hơn.
      - Đưa câu VoiceBank sạch qua CleanMel làm WER tăng 7,0 điểm [3,3; 11,0] (48 câu). Chỉ riêng quy ước đặc trưng, chưa qua mạng, đã chiếm +5,6 [2,2; 9,6].

      Paper chọn $epsilon$ lớn vì cho rằng ô năng lượng rất thấp ít thông tin cho ASR và vocoder, dù ASR của paper cắt ở $10^(-10)$; paper Bảng VII thấy gần như không đổi WER trên câu sạch CHiME-4 (3,11 → 3,16). Kết quả này cho thấy nhận định đó phụ thuộc ASR và loại bản ghi. *Không kết luận* rằng đổi $epsilon$ sửa được toàn bộ lỗi sau phục hồi.

      Hướng thử: cắt lại log-Mel phục hồi theo ngưỡng của ASR, hoặc fine-tune ASR trên log-Mel phục hồi. #tag("hyp")
    ]
  ],
)
#back

== D8. Di chuyển: protocol và phân rã mức giảm <d-motion>

#split(
  [
    #text(size: 12pt)[
      #table(
        columns: (1.2fr, 0.7fr, 0.9fr, 0.9fr, 0.9fr),
        align: (left, right, right, right, right),
        inset: 4.5pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*Điều kiện*], [*m/s*], [*Gốc*], [*Mel*], [*Mức giảm*]),
        [Chỉ vang], [0], [35,29], [22,93], [12,36],
        [], [0,5], [35,23], [23,79], [11,43],
        [], [1,5], [35,16], [24,06], [11,10],
        [Vang + nhiễu 0 dB], [0], [92,27], [41,44], [50,83],
        [], [0,5], [89,36], [45,60], [43,75],
        [], [1,5], [90,22], [43,16], [47,06],
      )
    ]
    #text(size: 11.5pt)[Ở 0,5 m/s có nhiễu: WER gốc *giảm* 2,91 điểm, WER Mel *tăng* 4,16 điểm; cả hai cùng làm mức giảm nhỏ đi 7,07 điểm.]
  ],
  [
    #text(size: 12pt)[
      *Protocol:* 84 câu × 3 tốc độ × 2 điều kiện = 504 cặp (gốc, Mel trực tiếp). Quỹ đạo tròn quanh micro, góc giữa câu ngẫu nhiên có seed, dùng chung cho cả ba tốc độ. Chuẩn hóa RMS để cùng mẫu nhiễu và cùng mức nhiễu ở mọi tốc độ.

      *Kiểm tra đầu vào:* SNR đo lại lệch < $5 times 10^(-8)$ dB; DRR trong cùng câu giữa ba tốc độ lệch trung vị 0,31 dB, tối đa 1,17 dB.

      *Vì sao mức giảm ở 0,5 m/s nhỏ hơn ở 1,5 m/s?* Chưa xác định; cả phía gốc lẫn phía Mel cùng đóng góp (bảng trái). Ở 1,5 m/s một câu đi gần trọn vòng, ở 0,5 m/s khoảng 1/3 vòng, nên phản xạ biến đổi theo hai kiểu khác nhau. Ba tốc độ, một phòng chưa đủ để tách nguyên nhân. #tag("hyp")

      *Giới hạn:* không có chuyển động hướng tâm, đổi hướng phát âm, phản xạ bậc cao hay đuôi vang thay đổi. Không quy nguyên nhân cho khối cross-band. Kiểm chứng ngoài: RealMAN có ghi âm nguồn di chuyển.
    ]
  ],
)

#fig-caption[WER (%) · ESPnet REVERB · 28 người nói, 1.513 từ mỗi ô · KTC ở slide chính #tag("group")]
#back
