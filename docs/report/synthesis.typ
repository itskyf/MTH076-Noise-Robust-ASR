= Đối chiếu các hướng nghiên cứu

Các nghiên cứu can thiệp ở những vị trí khác nhau (@pipeline). Bảng dưới đây tổng hợp
lợi ích và điều kiện thất bại thay vì xếp hạng WER giữa các giao thức.

#figure(
  table(
    columns: (1.25fr, 1.3fr, 1.65fr, 1.7fr),
    table.header([Hướng], [Ví dụ], [Ưu điểm], [Giới hạn]),
    [Phục hồi âm học], [CleanMel, Conf-OA @cleanmel @conf], [Giữ hoặc khôi phục bằng chứng âm học; tái sử dụng ASR], [Artifact; khớp đặc trưng; thêm lượt xử lý],
    [Nhiều người nói], [PixIT, SSA @pixit @ssa], [Giảm lẫn lời và hỗ trợ gán người], [Ghép luồng, đếm người, độ trễ],
    [Huấn luyện bền vững], [HuBERT-VIC, Mega-ASR @vic @megaasr], [Biểu diễn hoặc checkpoint thích hợp nhiễu], [Chi phí học; chuyển miền; suy giảm trên âm sạch],
    [Thích nghi], [DSUTA @dsuta], [Dùng dữ liệu miền đích không nhãn], [Tích lũy lỗi, thứ tự dữ liệu, độ trễ],
    [Ngôn ngữ], [RobustGER @robustger], [Khai thác nhiều giả thuyết], [Sửa sai chi tiết; thiếu thông tin âm học],
    [Cảm biến bổ trợ], [Beamforming, CAV2vec @beamform @cav], [Bằng chứng không gian hoặc hình ảnh], [Phần cứng, đồng bộ, mất kênh],
  ),
  caption: [Đối chiếu cơ chế, lợi ích và giới hạn trong phạm vi khảo sát.],
) <families>

Một hướng phân tích chung là kiểm tra thông tin còn được bảo toàn qua từng khối:
âm thô và âm đã phục hồi, luồng tách và ghép theo người, hoặc mô hình gốc và adapter.
Cần giữ cùng giao thức để quy thay đổi đầu ra cho đúng thành phần.
Đây là cơ sở thiết kế đối chứng, chưa phải kết luận về hướng thực nghiệm cuối cùng.

== Công bố và xếp hạng

#figure(
  table(
    columns: (2.25fr, 1.3fr, 1.7fr),
    table.header([Công trình], [Hội nghị], [Xếp hạng]),
    [ClearerVoice-Studio, SSA, HuBERT-VIC @clearer @ssa @vic], [Interspeech 2025],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A]],
    [Conf-OA, UniSE, Who Spoke What When? @conf @unise @who], [Interspeech 2026],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A]],
    [RobustGER @robustger], [ICLR 2024],
    [#link("https://portal.core.edu.au/conf-ranks/2273/")[ICORE2026 A\*]],
  ),
  caption: [Bảy công bố trong kỷ yếu hội nghị đối chiếu yêu cầu xếp hạng học phần.],
) <venues>

CleanMel xuất bản trên IEEE Transactions on Audio, Speech, and Language Processing
(eISSN 2998-4173). Danh mục IEEE tháng 9/2026 ghi chú việc dùng chỉ số của tên tiền nhiệm,
nên chưa tính bài này vào số công trình đủ điều kiện ở @venues.
#link("https://open.ieee.org/wp-content/uploads/IEEE-Title-List-September-2026-CAPES.pdf")[Danh mục IEEE]. @cleanmel
