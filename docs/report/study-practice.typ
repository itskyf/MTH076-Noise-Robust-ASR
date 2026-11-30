= Kết luận <sec-conclusion>

Báo cáo khảo sát sáu hướng tăng độ bền của ASR trước nhiễu: phục hồi tín hiệu, tách nguồn và nhận dạng nhiều người nói, huấn luyện bền vững, thích nghi miền, sửa
lỗi bằng mô hình ngôn ngữ và đa phương thức. Ở Việt Nam, bằng chứng trực tiếp chủ yếu là tăng cường dữ liệu cho hệ lai; tác động
của bộ tăng cường lên ASR hiện đại chưa được đo có kiểm soát.

Với câu hỏi ở @sec-intro[mục], phần phân tích sâu cho kết quả như sau. Bộ tăng cường có thể làm ASR sai nhiều hơn, tùy loại nhiễu và bộ nhận
dạng. Phép phân rã cho thấy nó loại phần lớn nhiễu nhưng để lại artifact mạnh hơn nhiễu dư, và ở cùng mức năng lượng cao,
artifact làm Whisper-large-v3 sai nhiều hơn nhiễu dư. Cộng lại một phần tín hiệu gốc là đổi bớt artifact lấy thêm nhiễu dư, và cách đổi này có lợi: một trọng số cố định chọn
trên dev cho WER thấp hơn cả tín hiệu gốc lẫn tín hiệu đã tăng cường trên SRB, và kết quả đó chuyển được sang VIVOS và CHiME-6.

Còn chọn trọng số theo câu bằng
confidence (Conf-OA) chưa cho thấy lợi ích tăng thêm nhất quán so với trọng số cố định đó: KTC chứa 0 với hai mô hình Whisper,
còn với wav2vec2 kết luận đổi chiều theo lưới của đối chứng. Trong thực hành, OA cố định hiệu chỉnh cho từng cặp bộ tăng
cường–bộ nhận dạng là mốc mà mọi bộ điều khiển thích nghi cần vượt, và chỉ cần một lần nhận dạng thay vì ba.

Các kết luận có phạm vi hẹp. Thí nghiệm chính dùng một bộ tăng cường (FRCRN chỉ lặp lại ở 0 dB), tiếng đọc tiếng Anh với nhiễu
cộng tổng hợp, ba loại nhiễu, hai mức SNR và 27 người nói test; dev chỉ có 13 người nói. Lưới mịn của wav2vec2 được bổ sung hậu
nghiệm. Dữ liệu tiếng Anh tách khỏi các thí nghiệm khám phá trước đó theo câu, không theo người nói. VIVOS (14 người nói) và
CHiME-6 (hai phiên) chỉ là kiểm tra chuyển điều kiện. Các đối chứng $overline(w)$, WER-OA và oracle lấy từ thí nghiệm bổ sung hoặc được
thêm hậu nghiệm. Artifact được định nghĩa theo phép chiếu tuyến tính 512 độ trễ.

Từ đó, nhóm đề xuất chọn trọng số theo lỗi ước lượng của các tín hiệu kết hợp: chuyển mục tiêu điều khiển từ độ tin cậy của đầu vào sang lỗi của đầu
ra, và giữ baseline khi không chắc chắn. Đây mới là thiết kế, chưa được kiểm chứng; bước tiếp theo là đánh giá nó theo kế hoạch ở @sec-proposal[mục], trên nhiều người nói, nhiều bộ tăng cường và dữ liệu thu thực hơn.
