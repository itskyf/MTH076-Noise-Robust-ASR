= Phương pháp: kết hợp tín hiệu gốc và tín hiệu đã tăng cường <sec-method>

== OA kết hợp tín hiệu gốc và tín hiệu đã tăng cường ra sao?

Gọi $y$ là tín hiệu thu có nhiễu và $hat(x) = "SE"(y)$ là đầu ra của bộ tăng cường. Bộ nhận dạng được giữ nguyên.
Bộ tăng cường loại phần lớn nhiễu nhưng có thể để lại artifact; tín hiệu gốc thì ngược lại, không có artifact nhưng còn nguyên nhiễu.
Vì vậy Observation Addition (OA) lấy tổng có trọng số của hai tín hiệu này @ochiai2024 @conf:

$ z = w y + (1 - w) hat(x), quad w in [0, 1]. $ <eq-oa>

$w$ là trọng số biên độ của waveform gốc: $w = 1$ giữ nguyên $y$, $w = 0$ chỉ dùng $hat(x)$. Khi tăng $w$, một phần nhiễu
gốc quay lại, còn biên độ artifact giảm theo hệ số $(1 - w)$ (@sec-mechanism[mục]). Báo cáo gọi $z$ là _tín hiệu kết hợp_.

== OA cố định: một trọng số chọn trên dev cho mọi câu

Cách đơn giản nhất là chọn một $w$ trên tập dev theo WER rồi dùng cho mọi câu. Ochiai và cộng sự chọn trên lưới 0,0–1,0,
bước 0,1 @ochiai2024. Mỗi câu chỉ cần một lần tăng cường và một lần nhận dạng (@oa-pipeline, phần A).

== Conf-OA: mỗi câu một trọng số, suy ra từ confidence của bộ nhận dạng

Li và cộng sự chọn $w$ riêng cho từng câu từ confidence mà bộ nhận dạng trả về cho hai đầu vào @conf:

$ w = (c(y)) / (c(y) + c(hat(x)) + epsilon), quad epsilon = 10^(-8). $ <eq-confoa>

Đầu vào nào được bộ nhận dạng "tự tin" hơn thì nhận trọng số lớn hơn. Với Whisper, nhóm dùng hàm mũ của log-xác suất trung
bình các token sinh ra (giải mã greedy, không timestamp); bài gốc lấy trung bình theo đoạn có trọng số, nên đây là một xấp xỉ.
Với wav2vec2 (CTC), confidence của token là giá trị nhỏ nhất của confidence khung (dựa trên entropy Tsallis) trên đoạn khung của
token, và confidence của câu là trung bình nhân các token, theo phương trình 5 của bài. Conf-OA cần ba lần nhận dạng mỗi câu:
hai lần để lấy confidence của hai đầu vào và một lần cho tín hiệu kết hợp (@oa-pipeline, phần B).

#figure(
  image("figures/oa-pipeline-report.svg", width: 66%),
  caption: [Hai cách tạo tín hiệu kết hợp. (A) OA với trọng số cố định chọn trên dev. (B) Conf-OA: trọng số suy ra từ
    confidence của hai bản chép đầu vào. Sơ đồ do nhóm vẽ theo @ochiai2024 @conf.],
) <oa-pipeline>

== Lợi ích của Conf-OA đến từ đâu, và nhóm kiểm tra bằng những phép đối chứng nào? <sec-questions>

Bài Conf-OA so sánh với tín hiệu gốc, tín hiệu đã tăng cường, cách chọn hẳn một đầu vào và WER-OA, nhưng Bảng 1–2 của bài (bản arXiv v2)
không có hàng OA với trọng số cố định chọn theo WER trên dev @conf. Thế nhưng đây lại chính là cách Ochiai và cộng sự đã dùng
@ochiai2024. Vậy lợi ích của Conf-OA đến từ việc kết hợp hai tín hiệu, hay từ việc đổi trọng số theo từng câu?
Nhóm tách câu hỏi này thành ba phép đối chứng, giữ nguyên bộ tăng cường, bộ nhận dạng và cách giải mã:

+ *Kết hợp có tốt hơn dùng riêng từng tín hiệu không?* So sánh tín hiệu gốc, tín hiệu đã tăng cường, OA cố định và Conf-OA
  (@sec-oa-effect[mục]).
+ *Đổi trọng số theo câu có thêm lợi ích không?* So sánh Conf-OA với OA cố định chọn trên dev, và với OA dùng trọng số cố định
  $overline(w)$ bằng trung bình các trọng số Conf-OA trên dev. Đối chứng này giữ đúng mức trung bình của Conf-OA nhưng bỏ phần thay đổi theo câu
  (@sec-conf-role[mục]).
+ *Kết hợp tuyến tính khác chọn hẳn một tín hiệu thế nào?* So sánh với Conf-Switch (chọn đầu vào có confidence cao hơn). Để đo dư địa, nhóm dùng thêm
  ba phương án có bản chép tham chiếu (oracle): chọn tín hiệu ít lỗi hơn; WER-OA (thay confidence bằng WER thật
  của hai đầu vào trong @eq-confoa); và chọn trọng số tốt nhất trong các trọng số đã giải mã (@sec-select[mục]).

Ngoài ba câu hỏi trên, @sec-mechanism[mục] dùng phép phân rã tín hiệu để giải thích _vì sao_ kết hợp có lợi. Phép phân rã cần
tham chiếu sạch nên chỉ là công cụ phân tích, không phải một bước của OA hay Conf-OA lúc suy luận.
