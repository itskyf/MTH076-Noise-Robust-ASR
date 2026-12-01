
#import "../metadata.typ": report-title

#set document(title: report-title, author: "Nhóm 6")
#set page(paper: "a4", margin: (x: 2.35cm, top: 2.25cm, bottom: 2.2cm), numbering: none)
#set text(font: ("Noto Serif", "Libertinus Serif"), size: 10.5pt, lang: "vi")
#set par(justify: true, leading: 0.64em, spacing: 0.65em)
#set table(align: left + top, stroke: (x: none, y: 0.45pt + rgb("#d0d7de")), inset: 5pt, fill: (x, y) => if y == 0 { rgb("#e9eff4") } else { none })
#show table.cell: set par(justify: false)
#set heading(numbering: "1.1", supplement: [Mục])
#set math.equation(numbering: "(1)")
#show heading: set text(font: "Noto Sans")
#show figure.caption: set text(size: 9pt)
#show link: set text(fill: rgb("#25496c"))
#show ref: set text(fill: rgb("#25496c"))

#include "00_cover.typ"

// Bắt đầu đánh số trang từ đây
#set page(numbering: "1")

#counter(page).update(1)

#outline(title: [Mục lục], depth: 2)
#pagebreak(weak: true)

#include "literature-survey.typ"

#pagebreak(weak: true)
#include "study-method.typ"
#include "study-results.typ"

#pagebreak(weak: true)
#include "study-analysis.typ"
#include "study-practice.typ"
#include "appendix.typ"

#text(size: 9.5pt)[
  #set par(leading: 0.5em)
  #bibliography("references.yaml", title: [Tài liệu tham khảo], style: "ieee")
]
