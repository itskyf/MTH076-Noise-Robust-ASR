# Dàn ý trình bày ~15 phút (21 trang, gồm demo)

Thời gian ghi theo trang slide. Số liệu lấy từ báo cáo; không đọc nguyên bảng, chỉ nêu một con số mỗi trang.

| Trang | Phút | Nội dung chính |
|---|---|---|
| 1–2 | 0:45 | Tiêu đề; nhiễu, vang, nói chồng làm sai lệch bằng chứng âm học |
| 3–8 | 3:00 | Khảo sát: các điểm can thiệp (thu, tăng cường, ASR, sửa bản chép); 11 công trình trọng tâm; điểm then chốt: lọc âm có thể làm WER tăng (Li và cộng sự 2026); chỉ số phải khớp với đầu ra |
| 9 | 0:50 | Câu hỏi trọng tâm. Nhấn mạnh: vấn đề đã có trong literature (Ochiai, CleanMel, Conf-OA), nhóm không nhận là khoảng trống mới |
| 10 | 1:00 | OA và Conf-OA: trộn $w y + (1-w)\hat{x}$; OA cố định chọn $w$ trên dev, Conf-OA dùng confidence, tốn 3 lần nhận dạng |
| 11 | 0:30 | Thiết lập: SRB, 27 người nói test, bootstrap theo người nói, $w$ chọn trên dev |
| 12 | 0:45 | Tăng cường hại Whisper ở nhiễu trắng 0 dB (+7,32), lợi wav2vec2 (−52,14) |
| 13 | 1:00 | Ablation 1: OA cố định tốt hơn cả nhiễu lẫn chỉ tăng cường |
| 14 | 1:00 | Cơ chế: nhiễu dư và artifact đánh đổi nhau, tối ưu nằm trong $[0,1]$ |
| 15–16 | 1:30 | Ablation 2–3: Conf-OA không phân biệt được với OA cố định (Whisper), kém ở wav2vec2; trộn mềm hơn chuyển cứng; oracle chỉ là cận trên |
| 17 | 1:00 | Phân tích: confidence xếp hạng tốt (AUC 0,75 / 0,87) nhưng bão hòa quanh 0,5; một nửa số lượt hòa |
| 18 | 1:00 | Đề xuất: chấm điểm tín hiệu trộn trên lưới nhỏ quanh $w^*$, giữ $w^*$ nếu lợi nhỏ. **Nói rõ:** kết hợp thành phần đã biết (Cui 2025, Huang 2025), chưa kiểm chứng |
| 19 | 1:30 | Demo: bật âm thanh đã lưu của câu VIVOSDEV14_163 theo thứ tự nhiễu → tăng cường → trộn 0,5 → Conf-OA; đối chiếu bảng bản chép. Nhắc: mẫu chọn sau khi xem kết quả. Dự phòng: hình phổ và bảng trên slide |
| 20 | 0:45 | VIVOS: $w = 0,5$ giữ nguyên; trộn 14,27%, Conf-OA 13,80%; RIRS là nhiễu điểm, không phải vang |
| 21 | 0:45 | Kết luận và giới hạn |

Tổng: khoảng 15 phút. Nếu thiếu giờ, rút gọn trang 3–8 xuống 2 phút và bỏ trang 11.

## Câu hỏi dự kiến

- *Vì sao Conf-OA không thắng OA cố định?* Confidence của Whisper bão hòa nên $S'$ quanh 0,5; một nửa lượt hai đầu vào cho cùng số lỗi (trang 17).
- *Đề xuất có mới không?* Không tuyên bố mới; Cui 2025 đã dùng WER của tín hiệu trộn trên lưới hệ số.
- *Demo có đại diện không?* Không; kết quả định lượng là toàn bộ 84 câu VIVOS test.
- *WER tiếng Việt tính theo gì?* Token tách khoảng trắng; CER báo cáo kèm trong báo cáo (Conf-OA trừ trộn cố định −0,02 điểm, KTC chứa 0).
