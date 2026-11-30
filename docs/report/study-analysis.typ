= Phân tích sâu và đề xuất cải tiến

Mục 9 trả lời câu hỏi "confidence có thêm giá trị không" bằng WER. Mục này trả lời "vì sao" và từ đó
đề xuất hướng cải tiến. Các kết quả trong mục này thuộc loại chạy lại hoặc chẩn đoán trừ khi ghi khác.

== Confidence có xếp hạng đúng chất lượng hai tín hiệu?

#figure(
  image("figures/confidence.png", width: 100%),
  caption: [Trái: confidence của hai bản chép đầu vào ở 108 câu test 0 dB (324 lượt); mỗi điểm là một câu với
    một loại nhiễu. Trên đường chéo, confidence nghiêng về tín hiệu nhiễu. Phải: phân bố trọng số $S'$ của
    Conf-OA trên cùng các lượt, so với trọng số cố định chọn trên dev.],
) <confidence-scatter>

Xét riêng các lượt có số lỗi khác nhau ở hai đầu vào. Chênh lệch confidence $c(y) - c(hat(x))$ dự đoán
đúng đầu vào ít lỗi hơn với AUC 0,75 [0,69; 0,81] ở Whisper-large-v3 (225 lượt khác lỗi trong 648 lượt
nhiễu của test) và 0,87 [0,82; 0,91] ở wav2vec2 (444 lượt) — kết quả chính thức. Ở 0 dB, confidence xếp
đúng 113 trên 167 lượt khác lỗi với Whisper-large-v3 (AUC 0,748 [0,668; 0,824]) và 282 trên 296 với
wav2vec2 (AUC 0,930 [0,884; 0,975]); ở VIVOS, 69 trên 90 (AUC 0,827 [0,775; 0,878]). @confidence-scatter
cho thấy hầu hết điểm màu xanh nằm đúng phía đường chéo. Confidence vì vậy là tín hiệu có thông tin. Với
wav2vec2, 91% lượt khác lỗi có hướng "tăng cường tốt hơn", nên AUC cao một phần nhờ tiên nghiệm này.

Khi confidence xếp sai, hai cách dùng nó cho kết quả khác nhau. @rank-strata chia các lượt 0 dB của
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
  caption: [WER % theo nhóm xếp hạng của confidence, SRB 0 dB, 108 câu test, Whisper-large-v3 (chạy lại).],
) <rank-strata>

Ở nhóm xếp sai, chuyển cứng rơi xuống 24,14% vì luôn chọn tín hiệu nhiều lỗi hơn, còn Conf-OA
(16,72%) gần với OA cố định (16,64%). Trộn mềm chịu đựng được lỗi xếp hạng; đây là ưu điểm của OA so
với lựa chọn. Ở nhóm hai đầu bằng nhau, chiếm gần một nửa số lượt, không phương án trộn nào cải thiện
so với hai đầu vào.

== Vì sao trọng số suy ra từ confidence lại không phù hợp?

Có bốn nguyên nhân, quan sát được trên dữ liệu của nhóm:

- _Bão hòa._ Confidence của Whisper gần 1 ở cả hai đầu vào nên $S'$ co lại quanh 0,5: trung vị 0,4977,
  khoảng tứ phân vị [0,4901; 0,5052] ở 0 dB; 0,4945 [0,4847; 0,5036] ở VIVOS. Conf-OA khi đó gần như
  là OA cố định 0,5.
- _Tỉ số của hai số gần nhau._ Để $S' = 0,8$, confidence của tín hiệu nhiễu phải gấp khoảng bốn lần
  confidence của tín hiệu tăng cường. Chênh lệch confidence 0,05 chỉ dịch $S'$ khoảng 0,013, không đủ
  để thay đổi tín hiệu trộn.
- _Nhiều ca hòa._ 48,5% lượt 0 dB của Whisper-large-v3 có số lỗi bằng nhau ở hai đầu vào; ở các lượt
  này tín hiệu confidence không mang thông tin.
- _Confidence cao không bảo đảm đúng._ Ở một câu MS-SNSD 0 dB có tiếng nói nền, Whisper chép nhầm
  người nói nền với confidence 0,936, trong khi bản chép đúng sau tăng cường chỉ có 0,760. $S' = 0,552$
  nên bản trộn giữ lại lỗi của tín hiệu nhiễu (34 phép sửa trên 16 từ tham chiếu). Ví dụ đơn lẻ này cho
  thấy confidence đo độ tin của mô hình vào bản chép, không đo độ đúng của bản chép.

Nguyên nhân sâu hơn nằm ở đối tượng được đánh giá. Confidence đo chất lượng bản chép của _từng đầu vào_,
trong khi quyết định cần là _mức trộn_. Lợi ích của trộn không phải hàm đơn điệu của chênh lệch
confidence. Bằng chứng là khi thay confidence bằng WER thật theo cùng công thức tỉ số (WER-OA), WER vẫn
cao hơn chọn trọng số theo câu 1,67 điểm (5,74% so với 4,07%) ở Whisper-large-v3 và 5,01 điểm (16,14% so
với 11,13%) ở wav2vec2. Muốn với tới khoảng trọng số tốt hơn, cần đánh giá tín hiệu trộn.

#block(
  fill: rgb("#eef3f7"), stroke: (left: 2pt + rgb("#377c70")), inset: 10pt, radius: 2pt, width: 100%,
)[
  *Trả lời câu hỏi nghiên cứu.* Confidence của ASR có thông tin: nó xếp hạng khá tốt tín hiệu nào ít lỗi
  hơn, đặc biệt khi một đầu vào không dùng được. Nó không phải căn cứ đủ để quyết định mức tăng cường.
  Với Whisper, confidence bão hòa nên Conf-OA tiệm cận một trọng số cố định; với wav2vec2, nó hoạt động
  như một hằng số theo điều kiện và thấp hơn hằng số được hiệu chỉnh tốt. OA cố định hiệu chỉnh trên dev
  là baseline mà mọi phương án thích nghi phải so sánh.
]

== Hạn chế của Conf-OA trong bối cảnh của nhóm <sec-limits>

- Đối tượng được ước lượng là chất lượng hai đầu vào, không phải lợi ích của tín hiệu sau trộn.
- Ánh xạ từ tỉ số confidence sang trọng số không được hiệu chỉnh theo WER và mất nhạy khi confidence cao.
- Khoảng một nửa số lượt không có tín hiệu vì hai đầu vào cho cùng số lỗi.
- Confidence có thể sai một cách tự tin, nhất là khi nhiễu có tiếng nói nền.
- Chi phí gấp khoảng ba lần OA cố định về số lần nhận dạng (mục @sec-runtime).

== Đề xuất: ước lượng lợi ích nhận dạng của tín hiệu sau trộn <sec-proposal>

Thay vì suy ra trọng số trực tiếp từ confidence của hai đầu vào, nhóm đề xuất đánh giá trực tiếp _lợi ích
nhận dạng của tín hiệu đã trộn_, lấy OA cố định đã hiệu chỉnh làm baseline. Xét theo ba điều kiện ở mục
@sec-question, cách này thay đổi điều kiện (2): ánh xạ sang trọng số.

Pipeline ở mức khái niệm gồm bốn bước:

+ Chọn $w^*$ cho từng cặp bộ tăng cường–bộ nhận dạng trên dev (cách làm của OA cố định).
+ Xét một lưới nhỏ các ứng viên quanh $w^*$, gồm cả hai đầu mút (3 đến 5 giá trị).
+ Với mỗi ứng viên: trộn, nhận dạng và tính _điểm ước lượng lỗi_ của bản chép, không cần bản tham chiếu.
+ Chọn ứng viên có điểm thấp nhất. Nếu lợi ích ước lượng so với $w^*$ nhỏ hơn một ngưỡng $tau$ thì giữ
  $w^*$; cơ chế này giới hạn tổn thất so với baseline.

Điểm ước lượng lỗi có thể hiện thực theo hai cách. _(a)_ Một bộ ước lượng nhỏ có huấn luyện, học trên
dev với nhãn là số phép sửa thật của bản chép trộn; đầu vào là các đặc trưng không cần tham chiếu như
confidence và entropy token của bản chép trộn, khoảng cách chỉnh sửa giữa bản chép trộn và hai bản chép
đầu vào, SNR ước lượng. _(b)_ Một biến thể không huấn luyện, chỉ dùng các đặc trưng đó. Biến thể (b)
đơn giản hơn nhưng thừa hưởng chính sự bão hòa của confidence, nên được xem là giả thuyết rủi ro hơn.

Cách này có thể khắc phục hạn chế vì nó đánh giá đúng đối tượng cần quyết định. Dư địa đã đo ở
@headroom (2,81 và 3,04 điểm so với OA cố định) nằm ở các trọng số trong khoảng nội suy, mà công thức tỉ
số không với tới. Ngưỡng $tau$ giữ cho kết quả không tệ hơn baseline khi ước lượng không chắc chắn.

== Mức độ mới của đề xuất <sec-novelty>

Nhóm đối chiếu đề xuất với các công trình gần đây về đặt trọng số trộn, tăng cường nhận thức ASR và ước
lượng lỗi nhận dạng. Kết quả như sau.

#figure(
  table(
    columns: (1.55fr, 2.45fr, 1.6fr),
    table.header([Công trình], [Điều khiển trọng số trộn hoặc lựa chọn], [Đối tượng được đánh giá]),
    [Ochiai và cộng sự @ochiai2024], [$w$ cố định, chọn theo WER trên dev], [Tín hiệu trộn, một giá trị cho mọi câu],
    [Sato và cộng sự @sato2022], [Bộ phân loại có huấn luyện cho biết đầu vào nào ít lỗi hơn; xác suất hậu nghiệm dùng làm trọng số], [Hai đầu vào],
    [Li và cộng sự @conf], [Conf-OA: tỉ số confidence của hai đầu vào, không huấn luyện], [Hai đầu vào],
    [Cui và cộng sự @cui2025], [Module có huấn luyện; nhãn là vector WER của tín hiệu trộn trên các hệ số OA], [Tín hiệu trộn],
    [Huang và cộng sự @huang2025], [OA nhận thức ASR trong hệ thống MISP 2025, dùng module có huấn luyện], [Tín hiệu trộn],
    [Hu và cộng sự @hu2022], [Cổng trộn có học ở mức đặc trưng, huấn luyện cùng ASR], [Biểu diễn trộn],
  ),
  caption: [Các cách đặt trọng số trộn hoặc lựa chọn trong các công trình liên quan. Ba hàng cuối là các hướng đã có.],
) <prior-work>

Những điều đã có trong văn liệu:

- OA cố định với $w$ chọn trên tập phát triển (Ochiai và cộng sự).
- Dùng _lỗi nhận dạng của tín hiệu trộn trên một lưới hệ số_ làm nhãn huấn luyện cho bộ dự đoán trọng số:
  Cui và cộng sự mô tả module đánh giá từng câu bằng các hệ số OA khác nhau để lấy các WER, ghép thành
  vector và dùng nó để xác định hệ số tối ưu @cui2025. Hướng "chuyển đối tượng đánh giá từ hai đầu vào
  sang tín hiệu trộn" đã được công bố theo dạng có huấn luyện.
- Lựa chọn hoặc chuyển cứng có học giữa hai đầu vào (Sato và cộng sự) và cổng trộn có học ở mức đặc trưng
  huấn luyện bằng hàm mục tiêu ASR (ví dụ Hu và cộng sự @hu2022).
- Ước lượng WER không cần bản tham chiếu ở cấp câu, một thành phần nền tảng của đề xuất @ewer2018 @norefer2023.

Điều nhóm chưa tìm thấy, nhưng chưa xác lập được tính mới: một biến thể _không huấn luyện_ giải mã tín
hiệu trộn cho từng ứng viên và chọn bằng ước lượng lỗi không tham chiếu, với OA cố định đã hiệu chỉnh
làm baseline, cùng thiết kế đối chứng nhấn vào trường hợp confidence bão hòa. Việc tra cứu dựa trên
tìm kiếm có chọn lọc, không phải rà soát toàn bộ công bố.

Vì vậy đề xuất của nhóm nằm ở mức kết hợp các thành phần đã biết để giải quyết một hạn chế quan sát
được; nhóm không tuyên bố đây là phương pháp mới. Đề xuất chưa được cài đặt hay kiểm chứng.

== Dữ liệu và đối chứng để kiểm chứng <sec-validation>

- _Dữ liệu._ Speech Robust Bench tiếng Anh với dev và test tách theo người nói, cần mở rộng số người
  nói test vì chênh lệch dự kiến dưới 0,5 điểm là chưa phân biệt được với 27 người nói; VIVOS với cả tỷ lệ
  lỗi token và CER cùng phân tích không chứa chữ số; dữ liệu nhiễu thực một người nói có bản chép đáng
  tin, với nhiều phiên thu hơn CHiME-6; ít nhất hai bộ tăng cường và ba bộ nhận dạng.
- _Đối chứng._ Tín hiệu nhiễu, chỉ tăng cường, OA cố định, Conf-OA, hằng số dev và chuyển cứng; các
  oracle gồm WER-OA, chọn đầu mút ít lỗi và chọn trọng số theo câu trên lưới làm cận trên. Bộ ước lượng
  chỉ học trên dev, đánh giá một lần trên test; bootstrap theo người nói; báo cáo theo loại nhiễu; đo
  RTF của toàn pipeline.
- _Tiêu chí thành công._ Vượt OA cố định trên test với khoảng tin cậy không chứa 0. Nếu không vượt,
  kết quả âm vẫn có giá trị vì xác nhận OA cố định là baseline khó vượt trong các điều kiện đã xét.

== Chi phí và giới hạn có thể phát sinh <sec-cost>

- Chi phí suy luận tăng lên số lần nhận dạng bằng số ứng viên (3 đến 5), so với 1 của OA cố định và 3
  của Conf-OA. Có thể giảm bằng dừng sớm hoặc dùng lại confidence của hai đầu vào.
- Cách (a) cần bản chép để tạo nhãn trên dev; đây chính là nhược điểm của các phương pháp có huấn luyện
  mà Conf-OA tránh được.
- Bộ ước lượng có thể khớp quá với dev hoặc với một cặp mô hình; cần kiểm tra khi đổi bộ tăng cường, bộ
  nhận dạng hoặc miền dữ liệu.
- Tín hiệu ước lượng không tham chiếu vẫn có thể sai một cách tự tin, nhất là với nhiễu có tiếng nói nền.
