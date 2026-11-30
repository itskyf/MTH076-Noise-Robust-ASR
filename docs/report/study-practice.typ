= Demo và liên hệ thực tế

== Demo

Gradio phát WAV và hiển thị bản chép đã lưu. Khi đổi tình huống, ứng dụng đọc gói cục bộ
`data/demo/` mà không giải mã lại. Tab A trình bày OA và Conf-OA; các tab CleanMel, PixIT, SSA và
RobustGER minh họa những cơ chế khác. Hai ca FLEURS dùng checkpoint PhoASR công khai và chỉ dùng
để minh họa. Nếu không mở được Gradio, có thể dùng hai bảng bản chép và hình phổ dưới đây.

Mẫu chính là câu `VIVOSDEV14_163` của phần test VIVOS, đọc «Chú bộ đội qua những câu chuyện của ông mới gần
gũi làm sao» (14 token). Cùng một câu, cùng Whisper-large-v3 và cùng bộ tăng cường, câu được pha nhiễu trắng
0 dB hoặc nhiễu điểm RIRS 0 dB. Âm sạch của câu có 1 lỗi. OA cố định giữ $w = "0,50"$ từ dev tiếng Anh. Conf-OA dùng $w = "0,449"$ ở nhiễu trắng và
$w = "0,465"$ ở nhiễu điểm RIRS. Đây là hệ số nhân với tín hiệu gốc khi trộn waveform.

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
7 lỗi và cho cùng bản chép. Trọng số OA cố định giống nhau ở hai điều kiện, còn trọng số
Conf-OA gần nhau. @demo-spectrogram cho thấy phổ của câu ở cả hai điều kiện.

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

Trọng số 0,50 lấy nguyên từ dev tiếng Anh. Gộp 84 câu test × 2 điều kiện (168 lượt, 1.920
token tham chiếu) ở cấu hình Whisper-large-v3 HF BF16 (@vivos-transfer), tỷ lệ lỗi token là 16,30% với tín hiệu nhiễu, 18,07% sau tăng cường, 14,27% với OA
cố định và 13,80% với Conf-OA; âm sạch 7,29%. OA cố định thấp hơn tín hiệu nhiễu 2,03 điểm [−3,77; −0,69].
Conf-OA thấp hơn OA cố định 0,47 điểm [−0,88; −0,05], tương ứng 9 token trên 1.920. Theo CER, bốn giá trị
là 9,52%, 10,53%, 7,69% và 7,66%, và hiệu Conf-OA trừ OA cố định là −0,02 điểm [−0,23; +0,27]: không phát
hiện được khác biệt. Đối chứng hậu nghiệm ở @sec-ablation2 dùng hằng số 0,4875 từ dev VIVOS và cho 13,85%;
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
cách trộn đổi theo phòng và theo nhà. Đây là phép chuyển điều kiện mô tả, không tính KTC. Các đoạn đã
cắt theo biên lượt đơn người nói; kết quả chưa cho biết hiệu năng khi chép cuộc họp có lời chồng lấn.

== Độ nhạy với bộ giải mã và chi phí suy luận <sec-runtime>

Confidence của Whisper phụ thuộc vào cách giải mã. Khi giải mã lại 168 lượt VIVOS test bằng bộ giải mã gốc
của OpenAI (FP16, bật timestamp và cho phép fallback, nhưng cả 672 lượt giải mã đều ở nhiệt độ 0), hiệu Conf-OA trừ OA cố định là −0,05 điểm [−0,34;
+0,20], so với −0,47 điểm [−0,88; −0,05] với cấu hình Transformers BF16; tương tác giữa hai hiệu ứng là +0,42
điểm [0,10; 0,77]. OA cố định vẫn thấp hơn tín hiệu nhiễu ở cả hai cấu hình (bộ giải mã gốc: −3,91 điểm
[−5,74; −2,35]). Hai cấu hình khác nhau ở timestamp, độ chính xác số, batch, xử lý token và phần cứng, nên
không quy hiệu ứng cho một yếu tố riêng. Chênh lệch quan sát được phụ thuộc cấu hình giải mã.

#figure(
  table(
    columns: (1.3fr, 0.95fr, 0.8fr, 0.8fr, 1.05fr),
    align: (left, right, right, right, right),
    table.header([Phương án], [Số lần nhận dạng], [RTF], [Trung vị mỗi câu], [Tương đối]),
    [OA cố định], [1], [0,130], [0,50 s], [1,00×],
    [Conf-OA], [3], [0,310], [1,17 s], [2,39×],
  ),
  caption: [Thời gian suy luận toàn pipeline (tăng cường + nhận dạng) trên một GPU RTX PRO 5000, suy luận
    từng câu, kiểm tra trên 24 lượt dev VIVOS (12 câu × 2 nhiễu, 95,06 giây âm thanh), sau khi đã nạp mô hình. RTF là thời gian xử lý chia cho thời lượng âm thanh. Gradio phát đầu ra đã lưu.],
) <runtime>

Thời gian toàn pipeline của Conf-OA bằng 2,39 lần OA cố định trong phép đo này. Cả hai
cùng dùng một lượt tăng cường; số lần nhận dạng tương ứng là ba và một.

= Kết luận và giới hạn

== Kết luận

Thêm lại tín hiệu gốc có thể giảm WER khi bộ tăng cường làm mất dấu hiệu nhận dạng.
DSA trên 428 lượt SRB 0 dB cho thấy artifact làm WER tăng nhiều hơn nhiễu dư khi thêm ở
cùng mức năng lượng cao. Ở mức thấp, phép so sánh chưa phát hiện khác biệt.

Conf-OA chưa cho thấy lợi ích tăng thêm nhất quán so với OA cố định đã hiệu chỉnh trên dev.
Hai Whisper có KTC chứa 0; với wav2vec2, Conf-OA hơn đối chứng lưới thô nhưng có WER cao
hơn đối chứng lưới mịn bổ sung hậu nghiệm. Đối chứng hằng số dev cho thấy giá trị của điều
chỉnh theo câu còn tùy cách đặt mức trộn nền. Trong các điều kiện đã thử, OA cố định là mốc
để đánh giá lợi ích và chi phí của phương án thích nghi.

Đề xuất ở @sec-proposal chuyển mục tiêu sang lỗi của chính các ứng viên đã giải mã và giữ
baseline khi lợi ích ước lượng nhỏ. Nhóm chưa huấn luyện hay đánh giá bộ ước lượng.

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
