#import "@preview/calmly-touying:0.2.0": *
#import "@preview/touying:0.6.1": config-common, config-page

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
    title: [Noise-Robust Vietnamese Speech Recognition],
    subtitle: [Đồ án cuối kỳ — Nhóm 6 (Hướng nghiên cứu)],
    author: grid(
      columns: (auto, auto),
      column-gutter: 36pt,
      row-gutter: 8pt,
      align: left,
      [*25C15033* — Phạm Kỳ Anh #muted[(Trưởng nhóm)]],
      [*25-TODO* — Nguyễn Khắc Anh Đức],

      [*25-TODO* — Võ Hoài Trọng], [*25-TODO* — Âu Dương Khang],
    ),
    institution: [Liên hệ nhóm trưởng: 25C1503361\@student.hcmus.edu.vn],
    date: datetime.today().display("[day]/[month]/[year]"),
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
