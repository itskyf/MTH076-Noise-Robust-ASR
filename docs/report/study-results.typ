= Kết quả và ablation

Kết quả chính thức dùng 108 câu test của 27 người nói giữ riêng. @ablation-map liệt kê các đối chứng. Các bảng ghi rõ phép so sánh
nào dùng replay hoặc tham chiếu. Hiệu âm nghĩa là phương án đứng trước có tỷ lệ lỗi thấp hơn.
Đơn vị pp là điểm phần trăm.

== Tăng cường thay đổi WER theo loại nhiễu và bộ nhận dạng

#figure(
  image("figures/se-effect.png", width: 100%),
  caption: [WER của tín hiệu nhiễu và tín hiệu sau tăng cường (MossFormerGAN_SE_16K) trên tập test giữ riêng:
    108 câu của 27 người nói, mỗi người bốn câu. Mỗi loại nhiễu được biểu diễn ở 10 dB và 0 dB. Thanh sai số
    là khoảng tin cậy (KTC) 95% của bootstrap theo cụm người nói. Hai bảng con có thang tung khác nhau.
    Kết quả chính thức của nhóm.],
) <se-effect>

Ở nhiễu trắng 0 dB, WER của Whisper-large-v3 tăng từ 9,08% lên 16,40% sau tăng cường
(+7,32 pp [5,11; 9,77]). Với WHAM! ở cùng mức SNR, WER giảm từ 5,95% xuống 4,11%
(−1,84 pp [−3,14; −0,55]). wav2vec2 giảm WER ở cả sáu điều kiện nhiễu. Nhóm ghi số theo điều
kiện trong @tab-enh-raw và các ví dụ bản chép ở @failure-cases.

== Ablation 1: giá trị của tăng cường và của trộn tín hiệu

#figure(
  table(
    columns: (1.65fr, 0.85fr, 0.95fr, 1.15fr, 0.85fr, 1.75fr),
    align: (left, right, right, right, right, right),
    table.header([Bộ nhận dạng], [Tín hiệu nhiễu], [Chỉ tăng cường], [OA cố định ($w$)], [Conf-OA], [Conf-OA $-$ OA cố định]),
    [Whisper-large-v3], [5,10], [5,79], [4,28 (0,50)], [4,24], [−0,04 [−0,16; +0,07]],
    [Whisper-small], [9,64], [9,42], [7,18 (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
    [wav2vec2, lưới thô], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
    [wav2vec2, lưới mịn], [26,49], [9,04], [7,93 (0,10)], [8,51], [+0,58 [+0,29; +0,85]],
  ),
  caption: [WER (%) trên tập test, gộp 7 điều kiện (gồm điều kiện sạch); cột cuối là hiệu ghép cặp và KTC 95%. $w$ là
    trọng số của tín hiệu gốc, chọn trên dev (trong ngoặc tròn). Hai hàng wav2vec2 dùng cùng một kết quả
    Conf-OA. Lưới thô được đặt trước; lưới mịn được bổ sung sau khi xem kết quả. Hiệu tính bằng điểm phần trăm (pp). KTC của từng phương án có trong hồ sơ kết quả. Kết quả chính thức của nhóm với MossFormerGAN_SE_16K.],
) <ablation-main>

#figure(
  image("figures/fusion-0db.png", width: 100%),
  caption: [WER trên tập test ở ba điều kiện 0 dB cho bốn phương án. Thanh sai số là KTC 95% của bootstrap theo
    người nói; số ghi trên nhóm nhiễu trắng là WER của Whisper-large-v3. Kết quả chính thức của nhóm.],
) <fusion-0db>

Với hai Whisper, OA cố định có WER gộp thấp hơn cả hai đầu mút. Cả hai KTC của hiệu Conf-OA
trừ OA cố định đều chứa 0. So sánh này chưa phát hiện lợi ích tăng thêm và chưa kiểm định tương đương.

Với wav2vec2, Conf-OA giảm 0,53 pp so với đối chứng của lưới thô ($w = 0$). OA cố định đạt
WER thấp hơn Conf-OA khi dùng lưới mịn ($w = "0,10"$); việc bổ sung lưới là hậu nghiệm dù $w$
vẫn được chọn trên dev. Phép lặp với FRCRN xác định trước lưới mịn và chỉ xét ba điều kiện
0 dB: OA cố định 16,22%, Conf-OA 16,64%, hiệu +0,41 pp [−0,20; +1,01]. Với Whisper-large-v3
trong phép lặp đó, hiệu là −0,07 pp [−0,21; +0,04] (7,48% so với 7,55%).

== Vì sao trộn có thể có lợi: đánh đổi giữa nhiễu dư và artifact

Đường WER trong @tradeoff-wer đo kết quả của bản trộn. @tradeoff-acoustic cho thấy thay đổi về năng lượng của hai thành phần khi tăng $w$.

#figure(
  image("figures/tradeoff-wer.png", width: 100%),
  caption: [WER theo trọng số $w$ trên cùng 108 câu test ở ba điều kiện 0 dB (gộp 324 lượt). Đường xanh là
    OA với $w$ cố định, thanh sai số là KTC 95%; điểm tím là Conf-OA đặt tại trung vị trọng số $S'$ của nó.
    Chạy lại trên dữ liệu đã từng xem kết quả.],
) <tradeoff-wer>

#figure(
  image("figures/tradeoff-acoustic.png", width: 92%),
  caption: [Năng lượng nhiễu dư và artifact so với thành phần đích khi tăng trọng số $w$ (trung vị, phép chiếu
    hữu hạn đã hiệu chỉnh; 428 mẫu 0 dB và 470 mẫu 10 dB không bão hòa). Nét đứt là phép chiếu cũ. Hình của nhóm.],
) <tradeoff-acoustic>

@tradeoff-wer cho thấy WER nhỏ nhất nằm bên trong đoạn $[0, 1]$: ở tập này, trộn có WER thấp hơn cả hai đầu
mút. @tradeoff-acoustic cho thấy hai thành phần đổi chiều khi tăng $w$: artifact giảm còn nhiễu gốc quay
lại. Ở 0 dB, chỉ tăng cường để lại artifact ở mức −13,50 dB và nhiễu dư ở −21,82 dB so với thành phần đích;
khi $w = "0,5"$, artifact còn −19,56 dB còn nhiễu dư tăng lên −5,41 dB. Bộ tăng cường vì vậy bỏ được 16 đến 22
dB nhiễu nhưng để lại artifact mạnh hơn nhiễu dư 6 đến 8 dB.

Vị trí của $w$ cho WER thấp nhất khác nhau giữa các bộ nhận dạng: khoảng 0,25–0,5 với hai mô hình Whisper
và khoảng 0,1 với wav2vec2. Những bộ nhận dạng này khác nhau về kích thước, dữ liệu huấn luyện và kiến
trúc, và phép so sánh không tách được từng yếu tố; vì vậy đây chỉ là mô tả, không phải giải thích về độ bền
vốn có của từng mô hình. Điều rút ra cho thực hành là trọng số cần được hiệu chỉnh cho từng cặp bộ tăng
cường–bộ nhận dạng.

== Chẩn đoán cơ chế: tác động của nhiễu dư và artifact <sec-dsa-results>

Trên 428 lượt SRB 0 dB không bão hòa (40 người nói, gồm dev và test), Whisper-large-v3 có WER
1,98% với riêng thành phần đích, 2,25% khi thêm nhiễu dư và 6,01% khi thêm artifact ở mức gốc.
Ở cùng mức năng lượng cao của $A$, hiệu WER giữa đích + artifact và đích + nhiễu dư là
*+3,64 pp [2,79; 4,54]*. Ở mức thấp của $N$, hiệu là *+0,13 pp [−0,04; +0,34]*.
Trong thiết lập này, artifact gây hại rõ hơn ở mức cao. Ở mức thấp, phép so sánh chưa phát hiện
khác biệt.

Tương tác trên thang WER là +3,34 pp [2,31; 4,39] trên 428 lượt, và +3,08 pp [2,10; 4,08] trên
toàn bộ 480 lượt. Hiệu này đo phần chênh khi thêm cả hai thành phần so với tổng hai hiệu
khi thêm riêng từng thành phần; giải mã và phép tính lỗi đều có thể tạo ra tính không cộng được.
Bảng theo backend và điều kiện nằm ở @dsa-table; hình theo loại nhiễu nằm ở @dsa-exact.

== Ablation 2: confidence thích nghi theo câu so với hằng số <sec-ablation2>

Câu hỏi trung tâm là điều chỉnh trọng số theo từng câu có thêm giá trị so với một trọng số chung được hiệu
chỉnh tốt hay không. Nhóm so sánh Conf-OA với hai đối chứng: OA cố định chọn theo WER trên dev, và một _hằng số bằng trung bình số học
các trọng số Conf-OA trên dev_, dùng chung cho mọi câu. Phép so sánh với hằng số dev được thêm sau khi thấy
chênh lệch nhỏ ở VIVOS; đây là chẩn đoán hậu nghiệm.

#figure(
  table(
    columns: (1.55fr, 0.85fr, 1.05fr, 0.85fr, 1.55fr, 1.55fr),
    align: (left, right, right, right, right, right),
    table.header([Dữ liệu và bộ nhận dạng], [OA cố định], [Hằng số dev (giá trị $w$)], [Conf-OA], [Conf-OA $-$ cố định], [Conf-OA $-$ hằng số]),
    [Whisper-large-v3, SRB 0 dB], [6,88], [6,86 (0,4995)], [6,75], [−0,13 [−0,38; +0,12]], [−0,11 [−0,37; +0,13]],
    [wav2vec2, SRB 0 dB], [14,17], [17,69 (0,2641)], [15,28], [+1,11 [+0,49; +1,76]], [−2,41 [−3,42; −1,42]],
    [Whisper-large-v3, VIVOS test], [14,27], [13,85 (0,4875)], [13,80], [−0,47 [−0,88; −0,05]], [−0,05 [−0,43; +0,30]],
  ),
  caption: [Chẩn đoán hậu nghiệm. WER (%) ở SRB 0 dB (chạy lại, 324 lượt) và tỷ lệ lỗi token (%) ở VIVOS test
    (168 lượt); KTC 95% trong ngoặc vuông. Hằng số dev của SRB là trung bình trên dev tiếng Anh; của VIVOS là
    trung bình trên dev tiếng Việt. OA cố định ở VIVOS là 0,5, lấy từ tiếng Anh, không tinh chỉnh.],
) <ablation-constant>

#figure(
  image("figures/fixed-vs-conf.png", width: 88%),
  caption: [Hiệu WER Conf-OA trừ OA cố định trên tập test chính thức, theo điều kiện; giá trị âm nghĩa là
    Conf-OA có WER thấp hơn. Mỗi nhóm nhiễu gồm 2.336 từ tham chiếu. Kết quả chính thức của nhóm.],
) <fixed-vs-conf>

So sánh với hằng số dev cho kết quả khác nhau theo bộ nhận dạng.

- Với Whisper-large-v3, ba phương án cho WER gần nhau. Tính theo từng lượt, Conf-OA có ít lỗi hơn OA cố định
  ở 13 ca, nhiều lỗi hơn ở 7 ca và bằng nhau ở 304 trên 324 ca. Ở VIVOS, Conf-OA ít lỗi hơn ở 10 ca, nhiều
  lỗi hơn ở 1 ca và bằng nhau ở 157 trên 168 ca; trong 9 token chênh lệch so với OA cố định, hằng số dev
  thu hồi 8. Mức thấp hơn hằng số dev của Conf-OA (−0,11 và −0,05 điểm) có khoảng tin cậy chứa 0.
- Với wav2vec2, Conf-OA thấp hơn hằng số dev 2,41 điểm [−3,42; −1,42] nhưng cao hơn OA cố định chọn theo
  WER trên dev 1,11 điểm [0,49; 1,76]. Trong replay này, thay đổi trọng số theo câu có ích so với hằng số trung bình. OA cố định lưới mịn vẫn có WER thấp hơn.
- Trên dữ liệu chính thức (@fixed-vs-conf), mọi khoảng tin cậy của hiệu Conf-OA trừ OA cố định đều chứa 0 ở
  hai mô hình Whisper. Ở wav2vec2, ba khoảng không chứa 0 và đều có Conf-OA cao hơn: MS-SNSD 0 dB (+1,28
  điểm [0,37; 2,40]), WHAM! 10 dB (+0,43 điểm [0,09; 0,78]) và WHAM! 0 dB (+1,54 điểm [0,53; 2,54]).

Hằng số chung kiểm tra hiệu quả của việc đổi trọng số theo câu so với một mức trộn nền. Phép so sánh
này chưa tách được thông tin về loại nhiễu khỏi thông tin giữa các câu trong cùng điều kiện.

== Ablation 3: trộn tín hiệu so với chọn một đầu ra

#figure(
  image("figures/headroom.png", width: 100%),
  caption: [WER (%) của các phương án ở SRB 0 dB trên cùng 108 câu test (chạy lại). Thanh xám gạch là các
    oracle dùng bản chép tham chiếu, không khả dụng khi suy luận.],
) <headroom>

Chuyển cứng theo confidence có WER cao hơn OA cố định ở cả hai bộ nhận dạng trên lần chạy lại 0 dB:
+1,44 điểm [0,80; 2,18] với Whisper-large-v3 và +2,44 điểm [1,52; 3,36] với wav2vec2. Trên dữ liệu chính
thức, hiệu chuyển cứng trừ OA cố định là +0,34 điểm [−0,39; +0,88] (Whisper-large-v3), +1,21 điểm [0,54;
1,95] (Whisper-small) và +1,23 điểm [0,77; 1,72] (wav2vec2). Ở nhóm mà confidence xếp sai (@rank-strata),
trộn mềm ít bị ảnh hưởng hơn chuyển cứng trong các lần chạy này, nhưng điều đó không bảo đảm trộn mềm luôn an toàn.

@headroom cho thấy dư địa của việc chọn trọng số, và mọi hàng oracle cần bản chép tham chiếu. Biết trước
đầu mút nào ít lỗi hơn cho WER 5,62% (Whisper-large-v3) và 16,10% (wav2vec2); đây là cận cho việc _chọn
một đầu mút_, không phải cận cho việc trộn. Nếu chọn được $w$ tốt nhất cho từng câu trong các ứng viên đã
giải mã, WER còn 4,07% và 11,13%, thấp hơn OA cố định 2,81 điểm [−4,86; −1,32] và 3,04 điểm [−3,67; −2,48];
đây chỉ là tối thiểu trên lưới đã thử. Với WER thật của hai đầu vào, công thức tỉ số nghịch đảo (WER-OA) đạt
5,74% và 16,14%; ở wav2vec2, WER-OA cao hơn OA cố định.

Với wav2vec2, WER của oracle chọn đầu mút (16,10%) cao hơn OA cố định (14,17%) 1,93 điểm [0,98; 2,86].
Trên dữ liệu này, một trọng số nằm giữa cho WER thấp hơn cả hai đầu mút, nên chọn một trong hai tín hiệu
khác với tìm một bản trộn tốt, và không phải là đối chứng phù hợp cho việc trộn.

== Ablation phụ: đổi trọng số theo khung

Li và cộng sự báo cáo OA theo khung cho WER cao hơn OA theo câu @conf. Nhóm lặp lại với wav2vec2 trên
324 lượt test 0 dB: OA theo khung đạt 16,95%, cao hơn Conf-OA theo câu (15,27%) 1,68 điểm [0,70; 2,83] và
cao hơn OA cố định (14,17%). OA theo khung giữ nhiều tín hiệu gốc hơn (trung vị trọng số trung bình
trong câu 0,337 so với 0,228). Khi thay biến thiên theo khung bằng một hằng số đúng bằng trung bình
của câu đó, WER là 17,74% và hiệu OA theo khung trừ hằng số là −0,78 điểm [−1,82; +0,23], khoảng chứa
0. Sau khi giữ cùng trung bình từng câu, tác động của biến thiên theo khung còn chưa rõ.
Đây là replay riêng với đối chứng dev $w = "0,34652"$ (WER 20,63%). Phép chạy lại ở
@ablation-constant dùng confidence theo câu để tính hằng số dev (0,2641, WER 17,69%).
Chi tiết ở @tab-frame.
