#heading(level: 1, numbering: none)[Phụ lục]
#heading(level: 2, numbering: none)[A. Chi tiết phép phân rã] <app-a>

Waveform hữu hạn có $T$ mẫu. Gọi $s^(tau)$ và $n^(tau)$ là tham chiếu sạch và nhiễu dịch đi
$tau$ mẫu, đệm 0 và giữ đúng $T$ mẫu. Ở đây $tau = 0, ..., L - 1$, với $L = 512$ độ trễ
(32 ms ở 16 kHz), và $I$ là phép đồng nhất trên không gian vector $RR^T$. Với nhiễu cộng,
$y = s + n$ nên $y$ thuộc không gian chiếu. Một số tín hiệu SRB bị bão hòa, tức biên độ bị cắt ở mức tối đa khi lưu
file; với các lượt này, nhiễu tham chiếu được tính bằng $n = y - s$ từ file đã lưu, nên chứa cả sai số do cắt biên độ.
Công thức dưới đây dùng một nguồn đích; mô hình nhiều người nói của @ochiai2024 có thêm thành
phần lời nói cạnh tranh. Với một mục tiêu tiếng nói, phép phân rã dùng hai phép chiếu trực giao: $P_s$
chiếu lên không gian sinh bởi $s^0, ..., s^(L-1)$ và $P_(s,n)$ chiếu lên không gian sinh bởi cả $s^tau$
và $n^tau$. Ba thành phần là

$ s_"target" = P_s hat(x), quad
  e_"noise" = (P_(s,n) - P_s) hat(x), quad
  e_"artif" = (I - P_(s,n)) hat(x). $

Ba thành phần vuông góc từng đôi và có tổng bằng $hat(x)$. Trong DSA, $t = s_"target"$,
$N = e_"noise"$ và $A = e_"artif"$. Với $P = P_(s,n)$, phần artifact của $z$ bằng $(1 - w) A$. Khi $A != 0$
và $0 <= w < 1$, tỷ số năng lượng $norm(P z)^2 / norm((I - P) z)^2$ bằng
$norm(P hat(x) + w/(1 - w) y)^2 / norm(A)^2$. Vì $P y = y$, tích vô hướng $chevron.l P hat(x), y chevron.r$
bằng $chevron.l hat(x), y chevron.r$. Nếu tích này dương, tử số tăng theo $w$ @ochiai2024.
Mức năng lượng của một thành phần, ví dụ $A$, được báo cáo là $10 log_10 (norm(A)^2 / norm(t)^2)$ dB.

Ở 0 dB, 52/480 lượt SRB bị bão hòa (chủ yếu MS-SNSD), nên các phân tích chính dùng 428 lượt không bão hòa. @opd-levels ghi mức năng lượng trung vị.

#figure(
  table(
    columns: (1.7fr, 0.6fr, 1fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right, right, right),
    table.header([Phạm vi], [Số lượt], [Nhiễu dư \ $w = 0$], [Artifact \ $w = 0$], [Nhiễu dư \ $w = "0,5"$], [Artifact \ $w = "0,5"$]),
    [0 dB, tất cả], [480], [−22,03], [−13,64], [−5,46], [−19,81],
    [0 dB, không bão hòa], [428], [−21,82], [−13,50], [−5,41], [−19,56],
    [10 dB, tất cả], [480], [−26,02], [−19,82], [−14,94], [−25,86],
    [10 dB, không bão hòa], [470], [−25,99], [−19,77], [−14,93], [−25,83],
  ),
  caption: [Năng lượng trung vị của nhiễu dư và artifact so với thành phần đích (dB), MossFormerGAN, phép chiếu
    hữu hạn, 40 người nói.],
) <opd-levels>

#heading(level: 2, numbering: none)[B. Bảng kết quả chi tiết] <app-b>

#figure(
  table(
    columns: (1.75fr, 0.72fr, 0.72fr, 0.72fr, 0.82fr, 0.82fr, 0.78fr, 0.78fr, 0.78fr, 0.82fr),
    align: (left, right, right, right, right, right, right, right, right, right),
    fill: (x, y) => if y <= 1 { rgb("#e9eff4") } else { none },
    table.header(
      [], [Sạch], table.cell(colspan: 2, align: center)[Trắng], table.cell(colspan: 2, align: center)[MS-SNSD], table.cell(colspan: 2, align: center)[WHAM!], [Nhiễu], [Tất~cả],
      [], [], [10], [0], [10], [0], [10], [0], [], [],
    ),
    [Tín hiệu nhiễu], [2,01], [2,44], [9,08], [2,87], [11,09], [2,27], [5,95], [5,62], [5,10],
    [Tăng cường], [1,97], [3,60], [16,40], [2,53], [8,05], [3,90], [4,11], [6,43], [5,79],
    [OA cố định 0,50], [2,01], [2,53], [7,41], [2,53], [9,03], [2,10], [4,37], [4,66], [4,28],
    [Conf-OA], [2,05], [2,57], [7,11], [2,53], [9,38], [2,10], [3,94], [4,60], [4,24],
    [Conf-Switch], [2,01], [2,78], [10,02], [2,44], [8,90], [2,23], [3,98], [5,06], [4,62],
    [Chọn đầu vào ít lỗi hơn (oracle)], [1,97], [2,27], [8,09], [2,27], [5,22], [1,88], [3,25], [3,83], [3,57],
  ),
  caption: [WER (%) trên tập test của Whisper-large-v3 theo điều kiện; "Nhiễu" gộp sáu điều kiện nhiễu, "Tất cả"
    gộp bảy điều kiện (gồm điều kiện sạch); 10 và 0 là SNR danh định (dB). Mỗi điều kiện có 108 câu và 2.336 từ tham chiếu.],
) <tab-lv3>

#figure(
  table(
    columns: (1.75fr, 0.72fr, 0.72fr, 0.72fr, 0.82fr, 0.82fr, 0.78fr, 0.78fr, 0.78fr, 0.82fr),
    align: (left, right, right, right, right, right, right, right, right, right),
    fill: (x, y) => if y <= 1 { rgb("#e9eff4") } else { none },
    table.header(
      [], [Sạch], table.cell(colspan: 2, align: center)[Trắng], table.cell(colspan: 2, align: center)[MS-SNSD], table.cell(colspan: 2, align: center)[WHAM!], [Nhiễu], [Tất~cả],
      [], [], [10], [0], [10], [0], [10], [0], [], [],
    ),
    [Tín hiệu nhiễu], [2,23], [11,17], [77,61], [6,51], [42,94], [4,24], [40,71], [30,53], [26,49],
    [Tăng cường], [2,48], [5,48], [25,47], [3,77], [16,35], [2,23], [7,53], [10,14], [9,04],
    [OA cố định 0,10], [2,27], [4,07], [19,65], [3,94], [15,92], [2,70], [6,98], [8,88], [7,93],
    [Conf-OA], [2,31], [4,02], [20,25], [4,15], [17,21], [3,12], [8,52], [9,55], [8,51],
    [Conf-Switch], [2,44], [5,65], [25,30], [3,90], [16,87], [2,44], [7,53], [10,28], [9,16],
    [Chọn đầu vào ít lỗi hơn (oracle)], [2,05], [4,62], [25,21], [3,38], [15,50], [1,97], [7,45], [9,69], [8,60],
  ),
  caption: [WER (%) trên tập test của wav2vec2-large-960h theo điều kiện (cách đọc như @tab-lv3). Trọng số 0,10 thuộc lưới mở rộng
    hậu nghiệm.],
) <tab-w2v>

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
  caption: [DSA: WER % ở SRB (0 dB, không bão hòa, gồm dev và test) và
    tỷ lệ lỗi token % ở VIVOS (104 câu của 19 người nói, gồm dev và test). $t$ là thành phần đích, $N$ là nhiễu dư, $A$ là artifact. Hai cột cuối
    cho biết lỗi khi đổi mức của thành phần thêm vào. Ở mức năng lượng của $A$, hiệu thêm artifact trừ thêm nhiễu dư là
    +6,68 pp [5,21; 8,24] với wav2vec2, +8,78 pp [5,70; 12,12] với VIVOS nhiễu trắng và +1,19 pp [−0,59; 3,05]
    với VIVOS nhiễu điểm. Các hiệu dùng KTC 95% theo người nói.],
) <dsa-table>

Phép kiểm soát tái tạo $t + N + A$ khớp đầu ra tăng cường và bản chép khi giải mã cùng cấu hình trên cả 480 lượt SRB
0 dB (kể cả mẫu bị cắt biên độ).

*Phạm vi và độ nhạy của các phép đối chứng.* #metadata(none) <app-protocol>
Các câu SRB khác những câu dùng khi thăm dò, nhưng còn trùng người nói. Trong lần giải mã bổ sung SRB 0 dB, WER của tín
hiệu gốc với Whisper-large-v3 là 9,35%, so với 8,71% trong lần chính ở cùng ba điều kiện. Phần lớn sai khác đến từ một
lượt MS-SNSD có thêm 46 lỗi. Xem cấu hình và số liệu đầy đủ trong `experiments/A_se_control/`.

#figure(
  text(size: 9pt, table(
    columns: (1.7fr, 0.85fr, 1.1fr, 0.75fr, 1.45fr, 1.45fr),
    align: (left, right, right, right, right, right),
    table.header([Dữ liệu, bộ nhận dạng], [Cố định], [$overline(w)$], [Conf-OA], [Conf − cố định], [Conf − $overline(w)$]),
    [SRB, Whisper-large-v3], [6,88], [6,86 (0,4995)], [6,75], [−0,13 [−0,38; +0,12]], [−0,11 [−0,37; +0,13]],
    [SRB, wav2vec2], [14,17], [17,69 (0,2641)], [15,28], [+1,11 [+0,49; +1,76]], [−2,41 [−3,42; −1,42]],
    [VIVOS, Whisper-large-v3], [14,27], [13,85 (0,4875)], [13,80], [−0,47 [−0,88; −0,05]], [−0,05 [−0,43; +0,30]],
  )),
  caption: [Đối chứng trọng số trung bình. WER (%) trên 324 lượt test SRB 0 dB giải mã bổ sung, và lỗi token (%) trên
    168 lượt VIVOS test. $overline(w)$ lấy từ các lượt dev có nhiễu của từng ngôn ngữ (giá trị trong ngoặc). Dev VIVOS
    có 20 câu, 5 người nói. OA cố định dùng $w = "0,5"$ với Whisper-large-v3 ở cả hai tập và $w = "0,1"$ với wav2vec2.
    Hai cột cuối cho hiệu ghép cặp (pp) và KTC 95%. Đối chứng được đặt trước ở SRB và bổ sung hậu nghiệm ở VIVOS.],
) <ablation-constant>

Với wav2vec2 trên SRB 0 dB, khi giải mã lại để so sánh theo khung, WER của OA theo khung cao hơn Conf-OA theo câu
1,68 pp [0,70; 2,83]. So với đối chứng giữ cùng trọng số trung bình trong từng câu, hiệu là −0,78 pp [−1,82; +0,23].
Trên VIVOS, hiệu Conf-OA trừ OA cố định là −0,02 pp [−0,23; +0,27] theo CER, và −0,05 pp [−0,34; +0,20] theo tỷ lệ
lỗi token với bộ giải mã gốc của OpenAI. Cấu hình chính dùng Transformers BF16, greedy, không timestamp. Hai cấu hình
còn khác nhau về độ chính xác số, cách xử lý mốc thời gian và kích thước batch. Phép kiểm tra so sánh cả cấu hình.

#heading(level: 2, numbering: none)[C. Kết quả thử nhanh ba hướng khác] <app-c>

#figure(
  table(
    columns: (1.2fr, 1.65fr, 2.85fr, 1.75fr),
    table.header([Hướng], [Câu hỏi], [Kết quả chính (quan sát)], [Giới hạn]),
    [Mega-ASR], [Phát hiện được suy giảm âm học có cho biết khi nào adapter có ích không?], [Bộ định tuyến phát hiện suy giảm tốt (AUROC so với âm sạch 0,91–1,00 ở tiếng Anh, SNR $<=$ 10 dB), nhưng khi dự đoán adapter có tốt hơn hay không, AUROC trên các lượt có số lỗi khác nhau chỉ là 0,51; 0,43; 0,44 (tiếng Anh, tiếng Việt, tiếng Quan thoại); 50–75% lượt hòa (số lỗi bằng nhau).], [912 lượt gồm nhiều biến thể của cùng câu; kết luận theo ngôn ngữ phụ thuộc corpus và chuẩn hóa số.],
    [PixIT], [Thông tin người nói bị mất ở đâu giữa tách cục bộ và chép có gán người nói?], [Ở tỷ lệ chồng lấn 60% và 100%, cpWER giảm từ 50,0% xuống 6,2% và từ 54,8% xuống 13,7% trên tập xác nhận gồm 48 hỗn hợp mới; cấu hình được chốt trước khi chấm.], [Hỗn hợp tổng hợp hai người nói sạch; checkpoint học trên AMI nên lệch miền.],
    [CleanMel], [Phục hồi Mel có gì hơn tái tạo waveform cho ASR?], [Với backend ESPnet REVERB (lệch miền), nhiễu môi trường 0 dB: WER 72,2% (gốc), 35,2% (Mel trực tiếp), 36,2% (qua Vocos). Với Whisper, đường qua Vocos làm tăng WER ở nhiễu trắng 0 dB từ 10,0% lên 15,9%.], [Backend chính lệch miền; VoiceBank-DEMAND chỉ có hai người nói trong mẫu đánh giá.],
  ),
  caption: [Thử nghiệm bổ trợ của nhóm. Mỗi dòng dùng giao thức riêng nên các con số không so sánh
    giữa các dòng. Số liệu của nhóm.],
) <side-tracks>

Mã nguồn, cấu hình và kết quả đã lưu của OA và ba hướng này nằm trong thư mục `experiments/` của repository; ứng dụng demo nằm trong `demo/`.
