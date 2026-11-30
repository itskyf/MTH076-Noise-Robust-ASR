= Phụ lục
#heading(level: 2, numbering: none)[A. Chi tiết phép phân rã] <app-a>

Waveform hữu hạn có $T$ mẫu. Gọi $s^(tau)$ và $n^(tau)$ là tham chiếu sạch và nhiễu dịch đi
$tau$ mẫu, đệm 0 và giữ đúng $T$ mẫu. Ở đây $tau = 0, ..., L - 1$, với $L = 512$ độ trễ
(32 ms ở 16 kHz), và $I$ là phép đồng nhất trên không gian vector $RR^T$. Với nhiễu cộng,
$y = s + n$ nên $y$ thuộc không gian chiếu. Với lượt bão hòa, phép chiếu dùng phần dư lưu trữ.
Công thức dưới đây dùng một nguồn đích; mô hình nhiều người nói của @ochiai2024 có thêm thành
phần lời nói cạnh tranh. Với một mục tiêu tiếng nói, phép phân rã dùng hai phép chiếu trực giao: $P_s$
chiếu lên không gian sinh bởi $s^0, ..., s^(L-1)$ và $P_(s,n)$ chiếu lên không gian sinh bởi cả $s^tau$
và $n^tau$. Ba thành phần là

$ s_"target" = P_s hat(x), quad
  e_"noise" = (P_(s,n) - P_s) hat(x), quad
  e_"artif" = (I - P_(s,n)) hat(x). $

Ba thành phần vuông góc từng đôi và có tổng bằng $hat(x)$. Trong DSA, $t = s_"target"$,
$N = e_"noise"$ và $A = e_"artif"$.

Ở 0 dB, 52/480 mẫu SRB chạm ngưỡng bão hòa (chủ yếu MS-SNSD), nên các phân tích chính dùng 428 mẫu không bão hòa. @opd-levels ghi mức năng lượng trung vị.

#figure(
  table(
    columns: (1.7fr, 0.6fr, 1fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right, right, right),
    table.header([Phạm vi], [Số mẫu], [Nhiễu dư, $w = 0$], [Artifact, $w = 0$], [Nhiễu dư, $w = "0,5"$], [Artifact, $w = "0,5"$]),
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
    columns: (1.75fr, 0.72fr, 0.72fr, 0.72fr, 0.82fr, 0.82fr, 0.78fr, 0.78fr, 0.72fr, 0.72fr),
    align: (left, right, right, right, right, right, right, right, right, right),
    table.header([], [Sạch], [Trắng 10], [Trắng 0], [MS-SNSD 10], [MS-SNSD 0], [WHAM! 10], [WHAM! 0], [Nhiễu], [Tất cả]),
    [Tín hiệu nhiễu], [2,01], [2,44], [9,08], [2,87], [11,09], [2,27], [5,95], [5,62], [5,10],
    [Tăng cường], [1,97], [3,60], [16,40], [2,53], [8,05], [3,90], [4,11], [6,43], [5,79],
    [OA cố định 0,50], [2,01], [2,53], [7,41], [2,53], [9,03], [2,10], [4,37], [4,66], [4,28],
    [Conf-OA], [2,05], [2,57], [7,11], [2,53], [9,38], [2,10], [3,94], [4,60], [4,24],
    [Chọn một đầu vào], [2,01], [2,78], [10,02], [2,44], [8,90], [2,23], [3,98], [5,06], [4,62],
    [Chọn đầu vào ít lỗi hơn (oracle)], [2,01], [2,27], [8,09], [2,27], [5,22], [1,88], [3,25], [3,83], [3,57],
  ),
  caption: [WER (%) trên tập test của Whisper-large-v3 theo điều kiện; "Nhiễu" gộp sáu điều kiện nhiễu, "Tất cả"
    gộp bảy điều kiện (gồm điều kiện sạch). Mỗi điều kiện có 108 câu và 2.336 từ tham chiếu.],
) <tab-lv3>

#figure(
  table(
    columns: (1.75fr, 0.72fr, 0.72fr, 0.72fr, 0.82fr, 0.82fr, 0.78fr, 0.78fr, 0.72fr, 0.72fr),
    align: (left, right, right, right, right, right, right, right, right, right),
    table.header([], [Sạch], [Trắng 10], [Trắng 0], [MS-SNSD 10], [MS-SNSD 0], [WHAM! 10], [WHAM! 0], [Nhiễu], [Tất cả]),
    [Tín hiệu nhiễu], [2,23], [11,17], [77,61], [6,51], [42,94], [4,24], [40,71], [30,53], [26,49],
    [Tăng cường], [2,48], [5,48], [25,47], [3,77], [16,35], [2,23], [7,53], [10,14], [9,04],
    [OA cố định 0,10], [2,27], [4,07], [19,65], [3,94], [15,92], [2,70], [6,98], [8,88], [7,93],
    [Conf-OA], [2,31], [4,02], [20,25], [4,15], [17,21], [3,12], [8,52], [9,55], [8,51],
    [Chọn một đầu vào], [2,44], [5,65], [25,30], [3,90], [16,87], [2,44], [7,53], [10,28], [9,16],
    [Chọn đầu vào ít lỗi hơn (oracle)], [2,05], [4,62], [25,21], [3,38], [15,50], [1,97], [7,45], [9,69], [8,60],
  ),
  caption: [WER (%) trên tập test của wav2vec2-large-960h theo điều kiện. Trọng số 0,10 thuộc lưới mở rộng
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
  caption: [DSA với phép chiếu hữu hạn đã hiệu chỉnh: WER % ở SRB (0 dB, không bão hòa, gồm dev và test) và
    tỷ lệ lỗi token % ở VIVOS (104 câu). $t$ là thành phần đích, $N$ là nhiễu dư, $A$ là artifact. Hai cột cuối
    cân bằng năng lượng của thành phần được thêm vào. Chẩn đoán phụ thuộc tham chiếu.],
) <dsa-table>

#heading(level: 2, numbering: none)[C. Ba hướng khác thử nhanh cho kết quả gì?] <app-c>

#figure(
  table(
    columns: (1.2fr, 1.65fr, 2.85fr, 1.75fr),
    table.header([Hướng], [Câu hỏi], [Kết quả chính (quan sát)], [Giới hạn]),
    [B · Mega-ASR], [Sự suy giảm âm học có báo hiệu adapter có ích không?], [Bộ định tuyến phát hiện suy giảm tốt (AUROC so với âm sạch 0,91–1,00 ở tiếng Anh, SNR $<=$ 10 dB), nhưng AUROC trên các lượt khác lỗi cho câu hỏi "adapter tốt hơn" chỉ 0,51; 0,43; 0,44 (tiếng Anh, tiếng Việt, tiếng Quan thoại); 50–75% lượt hòa (số lỗi bằng nhau).], [912 lượt gồm nhiều biến thể của cùng câu; kết luận theo ngôn ngữ phụ thuộc corpus và chuẩn hóa số.],
    [C · PixIT], [Thông tin người nói bị mất ở đâu giữa tách cục bộ và chép có gán người nói?], [Ở vùng chồng lấn 60% và 100%, cpWER giảm từ 50,0% xuống 6,2% và từ 54,8% xuống 13,7% trên tập xác nhận 48 hỗn hợp mới, đã chốt cấu hình trước khi chấm.], [Hỗn hợp tổng hợp hai người nói sạch; checkpoint học trên AMI nên lệch miền.],
    [D · CleanMel], [Phục hồi Mel có gì hơn tái tạo waveform cho ASR?], [Với backend ESPnet REVERB (lệch miền), nhiễu môi trường 0 dB: WER 72,2% (gốc), 35,2% (Mel trực tiếp), 36,2% (qua Vocos). Với Whisper, đường qua Vocos làm tăng WER ở nhiễu trắng 0 dB từ 10,0% lên 15,9%.], [Backend chính lệch miền; VoiceBank-DEMAND chỉ có hai người nói trong mẫu đánh giá.],
  ),
  caption: [Thử nghiệm bổ trợ của nhóm. Mỗi dòng dùng giao thức riêng nên các con số không so sánh
    giữa các dòng. Số liệu của nhóm.],
) <side-tracks>

Mã, cấu hình và hồ sơ kết quả của cả bốn hướng nằm trong thư mục `experiments/` của repository; ứng dụng demo nằm trong `demo/`.
