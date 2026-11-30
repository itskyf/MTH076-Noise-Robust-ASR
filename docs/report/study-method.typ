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
bằng chứng âm học để suy ra từ. Hai mục tiêu này không đồng nhất. Giả thuyết thường được nêu là bộ nhận dạng, vốn học từ dữ liệu có nhiễu
"tự nhiên", kém bền hơn với các sai lệch do xử lý phi tuyến tạo ra; bộ tăng cường còn có thể làm mất hoặc
méo một vùng tiếng nói. Phép phân tích trực tiếp ở mục sau kiểm tra giả thuyết này bằng can thiệp trên
waveform, trong phạm vi bộ tăng cường, dữ liệu và mức năng lượng đã thử.

Các công trình trọng tâm ghi nhận hiện tượng này với những giao thức khác nhau (số liệu do bài báo công bố):

- Ochiai và cộng sự: trên WSJ có nhiễu CHiME-3, WER của tín hiệu nhiễu là 15,9%; sau bộ tăng cường học
  theo loss SNR là 16,6%; trộn hai tín hiệu trở lại 13,0% (Bảng III). @ochiai2024
- Li và cộng sự: trên CHiME-4 test-real, kênh 5, Whisper-large có WER 6,48% với tín hiệu nhiễu và
  15,75% sau GR-KAN MP-SENet (Bảng 1); với Demucs là 29,65% (Bảng 2). @conf
- Shao và cộng sự: cùng một đặc trưng Mel phục hồi, bước tái tạo waveform qua vocoder đã đủ làm tăng
  WER trên CHiME-4 từ 9,6%/7,7% lên 10,2%/8,4% (Bảng VIII). @cleanmel

#figure(
  image("figures/se-effect.png", width: 100%),
  caption: [WER của tín hiệu nhiễu và tín hiệu sau tăng cường (MossFormerGAN_SE_16K) trên tập test giữ riêng:
    108 câu của 27 người nói, mỗi người bốn câu. Mỗi loại nhiễu có hai cột, 10 dB và 0 dB. Thanh sai số
    là khoảng tin cậy (KTC) 95% của bootstrap theo cụm người nói. Hai bảng con có thang tung khác nhau.
    Kết quả chính thức của nhóm.],
) <se-effect>

@se-effect cho thấy kết quả của nhóm trên Speech Robust Bench. Với Whisper-large-v3, tăng cường làm
WER tăng từ 9,08% lên 16,40% ở nhiễu trắng 0 dB (chênh lệch +7,32 điểm, KTC 95% [5,11; 9,77]) nhưng
giảm từ 5,95% xuống 4,11% ở nhiễu WHAM! 0 dB (−1,84 điểm [−3,14; −0,55]). Gộp bảy điều kiện (gồm điều
kiện sạch), chênh lệch tăng cường trừ tín hiệu nhiễu là +0,69 điểm [−0,23; +1,58]: khoảng tin cậy chứa 0
nên phép phân tích này chưa phát hiện được khác biệt. Với
wav2vec2-large-960h, tăng cường giảm WER ở mọi điều kiện nhiễu (ví dụ nhiễu trắng 0 dB: −52,14 điểm
[−56,26; −47,76]). Như vậy tác dụng của cùng một bộ tăng cường phụ thuộc vào loại nhiễu và vào bộ
nhận dạng.

== Giải thích: nhiễu còn sót lại và sai lệch do quá trình xử lý

Ochiai và cộng sự dùng phép phân rã dựa trên chiếu trực giao (orthogonal projection-based
decomposition, OPD) để tách tín hiệu sau tăng cường thành ba thành phần trực giao với một mục tiêu
tiếng nói duy nhất @ochiai2024:

$ hat(x) = s_"target" + e_"noise" + e_"artif" $ <eq-opd>

Trong đó $hat(x)$ là tín hiệu sau tăng cường, $s_"target"$ là thành phần đích, $e_"noise"$ là nhiễu còn
sót lại và $e_"artif"$ là _artifact_. @opd-decomposition tóm tắt ý nghĩa của từng thành phần.

#figure(
  image("figures/opd-decomposition.svg", width: 100%),
  caption: [Ba thành phần trực giao của tín hiệu sau tăng cường (theo phép phân rã của @ochiai2024)
    và cách hiểu bằng hình học. Thành phần đích và nhiễu dư nằm trong không gian sinh bởi các bản dịch
    trễ của tiếng nói và nhiễu; artifact là phần vuông góc với không gian đó.],
) <opd-decomposition>

- _Thành phần đích_: phần của $hat(x)$ diễn đạt được bằng tổ hợp tuyến tính các bản dịch trễ của tiếng
  nói sạch. Đây là bằng chứng âm học của chính tiếng nói.
- _Nhiễu dư_: phần nằm ngoài thành phần đích nhưng vẫn diễn đạt được từ tiếng nói và nhiễu gốc. Loại sai
  khác này có thể gần với nhiễu mà nhiều bộ nhận dạng đã gặp khi huấn luyện; đây là giả thuyết, báo cáo
  không kiểm tra riêng.
- _Artifact_: phần không diễn đạt được như vậy. Nó là thành phần "không tự nhiên" do quá trình xử lý
  tạo ra, chẳng hạn phổ bị làm mờ hay méo.

"Artifact" ở đây được định nghĩa bởi phép phân rã (không gian con tuyến tính với 512 độ trễ), không
dựa trên cảm nhận khi nghe; ba thành phần không nhất thiết là ba nguồn âm nghe phân biệt được. Chi tiết
phép tính và kiểm tra số học nằm ở Phụ lục B.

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

Kết quả (@dsa-exact; Whisper-large-v3, SRB 0 dB, 428 trường hợp không bão hòa của dev và test; chẩn đoán
dùng tham chiếu): thành phần đích riêng cho WER 1,98%, đích cộng nhiễu dư ($t + N$) 2,25%, đích cộng
artifact ($t + A$) 6,01%. Khi cân bằng ở mức năng lượng của artifact
(khoảng −14 dB so với thành phần đích), WER của $t + A$ cao hơn WER của $t + N$ là +3,64 điểm [2,79; 4,54].
Ở mức năng lượng của nhiễu dư (khoảng −22 dB), chênh lệch A trừ N là +0,13 điểm [−0,04; +0,34]; khoảng
tin cậy chứa 0, nên phân tích này không phát hiện được khác biệt ở mức năng lượng thấp. Chênh lệch ở mức
năng lượng cao khác nhau theo loại nhiễu: nhiễu trắng +5,84 điểm [4,36; 7,49], MS-SNSD +3,20 điểm
[2,01; 4,53], WHAM! +1,72 điểm [1,10; 2,40].

Kết quả chỉ áp dụng cho bộ tăng cường, dữ liệu, định nghĩa phép chiếu và mức năng lượng đã xét; nó
không xếp hạng artifact và nhiễu nói chung. Ba điểm cần lưu ý khi diễn giải. Thứ nhất, matched-energy DSA
là bằng chứng có kiểm soát trên waveform cho các thành phần được chiếu trong thiết lập này, chưa phải cơ
chế nhân quả đã chứng minh cho mọi mô hình. Thứ hai, nhiễu dư và artifact cùng có mặt trong đầu ra tăng
cường nguyên bản ($t + N + A$) gây lỗi lớn hơn tổng lỗi của từng phần trên thang WER (tương tác +3,08
điểm [2,10; 4,08] ở Whisper-large-v3); Levenshtein và giải mã vốn không cộng tuyến tính, nên con số này
chưa đủ để kết luận về tương tác âm học. Thứ ba, trên VIVOS artifact cũng gây lỗi nhiều hơn nhiễu điểm
RIRS ở mức năng lượng cao, nhưng chênh lệch +1,19 điểm [−0,59; 3,05] có khoảng chứa 0.

== Giải pháp: trộn tín hiệu gốc với tín hiệu đã tăng cường

Observation Addition nội suy tín hiệu nhiễu $y$ với tín hiệu đã tăng cường $hat(x)$ theo một hệ số
$w in [0, 1]$ @ochiai2024 @conf:

$ overline(x) = w times y + (1 - w) times hat(x) $ <eq-oa>

Với $w = 0$, kết quả là tín hiệu tăng cường; với $w = 1$, đó là tín hiệu nhiễu. Tín hiệu nhiễu nằm trong không gian
sinh bởi tiếng nói và nhiễu gốc nên có thành phần artifact bằng 0 trong phép phân rã; do đó biên độ
artifact của bản trộn bằng $(1 - w)$ lần biên độ artifact của tín hiệu tăng cường, trong khi một phần nhiễu
gốc quay lại. Trộn đổi bớt artifact lấy thêm nhiễu gốc. Ochiai và cộng sự chứng minh rằng tỉ số tín hiệu
trên artifact (SAR) tăng đơn điệu khi $chevron.l hat(x), y chevron.r > 0$ (Mệnh đề 1); WER vẫn phải đo
riêng. @ochiai2024

== OA với trọng số cố định

Cách đơn giản nhất là chọn trước một $w$ cố định trên tập phát triển (dev), rồi áp dụng cho mọi câu.
Ochiai và cộng sự chọn $w$ theo WER trên tập phát triển, trên lưới từ 0,0 đến 1,0 với bước 0,1
(§VII-A, §VIII-A và §VIII-B của bài báo). @ochiai2024 Khi suy luận, pipeline gồm một lần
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
thay đổi về bộ giải mã được xét ở @sec-runtime.

Conf-OA cần ba lần nhận dạng cho mỗi câu: hai lần cho hai đầu vào để lấy confidence và một lần cho tín
hiệu trộn (@oa-pipeline, phần B). OA cố định chỉ cần một lần.

#figure(
  image("figures/oa-pipeline-report.svg", width: 100%),
  caption: [Hai pipeline trộn tín hiệu. Phần A: OA với trọng số cố định. Phần B: Conf-OA, trong đó trọng số
    $S'$ suy ra từ confidence của hai bản chép đầu vào. Sơ đồ do nhóm vẽ theo @ochiai2024 @conf.],
) <oa-pipeline>

Bài báo của Li và cộng sự còn xét hai biến thể liên quan. _Chuyển cứng_ (Conf-Switch) chỉ chọn đầu vào
có confidence cao hơn (phương trình 6). _WER-OA_ thay confidence bằng nghịch đảo WER thật của hai đầu
vào (phương trình 2), nên cần bản chép tham chiếu và chỉ là đối chứng oracle. Sato và cộng sự học một bộ
phân loại để chuyển cứng giữa tín hiệu nhiễu và tín hiệu tăng cường; Li và cộng sự (§3.4) đổi xác suất
hậu nghiệm của loại bộ phân loại này thành hệ số OA. @sato2022 @conf

Kết quả đã công bố, đối chiếu với Bảng 1–2 và Eq. 2 của @conf (số liệu của tác giả, giao thức riêng):

- Bảng 1–2 so sánh SNR-OA (có và không cắt biên), DNSMOS-OA, OA dùng bộ phân loại 2 và 3 lớp, Conf-Switch,
  Conf-OA và WER-OA, cùng hai đầu mút. Conf-OA có WER thấp hơn các cách đặt trọng số trước đó ở đa số ô
  nhưng không phải mọi ô (ví dụ Conf-Switch với Whisper trên VoiceBank+DEMAND: 2,01% so với 2,24%).
- Bảng 1 (GR-KAN MP-SENet + Whisper): Conf-OA thấp hơn tín hiệu nhiễu ở cả hai phần của CHiME-4, từ 5,36%
  xuống 4,97% (mô phỏng) và từ 6,48% xuống 5,86% (thật). Bảng 2 (Demucs + Whisper): Conf-OA cao hơn tín
  hiệu nhiễu ở cả hai phần, 5,64% so với 5,36% và 6,60% so với 6,48%; với Parakeet ở phần mô phỏng cũng
  tăng (5,40% so với 5,24%). Tác giả giải thích rằng tín hiệu yếu hơn không đủ để cải thiện tín hiệu mạnh hơn.
- WER-OA có WER thấp nhất trong các phương án được báo cáo ở cả 18 cột của Bảng 1–2. WER-OA dùng WER đầu
  mút tính từ bản chép tham chiếu, nên đây là một đối chứng oracle theo công thức của họ; nó không phải
  cận toán học của hiệu năng khi trộn.
- Bảng 3 (Parakeet): trong nhóm "mơ hồ", WER của hai đầu vào bằng nhau và 95,91% mẫu cho cùng kết quả với
  OA và chuyển cứng. Lợi thế của OA so với chuyển cứng xuất hiện ở nhóm confidence xếp sai.
- Bảng 4 (wav2vec2): OA theo khung cho WER cao hơn OA theo câu trong thiết lập của họ.

== Câu hỏi nghiên cứu của nhóm <sec-question>

Hai công trình gần nhất dùng hai loại đối chứng khác nhau. Ochiai và cộng sự dùng OA cố định với trọng số
chọn theo WER trên tập phát triển, lưới 0,0 đến 1,0 bước 0,1 (§VII-A, §VIII-A và §VIII-B) @ochiai2024.
Bảng 1–2 của Li và cộng sự so sánh Conf-OA với các cách đặt trọng số kể trên cùng chuyển cứng và WER-OA;
hai bảng đó không có hàng OA cố định chọn theo WER trên dev @conf. Phép so sánh của nhóm vì vậy đo giá trị
tăng thêm của thích nghi theo confidence so với một baseline cố định đơn giản nhưng đã được hiệu chỉnh,
trong thiết lập riêng của nhóm. Dữ liệu, bộ tăng cường và bộ giải mã đều khác hai bài báo, nên đây không
phải một bản tái hiện ở cùng điều kiện.

Từ đó nhóm đặt câu hỏi cụ thể cho phần phân tích:

#align(center)[
  #text(font: "Noto Sans", size: 11pt, weight: "bold")[
    Confidence của ASR có phải là căn cứ phù hợp để quyết định mức độ tăng cường tiếng nói hay không?
  ]
]

Câu hỏi gồm ba vấn đề riêng: (1) xếp hạng đầu mút, tức confidence có cho biết đầu vào nào ít lỗi hơn; (2)
ánh xạ trọng số, tức tỉ số confidence có chuyển thành mức trộn phù hợp; (3) lỗi thực của tín hiệu đã trộn,
và liệu lợi ích có đáng chi phí suy luận thêm. Confidence là điểm do mô hình tự tính, không phải độ đúng
đã đo. Các phép đối chứng ở mục 9 và 10 lần lượt kiểm tra ba vấn đề này.
