= Demo và liên hệ thực tế

Mục này xem phương pháp áp dụng được thế nào ngoài điều kiện chính: một demo tiếng Việt, phép chuyển điều
kiện sang VIVOS và CHiME-6, rồi chi phí suy luận. Các kết quả ở đây là bằng chứng bổ trợ, không thành câu
hỏi nghiên cứu riêng.

== Demo

Demo là ứng dụng Gradio của nhóm (nhánh `feat/asr-demo`). Giao diện ghi rõ "Cached inference result": ứng
dụng phát các đoạn âm thanh đã lưu và hiện bản chép đã lưu của cùng một câu, không chạy suy luận trực tiếp.
Cách làm này không phụ thuộc vào GPU hay mạng, và nếu âm thanh gặp sự cố thì báo cáo và slide có sẵn bảng
bản chép và hình phổ. Tab A trình bày Track A; các tab còn lại (CleanMel, PixIT, SSA, RobustGER) dùng để
trả lời câu hỏi và không phải là nghiên cứu song song (Phụ lục E).

Mẫu chính là câu `VIVOSDEV14_163` của phần test VIVOS, đọc «Chú bộ đội qua những câu chuyện của ông mới gần
gũi làm sao» (14 token). Cùng một câu, cùng Whisper-large-v3 và cùng bộ tăng cường, câu được pha nhiễu trắng
0 dB hoặc nhiễu điểm RIRS 0 dB. Âm sạch của câu có 1 lỗi. Trọng số Conf-OA là trọng số của waveform có
nhiễu: ở nhiễu trắng $S' = "0,639" / ("0,639" + "0,786") = "0,449"$, tức 45% tín hiệu gốc cộng 55% tín hiệu tăng
cường; OA cố định dùng 0,5.

#figure(
  table(
    columns: (1.05fr, 2.55fr, 0.55fr, 0.6fr),
    align: (left, left, right, right),
    table.header([Phương án], [Bản chép, nhiễu trắng 0 dB], [Lỗi token], [Confidence]),
    [Tham chiếu], [Chú bộ đội qua những câu chuyện của ông mới gần gũi làm sao], [], [],
    [Có nhiễu], [Chú bộ đổi qua những câu chuyện của ông mới dòng dữ vậy.], [5], [0,639],
    [Tăng cường], [Chú bộ đổi qua những câu chuyện của ông mới còn nghĩ là...], [5], [0,786],
    [OA cố định 0,5], [Chú bộ đội qua những câu chuyện của ông mới gần gửi lại.], [3], [0,724],
    [Conf-OA], [Chú bộ đội qua những câu chuyện của ông mới gần rủ lần này. ($S' = "0,449"$)], [3], [0,668],
  ),
  caption: [Bản chép của câu demo ở nhiễu trắng 0 dB (14 token tham chiếu). Số lỗi tính theo token tách khoảng
    trắng. Nguồn: kết quả suy luận đã lưu của nhóm.],
) <demo-transcript>

#figure(
  table(
    columns: (1.05fr, 2.55fr, 0.55fr, 0.6fr),
    align: (left, left, right, right),
    table.header([Phương án], [Bản chép, nhiễu điểm RIRS 0 dB], [Lỗi token], [Confidence]),
    [Có nhiễu], [Chú bộ đòi qua những câu chuyện của ông mới lần nữa rồi.], [5], [0,670],
    [Tăng cường], [Chú bộ đổi qua những câu chuyện của ông mới gần gũi lành.], [3], [0,769],
    [OA cố định 0,5], [Chúa bộ đòi qua những câu chuyện của ông hỡi lòng rủi lòng.], [7], [0,728],
    [Conf-OA], [Chúa bộ đòi qua những câu chuyện của ông hỡi lòng rủi lòng. ($S' = "0,465"$)], [7], [0,734],
  ),
  caption: [Cùng câu và cùng hệ thống ở nhiễu điểm RIRS 0 dB. Nhiễu điểm được cộng trực tiếp, không tạo vang.],
) <demo-transcript-rirs>

Ở nhiễu trắng, hai cách trộn giữ được cụm mở đầu «Chú bộ đội» và giảm số lỗi từ 5 xuống 3, trong khi chỉ
tăng cường vẫn có 5 lỗi. Ở nhiễu điểm RIRS, chỉ tăng cường cho ít lỗi nhất (3 lỗi), còn cả hai cách trộn lên
7 lỗi; Conf-OA đặt $S' = "0,465"$, gần 0,5, nên cho cùng bản chép với OA cố định. Cùng một trọng số vì vậy tạo
hai kết quả trái chiều theo loại nhiễu. @demo-spectrogram cho thấy phổ của câu ở cả hai điều kiện.

#figure(
  image("figures/spectrogram-demo.png", width: 100%),
  caption: [Phổ của câu demo ở hai điều kiện nhiễu, cùng thang màu. Cửa sổ Hann 32 ms, bước 16 ms, thang dB
    so với công suất phổ. Hình do nhóm vẽ từ dữ liệu đã lưu.],
) <demo-spectrogram>

Mẫu và hai điều kiện được chọn sau khi xem kết quả để cho thấy hai chiều ngược nhau; đây không phải bằng
chứng định lượng đại diện, và hai ca này không chứng minh Conf-OA hơn OA cố định. So sánh chính dùng toàn
bộ 84 câu test ở @sec-vivos.

== Tiếng Việt: kiểm tra chuyển điều kiện trên VIVOS <sec-vivos>

#figure(
  image("figures/vivos-transfer.png", width: 82%),
  caption: [Tỷ lệ lỗi token (%) trên 84 câu VIVOS test từ 14 người nói, cùng Whisper-large-v3 trong mọi
    phương án và cùng tiếng nói sạch cho hai loại nhiễu. Thanh sai số là KTC 95% theo cụm người nói.],
) <vivos-transfer>

Trọng số 0,5 lấy nguyên từ thí nghiệm tiếng Anh và không được tinh chỉnh trên dữ liệu tiếng Việt. Gộp hai loại
nhiễu (@vivos-transfer), tỷ lệ lỗi token là 16,30% với tín hiệu nhiễu, 18,07% sau tăng cường, 14,27% với OA
cố định và 13,80% với Conf-OA; âm sạch 7,29%. OA cố định thấp hơn tín hiệu nhiễu 2,03 điểm [−3,77; −0,69].
Conf-OA thấp hơn OA cố định 0,47 điểm [−0,88; −0,05], tương ứng 9 token trên 1.920. Theo CER, bốn giá trị
là 9,52%, 10,53%, 7,69% và 7,66%, và hiệu Conf-OA trừ OA cố định là −0,02 điểm [−0,23; +0,27]: không phát
hiện được khác biệt. Hằng số dev của phép đối chứng ở @sec-ablation2 dùng dev tiếng Việt và cho 13,85%;
Conf-OA thấp hơn hằng số này 0,05 điểm [−0,43; +0,30].

Tác dụng của tăng cường vẫn đổi theo loại nhiễu như ở tiếng Anh: có hại với nhiễu trắng (+5,63 điểm [1,20;
9,79]) và có lợi với nhiễu điểm RIRS (−2,08 điểm [−4,34; −0,11]). Có ba lưu ý. Đơn vị là token tách theo
khoảng trắng, không phải từ ngữ nghĩa. Nhiễu điểm RIRS được cộng trực tiếp vào tiếng nói và không tạo vang
phòng, nên kết quả không nói gì về điều kiện vang. Phép thử không cô lập ngôn ngữ làm nguyên nhân của bất kỳ
khác biệt nào so với tiếng Anh. Phân tích độ nhạy bỏ các lượt chứa chữ số (tập lượt phụ thuộc vào đầu ra)
cho Conf-OA trừ OA cố định −0,61 điểm [−0,98; −0,28].

== Chuyển điều kiện: bản thu trong nhiễu thực (CHiME-6)

#figure(
  image("figures/chime6-transfer.png", width: 100%),
  caption: [WER (%) của 75 lượt nói đơn trong CHiME-6 eval (hai phiên S01 và S21), theo phòng. Trọng số 0,5
    giữ nguyên từ thí nghiệm tiếng Anh; không dùng dữ liệu CHiME-6 để chọn hệ số.],
) <chime6-transfer>

Theo mô tả, cả hai cách trộn có WER thấp hơn tín hiệu gốc ở cả sáu tổ hợp phiên–phòng (@chime6-transfer): bếp
33,89% xuống 30,87% (OA cố định) và 31,54% (Conf-OA); phòng ăn 21,55% xuống 17,43% và 16,95%; phòng
khách 28,94% xuống 23,83% và 23,40%. Chỉ tăng cường làm WER tăng nhiều nhất ở bếp (33,89% lên 50,67%). Thứ tự giữa hai
cách trộn đổi theo phòng và theo nhà. Đây là mô tả trên hai phiên thu độc lập và các đoạn nói đơn được chọn,
không đủ để suy rộng hay ước lượng khoảng tin cậy; dữ liệu đã cắt theo biên lượt nói và không có cặp
tham chiếu sạch–nhiễu.

== Độ nhạy với bộ giải mã và chi phí suy luận <sec-runtime>

Confidence của Whisper phụ thuộc vào cách giải mã. Khi giải mã lại 168 lượt VIVOS test bằng bộ giải mã gốc
của OpenAI (FP16, có timestamp và fallback nhiệt độ), hiệu Conf-OA trừ OA cố định là −0,05 điểm [−0,34;
+0,20], so với −0,47 điểm [−0,88; −0,05] với cấu hình Transformers BF16; tương tác giữa hai hiệu ứng là +0,42
điểm [0,10; 0,77]. OA cố định vẫn thấp hơn tín hiệu nhiễu ở cả hai cấu hình (bộ giải mã gốc: −3,91 điểm
[−5,74; −2,35]). Hai cấu hình khác nhau ở timestamp, độ chính xác số, batch, xử lý token và phần cứng, nên
không quy hiệu ứng cho một yếu tố riêng. Lợi ích tăng thêm của Conf-OA vì vậy phụ thuộc cấu hình giải mã.

#figure(
  table(
    columns: (1.3fr, 0.95fr, 0.8fr, 0.8fr, 1.05fr),
    align: (left, right, right, right, right),
    table.header([Phương án], [Số lần nhận dạng], [RTF], [Thời gian mỗi câu], [Tương đối]),
    [OA cố định], [1], [0,130], [0,50 s], [1,00×],
    [Conf-OA], [3], [0,310], [1,17 s], [2,39×],
  ),
  caption: [Thời gian suy luận toàn pipeline (tăng cường + nhận dạng) trên một GPU RTX PRO 5000, suy luận
    từng câu, kiểm tra trên 24 câu dev (95,06 giây âm thanh), sau khi đã nạp mô hình.],
) <runtime>

@runtime cho thấy ba lần nhận dạng thay vì một không đồng nghĩa với thời gian toàn pipeline gấp ba: trong lần
đo này Conf-OA mất 2,39 lần thời gian của OA cố định, vì bước tăng cường và nhập xuất âm thanh giữ nguyên.
Với các mô hình Whisper, phần chi phí này đi kèm một lợi ích độ chính xác mà phân tích không phát hiện được.

= Kết luận và giới hạn

== Kết luận

Báo cáo trả lời ba phần của câu hỏi nghiên cứu, trong phạm vi các điều kiện đã thử.

- _Vì sao tăng cường không phải lúc nào cũng cải thiện ASR?_ Trong thí nghiệm của nhóm, MossFormerGAN bỏ được 16
  đến 22 dB nhiễu nhưng để lại artifact mạnh hơn nhiễu dư 6 đến 8 dB. Ở mức năng lượng của artifact, thêm
  artifact vào thành phần đích cho WER cao hơn thêm nhiễu dư 3,64 điểm [2,79; 4,54] với Whisper-large-v3; ở
  mức năng lượng của nhiễu dư, phân tích không phát hiện khác biệt (+0,13 điểm [−0,04; +0,34]). Kết quả áp
  dụng cho bộ tăng cường, dữ liệu, định nghĩa phép chiếu và mức năng lượng đã thử. Tác dụng của tăng cường
  khác nhau giữa Whisper (có hại ở nhiễu trắng 0 dB, +7,32 điểm [5,11; 9,77]) và wav2vec2 (có lợi ở mọi điều
  kiện nhiễu), nhưng phép so sánh này không tách được kích thước, dữ liệu huấn luyện hay kiến trúc.
- _Làm thế nào hạn chế tác động tiêu cực?_ Trộn tín hiệu gốc với tín hiệu tăng cường giảm biên độ artifact;
  OA cố định có WER thấp hơn cả hai đầu vào ở cả ba bộ nhận dạng. Trọng số nên được hiệu chỉnh cho từng cặp
  bộ tăng cường–bộ nhận dạng: khoảng 0,25–0,5 với Whisper và 0,1 với wav2vec2, trong đó 0,1 đến từ lưới mịn
  bổ sung hậu nghiệm.
- _Confidence có phải căn cứ phù hợp để chọn mức tăng cường?_ Một phần. Confidence xếp hạng khá tốt đầu vào
  nào ít lỗi hơn (AUROC 0,75 và 0,87), nhưng với Whisper $S'$ nằm quanh 0,5 và Conf-OA không phát hiện được
  khác biệt so với OA cố định hay hằng số dev. Với wav2vec2, Conf-OA tốt hơn hằng số dev nhưng không tốt
  hơn OA cố định chọn trên lưới mịn. Trộn mềm chịu được lỗi xếp hạng tốt hơn chuyển cứng trong các lần chạy này.

*Khuyến nghị thực tế, có bằng chứng trong các điều kiện đã thử:* chọn OA cố định với trọng số hiệu chỉnh trên
dev cho từng cặp bộ tăng cường–bộ nhận dạng làm phương án đầu tiên, rồi kiểm tra lại khi đổi miền dữ liệu. Khi
không có dữ liệu dev có nhãn, Conf-OA là phương án không cần nhãn, tốn thêm 2,39 lần thời gian trong lần
đo này và chưa có bằng chứng tốt hơn OA cố định.

*Cải tiến chưa kiểm chứng:* ước lượng lỗi của ba hỗn hợp ứng viên quanh $w_0$ rồi quay về $w_0$ khi lợi ích ước
lượng nhỏ (@sec-proposal). Đề xuất cần huấn luyện bộ ước lượng, chưa được cài đặt hay đo, và không phải kết quả
của báo cáo.

Về đóng góp, nhóm đã cài đặt lại OA và Conf-OA, xây dựng bộ đối chứng tách giá trị của trộn khỏi giá trị của
việc dùng confidence, kiểm toán lại phép phân rã OPD trước khi dùng kết quả DSA, và dùng các hạn chế cụ thể
của Conf-OA làm điểm xuất phát cho đề xuất ở @sec-limits và @sec-proposal.

== Giới hạn

- Một bộ tăng cường cho thí nghiệm chính; bộ thứ hai (FRCRN) chỉ lặp lại ở ba điều kiện 0 dB. Tiếng Anh là
  tiếng đọc LibriSpeech với nhiễu cộng tổng hợp; ba loại nhiễu, hai mức SNR.
- 27 người nói test và 108 câu tiếng Anh; 14 người nói và 84 câu tiếng Việt; hai phiên CHiME-6. Độ rộng khoảng
  tin cậy khác nhau theo từng phép so sánh; khoảng chứa 0 chỉ có nghĩa là không phát hiện được khác biệt, không
  phải bằng chứng hai phương án tương đương. Kết quả không cho phép khẳng định khả năng tổng quát ra các điều
  kiện, ngôn ngữ hoặc mô hình khác.
- Lưới mịn của wav2vec2 được bổ sung sau khi xem kết quả của lưới thô; kết luận so sánh Conf-OA với OA cố định
  ở wav2vec2 phụ thuộc vào lưới này.
- Confidence của Whisper được tính bằng bộ giải mã Transformers; phép kiểm tra với bộ giải mã gốc cho thấy
  kết quả phụ thuộc cấu hình giải mã.
- Dữ liệu tiếng Anh tách khỏi các thí nghiệm khai thác trước đó theo câu, không theo người nói. Bộ dev nhỏ
  (13 người nói) nên trọng số chọn trên dev có thể lệch so với trọng số tốt nhất trên test.
- "Artifact" được định nghĩa bởi phép phân rã tuyến tính 512 độ trễ; nó không đồng nhất với cảm nhận khi
  nghe và có thể tương quan với các đặc tính khác của đầu ra.
- Các đối chứng bổ sung (WER-OA, oracle theo câu, phân tầng theo confidence, hằng số dev) lấy từ lần chạy lại trên
  dữ liệu đã từng xem kết quả hoặc được thêm hậu nghiệm.
- Đề xuất cải tiến chưa được cài đặt hay đo; quan hệ với các công trình trước ở @sec-prior.

Hướng tiếp theo là đánh giá đề xuất theo thiết kế ở @sec-validation, mở rộng sang bản thu thực có nhiều phiên
hơn và thử với các bộ nhận dạng tiếng Việt được tinh chỉnh.
