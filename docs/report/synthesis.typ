= Đối chiếu các hướng nghiên cứu

Các nghiên cứu can thiệp ở những vị trí khác nhau (@pipeline). @families tổng hợp
lợi ích và điều kiện thất bại thay vì xếp hạng WER giữa các giao thức.

#figure(
  table(
    columns: (1.25fr, 1.3fr, 1.65fr, 1.7fr),
    table.header([Hướng], [Ví dụ], [Ưu điểm], [Giới hạn]),
    [Phục hồi âm học], [Decoupled, CleanMel, Conf-OA; ClearerVoice, UniSE, QuarkAudio], [Khôi phục tín hiệu hoặc đặc trưng; tái sử dụng ASR], [Artifact; khớp đặc trưng; chất lượng âm không bảo đảm WER],
    [Nhiều người nói], [PixIT, Decoupled Multi, SSA], [Tách nguồn hoặc chọn người ngay trong ASR], [Ghép luồng, đếm người, độ trễ],
    [Huấn luyện bền vững], [HuBERT-VIC, DASH, Mega-ASR], [Biểu diễn hoặc checkpoint thích hợp nhiễu], [Chi phí học; chuyển miền; suy giảm trên âm sạch],
    [Thích nghi], [DSUTA, DMSUTA, E-BATS], [Dùng dữ liệu miền đích không nhãn], [Tích lũy lỗi, thứ tự dữ liệu, độ trễ],
    [Ngôn ngữ], [RobustGER], [Khai thác nhiều giả thuyết], [Sửa sai chi tiết; thiếu thông tin âm học],
    [Cảm biến bổ trợ], [Beamforming, CAV2vec], [Bằng chứng không gian hoặc hình ảnh], [Phần cứng, đồng bộ, mất kênh],
  ),
  caption: [Tổng hợp sáu nhóm từ các công trình đã trình bày; ưu điểm và giới hạn phụ thuộc giao thức.],
) <families>

Ba nhận xét xuyên suốt các công trình:

- Phục hồi tín hiệu và nhận dạng tối ưu các mục tiêu khác nhau. CleanMel thay đổi giao diện
  đặc trưng; Conf-OA giữ lại quan sát gốc; ClearerVoice-Studio và các mô hình sinh âm thanh
  chủ yếu cung cấp bằng chứng chất lượng tín hiệu. @cleanmel @conf @clearer @unise @quark
- Trong hội thoại, việc khôi phục lời nói và việc duy trì định danh người nói là hai bài toán
  liên quan nhưng khác nhau. PixIT ghép luồng sau tách, SSA dùng thông tin hoạt động ngay
  trong encoder; Who Spoke What When? cho thấy thứ tự hệ thống có thể thay đổi theo thước đo.
  @pixit @ssa @who
- Độ bền phụ thuộc phân phối dữ liệu và bằng chứng có sẵn khi suy luận. HuBERT-VIC học nhất
  quán sạch–nhiễu, Mega-ASR chọn trọng số theo môi trường, còn RobustGER dựa vào độ đa dạng
  của các giả thuyết văn bản. @vic @megaasr @robustger

Những khác biệt này giải thích vì sao cần đọc kết quả trong từng giao thức, thay vì xếp
hạng các phương pháp chỉ bằng WER hoặc một chỉ số tín hiệu.
