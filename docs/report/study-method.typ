= Phương pháp: cộng lại một phần tín hiệu gốc <sec-method>

== Phát biểu bài toán <sec-problem>

Phần phân tích sâu xét trường hợp hẹp hơn bài toán chung ở @sec-survey[mục]: một kênh thu, một người nói đích và nhiễu cộng.
Tín hiệu thu được mô hình hóa là

$ y = s + n, $ <eq-signal>

trong đó $s$ là tiếng nói sạch của người nói đích và $n$ là tạp âm, cả hai là waveform 16 kHz cùng độ dài. Đây là trường hợp
riêng của @eq-degraded khi không có vang ($h$ là xung đơn vị) và không có người nói khác ($K = 0$). Mô hình khớp với dữ liệu
pha nhiễu nhân tạo (SRB, VIVOS); bản thu thực CHiME-6 có cả vang, lời nói chồng và lệch kênh nên chỉ dùng để kiểm tra chuyển
điều kiện.

Bộ tăng cường cho $hat(x) = "SE"(y)$ và bộ nhận dạng $"ASR"(dot)$ đều là mô hình huấn luyện sẵn, được giữ nguyên cùng cách
giải mã. Nhóm chỉ điều khiển tín hiệu $z$ đưa vào bộ nhận dạng, tạo từ $y$ và $hat(x)$, với mục tiêu là bản chép $"ASR"(z)$
ít lỗi nhất theo WER (@sec-metrics[mục]), chứ không phải $z$ nghe sạch nhất. Lúc suy luận chỉ có $y$, $hat(x)$ và đầu ra của
bộ nhận dạng (bản chép, confidence). Trọng số cố định được chọn bằng tham chiếu trên tập phát triển (dev) rồi chấm trên tập kiểm thử (test).
Chi tiết lưới trọng số và các kiểm tra hậu nghiệm ở @sec-metrics[mục]. Phân tích cơ chế dùng riêng $s$ và $n$ (@sec-mechanism[mục]). Các đối chứng dùng bản chép tham chiếu (_oracle_) đo dư địa của phương pháp.

== Cộng lại tín hiệu gốc (observation addition)

Bộ tăng cường giảm nhiễu nhưng có thể làm mất thông tin cần cho nhận dạng.
Observation addition (OA) giữ lại một phần tín hiệu gốc bằng tổng có trọng số @ochiai2024 @conf

$ z = w y + (1 - w) hat(x), quad w in [0, 1]. $ <eq-oa>

$w = 1$ giữ nguyên $y$, $w = 0$ chỉ dùng $hat(x)$; hai waveform được cộng trực tiếp, không chuẩn hóa lại mức. Khi tăng $w$,
một phần nhiễu gốc quay lại, còn biên độ artifact giảm theo hệ số $(1 - w)$ (@sec-mechanism[mục]). Báo cáo gọi $z$ là
_tín hiệu kết hợp_.

Cách đơn giản nhất, gọi là _OA cố định_, chọn trên dev một $w$ cho WER thấp nhất rồi dùng cho mọi câu; Ochiai và cộng sự chọn
trên lưới 0,0–1,0, bước 0,1 @ochiai2024. Mỗi câu cần một lần tăng cường và một lần nhận dạng (@oa-pipeline, phần A).

== Chọn trọng số theo từng câu bằng confidence

Li và cộng sự chọn $w$ cho từng câu từ confidence của bộ nhận dạng trên hai đầu vào @conf; báo cáo gọi cách này là _Conf-OA_:

$ w = (c(y)) / (c(y) + c(hat(x)) + epsilon), quad epsilon = 10^(-8), $ <eq-confoa>

trong đó $c(dot) in [0, 1]$ là confidence của cả câu và $epsilon$ chỉ để tránh chia cho 0. Đầu vào được bộ nhận dạng "tự tin"
hơn nhận trọng số lớn hơn; Conf-OA không có tham số nào phải chọn trên dev. Confidence là điểm của mô hình, không nhất thiết là
xác suất bản chép đúng. Với Whisper, nhóm dùng hàm mũ của log-xác suất trung bình các token (đơn vị từ con) khi giải mã greedy,
không timestamp, tức không dự đoán mốc thời gian. Giải mã greedy chọn token có xác suất cao nhất ở mỗi bước. Bài gốc lấy trung bình theo đoạn có trọng số, nên đây là một xấp xỉ. Với wav2vec2, mô hình CTC dự đoán một nhãn
cho mỗi khung âm thanh; confidence của token là giá trị nhỏ nhất của confidence khung (entropy Tsallis, $q = "0,33"$) trên các
khung của token, và confidence câu là trung bình nhân confidence các token (phương trình 5 của bài Conf-OA). Conf-OA cần ba lần
nhận dạng mỗi câu: hai lần trên hai đầu vào và một lần trên tín hiệu kết hợp (@oa-pipeline, phần B).

#figure(
  placement: auto,
  image("figures/oa-pipeline-report.svg", width: 88%,
    alt: "Hai sơ đồ: OA cố định dùng một trọng số chọn trên dev; Conf-OA nhận dạng riêng hai đầu vào để tính trọng số từ confidence."),
  caption: [Hai cách tạo tín hiệu kết hợp $z$ (@eq-oa). (A) OA cố định: $w$ chọn trên dev. (B) Conf-OA: $w$ suy ra từ confidence
    $c(dot)$ của hai bản chép khi nhận dạng $y$ và $hat(x)$ (@eq-confoa), nên cần thêm hai lần nhận dạng. Khối xanh lá là phần OA
    thêm vào. Sơ đồ do nhóm vẽ theo @ochiai2024 @conf.],
) <oa-pipeline>

== Các phương án đối chứng <sec-questions>

Bảng 1–2 của bài Conf-OA (arXiv v2) so với tín hiệu gốc, tín hiệu đã tăng cường, cách chọn một đầu vào và WER-OA @conf.
Bổ sung OA cố định với trọng số chọn trên dev theo @ochiai2024 giúp tách lợi ích của việc kết hợp khỏi lợi ích của
việc đổi trọng số theo câu. Phương án Conf-Switch chọn đầu vào có confidence cao hơn, giữ tín hiệu gốc nếu hai điểm bằng nhau.

Nhóm dùng ba oracle để phân tích dư địa. Oracle chọn đầu vào ít lỗi hơn đo mức tốt nhất khi chỉ được chọn giữa hai
tín hiệu. WER-OA kết hợp hai tín hiệu với trọng số tỷ lệ nghịch với WER thật của từng đầu vào, có thêm hằng số nhỏ
để tránh chia cho 0 @conf. Oracle theo lưới chọn bản chép ít lỗi nhất trong các trọng số đã giải mã cho từng câu.
Cả ba đều cần tham chiếu văn bản, nên chỉ dùng để phân tích kết quả (@sec-select[mục] và @sec-conf-limits[mục]).
