#import "../metadata.typ": report-title, members

#set align(center)

#set page(
  margin: (left: 30mm, right: 20mm, top: 30mm, bottom: 25mm),
  background: place(
    top + left,
    dx: 20mm,
    dy: 20mm,
    rect(
      width: 100% - 35mm,
      height: 100% - 40mm,
      stroke: 2pt,
    ),
  ),
)

TRƯỜNG ĐẠI HỌC KHOA HỌC TỰ NHIÊN \
*KHOA CÔNG NGHỆ THÔNG TIN*

#v(2cm)

#text(size: 17pt, weight: "bold")[
  #members.join(linebreak())
]

#v(2cm)

#text(size: 20pt, weight: "bold")[
  #report-title
]

#v(2cm)

#text(size: 17pt)[
  Báo cáo đồ án cuối kỳ \
  Môn: Xử lý tiếng nói (MTH076) - Nhóm 6 \
  Chương trình đào tạo trình độ Thạc sĩ
]

#v(2cm)

*GIẢNG VIÊN MÔN HỌC* \
PGS.TS. Đinh Điền \
TS. Châu Thành Đức \
TS. Đỗ Đức Hào

#v(1fr)

TP. Hồ Chí Minh, tháng 11/2026
