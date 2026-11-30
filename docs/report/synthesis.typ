= Đối chiếu các hướng nghiên cứu

Các nghiên cứu can thiệp ở những vị trí khác nhau (@pipeline). @families tổng hợp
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
Các kết quả này cho thấy giá trị của việc đánh giá trực tiếp đầu ra ASR, cùng với chỉ số ở tầng can thiệp.

