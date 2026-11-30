#import "@preview/calmly-touying:0.2.0": *
#import "@preview/touying:0.6.1": config-common, config-page
#import "../metadata.typ": report-title, members, submission-date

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

#set document(author: "Nhóm 6 — KHMT_K35")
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

== Nhiễu, vang và nói chồng làm sai lệch bằng chứng âm học

#align(center)[
  #image("../assets/acoustic-conditions.png", width: 100%, height: 290pt, fit: "contain",
    alt: "Bốn phổ của cùng câu đọc khi sạch, pha tạp âm, thêm vang và thêm người nói.")
]

#text(size: 12pt)[Minh họa từ LibriSpeech test-clean · RIRS_NOISES/RWCP · SNR 0 dB; SIR 0 dB trong vùng chồng · Cùng thang biên độ]

== Có thể can thiệp từ lúc thu đến lúc sửa bản chép

#align(center)[
  #image("../report/figures/asr-interventions.svg", width: 100%, height: 205pt, fit: "contain")
]
#text(size: 13pt)[Sơ đồ tổng hợp: các nhóm có thể phối hợp; đường đứt biểu diễn can thiệp hoặc thông tin bổ trợ.]
#fig-caption[Sơ đồ tổng hợp các nhóm cơ chế trong báo cáo.]

== 11 công trình trọng tâm theo mục tiêu xử lý

#table(
  columns: (1.35fr, 2.5fr),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Chủ đề*], [*Công trình*]),
  [Phục hồi một luồng], [Decoupled Monaural · CleanMel · Conf-OA],
  [Phục hồi và sinh âm], [ClearerVoice-Studio · UniSE · QuarkAudio],
  [Nhiều người nói], [PixIT · Decoupled Multi-Talker · SSA],
  [Hiệu chỉnh ngôn ngữ], [RobustGER],
  [Đánh giá hội thoại], [Who Spoke What When?],
)
#text(size: 12pt)[Lựa chọn theo mức độ liên quan, cơ chế và giá trị bằng chứng; không xếp hạng phương pháp.]

== Lọc âm có thể làm tăng lỗi nhận dạng

#align(center)[
  #image("../report/figures/conf-oa-wer.svg", width: 86%, height: 205pt, fit: "contain")
]
#fig-caption[Li và cộng sự (2026), Bảng 1 · CHiME-4 test-real, kênh 5 · Whisper-large · Oracle dùng bản chép tham chiếu.]

#text(size: 14pt)[*CleanMel:* đưa Mel phục hồi trực tiếp vào E-Branchformer giảm WER từ 13,1% xuống 7,7% trên CHiME-4 test-real (Shao và cộng sự, 2025, Bảng VI). Hai kết quả thuộc hai giao thức riêng.]

== Nhiều người nói: tách luồng hoặc điều kiện hóa ASR

#align(center)[
  #image("../report/figures/multi-talker.svg", width: 100%, height: 190pt, fit: "contain")
]
#text(size: 14pt)[PixIT: cpWER 38,3% → 31,7% trên AMI-SDM với cùng Whisper large-v2. Ghép đúng người vẫn là một phần của bài toán.]
#fig-caption[PixIT (2024), Bảng 2; SSA (2025). Số liệu do tác giả công bố.]

== Tiếng Việt: thêm dữ liệu nhiễu giảm lỗi VIVOS-noise

#two-col(
  [
    *Mô hình hóa nhiễu trong huấn luyện*

    #text(size: 29pt, weight: "semibold")[38,02% → 23,10%]

    WER VIVOS-noise ở 5 dB: hệ TDNN–LSTM học sạch so với hệ thêm dữ liệu và nhãn nhiễu.

    #fig-caption[Nguyễn và cộng sự (2025), Bảng 1]
  ],
  [
    *ViSQA* thay đổi điều kiện âm học để đo lỗi chép và lỗi hỏi đáp.

    *PhoASR* đối chiếu mô hình trên tập tiếng Việt tinh lọc. Bài báo đo WER chung; không có đối chứng theo SNR hoặc vang.
  ],
)

== Chỉ số đánh giá phải phù hợp với đầu ra

#table(
  columns: (1.55fr, 1fr, 2.2fr),
  inset: 8pt,
  stroke: 0.45pt + rgb("#dfcfb7"),
  table.header([*Đầu ra*], [*Chỉ số*], [*Điều được chấm*]),
  [Bản chép], [WER / CER], [Lỗi từ hoặc ký tự],
  [Bản chép theo người], [cpWER / tcpWER], [Lỗi từ sau ghép luồng; tcpWER có ràng buộc thời gian],
  [Ai nói lúc nào], [DER], [Thời lượng bỏ sót, báo nhầm hoặc nhầm người],
  [Sóng âm tách], [SI-SDR], [Tỷ số tín hiệu trên méo, bất biến theo hệ số khuếch đại],
)

#fig-caption[MeetEval (von Neumann và cộng sự, 2023); Le Roux và cộng sự (2019).]

#let fig-text(l, r) = grid(columns: (1.7fr, 1fr), column-gutter: 14pt, l, r)

== Vì sao tăng cường không luôn giúp ASR?

#text(size: 22pt, weight: "semibold")[Confidence của ASR có phải căn cứ phù hợp để quyết định mức tăng cường?]

- Vấn đề đã được nghiên cứu: Ochiai và cộng sự (2024), CleanMel, Conf-OA (Li và cộng sự, 2026). Nhóm *không* coi đây là khoảng trống mới.
- Nguyên nhân: nhiễu dư giảm, nhưng bộ tăng cường tạo *artifact* mà ASR không quen.
- Giải pháp đã có: *OA* trộn tín hiệu nhiễu $y$ và tín hiệu tăng cường $hat(x)$; *Conf-OA* chọn trọng số bằng confidence.
- Nhóm làm: cài đặt OA và Conf-OA, 5 phép ablation, phân tích nguyên nhân, đề xuất cải tiến.

== OA và Conf-OA: trộn lại một phần tín hiệu gốc

#align(center)[
  #image("../report/figures/oa-pipeline-report.svg", width: 100%, height: 310pt, fit: "contain")
]
#text(size: 13pt)[Tín hiệu trộn $w y + (1-w) hat(x)$. OA: $w$ cố định, chọn trên tập dev. Conf-OA: $S' = c(y) / (c(y) + c(hat(x)))$, cần 3 lần nhận dạng.]

== Thiết lập thực nghiệm

#table(
  columns: (1fr, 2.4fr),
  inset: 7pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Thành phần*], [*Nội dung*]),
  [Dữ liệu chính], [Speech Robust Bench (LibriSpeech test-clean): dev 13 người nói, test 27 người nói · 108 câu test · MS-SNSD, WHAM!, nhiễu trắng · SNR 0 và 10 dB],
  [Bộ tăng cường], [MossFormerGAN_SE_16K (chính); FRCRN_SE_16K (lặp lại)],
  [Bộ nhận dạng], [Whisper-large-v3, Whisper-small, wav2vec2-large-960h],
  [Thống kê], [WER gộp, khoảng tin cậy 95% bootstrap theo người nói; $w$ chọn trên dev, đánh giá một lần trên test],
  [Chuyển điều kiện], [VIVOS (tiếng Việt, 84 câu, $w = 0,5$ giữ nguyên); CHiME-6 (nhiễu thực)],
)

== Tăng cường không đồng nhất có lợi

#align(center)[
  #image("../report/figures/se-effect.png", width: 90%, height: 265pt, fit: "contain")
]
- Whisper-large-v3, nhiễu trắng 0 dB: tăng cường làm WER *tăng* 7,32 điểm [5,11; 9,77].
- wav2vec2: tăng cường có lợi ở cả sáu điều kiện (nhiễu trắng 0 dB: −52,14 điểm).
- Cùng bộ tăng cường, cùng SNR: hệ quả phụ thuộc vào loại nhiễu và bộ nhận dạng.

== Ablation 1: trộn tín hiệu giảm WER ở cả ba bộ nhận dạng

#fig-text(
  [
    #image("../report/figures/fusion-0db.png", width: 100%)
  ],
  [
    #text(size: 14pt)[
      WER gộp bảy điều kiện, test:

      - Whisper-large-v3: 5,10 (nhiễu) · 5,79 (chỉ tăng cường) · *4,28* (OA cố định)
      - wav2vec2: 26,49 · 9,04 · *7,93*
      - OA cố định hơn tín hiệu nhiễu 0,82 điểm [−1,37; −0,19] (Whisper-large-v3)
      - Whisper: Conf-OA − OA cố định = −0,04 điểm [−0,16; +0,07], *chưa phân biệt được*
    ]
  ],
)

== Vì sao trộn có lợi: đánh đổi giữa nhiễu dư và artifact

#fig-text(
  [
    #image("../report/figures/tradeoff-wer.png", width: 100%, height: 185pt, fit: "contain")
    #image("../report/figures/tradeoff-acoustic.png", width: 100%, height: 130pt, fit: "contain")
  ],
  [
    #text(size: 14pt)[
      - WER thấp nhất nằm *bên trong* $[0,1]$: trộn tốt hơn cả hai đầu mút.
      - Ở 0 dB, bộ tăng cường bỏ 16 đến 22 dB nhiễu nhưng để *artifact* mạnh hơn nhiễu dư 6 đến 8 dB.
      - Tăng $w$: artifact giảm (−13,5 → −19,6 dB), nhiễu dư tăng (−21,8 → −5,4 dB).
    ]
  ],
)

== Ablation 2–3: Conf-OA so với OA cố định

#fig-text(
  [
    #image("../report/figures/fixed-vs-conf.png", width: 100%)
  ],
  [
    #text(size: 14pt)[
      - Whisper: mọi khoảng tin cậy của (Conf-OA − OA cố định) chứa 0.
      - wav2vec2: Conf-OA *kém hơn* OA cố định ở 3 điều kiện (khoảng không chứa 0).
      - Chuyển cứng theo confidence kém hơn trộn mềm: +1,44 điểm (Whisper-large-v3, 0 dB).
      - Trộn mềm an toàn hơn vì khi confidence xếp sai, bản trộn vẫn giữ phần tín hiệu tốt.
    ]
  ],
)

== Dư địa còn lại, và vì sao confidence chưa chạm tới

#align(center)[
  #image("../report/figures/headroom.png", width: 80%, height: 245pt, fit: "contain")
]
#text(size: 14pt)[Chọn trọng số tốt nhất cho từng câu (oracle, *không khả dụng khi suy luận*): 4,07% so với OA cố định 6,88% (Whisper-large-v3, 0 dB); công thức tỉ số WER-OA chỉ đạt 5,74%.]

== Confidence: có thông tin nhưng chưa đủ để quyết định

#fig-text(
  [
    #image("../report/figures/confidence.png", width: 100%, height: 300pt, fit: "contain")
  ],
  [
    #text(size: 14pt)[
      - Xếp hạng tốt: AUC 0,75 (Whisper-large-v3), 0,87 (wav2vec2).
      - *Bão hòa:* $S'$ quanh 0,5 (trung vị 0,498) $arrow.r$ Conf-OA $approx$ OA cố định.
      - *~Một nửa lượt hòa* (48,5%): không có tín hiệu.
      - Đo độ tin vào bản chép của từng đầu vào, không đo lợi ích của bản trộn.
    ]
  ],
)

== Đề xuất: ước lượng lợi ích của tín hiệu sau trộn

+ Chọn $w^*$ trên dev (như OA cố định).
+ Thử lưới nhỏ 3 đến 5 giá trị quanh $w^*$; mỗi giá trị: trộn, nhận dạng, tính *điểm ước lượng lỗi* không cần tham chiếu.
+ Chọn ứng viên điểm thấp nhất; nếu lợi ích nhỏ hơn ngưỡng $tau$ thì giữ $w^*$ (giới hạn rủi ro so với baseline).

#block(
  fill: rgb("#f6ecd9"), inset: 10pt, radius: 3pt, width: 100%,
)[
  #text(size: 14pt)[
    *Mức độ mới:* kết hợp các thành phần đã biết. Cui và cộng sự (2025) và Huang và cộng sự (2025) đã dùng WER của tín hiệu trộn trên lưới hệ số để huấn luyện bộ dự đoán. Nhóm *không* tuyên bố phương pháp mới; đề xuất *chưa được cài đặt hay kiểm chứng*. Chi phí: 3 đến 5 lần nhận dạng.
  ]
]

== Demo: một câu tiếng Việt, hai loại nhiễu

#align(center)[
  #image("../report/figures/spectrogram-demo.png", width: 90%, height: 235pt, fit: "contain")
]
#text(size: 13pt)[
  VIVOS `VIVOSDEV14_163` · Whisper-large-v3 · số lỗi token (tham chiếu 14 token): nhiễu trắng 0 dB: nhiễu *5* · tăng cường *5* · trộn 0,5: *3* · Conf-OA: *3*. Nhiễu điểm RIRS: tăng cường 3, cả hai cách trộn 7.
]
#text(size: 12pt)[Mẫu chọn sau khi xem kết quả để minh họa; không phải bằng chứng định lượng đại diện.]

== Tiếng Việt: kiểm tra chuyển điều kiện trên VIVOS

#fig-text(
  [
    #image("../report/figures/vivos-transfer.png", width: 100%)
  ],
  [
    #text(size: 14pt)[
      Tỷ lệ lỗi token, 84 câu, $w = 0,5$ giữ từ tiếng Anh:
      - sạch 7,29 · nhiễu 16,30 · tăng cường 18,07
      - trộn cố định *14,27* · Conf-OA *13,80*
      - Tăng cường *hại* với nhiễu trắng (+5,63), *lợi* với nhiễu điểm RIRS (−2,08)
      - Đơn vị là token tách khoảng trắng; nhiễu RIRS không phải vang
    ]
  ],
)

== Kết luận và giới hạn

*Kết luận*
- Tăng cường hại hay lợi tùy loại nhiễu và bộ nhận dạng; *trộn lại tín hiệu gốc* là cách hạn chế tác động tiêu cực đơn giản và bền.
- Confidence xếp hạng được hai tín hiệu, nhưng *không thắng* một trọng số cố định đã hiệu chỉnh trên dev.
- Hướng cải tiến: đánh giá lợi ích của *tín hiệu trộn*, không chỉ chất lượng hai đầu vào.

*Giới hạn*
- Dữ liệu nhỏ: 27 người nói (Anh), 14 người nói (VIVOS), một bộ tăng cường chính.
- Oracle chỉ là cận trên; đề xuất chưa được kiểm chứng.
- VIVOS là kiểm tra chuyển điều kiện, chưa cô lập ảnh hưởng của ngôn ngữ.
