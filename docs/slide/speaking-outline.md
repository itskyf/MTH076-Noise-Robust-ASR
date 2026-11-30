# Kịch bản trình bày · 15 phút

Số trang theo [PDF trình chiếu](../../data/submission/Nhom6_slide.pdf). Trang 1 là bìa, trình bày đến hết trang 14. Dự kiến 14 phút 30 giây, kể cả hai phút demo. Chừa 30 giây để chuyển cửa sổ. Chữ *in nghiêng* là thao tác hoặc chỗ ngắt, chỉ để người trình bày nhìn.

*Trước khi chiếu, kiểm tra `data/demo/manifest.json` và thử loa. Từ thư mục gốc, chạy `pixi run demo`. Mở `http://127.0.0.1:7860`, để sẵn tab **A · Speech Enhancement & Conf-OA**, tình huống **Cùng một câu tiếng Việt (VIVOS)**, loại nhiễu **Nhiễu trắng · 0 dB**. Mở sẵn PDF ở một cửa sổ riêng để quay lại trang 11 sau demo.*

## Trang 1 · 0:00–0:10 · Bìa

Em xin chào thầy cô và các bạn. Nhóm 6 trình bày về nhận dạng tiếng nói trong điều kiện nhiễu.

## Trang 2 · 0:10–1:00 · Lọc nhiễu có luôn giúp?

Giả sử micro thu giọng một người đang nói trong quán ăn. Nhóm em muốn hệ thống nhận dạng tiếng nói, gọi tắt là ASR, chép đúng câu của người đó.

Ta có thể đưa âm thanh qua bộ tăng cường tiếng nói để giảm tạp âm rồi mới nhận dạng. Bộ tăng cường có thể làm tiếng nền nhỏ đi, đồng thời sửa cả những phần âm thanh mà ASR cần để phân biệt từ.

Nhóm em dùng WER để đo lỗi bản chép. Ta đếm số từ bị thay, bị bỏ hoặc bị chèn, rồi chia tổng số lỗi cho số từ trong bản chép đúng.

Nhóm em muốn biết khi nào bộ tăng cường làm số lỗi tăng, và cộng lại một phần tín hiệu gốc có giúp được không. Trước hết, hãy nhìn cùng một câu khi có ba dạng nhiễu khác nhau.

## Trang 3 · 1:00–1:40 · Cùng một câu bị ảnh hưởng theo ba cách

*Chỉ ô sạch trước rồi lần lượt chỉ ba ô còn lại.*

Bốn ô phổ là bốn phiên bản của cùng một câu. Ở ô có tạp âm, tiếng nền che một phần lời nói. Ở ô có vang, âm trước kéo dài sang âm sau, làm ranh giới giữa các âm khó thấy hơn.

Khi có người khác nói chồng lên, micro thu cả hai giọng. ASR có thể nghe ra từ mà vẫn chép lời của nhầm người.

Bài toán chép đúng lời và bài toán gán lời cho đúng người vì thế có cách xử lý khác nhau.

## Trang 4 · 1:40–3:20 · Có thể can thiệp ở đâu?

*Đi theo sáu ô. Dừng một nhịp ở hai ô đầu để nối với ba hình ở trang trước.*

Nếu tiếng nền che lời, ta có thể xử lý ngay tín hiệu đầu vào. CleanMel phục hồi đặc trưng âm học mà bộ nhận dạng đọc. OA và Conf-OA giữ lại một phần tín hiệu gốc. Nhóm em đi sâu vào hai cách kết hợp này vì có thể dùng ngay bộ nhận dạng có sẵn.

Nếu hai người nói chồng lên nhau, trước hết phải xác định lời nào thuộc về ai. PixIT tách các luồng âm thanh rồi ghép theo người. SSA đưa thông tin về lúc người đích đang nói vào bộ nhận dạng.

Ta cũng có thể thay cách mô hình học. HuBERT-VIC tập cho mô hình biểu diễn bản sạch và bản nhiễu của cùng câu gần nhau hơn. Cách này cần huấn luyện. DSUTA thì cập nhật mô hình khi gặp dữ liệu mới. Nếu các dự đoán dùng để cập nhật bị sai, lỗi có thể tích lũy.

Sau khi nhận dạng, RobustGER dùng các bản chép ứng viên để sửa văn bản. Nếu có video hoặc nhiều micro, CAV2vec hay beamforming còn có thêm nguồn thông tin, với điều kiện thiết bị được đồng bộ.

Với tiếng Việt, đã có kết quả cho hướng huấn luyện trong nhiễu. Nhóm em muốn biết chuyện gì xảy ra khi giữ nguyên bộ nhận dạng và chỉ thay đầu vào.

## Trang 5 · 3:20–4:05 · Vì sao thử trên tiếng Việt?

Ở nghiên cứu của Nguyễn Thu Phương và cộng sự, hệ TDNN–LSTM được huấn luyện với dữ liệu có thêm nhiễu và nhãn nhiễu. Trên VIVOS-noise ở 5 dB, WER giảm từ 38,02% xuống 23,10%.

Kết quả đó nói về cách huấn luyện. Trong các công trình nhóm em khảo sát, PhoWhisper và PhoASR báo WER chung, còn ViSQA và ViASR có dữ liệu nhiễu nhưng chưa tách kết quả theo mức nhiễu.

Trong phạm vi khảo sát, nhóm em chưa thấy phép đo riêng tác động của bộ tăng cường lên bản chép tiếng Việt. Nhóm em dùng VIVOS để thử việc đó với cùng một bộ nhận dạng.

## Trang 6 · 4:05–4:50 · Cùng bộ tăng cường, tác động đổi theo loại nhiễu

*Chỉ từng cặp cột. Trong mỗi cặp, chỉ cột gốc rồi đến cột sau tăng cường.*

Đây là 108 câu test tiếng Anh của 27 người nói. Ba cặp cột đều dùng Whisper-large-v3 và bộ tăng cường MossFormerGAN. Ở mức 0 dB, năng lượng tiếng nói và năng lượng nhiễu xấp xỉ nhau.

Với nhiễu trắng, WER tăng từ 9,08% lên 16,40%. Sang MS-SNSD và WHAM!, WER lại giảm. Với wav2vec2, tăng cường giúp ở cả sáu điều kiện có nhiễu đã thử.

Chỉ cần đổi loại nhiễu hoặc bộ nhận dạng, kết quả có thể đổi. Vậy nếu giữ lại một phần tín hiệu gốc, bản chép sẽ ra sao?

## Trang 7 · 4:50–5:50 · Cộng lại một phần tín hiệu gốc

*Chỉ hai tín hiệu ở sơ đồ, rồi chỉ chỗ chúng được cộng lại.*

Nhóm em gọi cách kết hợp này là OA. Trọng số `w` nhân vào tín hiệu gốc, còn `1 − w` nhân vào tín hiệu đã tăng cường. Chẳng hạn, `w = 0,5` nghĩa là lấy một nửa biên độ của mỗi tín hiệu rồi cộng lại.

Với OA cố định, nhóm em chọn một trọng số trên tập phát triển, gọi là tập dev, rồi giữ nguyên trên tập test. Mỗi câu chỉ chạy ASR một lần, trên tín hiệu đã kết hợp.

Conf-OA nhận dạng hai đầu vào trước. Khi trộn, nó lấy nhiều hơn từ đầu vào có điểm tin cậy cao hơn. Lượt nhận dạng thứ ba chạy trên tín hiệu kết hợp và cho bản chép cuối.

Bảng 1 và 2 của bài Conf-OA thiếu đối chứng chọn trọng số cố định trên dev. Nhóm em bổ sung đối chứng này để đo riêng phần lợi ích do thay trọng số theo từng câu.

## Trang 8 · 5:50–6:35 · Ba phép so sánh

Để xem trộn có ích không, nhóm em so hai bản kết hợp với bản gốc và bản đã tăng cường.

Tiếp theo, so Conf-OA với OA cố định. Nhóm em còn lấy trung bình các trọng số do Conf-OA chọn trên dev rồi dùng mức đó cho mọi câu. Phép so này giúp xem việc đổi theo câu đóng góp bao nhiêu.

Cuối cùng, thử chọn hẳn tín hiệu mà ASR tin hơn, để xem có cần trộn hay không.

Nhóm em dùng ba bộ nhận dạng có sẵn. Tập dev và test tách theo người nói để trọng số được thử trên những giọng chưa dùng để chọn nó.

## Trang 9 · 6:35–8:05 · Lợi ích đo được đến từ đâu?

*Chỉ hai cột đầu rồi đến cột OA cố định. Sau đó mới so hai cột kết hợp.*

Trên tập test tiếng Anh, tính gộp bảy điều kiện kể cả bản sạch, Whisper-large-v3 có WER 5,10% với tín hiệu gốc. Chỉ tăng cường thì lên 5,79%. Cộng lại một phần tín hiệu gốc với trọng số cố định thì xuống 4,28%.

Conf-OA xuống 4,24%. Chênh lệch chỉ 0,04 điểm phần trăm và khoảng tin cậy chứa 0. Phép đo này chưa phát hiện Conf-OA giúp thêm so với mức cố định. Với wav2vec2, Conf-OA hơn khi nhóm em thử ít mức trọng số cố định. Sau khi nhóm thử dày hơn trên dev, OA cố định cho kết quả tốt hơn. Cách chọn đối chứng ảnh hưởng đến kết luận.

Chọn hẳn một trong hai đầu vào theo điểm tin cậy cũng cho WER cao hơn OA cố định với cả ba bộ nhận dạng tiếng Anh. Số liệu chi tiết nằm ở A1.

Sang VIVOS, nhóm em giữ mức 0,5 đã chọn trên dev tiếng Anh. OA cố định vẫn có lợi khi tính gộp hai loại nhiễu. Conf-OA đạt 13,80% so với 14,27% của OA cố định, nhưng ưu thế nhỏ này không còn khi đếm lỗi theo ký tự hoặc đổi cách giải mã.

Kết quả gộp cho biết cách nào tốt hơn trên cả tập. Giờ nghe đúng một câu VIVOS, giữ nguyên người nói và mức 0 dB, rồi chỉ đổi loại nhiễu để xem từng bản chép thay đổi thế nào.

## Trang 10 · 8:05–10:05 · Demo A, cùng một câu VIVOS

*Nếu Gradio hoặc loa gặp trục trặc, mở trang PDF 21 (A6). Dùng hai cột số lỗi `5–5–3–3` và `5–3–7–7` để nói về hai điều kiện. Sau câu chuyển ở mốc 9:45, về trang 11.*

### 8:05–8:40 · Nghe bản gốc và bản tăng cường

*Chuyển sang Gradio. Ở **Nhiễu trắng · 0 dB**, chỉ hàng **Tham chiếu**.*

Câu tham chiếu là “Chú bộ đội qua những câu chuyện của ông mới gần gũi làm sao”. Các bản chép trên màn hình là kết quả Whisper-large-v3 đã chạy và lưu lại.

*Phát **Tín hiệu gốc có nhiễu**, chờ hết, rồi phát **Tín hiệu sau tăng cường**. Mỗi đoạn khoảng ba giây. Chỉ cụm “Chú bộ đổi” và cột số lỗi.*

Ở bản đã tăng cường, tiếng nền thay đổi. Đến chỗ “Chú bộ đội”, cả hai bản vẫn chép thành “Chú bộ đổi”. Mỗi bản có năm lỗi trên mười bốn tiếng tách theo dấu cách.

### 8:40–9:10 · Thử kết hợp ở nhiễu trắng

*Phát **Conf-OA**. Chỉ thanh trọng số, rồi lần lượt chỉ hai hàng **Fixed OA 50/50** và **Conf-OA**.*

Conf-OA lấy khoảng 45% biên độ của tín hiệu gốc. Cả Conf-OA lẫn mức 50/50 đều chép đúng “Chú bộ đội”. Hai bản còn ba lỗi, dù chép phần cuối câu khác nhau.

Với câu này, trộn hai tín hiệu có ích. Cho trọng số thay đổi theo độ tin cậy vẫn ra cùng số lỗi như mức 0,5.

### 9:10–9:45 · Đổi sang nhiễu điểm RIRS

*Chọn **Nhiễu điểm RIRS · 0 dB** ngay trong mục **Loại nhiễu (cùng câu nói)**. Phát **Tín hiệu sau tăng cường**. Chỉ “gần gũi” ở hàng đó rồi chỉ số lỗi của hai hàng kết hợp.*

Vẫn câu đó, vẫn mức 0 dB. Lần này bản gốc có năm lỗi. Bản đã tăng cường chép được “gần gũi” và còn ba lỗi. Cả hai cách trộn lại lên bảy lỗi.

Conf-OA vẫn lấy gần một nửa tín hiệu gốc, với `w = 0,465`. Hai điểm tin cậy của đầu vào khiến tỷ lệ trộn gần như giữ nguyên, dù bản chép sau khi trộn lần này sai nhiều hơn.

### 9:45–10:05 · Quay lại câu hỏi trên slide

Nhóm em chọn hai ca sau khi xem kết quả. Số liệu trên toàn tập ở trang 9.

Trộn làm nhiễu quay lại và làm phần biến dạng do xử lý giảm đi. Nhóm em đo riêng ảnh hưởng của từng phần.

*Quay lại PDF, trang 11.*

## Trang 11 · 10:05–11:20 · Artifact và nhiễu dư

Ở demo, ta đổi tỷ lệ trộn thì cả tiếng nền lẫn phần biến dạng đều thay đổi. Để biết từng phần ảnh hưởng ra sao, nhóm em dùng tham chiếu sạch và nhiễu đã biết để tách đầu ra bộ tăng cường.

*Chỉ ba thành phần ở bên trái rồi chuyển sang hai mức năng lượng ở biểu đồ.*

Có phần lời đích, phần nhiễu còn sót và phần biến dạng do xử lý, gọi là artifact. Nhóm em giữ nguyên phần lời đích. Một lượt chỉ thêm nhiễu dư, lượt kia chỉ thêm artifact. Hai phần được đưa về cùng mức năng lượng để so công bằng.

Ở mức cao, trên tập SRB 0 dB, thêm artifact làm WER cao hơn thêm nhiễu dư 3,64 điểm phần trăm. Ở mức thấp, chưa thấy khác biệt rõ. Với nhiễu điểm trên VIVOS, chênh lệch đo được cũng chưa rõ.

Phép đo dùng tham chiếu để chẩn đoán vì sao việc trộn có thể giúp. Trên một bản thu mới, nhóm em còn phải tìm cách chọn tỷ lệ trộn khi chỉ có tín hiệu đầu vào.

## Trang 12 · 11:20–12:35 · Confidence nhìn được gì?

Ở demo nhiễu trắng, hai đầu vào đều sai năm chỗ, nhưng khi trộn thì còn ba. Trên tập SRB ở 0 dB, gần một nửa số lượt cũng có hai đầu vào cùng số lỗi. Tính riêng nhóm đó, bản kết hợp giảm WER từ 3,78% xuống 3,31%.

Điểm confidence cho biết ASR tin đến đâu vào từng bản chép đã tạo. Conf-OA lấy hai điểm đó trước khi có bản chép của tín hiệu kết hợp. Với Whisper, hai điểm thường gần nhau nên trọng số cũng thường nằm quanh 0,5.

*Chỉ hai cột xám từ trái sang phải.*

Nếu có sẵn bản chép đúng, ta có thể chọn đầu vào ít lỗi hơn, hoặc tìm trọng số cho ít lỗi nhất trong các mức đã thử. Hai cột xám là hai phép đo oracle đó. So với OA cố định, chọn được trọng số tốt nhất theo từng câu còn dư địa gần ba điểm phần trăm.

Muốn tận dụng phần dư địa đó, nhóm em cần xem trực tiếp bản chép từ từng tỷ lệ trộn.

## Trang 13 · 12:35–13:50 · Ước lượng lỗi rồi mới chọn

*Đi từ trái sang phải theo sơ đồ.*

Nhóm em đề xuất bắt đầu từ trọng số cố định đã chọn trên dev. Với mỗi câu, thử tối đa ba mức, gồm mức cố định và hai mức lân cận. Sau đó chạy ASR trên từng tín hiệu kết hợp.

Bộ ước lượng dùng bản chép và thông tin từ lúc giải mã để dự đoán WER. Chẳng hạn, nó có thể dùng độ dài bản chép và độ tin cậy của từng token. Nếu một ứng viên có lỗi dự đoán thấp hơn đủ nhiều thì mới đổi trọng số. Khi chênh lệch nhỏ, giữ bản chép ở mức cố định.

Cần bản chép đúng để huấn luyện bộ ước lượng. Lúc chạy, bộ ước lượng chỉ dùng các đầu ra vừa tạo. Mỗi câu cần tối đa ba lượt nhận dạng, bằng Conf-OA.

Đây là đề xuất chưa được đánh giá. Nhóm em sẽ so với OA cố định, Conf-OA và oracle, dùng cùng tập trọng số ứng viên và thử trên những người nói ngoài tập huấn luyện.

## Trang 14 · 13:50–14:30 · Kết luận

Cùng một bộ tăng cường, số lỗi có thể tăng hoặc giảm tùy loại nhiễu và mô hình. Với Whisper-large-v3, trộn ở mức cố định đã chọn trên dev giúp giảm WER. Conf-OA cần ba lượt nhận dạng và chưa cho thấy lợi ích thêm nhất quán.

Kết quả chính đến từ 27 người nói test, trên tiếng đọc có thêm nhiễu và với một bộ tăng cường chính. Bước tiếp theo là thử chọn tỷ lệ trộn theo lỗi ước lượng của bản chép.

Nhóm em xin cảm ơn và xin mời thầy cô và các bạn đặt câu hỏi.

## Demo dự phòng khi có câu hỏi

### Tab B · CleanMel · Nối với phục hồi tín hiệu ở trang 4

*Mở **Tiếng vang phòng (reverb)**. Chỉ ba đường trong sơ đồ, rồi so gốc với **Mel trực tiếp** ở phần bản chép.*

Ở tab A, nhóm em xử lý dạng sóng rồi đưa vào ASR. Nếu bộ nhận dạng đọc phổ log-Mel, ta có thể phục hồi phổ rồi đưa thẳng vào bộ nhận dạng.

Trong ca có vang này, phổ phục hồi gần phổ sạch hơn theo phép đo L1, nhưng số lỗi lại tăng từ ba lên bảy. Chọn cách phục hồi vẫn phải nhìn vào bản chép.

*Nếu được hỏi kết quả trên nhiều câu, mở **Kết quả tổng hợp Track D** trong tab hoặc trang 23 (A8). Ca có vang và kết quả nhiễu môi trường 0 dB ở A8 thuộc hai điều kiện khác nhau.*

### Tab C · PixIT và tab D · SSA · Nối với lời nói chồng nhau ở trang 3

*Ở tab C, chọn **Hai người nói chồng lấn nhiều**. Chỉ hai nguồn tham chiếu, rồi chỉ timeline của PixIT gốc. Chuyển sang tab D, giữ đúng tình huống đó để so cách biểu diễn đầu ra.*

Khi hai người nói cùng lúc, ta còn cần gán lời cho đúng người. Ở ca này, PixIT gốc gom hai nguồn vào một cụm. Vậy dù đọc được vài từ, bản chép vẫn có thể lẫn người.

Sang SSA, cùng đoạn thu đi thẳng vào bộ nhận dạng, kèm thông tin về lúc từng người nói. Trên timeline, hàng `speaker_2` có đoạn hoạt động nhưng không có bản chép. Phát hiện được ai đang nói là một phần của bài toán.

*Nếu cần đối chiếu hai quy trình, mở trang 22 (A7). Tab D hiển thị timeline và bản chép của ca đã lưu.*

### Tab E · Mega-ASR · Nối với câu hỏi về cách chọn ở trang 12

*Nếu đã mở demo với `pixi run demo --with-mega`, chọn ca FLEURS **Nhiễu điểm RIRS, −5 dB**, rồi chỉ điểm `p(degraded)` và ba bản chép. Có thể dùng trang 23 (A8) nếu tab đang ẩn.*

Bộ định tuyến chấm âm thanh có nhiễu và chọn nhánh LoRA. Trên câu này, mô hình gốc chép đúng, còn nhánh được chọn sai hai chỗ. Điểm nhận ra âm thanh bị nhiễu cũng cần được kiểm tra xem có giúp chọn đúng cách nhận dạng hay không.

### Tab F · RobustGER · Nối với sửa lỗi sau nhận dạng ở trang 4

*Chọn **Ca hiệu chỉnh tốt**, chỉ N-best và hai bản chép cuối. Đổi sang **Ca hiệu chỉnh sai** để chỉ số lỗi tăng.*

Tab A can thiệp trước khi chép. Ở đây, RobustGER đọc năm giả thuyết Whisper đã sinh rồi viết lại bản chép.

Ở ca đầu, bản viết lại hết lỗi. Ở ca thứ hai, số lỗi tăng từ hai lên ba. Cũng như với bước xử lý âm thanh, cần đối chiếu bản chép cuối để biết bước sửa có giúp hay không.

## Trang dự phòng trong PDF

- **15** · Mục lục phụ lục.
- **16 (A1)** · Kết quả đầy đủ của ba bộ nhận dạng, bộ tăng cường FRCRN và phép thử chọn hẳn một tín hiệu.
- **17 (A2)** · Đối chứng OA dùng trung bình trọng số của Conf-OA. Phân tích bổ sung trên SRB 0 dB và VIVOS.
- **18 (A3)** · Kết quả VIVOS theo WER, theo tỷ lệ lỗi ký tự CER và với bộ giải mã gốc OpenAI.
- **19 (A4)** · Phân tích artifact và nhiễu dư theo loại nhiễu trên SRB và VIVOS.
- **20 (A5)** · Hai phiên CHiME-6 và chi phí suy luận. Hệ số thời gian thực RTF là 0,130 với OA cố định và 0,310 với Conf-OA, đo trong lượt chạy riêng với 24 lượt dev VIVOS.
- **21 (A6)** · Bản chép và số lỗi của hai tình huống demo VIVOS.
- **22 (A7)** · Hai cách xử lý lời nói chồng nhau, PixIT và SSA.
- **23 (A8)** · Kết quả bổ trợ của Mega-ASR, PixIT, CleanMel và nguồn chính.
