# Dàn ý trình bày · 15 phút

Số trang tính theo PDF (chân trang slide hiển thị số trang PDF trừ 1) `data/submission/Nhom6_slide.pdf`. Trang 1 là bìa, trang 2–14 là 13 slide chính, dừng ở trang 14. Phụ lục dự phòng ở trang 15–23. Phần chính kể cả demo dự kiến 14 phút 30 giây; 30 giây còn lại để chuyển cửa sổ.

| Trang PDF | Mốc giờ | Nội dung nói | Câu chuyển |
|---:|---|---|---|
| 1 · Bìa | 0:00–0:10 | Giới thiệu nhóm và đề tài. | |
| 2 · Lọc nhiễu có luôn giúp? | 0:10–1:00 | ASR ngoài đời thường phải chạy ở nơi ồn. Cách quen thuộc là lọc nhiễu trước khi nhận dạng, nhưng bộ lọc được tối ưu để nghe cho rõ chứ không phải để chép cho đúng. Vậy nên câu hỏi của nhóm em là: lọc nhiễu có luôn giúp không? Bài có năm phần như trên slide. | Trước hết, nhiễu làm hỏng tín hiệu theo những cách nào? |
| 3 · Nhiễu, vang, người nói khác | 1:00–1:40 | Bốn ô phổ này là cùng một câu. Tạp âm che mất lời nói, vang làm nhòe ranh giới giữa các âm, còn người nói khác thì mang lời thật nhưng sai người. | Các nghiên cứu xử lý những dạng này ở khâu nào của hệ thống? |
| 4 · Sáu hướng | 1:40–3:20 | Sáu hướng, đi lần lượt theo sơ đồ. Một là phục hồi tín hiệu, như CleanMel và OA. Hai là tách người nói, như PixIT và SSA. Ba là huấn luyện bền vững: HuBERT-VIC kéo biểu diễn sạch và nhiễu lại gần nhau, nhưng phải huấn luyện lại. Bốn là thích nghi miền: DSUTA cập nhật ngay khi chạy nên có thể tích lũy lỗi. Năm là sửa lỗi bằng LLM: RobustGER dùng N-best nhưng cần thêm mô hình lớn. Sáu là thêm hình ảnh: CAV2vec cần có video. Điểm chung của cả sáu hướng là tín hiệu đẹp hơn không bảo đảm chép đúng hơn. | Ở Việt Nam thì sao? |
| 5 · Việt Nam | 3:20–4:05 | Bằng chứng trực tiếp là hệ TDNN–LSTM huấn luyện có thêm nhiễu và nhãn nhiễu: WER trên VIVOS-noise 5 dB giảm từ 38,02% xuống 23,10%. Còn PhoWhisper và PhoASR thì mạnh, nhưng chỉ đo WER chung. Chưa ai đo bộ lọc nhiễu ảnh hưởng thế nào đến ASR tiếng Việt, nên nhóm em kiểm tra trên VIVOS. | Vậy bộ lọc nhiễu ảnh hưởng đến ASR ra sao? |
| 6 · Tác động đổi chiều | 4:05–4:50 | Cùng một bộ lọc mà tác động đổi chiều. Với Whisper, WER tăng ở nhiễu trắng nhưng giảm ở hai loại nhiễu môi trường là MS-SNSD và WHAM!. wav2vec2 kém bền hơn nên được lợi ở mọi điều kiện. Dữ liệu là SRB, 27 người nói test. | Muốn giữ phần có ích thì có một cách đơn giản: cộng lại tín hiệu gốc. |
| 7 · OA và Conf-OA | 4:50–5:50 | Ý tưởng là lấy w phần tín hiệu gốc cộng với 1−w phần đã lọc. Với OA cố định, w chọn một lần trên dev rồi dùng cho mọi câu. Với Conf-OA, w đổi theo từng câu, dựa trên độ tin cậy của ASR ở hai đầu vào, nên phải nhận dạng ba lần. Cần lưu ý Bảng 1–2 trong bài báo Conf-OA không có dòng OA cố định chọn trên dev. | Nhóm thiết kế đối chứng để tách hai phần lợi ích này. |
| 8 · Ba câu hỏi | 5:50–6:35 | Thí nghiệm trả lời ba câu hỏi. Một, kết hợp có hơn dùng riêng từng tín hiệu không? Hai, đổi trọng số theo từng câu có thêm lợi ích không? Ba, nên kết hợp hay chọn hẳn một tín hiệu? Nhóm em dùng ba bộ nhận dạng, dev và test tách riêng người nói, và không huấn luyện thêm. | Sang kết quả. |
| 9 · Kết quả | 6:35–8:05 | Với Whisper-large-v3, OA cố định tốt hơn cả hai tín hiệu riêng lẻ. Conf-OA gần như bằng OA cố định, khoảng tin cậy chứa 0. Với wav2vec2, kết luận đổi chiều tùy lưới của đối chứng: Conf-OA tốt hơn lưới thô nhưng kém lưới mịn thêm sau. Sang tiếng Việt, OA cố định vẫn giúp; Conf-OA hơn một chút, nhưng chênh lệch nhỏ đó không còn khi tính theo CER hay đổi bộ giải mã. Còn chọn hẳn một tín hiệu thì kém kết hợp, số liệu ở phụ lục A1. | Nghe thử một câu tiếng Việt. |
| 10 · Demo | 8:05–10:05 | Mở Gradio ở tab A, làm theo kịch bản bên dưới. | Vì sao kết hợp lại có lợi? |
| 11 · Artifact và nhiễu dư | 10:05–11:20 | Nhóm em tách đầu ra của bộ lọc thành ba phần: lời đích, nhiễu dư và artifact, rồi thêm lại từng phần ở cùng năng lượng và nhận dạng. Ở mức năng lượng cao, artifact làm WER tăng thêm 3,64 pp so với nhiễu dư; ở mức thấp thì chưa thấy khác biệt. Kết hợp với tín hiệu gốc nghĩa là bớt artifact nhưng nhiễu quay lại. Phép đo này cần tín hiệu sạch làm tham chiếu nên chỉ để chẩn đoán; còn với nhiễu điểm trên VIVOS thì chênh lệch chưa rõ. | Vậy vì sao chọn w theo confidence vẫn chưa giúp thêm? |
| 12 · Giới hạn của confidence | 11:20–12:35 | Với Whisper, hai điểm tin cậy thường gần nhau nên w dồn quanh 0,5. Ở gần nửa số lượt, hai đầu vào sai ngang nhau mà tín hiệu kết hợp vẫn tốt hơn, tức là độ tin cậy của đầu vào không cho biết gì về tín hiệu kết hợp. Hai thanh xám là oracle, dùng bản chép đúng: nếu chọn đúng trọng số cho từng câu thì còn dư địa khoảng 3 pp. | Từ đó nhóm đề xuất chọn w theo lỗi của tín hiệu kết hợp. |
| 13 · Đề xuất | 12:35–13:50 | Đề xuất gồm bốn bước như trên sơ đồ: thử ba trọng số quanh w cố định, nhận dạng từng tín hiệu kết hợp, ước lượng WER của chúng, rồi chỉ đổi trọng số khi lợi ích vượt ngưỡng, còn không thì giữ w cố định. Cần nhãn để huấn luyện bộ ước lượng, nhưng lúc suy luận thì không. Xin nói rõ: đề xuất này chưa cài đặt, chưa kiểm chứng. Muốn kiểm chứng, phải so với OA cố định, Conf-OA và oracle trên cùng tập ứng viên, với người nói chưa dùng khi huấn luyện. | Tóm lại. |
| 14 · Kết luận | 13:50–14:30 | Nhóm em tóm lại bốn ý. Tăng cường có thể làm ASR sai hơn. Cộng lại tín hiệu gốc với trọng số cố định chọn trên dev thì tốt hơn dùng riêng từng tín hiệu. Conf-OA chưa cho thấy lợi ích thêm nhất quán mà lại tốn gấp ba lần nhận dạng. Hướng tiếp theo là chọn trọng số theo lỗi của tín hiệu kết hợp. Xin nhắc phạm vi: một bộ lọc chính, tiếng đọc, 27 người nói test. | Cảm ơn, mời câu hỏi. |

## Demo ở trang 10

Từ thư mục gốc repo, kiểm tra `data/demo/manifest.json` rồi chạy `pixi run demo`, mở `http://127.0.0.1:7860` ở tab A, để sẵn “Cùng một câu tiếng Việt (VIVOS)”. Giao diện ghi “Kết quả suy luận đã lưu”: đây là phát lại, không phải nhận dạng trực tiếp.

1. **0:00–0:35.** Nhiễu trắng 0 dB: phát tín hiệu gốc và tín hiệu đã lọc. Cả hai sai 5/14 token.
2. **0:35–1:05.** Phát bản Conf-OA và chỉ hệ số w = 0,449. Cụm “Chú bộ đội” được giữ đúng. OA cố định (w = 0,50, chọn từ dev tiếng Anh) và Conf-OA đều còn 3/14 lỗi.
3. **1:05–1:35.** Chuyển sang “Nhiễu điểm RIRS · 0 dB”: số lỗi gốc/lọc/cố định/Conf-OA là 5/3/7/7, Conf-OA w = 0,465. Ca này bản đã lọc cho kết quả tốt nhất.
4. **1:35–2:00.** Nói rõ hai ca này được chọn để minh họa hai chiều, không đại diện cho toàn tập; kết quả định lượng ở trang 9. Rồi quay lại PDF trang 11.

Nếu Gradio hoặc loa gặp sự cố, mở **trang PDF 21 (A6, chân trang 20/22)**: bảng số lỗi và bản chép đã lưu của cả hai điều kiện. Báo cáo mục 4.6 mô tả cùng hai ca.

## Trang dự phòng

- **15** · Mục lục phụ lục.
- **16 (A1)** · Bảng ablation đầy đủ ba bộ nhận dạng, FRCRN, chọn hẳn một tín hiệu.
- **17 (A2)** · Đối chứng OA với trọng số trung bình w̄ của Conf-OA (hậu nghiệm, thí nghiệm bổ sung SRB 0 dB và VIVOS).
- **18 (A3)** · VIVOS: kết quả, CER, bộ giải mã gốc OpenAI.
- **19 (A4)** · DSA theo loại nhiễu, SRB và VIVOS.
- **20 (A5)** · CHiME-6 (mô tả, hai phiên) và chi phí suy luận (RTF 0,130 so với 0,310; đo riêng, không phải thời gian phát lại trên Gradio).
- **21 (A6)** · Bản chép demo đã lưu.
- **22 (A7)** · Nhận dạng nhiều người nói: PixIT và SSA.
- **23 (A8)** · Ba hướng bổ trợ và nguồn chính.
