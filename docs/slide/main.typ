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

== Nhiễu, vang và nói chồng che dấu hiệu của lời nói

#align(center)[
  #image("../assets/acoustic-conditions.png", width: 100%, height: 290pt, fit: "contain",
    alt: "Bốn phổ của cùng câu đọc khi sạch, pha tạp âm, thêm vang và thêm người nói.")
]

#text(size: 12pt)[LibriSpeech test-clean · RIRS_NOISES và RIR RWCP · Cùng thang biên độ]

== Có thể can thiệp từ lúc thu đến lúc sửa bản chép

#let stage(title, body) = block(
  width: 100%, height: 112pt, fill: rgb("#f9f2e8"), radius: 6pt, inset: 11pt,
)[
  #strong(title)
  #v(7pt)
  #text(size: 15pt)[#body]
]

#grid(
  columns: (1fr, auto, 1.22fr, auto, 1.22fr, auto, 1fr),
  column-gutter: 9pt,
  align: horizon,
  stage([Thu âm], [Cảm biến bổ trợ]), [→],
  stage([Tín hiệu đầu vào], [Phục hồi âm học \ Tách và ghép luồng]), [→],
  stage([Mô hình ASR], [Huấn luyện bền vững \ Thích nghi triển khai]), [→],
  stage([Bản chép], [Hiệu chỉnh ngôn ngữ]),
)

#v(15pt)
#highlight-box[Ở hệ nhiều người nói, PixIT tách và ghép luồng trước khi nhận dạng. SSA dùng vết
hoạt động của từng người ngay trong encoder.]

== Phục hồi tín hiệu cần đối chứng trên cùng bộ ASR

#two-col(
  [
    *CleanMel* · Khôi phục đặc trưng

    #text(size: 27pt, weight: "semibold")[13,1% → 7,7% WER]

    Từ âm thô đến Mel phục hồi trực tiếp, với cùng E-Branchformer. Tái tạo sóng âm qua vocoder có
    thể làm tăng lỗi.

    #fig-caption[CHiME-4 test-real · Shao và cộng sự (2025), Bảng VI, VIII]
  ],
  [
    *Conf-OA* · Trộn hai tín hiệu quan sát

    #text(size: 27pt, weight: "semibold")[6,48% → 15,75% → 5,86%]

    WER của âm thô, âm đã lọc và tín hiệu trộn, với cùng Whisper-large.

    #fig-caption[CHiME-4 test-real, kênh 5 · Li và cộng sự (2026), Bảng 1]
  ],
)

== Các nghiên cứu tiếng Việt có giao thức khác nhau

#two-col(
  [
    *Mô hình hóa nhiễu trong huấn luyện*

    #text(size: 29pt, weight: "semibold")[38,02% → 23,10%]

    WER VIVOS-noise ở 5 dB khi bổ sung dữ liệu pha nhiễu và nhãn nhiễu cho TDNN–LSTM.

    #fig-caption[Nguyễn và cộng sự (2025), Bảng 1]
  ],
  [
    *ViSQA* thay đổi điều kiện âm học để đo lỗi chép và lỗi hỏi đáp.

    *PhoASR* đối chiếu mô hình trên tập tiếng Việt tinh lọc. Bài báo công bố WER chung, với hai
    quy tắc chấm khác nhau.
  ],
)

== Chỉ số đánh giá theo loại đầu ra

#table(
  columns: (1.55fr, 1fr, 2.2fr),
  inset: 8pt,
  stroke: 0.45pt + rgb("#dfcfb7"),
  table.header([*Đầu ra*], [*Chỉ số*], [*Điều được chấm*]),
  [Bản chép], [WER / CER], [Lỗi từ hoặc ký tự],
  [Bản chép theo người], [cpWER], [Lỗi từ sau khi ghép các luồng giữa hai phía],
  [Ai nói lúc nào], [DER], [Thời lượng bỏ sót, báo nhầm hoặc nhầm người],
  [Sóng âm tách], [SI-SDR], [Mức méo của tín hiệu so với nguồn tham chiếu],
)
