= Phụ lục

#heading(level: 2, numbering: none)[A. Thông tin công bố và xếp hạng];

#figure(
  table(
    columns: (2.25fr, 1.3fr, 1.7fr),
    table.header([Công trình], [Hội nghị], [Xếp hạng]),
    [ClearerVoice-Studio, SSA @clearer @ssa], [Interspeech 2025],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A]],
    [Conf-OA, UniSE, Who Spoke What When? @conf @unise @who], [Interspeech 2026],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A]],
    [RobustGER @robustger], [ICLR 2024],
    [#link("https://portal.core.edu.au/conf-ranks/2273/")[ICORE2026 A\*]],
  ),
  caption: [Sáu công trình trọng tâm trong kỷ yếu hội nghị có xếp hạng xác định theo ICORE 2026.],
) <venues>

CleanMel xuất bản trên IEEE Transactions on Audio, Speech, and Language Processing
(eISSN 2998-4173). Danh mục IEEE tháng 9/2026 ghi chú việc dùng chỉ số của tên tiền nhiệm,
nên bảng @venues chỉ thống kê các công trình hội nghị có xếp hạng đã xác định.
#link("https://open.ieee.org/wp-content/uploads/IEEE-Title-List-September-2026-CAPES.pdf")[Danh mục IEEE]. @cleanmel

#heading(level: 2, numbering: none)[B. Chi tiết phép phân rã và kiểm tra số học];

Gọi $s^tau$ và $n^tau$ là tiếng nói sạch và nhiễu gốc dịch đi $tau$ mẫu, $tau = 0, ..., L - 1$, với
$L = 512$ (32 ms ở 16 kHz). Với một mục tiêu tiếng nói, phép phân rã dùng hai phép chiếu trực giao: $P_s$
chiếu lên không gian sinh bởi $s^0, ..., s^(L-1)$ và $P_(s,n)$ chiếu lên không gian sinh bởi cả $s^tau$
và $n^tau$. Ba thành phần là

$ s_"target" = P_s hat(x), quad
  e_"noise" = (P_(s,n) - P_s) hat(x), quad
  e_"artif" = (I - P_(s,n)) hat(x). $

Ba thành phần vuông góc từng đôi và có tổng bằng $hat(x)$.

_Phép chiếu hữu hạn._ Cách tính trước đó của nhóm dựng ma trận Gram từ tương quan trên miền có đệm rồi
chỉ giữ $T$ mẫu đầu. Với thiết kế dài đúng $T$, cần trừ đi phần "đuôi" của ma trận Gram. Trên bốn phép
kiểm tra tổng hợp, cách cũ lệch 8,43–14,28% so với nghiệm đúng; trên dữ liệu thật, chênh lệch tối đa là
0,189% (SRB) và 0,818% (VIVOS). Các mức năng lượng trung vị hầu như không đổi, nhưng một số bản chép
đơn lẻ đổi mạnh.

_Kiểm tra số học._ Phép chiếu hữu hạn khớp với phân rã QR trực tiếp trong 1,98×10⁻¹⁴ (SRB, 12 phép chiếu)
và 3,39×10⁻¹² (VIVOS, 4 phép chiếu). Cosin lớn nhất giữa hai trong ba thành phần là 1,11×10⁻¹² (SRB)
và 8,76×10⁻¹¹ (VIVOS). Tái tạo $s_"target" + e_"noise" + e_"artif"$ khớp từng mẫu với đầu vào tăng cường
float32 ở 480/480 trường hợp SRB và 208/208 trường hợp VIVOS; giải mã trong cùng pipeline cho cùng bản
chép với bản tăng cường gốc. Phép trộn OA tuyến tính theo $w$ theo ba thành phần (sai số 10⁻¹³), và
$e_"artif"(w) = (1 - w) e_"artif"(0)$.

#figure(
  table(
    columns: (1.7fr, 0.6fr, 1fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right, right, right),
    table.header([Phạm vi], [Số mẫu], [Nhiễu dư, $w = 0$], [Artifact, $w = 0$], [Nhiễu dư, $w = 0,5$], [Artifact, $w = 0,5$]),
    [0 dB, tất cả], [480], [−22,03], [−13,64], [−5,46], [−19,81],
    [0 dB, không bão hòa], [428], [−21,82], [−13,50], [−5,41], [−19,56],
    [10 dB, tất cả], [480], [−26,02], [−19,82], [−14,94], [−25,86],
    [10 dB, không bão hòa], [470], [−25,99], [−19,77], [−14,93], [−25,83],
  ),
  caption: [Năng lượng trung vị của nhiễu dư và artifact so với thành phần đích (dB), MossFormerGAN, phép chiếu
    hữu hạn, 40 người nói.],
) <opd-levels>

_Bão hòa._ Số mẫu có biên độ $|y| >= 0,9999$ là 4/160 (trắng), 7/160 (WHAM!) và 41/160 (MS-SNSD) ở 0 dB.
Với các mẫu không bão hòa, SNR đo được nằm trong ±0,001 dB; với MS-SNSD, sai số lên tới +1,99 dB. Phần dư
$y - s$ của mẫu bão hòa chứa thêm sai số bão hòa, nên các phép phân tích chính dùng phần không bão hòa.
Trên VIVOS, nhiễu được lưu riêng nên phép phân rã chính xác; artifact và nhiễu dư có mức trung vị −15,66
dB và −24,07 dB.

#heading(level: 2, numbering: none)[C. Bảng kết quả chi tiết];

#figure(
  table(
    columns: (1.75fr, 0.72fr, 0.72fr, 0.72fr, 0.82fr, 0.82fr, 0.78fr, 0.78fr, 0.72fr, 0.72fr),
    align: (left, right, right, right, right, right, right, right, right, right),
    table.header([], [Sạch], [Trắng 10], [Trắng 0], [MS-SNSD 10], [MS-SNSD 0], [WHAM! 10], [WHAM! 0], [Nhiễu], [Tất cả]),
    [Tín hiệu nhiễu], [2,01], [2,44], [9,08], [2,87], [11,09], [2,27], [5,95], [5,62], [5,10],
    [Tăng cường], [1,97], [3,60], [16,40], [2,53], [8,05], [3,90], [4,11], [6,43], [5,79],
    [OA cố định 0,50], [2,01], [2,53], [7,41], [2,53], [9,03], [2,10], [4,37], [4,66], [4,28],
    [Conf-OA], [2,05], [2,57], [7,11], [2,53], [9,38], [2,10], [3,94], [4,60], [4,24],
    [Chuyển cứng], [2,01], [2,78], [10,02], [2,44], [8,90], [2,23], [3,98], [5,06], [4,62],
    [Chọn đầu mút ít lỗi (oracle)], [2,01], [2,27], [8,09], [2,27], [5,22], [1,88], [3,25], [3,83], [3,57],
  ),
  caption: [WER (%) trên tập test của Whisper-large-v3 theo điều kiện; "Nhiễu" gộp sáu điều kiện nhiễu, "Tất cả"
    gộp bảy điều kiện. Mỗi điều kiện có 108 câu và 2.336 từ tham chiếu.],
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
    [Chuyển cứng], [2,44], [5,65], [25,30], [3,90], [16,87], [2,44], [7,53], [10,28], [9,16],
    [Chọn đầu mút ít lỗi (oracle)], [2,05], [4,62], [25,21], [3,38], [15,50], [1,97], [7,45], [9,69], [8,60],
  ),
  caption: [WER (%) trên tập test của wav2vec2-large-960h theo điều kiện. Trọng số 0,10 thuộc lưới mở rộng
    hậu nghiệm.],
) <tab-w2v>

#figure(
  table(
    columns: (1.5fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr, 0.6fr),
    align: (left, right, right, right, right, right, right, right, right, right, right, right),
    table.header([$w$], [0], [0,05], [0,10], [0,15], [0,20], [0,25], [0,30], [0,40], [0,50], [0,75], [1]),
    [WER (%)], [16,50], [14,37], [14,17], [14,90], [15,95], [17,24], [18,85], [22,42], [26,90], [40,00], [53,75],
  ),
  caption: [WER (%) của wav2vec2 theo trọng số $w$, SRB 0 dB, 108 câu test (chạy lại).],
) <tab-w2v-grid>

#figure(
  table(
    columns: (1.5fr, 1fr, 1fr, 1.15fr, 1.1fr, 1fr, 1.15fr, 1fr),
    align: (left, right, right, right, right, right, right, right),
    table.header([Nhiễu], [Trắng 10 dB], [Trắng 0 dB], [MS-SNSD 10 dB], [MS-SNSD 0 dB], [WHAM! 10 dB], [WHAM! 0 dB], [Gộp]),
    [Whisper-large-v3], [+1,16], [+7,32], [−0,34], [−3,04], [+1,63], [−1,84], [+0,69],
    [wav2vec2-large-960h], [−5,69], [−52,14], [−2,74], [−26,58], [−2,01], [−33,18], [−17,44],
  ),
  caption: [Chênh lệch WER (điểm %) của tăng cường trừ tín hiệu nhiễu trên tập test; KTC 95% ở @se-effect và
    các bảng trong thư mục bằng chứng.],
) <tab-enh-raw>

#figure(
  image("figures/frame-level.png", width: 92%),
  caption: [WER của OA theo khung trừ phương án đối chứng (điểm %) trên 108 câu test, wav2vec2, SRB 0 dB; KTC
    95% theo người nói.],
) <frame-level>

#figure(
  table(
    columns: (1.6fr, 0.9fr, 0.9fr, 1fr, 1.05fr, 0.95fr, 1.15fr, 1fr),
    align: (left, right, right, right, right, right, right, right),
    table.header([Phương án], [Gốc], [Tăng cường], [OA cố định 0,10], [Conf-OA theo câu], [OA theo khung], [Hằng số trung bình từng câu], [Hằng số từ dev]),
    [WER (%)], [53,77], [16,48], [14,17], [15,27], [16,95], [17,74], [20,63],
  ),
  caption: [Các phương án ở @frame-level. "Hằng số trung bình từng câu" thay trọng số theo khung bằng trung
    bình của chính câu đó.],
) <tab-frame>

#heading(level: 2, numbering: none)[D. Ví dụ bản chép và trường hợp lỗi];

Các ví dụ dưới đây được chọn từ danh sách trường hợp lỗi để minh họa ba dạng sai lệch; chúng không ước
lượng tần suất. Số lỗi tính trên từ đã chuẩn hóa sau khi xử lý văn bản.

#figure(
  table(
    columns: (1.35fr, 2.4fr, 1.35fr),
    table.header([Trường hợp], [Bản chép (trích)], [Confidence và $S'$]),
    [Tăng cường làm mất tiếng nói\ WHAM! 10 dB, `3729-6852-0004`], [Gốc: "Her face was an enigma, for it inspired everyone with the warmest sympathy. …" (0 lỗi).
      Tăng cường: "Mm-hmm." (40 lỗi). Conf-OA: khôi phục bản chép của tín hiệu gốc.], [$c(y) = 0,969$; $c(hat(x)) = 0,635$; $S' = 0,604$],
    [Thay từ do artifact\ Nhiễu trắng 0 dB, `7729-102255-0003`], [Gốc: "…the numerical strength of the factions was about equal…" (2 lỗi).
      Tăng cường: "…the numerical strength of this action was without equal…" (14 lỗi). Conf-OA (5 lỗi).], [$c(y) = 0,880$; $c(hat(x)) = 0,820$; $S' = 0,518$],
    [Chép nhầm người nói nền\ MS-SNSD 0 dB, `8463-287645-0011`], [Gốc: "And I kind of just told them that we had an idea to do a 24-hour event. …" (34 lỗi).
      Tăng cường: "She was a large, tall woman. They were common white people. No reputation." (5 lỗi). Conf-OA (33 lỗi).], [$c(y) = 0,936$; $c(hat(x)) = 0,760$; $S' = 0,552$],
  ),
  caption: [Ba trường hợp lỗi của Whisper-large-v3 trên tập test. Tham chiếu của câu thứ hai là "For general service,
    therefore requiring no special effort the numerical strength of the factions was about equal while on
    extraordinary occasions the two thousand border ruffians were about equal in number…"],
) <failure-cases>

#heading(level: 2, numbering: none)[E. Ba hướng bổ trợ];

#figure(
  table(
    columns: (1.2fr, 1.65fr, 2.85fr, 1.75fr),
    table.header([Hướng], [Câu hỏi], [Kết quả chính (quan sát)], [Giới hạn]),
    [B · Mega-ASR], [Sự suy giảm âm học có báo hiệu adapter có ích không?], [Bộ định tuyến phát hiện suy giảm tốt (AUROC so với âm sạch 0,91–1,00 ở tiếng Anh, SNR $<=$ 10 dB), nhưng AUROC trên các lượt khác lỗi cho câu hỏi "adapter tốt hơn" chỉ 0,51; 0,43; 0,44 (Anh, Việt, Quan Đông); 50–75% lượt hòa. Chênh lệch "định tuyến tốt hơn luôn bật adapter" trong khai thác sơ bộ do trôi trọng số khi chuyển trong chỗ.], [912 lượt gồm nhiều biến thể của cùng câu; kết luận theo ngôn ngữ phụ thuộc corpus và chuẩn hóa số.],
    [C · PixIT], [Thông tin người nói bị mất ở đâu giữa tách cục bộ và chép có gán người nói?], [Ở vùng chồng lấn 60% và 100%, cpWER giảm từ 50,0% xuống 6,2% và từ 54,8% xuống 13,7% trên tập xác nhận 48 hỗn hợp mới, đã chốt cấu hình trước khi chấm.], [Hỗn hợp tổng hợp hai người nói sạch; checkpoint học trên AMI nên lệch miền.],
    [D · CleanMel], [Phục hồi Mel có gì hơn tái tạo waveform cho ASR?], [Với backend ESPnet REVERB (lệch miền), nhiễu môi trường 0 dB: WER 72,2% (gốc), 35,2% (Mel trực tiếp), 36,2% (qua Vocos). Với Whisper, đường qua Vocos làm tăng WER ở nhiễu trắng 0 dB từ 10,0% lên 15,9%.], [Backend chính lệch miền; VoiceBank-DEMAND chỉ có hai người nói trong mẫu đánh giá.],
  ),
  caption: [Ba hướng nghiên cứu song song trong nhóm. Mỗi dòng dùng giao thức riêng nên các con số không so sánh
    giữa các dòng. Số liệu của nhóm.],
) <side-tracks>

#heading(level: 2, numbering: none)[F. Tái lập];

Mã nguồn, manifest, bản chép và chỉ số cấp mẫu của các thí nghiệm nằm trong thư mục
`experiments/A_se_control/` của repository; ba tệp `RESULTS.md`, `followup/RESEARCH_EVIDENCE.md` và
`final_followup/EVIDENCE.md` ghi giao thức, lệnh chạy lại và nhãn bằng chứng cho từng bảng. Hình vẽ
lại trong báo cáo được tạo từ các tệp kết quả đã lưu bằng `docs/report/figures/make.py`, không chạy suy
luận mới. Phần bổ trợ của ba hướng còn lại nằm trong `experiments/B_mega_asr/`, `experiments/C_pixit/` và
`experiments/D_cleanmel/`.
