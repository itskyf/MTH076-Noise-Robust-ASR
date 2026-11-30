= Thiết kế thực nghiệm

Mục tiêu của thiết kế là tách ba câu hỏi: tăng cường có giúp nhận dạng không; trộn tín hiệu có giúp
không; và việc dùng confidence để chọn trọng số trộn có thêm giá trị so với một trọng số cố định được
hiệu chỉnh hay không. Mỗi câu hỏi có một phép đối chứng riêng.

== Dữ liệu và điều kiện âm học

#figure(
  table(
    columns: (1.15fr, 3.75fr),
    table.header([Thành phần], [Nội dung]),
    [Tiếng Anh (chính)], [Speech Robust Bench @speechbench, nguồn LibriSpeech test-clean: 160 câu từ 40 người nói (4 câu mỗi người, 10–45 từ),
      mỗi câu ở 7 điều kiện: sạch; nhiễu trắng, nhiễu môi trường MS-SNSD và nhiễu WHAM! ở 10 dB và 0 dB.],
    [Tiếng Việt (chuyển điều kiện)], [VIVOS corpus test @vivos: 104 câu (dev 20 câu từ 5 người nói; test 84 câu từ 14 người nói), mỗi câu pha
      nhiễu trắng Gaussian hoặc nhiễu điểm RIRS ở 0 dB. Hai loại nhiễu cộng trực tiếp vào tiếng nói; nhiễu điểm
      lấy từ RIRS_NOISES @rirs và không tạo vang phòng.],
    [Thu trong điều kiện thực], [CHiME-6 @chime6: 75 lượt nói đơn, 946 từ, 250,66 giây, 8 người nói, hai phiên thu S01 và S21; kênh 1 của mảng
      Kinect, biên lượt và bản chép do người chú giải.],
    [Bộ tăng cường], [MossFormerGAN_SE_16K của ClearerVoice-Studio @mossformergan @clearer (chính); FRCRN_SE_16K @frcrn cho phép lặp lại ở 0 dB.],
    [Bộ nhận dạng], [Whisper-large-v3 và Whisper-small @whisper (greedy, không timestamp); wav2vec2-large-960h @wav2vec2 (CTC, greedy).],
  ),
  caption: [Các thành phần của thí nghiệm. Mô hình dùng nguyên bản, không huấn luyện thêm.],
) <design-data>

Tiếng Anh là giao thức chính. Bản sạch của Speech Robust Bench trùng khít từng mẫu với LibriSpeech
test-clean, và nhiễu là nhiễu cộng. Phần dư lưu trữ $y - s$ vì vậy là nhiễu gốc với mẫu không bị cắt
biên độ. Ở 0 dB, ngưỡng $|y| >= "0,9999"$ bị chạm ở 4/160 mẫu nhiễu trắng, 7/160 mẫu WHAM! và 41/160 mẫu
MS-SNSD; với mẫu bị cắt, $y - s$ còn chứa sai số bão hòa nên chỉ là phần dư lưu trữ, không phải nhiễu vật lý
thuần. Các phép phân rã báo cáo riêng 428/480 mẫu không bão hòa (Phụ lục B). Hai loại nhiễu khác
(musan, esc50) được loại sau khi sàng lọc trên dev vì không làm giảm kết quả của Whisper.

Tiếng Việt là phép kiểm tra chuyển điều kiện: trọng số cố định 0,5 và cách tính lấy nguyên từ thí nghiệm
tiếng Anh, không tinh chỉnh trên dữ liệu tiếng Việt. Riêng phép đối chứng hằng số dev (@sec-ablation2) dùng
dev tiếng Việt. CHiME-6 là phép kiểm tra ngoài miền: nhiễu thực,
không có bản sạch đồng bộ, nên không áp dụng OPD/DSA ở đây.

== Chia tập, đối chứng và thống kê

- _Chia tập._ Tiếng Anh chia theo người nói: dev có 13 người nói và 52 câu; test có 27 người nói và
  108 câu (2.336 từ tham chiếu mỗi điều kiện, 16.352 từ cho bảy điều kiện). "Gộp bảy điều kiện" gồm điều
  kiện sạch và sáu điều kiện nhiễu; các điều kiện lặp lại cùng một câu và cùng người nói nên được xử lý
  theo cụm người nói, không coi là mẫu độc lập. VIVOS chia theo người
  nói trong phạm vi thí nghiệm. Dữ liệu tách khỏi các thí nghiệm khai thác trước đó theo câu; không
  tách được theo người nói vì các thí nghiệm đó đã chạm tới cả 40 người nói của test-clean.
- _Hiệu chỉnh._ Mọi tham số (trọng số $w$ cố định, ngưỡng) được chọn trên dev rồi áp dụng một lần lên
  test; $w$ là trọng số của tín hiệu nhiễu trong @eq-oa. Với wav2vec2, lưới thô $w in {0; "0,25"; "0,5"; "0,75"; 1}$
  được đặt trước, và lưới mịn (thêm 0,05 đến 0,4) được bổ sung sau khi xem kết quả của lưới thô. Chọn $w$
  trên dev tránh tối ưu trực tiếp trên test, nhưng việc mở rộng lưới vẫn là quyết định hậu nghiệm. Với
  FRCRN, lưới mịn được xác định trước. Các giá trị chọn bằng bản chép tham chiếu của test được gán nhãn
  oracle và không phải phương án triển khai.
- _Điều kiện giữ cố định._ Mỗi phép so sánh dùng cùng bộ giải mã, cùng đầu vào và cùng mức biên độ
  tương đối. Độ trễ tương quan chéo giữa tín hiệu gốc và tín hiệu tăng cường bằng 0 ở mọi mẫu đã
  kiểm tra. Tỉ lệ RMS (tăng cường/gốc) có trung vị 1,0 với âm sạch và 0,70–0,73 ở 0 dB.
- _Thống kê._ WER gộp bằng tổng số phép sửa chia tổng số từ tham chiếu. Khoảng tin cậy 95% lấy từ
  bootstrap ghép cặp theo cụm người nói (10.000 lần lấy mẫu); các lần lặp nhiễu của cùng một câu luôn
  cùng nằm trong một cụm. Khoảng tin cậy chứa 0 nghĩa là phân tích này không phát hiện được khác biệt;
  nó không chứng minh hai phương án tương đương, vì báo cáo không đặt biên tương đương và không làm
  kiểm định tương đương. Khoảng không chứa 0 cũng chưa cho biết lợi ích thực tế có lớn hay không. Với 27
  người nói test, độ rộng khoảng tin cậy khác nhau theo từng phép so sánh nên được báo cáo kèm từng kết
  quả.
- _Đơn vị tiếng Việt._ "WER" tiếng Việt trong báo cáo là tỷ lệ lỗi token tách theo khoảng trắng, gần
  với đơn vị tiếng, khác với từ ngữ nghĩa. Báo cáo kèm tỷ lệ lỗi ký tự (CER, tính cả khoảng trắng).
  Chuẩn hóa gồm NFC, chữ thường, bỏ dấu câu, giữ dấu tiếng Việt và chữ đ.

#figure(
  table(
    columns: (1.2fr, 2.25fr, 1.45fr),
    table.header([Nhãn bằng chứng], [Nội dung], [Phạm vi diễn giải]),
    [Kết quả chính thức], [Speech Robust Bench tiếng Anh, 27 người nói test giữ riêng, tham số chọn trên dev], [Căn cứ chính cho các nhận định],
    [Chạy lại chẩn đoán (cùng đường dẫn)], [Cùng dữ liệu 0 dB đã từng xem kết quả, giải mã lại trong một pipeline để có các đối chứng bổ sung], [Đối chứng phụ; không thay giá trị chính thức],
    [Chẩn đoán phụ thuộc tham chiếu], [OPD/DSA, WER-OA, chọn trọng số theo bản chép tham chiếu], [Không phải phương án triển khai],
    [Chuyển điều kiện: VIVOS], [84 câu test, 14 người nói, nhiễu cộng 0 dB], [Mô tả cho dữ liệu đã chọn],
    [Chuyển điều kiện: CHiME-6], [75 lượt nói đơn của hai phiên thu], [Chỉ mô tả; không suy rộng],
    [Bài báo công bố], [Số liệu trong công trình được trích], [Giao thức của tác giả bài báo],
    [Giả thuyết, đề xuất], [Chưa kiểm chứng], [Không dùng làm kết quả],
  ),
  caption: [Các loại bằng chứng dùng trong báo cáo. Mục 9–11 ghi nhãn khi dùng loại khác với kết quả chính thức.
    Giá trị chạy lại không thay cho giá trị chính thức.],
) <evidence-types>

== Các phép đối chứng

#figure(
  table(
    columns: (1.6fr, 2.3fr, 2fr),
    table.header([Câu hỏi], [Đối chứng], [Mục đích]),
    [Tăng cường có giúp nhận dạng không?], [Tín hiệu nhiễu so với tín hiệu tăng cường, theo từng điều kiện], [Đánh giá độ bền],
    [Trộn tín hiệu có giúp không?], [Tín hiệu nhiễu, tăng cường, OA cố định, Conf-OA], [Ablation: giá trị của tăng cường và của trộn],
    [Confidence theo câu có thêm giá trị không?], [OA cố định, Conf-OA, hằng số bằng trung bình trọng số Conf-OA trên dev], [Ablation: giá trị của thích nghi theo câu],
    [Trộn mềm khác chọn một đầu ra không?], [Chuyển cứng theo confidence so với trộn; các oracle dùng tham chiếu], [Ablation: giá trị của trộn],
    [Đổi trọng số theo khung có giúp không?], [OA theo câu, OA theo khung, hằng số cùng trọng số trung bình], [Ablation phụ (Phụ lục C)],
  ),
  caption: [Năm phép đối chứng và câu hỏi tương ứng. Ba phép đầu là trọng tâm; các phép còn lại tóm tắt.],
) <ablation-map>

Ba phép đầu trả lời trực tiếp câu hỏi nghiên cứu và trình bày ở mục 9. Phép thứ tư làm rõ vì sao
trộn khác với lựa chọn. Phép thứ năm chỉ giúp thấy hạn chế về độ phân giải thời gian và được tóm
tắt; chi tiết ở Phụ lục C.
