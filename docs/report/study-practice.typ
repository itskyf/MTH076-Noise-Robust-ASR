= Demo và liên hệ thực tế

Mục này xem phương pháp áp dụng được như thế nào ngoài điều kiện chính: một demo tiếng Việt, phép
chuyển điều kiện sang VIVOS và CHiME-6, rồi chi phí suy luận. Các kết quả ở đây là bằng chứng bổ trợ,
không thành câu hỏi nghiên cứu riêng.

== Demo

Demo trình diễn ngoại tuyến: phát các đoạn âm thanh đã lưu và hiện bản chép tương ứng của cùng một câu,
theo thứ tự có nhiễu, sau tăng cường, trộn cố định và Conf-OA. Cách làm này không phụ thuộc vào việc suy
luận trực tiếp chạy thành công; nếu âm thanh gặp sự cố, báo cáo và slide có sẵn hình phổ và bảng bản chép.

Mẫu chính là câu `VIVOSDEV14_163` của VIVOS test, đọc «Chú bộ đội qua những câu chuyện của ông mới gần
gũi làm sao» (14 token), được pha nhiễu trắng 0 dB hoặc nhiễu điểm RIRS 0 dB. @demo-transcript và
@demo-spectrogram tóm tắt kết quả với Whisper-large-v3.

#figure(
  table(
    columns: (1.05fr, 2.55fr, 0.55fr, 0.6fr),
    align: (left, left, right, right),
    table.header([Phương án], [Bản chép, nhiễu trắng 0 dB], [Lỗi token], [Confidence]),
    [Tham chiếu], [Chú bộ đội qua những câu chuyện của ông mới gần gũi làm sao], [], [],
    [Có nhiễu], [Chú bộ đổi qua những câu chuyện của ông mới dòng dữ vậy.], [5], [0,639],
    [Tăng cường], [Chú bộ đổi qua những câu chuyện của ông mới còn nghĩ là...], [5], [0,786],
    [Trộn cố định 0,5], [Chú bộ đội qua những câu chuyện của ông mới gần gửi lại.], [3], [0,724],
    [Conf-OA], [Chú bộ đội qua những câu chuyện của ông mới gần rủ lần này. ($S' = 0,449$)], [3], [0,668],
  ),
  caption: [Bản chép của câu demo ở điều kiện nhiễu trắng 0 dB. Số lỗi tính theo token tách khoảng trắng;
    âm sạch của cùng câu có 1 lỗi. Nguồn: dữ liệu đã lưu của nhóm.],
) <demo-transcript>

Ở nhiễu trắng, trộn giữ được cụm mở đầu «Chú bộ đội» và giảm số lỗi từ 5 xuống 3, trong khi tăng cường
riêng không giúp gì. Ở nhiễu điểm RIRS của cùng câu, tăng cường riêng cho ít lỗi nhất (3 lỗi), nhưng cả
hai cách trộn đều lên 7 lỗi; Conf-OA đặt $S' = 0,465$, gần 0,5, nên cho cùng bản chép với trộn cố định.
Cùng một trọng số tạo hai kết quả trái chiều theo loại nhiễu. @demo-spectrogram cho thấy phổ sạch hiện
rõ trở lại sau tăng cường và nhiễu quay lại một phần khi trộn.

#figure(
  image("figures/spectrogram-demo.png", width: 100%),
  caption: [Phổ của câu demo ở hai điều kiện nhiễu, cùng thang màu. Cửa sổ Hann 32 ms, bước 16 ms, thang dB
    so với công suất phổ. Hình do nhóm vẽ từ dữ liệu đã lưu.],
) <demo-spectrogram>

Mẫu này được chọn sau khi xem kết quả để minh họa hai kết quả trái chiều; nó không phải bằng chứng định
lượng đại diện. So sánh chính dùng toàn bộ 84 câu test ở mục @sec-vivos. Ứng dụng demo của nhóm còn có các mẫu
bổ trợ cho ba hướng còn lại (Phụ lục E), dùng để mở rộng khi trả lời câu hỏi.

== Tiếng Việt: kiểm tra chuyển điều kiện trên VIVOS <sec-vivos>

#figure(
  image("figures/vivos-transfer.png", width: 82%),
  caption: [Tỷ lệ lỗi token (%) trên 84 câu VIVOS test từ 14 người nói, cùng Whisper-large-v3 trong mọi
    phương án và cùng tiếng nói sạch cho hai loại nhiễu. Thanh tắt là KTC 95% theo cụm người nói.],
) <vivos-transfer>

Trọng số 0,5 lấy nguyên từ thí nghiệm tiếng Anh và được giữ cố định. Gộp hai loại nhiễu (@vivos-transfer),
tỷ lệ lỗi token là 16,30% với tín hiệu nhiễu, 18,07% sau tăng cường, 14,27% với trộn cố định và 13,80%
với Conf-OA; âm sạch 7,29%. Trộn cố định giảm lỗi so với tín hiệu nhiễu 2,03 điểm [−3,77; −0,69];
Conf-OA thấp hơn trộn cố định 0,47 điểm [−0,88; −0,05], tương ứng 9 token trên 1.920. Xét theo CER, bốn
giá trị là 9,52%, 10,53%, 7,69% và 7,66%, và chênh lệch Conf-OA trừ trộn cố định là −0,02 điểm [−0,23;
+0,27].

Dấu hiệu của tăng cường vẫn đổi theo loại nhiễu như ở tiếng Anh: có hại với nhiễu trắng (+5,63 điểm
[1,20; 9,79]) và có lợi với nhiễu điểm RIRS (−2,08 điểm [−4,34; −0,11]). Ba lưu ý khi diễn giải. Thứ
nhất, đơn vị là token tách khoảng trắng, không phải từ ngữ nghĩa. Thứ hai, nhiễu điểm RIRS được cộng trực
tiếp vào tiếng nói và không tạo vang phòng; kết quả không nói gì về điều kiện vang. Thứ ba, phép thử
không cô lập ngôn ngữ là nguyên nhân của bất kỳ khác biệt nào so với tiếng Anh. Phân tích hậu kỳ bỏ các
lượt chứa chữ số cho Conf-OA trừ trộn cố định −0,61 điểm [−0,98; −0,28].

== Chuyển điều kiện: bản thu trong nhiễu thực (CHiME-6)

#figure(
  image("figures/chime6-transfer.png", width: 100%),
  caption: [WER (%) của 75 lượt nói đơn trong CHiME-6 eval (hai phiên S01 và S21), theo phòng. Trọng số 0,5
    giữ nguyên từ thí nghiệm tiếng Anh; không dùng dữ liệu CHiME-6 để chọn hệ số.],
) <chime6-transfer>

Ở cả sáu tổ hợp phiên–phòng, cả hai cách trộn đều giảm WER so với tín hiệu gốc (@chime6-transfer): bếp
33,89% xuống 30,87% (trộn cố định) và 31,54% (Conf-OA); phòng ăn 21,55% xuống 17,43% và 16,95%; phòng
khách 28,94% xuống 23,83% và 23,40%. Tăng cường riêng gây hại rõ nhất ở bếp (50,67%). Thứ tự giữa hai
cách trộn đổi theo phòng và theo nhà. Đây là mô tả trên hai phiên thu, quá ít để suy rộng hoặc ước lượng
khoảng tin cậy; dữ liệu đã cắt theo biên lượt nói và không có cặp tham chiếu sạch–nhiễu.

== Độ nhạy với bộ giải mã và chi phí suy luận <sec-runtime>

Confidence của Whisper phụ thuộc vào cách giải mã. Khi chạy lại 168 lượt VIVOS test với bộ giải mã gốc
 của OpenAI (FP16, có timestamp và fallback nhiệt độ), chênh lệch Conf-OA trừ trộn cố định là −0,05 điểm
[−0,34; +0,20], so với −0,47 điểm [−0,88; −0,05] với cấu hình Transformers BF16; tương tác giữa hai hiệu
ứng là +0,42 điểm [0,10; 0,77]. Trộn cố định vẫn giảm lỗi so với tín hiệu nhiễu ở cả hai cấu hình (bộ
giải mã gốc: −3,91 điểm [−5,74; −2,35]). Timestamp và độ chính xác số cùng thay đổi nên chưa tách riêng
vai trò từng yếu tố; kết luận về lợi ích biên của Conf-OA vì vậy phụ thuộc cấu hình giải mã.

#figure(
  table(
    columns: (1.3fr, 0.95fr, 0.8fr, 0.8fr, 1.05fr),
    align: (left, right, right, right, right),
    table.header([Phương án], [Số lần nhận dạng], [RTF], [Thời gian mỗi câu], [Tương đối]),
    [Trộn cố định], [1], [0,130], [0,50 s], [1,00×],
    [Conf-OA], [3], [0,310], [1,17 s], [2,39×],
  ),
  caption: [Thời gian suy luận toàn pipeline (tăng cường + nhận dạng) trên một GPU RTX PRO 5000, suy luận
    từng câu, kiểm tra trên 24 câu dev (95,06 giây âm thanh), sau khi đã nạp mô hình.],
) <runtime>

@runtime cho thấy chi phí thực tế: Conf-OA mất khoảng 2,4 lần thời gian của trộn cố định vì phải nhận
dạng ba lần. Với kết quả không phân biệt được ở các mô hình Whisper, phần chi phí này chưa đổi lại được
lợi ích về độ chính xác.

= Kết luận và giới hạn

== Kết luận

Báo cáo trả lời ba phần của câu hỏi nghiên cứu.

- _Vì sao tăng cường không phải lúc nào cải thiện ASR?_ Bộ tăng cường đổi nhiễu "tự nhiên" lấy sai lệch
  do xử lý. Trong thí nghiệm của nhóm, MossFormerGAN bỏ được 16 đến 22 dB nhiễu nhưng để lại artifact
  mạnh hơn nhiễu dư 6 đến 8 dB. Ở mức năng lượng bằng nhau, artifact gây hại hơn nhiễu dư với cả
  Whisper-large-v3 và wav2vec2. Bộ nhận dạng bền hơn chịu được nhiễu tốt hơn nên chịu thiệt khi nhiễu
  bị đổi lấy artifact; bộ nhận dạng yếu hơn hưởng lợi từ tăng cường ở mọi điều kiện đã xét.
- _Làm thế nào hạn chế tác động tiêu cực?_ Trộn tín hiệu gốc với tín hiệu tăng cường làm giảm biên độ
  artifact và cho WER thấp hơn cả hai đầu vào ở cả ba bộ nhận dạng. Trọng số tối ưu phụ thuộc bộ nhận
  dạng (khoảng 0,25–0,5 với Whisper, 0,1 với wav2vec2) nên cần hiệu chỉnh cho từng cặp bộ tăng
  cường–bộ nhận dạng.
- _Confidence có phải căn cứ phù hợp để chọn mức tăng cường?_ Một phần. Confidence xếp hạng khá tốt tín
  hiệu nào ít lỗi hơn, nhưng với Whisper nó bão hòa nên trọng số Conf-OA gần 0,5 ở hầu hết mọi câu;
  kết quả không phân biệt được với một trọng số cố định. Với wav2vec2, nó thấp hơn trọng số cố định được
  hiệu chỉnh. Trộn mềm chịu đựng lỗi xếp hạng tốt hơn chuyển cứng.

Khuyến nghị thực tế là dùng OA với trọng số cố định được hiệu chỉnh trên dev cho từng cặp bộ tăng
cường–bộ nhận dạng, rồi kiểm tra lại khi đổi miền dữ liệu. Conf-OA là lựa chọn hợp lý khi không có dữ
liệu dev có nhãn, với chi phí khoảng ba lần số lần nhận dạng.

Về đóng góp, nhóm đã cài đặt lại OA và Conf-OA, xây dựng bộ đối chứng phân biệt _giá trị của trộn_ với
_giá trị của dùng confidence_, kiểm toán lại phép phân rã OPD trước khi dùng kết quả DSA, và xác định
hạn chế cụ thể của Conf-OA làm điểm xuất phát cho đề xuất cải tiến ở mục @sec-limits và @sec-proposal.

== Giới hạn

- Một bộ tăng cường cho thí nghiệm chính; bộ thứ hai (FRCRN) chỉ lặp lại ở ba điều kiện 0 dB. Tiếng Anh
  là tiếng đọc LibriSpeech với nhiễu cộng tổng hợp; ba loại nhiễu, hai mức SNR.
- 27 người nói test và 108 câu tiếng Anh; 14 người nói và 84 câu tiếng Việt; hai phiên CHiME-6. Các
  chênh lệch dưới khoảng 0,5 điểm chưa kết luận được; kết quả không cho phép khẳng định khả năng tổng
  quát ra các điều kiện, ngôn ngữ hoặc mô hình khác.
- Confidence của Whisper được tính bằng bộ giải mã Transformers, khác với bộ giải mã gốc về timestamp
  và fallback; phép kiểm tra cho thấy kết quả phụ thuộc cấu hình giải mã.
- Dữ liệu tiếng Anh tách khỏi thí nghiệm khai thác trước đó theo câu, không theo người nói. Bộ dev nhỏ
  (13 người nói) nên trọng số chọn trên dev có thể lệch so với tối ưu của test.
- "Artifact" được định nghĩa bởi phép phân rã tuyến tính 512 độ trễ; nó không đồng nhất với cảm nhận
  khi nghe và có thể tương quan với các đặc tính khác của đầu ra.
- Phần lớn các phép đối chứng bổ sung (WER-OA, oracle theo câu, phân tầng theo confidence) lấy từ lần
  chạy lại trên dữ liệu đã từng xem kết quả.
- Đề xuất cải tiến chưa được cài đặt hay kiểm chứng và không phải phương pháp mới; mức độ của đề xuất
  được ghi ở mục @sec-novelty.

Hướng tiếp theo là kiểm chứng đề xuất theo thiết kế ở mục @sec-validation, mở rộng sang nhiễu thực có nhiều phiên
thu hơn và kiểm tra với các bộ nhận dạng tiếng Việt được tinh chỉnh.
