= Kết quả và nghiên cứu loại bỏ

Mục này trình bày năm phép đối chứng ở @ablation-map. Kết quả chính thức lấy trên 108 câu test của 27
người nói giữ riêng; các phép cần oracle hoặc bổ sung lấy từ lần chạy lại 0 dB và được ghi nhãn.

== Tăng cường thay đổi WER theo loại nhiễu và bộ nhận dạng

@se-effect ở mục @sec-problem đã cho thấy tăng cường không đồng nhất có lợi. Với Whisper-large-v3, tăng cường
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
  caption: [WER (%) trên tập test, gộp bảy điều kiện; trong ngoặc vuông là KTC 95%. $w$ là trọng số của tín
    hiệu nhiễu, chọn trên dev. Kết quả chính thức của nhóm với MossFormerGAN_SE_16K.],
) <ablation-main>

#figure(
  image("figures/fusion-0db.png", width: 100%),
  caption: [WER trên tập test ở ba điều kiện 0 dB cho bốn phương án. Thanh tắt là KTC 95% của bootstrap theo
    người nói; số ghi trên nhóm nhiễu trắng là WER của Whisper-large-v3. Kết quả chính thức của nhóm.],
) <fusion-0db>

@ablation-main và @fusion-0db cho thấy ba điều.

- _Trộn tín hiệu có lợi cho cả ba bộ nhận dạng._ Với Whisper-large-v3, OA cố định giảm WER so với tín hiệu
  nhiễu 0,82 điểm [−1,37; −0,19] và so với chỉ tăng cường 1,51 điểm [−2,38; −0,60]. Với wav2vec2, OA
  cố định giảm 18,55 điểm [−20,29; −16,69] so với tín hiệu nhiễu và 1,11 điểm [−1,58; −0,67] so với chỉ
  tăng cường. Với Whisper-small, Conf-OA giảm 2,47 điểm [−3,35; −1,77] so với tín hiệu nhiễu.
- _Conf-OA không hơn OA cố định một cách phân biệt được với hai mô hình Whisper._ Chênh lệch là −0,04
  điểm [−0,16; +0,07] với large-v3 và −0,01 điểm [−0,39; +0,33] với small.
- _Với wav2vec2, kết luận phụ thuộc vào lưới trọng số của đối chứng._ Lưới đặt trước gồm $w in {0; 0,25;
  0,5; 0,75; 1}$ chọn $w = 0$ (chỉ tăng cường, 9,04%); khi đó Conf-OA (8,51%) tốt hơn 0,53 điểm [0,04;
  1,05]. Lưới mở rộng sau khi xem kết quả, bổ sung $w in {0,05; 0,1; 0,15; 0,2; 0,3; 0,4}$, chọn $w = 0,1$
  (7,93%); khi đó Conf-OA thấp hơn 0,58 điểm [0,29; 0,85]. Phép so sánh hợp lệ vì $w$ vẫn chọn trên dev,
  nhưng là mở rộng hậu nghiệm.

Các kết luận chính lặp lại với bộ tăng cường thứ hai (FRCRN_SE_16K, ba điều kiện 0 dB): Whisper-large-v3
có 7,48% với Conf-OA và 7,55% với OA cố định (−0,07 điểm [−0,21; +0,04]); wav2vec2 có 16,64% và 16,22%
(+0,41 điểm [−0,20; +1,01]). Chỉ tăng cường vẫn có hại với Whisper (gộp 0 dB: +2,07 điểm [0,47; 3,51]).

== Vì sao trộn có lợi: đánh đổi giữa nhiễu dư và artifact

#figure(
  image("figures/tradeoff-wer.png", width: 100%),
  caption: [WER theo trọng số $w$ trên cùng 108 câu test ở ba điều kiện 0 dB (gộp 324 lượt). Đường xanh là
    OA với $w$ cố định, thanh tắt là KTC 95%; điểm tím là Conf-OA đặt tại trung vị trọng số $S'$ của nó.
    Chạy lại trên dữ liệu đã từng xem kết quả.],
) <tradeoff-wer>

#figure(
  image("figures/tradeoff-acoustic.png", width: 92%),
  caption: [Năng lượng nhiễu dư và artifact so với thành phần đích khi tăng trọng số $w$ (trung vị, phép chiếu
    hữu hạn đã hiệu chỉnh; 428 mẫu 0 dB và 470 mẫu 10 dB không bão hòa). Nét đứt là phép chiếu cũ. Hình của nhóm.],
) <tradeoff-acoustic>

@tradeoff-wer cho thấy WER có điểm tối ưu nằm bên trong đoạn $[0, 1]$: trộn tốt hơn cả hai đầu mút.
@tradeoff-acoustic giải thích vì sao: tăng $w$ làm giảm biên độ artifact và đưa nhiễu gốc trở lại. Ở 0 dB,
chỉ tăng cường để lại artifact ở mức −13,50 dB và nhiễu dư ở −21,82 dB so với thành phần đích; khi
$w = 0,5$, artifact giảm còn −19,56 dB còn nhiễu dư tăng lên −5,41 dB. Nói cách khác, bộ tăng cường bỏ
được 16 đến 22 dB nhiễu nhưng để lại artifact mạnh hơn nhiễu dư 6 đến 8 dB.

Vị trí tối ưu khác nhau giữa các bộ nhận dạng: khoảng 0,25–0,5 với hai mô hình Whisper và khoảng 0,1 với
wav2vec2. wav2vec2 chịu được ít nhiễu hơn nên cần giữ nhiều tín hiệu tăng cường hơn, bất chấp artifact.
Cùng một tín hiệu trộn vì vậy tốt với bộ nhận dạng này nhưng chưa tốt với bộ nhận dạng khác; trọng số
cần được hiệu chỉnh cho từng cặp bộ tăng cường–bộ nhận dạng.

== Ablation 2: confidence thích nghi theo câu so với hằng số

Conf-OA khác OA cố định ở hai điểm: trọng số thay đổi theo câu và mang thông tin về điều kiện nhiễu.
Để tách hai điểm này, nhóm so sánh thêm với một _hằng số bằng trung bình số học các trọng số Conf-OA
trên dev_, không phụ thuộc câu nào. Phép đối chứng này được thêm sau khi thấy chênh lệch nhỏ ở VIVOS
và là chẩn đoán hậu nghiệm.

#figure(
  table(
    columns: (1.85fr, 1fr, 1.35fr, 0.9fr, 1.25fr, 1.25fr),
    align: (left, right, right, right, right, right),
    table.header([Dữ liệu], [OA cố định], [Hằng số dev], [Conf-OA], [Conf-OA $-$ cố định], [Conf-OA $-$ hằng số]),
    [Whisper-large-v3, SRB 0 dB], [6,88], [6,86 (0,4995)], [6,75], [−0,13 [−0,38; +0,12]], [−0,11 [−0,37; +0,13]],
    [wav2vec2, SRB 0 dB], [14,17], [17,69 (0,2641)], [15,28], [+1,11 [+0,49; +1,76]], [−2,41 [−3,42; −1,42]],
    [Whisper-large-v3, VIVOS test], [14,27], [13,85 (0,4875)], [13,80], [−0,47 [−0,88; −0,05]], [−0,05 [−0,43; +0,30]],
  ),
  caption: [WER (%) ở SRB 0 dB (chạy lại) và tỷ lệ lỗi token (%) ở VIVOS test; KTC 95% trong ngoặc vuông. Cột
    "Hằng số dev" dùng một trọng số cho mọi câu.],
) <ablation-constant>

#figure(
  image("figures/fixed-vs-conf.png", width: 88%),
  caption: [Chênh lệch WER giữa Conf-OA và OA cố định trên tập test chính thức, theo điều kiện; âm có lợi cho
    Conf-OA. Mỗi nhóm nhiễu gồm 2.336 từ tham chiếu. Kết quả chính thức của nhóm.],
) <fixed-vs-conf>

Ba quan sát từ @ablation-constant và @fixed-vs-conf:

- Với Whisper-large-v3, cả ba phương án cho WER gần như nhau. Tính theo từng lượt, Conf-OA tốt hơn OA cố
  định ở 13 ca, thấp hơn ở 7 ca và bằng nhau ở 304 trên 324 ca. Ở VIVOS, Conf-OA tốt hơn 10 ca, thấp hơn
  1 ca và bằng nhau 157 trên 168 ca; 9 token khác biệt gộp với OA cố định được hằng số dev thu hồi lại 8.
- Với wav2vec2, Conf-OA tốt hơn hằng số dev 2,41 điểm [−3,42; −1,42] nhưng thấp hơn OA cố định 1,11 điểm
  [0,49; 1,76]. Confidence có mang thông tin về điều kiện, song thông tin đó đã có trong một hằng số
  được hiệu chỉnh tốt.
- Trên dữ liệu chính thức (@fixed-vs-conf), mọi khoảng tin cậy của chênh lệch Conf-OA trừ OA cố định
  đều chứa 0 ở hai mô hình Whisper. Ở wav2vec2, ba khoảng không chứa 0 và đều nghiêng bất lợi cho
  Conf-OA: MS-SNSD 0 dB (+1,28 điểm [0,37; 2,40]), WHAM! 10 dB (+0,43 điểm [0,09; 0,78]) và WHAM!
  0 dB (+1,54 điểm [0,53; 2,54]).

Vì vậy, giá trị của việc dùng confidence thích nghi theo câu là nhỏ: ở Whisper không phân biệt được với
một hằng số; ở wav2vec2 có phần bù đắp cho việc hằng số được chọn chưa tốt chứ không vượt qua hằng số tối ưu.

== Ablation 3: trộn tín hiệu so với chọn một đầu ra

#figure(
  image("figures/headroom.png", width: 100%),
  caption: [WER (%) của các phương án ở SRB 0 dB trên cùng 108 câu test (chạy lại). Thanh xám gạch là các
    oracle dùng bản chép tham chiếu, không khả dụng khi suy luận.],
) <headroom>

Chuyển cứng theo confidence thấp hơn OA cố định ở mọi bộ nhận dạng: +1,44 điểm [0,80; 2,18] với
Whisper-large-v3 và +2,44 điểm [1,52; 3,36] với wav2vec2 ở 0 dB; trên dữ liệu chính thức là +0,34 điểm
[−0,39; +0,88], +1,21 điểm [0,54; 1,95] và +1,23 điểm [0,77; 1,72]. Trộn mềm an toàn hơn chọn một đầu
vì khi confidence xếp sai, bản trộn vẫn giữ một phần tín hiệu tốt.

@headroom cho thấy dư địa của việc chọn trọng số. Nếu biết trước đầu mút nào ít lỗi hơn, WER giảm xuống
5,62% (Whisper-large-v3) và 16,10% (wav2vec2). Nếu chọn được $w$ tốt nhất cho từng câu trên lưới đã giải
mã, WER còn 4,07% và 11,13%, thấp hơn OA cố định 2,81 điểm [−4,86; −1,32] và 3,04 điểm [−3,67; −2,48].
Cùng WER thật hai đầu vào (WER-OA), công thức tỉ số nghịch đảo chỉ đạt 5,74% và 16,14%: với wav2vec2,
WER-OA còn cao hơn OA cố định. Các con số này cho thấy tiềm năng của việc chọn trọng số, không phải
phương pháp khả dụng khi suy luận.

Một quan sát thêm: với wav2vec2, ngay cả chọn đúng đầu mút (16,10%) cũng thấp hơn OA cố định (14,17%)
là 1,93 điểm [0,98; 2,86]. Với bộ nhận dạng ít bền, trộn làm giảm artifact xuống mức mà không đầu mút
nào đạt được; lớp phương án "chọn một trong hai tín hiệu" vì vậy không phải đối chứng phù hợp.

== Chẩn đoán cơ chế: tác động của nhiễu dư và artifact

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
  caption: [DSA với phép chiếu hữu hạn đã hiệu chỉnh: WER % ở SRB (không bão hòa, gồm dev và test) và tỷ lệ lỗi
    token % ở VIVOS (104 câu). $t$ là thành phần đích, $N$ là nhiễu dư, $A$ là artifact. Hai cột cuối cân bằng
    năng lượng của thành phần được thêm vào. Chẩn đoán phụ thuộc tham chiếu.],
) <dsa-table>

@dsa-table tổng hợp phép chẩn đoán ở cả ba bộ dữ liệu. Ở cả bốn hàng, riêng thành phần đích cho lỗi gần
mức âm sạch; thêm artifact gây tăng lỗi lớn hơn thêm nhiễu dư. Với wav2vec2 ở SRB, chênh lệch artifact
trừ nhiễu ở mức năng lượng cao là +6,68 điểm [5,21; 8,24]. Trên VIVOS, thêm nhiễu dư làm tăng 0,90 điểm
[0,37; 1,44], thêm artifact làm tăng 6,99 điểm [4,82; 9,43]; ở mức năng lượng cao, chênh lệch là +8,78
điểm [5,70; 12,12] với nhiễu trắng và +1,19 điểm [−0,59; 3,05] với nhiễu điểm RIRS; ở mức năng lượng thấp,
thứ tự đảo nhẹ (−0,60 điểm [−1,19; −0,04]). Tác động vì vậy phụ thuộc loại nhiễu và mức năng lượng.

== Ablation phụ: đổi trọng số theo khung

Li và cộng sự báo cáo OA theo khung cho WER cao hơn OA theo câu @conf. Nhóm lặp lại với wav2vec2 trên
324 lượt test 0 dB: OA theo khung đạt 16,95%, so với 15,27% của Conf-OA theo câu (+1,68 điểm [0,70;
2,83]) và 14,17% của OA cố định. Tuy nhiên OA theo khung giữ nhiều tín hiệu gốc hơn (trung vị trọng số
trung bình trong câu 0,337 so với 0,228). Khi thay biến thiên theo khung bằng một hằng số đúng bằng
trung bình trong câu đó, WER là 17,74% và chênh lệch với OA theo khung (−0,78 điểm [−1,82; +0,23]) chưa
phân biệt được với 0. Ở thiết lập này, phần tăng lỗi chủ yếu đến từ mức trộn trung bình chứ chưa rõ từ
việc đổi trọng số theo thời gian. Chi tiết ở Phụ lục C.
