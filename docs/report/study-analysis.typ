= Phân tích và đề xuất cải tiến <sec-analysis>

== Vì sao kết hợp có lợi: giảm artifact, đổi lại thêm nhiễu dư <sec-mechanism>

Để biết bộ tăng cường để lại những gì, nhóm dùng phép phân rã dựa trên chiếu trực giao (orthogonal projection-based
decomposition, OPD) của Ochiai và cộng sự @ochiai2024 @artifacts. Với tham chiếu sạch $s$ và nhiễu $n$ đồng bộ, đầu ra
tăng cường được tách thành ba phần vuông góc (@opd-decomposition):

$ hat(x) = t + N + A. $ <eq-opd>

Thành phần đích $t$ là hình chiếu của $hat(x)$ lên không gian sinh bởi 512 bản trễ (32 ms) của $s$; nhiễu dư $N$ là phần
chiếu thêm khi mở rộng không gian bằng các bản trễ của $n$; artifact $A$ là phần còn lại, vuông góc với cả hai. Vì vậy $t$ là một phần
của đầu ra tăng cường chứ không phải âm sạch, và "artifact" ở đây là khái niệm theo không gian chiếu, không đồng nhất với
cảm nhận khi nghe. Vì $y = s + n$ nằm trong không gian chiếu, tín hiệu gốc không có artifact, và trong tín hiệu kết hợp @eq-oa biên
độ artifact bằng $(1 - w)$ lần biên độ artifact của $hat(x)$. Khi $chevron.l hat(x), y chevron.r > 0$ (đúng với mọi mẫu
đã đo), tỷ số tín hiệu trên artifact tăng đơn điệu theo $w$ (Mệnh đề 1 của @ochiai2024); WER thì phải đo riêng.

#figure(
  image("figures/opd-decomposition.svg", width: 82%),
  caption: [Ba thành phần trực giao của đầu ra tăng cường theo phép phân rã của @ochiai2024: thành phần đích $t$,
    nhiễu dư $N$ và artifact $A$.],
) <opd-decomposition>

Ở 0 dB, chỉ tăng cường ($w = 0$) để lại artifact ở mức −13,50 dB và nhiễu dư ở −21,82 dB so với thành phần đích: bộ tăng
cường loại phần lớn nhiễu nhưng để lại artifact mạnh hơn nhiễu dư khoảng 8 dB. Khi $w = "0,5"$, artifact giảm còn −19,56 dB
nhưng nhiễu dư tăng lên −5,41 dB (@tradeoff-acoustic). Kết hợp với tín hiệu gốc vì vậy là đổi bớt artifact lấy thêm nhiễu dư.

#figure(
  image("figures/tradeoff-acoustic.png", width: 80%),
  caption: [Năng lượng trung vị của nhiễu dư và artifact so với thành phần đích khi tăng trọng số $w$ của tín hiệu gốc
    (SRB, MossFormerGAN; 428 mẫu 0 dB và 470 mẫu 10 dB không bão hòa).],
) <tradeoff-acoustic>

Đổi như vậy có lợi hay không còn tùy artifact và nhiễu dư, bên nào gây hại nhiều hơn cho bộ nhận dạng. Phân tích thay đổi trực tiếp
biên độ (direct scaling analysis, DSA) trả lời câu hỏi này: giữ $t$, thêm lại riêng $N$ hoặc riêng $A$, rồi giải mã. Để so
sánh công bằng, phần thêm vào được co giãn về cùng năng lượng, ở mức của $A$ (cao) hoặc mức của $N$ (thấp). Trên 428 lượt SRB
0 dB không bão hòa (40 người nói, gồm dev và test), Whisper-large-v3 có WER 1,98% với riêng $t$, 2,25% khi thêm $N$ và 6,01%
khi thêm $A$. Ở cùng mức năng lượng cao, thêm artifact làm WER cao hơn thêm nhiễu dư 3,64 pp [2,79; 4,54]; ở mức thấp, hiệu
chỉ là +0,13 pp [−0,04; +0,34], chưa phát hiện khác biệt. Kết quả cùng chiều với wav2vec2 (+6,68 pp ở mức cao) và với nhiễu
trắng trên VIVOS, nhưng không phải mọi nơi: với nhiễu điểm RIRS trên VIVOS, hiệu ở mức cao chưa rõ (+1,19 pp [−0,59; 3,05])
(#link(<app-b>)[Phụ lục B]). Vậy artifact không phải lúc nào cũng tệ hơn nhiễu dư; trong thiết lập này, nó gây hại rõ hơn khi năng lượng đủ lớn, và đó là lúc
đổi artifact lấy nhiễu dư có lợi. Thêm cả hai thành phần cùng lúc làm WER tăng nhiều hơn tổng hai tác động riêng (+3,34 pp
[2,31; 4,39] trên 428 lượt), nên tác động của chúng không cộng tuyến tính.

== Vì sao confidence của hai đầu vào chưa đủ để chọn trọng số? <sec-conf-limits>

Confidence của hai đầu vào cho biết khá tốt đầu nào ít lỗi hơn: trên sáu điều kiện nhiễu của test chính thức, AUROC
của $c(y) - c(hat(x))$ trên các lượt có số lỗi khác nhau là 0,75 với Whisper-large-v3 và 0,87 với wav2vec2. Nhưng xếp hạng đúng
chưa đủ để chọn được trọng số tốt, vì ba lý do.

Thứ nhất, với Whisper, hai điểm confidence thường gần nhau, nên trọng số @eq-confoa dồn quanh 0,5 (trung vị 0,4977, khoảng tứ
phân vị [0,4901; 0,5052] ở thí nghiệm bổ sung 0 dB). Conf-OA khi đó gần như một OA cố định $w = "0,5"$, khớp với việc nó cho cùng số
lỗi với OA cố định ở 304/324 lượt.

Thứ hai, confidence đo bản chép của từng đầu vào, không đo bản chép của tín hiệu kết hợp tạo ra sau đó.
Ở 157/324 lượt (48,5%), hai đầu vào có cùng số lỗi nên không có bên nào "tốt hơn" để xếp hạng, nhưng tín hiệu kết hợp vẫn giảm WER từ
3,78% xuống 3,31%. Ngay cả khi dùng WER thật của hai đầu vào (WER-OA), kết quả vẫn cách xa oracle trên lưới đã giải mã, và với wav2vec2 còn kém OA cố định (@sec-select[mục]).

Thứ ba, confidence có
thể sai trong một số ca: với nhiễu MS-SNSD (có dấu hiệu chứa lời nói nền), Whisper chép nhầm câu của người nói nền với confidence 0,936,
cao hơn bản tăng cường chép gần đúng (0,760), và Conf-OA giữ gần nguyên bản chép sai. Ngoài ra, confidence còn phụ thuộc cách giải mã: chênh lệch Conf-OA trừ OA cố định trên VIVOS thay đổi khi đổi cấu hình giải
mã (@sec-transfer[mục]). Cuối cùng, nhóm mới đo khả năng xếp hạng của
confidence, chưa đo hiệu chuẩn xác suất.

Tóm lại, lợi ích của OA chủ yếu đến từ việc chọn đúng _trọng số nền_ cho cặp bộ tăng cường–bộ nhận dạng. Phần thay đổi theo câu
có ích với wav2vec2 so với OA dùng trọng số trung bình $overline(w)$, nhưng chưa vượt được một trọng số cố định đã hiệu chỉnh tốt, trong khi phải nhận dạng gấp ba lần. Dư địa của việc chọn trọng số theo câu vẫn lớn (oracle trên lưới đã giải mã thấp hơn OA cố định gần 3 pp),
nhưng muốn khai thác dư địa đó, tín hiệu điều khiển cần dự đoán được lỗi của chính tín hiệu kết hợp, chứ không phải độ tin cậy của hai đầu vào.

== Đề xuất: ước lượng lỗi của chính các tín hiệu kết hợp rồi mới chọn trọng số <sec-proposal>

Từ phân tích trên, nhóm đề xuất đổi mục tiêu của bộ điều khiển. Thay vì suy trọng số từ hai đầu vào, bộ điều khiển tạo vài tín hiệu kết hợp ứng viên
quanh trọng số cố định, giải mã chúng, ước lượng lỗi của từng bản chép, và chỉ đổi khỏi baseline khi lợi ích ước lượng đủ lớn. Cụ thể gồm bốn bước:

+ *Ứng viên.* Gọi $w_0$ là trọng số cố định chọn trên dev. Tập ứng viên gồm $w_0$ và $w_0 plus.minus "0,25"$, cắt vào $[0, 1]$
  và bỏ giá trị trùng, nên có tối đa ba ứng viên. Bước 0,25 là điểm xuất phát, chưa được tối ưu.
+ *Giải mã.* Mỗi ứng viên $z_w$ được giải mã bằng cùng bộ nhận dạng, cho bản chép và các thống kê của bộ giải mã.
+ *Ước lượng lỗi.* Một bộ hồi quy dự đoán WER của từng bản chép từ số token và thống kê giải mã (ví dụ trung bình và độ phân tán
  của confidence token). Bộ hồi quy cần bản chép tham chiếu để huấn luyện và hiệu chỉnh; lúc suy luận chỉ dùng bản chép ứng viên.
+ *Chọn có dự phòng.* Chọn ứng viên có lỗi ước lượng thấp nhất, nhưng chỉ thay $w_0$ khi mức giảm ước lượng vượt một ngưỡng
  $tau >= 0$ chọn trên dữ liệu hiệu chỉnh; khi hòa hoặc lợi ích nhỏ, giữ bản chép của $w_0$.

Mỗi câu cần một lần tăng cường và tối đa ba lần nhận dạng, tức bằng số lần nhận dạng của Conf-OA; bản chép được chọn lấy lại từ các lần giải mã đã có.
Ngưỡng $tau$ hạn chế việc đổi phương án khi bộ ước lượng không chắc, nhưng không bảo đảm WER thật không tăng.

Đề xuất gần với hai nhóm công trình. Nhóm thứ nhất là Cui và cộng sự, Huang và cộng sự: họ dự đoán trọng số kết hợp từ đặc trưng âm học, với nhãn tạo từ
WER hoặc CER @cui2025 @huang2025. Nhóm thứ hai gồm e-WER, ước lượng WER không cần tham chiếu, và NoRefER, học xếp hạng chất lượng bản chép
@ewer2018 @norefer2023. Điểm khác của đề xuất là ước lượng lỗi trên chính các tín hiệu kết hợp đã giải mã và có cơ chế giữ baseline;
nhóm không cho rằng từng thành phần là mới.

*Kiểm chứng cần làm.* Nhóm chưa cài đặt hay đánh giá đề xuất. Một đánh giá hợp lệ cần ba việc: tách người nói giữa tập huấn luyện bộ ước
lượng, tập hiệu chỉnh ngưỡng và tập test; so sánh trên cùng mẫu với tín hiệu nhiễu, chỉ tăng cường, OA cố định, Conf-OA, bộ chọn
không ngưỡng và có ngưỡng; báo cáo oracle trên đúng tập ứng viên, WER gộp với KTC theo người nói, tỷ lệ lần đổi làm tăng lỗi thật,
và chi phí. Cần thêm người nói test, dữ liệu tiếng Việt và bản thu thực nhiều phiên hơn.
