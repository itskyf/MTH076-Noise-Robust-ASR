#set document(
  title: "Nhận dạng tiếng nói trong điều kiện nhiễu",
  author: "Nhóm 6",
)
#set page(
  paper: "a4",
  margin: (x: 2.35cm, top: 2.25cm, bottom: 2.2cm),
  numbering: "1",
)
#set text(font: ("Noto Serif", "Libertinus Serif"), size: 10.5pt, lang: "vi")
#set par(justify: true, leading: 0.64em, spacing: 0.8em)
#set heading(numbering: "1.1")
#show heading: set text(font: "Noto Sans")
#show figure.caption: set text(size: 9pt)
#show link: set text(fill: rgb("#25496c"))

#align(center)[
  #set par(justify: false)
  #text(font: "Noto Sans", size: 11pt, weight: "medium")[MTH076 · Nhóm 6]
  #v(0.8em)
  #text(font: "Noto Sans", size: 23pt, weight: "bold")[Nhận dạng tiếng nói \
    trong điều kiện nhiễu]
  #v(0.7em)
  #text(size: 11pt)[Bản thảo báo cáo · 30 tháng 11 năm 2026]
]
#v(0.7em)
#outline(title: [Mục lục], depth: 2)

#pagebreak()
#include "background.typ"
#include "international.typ"
#include "vietnam.typ"
#include "analysis.typ"
#include "evaluation.typ"

= Câu hỏi nghiên cứu và phương pháp được chọn
_Xác định sau khi đối chiếu cơ hội ở mục @opportunities với kết quả khảo sát khả thi. Điền câu hỏi,
đầu ra cần dự đoán, giả thuyết và lý do chọn phương pháp._

= Phương pháp thực nghiệm
_Điền dữ liệu và cách chia, điều kiện âm học, mô hình và phiên bản, baseline, cấu hình suy luận,
giao thức tính điểm và các phép kiểm soát tương ứng với câu hỏi._

= Demo
_Điền cách tái chạy, đầu vào mẫu, đầu ra và trường hợp thất bại quan sát được._

= Kết quả thực nghiệm
_Điền kết quả của nhóm theo từng điều kiện, đối chiếu với baseline và ghi độ bất định khi phù hợp._

= Nghiên cứu loại bỏ thành phần
_Điền cấu hình đầy đủ, các biến thể loại bỏ hoặc thay thế thành phần, biến kiểm soát và diễn giải
kết quả._

= Phân tích sâu và đề xuất cải tiến
_Điền phân tích lỗi theo điều kiện, chẩn đoán nguyên nhân, giới hạn của bằng chứng và đề xuất kiểm
chứng cải tiến._

= Kết luận
_Tổng hợp sau khi có kết quả, nêu phạm vi kết luận và giới hạn còn lại._

#text(size: 9.5pt)[
  #set par(leading: 0.5em)
  #bibliography("references.bib", title: [Tài liệu tham khảo], style: "ieee")
]
