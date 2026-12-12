#set par(spacing: 0.9em)

= Phân tích và đề xuất cải tiến <sec-analysis>

== Ảnh hưởng của artifact và nhiễu dư <sec-mechanism>

Cộng lại tín hiệu gốc là đưa một phần nhiễu trở lại. Vì sao bản chép vẫn có thể chính xác hơn, và ở @sec-exp[mục] giảm nhiễu lại có
khi làm bản chép sai hơn? Một cách giải thích là bộ tăng cường để lại các sai lệch do chính quá trình xử lý, và bản chép nhạy với
những sai lệch đó hơn với phần nhiễu được đưa trở lại.

*Ba thành phần của đầu ra tăng cường.* Với tín hiệu sạch $s$ và nhiễu $n$ đồng bộ làm tham chiếu, phép phân rã dựa trên chiếu trực
giao (OPD) tách đầu ra tăng cường thành $hat(x) = t + N + A$ (@opd-diagram) @artifacts @ochiai2024. Thành phần đích $t$ là phần của $hat(x)$ giải thích được bằng các
bản trễ của tiếng nói đích, nên có thể khác âm sạch. Nhiễu dư $N$ là phần giải thích thêm được khi đưa các bản trễ của nhiễu vào
phép chiếu. Artifact $A$ là phần còn lại, vuông góc với cả hai. #link(<app-a>)[Phụ lục A] trình bày cách chiếu và cách xử lý các mẫu
bị cắt biên độ.

#figure(
  image("figures/opd-components.svg", width: 90%,
    alt: "Đầu ra tăng cường gồm thành phần đích t, nhiễu dư N và artifact A, vuông góc từng đôi; phép phân tích DSA giữ t và đổi biên độ của N hoặc A."),
  caption: [Ba thành phần vuông góc của đầu ra tăng cường. Hình học của phép chiếu ở Phụ lục A. Phép phân tích thay đổi trực tiếp biên độ (DSA, mục này) giữ nguyên $t$ và đổi biên độ của $N$ hoặc $A$. Sơ đồ do nhóm vẽ theo @artifacts @ochiai2024.],
) <opd-diagram>

Vì $y = s + n$ nằm trong không gian chiếu, phần artifact của tín hiệu kết hợp còn $(1 - w) A$ theo @eq-oa.
Trên các lượt SRB 0 dB không bị cắt biên độ, khi tăng $w$ từ 0 lên 0,5, mức artifact trung vị giảm từ −13,50 xuống
−19,56 dB, còn mức nhiễu dư tăng từ −21,82 lên −5,41 dB (đều tính so với năng lượng thành phần đích, @opd-levels).
Tỷ số năng lượng giữa phần giải thích được bằng tham chiếu và artifact tăng theo $w$ khi
$chevron.l hat(x), y chevron.r > 0$ @artifacts @ochiai2024; điều kiện này thỏa trên các lượt SRB 0 dB đã phân rã. Năng lượng cho
biết lượng nhiễu và artifact thay đổi thế nào, còn ảnh hưởng của từng thành phần lên bản chép cần một đối chứng, nên nhóm dùng DSA.

*Tác động lên bản chép.* Phân tích thay đổi trực tiếp biên độ (DSA) @artifacts @ochiai2024 giữ nguyên $t$ và giải mã
sau khi thêm riêng $N$ hoặc $A$. Ở mức gốc, phép đo phản ánh tác động của từng thành phần với năng lượng thực tế của nó.
Để so sánh ở cùng năng lượng, nhóm lần lượt đưa $N$ về mức của $A$ và $A$ về mức của $N$ trên từng lượt, rồi
so lỗi giữa hai bản chép tương ứng. @dsa-main cho thấy hai kết quả trên cùng tập.

#figure(
  image("figures/dsa-main.svg", width: 100%,
    alt: "Ở năng lượng gốc, WER của đích, đích cộng nhiễu dư và đích cộng artifact là 1,98%, 2,25% và 6,01%. Khi cân bằng năng lượng, hiệu WER artifact trừ nhiễu dư dương tại mức của artifact, còn khoảng tin cậy chứa 0 tại mức của nhiễu dư."),
  caption: [DSA với Whisper-large-v3 và MossFormerGAN trên 428 lượt SRB 0 dB không bị cắt biên độ (40 người nói, gồm dev
    và test). (A) WER khi thêm riêng từng thành phần ở năng lượng ban đầu. (B) Hiệu WER giữa thêm artifact và thêm nhiễu dư
    ở cùng năng lượng, với KTC 95% ghép cặp theo người nói. Hiệu dương nghĩa là thêm artifact gây nhiều lỗi hơn.],
) <dsa-main>

Trên SRB, ở mức năng lượng của artifact (mạnh hơn nhiễu dư khoảng 8 dB), thêm artifact làm Whisper-large-v3 sai nhiều hơn thêm
nhiễu dư 3,64 pp. Ở mức năng lượng của nhiễu dư, chênh lệch chưa rõ. Hướng này cùng chiều với wav2vec2 và với nhiễu trắng trên
VIVOS, còn với nhiễu điểm RIRS trên VIVOS khoảng tin cậy chứa 0 (@dsa-table). Vì vậy artifact gây hại hơn nhiễu dư khi năng lượng
của nó lớn, trong một số thiết lập đã khảo sát, chứ không phải trong mọi trường hợp: ở mức năng lượng của nhiễu dư trên VIVOS, xét
gộp hai nhiễu, hiệu thậm chí đổi chiều (−0,60 pp [−1,19; −0,04]). Khi thêm cả $N$ và $A$ ở mức gốc, mức tăng WER của Whisper-large-v3
trên SRB lớn hơn tổng hai mức tăng riêng 3,34 pp [2,31; 4,39].

Các phép đo ủng hộ cách giải thích rằng OA có thể giảm lỗi khi lợi ích từ giảm artifact lớn hơn tác hại của nhiễu đưa trở lại.
DSA giữ cố định $t$, trong khi OA có thể thay đổi cả $t$, nên chẩn đoán này chỉ giải thích một cơ chế có thể xảy ra và chưa định
lượng phần lợi ích của OA do giảm artifact.

== Giới hạn của confidence <sec-conf-limits>

Có hai câu hỏi khác nhau: đầu vào nào dễ nhận dạng hơn, và trọng số nào cho bản chép của tín hiệu kết hợp tốt nhất. Confidence
có ích cho câu hỏi thứ nhất nhưng chưa đủ cho câu hỏi thứ hai. Các phép đối chiếu dưới đây cần bản chép tham chiếu, nên chỉ dùng để
phân tích. _Oracle chọn đầu vào_ luôn chọn đầu vào ít lỗi hơn. _WER-OA_ kết hợp hai đầu vào với trọng số của mỗi đầu vào tỷ lệ
nghịch với WER thật của nó (có hằng số $10^(-8)$ tránh chia cho 0) @conf. _Oracle theo lưới_ chọn, cho từng câu, bản chép ít lỗi
nhất trong các trọng số đã giải mã.

*Xếp hạng hai đầu vào.* Trên sáu điều kiện nhiễu của test SRB, hiệu confidence $c(y) - c(hat(x))$ được chấm trên các lượt mà hai
đầu vào khác số lỗi. AUROC là 0,75 với Whisper-large-v3 (225/648 lượt) và 0,87 với wav2vec2 (444/648 lượt); mốc ngẫu nhiên là
0,5, và AUROC đo khả năng xếp lượt mà tín hiệu gốc ít lỗi hơn cao hơn lượt mà tín hiệu tăng cường ít lỗi hơn. Chẳng hạn, trên một
lượt có tiếng nói nền, bản chép nhiều lỗi nhận confidence 0,936, còn bản sau tăng cường nhận 0,760. Nhóm chưa kiểm tra độ hiệu
chuẩn, tức mức độ điểm confidence phản ánh xác suất nhận dạng đúng.

*Từ xếp hạng đến trọng số.* Công thức Conf-OA dùng cả độ lớn của hai điểm để đặt trọng số (@eq-confoa). Với Whisper-large-v3 ở
lần giải mã bổ sung SRB 0 dB, trọng số tập trung quanh 0,5 (trung vị 0,4977, khoảng tứ phân vị [0,4901; 0,5052]), nên Conf-OA có
cùng số lỗi với OA cố định ở 304/324 lượt. Với wav2vec2, việc đổi theo câu có ích so với một trọng số trung bình, nhưng đối chứng
đã hiệu chỉnh trên lưới mịn vẫn cho WER thấp hơn (@sec-conf-role[mục]). Do đó, đánh giá ánh xạ từ confidence sang trọng số cần
xét cả mức trọng số mà bộ nhận dạng ưa dùng.

*Thông tin còn thiếu.* Ngay cả khi biết lỗi của cả hai đầu vào, vẫn còn thiếu thông tin về bản chép của tín hiệu kết hợp. Với
Whisper-large-v3 ở lần giải mã bổ sung 0 dB, hai đầu vào có cùng số lỗi ở 157/324 lượt; trên nhóm này, OA cố định vẫn giảm WER từ
3,78% xuống 3,31%. WER-OA đạt 5,74% với Whisper-large-v3, thấp hơn OA cố định (6,88%) nhưng cao hơn oracle theo lưới (4,07%); với
wav2vec2, WER-OA đạt 16,14%, cao hơn cả OA cố định (14,17%) và oracle theo lưới (11,13%). So với OA cố định, oracle theo lưới giảm
WER 2,81 pp với Whisper-large-v3 và 3,04 pp với wav2vec2, trên các lưới đã giải mã (lần lượt 5 và 11 trọng số). Đây là mức giảm
lỗi tối đa trên các lưới đó khi biết bản chép đúng. Muốn khai thác một phần của nó, bộ chọn cần thông tin về chất lượng của chính
các bản chép ứng viên.

== Đề xuất chọn trọng số theo lỗi ước lượng <sec-proposal>

Từ hạn chế ở @sec-conf-limits[mục], nhóm đề xuất không suy trọng số từ confidence của hai đầu vào, mà giải mã một số tín hiệu kết hợp
quanh trọng số cố định rồi ước lượng lỗi của chính các bản chép đó (@proposal-fig). Gọi $w_0$ là trọng số cố định đã chọn trên tập
phát triển. Tập ứng viên gồm $w_0$ và $w_0 plus.minus "0,25"$, cắt vào $[0, 1]$ rồi bỏ các giá trị trùng, nên có tối đa ba ứng viên;
bước 0,25 là lựa chọn ban đầu. Với mỗi $w$, nhóm tạo $z_w$ theo @eq-oa và dùng cùng bộ nhận dạng để lấy bản chép và thống kê giải
mã. Bộ hồi quy dùng bản chép, số token và thống kê như trung bình và độ phân tán confidence token để dự đoán WER của bản chép
tương ứng. Lúc suy luận, chọn bản chép có lỗi ước lượng thấp nhất nếu mức giảm so với $w_0$ vượt ngưỡng $delta >= 0$; các trường
hợp còn lại dùng bản chép tại $w_0$ đã giải mã.

#figure(
  image("figures/proposal.svg", width: 88%,
    alt: "Quy trình năm bước: tín hiệu gốc và tăng cường, tạo tối đa ba ứng viên quanh w0, nhận dạng từng ứng viên, ước lượng lỗi của từng bản chép, chọn ứng viên ít lỗi ước lượng nhất hoặc giữ w0."),
  caption: [Quy trình đề xuất, chưa được triển khai hay đánh giá. Bộ ước lượng lỗi được huấn luyện và hiệu chỉnh trên dữ liệu có
    tham chiếu; lúc suy luận không cần bản chép tham chiếu. Sơ đồ do nhóm vẽ.],
) <proposal-fig>

Để huấn luyện bộ hồi quy, cần tín hiệu, tham chiếu văn bản và bản chép ứng viên từ cùng cặp bộ tăng cường–bộ nhận dạng; WER tính từ
tham chiếu là nhãn huấn luyện. Một tập có tham chiếu với người nói khác dùng để chọn ngưỡng $delta$ dựa trên WER gộp khi áp dụng quy
tắc trên. Khi triển khai, quy tắc chỉ dùng lỗi _ước lượng_ và cần một lần tăng cường, tối đa ba lần nhận dạng như Conf-OA, cộng thêm
chi phí của bộ hồi quy. Ngưỡng hạn chế những lần đổi dựa trên chênh lệch ước lượng nhỏ, nhưng không bảo đảm WER thật luôn giảm: dự
đoán sai vẫn có thể làm WER tăng.

Cui và Huang dùng đặc trưng âm học để dự đoán trọng số trước khi giải mã @cui2025 @huang2025. Cui cũng dùng WER của các ứng viên làm
tín hiệu huấn luyện @cui2025. e-WER và NoRefER ước lượng chất lượng bản chép khi thiếu tham chiếu @ewer2018 @norefer2023. Phương án
ở đây dùng lỗi ước lượng để so sánh các tín hiệu kết hợp _đã giải mã_, với bản chép tại trọng số cố định làm phương án dự phòng.

Đề xuất chưa được triển khai hay đánh giá. Phép kiểm chứng cần tách người nói giữa tập huấn luyện bộ ước lượng, tập hiệu chỉnh và
test. Trước hết, oracle trên đúng tập ứng viên cho biết lưới nhỏ còn giảm được bao nhiêu lỗi so với $w_0$. Giả thuyết cần kiểm tra
là bộ chọn có ngưỡng giảm WER gộp so với OA cố định, với thời gian xử lý gần Conf-OA. So sánh ghép cặp trên test với hai đầu vào,
OA cố định, Conf-OA và bộ chọn không ngưỡng cho biết lợi ích thêm và vai trò của ngưỡng; có thể đối chiếu thêm với trọng số tốt nhất
trên dev trong chính tập ứng viên. Báo cáo KTC theo người nói, tỷ lệ đổi ứng viên, tỷ lệ đổi làm tăng lỗi thật và thời gian xử lý
trên cùng phần cứng. Tiếng Việt và các phiên thu thực bổ sung dùng để kiểm tra khả năng chuyển điều kiện.
