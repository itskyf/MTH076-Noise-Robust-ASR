# Hồ sơ xác minh nơi công bố và xếp hạng (nội bộ)

Tài liệu nghiên cứu nội bộ, không đưa vào báo cáo. Báo cáo chỉ giữ một câu xác nhận ở mục Tổng quan.

Xếp hạng lấy từ ICORE 2026 (CORE Conference Rankings, ấn bản 2026). Đây là xếp hạng hội nghị, không phải điểm chất lượng của từng bài. Các mục dựa trên bản ghi trong chỉ mục tìm kiếm của cổng CORE chính thức: [Interspeech A](https://portal.core.edu.au/conf-ranks/?by=all&page=1&search=INTERSPEECH&sort=atitle&source=all), [ICLR A*](https://portal.core.edu.au/conf-ranks/?by=all&page=1&search=iclr&sort=atitle&source=all), [EMNLP A*](https://portal.core.edu.au/conf-ranks/?by=acronym&search=EMNLP). ICASSP không được gán A hay A*: ICORE 2026 xếp vào [Multiconference](https://portal.core.edu.au/conf-ranks/?by=all&page=1&search=icassp&sort=asource&source=all).

| Công trình | Nơi công bố, năm | ICORE 2026 | Bản ghi | Vai trò và giới hạn |
|---|---|---|---|---|
| Iwamoto và cộng sự, How Bad Are Artifacts? | Interspeech 2022 | A | [ISCA](https://www.isca-archive.org/interspeech_2022/iwamoto22_interspeech.html) | Chẩn đoán artifact và nhiễu bằng phép chiếu; phạm vi là các hệ được khảo sát. |
| Hu và cộng sự, RobustGER | ICLR 2024 | A* | [ICLR](https://proceedings.iclr.cc/paper_files/paper/2024/hash/13f80f05afe56daf8b65fc4384ab6d09-Abstract-Conference.html) | Sửa lỗi N-best có nhận biết nhiễu; phụ thuộc giả thuyết đầu vào, cần thêm mô hình khi suy luận. |
| Lin và cộng sự, DSUTA | EMNLP (main) 2024 | A* | [ACL Anthology](https://aclanthology.org/2024.emnlp-main.1116/) | Thích nghi nhanh/chậm và đặt lại động; cần cập nhật khi suy luận, có nguy cơ trôi. |
| Wang và cộng sự, SSA | Interspeech 2025 | A | [ISCA](https://www.isca-archive.org/interspeech_2025/wang25y_interspeech.html) | Nhận dạng nhắm người nói, gồm nói chồng hoàn toàn. |
| Ahn và cộng sự, HuBERT-VIC | Interspeech 2025 | A | [ISCA](https://www.isca-archive.org/interspeech_2025/ahn25_interspeech.html) | Biểu diễn bền nhờ điều chuẩn VIC; cần huấn luyện. |
| Kim và cộng sự, CAV2vec | ICLR 2025 | A* | [ICLR](https://proceedings.iclr.cc/paper_files/paper/2025/hash/a452a7c6c463e4ae8fbdc614c6e983e6-Abstract-Conference.html) | Mục tiêu từ tín hiệu sạch cho âm thanh/hình ảnh bị hỏng; cần video khi suy luận. |
| Li và cộng sự, Conf-OA | Interspeech 2026 | A | [Chỉ mục ISCA](https://www.isca-archive.org/interspeech_2026), [arXiv v2](https://arxiv.org/html/2602.20967v2) | Bộ điều khiển OA không cần huấn luyện; DOI 10.21437/Interspeech.2026-1096 theo chỉ mục ISCA. |

Speech Robust Bench là bài đánh giá (ICLR 2025, A*), không phải phương pháp tăng cường. ClearerVoice-Studio là bộ công cụ (có bản ghi kỷ yếu ISCA 2025), QuarkAudio là báo cáo kỹ thuật; các mục này không tính vào tiêu chí tối thiểu.
