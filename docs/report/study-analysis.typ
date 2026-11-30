= Phân tích sâu và đề xuất cải tiến

== Từ confidence của đầu mút đến WER sau trộn <sec-confidence>

#figure(
  image("figures/confidence.png", width: 100%),
  caption: [Replay ở 0 dB, 108 câu test × 3 loại nhiễu cho mỗi bộ nhận dạng. Trái: confidence của hai bản chép đầu vào; mỗi điểm là một câu với
    một loại nhiễu. Phía trên đường chéo, $c(y) > c(hat(x))$. Phải: phân bố trọng số $S'$ của
    Conf-OA trên cùng các lượt, so với trọng số cố định chọn trên dev. Công thức trong hình lược $epsilon$.],
) <confidence-scatter>

AUROC đo khả năng xếp hạng các lượt có số lỗi khác nhau ở hai đầu vào. Trên sáu điều kiện nhiễu
của test chính thức (648 lượt), điểm $c(y) - c(hat(x))$ đạt AUROC 0,75 [0,69; 0,81] với
Whisper-large-v3 (225 lượt khác lỗi) và 0,87 [0,82; 0,91] với wav2vec2 (444 lượt khác lỗi).
Trong replay 0 dB ở @confidence-scatter, phép chọn đầu mút theo argmax chọn đúng 113/167 lượt
khác lỗi với Whisper-large-v3 và 282/296 lượt với wav2vec2. Tỷ lệ chọn đúng còn phụ thuộc tỷ lệ
của hai lớp. Báo cáo chưa kiểm tra hiệu chuẩn của các điểm confidence.

Với Whisper-large-v3 trong replay này, hai điểm thường gần nhau, nên ánh xạ tỷ số cho $S'$ tập
trung quanh 0,5 (trung vị 0,4977; khoảng tứ phân vị [0,4901; 0,5052]). WER sau trộn còn phụ thuộc
vào tín hiệu mới tạo ra. Bảng @rank-strata ghi số theo nhóm xếp hạng.

Ở nhóm xếp sai, chuyển cứng có WER 24,14% vì luôn chọn đầu vào nhiều lỗi hơn, còn Conf-OA (16,72%) gần
OA cố định (16,64%). Ở nhóm này, WER của hai cách trộn thấp hơn chuyển cứng. Ở nhóm hai
đầu bằng nhau, chiếm 157/324 lượt (48,5%), cả hai đầu mút có WER 3,78% còn OA cố định và Conf-OA đều đạt 3,31%.
Nhãn "đầu mút nào tốt hơn" khi đó không mang thông tin; tuy vậy một bản trộn nằm giữa hai đầu mút vẫn
giảm lỗi, từ 3,78% xuống 3,31%.

Trong ca MS-SNSD 0 dB `8463-287645-0011`, Whisper chép nội dung có dấu hiệu là lời nói nền ở tín
hiệu gốc (confidence 0,936; 34 lỗi trên 17 từ tham chiếu). Sau tăng cường, số lỗi còn 5 dù confidence
giảm xuống 0,760. Conf-OA đặt $w = "0,552"$ và có 33 lỗi (@failure-cases, thí nghiệm gốc).

== Giới hạn của cách chọn trọng số theo confidence <sec-limits>

Confidence đo từng bản chép đầu vào. Kết quả ở @sec-ablation2 cho thấy giá trị của việc thay đổi
$w$ theo câu phụ thuộc đối chứng, còn @headroom cho thấy ngay cả WER thật của hai đầu mút cũng
chưa đủ để chọn một mức trộn tốt. Conf-OA còn cần thêm hai lượt nhận dạng so với OA cố định
(@sec-runtime).

== Đề xuất: ước lượng lỗi của các hỗn hợp ứng viên, có dự phòng về baseline <sec-proposal>

Trên replay SRB 0 dB với Whisper-large-v3, chọn ứng viên có ít lỗi nhất trong lưới đã giải mã đạt
4,07% WER; chọn đầu mút đạt 5,62%, còn WER-OA đạt 5,74% (@headroom). Ba giá trị đều dùng tham chiếu.
Lưới replay khác tập ba ứng viên dưới đây. Nhóm chưa kiểm chứng đề xuất.

Gọi $w_0$ là trọng số cố định của tín hiệu nhiễu, chọn theo WER trên dev. Thiết kế gồm các bước sau.

+ _Tập ứng viên cục bộ._ $G = {max(0, w_0 - "0,25"), w_0, min(1, w_0 + "0,25")}$, bỏ giá trị trùng. Bước 0,25
  là cấu hình xuất phát, chưa được chứng minh là tối ưu. Đầu mút 0 hoặc 1 chỉ xuất hiện khi phép cắt chạm
  tới chúng. Ví dụ với $w_0 = "0,5"$ là ${"0,25"; "0,5"; "0,75"}$, với $w_0 = "0,1"$ là ${0; "0,1"; "0,35"}$.
+ _Giải mã ứng viên._ Với mỗi $w in G$, tạo $z_w = w y + (1 - w) hat(x)$ rồi giải mã bằng cùng bộ ASR
  đã đóng băng, thu được bản chép $h_w$ và các thống kê có sẵn khi suy luận.
+ _Ước lượng lỗi._ Bộ hồi quy dự đoán $hat(e)_w$ từ số token trong bản chép và các thống kê của bộ giải mã
  (chẳng hạn trung bình và độ phân tán của confidence token nếu bộ giải mã cung cấp). Mục tiêu là WER
  của câu tính theo %, không âm và có thể vượt 100%. Cần bản chép tham chiếu để tạo nhãn lúc huấn luyện
  và để hiệu chỉnh ngưỡng. Khi suy luận chỉ dùng bản chép ứng viên và thống kê sẵn có.
+ _Chọn có dự phòng._ $w^* = arg min_(w in G) hat(e)_w$; ưu tiên $w_0$ khi hòa, rồi chọn $w$ nhỏ
  hơn nếu các ứng viên còn lại hòa. Đặt $hat(e)_0 = hat(e)_(w_0)$ và $hat(e)^* = hat(e)_(w^*)$.
  Trả về $h_(w^*)$ khi $hat(e)_0 - hat(e)^* > tau$, với $tau >= 0$ tính bằng điểm phần trăm WER.
  Các trường hợp còn lại giữ $h_(w_0)$. Ngưỡng có thể hạn chế đổi phương án khi lợi ích ước lượng nhỏ.
  WER thật vẫn có thể tăng.

Mỗi câu cần một lần tăng cường và tối đa ba lượt giải mã ứng viên, kể cả baseline. Kết quả đã giải
mã được dùng lại khi trả bản chép. Độ trễ của đề xuất cần được đo.

== Quan hệ với các công trình trước <sec-prior>

Cui và cộng sự (§III-A2/III-B) dùng vector WER để huấn luyện bridging module dự đoán hệ số từ tín
hiệu. Huang và cộng sự (§2.2) dùng fbank dự đoán trọng số của ba đường âm thanh, với CER làm nhãn.
Cả hai dự đoán trọng số từ đặc trưng âm học. @cui2025 @huang2025

e-WER ước lượng WER khi không có tham chiếu lúc suy luận. NoRefER học xếp hạng chất lượng bản
chép bằng học tương phản; điểm này chưa mặc nhiên là WER đã hiệu chuẩn. Trong thiết kế của nhóm,
bộ ước lượng đánh giá chính các hỗn hợp đã giải mã và chỉ rời baseline khi chênh lệch vượt ngưỡng.
@ewer2018 @norefer2023

== Đánh giá cần làm sau này <sec-validation>

Nhóm chưa chạy thí nghiệm nào cho đề xuất; phần này chỉ mô tả cách đánh giá.

- _Dữ liệu._ Tập huấn luyện bộ ước lượng, tập hiệu chỉnh ngưỡng và tập test tách theo người nói. Ngưỡng
  $tau$ nên đặt trên một tập hiệu chỉnh độc lập hoặc bằng kiểm chứng chéo theo nhóm người nói. Cần thêm người
  nói test so với 27 người ở thí nghiệm hiện tại, cùng dữ liệu tiếng Việt (tỷ lệ lỗi token và CER) và bản
  thu thực có bản chép đáng tin, nhiều phiên hơn CHiME-6.
- _So sánh trên cùng mẫu._ Tín hiệu nhiễu, chỉ tăng cường, OA cố định, Conf-OA, bộ chọn ứng viên không có
  ngưỡng và bộ chọn có ngưỡng.
- _Chỉ số._ Oracle trên cùng tập $G$; regret (chênh WER so với oracle trên $G$); tỷ lệ lần đổi
  trọng số làm tăng lỗi thật; WER toàn tập; hiệu ghép cặp bằng bootstrap theo người nói; RTF. Phân biệt sai
  số ước lượng (calibration) với giá trị khi dùng để chọn.
Cần theo dõi độ bền của bộ ước lượng khi thay cặp SE–ASR hoặc đổi miền dữ liệu.
