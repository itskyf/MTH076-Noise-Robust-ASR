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
Chi tiết lưới trọng số và các kiểm tra hậu nghiệm ở @sec-metrics[mục]. Phân tích cơ chế dùng riêng $s$ và $n$ (@sec-mechanism[mục]). Các đối chứng dùng bản chép tham chiếu (_oracle_) đo mức giảm lỗi tối đa của phương pháp.

== Cộng lại tín hiệu gốc (observation addition)

Bộ tăng cường giảm nhiễu nhưng có thể làm mất thông tin cần cho nhận dạng.
Observation addition (OA) giữ lại một phần tín hiệu gốc bằng tổng có trọng số. Iwamoto và cộng sự đưa OA vào ASR và chứng minh nó
cải thiện tỷ số tín hiệu trên artifact khi $chevron.l hat(x), y chevron.r > 0$ @artifacts; Ochiai và cộng sự phân tích tiếp và
chọn trọng số trên tập phát triển @ochiai2024. Nhóm không đề xuất OA. Báo cáo dùng dạng nội suy của @ochiai2024 và @conf

$ z = w y + (1 - w) hat(x), quad w in [0, 1]. $ <eq-oa>

$w = 1$ giữ nguyên $y$, $w = 0$ chỉ dùng $hat(x)$; hai waveform được cộng trực tiếp, không chuẩn hóa lại mức. Khi tăng $w$,
một phần nhiễu gốc quay lại, còn biên độ artifact giảm theo hệ số $(1 - w)$ (@sec-mechanism[mục]). Báo cáo gọi $z$ là
_tín hiệu kết hợp_.

Cách đơn giản nhất, gọi là _OA cố định_, chọn trên dev một $w$ cho WER thấp nhất rồi dùng cho mọi câu; Ochiai và cộng sự chọn
trên lưới 0,0–1,0, bước 0,1 @ochiai2024. Mỗi câu cần một lần tăng cường và một lần nhận dạng (@oa-pipeline, phần A).
Trọng số này giữ cho mọi câu ở test, nên nó phụ thuộc vào cặp bộ tăng cường–bộ nhận dạng chứ không phụ thuộc vào câu.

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

== Câu hỏi nghiên cứu và phương án đối chứng <sec-questions>

Từ hai cách chọn trọng số, nhóm đặt hai câu hỏi. Một: kết hợp tín hiệu gốc và tín hiệu đã tăng cường có giảm lỗi so với dùng riêng
từng tín hiệu không? Hai: đổi trọng số theo từng câu bằng confidence có thêm lợi ích so với một trọng số cố định chọn tốt không?

Câu hỏi thứ nhất cần so tín hiệu gốc, chỉ tăng cường và OA cố định. Câu hỏi thứ hai cần so Conf-OA với OA cố định. Bảng 1–2 của
bài Conf-OA (arXiv v2) so với tín hiệu gốc, tín hiệu đã tăng cường, cách chọn một đầu vào và WER-OA, nhưng không có OA cố định chọn
trên dev @conf, nên chưa tách được lợi ích của việc kết hợp khỏi lợi ích của việc đổi trọng số theo câu. Bốn phương án chính của
nhóm là tín hiệu gốc, chỉ tăng cường, OA cố định và Conf-OA. Hai đối chứng phụ trả lời các câu hỏi hẹp hơn: Conf-Switch chọn hẳn
đầu vào có confidence cao hơn, giữ tín hiệu gốc nếu hai điểm bằng nhau, để hỏi kết hợp hay chọn một tín hiệu; OA với trọng số trung
bình $overline(w)$ dùng một trọng số bằng trung bình trọng số của Conf-OA trên dev, để hỏi lợi ích đến từ việc đổi theo câu hay chỉ
từ mức trọng số trung bình. Các oracle dùng bản chép tham chiếu để đo mức giảm lỗi tối đa; chúng được trình bày ở
@sec-conf-limits[mục], nơi chúng được dùng.
