= Phân tích sâu và đề xuất cải tiến

Mục 9 trả lời câu hỏi "confidence có thêm giá trị không" bằng WER. Mục này tìm lý do và từ đó đề xuất hướng
cải tiến. Các kết quả trong mục này là kết quả chạy lại hoặc chẩn đoán, trừ khi ghi khác.

== Confidence có xếp hạng đúng chất lượng hai tín hiệu?

#figure(
  image("figures/confidence.png", width: 100%),
  caption: [Trái: confidence của hai bản chép đầu vào ở 108 câu test 0 dB (324 lượt); mỗi điểm là một câu với
    một loại nhiễu. Trên đường chéo, confidence nghiêng về tín hiệu nhiễu. Phải: phân bố trọng số $S'$ của
    Conf-OA trên cùng các lượt, so với trọng số cố định chọn trên dev.],
) <confidence-scatter>

Câu hỏi ở đây có bốn mức, và mỗi mức dùng một đại lượng khác nhau: khả năng xếp hạng (AUROC), tỷ lệ chọn
đúng bằng argmax, hiệu chuẩn (calibration) và lợi ích khi dùng để trộn (WER sau trộn). Phần này đo hai mức
đầu và WER sau trộn; báo cáo chưa có phân tích hiệu chuẩn nên không kết luận confidence bị lệch hiệu chuẩn.

AUROC được tính riêng trên các lượt mà hai đầu vào có số lỗi khác nhau (bỏ các lượt hòa). Chênh lệch
confidence $c(y) - c(hat(x))$ xếp đúng đầu vào ít lỗi hơn với AUROC 0,75 [0,69; 0,81] ở Whisper-large-v3 (225
lượt khác lỗi trong 648 lượt nhiễu của test) và 0,87 [0,82; 0,91] ở wav2vec2 (444 lượt); đây là kết quả
chính thức. Ở 0 dB (chạy lại), confidence xếp đúng 113 trên 167 lượt khác lỗi với Whisper-large-v3 (AUROC
0,748 [0,668; 0,824]) và 282 trên 296 với wav2vec2 (AUROC 0,930 [0,884; 0,975]); ở VIVOS, 69 trên 90 (AUROC
0,827 [0,775; 0,878]). @confidence-scatter cho thấy phần lớn điểm màu xanh nằm đúng phía đường chéo. Confidence
vì vậy chứa thông tin về đầu vào nào ít lỗi hơn.

Tỷ lệ lớp cần được báo cáo riêng: với wav2vec2, khoảng 91% lượt khác lỗi có tín hiệu tăng cường tốt hơn.
Tỷ lệ này ảnh hưởng trực tiếp đến độ chính xác argmax; AUROC thì đo khả năng xếp hạng và không bị tỷ lệ lớp
nâng lên theo cách đó. Mức thứ ba, tác động của trọng số lên tín hiệu trộn, là đại lượng khác với hai mức
trên và được đo bằng WER ở @sec-ablation2.

Khi confidence xếp sai, trộn mềm và chuyển cứng cho kết quả khác nhau. @rank-strata chia các lượt 0 dB của
Whisper-large-v3 theo kết quả xếp hạng.

#figure(
  table(
    columns: (2.1fr, 0.7fr, 1fr, 0.9fr, 1fr, 1fr, 0.9fr, 1fr),
    align: (left, right, right, right, right, right, right, right),
    table.header([Nhóm], [Lượt], [Từ tham chiếu], [Gốc], [Tăng cường], [OA cố định], [Conf-OA], [Chuyển cứng]),
    [Confidence chọn ít lỗi hơn], [113], [2.617], [11,62], [14,64], [6,69], [6,30], [6,50],
    [Confidence chọn nhiều lỗi hơn], [54], [1.214], [19,03], [13,67], [16,64], [16,72], [24,14],
    [Hai đầu bằng nhau], [157], [3.177], [3,78], [3,78], [3,31], [3,31], [3,78],
  ),
  caption: [WER % theo nhóm xếp hạng của confidence, SRB 0 dB, 108 câu test, Whisper-large-v3 (chạy lại, phân
    nhóm hậu nghiệm).],
) <rank-strata>

Ở nhóm xếp sai, chuyển cứng có WER 24,14% vì luôn chọn đầu vào nhiều lỗi hơn, còn Conf-OA (16,72%) gần
OA cố định (16,64%). Trong các lần chạy này, trộn mềm chịu được lỗi xếp hạng tốt hơn chuyển cứng. Ở nhóm hai
đầu bằng nhau, chiếm 157 trên 324 lượt, cả hai đầu mút có WER 3,78% còn OA cố định và Conf-OA đều đạt 3,31%.
Nhãn "đầu mút nào tốt hơn" khi đó không mang thông tin; tuy vậy một bản trộn nằm giữa hai đầu mút vẫn
giảm lỗi, từ 3,78% xuống 3,31%.

== Vì sao trọng số suy ra từ confidence mang lại ít giá trị tăng thêm?

Có bốn quan sát trên dữ liệu của nhóm:

- _Hai điểm cao và gần nhau._ Confidence của Whisper ở hai đầu vào đều cao và gần nhau, nên tỉ số $S'$ nằm
  quanh 0,5: trung vị 0,4977, khoảng tứ phân vị [0,4901; 0,5052] ở 0 dB; 0,4945 [0,4847; 0,5036] ở VIVOS.
  Conf-OA khi đó gần như OA cố định 0,5. Hiện tượng nén quanh 0,5 đến từ tỉ số của hai điểm số tương tự,
  không nhất thiết là lỗi hiệu chuẩn.
- _Tỉ số của hai số gần nhau._ Để $S' = "0,8"$, confidence của tín hiệu nhiễu phải gấp khoảng bốn lần
  confidence của tín hiệu tăng cường. Khi confidence gần 1, chênh lệch 0,05 chỉ dịch $S'$ cỡ 0,013.
- _Nhiều ca hòa._ 48,5% lượt 0 dB của Whisper-large-v3 có số lỗi bằng nhau ở hai đầu vào; ở các lượt này
  nhãn "đầu vào nào ít lỗi hơn" không có nội dung để confidence xếp hạng.
- _Confidence cao không bảo đảm đúng._ Ở một câu MS-SNSD 0 dB có tiếng nói nền, Whisper chép nhầm người nói
  nền với confidence 0,936, trong khi bản chép đúng sau tăng cường chỉ có 0,760. Với $S' = "0,552"$, bản trộn
  giữ lại lỗi của tín hiệu nhiễu (34 phép sửa trên 16 từ tham chiếu). Ví dụ đơn lẻ này cho thấy confidence
  là điểm do mô hình tự tính, không phải độ đúng đã đo.

Ba vấn đề cần tách: xếp hạng đầu mút, ánh xạ sang trọng số, và lỗi thực của tín hiệu trộn. Confidence trả
lời một phần cho vấn đề thứ nhất. Hai vấn đề còn lại cần đối chiếu với oracle: với WER thật của hai đầu vào
và cùng công thức tỉ số (WER-OA), WER của Whisper-large-v3 vẫn là 5,74%, còn tối thiểu trên lưới đã giải mã
theo từng câu là 4,07% (chênh 1,67 điểm); với wav2vec2, hai giá trị là 16,14% và 11,13% (chênh 5,01 điểm).
Công thức tỉ số, ngay cả khi biết WER thật của hai đầu mút, không tìm được trọng số nằm giữa hai đầu mút
tốt nhất cho từng câu. Các oracle này là chẩn đoán dùng bản chép tham chiếu, không phải hiệu năng đạt được.

#block(
  fill: rgb("#eef3f7"), stroke: (left: 2pt + rgb("#377c70")), inset: 10pt, radius: 2pt, width: 100%,
)[
  *Trả lời câu hỏi nghiên cứu.* Confidence của ASR chứa thông tin về đầu vào nào ít lỗi hơn, nhất là khi
  một đầu vào gần như không dùng được. Trong thí nghiệm của nhóm, thông tin đó chưa đủ để quyết định mức
  tăng cường tốt hơn một trọng số cố định chọn trên dev. Với Whisper, Conf-OA gần với một hằng số cùng
  mức và không phát hiện được khác biệt; với wav2vec2, Conf-OA tốt hơn hằng số dev nhưng không tốt hơn
  OA cố định chọn trên lưới mịn. OA cố định hiệu chỉnh trên dev là baseline đầu tiên mà mọi phương án thích
  nghi cần so sánh, với phạm vi là các điều kiện đã thử.
]

== Hạn chế của Conf-OA trong bối cảnh của nhóm <sec-limits>

- Đối tượng được ước lượng là chất lượng của từng đầu vào, không phải lợi ích của tín hiệu sau trộn.
- Ánh xạ từ tỉ số confidence sang trọng số chưa được hiệu chỉnh theo WER và ít nhạy khi hai điểm cao và
  gần nhau.
- Khoảng một nửa số lượt có số lỗi bằng nhau ở hai đầu vào, nên nhãn xếp hạng đầu mút không có nội dung.
- Confidence có thể cao dù bản chép sai, nhất là khi nhiễu có tiếng nói nền.
- Cần ba lần nhận dạng; thời gian đo thực tế là 2,39 lần OA cố định (@sec-runtime).

== Đề xuất: ước lượng lỗi của các hỗn hợp ứng viên, có dự phòng về baseline <sec-proposal>

_Động cơ._ Ở SRB 0 dB với Whisper-large-v3, OA cố định đạt 6,88% WER, WER-OA (tỉ số nghịch đảo của WER thật
hai đầu mút) đạt 5,74% và tối thiểu theo từng câu trên lưới đã giải mã đạt 4,07% (@headroom). Ngay cả khi biết
WER thật của hai đầu mút, tỉ số này không xác định được trọng số nằm giữa tốt nhất. Oracle chỉ là chẩn đoán và
không phải hiệu năng mà đề xuất đạt được. Đề xuất dưới đây là thiết kế khái niệm, chưa cài đặt hay đo.

Gọi $w_0$ là trọng số cố định của tín hiệu nhiễu, chọn theo WER trên dev. Thiết kế gồm các bước sau.

+ _Tập ứng viên cục bộ._ $G = {max(0, w_0 - "0,25"), w_0, min(1, w_0 + "0,25")}$, bỏ giá trị trùng. Bước 0,25
  là cấu hình xuất phát, chưa được chứng minh là tối ưu. Đầu mút 0 hoặc 1 chỉ xuất hiện khi phép cắt chạm
  tới chúng. Ví dụ với $w_0 = "0,5"$ là ${"0,25"; "0,5"; "0,75"}$, với $w_0 = "0,1"$ là ${0; "0,1"; "0,35"}$.
+ _Giải mã ứng viên._ Với mỗi $w in G$, tạo $z_w = w y + (1 - w) "SE"(y)$ rồi giải mã bằng cùng bộ ASR
  đã đóng băng, thu được bản chép $h_w$ và các thống kê có sẵn khi suy luận.
+ _Ước lượng lỗi._ Một bộ hồi quy có huấn luyện, nhẹ và có điều chuẩn, dự đoán WER không âm của câu
  $hat(e)(z_w, h_w)$ từ trọng số ứng viên, độ dài câu, số token đã giải mã, trung bình và độ phân tán của
  confidence token (với Whisper); có thể thêm một đặc trưng chất lượng tín hiệu nếu nó có sẵn mà không cần
  thêm lượt chạy mô hình. Bộ ước lượng dùng bản chép của ứng viên và các thống kê khi suy luận, không dùng
  bản chép tham chiếu. Không giới hạn WER ở 100%. Nhãn huấn luyện là WER thật của các hỗn hợp ứng viên trên
  một tập hiệu chỉnh có nhãn và độc lập. Đây là thiết kế minh họa; báo cáo không khẳng định các đặc trưng này
  đủ hay dự đoán được đáng tin.
+ _Chọn có dự phòng._ Đặt $w_* = arg min_(w in G) hat(e)(z_w, h_w)$, ưu tiên $w_0$ khi hòa. Trả về $h_(w_*)$
  chỉ khi $hat(e)_0 - hat(e)_* > tau$, với $hat(e)_0$ là ước lượng của $w_0$ và $hat(e)_*$ của $w_*$; nếu không
  thì trả về $h_(w_0)$. Ước lượng và ngưỡng dùng cùng đơn vị WER. Ngưỡng $tau >= 0$ được chọn trên dữ liệu
  hiệu chỉnh giữ riêng, không chọn trên test. Cơ chế này giảm rủi ro so với baseline nhưng không bảo đảm
  WER thật không tăng.

Chi phí suy luận là tối đa ba lần giải mã khác nhau (gồm cả baseline) và một lần tăng cường, không có lần
giải mã riêng cho hai đầu mút; kết quả trả về lấy từ bản chép đã lưu, không giải mã lại. Nhóm không khẳng
định tốc độ hay chất lượng đo được. Khác với Conf-OA, đề xuất cần huấn luyện thêm bộ ước lượng; cái giá là
chi phí huấn luyện và độ trễ suy luận.

== Quan hệ với các công trình trước <sec-prior>

Điều khiển hệ số trộn bằng bộ học và ước lượng chất lượng nhận dạng không cần tham chiếu đều đã có trong
văn liệu. @prior-work ghi từng nguồn và ranh giới của nó. Đề xuất của nhóm ghép ba thành phần: giải mã từng
hỗn hợp ứng viên, ước lượng lỗi nhận dạng của chúng, và quay về baseline đã hiệu chỉnh trên dev khi lợi ích
ước lượng nhỏ. Sự ghép này xuất phát từ các kết quả oracle và đối chứng của nhóm. Báo cáo không tuyên bố tính
mới, không khẳng định chưa ai thử cách kết hợp này, và không có bảo đảm rằng một biến thể không huấn luyện sẽ hoạt động.

#figure(
  table(
    columns: (1.5fr, 2.6fr, 2.1fr),
    table.header([Nguồn], [Điều đã được hỗ trợ], [Ranh giới]),
    [Ochiai và cộng sự @ochiai2024], [OA với $w$ cố định chọn theo WER trên dev], [Một giá trị cho mọi câu],
    [Sato và cộng sự @sato2022; Li và cộng sự §3.4 @conf], [Bộ phân loại có huấn luyện chọn giữa tín hiệu nhiễu và tín hiệu tăng cường (Sato); Li đổi xác suất hậu nghiệm của bộ phân loại thành hệ số OA], [Chuyển cứng gốc khác với trọng số lấy từ xác suất hậu nghiệm],
    [Cui và cộng sự §III-A2, III-B @cui2025], [Module có huấn luyện dùng vector WER trên các hệ số OA của từng câu; dự đoán hệ số từ đặc trưng âm học của tín hiệu nhiễu và tín hiệu tăng cường], [Nhãn là WER của tín hiệu trộn đã có; dự đoán hệ số khác với giải mã và ước lượng lỗi từng ứng viên khi suy luận],
    [Huang và cộng sự §2.2 @huang2025], [Tổ hợp ba đường (tổng đa kênh, Mossformer2, GSS); vector CER trên các hệ số trộn làm nhãn cho module cấp câu], [CER, không phải WER; kịch bản nhiều người nói],
    [Ali và Renals @ewer2018], [Ước lượng WER không cần tham chiếu khi kiểm thử từ văn bản nhận dạng và đặc trưng ASR], [Cần tham chiếu để huấn luyện; không phải bộ điều khiển OA],
    [Yuksel và cộng sự @norefer2023], [Thang chất lượng ASR không cần tham chiếu, dựa trên tinh chỉnh mô hình ngôn ngữ bằng học tương phản], [Điểm chất lượng không tự động là WER đã hiệu chuẩn; không có ước lượng WER dạng số],
  ),
  caption: [Các nguồn gần nhất với đề xuất và ranh giới của từng nguồn.],
) <prior-work>

== Đánh giá cần làm sau này <sec-validation>

Nhóm chưa chạy thí nghiệm nào cho đề xuất; phần này chỉ mô tả cách đánh giá.

- _Dữ liệu._ Tập huấn luyện bộ ước lượng, tập hiệu chỉnh ngưỡng và tập test tách theo người nói. Ngưỡng
  $tau$ nên đặt trên một tập hiệu chỉnh độc lập hoặc bằng kiểm chứng chéo theo nhóm người nói. Cần thêm người
  nói test so với 27 người ở thí nghiệm hiện tại, cùng dữ liệu tiếng Việt (tỷ lệ lỗi token và CER) và bản
  thu thực có bản chép đáng tin, nhiều phiên hơn CHiME-6.
- _So sánh trên cùng mẫu._ Tín hiệu nhiễu, chỉ tăng cường, OA cố định, Conf-OA, bộ chọn ứng viên không có
  ngưỡng và bộ chọn có ngưỡng.
- _Chỉ số._ Oracle trên cùng lưới ứng viên; hối tiếc khi chọn ứng viên (selection regret); tỷ lệ lần đổi
  trọng số làm tăng lỗi thật; WER toàn tập; hiệu ghép cặp bằng bootstrap theo người nói; RTF. Phân biệt sai
  số ước lượng (calibration) với giá trị khi dùng để chọn.
- _Tiêu chí diễn giải._ Kết quả âm vẫn có giá trị nếu nó xác nhận rằng OA cố định hiệu chỉnh là baseline khó
  vượt trong các điều kiện đã xét.

== Chi phí và giới hạn có thể phát sinh <sec-cost>

- Số lần giải mã tối đa là ba (gồm baseline) so với một của OA cố định và ba của Conf-OA; thời gian thật phải
  đo, vì thời gian toàn pipeline của Conf-OA là 2,39 lần OA cố định không phải ba lần.
- Cần nhãn WER thật trên các hỗn hợp ứng viên của tập hiệu chỉnh và huấn luyện bộ ước lượng; Conf-OA tránh
  được chi phí này.
- Bộ ước lượng có thể khớp quá với một cặp bộ tăng cường–bộ nhận dạng hoặc một miền; cần kiểm tra khi đổi
  một trong hai hoặc đổi miền dữ liệu.
- Ước lượng không tham chiếu vẫn có thể sai khi nhiễu có tiếng nói nền hoặc hai bản chép tin cậy như nhau.
