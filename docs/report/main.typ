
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
#include "background.typ"

#include "international.typ"
#include "vietnam.typ"
#include "synthesis.typ"
#include "evaluation.typ"

// Các phần phương pháp, thực nghiệm, phân tích và kết luận được chèn trước phụ lục.
#include "venue-evidence.typ"

#text(size: 9.5pt)[
  #set par(leading: 0.5em)
  #bibliography("../references.bib", title: [Tài liệu tham khảo], style: "ieee")
]
