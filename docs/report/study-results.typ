#set par(spacing: 0.9em)

= Thực nghiệm và demo <sec-exp>

== Thiết lập và phương pháp đánh giá <sec-metrics>

Nhóm kiểm tra trước hết liệu tăng cường tiếng nói có giúp ASR trong các điều kiện nhiễu khác nhau. Sau đó, nhóm so sánh các
phương án dùng riêng từng tín hiệu, cộng có trọng số và chọn một trong hai tín hiệu. So sánh Conf-OA với OA cố định cho biết
việc đổi trọng số theo từng câu có thêm lợi ích so với một trọng số đã hiệu chỉnh hay không.

*Dữ liệu và mô hình.* Thí nghiệm chính dùng 160 câu tiếng Anh của 40 người nói từ LibriSpeech test-clean trong Speech Robust
Bench (SRB) @speechbench. Mỗi câu có bản sạch và sáu bản pha nhiễu (nhiễu trắng, MS-SNSD và WHAM!, mỗi loại ở SNR danh định
10 và 0 dB). Một số mẫu bị cắt biên độ khi lưu, chủ yếu ở MS-SNSD 0 dB, nên SNR thực có thể lệch tới 2 dB. Các phương án
được chấm trên cùng câu và điều kiện, giữ nguyên MossFormerGAN_SE_16K @mossformergan @clearer và từng bộ nhận dạng
(Whisper-large-v3, Whisper-small @whisper, wav2vec2-large-960h @wav2vec2). Tất cả dùng giải mã greedy như ở
@sec-method[mục] và giữ nguyên mô hình đã huấn luyện sẵn.

*Chọn trọng số và chấm test.* Nhóm chia theo người nói. Tập phát triển (dev) có 13 người, 52 câu. Với mỗi bộ nhận dạng,
nhóm chọn $w$ cho WER gộp thấp nhất trên dev qua cả bảy điều kiện, từ lưới đặt trước gồm năm giá trị cách đều từ 0 đến 1. Tập kiểm
thử (test) gồm 108 câu từ 27 người nói khác, dùng để chấm các phương án với trọng số dev đã chọn. Riêng với wav2vec2, sau
khi xem kết quả test trên lưới đặt trước, nhóm bổ sung sáu giá trị từ 0,05 đến 0,4 và chọn lại $w$ trên dev.
@ablation-main giữ riêng hai kết quả để thấy ảnh hưởng của quyết định hậu nghiệm này.

*Chỉ số và độ bất định.* WER là tổng số thay thế, xóa và chèn ít nhất để khớp bản chép với tham chiếu, chia cho số từ
tham chiếu. Nhóm cộng tử số và mẫu số trên cả tập rồi mới chia. CER tính tương tự ở cấp ký tự, kể cả dấu cách. Tiếng Anh
dùng bộ chuẩn hóa của Whisper @whisper. Tiếng Việt dùng Unicode NFC, chữ thường và thay dấu câu bằng dấu cách, giữ dấu
thanh và chữ số. Khi chấm theo các đơn vị tách bằng khoảng trắng trên VIVOS, báo cáo dùng tên _tỷ lệ lỗi token_. Hiệu giữa
hai tỷ lệ lỗi được tính theo điểm phần trăm (pp). Để tính khoảng tin cậy (KTC) 95% cho hiệu ghép cặp, nhóm lấy mẫu lại
theo người nói 10.000 lần, giữ toàn bộ các câu và điều kiện của mỗi người trong cùng cụm, rồi lấy các phân vị 2,5% và 97,5%.
KTC được tính cho từng phép so sánh. Khi KTC chứa 0, bằng chứng chưa đủ để kết luận có khác biệt.

*Phép kiểm tra bổ sung.* FRCRN_SE_16K @frcrn kiểm tra việc thay bộ tăng cường trên cùng các câu SRB ở ba điều kiện 0 dB. Một lần giải mã
riêng trên các điều kiện 0 dB của SRB với MossFormerGAN cung cấp dữ liệu cho đối chứng trọng số trung bình và các oracle.
Mỗi câu ở một điều kiện được tính là một lượt, tức 324 lượt test trong phần này. Một số bản chép thay đổi giữa hai lần
giải mã, nên các hiệu được tính trong cùng lần chạy (#link(<app-protocol>)[Phụ lục B]). VIVOS và CHiME-6 kiểm tra việc
dùng nguyên trọng số tiếng Anh trong hai điều kiện khác (@sec-transfer[mục]).

== Ảnh hưởng của bộ tăng cường

Với Whisper-large-v3 ở 0 dB, chỉ tăng cường làm WER tăng 7,32 pp [5,11; 9,77] ở nhiễu trắng nhưng giảm 1,84 pp
[0,55; 3,14] ở WHAM!. Cùng bộ tăng cường đó giúp wav2vec2 trên cả sáu điều kiện nhiễu, với WER gộp giảm từ 30,53%
xuống 10,14% (@tab-lv3 và @tab-w2v). Tín hiệu đưa vào ASR vì vậy cần được đánh giá theo loại nhiễu và bộ nhận dạng.

== Phân tích đối chứng (ablation)

=== Kết hợp có tốt hơn từng tín hiệu riêng? <sec-oa-effect>

#figure(
  text(size: 9.5pt, table(
    columns: (1.45fr, 0.6fr, 0.95fr, 1.05fr, 0.75fr, 1.6fr),
    align: (left, right, right, right, right, right),
    table.header([Bộ nhận dạng], [Gốc], [Chỉ tăng cường], [OA cố định ($w$)], [Conf-OA], [Conf-OA − cố định]),
    [Whisper-large-v3], [5,10], [5,79], [*4,28* (0,5)], [4,24], [−0,04 [−0,16; +0,07]],
    [Whisper-small], [9,64], [9,42], [*7,18* (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
    [wav2vec2, lưới thô], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
    [wav2vec2, lưới mịn], [26,49], [9,04], [*7,93* (0,1)], [8,51], [+0,58 [+0,29; +0,85]],
  )),
  caption: [WER (%) trên test SRB với MossFormerGAN, gộp bảy điều kiện kể cả sạch. Chữ đậm đánh dấu OA cố định có WER
    thấp hơn cả hai đầu vào. Trọng số $w$ chọn trên dev. Lưới thô được đặt trước, lưới mịn bổ sung hậu nghiệm.
    Cột cuối là hiệu ghép cặp (pp) với KTC 95% theo người nói.],
) <ablation-main>

OA cố định giảm WER so với hai đầu vào ở cả hai mô hình Whisper (@ablation-main). Chẳng hạn, với Whisper-large-v3,
so với chỉ tăng cường, OA cố định giảm 1,51 pp [0,60; 2,38]. Với wav2vec2, lưới đặt trước chọn $w = 0$ nên OA cố định
trùng với chỉ tăng cường. Lưới bổ sung tìm được trọng số khác 0 trên dev. Khi áp dụng lên test, WER thấp hơn chỉ tăng
cường 1,11 pp [0,67; 1,58]. Lợi ích gộp cũng có ngoại lệ theo điều kiện. Chẳng hạn, với Whisper-large-v3 ở WHAM! 0 dB,
chỉ tăng cường cho WER thấp hơn OA cố định (@tab-lv3).

=== Trọng số theo câu có thêm lợi ích? <sec-conf-role>

Trên SRB, KTC của hiệu Conf-OA trừ OA cố định chứa 0 ở cả hai mô hình Whisper. Với wav2vec2, Conf-OA tốt hơn
đối chứng lưới thô (tức chỉ tăng cường), nhưng kém đối chứng lưới mịn bổ sung hậu nghiệm (@ablation-main). Thử lại với
FRCRN và lưới mịn đặt trước trên ba điều kiện 0 dB, OA cố định thấp hơn cả hai đầu vào ở cả hai bộ nhận dạng được thử.
Hiệu Conf-OA trừ OA cố định chưa rõ ở wav2vec2 (+0,41 pp [−0,20; +1,01]) và Whisper-large-v3 (−0,07 pp [−0,21; +0,04]).

Đối chứng OA với $overline(w)$ dùng một trọng số cho mọi câu, bằng trung bình trọng số Conf-OA trên dev. Trong lần giải mã bổ sung ở 0 dB, Conf-OA và OA với $overline(w)$ cho kết quả gần nhau với
Whisper-large-v3. Với wav2vec2, việc đổi theo câu giảm 2,41 pp [1,42; 3,42] so với mức trung bình này, nhưng Conf-OA vẫn
cao hơn OA cố định lưới mịn 1,11 pp [0,49; 1,76] (@ablation-constant). Trong lần giải mã lại wav2vec2 ở 0 dB, OA theo
khung có WER cao hơn Conf-OA theo câu. Hai cách này dùng cả mức trung bình khác nhau. Khi đối chứng giữ cùng mức
trung bình trong từng câu, tác động của việc đổi theo khung chưa rõ (#link(<app-protocol>)[Phụ lục B]).

Chi phí cũng khác nhau. Khi chạy từng câu với MossFormerGAN và Whisper-large-v3 trên RTX PRO 5000 (24 lượt dev VIVOS), hệ số thời gian thực (thời gian xử lý
chia thời lượng âm thanh) tăng từ 0,130 với OA cố định lên 0,310 với Conf-OA. Phép đo tính cả chuỗi xử lý khi đã nạp mô hình và chạy lượt đầu. Conf-OA cần ba lần chạy ASR mỗi câu, còn OA cố định cần một lần.

=== Kết hợp hay chọn hẳn một tín hiệu? <sec-select>

Trong thí nghiệm chính, Conf-Switch (chọn đầu vào có confidence cao hơn) làm WER cao hơn OA cố định ở Whisper-small
(+1,21 pp [0,54; 1,95]) và wav2vec2 với lưới mịn hậu nghiệm (+1,23 pp [0,77; 1,72]). Với Whisper-large-v3, kết quả gộp
bảy điều kiện chưa rõ (+0,34 pp [−0,39; +0,88]), nhưng ở lần giải mã bổ sung 0 dB, hiệu là +1,44 pp [0,80; 2,18].
Ngay cả khi dùng bản chép tham chiếu để luôn chọn đầu vào ít lỗi hơn, wav2vec2 vẫn có WER cao hơn OA cố định
1,93 pp [0,98; 2,86] trong lần giải mã 0 dB. Kết hợp có thể tạo ra bản chép tốt hơn những gì đạt được bằng cách chỉ
chọn giữa hai đầu vào. @sec-conf-limits[Mục] dùng các oracle để tìm hiểu giới hạn của việc suy trọng số từ hai đầu vào.

== Đánh giá trên tiếng Việt và bản thu thực <sec-transfer>

Hai phép kiểm tra giữ nguyên $w = "0,5"$ đã chọn trên dev SRB cho Whisper-large-v3 với MossFormerGAN. @transfer-results
cho thấy OA cố định vẫn giảm lỗi gộp so với tín hiệu gốc trong cả hai phép kiểm tra.

#figure(
  table(
    columns: (2.6fr, 0.8fr, 1fr, 1fr, 0.8fr),
    align: (left, right, right, right, right),
    table.header([Tập đánh giá], [Gốc], [Tăng cường], [OA cố định], [Conf-OA]),
    [VIVOS · lỗi token (%)], [16,30], [18,07], [14,27], [13,80],
    [CHiME-6 · WER (%)], [27,27], [34,04], [23,26], [23,15],
  ),
  caption: [Kết quả chuyển trọng số. VIVOS có 168 lượt (84 câu test, 14 người nói, hai loại nhiễu 0 dB).
    CHiME-6 có 75 lượt nói đơn đã cắt theo mốc tham chiếu từ hai phiên thu thực.],
) <transfer-results>

*VIVOS.* Nhóm pha nhiễu trắng hoặc cộng trực tiếp tạp âm nguồn điểm từ RIRS vào tiếng đọc @vivos @rirs. Chỉ tăng cường làm tăng lỗi với nhiễu trắng nhưng giảm lỗi với
nhiễu điểm. Với nhiễu điểm, OA cố định chưa cho lợi thế rõ so với chỉ tăng cường. Kết quả gộp của OA cố định giảm 2,03 pp [0,69; 3,77] so với tín hiệu gốc. Conf-OA giảm thêm 0,47 pp [0,05; 0,88],
tương ứng 9 lỗi trên 1.920 token. Chênh lệch theo CER chưa rõ. Khi giải mã lại bằng Whisper gốc của OpenAI, lợi ích theo token nhỏ hơn 0,42 pp
[0,10; 0,77] theo so sánh ghép cặp giữa hai cấu hình (#link(<app-protocol>)[Phụ lục B]). Trong chẩn đoán hậu nghiệm,
OA với trọng số trung bình từ dev tiếng Việt giảm được 8 trong số 9 lỗi đó (@ablation-constant). Kết quả phụ thuộc bộ dữ liệu và cách pha nhiễu, nên không cô lập được ảnh hưởng của ngôn ngữ.

*CHiME-6.* Nhóm lấy một kênh từ mảng micro tham chiếu của mỗi phòng và chọn các lượt không có người khác nói trong vùng
±250 ms quanh lượt cần chép @chime6. Cả hai cách kết hợp giảm WER so với tín hiệu gốc ở cả sáu tổ hợp phiên–phòng, nhưng
thứ tự giữa OA cố định và Conf-OA thay đổi theo tổ hợp. Hai phiên chỉ đủ để mô tả kết quả trên các đoạn nói đơn đã chọn.
Giao thức này không đánh giá việc chép và gán lời trong hội thoại nhiều người.

== Demo <sec-demo>

Tab A của ứng dụng Gradio (thư mục `demo/`) cho nghe âm thanh và đối chiếu bản chép của bốn phương án với tham chiếu.
Người xem chọn cùng một câu VIVOS rồi chuyển giữa hai điều kiện 0 dB. Với nhiễu trắng, cả hai cách kết hợp đều chép đúng
cụm «Chú bộ đội» và giảm từ 5 xuống 3 lỗi trên 14 token so với tín hiệu gốc. Với nhiễu điểm RIRS, chỉ tăng cường cho bản chép ít
lỗi nhất, còn kết hợp làm tăng lỗi. Thanh trọng số cho biết hệ số nhân biên độ của mỗi waveform.
Ứng dụng phát lại âm thanh và kết quả đã lưu. Hai tình huống được chọn để minh họa hai chiều tác động trên cùng một
câu.
