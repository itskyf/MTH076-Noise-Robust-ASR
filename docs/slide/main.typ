#import "@preview/calmly-touying:0.2.0": *
#import "@preview/touying:0.6.1": config-common, config-page
#import "../metadata.typ": report-title, members, submission-date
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
    title: report-title,
    subtitle: [Đồ án cuối kỳ · MTH076 · Nhóm 6],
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

#let fig-text(l, r) = grid(columns: (1.7fr, 1fr), column-gutter: 14pt, l, r)
#let split(l, r, ratio: (1fr, 1fr)) = grid(columns: ratio, column-gutter: 16pt, l, r)
#let box-note(body, fill: rgb("#f6ecd9")) = block(fill: fill, inset: 9pt, radius: 3pt, width: 100%, body)

== Lọc nhiễu trước khi nhận dạng có luôn giúp?

#split(
  [
    #text(size: 17pt)[
      - ASR ngoài đời thường phải chạy trong quán ăn, phòng họp, qua micro đặt xa.
      - Cách quen thuộc là đặt bộ *tăng cường tiếng nói (SE)* trước ASR.
      - Nhưng SE được tối ưu để *nghe rõ*, không phải để *chép đúng*.
    ]
    #v(8pt)
    #box-note[#text(size: 16pt)[*Câu hỏi:* vì sao SE có thể làm ASR sai nhiều hơn, cộng lại một phần tín hiệu gốc giúp đến đâu, và chọn trọng số theo từng câu bằng confidence có hơn một trọng số cố định không?]]
  ],
  [
    #text(size: 16pt)[
      *Nội dung*
      + Bối cảnh và tổng quan
      + Vấn đề và phương pháp
      + Thực nghiệm
      + Demo
      + Phân tích và đề xuất
    ]
  ],
  ratio: (1.5fr, 1fr),
)

== 1 · Nhiễu là mọi thứ micro thu được ngoài lời cần chép

#grid(columns: (auto, 1fr), column-gutter: 18pt, align: horizon,
  text(size: 16pt)[$ y = underbrace(h * s, "vang") + underbrace(sum_k g_k * v_k, "người nói khác") + underbrace(n, "tạp âm") $],
  text(size: 14pt)[$y$: tín hiệu micro thu được \ $s$: lời sạch của người nói đích \ $*$: phép tích chập],
)
#split(
  image("../assets/acoustic-conditions.png", width: 100%,
    alt: "Bốn phổ của cùng câu đọc khi sạch, pha tạp âm, thêm vang và thêm người nói."),
  text(size: 14pt)[
    *Tạp âm* $n$: quạt, xe, nhạc, quán ồn; cộng thẳng vào lời nói và che mất âm. Đo bằng SNR.
    #v(4pt)
    *Vang* $h$: phản xạ trễ của chính lời nói, làm nhòe ranh giới âm. Đo bằng RT60.
    #v(4pt)
    *Người nói khác* $v_k$: lời rõ, cùng dải phổ; dễ chép đúng nhưng gán nhầm người. Đo bằng SIR.
  ],
  ratio: (1.75fr, 1fr),
)

== 1 · Sáu hướng nghiên cứu về ASR bền với nhiễu

#align(center)[
  #image("../report/figures/asr-interventions.svg", width: 70%,
    alt: "Sơ đồ vị trí can thiệp của sáu hướng nghiên cứu trong chuỗi nhận dạng tiếng nói.")
]
#grid(columns: (1fr, 1fr, 1fr), column-gutter: 14pt, row-gutter: 14pt,
  text(size: 13pt)[*(1) Phục hồi tín hiệu* \
  Decoupled, CleanMel, OA/Conf-OA],
  text(size: 13pt)[*(2) Nhiều người nói* \
  PixIT, SSA],
  text(size: 13pt)[*(3) Huấn luyện bền vững* \
  HuBERT-VIC, Mega-ASR],
  text(size: 13pt)[*(4) Thích nghi miền* \
  DSUTA],
  text(size: 13pt)[*(5) Sửa lỗi bằng mô hình ngôn ngữ* \
  RobustGER],
  text(size: 13pt)[*(6) Hình ảnh, nhiều micro* \
  CAV2vec, beamforming],
)
#v(4pt)
#box-note[#text(size: 14pt)[Điểm chung: *chỉ số tín hiệu tốt hơn không bảo đảm bản chép đúng hơn.* Nhóm đào sâu *OA/Conf-OA* (hướng 1): dùng lại SE và ASR có sẵn, không huấn luyện thêm, nên đối chứng được chặt.]]

== 1 · Tiếng Việt: chưa có phép đo SE có kiểm soát

#split(
  [
    #text(size: 15pt)[*Bằng chứng trực tiếp*: thêm nhiễu và nhãn nhiễu khi huấn luyện hệ TDNN–LSTM]

    #v(6pt)
    #text(size: 32pt, weight: "semibold")[38,02% → 23,10%]

    #text(size: 15pt)[WER trên VIVOS-noise 5 dB]

    #fig-caption[Nguyễn Thu Phương và cộng sự (2025), Bảng 1]
  ],
  [
    #text(size: 15pt)[
      - PhoWhisper, PhoASR: mô hình mạnh, nhưng chỉ đo WER chung.
      - ViSQA, ViASR: có nhiễu, nhưng không tách kết quả theo mức nhiễu.
      - *Chưa thấy phép đo có kiểm soát* về ảnh hưởng của bộ tăng cường lên ASR tiếng Việt, nên nhóm kiểm tra trên VIVOS.
    ]
  ],
)

== 2 · Cùng một bộ tăng cường, lúc giúp lúc hại tùy loại nhiễu

#align(center)[
  #paired-bars((
    ([Nhiễu trắng], ((9.08, "9,08", c-raw), (16.40, "16,40", c-enh))),
    ([MS-SNSD], ((11.09, "11,09", c-raw), (8.05, "8,05", c-enh))),
    ([WHAM!], ((5.95, "5,95", c-raw), (4.11, "4,11", c-enh))),
  ))
  #legend((([Tín hiệu gốc], c-raw), ([Sau tăng cường], c-enh)))
]
#text(size: 15pt)[Sau tăng cường, Whisper-large-v3 sai *nhiều hơn* ở nhiễu trắng (+7,32 pp), *ít hơn* ở WHAM! (−1,84 pp); với MS-SNSD, WER giảm nhưng KTC còn chứa 0. wav2vec2 (kém bền hơn) được lợi ở cả sáu điều kiện nhiễu.]
#fig-caption[WER (%) · Whisper-large-v3 · SNR 0 dB · Speech Robust Bench, 108 câu test của 27 người nói · bộ tăng cường MossFormerGAN]

== 2 · Thử cộng lại một phần tín hiệu gốc

#text(size: 15pt)[Giữ nguyên bộ tăng cường và ASR có sẵn; chỉ chọn tín hiệu đưa vào ASR sao cho *bản chép ít lỗi nhất*, không phải nghe sạch nhất.]
#v(2pt)
#flow((
  [Tín hiệu gốc $y$],
  [Tăng cường \ $hat(x) = "SE"(y)$],
  [Kết hợp \ $z = w y + (1 - w) hat(x)$],
  [ASR → bản chép],
), size: 16pt)
#v(14pt)
#split(
  [#box-note[#text(size: 16pt)[*OA cố định* \ Chọn một $w$ trên tập dev (người nói riêng, có nhãn), dùng cho mọi câu ở test. \ 1 lần nhận dạng.]]],
  [#box-note(fill: rgb("#ece6fb"))[#text(size: 16pt)[*Conf-OA* \ Chạy ASR trên $y$ và $hat(x)$, lấy độ tin cậy để chọn $w$ riêng cho từng câu. \ 3 lần nhận dạng.]]],
)
#v(6pt)
#text(size: 15pt)[$w = 1$: chỉ dùng tín hiệu gốc · $w = 0$: chỉ dùng tín hiệu đã tăng cường. Bảng 1–2 của bài Conf-OA không có đối chứng OA cố định chọn trên dev, nên chưa tách được hai phần lợi ích.]

== 3 · Thiết kế đối chứng và chia tập

#text(size: 17pt)[
  + *Kết hợp có tốt hơn dùng riêng từng tín hiệu?* \ So sánh bốn phương án: tín hiệu gốc, tăng cường, OA cố định, Conf-OA.
  + *Đổi trọng số theo từng câu có thêm lợi ích?* \ So Conf-OA với OA cố định, và với OA dùng trọng số trung bình $overline(w)$ của chính Conf-OA.
  + *Kết hợp hay chọn hẳn một tín hiệu?* \ Chọn tín hiệu được ASR tin hơn; oracle dùng bản chép đúng để đo dư địa.
]
#v(6pt)
#box-note[#text(size: 14pt)[SRB tiếng Anh · 3 loại nhiễu × 10/0 dB + sạch · Whisper-large-v3, Whisper-small, wav2vec2 \ Chọn $w$ trên dev (13 người nói) → chấm trên test (27 người nói khác)]]
#fig-caption[WER = (thay thế + xóa + chèn) / số từ tham chiếu, gộp trên cả tập · pp = điểm phần trăm · KTC 95%: bootstrap theo người nói]

== 3 · Kết hợp có lợi, Conf-OA chưa vượt ổn định

#split(
  [
    #align(center)[#simple-bars((
      (5.10, "5,10", c-raw, [Gốc]),
      (5.79, "5,79", c-enh, [Tăng cường]),
      (4.28, "4,28", c-fixed, [OA cố định]),
      (4.24, "4,24", c-conf, [Conf-OA]),
    ))]
    #fig-caption[Whisper-large-v3 · SRB test, WER (%) gộp 7 điều kiện]
  ],
  [
    #text(size: 15pt)[
      - *OA cố định* giảm WER so với hai đầu vào ở cả hai mô hình Whisper.
      - *Conf-OA* chưa cho chênh lệch rõ ở Whisper (large-v3: −0,04 pp [−0,16; +0,07]). Với wav2vec2, dấu của hiệu đổi khi mở lưới sau khi xem test.
      - *Chi phí:* RTF 0,130 → 0,310 với Conf-OA (24 lượt dev VIVOS).
    ]
  ],
  ratio: (1fr, 1.15fr),
)
#text(size: 14pt)[OA cố định giữ trọng số từ SRB: VIVOS 16,30% → 14,27% lỗi token, CHiME-6 27,27% → 23,26% WER trên lượt nói đơn (so với tín hiệu gốc, xem #link(<slide-a3>)[A3] và #link(<slide-a5>)[A5]).]

== 4 · Một câu VIVOS dưới hai loại nhiễu

#text(size: 18pt)[
  Mở tab A và chọn «Cùng một câu tiếng Việt (VIVOS)».

  - *Nhiễu trắng:* nghe tín hiệu gốc và tín hiệu kết hợp, xem cụm «Chú bộ đội» trong bản chép.
  - *Nhiễu điểm RIRS:* đổi điều kiện và xem phương án nào ít lỗi nhất.
]

#v(14pt)
#box-note[#text(size: 15pt)[Phát lại âm thanh và bản chép đã lưu. #link(<slide-a6>)[Bản chép dự phòng A6].]]

== 5 · Artifact gây nhiều lỗi hơn ở mức cao

#split(
  [
    #text(size: 15pt)[
      Tách đầu ra tăng cường thành ba phần:
      - $t$: thành phần đích theo phép chiếu
      - $N$: nhiễu còn sót
      - $A$: artifact do xử lý

      Giữ $t$, thêm riêng $N$ hoặc $A$ ở mức gốc. Sau đó cân bằng năng lượng để so sánh tác động.

      Khi kết hợp với tín hiệu gốc, artifact giảm đi nhưng nhiễu quay lại.
    ]
  ],
  [
    #align(center)[#dsa-chart()]
    #fig-caption[Whisper-large-v3 · SRB 0 dB · 428 lượt, 40 người nói · WER (%) · cần tham chiếu sạch]
  ],
  ratio: (1fr, 1.55fr),
)
#text(size: 14pt)[Ở mức của nhiễu dư trên SRB, chênh lệch chưa rõ. Ở mức của artifact trên VIVOS nhiễu điểm, KTC cũng chứa 0.]

== 5 · Xếp hạng đầu vào chưa đủ để chọn trọng số

#split(
  [
    #align(center)[#simple-bars((
      (6.88, "6,88", c-fixed, [OA cố định]),
      (6.75, "6,75", c-conf, [Conf-OA]),
      (5.62, "5,62", c-orc, [Chọn tín hiệu ít lỗi]),
      (4.07, "4,07", c-orc, [$w$ tốt nhất từng câu]),
    ), ymax: 8.0, bw: 66pt, g: 18pt)]
    #fig-caption[Whisper-large-v3 · SRB 0 dB, 324 lượt · WER (%) · cột xám: oracle, dùng bản chép đúng]
  ],
  [
    #text(size: 15pt)[
      - Confidence xếp hạng được hai đầu vào ở các lượt khác số lỗi (AUROC 0,75 trên test SRB có nhiễu).
      - Khi hai đầu vào cùng số lỗi, OA cố định vẫn có thể giúp (WER gộp 3,78% → 3,31% trên nhóm hòa ở 0 dB).
      - Oracle trên các trọng số đã giải mã cho thấy dư địa khoảng 3 pp.
    ]
  ],
  ratio: (1.15fr, 1fr),
)

== 5 · Đề xuất chọn trọng số theo lỗi ước lượng

#v(10pt)
#flow((
  [Gốc + tăng cường \ Kết hợp tại $w_0$ và $w_0 plus.minus "0,25"$],
  [Giải mã từng ứng viên],
  [Dự đoán WER từ bản chép và thống kê giải mã],
  [Đổi nếu lợi ích ước lượng vượt ngưỡng, còn lại giữ $w_0$],
))
#v(14pt)
#text(size: 15pt)[
  - Huấn luyện bộ ước lượng và chọn ngưỡng trên hai tập có tham chiếu, tách người nói.
  - Khi suy luận, cần tối đa ba lần ASR và điểm lỗi từ bộ ước lượng.
]
#box-note[#text(size: 15pt)[*Chưa đánh giá.* Trên người nói mới, so với OA cố định, Conf-OA và bộ chọn không ngưỡng. Đo dư địa bằng oracle trên đúng tập ứng viên.]]

== Kết luận

#text(size: 17pt)[
  - *Tăng cường có thể làm ASR sai hơn*. DSA cho thấy ảnh hưởng của artifact phụ thuộc mức năng lượng và loại nhiễu.
  - *Trọng số cố định chọn trên dev* có lợi trên SRB (wav2vec2 cần lưới bổ sung). Xu hướng này cũng thấy trên VIVOS và các lượt nói đơn CHiME-6.
  - *Conf-OA chưa cho thấy lợi ích thêm nhất quán* so với trọng số cố định chọn tốt, mà lại tốn gấp ba lần số lần nhận dạng.
  - Hướng tiếp theo là ước lượng lỗi của bản chép ứng viên để chọn trọng số.
]
#fig-caption[Phạm vi: một bộ tăng cường chính, tiếng đọc với nhiễu cộng, 27 người nói test; VIVOS và CHiME-6 là kiểm tra chuyển điều kiện.]

// ---------------------------------------------------------------- Phụ lục (dự phòng cho câu hỏi)

== Phụ lục: bằng chứng dự phòng

#text(size: 16pt)[
  - #link(<slide-a1>)[A1. Bảng ablation đầy đủ (ba bộ nhận dạng)]
  - #link(<slide-a2>)[A2. Đối chứng trọng số trung bình $overline(w)$]
  - #link(<slide-a3>)[A3. VIVOS: kết quả và độ nhạy]
  - #link(<slide-a4>)[A4. DSA theo loại nhiễu]
  - #link(<slide-a5>)[A5. CHiME-6 và chi phí suy luận]
  - #link(<slide-a6>)[A6. Bản chép demo đã lưu (dự phòng khi Gradio lỗi)]
  - #link(<slide-a7>)[A7. Nhận dạng nhiều người nói]
  - #link(<slide-a8>)[A8. Ba cách can thiệp vào tín hiệu trước ASR]
  - #link(<slide-a9>)[A9. Ba hướng bổ trợ và nguồn chính]
]

== A1. Ablation đầy đủ trên SRB test <slide-a1>

#text(size: 15pt)[
#table(
  columns: (2.3fr, 0.8fr, 1fr, 1.25fr, 0.85fr, 1.9fr),
  align: (left, right, right, right, right, right),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Bộ nhận dạng, lưới*], [*Gốc*], [*Tăng cường*], [*OA cố định ($w$)*], [*Conf-OA*], [*Conf − cố định (pp)*]),
  [Whisper-large-v3], [5,10], [5,79], [4,28 (0,5)], [4,24], [−0,04 [−0,16; +0,07]],
  [Whisper-small], [9,64], [9,42], [7,18 (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
  [wav2vec2, lưới thô (đặt trước)], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
  [wav2vec2, lưới mịn (hậu nghiệm)], [26,49], [9,04], [7,93 (0,1)], [8,51], [+0,58 [+0,29; +0,85]],
)
]
#text(size: 14pt)[
  - WER (%) gộp 7 điều kiện gồm sạch; hiệu ghép cặp, KTC 95% theo người nói. $w$ luôn chọn trên dev.
  - FRCRN, lưới mịn đặt trước, 0 dB: Conf-OA − cố định = +0,41 [−0,20; +1,01] pp với wav2vec2 và −0,07 [−0,21; +0,04] pp với Whisper-large-v3.
  - Chọn hẳn một tín hiệu theo confidence (Conf-Switch) so với OA cố định: +0,34 [−0,39; +0,88] / +1,21 [0,54; 1,95] / +1,23 [0,77; 1,72] pp (large-v3 / small / wav2vec2).
]

== A2. Đổi theo câu hay chỉ cần trọng số trung bình phù hợp? <slide-a2>

#text(size: 15pt)[
#table(
  columns: (2.4fr, 1fr, 1.4fr, 1fr, 1.9fr),
  align: (left, right, right, right, right),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Dữ liệu, bộ nhận dạng*], [*OA cố định*], [*OA với $overline(w)$*], [*Conf-OA*], [*Conf − OA với $overline(w)$ (pp)*]),
  [SRB 0 dB, Whisper-large-v3], [6,88], [6,86 (0,4995)], [6,75], [−0,11 [−0,37; +0,13]],
  [SRB 0 dB, wav2vec2], [14,17], [17,69 (0,2641)], [15,28], [−2,41 [−3,42; −1,42]],
  [VIVOS test, Whisper-large-v3], [14,27], [13,85 (0,4875)], [13,80], [−0,05 [−0,43; +0,30]],
)
]
#text(size: 14pt)[Thí nghiệm bổ sung SRB 0 dB (đặt trước) và VIVOS (hậu nghiệm). wav2vec2: Conf-OA tốt hơn OA với $overline(w)$ nhưng kém OA cố định lưới mịn +1,11 pp [0,49; 1,76].]

== A3. Kết quả trên VIVOS: 84 câu test, hai loại nhiễu 0 dB <slide-a3>

#fig-text(
  [#image("../report/figures/vivos-transfer.png", width: 100%)],
  [
    #text(size: 14pt)[
      168 lượt, 1.920 token tách khoảng trắng; $w = "0,5"$ từ dev tiếng Anh.
      - Gốc 16,30 · tăng cường 18,07 · cố định 14,27 · Conf-OA 13,80 (%)
      - Conf − cố định: −0,47 pp [−0,88; −0,05]
      - CER: −0,02 pp [−0,23; +0,27]
      - Giải mã lại (OpenAI FP16, có timestamp): −0,05 pp [−0,34; +0,20]
      - RIRS là nhiễu điểm cộng trực tiếp, không phải vang.
    ]
  ],
)

== A4. Kết quả DSA theo loại nhiễu <slide-a4>

#align(center)[
  #image("../report/figures/dsa-exact.png", width: 92%, height: 270pt, fit: "contain")
]
#text(size: 13pt)[Chênh lệch so với riêng thành phần đích (pp; VIVOS tính theo tỷ lệ lỗi token), KTC 95% theo người nói. SRB: 428 mẫu 0 dB không bão hòa, 40 người nói; VIVOS: 104 câu × 2 nhiễu = 208 lượt, 19 người nói (gồm dev). Chẩn đoán dùng tham chiếu.]

== A5. Kết quả trên CHiME-6 và chi phí suy luận <slide-a5>

#split(
  [
    #image("../report/figures/chime6-transfer.png", width: 100%, height: 200pt, fit: "contain")
    #text(size: 12pt)[75 lượt nói đơn, hai phiên; $w = "0,5"$ từ tiếng Anh; mô tả, không tính KTC.]
  ],
  [
    #text(size: 14pt)[
      #table(
        columns: (1.4fr, 0.8fr, 0.8fr, 1fr),
        align: (left, right, right, right),
        inset: 6pt,
        stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
        table.header([*Phương án*], [*Lần ASR*], [*RTF*], [*Trung vị/câu*]),
        [OA cố định], [1], [0,130], [0,50 s],
        [Conf-OA], [3], [0,310], [1,17 s],
      )
    ]
    #text(size: 12pt)[RTF = thời gian xử lý / thời lượng âm thanh, sau khi đã nạp mô hình · RTX PRO 5000 · 24 lượt dev VIVOS · tổng thời gian Conf-OA gấp 2,39×.]
  ],
)

== A6. Bản chép demo đã lưu <slide-a6>

#text(size: 14pt)[VIVOS test, câu 14 token · Whisper-large-v3 · *kết quả suy luận đã lưu*]

#text(size: 16pt)[
#table(
  columns: (1.4fr, 1fr, 1fr, 3fr),
  align: (left, right, right, left),
  inset: 7pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Phương án*], [*Nhiễu trắng 0 dB*], [*Nhiễu điểm RIRS 0 dB*], [*Phần cuối bản chép, nhiễu trắng (tham chiếu: «gần gũi làm sao»)*]),
  [Có nhiễu], [5], [5], [«mới dòng dữ vậy»],
  [Tăng cường], [5], [3], [«mới còn nghĩ là»],
  [OA cố định 0,5], [3], [7], [«mới gần gửi lại»],
  [Conf-OA], [3], [7], [«mới gần rủ lần này»],
)
]
#text(size: 14pt)[Conf-OA: $w = "0,449"$ (trắng), $"0,465"$ (RIRS). Hai ca chọn để minh họa hai chiều; không đại diện cho toàn tập.]

== A7. Nhận dạng nhiều người nói <slide-a7>

#align(center)[
  #image("../report/figures/multi-talker.svg", width: 100%, height: 190pt, fit: "contain")
]
#text(size: 14pt)[PixIT tách luồng rồi ghép theo người: cpWER 38,3% → 31,7% trên AMI-SDM (Whisper large-v2). SSA không tách waveform: điều kiện hóa encoder theo hoạt động từng người, cpWER 26,21% so với 27,38% trên CH109.]
#fig-caption[Số liệu do tác giả công bố (PixIT, Bảng 2; SSA, Bảng 5).]

== A8. Ba cách can thiệp vào tín hiệu trước ASR <slide-a8>

#align(center)[
  #image("../report/figures/signal-representations.svg", width: 92%, height: 270pt, fit: "contain",
    alt: "Ba hàng sơ đồ: tăng cường waveform, phục hồi log-Mel, cộng có trọng số waveform gốc với waveform đã tăng cường.")
]
#text(size: 14pt)[Cả ba giữ lại thông tin cho ASR nhưng đặt chi phí ở chỗ khác nhau: huấn luyện riêng bộ phục hồi (Decoupled), khớp giao diện đặc trưng của ASR (CleanMel), hay tính toán thêm lúc suy luận (OA).]
#fig-caption[$y$: tín hiệu nhiễu · $hat(x)$: đầu ra bộ tăng cường · $z$: tín hiệu kết hợp. Hàng 1 theo Yang và cộng sự (2026); hàng 2 theo CleanMel (Shao và cộng sự, 2025); hàng 3 theo OA và Conf-OA.]

== A9. Ba hướng bổ trợ và nguồn chính <slide-a9>

#text(size: 13pt)[
#table(
  columns: (1fr, 3.6fr),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  [*Mega-ASR*], [Bộ định tuyến phát hiện suy giảm tốt (AUROC 0,91–1,00) nhưng gần như không đoán được khi nào adapter tốt hơn (AUROC 0,43–0,51).],
  [*PixIT*], [48 hỗn hợp tổng hợp, cấu hình chốt trước: cpWER ở chồng lấn 60% giảm 50,0% → 6,2%.],
  [*CleanMel*], [ESPnet REVERB, nhiễu môi trường 0 dB: WER 72,2% (gốc) → 35,2% (Mel trực tiếp), 36,2% (qua Vocos).],
)
]
#text(size: 13pt)[
  Nguồn chính: Ochiai và cộng sự, TASLP 2024 (OA cố định, phân tích OA) · Iwamoto và cộng sự, Interspeech 2022 (OPD/DSA) · Li và cộng sự, Interspeech 2026 (Conf-OA) · Speech Robust Bench, ICLR 2025.]
