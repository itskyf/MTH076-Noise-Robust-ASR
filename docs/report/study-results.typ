= Kết quả và nghiên cứu loại bỏ

Mục này trình bày năm phép đối chứng ở @ablation-map. Kết quả chính thức lấy trên 108 câu test của 27
người nói giữ riêng; các phép cần oracle hoặc bổ sung lấy từ lần chạy lại 0 dB và được ghi nhãn. Hiệu
của hai phương án luôn có dấu: hiệu âm nghĩa là phương án đứng trước có WER thấp hơn, hiệu dương nghĩa
là WER cao hơn. Điểm (pp) là điểm phần trăm tuyệt đối của WER.

== Tăng cường thay đổi WER theo loại nhiễu và bộ nhận dạng

@se-effect ở @sec-problem đã cho thấy tăng cường không đồng nhất có lợi. Với Whisper-large-v3, tăng cường
có hại rõ rệt ở nhiễu trắng (10 dB: +1,16 điểm [0,62; 1,79]; 0 dB: +7,32 điểm [5,11; 9,77]), có lợi ở
WHAM! 0 dB (−1,84 điểm [−3,14; −0,55]) và chưa phân biệt được ở MS-SNSD (0 dB: −3,04 điểm [−7,45;
+0,81]). Với wav2vec2, tăng cường có lợi ở cả sáu điều kiện nhiễu, với mức giảm lớn nhất ở nhiễu trắng
0 dB (−52,14 điểm [−56,26; −47,76]). Lỗi do nhiễu trắng gây ra cho Whisper chủ yếu là thay từ: số phép
thay thế tăng từ 239 lên 437 trên 160 câu ở 0 dB, trong khi số phép xóa và chèn tăng ít hơn (36 lên 53
và 30 lên 47). Cùng một bộ tăng cường, cùng một mức SNR, nhưng hệ quả với ASR phụ thuộc vào nhiễu và bộ
nhận dạng. Đây là đánh giá độ bền, chưa phải ablation.

== Ablation 1: giá trị của tăng cường và của trộn tín hiệu

#figure(
  table(
    columns: (1.35fr, 1fr, 1fr, 1.15fr, 1fr, 1.45fr),
    align: (left, right, right, right, right, right),
    table.header([Bộ nhận dạng], [Tín hiệu nhiễu], [Chỉ tăng cường], [OA cố định ($w$)], [Conf-OA], [Conf-OA $-$ OA cố định]),
    [Whisper-large-v3], [5,10 [3,5; 6,9]], [5,79 [4,5; 7,2]], [4,28 (0,50) [2,8; 6,1]], [4,24 [2,8; 6,0]], [−0,04 [−0,16; +0,07]],
    [Whisper-small], [9,64 [7,4; 12,3]], [9,42 [7,5; 11,7]], [7,18 (0,25) [5,3; 9,4]], [7,17 [5,3; 9,5]], [−0,01 [−0,39; +0,33]],
    [wav2vec2-large-960h], [26,49 [23,8; 29,1]], [9,04 [7,5; 10,7]], [7,93 (0,10) [6,3; 9,6]], [8,51 [6,9; 10,2]], [+0,58 [+0,29; +0,85]],
  ),
  caption: [WER (%) trên tập test, gộp 7 điều kiện (gồm điều kiện sạch); trong ngoặc vuông là KTC 95%. $w$ là
    trọng số của tín hiệu nhiễu, chọn trên dev (trong ngoặc tròn). Với wav2vec2, $w = "0,10"$ thuộc lưới mịn
    bổ sung sau khi xem kết quả. Kết quả chính thức của nhóm với MossFormerGAN_SE_16K.],
) <ablation-main>

#figure(
  image("figures/fusion-0db.png", width: 100%),
  caption: [WER trên tập test ở ba điều kiện 0 dB cho bốn phương án. Thanh tắt là KTC 95% của bootstrap theo
    người nói; số ghi trên nhóm nhiễu trắng là WER của Whisper-large-v3. Kết quả chính thức của nhóm.],
) <fusion-0db>

@ablation-main và @fusion-0db cho thấy ba điều.

- _OA cố định có WER thấp hơn cả tín hiệu nhiễu lẫn chỉ tăng cường ở cả ba bộ nhận dạng._ Với
  Whisper-large-v3, OA cố định thấp hơn tín hiệu nhiễu 0,82 điểm [−1,37; −0,19] và thấp hơn chỉ tăng
  cường 1,51 điểm [−2,38; −0,60]. Với wav2vec2, mức thấp hơn là 18,55 điểm [−20,29; −16,69] so với tín hiệu
  nhiễu và 1,11 điểm [−1,58; −0,67] so với chỉ tăng cường. Với Whisper-small, Conf-OA thấp hơn tín hiệu
  nhiễu 2,47 điểm [−3,35; −1,77].
- _Với hai mô hình Whisper, phân tích không phát hiện khác biệt giữa Conf-OA và OA cố định._ Hiệu Conf-OA
  trừ OA cố định là −0,04 điểm [−0,16; +0,07] với large-v3 và −0,01 điểm [−0,39; +0,33] với small.
  Khoảng của large-v3 hẹp: ở tập này, chênh lệch có lợi cho Conf-OA lớn hơn khoảng 0,16 điểm gần như bị
  loại trừ. Đây chưa phải kiểm định tương đương, vì không có biên tương đương được đặt trước.
- _Với wav2vec2, dấu của hiệu phụ thuộc vào lưới trọng số của đối chứng_ (@grid-caveat). Ở lưới thô đặt
  trước, $w$ chọn trên dev là 0 (chỉ tăng cường, 9,04%) và Conf-OA (8,51%) thấp hơn 0,53 điểm [−1,05;
  −0,04]. Lưới mịn được bổ sung sau khi xem kết quả đó, chọn $w = "0,1"$ (7,93%); khi đó Conf-OA cao hơn OA
  cố định 0,58 điểm [+0,29; +0,85]. Chọn $w$ trên dev tránh tối ưu trực tiếp trên test, nhưng việc mở rộng
  lưới vẫn là quyết định hậu nghiệm. Báo cáo không coi 0,1 là trọng số tối ưu hay phổ quát.

#figure(
  table(
    columns: (2.5fr, 0.8fr, 1fr, 1fr, 1.9fr),
    align: (left, right, right, right, right),
    table.header([Thiết lập (wav2vec2)], [$w$ trên dev], [OA cố định], [Conf-OA], [Conf-OA $-$ OA cố định]),
    [Lưới thô đặt trước, 7 điều kiện], [0], [9,04], [8,51], [−0,53 [−1,05; −0,04]],
    [Lưới mịn bổ sung sau khi xem kết quả (hậu nghiệm), 7 điều kiện], [0,10], [7,93], [8,51], [+0,58 [+0,29; +0,85]],
    [FRCRN, ba điều kiện 0 dB, lưới mịn xác định trước], [0,10], [16,22], [16,64], [+0,41 [−0,20; +1,01]],
  ),
  caption: [Kết luận của wav2vec2 theo lưới của đối chứng, WER (%) trên tập test. Hai hàng đầu cùng dữ liệu và
    cùng Conf-OA; hàng thứ ba là bộ tăng cường thứ hai, chỉ ba điều kiện 0 dB, đóng vai trò lặp lại có giới hạn.],
) <grid-caveat>

Với Whisper trên FRCRN (0 dB gộp), Conf-OA 7,48% và OA cố định 7,55%: hiệu −0,07 điểm [−0,21; +0,04]. Chỉ tăng
cường vẫn làm Whisper kém hơn tín hiệu nhiễu (gộp 0 dB: +2,07 điểm [0,47; 3,51]).

== Vì sao trộn có thể có lợi: đánh đổi giữa nhiễu dư và artifact

Hai hình dưới đây là trực giác, còn bằng chứng có kiểm soát là phép DSA cân bằng năng lượng ở @sec-dsa-results: DSA giữ thành phần đích cố định và chỉ thêm lại nhiễu dư hoặc artifact.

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

#figure(
  table(
    columns: (1.9fr, 0.8fr, 0.9fr, 0.75fr, 0.75fr, 0.75fr, 1fr, 1fr),
    align: (left, right, right, right, right, right, right, right),
    table.header([Dữ liệu], [Gốc], [Tăng cường], [Đích $t$], [$t + N$], [$t + A$], [$t + N$ ở mức $A$], [$t + A$ ở mức $N$]),
    [SRB, Whisper-large-v3 (428)], [9,18], [9,61], [1,98], [2,25], [6,01], [2,37], [2,38],
    [SRB, wav2vec2 (428)], [54,99], [16,55], [2,79], [5,13], [12,76], [6,07], [5,25],
    [VIVOS, Whisper-large-v3, nhiễu trắng], [21,31], [26,34], [8,70], [9,72], [19,78], [11,00], [9,46],
    [VIVOS, Whisper-large-v3, nhiễu điểm RIRS], [14,41], [12,87], [8,61], [9,38], [11,51], [10,32], [8,44],
  ),
  caption: [DSA với phép chiếu hữu hạn đã hiệu chỉnh: WER % ở SRB (0 dB, không bão hòa, gồm dev và test) và
    tỷ lệ lỗi token % ở VIVOS (104 câu). $t$ là thành phần đích, $N$ là nhiễu dư, $A$ là artifact. Hai cột cuối
    cân bằng năng lượng của thành phần được thêm vào. Chẩn đoán phụ thuộc tham chiếu.],
) <dsa-table>

@dsa-table tổng hợp phép chẩn đoán ở ba bộ dữ liệu. Ở cả bốn hàng, thành phần đích riêng cho lỗi thấp nhất
trong các biến thể có tín hiệu; thêm artifact làm lỗi tăng nhiều hơn thêm nhiễu dư ở năng lượng ban đầu của
chúng. Với wav2vec2 ở SRB, chênh lệch A trừ N ở mức năng lượng cao là +6,68 điểm [5,21; 8,24]. Trên VIVOS,
thêm nhiễu dư làm tăng 0,90 điểm [0,37; 1,44] và thêm artifact làm tăng 6,99 điểm [4,82; 9,43]; ở mức năng
lượng cao, chênh lệch A trừ N là +8,78 điểm [5,70; 12,12] với nhiễu trắng và +1,19 điểm [−0,59; 3,05] với
nhiễu điểm RIRS, còn ở mức năng lượng thấp là −0,60 điểm [−1,19; −0,04]. Chiều và độ lớn của hiệu vì vậy
phụ thuộc loại nhiễu và mức năng lượng; các so sánh giữa bộ nhận dạng không tách được vai trò của mô hình.

== Ablation 2: confidence thích nghi theo câu so với hằng số <sec-ablation2>

Câu hỏi trung tâm là điều chỉnh trọng số theo từng câu có thêm giá trị so với một trọng số chung được hiệu
chỉnh tốt hay không. Nhóm so sánh Conf-OA với hai đối chứng: OA cố định chọn theo WER trên dev, và một _hằng số bằng trung bình số học
các trọng số Conf-OA trên dev_, dùng chung cho mọi câu. Phép so sánh với hằng số dev được thêm sau khi thấy
chênh lệch nhỏ ở VIVOS; đây là chẩn đoán hậu nghiệm.

#figure(
  table(
    columns: (1.85fr, 1fr, 1.35fr, 0.9fr, 1.25fr, 1.25fr),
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

Từ @ablation-constant và @fixed-vs-conf:

- Với Whisper-large-v3, ba phương án cho WER gần nhau. Tính theo từng lượt, Conf-OA có ít lỗi hơn OA cố định
  ở 13 ca, nhiều lỗi hơn ở 7 ca và bằng nhau ở 304 trên 324 ca. Ở VIVOS, Conf-OA ít lỗi hơn ở 10 ca, nhiều
  lỗi hơn ở 1 ca và bằng nhau ở 157 trên 168 ca; trong 9 token chênh lệch so với OA cố định, hằng số dev
  thu hồi 8. Mức thấp hơn hằng số dev của Conf-OA (−0,11 và −0,05 điểm) có khoảng tin cậy chứa 0.
- Với wav2vec2, Conf-OA thấp hơn hằng số dev 2,41 điểm [−3,42; −1,42] nhưng cao hơn OA cố định chọn theo
  WER trên dev 1,11 điểm [0,49; 1,76]. Thích nghi theo câu vì vậy thêm giá trị so với hằng số trung bình
  của chính nó, nhưng chưa thắng baseline cố định được hiệu chỉnh.
- Trên dữ liệu chính thức (@fixed-vs-conf), mọi khoảng tin cậy của hiệu Conf-OA trừ OA cố định đều chứa 0 ở
  hai mô hình Whisper. Ở wav2vec2, ba khoảng không chứa 0 và đều có Conf-OA cao hơn: MS-SNSD 0 dB (+1,28
  điểm [0,37; 2,40]), WHAM! 10 dB (+0,43 điểm [0,09; 0,78]) và WHAM! 0 dB (+1,54 điểm [0,53; 2,54]).

Với Whisper, lợi ích tăng thêm của Conf-OA so với một hằng số tương tự không phân biệt được. Với wav2vec2,
thích nghi có giá trị so với hằng số dev nhưng không vượt OA cố định chọn trên lưới mịn. Một hằng số toàn
cục không tách được thông tin ở mức điều kiện nhiễu khỏi thông tin giữa các câu trong cùng một điều kiện,
nên các kết quả này không đủ để nói confidence vô ích hay mọi lợi ích chỉ là một độ lệch.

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
0. Bằng chứng này không xác lập rằng bản thân sự thay đổi trọng số giữa các khung gây hại; phần lớn
chênh lệch đi cùng mức trộn trung bình cao hơn. Chi tiết ở Phụ lục C.
