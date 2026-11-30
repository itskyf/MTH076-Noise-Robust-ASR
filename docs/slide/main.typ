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
    institution: [Lớp KHMT_K35],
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
    #box-note[#text(size: 16pt)[*Câu hỏi:* vì sao SE có thể làm ASR sai nhiều hơn, và cộng lại một phần tín hiệu gốc giúp hạn chế điều đó được đến đâu?]]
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

== 1 · Cùng một câu nói có thể hỏng theo ba cách

#align(center)[
  #image("../assets/acoustic-conditions.png", width: 100%, height: 250pt, fit: "contain",
    alt: "Bốn phổ của cùng câu đọc khi sạch, pha tạp âm, thêm vang và thêm người nói.")
]
#text(size: 15pt)[Tạp âm che lời nói, vang làm nhòe ranh giới âm, còn người nói khác mang lời "thật" nhưng sai người.]

== 1 · Sáu hướng nghiên cứu về ASR bền với nhiễu

#grid(columns: (1fr, 1fr, 1fr), column-gutter: 10pt, row-gutter: 10pt,
  block(fill: rgb("#f6ecd9"), inset: 8pt, radius: 4pt, width: 100%, height: 92pt)[#text(size: 15pt, weight: "semibold")[(1) Phục hồi tín hiệu] \ #text(size: 13pt)[Decoupled, CleanMel, OA/Conf-OA] \ #text(size: 12.5pt, fill: rgb("#555555"))[Dùng lại ASR có sẵn; có thể sinh artifact]],
  block(fill: rgb("#f6ecd9"), inset: 8pt, radius: 4pt, width: 100%, height: 92pt)[#text(size: 15pt, weight: "semibold")[(2) Tách người nói] \ #text(size: 13pt)[PixIT, SSA] \ #text(size: 12.5pt, fill: rgb("#555555"))[Bản chép theo từng người; khó ghép luồng]],
  block(fill: rgb("#f6ecd9"), inset: 8pt, radius: 4pt, width: 100%, height: 92pt)[#text(size: 15pt, weight: "semibold")[(3) Huấn luyện bền vững] \ #text(size: 13pt)[HuBERT-VIC, Mega-ASR] \ #text(size: 12.5pt, fill: rgb("#555555"))[Không tốn thêm lúc chạy; phải huấn luyện lại]],
  block(fill: rgb("#f6ecd9"), inset: 8pt, radius: 4pt, width: 100%, height: 92pt)[#text(size: 15pt, weight: "semibold")[(4) Thích nghi miền] \ #text(size: 13pt)[DSUTA] \ #text(size: 12.5pt, fill: rgb("#555555"))[Dùng dữ liệu đích không nhãn; dễ tích lũy lỗi]],
  block(fill: rgb("#f6ecd9"), inset: 8pt, radius: 4pt, width: 100%, height: 92pt)[#text(size: 15pt, weight: "semibold")[(5) Sửa lỗi bằng mô hình ngôn ngữ] \ #text(size: 13pt)[RobustGER] \ #text(size: 12.5pt, fill: rgb("#555555"))[Tận dụng N-best; cần thêm LLM]],
  block(fill: rgb("#f6ecd9"), inset: 8pt, radius: 4pt, width: 100%, height: 92pt)[#text(size: 15pt, weight: "semibold")[(6) Hình ảnh, nhiều micro] \ #text(size: 13pt)[CAV2vec, beamforming] \ #text(size: 12.5pt, fill: rgb("#555555"))[Thêm thông tin; cần thiết bị, đồng bộ]],
)
#v(8pt)
#box-note[#text(size: 15pt)[Điểm chung: *chỉ số tín hiệu tốt hơn không bảo đảm bản chép đúng hơn.* Nhóm đào sâu hướng (1).]]

== 1 · Tiếng Việt: chưa ai đo ảnh hưởng của SE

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
      - *Chưa ai đo* bộ tăng cường ảnh hưởng thế nào đến ASR tiếng Việt, nên nhóm kiểm tra trên VIVOS.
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
#text(size: 15pt)[Sau tăng cường, Whisper-large-v3 sai *nhiều hơn* ở nhiễu trắng, *ít hơn* ở hai loại nhiễu môi trường. wav2vec2 (kém bền hơn) được lợi ở mọi điều kiện.]
#fig-caption[WER (%) · Whisper-large-v3 · SNR 0 dB · Speech Robust Bench, 108 câu test của 27 người nói · bộ tăng cường MossFormerGAN]

== 2 · Thử cộng lại một phần tín hiệu gốc

#v(6pt)
#flow((
  [Tín hiệu gốc $y$],
  [Tăng cường \ $hat(x) = "SE"(y)$],
  [Kết hợp \ $z = w y + (1 - w) hat(x)$],
  [ASR → bản chép],
), size: 16pt)
#v(14pt)
#split(
  [#box-note[#text(size: 16pt)[*OA cố định* \ Chọn một $w$ trên tập dev, dùng cho mọi câu. \ 1 lần nhận dạng.]]],
  [#box-note(fill: rgb("#ece6fb"))[#text(size: 16pt)[*Conf-OA* \ Chạy ASR trên $y$ và $hat(x)$, lấy độ tin cậy để chọn $w$ riêng cho từng câu. \ 3 lần nhận dạng.]]],
)
#v(6pt)
#text(size: 15pt)[$w = 1$: chỉ dùng tín hiệu gốc · $w = 0$: chỉ dùng tín hiệu đã tăng cường. Bảng 1–2 của bài Conf-OA không có đối chứng OA cố định chọn trên dev, nên chưa tách được hai phần lợi ích.]

== 3 · Ba câu hỏi mà thí nghiệm cần trả lời

#text(size: 17pt)[
  + *Kết hợp có tốt hơn dùng riêng từng tín hiệu?* \ So sánh bốn phương án: tín hiệu gốc, tăng cường, OA cố định, Conf-OA.
  + *Đổi trọng số theo từng câu có thêm lợi ích?* \ So Conf-OA với OA cố định, và với OA dùng trọng số trung bình $overline(w)$ của chính Conf-OA.
  + *Kết hợp hay chọn hẳn một tín hiệu?* \ Chọn tín hiệu được ASR tin hơn; oracle dùng bản chép đúng để đo dư địa.
]
#v(6pt)
#box-note[#text(size: 14pt)[SRB tiếng Anh · 3 loại nhiễu × 10/0 dB + sạch · dev 13 / test 27 người nói · Whisper-large-v3, Whisper-small, wav2vec2 · không huấn luyện thêm · giữ nguyên $w$ khi chuyển sang VIVOS và CHiME-6]]

== 3 · Kết hợp có lợi; confidence chưa giúp thêm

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
      - *Câu 1:* OA cố định tốt hơn cả tín hiệu gốc lẫn tín hiệu tăng cường.
      - *Câu 2:* Conf-OA − OA cố định = −0,04 pp [−0,16; +0,07], nên chưa thấy khác biệt. Với wav2vec2, Conf-OA tốt hơn đối chứng lưới thô nhưng kém đối chứng lưới mịn bổ sung sau.
      - *Tiếng Việt (VIVOS):* OA cố định 14,27%, Conf-OA 13,80%; khác biệt này không còn khi tính theo CER hoặc đổi bộ giải mã.
    ]
  ],
  ratio: (1fr, 1.15fr),
)

== 4 · Demo

#align(center + horizon)[
  #text(size: 40pt, weight: "semibold")[Demo]
]

== 5 · Năng lượng cao: artifact hại hơn nhiễu dư

#split(
  [
    #text(size: 15pt)[
      Tách đầu ra tăng cường thành ba phần:
      - $t$: phần lời nói đích
      - $N$: nhiễu còn sót
      - $A$: artifact do xử lý

      Giữ $t$, thêm lại riêng $N$ hoặc $A$ *ở cùng năng lượng*, rồi nhận dạng.

      Khi kết hợp với tín hiệu gốc, artifact giảm đi nhưng nhiễu quay lại.
    ]
  ],
  [
    #align(center)[#dsa-chart()]
    #fig-caption[Whisper-large-v3 · SRB 0 dB · 428 lượt, 40 người nói · WER (%) · cần tham chiếu sạch]
  ],
  ratio: (1fr, 1.55fr),
)
#text(size: 14pt)[Ở mức năng lượng thấp, hai thành phần chưa thấy khác biệt; với nhiễu điểm trên VIVOS, chênh lệch cũng chưa rõ.]

== 5 · Confidence của đầu vào chưa đủ để chọn trọng số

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
      - Hai điểm tin cậy thường gần nhau nên $w$ dồn quanh 0,5, gần như OA cố định.
      - Ở gần nửa số lượt, hai đầu vào sai ngang nhau nhưng tín hiệu kết hợp vẫn tốt hơn, điều mà confidence của đầu vào không báo trước được.
      - Nếu chọn đúng trọng số cho từng câu thì còn dư địa khoảng 3 pp.
    ]
  ],
  ratio: (1.15fr, 1fr),
)

== 5 · Đề xuất: ước lượng lỗi rồi chọn trọng số

#v(10pt)
#flow((
  [3 trọng số quanh $w$ cố định],
  [Nhận dạng từng tín hiệu kết hợp],
  [Ước lượng WER từ bản chép và thống kê giải mã],
  [Lợi ích vượt ngưỡng thì đổi, không thì giữ $w$ cố định],
))
#v(14pt)
#text(size: 15pt)[
  - Cần nhãn để huấn luyện bộ ước lượng, nhưng lúc chạy không cần bản chép đúng. Tối đa 3 lần nhận dạng, bằng Conf-OA.
  - Ý tưởng gần với hai hướng đã có: dự đoán trọng số từ đặc trưng âm học (Cui; Huang) và ước lượng WER không cần tham chiếu (e-WER, NoRefER).
]
#box-note[#text(size: 15pt)[*Chưa cài đặt, chưa kiểm chứng.* Để kiểm chứng, cần so với OA cố định, Conf-OA và oracle trên cùng tập ứng viên, với người nói chưa dùng khi huấn luyện.]]

== Kết luận

#text(size: 17pt)[
  - *Tăng cường có thể làm ASR sai hơn*, tùy loại nhiễu và bộ nhận dạng; ở mức năng lượng cao, artifact là một nguyên nhân rõ.
  - *Cộng lại tín hiệu gốc với trọng số cố định chọn trên dev* đã tốt hơn dùng riêng từng tín hiệu, và kết quả này vẫn giữ với tiếng Việt và bản thu thực.
  - *Conf-OA chưa cho thấy lợi ích thêm nhất quán* so với trọng số cố định chọn tốt, mà lại tốn gấp ba lần số lần nhận dạng.
  - Hướng tiếp theo: chọn trọng số theo lỗi của tín hiệu kết hợp, không theo độ tin cậy của đầu vào.
]
#fig-caption[Phạm vi: một bộ tăng cường chính, tiếng đọc với nhiễu cộng, 27 người nói test; VIVOS và CHiME-6 là kiểm tra chuyển điều kiện.]

// ---------------------------------------------------------------- Phụ lục (dự phòng cho câu hỏi)

== Phụ lục: bằng chứng dự phòng

#text(size: 16pt)[
  - A1. Bảng ablation đầy đủ (ba bộ nhận dạng)
  - A2. Đối chứng trọng số trung bình $overline(w)$ (hậu nghiệm)
  - A3. VIVOS: kết quả và độ nhạy
  - A4. DSA theo loại nhiễu
  - A5. CHiME-6 và chi phí suy luận
  - A6. Bản chép demo đã lưu (dự phòng khi Gradio lỗi)
  - A7. Nhận dạng nhiều người nói
  - A8. Ba hướng bổ trợ và nguồn chính
]

== A1. Ablation đầy đủ trên SRB test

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
  - FRCRN (lưới mịn đặt trước, ba điều kiện 0 dB): +0,41 pp [−0,20; +1,01] với wav2vec2.
  - Chọn hẳn một tín hiệu theo confidence kém OA cố định: +0,34 / +1,21 / +1,23 pp (large-v3 / small / wav2vec2).
]

== A2. Đổi theo câu hay chỉ cần trọng số trung bình phù hợp?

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
#text(size: 14pt)[Chẩn đoán hậu nghiệm, thí nghiệm bổ sung SRB 0 dB và VIVOS. wav2vec2: Conf-OA tốt hơn OA với $overline(w)$ nhưng kém OA cố định lưới mịn +1,11 pp [0,49; 1,76].]

== A3. Kết quả trên VIVOS: 84 câu test, hai loại nhiễu 0 dB

#fig-text(
  [#image("../report/figures/vivos-transfer.png", width: 100%)],
  [
    #text(size: 14pt)[
      168 lượt, 1.920 token tách khoảng trắng; $w = "0,5"$ từ dev tiếng Anh.
      - Gốc 16,30 · tăng cường 18,07 · cố định 14,27 · Conf-OA 13,80 (%)
      - Conf − cố định: −0,47 pp [−0,88; −0,05]
      - CER: −0,02 pp [−0,23; +0,27]
      - Bộ giải mã gốc OpenAI: −0,05 pp [−0,34; +0,20]
      - RIRS là nhiễu điểm cộng trực tiếp, không phải vang.
    ]
  ],
)

== A4. Kết quả DSA theo từng loại nhiễu

#align(center)[
  #image("../report/figures/dsa-exact.png", width: 92%, height: 270pt, fit: "contain")
]
#text(size: 13pt)[Chênh lệch so với riêng thành phần đích (pp), KTC 95% theo người nói. SRB: 428 mẫu 0 dB không bão hòa, 40 người nói; VIVOS: 208 trường hợp, 19 người nói. Chẩn đoán dùng tham chiếu.]

== A5. Kết quả trên CHiME-6 và chi phí suy luận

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
    #text(size: 12pt)[RTX PRO 5000 · 24 lượt dev VIVOS · tổng thời gian Conf-OA gấp 2,39×.]
  ],
)

== A6. Bản chép demo đã lưu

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

== A7. Nhận dạng nhiều người nói

#align(center)[
  #image("../report/figures/multi-talker.svg", width: 100%, height: 190pt, fit: "contain")
]
#text(size: 14pt)[PixIT tách luồng rồi ghép theo người: cpWER 38,3% → 31,7% trên AMI-SDM (Whisper large-v2). SSA điều kiện hóa encoder theo hoạt động người đích: cpWER 26,21% so với 27,38% trên CH109.]
#fig-caption[Số liệu do tác giả công bố (PixIT, Bảng 2; SSA, Bảng 5).]

== A8. Ba hướng bổ trợ và nguồn chính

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
  Nguồn chính: Ochiai và cộng sự, TASLP 2024 (OA cố định, OPD/DSA) · Iwamoto và cộng sự, Interspeech 2022 · Li và cộng sự, Interspeech 2026 (Conf-OA) · Speech Robust Bench, ICLR 2025.]
