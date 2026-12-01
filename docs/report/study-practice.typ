= Kết luận <sec-conclusion>

Báo cáo khảo sát sáu hướng tăng độ bền của ASR trước nhiễu, từ phục hồi tín hiệu đến đa phương thức. Trong các công trình
tiếng Việt được khảo sát, bằng chứng trực tiếp chủ yếu đến từ tăng cường dữ liệu cho hệ lai.

Thực nghiệm với bộ tăng cường và bộ nhận dạng có sẵn cho thấy tác động của tăng cường lên WER thay đổi theo loại nhiễu
và bộ nhận dạng. Trên SRB, OA cố định giảm WER gộp so với hai tín hiệu riêng ở hai mô hình Whisper. Với wav2vec2, kết
quả này xuất hiện khi dùng lưới bổ sung hậu nghiệm. Xu hướng có lợi của trọng số cố định cũng thấy trên VIVOS và trên
các lượt nói đơn từ hai phiên CHiME-6. Phép phân rã và DSA cho thấy giảm artifact có thể giúp giải thích lợi ích đó,
với mức độ phụ thuộc vào năng lượng và loại nhiễu (@sec-mechanism[mục]).

Conf-OA chưa cho thấy lợi ích tăng thêm nhất quán so với OA cố định đã hiệu chỉnh, trong khi cần ba lần nhận dạng mỗi
câu. Nghiên cứu dùng một bộ tăng cường chính, 27 người nói test SRB với nhiễu tổng hợp, và hai phép kiểm tra chuyển
điều kiện có quy mô nhỏ. Trong phạm vi này, trọng số cố định chọn trên dev là mốc so sánh cho phương án thích nghi.
Đề xuất ở @sec-proposal[mục] chuyển sang ước lượng lỗi của các bản chép ứng viên và cần được đánh giá trên người nói
mới trước khi kết luận về lợi ích và chi phí.
