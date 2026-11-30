= Hướng phân tích chuyên sâu: Observation Addition và Conf-OA

Trong sáu nhóm ở @pipeline, nhóm chọn phân tích sâu nhóm _phục hồi âm học cho một luồng_ ở khía cạnh
_kiểm soát tác hại của frontend khi suy luận_, với hai phương pháp là Observation Addition (OA) và
Conf-OA. Hướng này tiếp cận trực tiếp với nhiễu cộng, không cần huấn luyện lại bộ nhận dạng và đã có
bằng chứng bài báo cho thấy cùng một bộ tăng cường có thể làm tăng WER. @conf @ochiai2024

Câu hỏi trọng tâm của phần này là: _tại sao tăng cường tiếng nói không phải lúc nào cũng cải thiện ASR,
và làm thế nào hạn chế tác động tiêu cực của nó?_ Vấn đề đã được nghiên cứu và giải quyết một phần
trong các công trình của Iwamoto và cộng sự, Ochiai và cộng sự, CleanMel và Conf-OA; báo cáo không
trình bày nó như một khoảng trống nghiên cứu mới do nhóm phát hiện. Đóng góp của nhóm là hiểu vấn đề,
cài đặt lại phương pháp hiện có, thực hiện đối chứng có kiểm soát và phân tích ưu, nhược điểm.
@artifacts @ochiai2024 @cleanmel @conf

== Vấn đề: tăng cường không bảo đảm cải thiện ASR <sec-problem>

Mục tiêu của bộ tăng cường là tạo ra tín hiệu gần với tiếng nói sạch. Mục tiêu của bộ nhận dạng là bảo toàn
bằng chứng âm học để suy ra từ. Hai mục tiêu này không đồng nhất. Một bộ nhận dạng đã học trên dữ liệu
nhiều điều kiện quen với nhiễu "tự nhiên", nhưng chưa quen với các sai lệch mà quá trình xử lý phi tuyến
tạo ra. Bộ tăng cường còn có thể làm mất hoặc méo một vùng tiếng nói.

Các công trình trọng tâm ghi nhận hiện tượng này với những giao thức khác nhau (số liệu do bài báo công bố):

- Ochiai và cộng sự: trên WSJ có nhiễu CHiME-3, WER của tín hiệu nhiễu là 15,9%; sau bộ tăng cường học
  theo loss SNR là 16,6%; trộn hai tín hiệu trở lại 13,0% (Bảng III). @ochiai2024
- Li và cộng sự: trên CHiME-4 test-real, kênh 5, Whisper-large có WER 6,48% với tín hiệu nhiễu và
  15,75% sau GR-KAN MP-SENet (Bảng 1); với Demucs là 29,65% (Bảng 2). @conf
- Shao và cộng sự: cùng một đặc trưng Mel phục hồi, bước tái tạo waveform qua vocoder đã đủ làm tăng
  WER trên CHiME-4 từ 9,6%/7,7% lên 10,2%/8,4% (Bảng VIII). @cleanmel

#figure(
  image("figures/se-effect.png", width: 100%),
  caption: [WER trên tập test giữ riêng theo bốn người nói (108 câu, 27 người nói) của tín hiệu nhiễu
    và tín hiệu sau tăng cường, với MossFormerGAN_SE_16K. Cột đôi 10 dB và 0 dB cùng loại nhiễu dùng
    chung nhãn. Thanh tắt là khoảng tin cậy (KTC) 95% của bootstrap theo người nói. Hai bảng có thang
    tung khác nhau. Kết quả của nhóm.],
) <se-effect>

@se-effect cho thấy kết quả của nhóm trên Speech Robust Bench. Với Whisper-large-v3, tăng cường làm
WER tăng từ 9,08% lên 16,40% ở nhiễu trắng 0 dB (chênh lệch +7,32 điểm, KTC 95% [5,11; 9,77]) nhưng
giảm từ 5,95% xuống 4,11% ở nhiễu WHAM! 0 dB (−1,84 điểm [−3,14; −0,55]). Gộp bảy điều kiện, chênh
lệch tăng cường trừ tín hiệu nhiễu là +0,69 điểm [−0,23; +1,58]: chưa phân biệt được với 0. Với
wav2vec2-large-960h, tăng cường giảm WER ở mọi điều kiện nhiễu (ví dụ nhiễu trắng 0 dB: −52,14 điểm
[−56,26; −47,76]). Như vậy tác dụng của cùng một bộ tăng cường phụ thuộc vào loại nhiễu và vào bộ
nhận dạng.

== Giải thích: nhiễu còn sót lại và sai lệch do quá trình xử lý

Ochiai và cộng sự dùng phép phân rã dựa trên chiếu trực giao (orthogonal projection-based
decomposition, OPD) để tách tín hiệu sau tăng cường thành ba thành phần trực giao với một mục tiêu
tiếng nói duy nhất @ochiai2024:

$ hat(x) = s_"target" + e_"noise" + e_"artif" $ <eq-opd>

Trong đó $hat(x)$ là tín hiệu sau tăng cường, $s_"target"$ là thành phần đích, $e_"noise"$ là nhiễu còn
sóng lại và $e_"artif"$ là _artifact_. @opd-decomposition tóm tắt ý nghĩa của từng thành phần.

#figure(
  image("figures/opd-decomposition.svg", width: 100%),
  caption: [Ba thành phần trực giao của tín hiệu sau tăng cường (theo phép phân rã của @ochiai2024)
    và cách hiểu bằng hình học. Thành phần đích và nhiễu dư nằm trong không gian sinh bởi các bản dịch
    trễ của tiếng nói và nhiễu; artifact là phần vuông góc với không gian đó.],
) <opd-decomposition>

- _Thành phần đích_: phần của $hat(x)$ diễn đạt được bằng tổ hợp tuyến tính các bản dịch trễ của tiếng
  nói sạch. Đây là bằng chứng âm học của chính tiếng nói.
- _Nhiễu dư_: phần nằm ngoài thành phần đích nhưng vẫn diễn đạt được từ tiếng nói và nhiễu gốc. Đây là
  loại nhiễu mà bộ nhận dạng đã có dịp học.
- _Artifact_: phần không diễn đạt được như vậy. Nó là thành phần "không tự nhiên" do quá trình xử lý
  tạo ra, chẳng hạn phổ bị làm mờ hay méo.

"Artifact" ở đây được định nghĩa bởi phép phân rã (không gian con tuyến tính với 512 độ trễ), không
phải bằng cảm nhận khi nghe. Chi tiết phép tính và kiểm tra số học nằm ở Phụ lục B.

Để kiểm tra thành phần nào gây hại, Ochiai và cộng sự đề xuất _phép phân tích trực tiếp_ (direct scaling
analysis, DSA): giữ nguyên thành phần đích, thay đổi biên độ từng thành phần sai số rồi cho ASR nhận
dạng lại. Bài báo báo cáo rằng giảm artifact cải thiện WER rõ rệt, còn giảm nhiễu dư thay đổi ít (Hình 2–3).
@ochiai2024 Đây là phép can thiệp có kiểm soát trên waveform, nên mạnh hơn phân tích tương quan, nhưng
vẫn cần bản sạch và nhiễu gốc nên chỉ mang tính chẩn đoán.

Nhóm áp dụng DSA sau khi kiểm toán lại phép chiếu (Phụ lục B). @dsa-exact so sánh WER của các biến thể
với WER của riêng thành phần đích, dùng Whisper-large-v3.

#figure(
  image("figures/dsa-exact.png", width: 100%),
  caption: [DSA đã hiệu chỉnh: chênh lệch WER so với giải mã riêng thành phần đích $t$ (điểm %), với
    KTC 95% ghép cặp theo người nói. A là artifact, N là nhiễu dư; "cùng mức A" và "cùng mức N" là các
    đối chứng cân bằng năng lượng. SRB gồm 428 trường hợp 0 dB không bão hòa của 40 người nói; VIVOS gồm
    208 trường hợp nhiễu cộng của 19 người nói (gồm cả dev và test). Hình của nhóm.],
) <dsa-exact>

Kết quả (@dsa-exact, SRB không bão hòa): giữ artifact và bỏ nhiễu dư để lại WER 6,01%, trong khi giữ
nhiễu dư và bỏ artifact chỉ để lại 2,25% (đích riêng: 1,98%). Khi cân bằng ở mức năng lượng của artifact
(khoảng −14 dB so với thành phần đích), artifact gây hại hơn nhiễu: +3,64 điểm [2,79; 4,54]. Ở mức năng
lượng của nhiễu dư (khoảng −22 dB), cả hai đều gần vô hại và chênh lệch +0,13 điểm [−0,04; +0,34] chưa
phân biệt được với 0. Mức chênh lệch phụ thuộc loại nhiễu: nhiễu trắng +5,84 điểm [4,36; 7,49],
MS-SNSD +3,20 điểm [2,01; 4,53], WHAM! +1,72 điểm [1,10; 2,40].

Ba giới hạn cần nêu khi diễn giải. Thứ nhất, kết quả không có nghĩa là mọi artifact luôn có hại hơn mọi
loại nhiễu; nhận định chỉ đúng ở khoảng năng lượng và với bộ tăng cường được xét. Thứ hai, DSA là bằng
chứng chẩn đoán trên một đầu ra của bộ tăng cường, không phải cơ chế nhân quả đã được chứng minh cho
mọi mô hình. Thứ ba, artifact và nhiễu dư cùng xuất hiện trong tín hiệu gốc gây lỗi lớn hơn tổng lỗi của
từng phần trên thang WER (tương tác +3,08 điểm [2,10; 4,08] ở Whisper-large-v3); Levenshtein và giải mã
vốn không cộng tuyến tính, nên chưa thể kết luận về tương tác âm học. Trên VIVOS, artifact cũng gây hại
hơn nhiễu điểm RIRS ở mức năng lượng cao, nhưng chênh lệch +1,19 điểm [−0,59; 3,05] chưa phân biệt được
với 0.

== Giải pháp: trộn tín hiệu gốc với tín hiệu đã tăng cường

Observation Addition nội suy tín hiệu nhiễu $y$ với tín hiệu đã tăng cường $hat(x)$ theo một hệ số
$w in [0, 1]$ @ochiai2024 @conf:

$ overline(x) = w times y + (1 - w) times hat(x) $ <eq-oa>

Với $w = 0$, kết quả là tín hiệu tăng cường; với $w = 1$, đó là tín hiệu nhiễu. Vì tín hiệu nhiễu không
chứa artifact, biên độ của artifact giảm theo $(1 - w)$, trong khi một phần nhiễu gốc quay lại. Trộn là
cách đổi ít artifact lấy thêm nhiễu "tự nhiên". Ochiai và cộng sự chứng minh rằng tỉ số tín hiệu trên
artifact (SAR) tăng đơn điệu khi $chevron.l hat(x), y chevron.r > 0$ (Mệnh đề 1); WER vẫn phải đo riêng.
@ochiai2024

== OA với trọng số cố định

Cách đơn giản nhất là chọn trước một $w$ cố định trên tập phát triển (dev), rồi áp dụng cho mọi câu.
Ochiai và cộng sự chọn $w$ theo WER trên tập phát triển. @ochiai2024 Khi suy luận, pipeline gồm một lần
tăng cường, một phép trộn và một lần nhận dạng (@oa-pipeline, phần A).

== OA điều khiển bằng confidence của bộ nhận dạng

Conf-OA điều chỉnh $w$ theo từng câu từ độ tin cậy mà chính bộ nhận dạng trả về cho hai tín hiệu đầu
vào @conf:

$ S' = (c(y)) / (c(y) + c(hat(x)) + epsilon) $ <eq-confoa>

$S'$ thay $w$ trong @eq-oa; $c(y)$ và $c(hat(x))$ là confidence của bản chép tín hiệu nhiễu và bản chép
tín hiệu tăng cường, $epsilon = 10^(-8)$. Tín hiệu nào có confidence cao hơn nhận trọng số lớn hơn.
Động cơ của công thức là tỉ số nghịch đảo của WER hai đầu vào; khi không có bản chép tham chiếu, tác giả
dùng confidence như một xấp xỉ có được khi suy luận.

Cách tính confidence phụ thuộc bộ nhận dạng. Với Whisper, tác giả lấy trung bình có trọng số theo số
token của $exp(overline(ell)_k)$, với $overline(ell)_k$ là log-xác suất trung bình của đoạn thứ $k$
(phương trình 4 của @conf). Với mô hình CTC, confidence của token được tính từ entropy Tsallis của phân
bố hậu nghiệm, rồi lấy trung bình nhân của các token (phương trình 5). Nhóm dùng cùng các định nghĩa;
thay đổi về bộ giải mã được xét ở mục @sec-runtime.

Conf-OA cần ba lần nhận dạng cho mỗi câu: hai lần cho hai đầu vào để lấy confidence và một lần cho tín
hiệu trộn (@oa-pipeline, phần B). OA cố định chỉ cần một lần.

#figure(
  image("figures/oa-pipeline-report.svg", width: 100%),
  caption: [Hai pipeline trộn tín hiệu. Phần A: OA với trọng số cố định. Phần B: Conf-OA, trong đó trọng số
    $S'$ suy ra từ confidence của hai bản chép đầu vào. Sơ đồ do nhóm vẽ theo @ochiai2024 @conf.],
) <oa-pipeline>

Bài báo của Li và cộng sự còn xét hai biến thể liên quan. _Chuyển cứng_ (Conf-Switch) chỉ chọn đầu vào
có confidence cao hơn (phương trình 6). _WER-OA_ thay confidence bằng nghịch đảo WER thật (phương trình
2) và là đối chứng oracle vì cần bản chép tham chiếu. Các công trình trước đó đặt trọng số theo SNR ước
lượng, điểm DNSMOS của đầu vào hoặc một bộ phân loại có huấn luyện; Conf-OA hấp dẫn vì không cần huấn
luyện thêm. @conf @sato2022 @cui2025

Kết quả bài báo công bố và giới hạn do chính tác giả nêu @conf:

- Conf-OA cho WER thấp hơn các cách đặt trọng số trước đó trong phần lớn cấu hình (Bảng 1–2). WER-OA
  luôn thấp nhất, cho thấy công thức có dư địa khi biết WER thật.
- Có ba cấu hình Conf-OA cao hơn tín hiệu nhiễu: CHiME-4 simu với Whisper (4,97% so với 5,36%) và
  Parakeet, CHiME-4 real với Whisper (5,86% so với 6,48%). Tác giả giải thích rằng tín hiệu yếu hơn
  không đủ để cải thiện tín hiệu mạnh hơn.
- Trong phân tích với Parakeet (Bảng 3), 95,91% mẫu có WER bằng nhau ở hai đầu vào; lợi thế của trộn
  so với chuyển cứng thể hiện rõ ở nhóm confidence xếp sai.
- OA theo khung cho WER cao hơn OA theo câu (Bảng 4).

== Câu hỏi nghiên cứu của nhóm <sec-question>

Từ các kết quả trên, nhóm đặt câu hỏi cụ thể cho phần phân tích:

#align(center)[
  #text(font: "Noto Sans", size: 11pt, weight: "bold")[
    Confidence của ASR có phải là căn cứ phù hợp để quyết định mức độ tăng cường tiếng nói hay không?
  ]
]

Để trả lời, nhóm tách ba điều kiện mà một trọng số theo câu phải thỏa mãn: (1) confidence phải phân biệt
được câu nào nên giữ nhiều tín hiệu gốc hơn; (2) tỉ số confidence phải ánh xạ thành trọng số trộn phù hợp;
(3) lợi ích thu được phải lớn hơn chi phí suy luận thêm. Mỗi điều kiện được kiểm tra bằng một phép đối
chứng ở mục 9 và 10.
