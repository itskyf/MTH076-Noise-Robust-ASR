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

== Tiếng Việt: tăng cường dữ liệu giúp giảm lỗi trên VIVOS-noise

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
