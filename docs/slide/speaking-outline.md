# Dàn ý bảo vệ · 15 phút

Số trang tính theo PDF. Trang 1 là bìa, trang 2–15 là 14 slide chính. Dừng ở trang 15 khi kết thúc bài nói. Phụ lục bắt đầu ở trang 16. Phần chính và demo dự kiến 14 phút 30 giây, còn 30 giây để chuyển cửa sổ hoặc kết thúc.

| Trang PDF | Mốc giờ | Nội dung nói | Câu chuyển |
|---:|---|---|---|
| 1–2 · Bìa và agenda | 0:00–0:30 | Tại sao lọc nhiễu đôi khi làm ASR sai nhiều hơn? Em sẽ đi từ tổng quan đến phép đo, rồi phát một ca đã lưu và trình bày đề xuất. | Có thể can thiệp ở đâu trong hệ thống? |
| 3 · Sáu nhóm can thiệp vào ASR | 0:30–1:45 | Nhiễu, vang, giọng nói chồng và lệch miền là dạng suy giảm. Sáu nhóm trong hình mô tả cách xử lý. Ví dụ, HuBERT-VIC học biểu diễn bền từ cặp sạch–nhiễu và cần huấn luyện. DSUTA cập nhật khi triển khai nên có thể tích lũy lỗi. RobustGER sửa bản chép từ N-best nên phụ thuộc giả thuyết đầu vào. CAV2vec tận dụng video đồng bộ. | Với hội thoại, ta còn cần biết ai nói câu nào. |
| 4 · Tách luồng và nhận dạng theo người | 1:45–2:35 | PixIT tách nguồn rồi nối các luồng theo người trước ASR. SSA dùng hoạt động người đích để điều kiện hóa encoder, giữ nguyên tham số đã học lúc nhận dạng. Sai nhãn hoạt động vẫn ảnh hưởng bản chép. | Bằng chứng trên tiếng Việt hiện có đến đâu? |
| 5 · Bằng chứng trên tiếng Việt | 2:35–3:30 | Với VIVOS-noise 5 dB, công trình trong nước giảm WER từ 38,02% xuống 23,10% khi bổ sung dữ liệu và nhãn nhiễu. ViSQA đo cả lỗi chép và hỏi đáp. PhoASR đo chất lượng ASR chung. Bài báo 3.100 giờ và checkpoint công khai 3.000 giờ là hai cấu hình khác nhau. | Nhóm dùng tiếng Việt để kiểm tra chuyển điều kiện. Phép đo chính bắt đầu trên SRB. |
| 6 · Tăng cường có thể làm tăng WER | 3:30–4:20 | Cùng bộ tăng cường, Whisper-large-v3 tăng 7,32 pp ở nhiễu trắng 0 dB và giảm 1,84 pp ở WHAM! 0 dB. wav2vec2 giảm lỗi ở cả sáu điều kiện nhiễu. Chia dev/test theo người nói, giữ 27 người nói test. WER gộp gồm cả điều kiện sạch. | Có thể giữ lại một phần tín hiệu gốc để giảm tác hại của tăng cường. |
| 7 · Trộn lại một phần tín hiệu gốc | 4:20–5:20 | Giới thiệu $y$, $\hat{x}=\mathrm{SE}(y)$ và $z=wy+(1-w)\hat{x}$. $w$ nhân với waveform gốc. Ochiai đã chọn hệ số cố định trên dev. Bảng 1–2 của Li chưa có đối chứng fixed dev-tuned tương ứng. Conf-OA lấy hai điểm $c(y),c(\hat{x})$ rồi dùng lượt ASR thứ ba cho bản trộn. Mẫu số cộng $\epsilon=10^{-8}$. | Trước khi so hai cách trộn, xem phần sai số mà SE để lại. |
| 8 · Artifact gây hại rõ hơn ở mức năng lượng cao | 5:20–6:30 | OPD tách đích $t$ là hình chiếu của đầu ra tăng cường, nhiễu dư $N$ và artifact $A$. DSA giữ đích và thêm từng thành phần ở cùng năng lượng. Trong 428 lượt SRB 0 dB không bão hòa của 40 người nói, hiệu WER giữa đích + artifact và đích + nhiễu dư là +3,64 pp [2,79; 4,54] ở mức cao. Ở mức thấp, +0,13 pp [−0,04; +0,34]. DSA cần tham chiếu sạch và nhiễu. | OA đưa nhiễu gốc trở lại, đồng thời nhân biên độ artifact với $1-w$. |
| 9 · Lợi ích của Conf-OA tùy đối chứng | 6:30–7:45 | Đây là bảng chính thức của bảy điều kiện. Hai Whisper có KTC chứa 0, chưa xác lập tương đương. wav2vec2: với lưới thô đặt trước, Conf-OA giảm 0,53 pp. Lưới mịn được thêm sau khi xem kết quả, vẫn chọn $w$ trên dev. Với đối chứng đó, Conf-OA cao hơn 0,58 pp. Phép lặp FRCRN ở ba điều kiện 0 dB có KTC chứa 0. | Lợi ích đến từ đổi hệ số theo câu hay từ mức trộn trung bình? |
| 10 · Đổi trọng số theo câu có thêm lợi ích? | 7:45–8:45 | Lấy trung bình các trọng số Conf-OA trên dev rồi dùng chung cho mọi câu test. Trong replay 0 dB và kiểm tra VIVOS, Whisper chưa thấy khác biệt với hằng số gần đó. wav2vec2 giảm 2,41 pp so với hằng số dev, nhưng vẫn cao hơn OA cố định lưới mịn. Đây là đối chứng bổ sung hậu nghiệm. | Đoán được đầu vào ít lỗi hơn mới chỉ là bước đầu. |
| 11 · Xếp hạng đầu mút và chọn mức trộn | 8:45–9:45 | AUROC 0,75 và 0,87 lấy từ test chính thức trên sáu điều kiện nhiễu, bỏ ca hòa. Hình lấy từ replay 0 dB. Với Whisper-large-v3, hai điểm gần nhau nên $w$ tập trung quanh 0,5. Chỉ trong replay này, 157/324 lượt hòa. Chọn đầu mút 5,62%, WER-OA 5,74%, chọn trên lưới đã giải mã 4,07%. Cả ba cần tham chiếu, và lưới đó khác lưới của đề xuất. | Mức lợi ích nhỏ này có giữ khi sang tiếng Việt? |
| 12 · Chuyển điều kiện sang VIVOS | 9:45–10:30 | 84 câu, hai nhiễu cộng 0 dB, 168 lượt và 1.920 token tách khoảng trắng. $w=0,50$ giữ từ dev tiếng Anh. HF: gốc 16,30%, tăng cường 18,07%, cố định 14,27%, Conf-OA 13,80%. Hiệu Conf − cố định là −0,47 pp; CER và native đều có KTC chứa 0. Hằng số VIVOS 0,4875 là chẩn đoán hậu nghiệm. Nhiễu điểm RIRS được cộng trực tiếp. | Nghe cùng một câu để thấy vì sao kết quả đổi theo nhiễu. |
| 13 · Demo | 10:30–12:30 | Mở Gradio tab A, theo kịch bản dưới. | Hai bản trộn có thể cho bản chép khác hẳn hai đầu vào. Ta có thể đánh giá trực tiếp các bản trộn đó không? |
| 14 · Chọn theo lỗi ước lượng của bản trộn | 12:30–13:45 | Tạo tối đa ba hệ số quanh $w_0$ đã chọn trên dev, giới hạn vào [0, 1] và bỏ trùng. Giải mã từng ứng viên bằng ASR đóng băng. Bộ ước lượng dùng bản chép và thống kê giải mã. Giữ $w_0$ khi hòa hoặc lợi ích ước lượng không vượt $\tau$. Các công trình trước dự đoán hệ số từ đặc trưng âm học hoặc chấm chất lượng bản chép. Thiết kế này chấm từng ứng viên đã giải mã. Cần nhãn lúc huấn luyện và hiệu chỉnh; suy luận không cần tham chiếu. Nhóm chưa kiểm chứng. | Đối chứng nào sẽ cho biết bộ chọn có ích? |
| 15 · Kết luận | 13:45–14:30 | Bắt đầu từ OA cố định đã hiệu chỉnh. Conf-OA chưa có lợi ích tăng thêm nhất quán trong các điều kiện thử. Khi đánh giá đề xuất, tách người nói để huấn luyện bộ ước lượng, hiệu chỉnh ngưỡng và test. So sánh với fixed, Conf-OA, bộ chọn có và không có ngưỡng, cùng oracle trên đúng tập ứng viên. | Dành 30 giây cho chuyển cửa sổ hoặc kết thúc. |

## Demo ở trang 13

Từ thư mục gốc repo trên `main`, kiểm tra `data/demo/manifest.json` rồi chạy `pixi run demo`.
Mở `http://127.0.0.1:7860` ở tab A và để sẵn “Cùng một câu tiếng Việt (VIVOS)”.
Giao diện báo “Kết quả suy luận đã lưu”. Chỉ hệ số trong sơ đồ, rồi cuộn xuống bảng để phát WAV và đối chiếu bản chép.

1. **0:00–0:35.** Phát một đoạn tín hiệu gốc và tín hiệu sau tăng cường ở nhiễu trắng 0 dB. Chỉ hai bản chép, mỗi bản 5/14 lỗi.
2. **0:35–1:05.** Phát bản Conf-OA. Chỉ thanh hệ số của waveform gốc ($w=0,449$) và cụm “Chú bộ đội” trong bản chép. Conf-OA và OA cố định đều có 3/14 lỗi. OA cố định dùng 0,50 từ dev tiếng Anh.
3. **1:05–1:35.** Chuyển sang “Nhiễu điểm RIRS · 0 dB”. Chỉ số lỗi gốc/tăng cường/cố định/Conf-OA là 5/3/7/7. Hệ số Conf-OA là 0,465, OA cố định vẫn 0,50.
4. **1:35–2:00.** Nói hai tình huống được chọn để minh họa. Bảng chính thức ở trang 9 và kết quả trên toàn bộ VIVOS test ở trang 12 trả lời các câu hỏi định lượng. Chuyển lại PDF trang 14.

Nếu Gradio hoặc loa gặp sự cố, mở **trang PDF 27 (A11)** để trình bày bản chép và số lỗi đã lưu ở cả hai điều kiện. Báo cáo có hai bảng bản chép đầy đủ và hình phổ. Nếu chậm giờ, giữ một lượt phát và vẫn chuyển sang RIRS.

## Trang dự phòng

- **16–21** · Mục lục phụ lục, thước đo, WER theo nhiễu, DSA theo loại nhiễu, oracle và hiệu Conf-OA theo điều kiện.
- **22** · Replay theo khung của wav2vec2. Hiệu so với hằng số cùng trung bình từng câu là −0,78 pp [−1,82; +0,23]. Conf-OA theo câu 15,27% và hằng số dev 20,63% thuộc replay này. Các số 15,28% và 17,69% ở trang 10 thuộc lần chạy khác.
- **23** · CHiME-6 có 75 lượt đã cắt đơn người nói thuộc S01/S21. Cả hai cách trộn giảm WER so với gốc ở sáu ô phiên–phòng. Kết quả mô tả, không tính KTC, chưa suy rộng sang họp nói chồng.
- **24** · RTX PRO 5000, 24 lượt dev VIVOS từ 12 câu. RTF 0,130 và 0,310; 0,50 s và 1,17 s là trung vị mỗi câu. Tỷ số tổng thời gian đo là 2,39×. Phép đo này tách khỏi thao tác phát cache trên Gradio.
- **25–29** · Ba hướng bổ trợ, nguồn chính, bản chép demo, đánh đổi âm học của OA và ví dụ điều kiện thu. Phụ lục A của báo cáo có các bản ghi kỷ yếu và nguồn xếp hạng.
