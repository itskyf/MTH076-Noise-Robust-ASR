= Thực nghiệm và demo <sec-exp>

== Thực nghiệm được thiết lập như thế nào?

#figure(
  table(
    columns: (1.1fr, 3.9fr),
    table.header([Thành phần], [Nội dung]),
    [Dữ liệu chính], [Speech Robust Bench (SRB) @speechbench, nguồn LibriSpeech test-clean: 160 câu của 40 người nói, mỗi câu ở 7 điều kiện:
      sạch; nhiễu trắng, nhiễu môi trường MS-SNSD và WHAM! ở 10 dB và 0 dB. Chia theo người nói: dev 13 người (52 câu), test 27 người (108 câu).],
    [Chuyển điều kiện], [VIVOS test @vivos: 84 câu của 14 người nói (dev riêng 20 câu, 5 người), pha nhiễu trắng hoặc nhiễu điểm RIRS @rirs ở 0 dB
      (cộng trực tiếp, không tạo vang). CHiME-6 @chime6: 75 lượt nói đơn đã cắt từ hai phiên thu thực.],
    [Bộ tăng cường], [MossFormerGAN_SE_16K @mossformergan @clearer; FRCRN_SE_16K @frcrn để lặp lại ở ba điều kiện 0 dB.],
    [Bộ nhận dạng], [Whisper-large-v3, Whisper-small @whisper và wav2vec2-large-960h @wav2vec2 (CTC); giải mã greedy, dùng nguyên bản.],
  ),
  caption: [Thành phần thí nghiệm. Không mô hình nào được huấn luyện thêm.],
) <design-data>

Mọi tham số ($w$ của OA cố định, trọng số trung bình $overline(w)$) được chọn trên dev rồi áp dụng một lần lên test. Với Whisper, lưới $w$ là
{0; 0,25; 0,5; 0,75; 1}. Với wav2vec2, lưới này cho $w = 0$ trên dev; sau khi xem kết quả, nhóm bổ sung lưới mịn
(0,05 đến 0,4) và chọn lại được $w = "0,1"$, vẫn trên dev. Vì việc mở rộng lưới là quyết định hậu nghiệm, báo cáo giữ cả hai
kết quả. Ở VIVOS và CHiME-6, nhóm giữ nguyên $w = "0,5"$ chọn trên dev tiếng Anh cho Whisper-large-v3.

WER gộp bằng tổng số lỗi thay thế, xóa và chèn chia cho tổng số từ tham chiếu (2.336 từ mỗi điều kiện test). Các điều kiện
lặp lại cùng câu và cùng người nói, nên khoảng tin cậy (KTC) 95% của hiệu ghép cặp được tính bằng bootstrap theo cụm người nói
(10.000 lần). KTC chứa 0 nghĩa là phép đo chưa phát hiện khác biệt, không có nghĩa hai phương án tương đương. Ở VIVOS,
"WER" là tỷ lệ lỗi token tách theo khoảng trắng (gần với đơn vị tiếng, không phải từ ngữ nghĩa), kèm CER.

Các đối chứng phụ (OA với $overline(w)$, WER-OA, oracle, phân tầng theo confidence) được đo trong một thí nghiệm bổ sung trên ba điều kiện
0 dB của cùng 108 câu test, gọi là _thí nghiệm bổ sung 0 dB_. Số liệu của thí nghiệm này lệch nhẹ so với kết quả chính thức bảy điều kiện,
nên hai phạm vi được ghi riêng, không gộp chung.

== Tăng cường tiếng nói có làm nhận dạng chính xác hơn không?

#figure(
  image("figures/se-effect.png", width: 100%),
  caption: [WER của tín hiệu nhiễu và tín hiệu sau tăng cường (MossFormerGAN) trên 108 câu test, theo loại nhiễu và SNR.
    Thanh sai số là KTC 95% theo người nói. Hai bảng con có thang tung khác nhau.],
) <se-effect>

Với Whisper-large-v3, tăng cường làm WER tăng 7,32 điểm phần trăm (pp) [5,11; 9,77] ở nhiễu trắng 0 dB nhưng giảm 1,84 pp
[−3,14; −0,55] ở WHAM! 0 dB (@se-effect). wav2vec2, vốn kém bền với nhiễu, được lợi ở cả sáu điều kiện nhiễu: WER gộp
giảm từ 26,49% xuống 9,04%. Tăng cường không luôn có lợi cũng không luôn có hại; tác động phụ thuộc cặp loại
nhiễu–bộ nhận dạng.

== Kết hợp tín hiệu gốc và tín hiệu đã tăng cường có tốt hơn dùng riêng từng tín hiệu không? <sec-oa-effect>

#figure(
  table(
    columns: (1.65fr, 0.8fr, 0.9fr, 1.05fr, 0.8fr, 1.6fr),
    align: (left, right, right, right, right, right),
    table.header([Bộ nhận dạng], [Gốc], [Chỉ tăng cường], [OA cố định ($w$)], [Conf-OA], [Conf-OA − cố định]),
    [Whisper-large-v3], [5,10], [5,79], [4,28 (0,5)], [4,24], [−0,04 [−0,16; +0,07]],
    [Whisper-small], [9,64], [9,42], [7,18 (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
    [wav2vec2, lưới thô], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
    [wav2vec2, lưới mịn], [26,49], [9,04], [7,93 (0,1)], [8,51], [+0,58 [+0,29; +0,85]],
  ),
  caption: [WER (%) trên test SRB, gộp 7 điều kiện (kể cả sạch); cột cuối là hiệu ghép cặp (pp) và KTC 95%. $w$ chọn trên dev.
    Lưới thô đặt trước; lưới mịn bổ sung hậu nghiệm. Kết quả chính thức.],
) <ablation-main>

Nhìn chung là có (@ablation-main): với cả ba bộ nhận dạng, OA cố định có WER thấp hơn cả tín hiệu gốc lẫn tín hiệu đã tăng cường, trừ wav2vec2 trên lưới thô (nơi
$w = 0$ trùng với chỉ tăng cường). Đường WER theo $w$ ở @tradeoff-wer cho thấy cực tiểu nằm bên trong đoạn $[0, 1]$, khoảng
0,25–0,5 với Whisper và 0,1 với wav2vec2. Vị trí này khác nhau giữa các bộ nhận dạng, nên cần hiệu chỉnh trọng số riêng cho từng
cặp bộ tăng cường–bộ nhận dạng.

#figure(
  image("figures/tradeoff-wer.png", width: 92%),
  caption: [WER theo trọng số $w$ trên 108 câu test ở ba điều kiện 0 dB (324 lượt, thí nghiệm bổ sung 0 dB). Đường xanh: OA cố định,
    thanh sai số là KTC 95%; điểm tím: Conf-OA, đặt tại trung vị trọng số của nó.],
) <tradeoff-wer>

== Đổi trọng số theo câu bằng confidence có thêm lợi ích không? <sec-conf-role>

Chưa thấy lợi ích tăng thêm nhất quán. Với hai mô hình Whisper, KTC của hiệu Conf-OA trừ OA cố định đều chứa 0 (@ablation-main). Với
wav2vec2, dấu của hiệu phụ thuộc đối chứng: Conf-OA tốt hơn OA cố định của lưới thô 0,53 pp, nhưng kém OA cố định của lưới mịn
0,58 pp. Phép lặp với FRCRN, có lưới mịn xác định trước nhưng chỉ ở ba điều kiện 0 dB, cho hiệu +0,41 pp [−0,20; +1,01] với
wav2vec2 và −0,07 pp [−0,21; +0,04] với Whisper-large-v3.

Chênh lệch giữa Conf-OA và OA cố định có thể đến từ việc đổi trọng số theo câu, hoặc chỉ từ một trọng số trung bình phù hợp. Để tách hai khả năng này, nhóm dùng đối chứng OA với trọng số trung bình $overline(w)$ (@ablation-constant). Đối chứng này được thêm
sau khi thấy chênh lệch nhỏ ở VIVOS, nên là chẩn đoán hậu nghiệm. Với Whisper-large-v3, ba phương án gần nhau ở cả SRB lẫn VIVOS;
trên VIVOS, OA với $overline(w)$ thu hồi 8 trong 9 token chênh lệch giữa OA cố định và Conf-OA. Với wav2vec2, Conf-OA tốt hơn OA với
$overline(w)$ 2,41 pp, tức việc đổi trọng số theo câu có ích so với một mức trung bình, nhưng vẫn kém OA cố định lưới mịn 1,11 pp. Kết quả
không cho phép nói confidence vô ích, cũng không cho thấy nó vượt được một trọng số cố định đã hiệu chỉnh tốt.

#figure(
  table(
    columns: (1.55fr, 0.8fr, 1.05fr, 0.75fr, 1.45fr, 1.45fr),
    align: (left, right, right, right, right, right),
    table.header([Dữ liệu, bộ nhận dạng], [OA cố định], [OA với $overline(w)$], [Conf-OA], [Conf − cố định], [Conf − OA với $overline(w)$]),
    [SRB 0 dB, Whisper-large-v3], [6,88], [6,86 (0,4995)], [6,75], [−0,13 [−0,38; +0,12]], [−0,11 [−0,37; +0,13]],
    [SRB 0 dB, wav2vec2], [14,17], [17,69 (0,2641)], [15,28], [+1,11 [+0,49; +1,76]], [−2,41 [−3,42; −1,42]],
    [VIVOS test, Whisper-large-v3], [14,27], [13,85 (0,4875)], [13,80], [−0,47 [−0,88; −0,05]], [−0,05 [−0,43; +0,30]],
  ),
  caption: [Chẩn đoán hậu nghiệm. WER (%) ở thí nghiệm bổ sung SRB 0 dB (324 lượt) và tỷ lệ lỗi token (%) ở VIVOS test (168 lượt).
    $overline(w)$ là trung bình trọng số Conf-OA trên dev của từng ngôn ngữ (giá trị trong ngoặc). OA cố định ở VIVOS dùng $w = "0,5"$ từ tiếng Anh.],
) <ablation-constant>

== Kết hợp tuyến tính có hơn việc chọn hẳn một tín hiệu không? <sec-select>

#figure(
  image("figures/headroom.png", width: 88%),
  caption: [WER (%) của các phương án ở thí nghiệm bổ sung SRB 0 dB (108 câu test × 3 nhiễu). Thanh xám gạch là oracle dùng bản chép
    tham chiếu, không dùng được khi suy luận.],
) <headroom>

Chọn hẳn một tín hiệu theo confidence (Conf-Switch) kém OA cố định ở cả hai bộ nhận dạng: +1,44 pp [0,80; 2,18] với Whisper-large-v3 và +2,44 pp
[1,52; 3,36] với wav2vec2 (thí nghiệm bổ sung 0 dB); trên kết quả chính thức bảy điều kiện, hiệu là +0,34 pp [−0,39; +0,88],
+1,21 pp và +1,23 pp với Whisper-large-v3, Whisper-small và wav2vec2. Ngay cả khi biết trước đầu vào nào ít lỗi hơn (oracle),
WER của wav2vec2 vẫn là 16,10%, cao hơn OA cố định (14,17%) 1,93 pp [0,98; 2,86] (@headroom). Nói cách khác, tín hiệu kết hợp
có thể tốt hơn _cả hai_ tín hiệu ban đầu, nên chọn một đầu vào là bài toán khác với tìm trọng số tốt.

Dư địa của việc chọn trọng số theo câu thì còn lớn: nếu chọn
được trọng số tốt nhất cho từng câu trong các trọng số đã giải mã, WER còn 4,07% (Whisper-large-v3) và 11,13% (wav2vec2), thấp hơn
OA cố định 2,81 và 3,04 pp. Nhưng dùng WER thật của hai đầu vào thay cho confidence (WER-OA) cũng chỉ đạt 5,74% và 16,14%; với wav2vec2,
WER-OA còn kém OA cố định. Đổi trọng số theo khung thay vì theo câu cũng không giúp: với wav2vec2, OA theo khung kém Conf-OA theo
câu 1,68 pp [0,70; 2,83].

== Kết quả có còn đúng với tiếng Việt và bản thu thực không? <sec-transfer>

#figure(
  image("figures/vivos-transfer.png", width: 72%),
  caption: [Tỷ lệ lỗi token (%) trên 84 câu VIVOS test (14 người nói), Whisper-large-v3, hai loại nhiễu 0 dB.
    Thanh sai số là KTC 95% theo người nói.],
) <vivos-transfer>

Với tiếng Việt, kết hợp vẫn có lợi, còn lợi ích riêng của confidence thì không bền. Trên VIVOS (168 lượt, 1.920 token tham chiếu), tỷ lệ lỗi token là 16,30% với tín hiệu nhiễu, 18,07% sau tăng cường, 14,27%
với OA cố định và 13,80% với Conf-OA; âm sạch là 7,29%. Tăng cường lại đổi chiều theo loại nhiễu như ở tiếng Anh: hại với
nhiễu trắng (+5,63 pp [1,20; 9,79]) và có lợi với nhiễu điểm RIRS (−2,08 pp [−4,34; −0,11]). OA cố định với $w$ lấy từ tiếng
Anh giảm lỗi 2,03 pp [−3,77; −0,69] so với tín hiệu nhiễu. Conf-OA thấp hơn OA cố định 0,47 pp [−0,88; −0,05], tương ứng 9
token trên 1.920, nhưng chênh lệch này không bền: theo CER hiệu là −0,02 pp [−0,23; +0,27]; khi giải mã lại bằng bộ giải mã
gốc của OpenAI (FP16, có timestamp) hiệu là −0,05 pp [−0,34; +0,20]; và so với OA dùng $overline(w)$ của dev VIVOS thì gần như bằng không
(@ablation-constant). Thí nghiệm không cô lập được vai trò của ngôn ngữ, và nhiễu RIRS ở đây là nhiễu cộng, không phải vang.

Trên 75 lượt nói đơn của CHiME-6 (hai phiên, 946 từ), cả hai cách kết hợp, với $w = "0,5"$ lấy nguyên từ tiếng Anh, đều giảm WER so với
tín hiệu gốc ở cả sáu tổ hợp phiên–phòng; chỉ tăng cường làm WER ở bếp tăng từ 33,89% lên 50,67%. Thứ tự giữa OA cố định
và Conf-OA đổi theo phòng. Với hai phiên, kết quả chỉ mang tính mô tả và không áp dụng cho cuộc họp có lời chồng lấn.

Về chi phí, trên 24 lượt dev VIVOS với một GPU RTX PRO 5000, hệ số thời gian thực (RTF) của toàn pipeline là 0,130 với OA cố
định và 0,310 với Conf-OA; tổng thời gian của Conf-OA gấp 2,39 lần, do cần ba lần nhận dạng thay vì một.

== Demo cho thấy gì trên một câu cụ thể? <sec-demo>

Ứng dụng Gradio (thư mục `demo/`) phát lại các tín hiệu và bản chép đã lưu; khi đổi tình huống, ứng dụng không giải mã lại.
Tab A dùng cùng một câu VIVOS (14 token) với Whisper-large-v3 ở hai loại nhiễu 0 dB để cho thấy kết quả đổi chiều theo loại nhiễu. Với nhiễu trắng, số lỗi token của tín
hiệu nhiễu, chỉ tăng cường, OA cố định ($w = "0,5"$) và Conf-OA ($w = "0,449"$) là 5, 5, 3 và 3: hai tín hiệu kết hợp giữ được cụm mở đầu
«Chú bộ đội» mà cả tín hiệu nhiễu lẫn tín hiệu chỉ tăng cường đều chép sai. Với nhiễu điểm RIRS, số lỗi là 5, 3, 7 và 7 ($w = "0,465"$): chỉ tăng cường lại tốt
nhất, và hai cách kết hợp cho cùng bản chép. Hai ca được chọn để minh họa hai chiều ngược nhau; chúng không đại diện cho toàn tập
và không cho thấy Conf-OA hơn OA cố định. Các tab khác minh họa CleanMel, PixIT, SSA, RobustGER và định tuyến Mega-ASR.
