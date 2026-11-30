
#import "../metadata.typ": report-title, members, submission-date

#set document(title: report-title, author: "Nhóm 6")
#set page(paper: "a4", margin: (x: 2.35cm, top: 2.25cm, bottom: 2.2cm), numbering: "1")
#set text(font: ("Noto Serif", "Libertinus Serif"), size: 10.5pt, lang: "vi")
#set par(justify: true, leading: 0.64em, spacing: 0.65em)
#set table(stroke: (x: none, y: 0.45pt + rgb("#d0d7de")), inset: 5pt, fill: (x, y) => if y == 0 { rgb("#e9eff4") } else { none })
#set heading(numbering: "1.1")
#set math.equation(numbering: "(1)")
#show heading: set text(font: "Noto Sans")
#show figure.caption: set text(size: 9pt)
#show link: set text(fill: rgb("#25496c"))

#align(center)[
  #set par(justify: false)
  #image("../slide/assets/fit-hcmus-logo.png", width: 7cm)
  #v(8mm)
  #text(font: "Noto Sans", size: 11pt, weight: "medium")[MTH076 · Xử lý tiếng nói · Nhóm 6]
  #v(5mm)
  #text(font: "Noto Sans", size: 23pt, weight: "bold")[#report-title]
  #v(4mm)
  #members.join([ · ])
  #v(3mm)
  #submission-date
]
#v(4mm)
#outline(title: [Mục lục], depth: 2)

#pagebreak(weak: true)
#include "literature-survey.typ"

// Add the remaining study sections here once the experimental evidence is ready.
// Keep the appendix after the main body.
= Phụ lục: Thông tin công bố và xếp hạng

#figure(
  table(
    columns: (2.25fr, 1.3fr, 1.7fr),
    table.header([Công trình], [Hội nghị], [Xếp hạng]),
    [ClearerVoice-Studio, SSA @clearer @ssa], [Interspeech 2025],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A]],
    [Conf-OA, UniSE, Who Spoke What When? @conf @unise @who], [Interspeech 2026],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A]],
    [RobustGER @robustger], [ICLR 2024],
    [#link("https://portal.core.edu.au/conf-ranks/2273/")[ICORE2026 A\*]],
  ),
  caption: [Sáu công trình trọng tâm trong kỷ yếu hội nghị có xếp hạng xác định theo ICORE 2026.],
) <venues>

CleanMel xuất bản trên IEEE Transactions on Audio, Speech, and Language Processing
(eISSN 2998-4173). Danh mục IEEE tháng 9/2026 ghi chú việc dùng chỉ số của tên tiền nhiệm,
nên bảng @venues chỉ thống kê các công trình hội nghị có xếp hạng đã xác định.
#link("https://open.ieee.org/wp-content/uploads/IEEE-Title-List-September-2026-CAPES.pdf")[Danh mục IEEE]. @cleanmel

#text(size: 9.5pt)[
  #set par(leading: 0.5em)
  #bibliography("../references.bib", title: [Tài liệu tham khảo], style: "ieee")
]
