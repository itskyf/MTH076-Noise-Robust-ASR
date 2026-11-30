= Hướng phân tích chuyên sâu: Observation Addition và Conf-OA

== Vì sao tăng cường có thể làm tăng WER? <sec-problem>

Bộ tăng cường tiếng nói (speech enhancement, SE) cố khôi phục tín hiệu gần với tiếng nói sạch.
Bộ nhận dạng cần giữ được các dấu hiệu phân biệt từ. Một bộ tăng cường có thể giảm nhiễu nhưng
làm mất các dấu hiệu đó hoặc để lại artifact (sai lệch do xử lý). Nhóm dùng OPD và DSA để khảo sát
các thành phần sai số, rồi so sánh OA cố định với Conf-OA để đo giá trị của việc chọn mức trộn
theo từng câu. @artifacts @ochiai2024 @cleanmel @conf

== Giải thích: nhiễu còn sót lại và sai lệch do quá trình xử lý

Gọi $y$ là tín hiệu gốc có nhiễu và $hat(x) = "SE"(y)$ là tín hiệu sau tăng cường.
Nhóm dùng phép phân rã dựa trên chiếu trực giao (OPD) với một nguồn tiếng nói đích.
Mô hình nhiều người nói của Ochiai và cộng sự có thêm thành phần lời nói cạnh tranh (§III-B). @ochiai2024

$ hat(x) = t + N + A = s_"target" + e_"noise" + e_"artif" $ <eq-opd>

#figure(
  image("figures/opd-decomposition.svg", width: 100%),
  caption: [Ba thành phần trực giao của tín hiệu sau tăng cường (theo phép phân rã của @ochiai2024)
    và cách hiểu bằng hình học. Thành phần đích và nhiễu dư nằm trong không gian sinh bởi các bản dịch
    trễ của tiếng nói và nhiễu; artifact là phần vuông góc với không gian đó.],
) <opd-decomposition>

- $t$ là hình chiếu của $hat(x)$ lên không gian sinh bởi các bản dịch trễ của tiếng nói sạch.
- $N$ là nhiễu dư, phần chiếu bổ sung khi mở rộng không gian để chứa cả các bản dịch trễ của nhiễu.
- $A$ là artifact, phần của $hat(x)$ nằm vuông góc với không gian mở rộng.

Phép chiếu dùng tín hiệu hữu hạn và giả định nhiễu cộng với tham chiếu sạch–nhiễu đồng bộ.
$t$ được tính từ đầu ra tăng cường, còn bản sạch dùng để xác định không gian chiếu. Chi tiết và
kiểm tra số học nằm ở Phụ lục B.

Trong phân tích thay đổi trực tiếp biên độ (direct scaling analysis, DSA), nhóm giữ $t$, thêm lại
riêng $N$ hoặc $A$ rồi giải mã. Để so sánh ở cùng năng lượng, nhóm điều chỉnh biên độ phần thêm vào đến
mức của $A$ hoặc mức của $N$. DSA cần tham chiếu sạch–nhiễu và dùng để chẩn đoán (@sec-dsa-results). @ochiai2024

== Giải pháp: trộn tín hiệu gốc với tín hiệu đã tăng cường

Observation Addition nội suy tín hiệu nhiễu $y$ với tín hiệu đã tăng cường $hat(x)$ theo một hệ số
$w in [0, 1]$ @ochiai2024 @conf:

$ z = w y + (1 - w) hat(x) $ <eq-oa>

$w$ là hệ số của tín hiệu gốc: $w = 1$ giữ nguyên $y$, còn $w = 0$ dùng $hat(x)$. Không gian chiếu chứa $y$
nên artifact của $y$ bằng 0 theo định nghĩa này. Biên độ artifact trong $z$ bằng $(1 - w)$ lần biên độ
artifact trong $hat(x)$; đây là hệ số biên độ. Khi tăng $w$, OA cũng đưa nhiễu gốc trở lại.
Với điều kiện $chevron.l hat(x), y chevron.r > 0$ của Mệnh đề 1, tỷ số tín hiệu trên artifact (SAR)
tăng đơn điệu theo $w$ trong khoảng từ 0 đến 1.
WER của từng mức trộn được đo riêng. @ochiai2024

== OA với trọng số cố định

Cách đơn giản nhất là chọn trước một $w$ cố định trên tập phát triển (dev), rồi áp dụng cho mọi câu.
Ochiai và cộng sự chọn $w$ theo WER trên tập phát triển, trên lưới từ 0,0 đến 1,0 với bước 0,1
(§VII-A, §VIII-A và §VIII-B của bài báo). @ochiai2024 Khi suy luận, pipeline gồm một lần
tăng cường, một phép trộn và một lần nhận dạng (@oa-pipeline, phần A).

== OA điều khiển bằng confidence của bộ nhận dạng

Conf-OA điều chỉnh $w$ theo từng câu từ độ tin cậy mà chính bộ nhận dạng trả về cho hai tín hiệu đầu
vào @conf:

$ S' = (c(y)) / (c(y) + c(hat(x)) + epsilon) $ <eq-confoa>

Conf-OA đặt $w = S'$. $c(y)$ và $c(hat(x))$ là điểm confidence của bộ nhận dạng ở hai đầu vào,
với $epsilon = 10^(-8)$ để ổn định phép chia. Điểm cao hơn cho hệ số waveform lớn hơn.

Với Whisper, phương trình 4 của @conf lấy trung bình $exp(overline(ell)_k)$ có trọng số $T_k$.
$K$ là số đoạn, $k = 1, ..., K$ là chỉ số đoạn, $T_k$ là số token và $overline(ell)_k$ là
log-xác suất trung bình của đoạn $k$. Lần chạy chính của nhóm dùng HF Transformers greedy,
không timestamp, lấy hàm mũ của log-xác suất trung bình đến EOT. Cách tính này xấp xỉ cách lấy điểm
theo đoạn trên Whisper gốc (@sec-runtime).

Với CTC, nhóm tính điểm từng khung từ entropy Tsallis ($q = "0,33"$) và chuẩn hóa theo hàm mũ.
Điểm token là giá trị nhỏ nhất trên dải khung greedy liên tiếp của cùng nhãn khác blank.
Confidence cấp câu là trung bình nhân của các điểm token (phương trình 5). Biến thể theo khung
dùng điểm từng khung, kể cả blank (Phụ lục C). @conf

Conf-OA cần ba lần nhận dạng cho mỗi câu: hai lần cho hai đầu vào để lấy confidence và một lần cho tín
hiệu trộn (@oa-pipeline, phần B). OA cố định chỉ cần một lần.

#figure(
  image("figures/oa-pipeline-report.svg", width: 73%),
  caption: [Hai pipeline trộn tín hiệu. Phần A: OA với trọng số cố định. Phần B: Conf-OA, trong đó trọng số
    $S'$ suy ra từ confidence của hai bản chép đầu vào. Sơ đồ do nhóm vẽ theo @ochiai2024 @conf.],
) <oa-pipeline>

_Chuyển cứng_ (Conf-Switch) chọn đầu vào có confidence cao hơn, ưu tiên tín hiệu gốc khi hòa.
_WER-OA_ (phương trình 2 của @conf) tính $w$ từ hai nghịch đảo WER đã ổn định bằng $epsilon$ rồi
giải mã tín hiệu trộn. Đối chứng này cần bản chép tham chiếu, cũng như hai oracle chọn đầu mút ít
lỗi hơn và chọn ứng viên ít lỗi nhất trên lưới đã giải mã. Ba đối chứng trả lời ba câu hỏi khác nhau
(@headroom).

== Câu hỏi nghiên cứu của nhóm <sec-question>

Hai công trình gần nhất dùng hai loại đối chứng khác nhau. Ochiai và cộng sự dùng OA cố định với trọng số
chọn theo WER trên tập phát triển, lưới 0,0 đến 1,0 bước 0,1 (§VII-A, §VIII-A và §VIII-B) @ochiai2024.
Bảng 1–2 của Li và cộng sự so sánh Conf-OA với các cách đặt trọng số kể trên cùng chuyển cứng và WER-OA;
hai bảng đó không có hàng OA cố định chọn theo WER trên dev @conf. Phép so sánh của nhóm vì vậy đo giá trị
tăng thêm của thích nghi theo confidence so với một đối chứng cố định đã hiệu chỉnh,
trong thiết lập riêng của nhóm. Dữ liệu, bộ tăng cường và bộ giải mã đều khác hai bài báo, nên đây không
phải một bản tái hiện ở cùng điều kiện.

Câu hỏi cho các phép đối chứng là liệu confidence theo từng câu có cải thiện WER của tín hiệu
trộn so với OA cố định đã hiệu chỉnh trên dev. Phân tích ở @sec-confidence tách khả năng xếp
hạng hai đầu vào, hiệu chuẩn điểm, ánh xạ sang $w$ và WER sau trộn.
