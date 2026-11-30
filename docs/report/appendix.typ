= Phụ lục

#heading(level: 2, numbering: none)[A. Bằng chứng công bố và xếp hạng nơi công bố];

Xếp hạng lấy từ ICORE 2026 (CORE Conference Rankings, ấn bản 2026). Đây là xếp hạng của hội nghị, không phải
điểm chất lượng của từng bài. Các mục xếp hạng dựa trên bản ghi trong chỉ mục tìm kiếm của cổng CORE chính thức:
#link("https://portal.core.edu.au/conf-ranks/?by=all&page=1&search=INTERSPEECH&sort=atitle&source=all")[Interspeech A],
#link("https://portal.core.edu.au/conf-ranks/?by=all&page=1&search=iclr&sort=atitle&source=all")[ICLR A\*] và
#link("https://portal.core.edu.au/conf-ranks/?by=acronym&search=EMNLP")[EMNLP A\*].
ICASSP không được gán A hay A\*: ICORE 2026 xếp nó vào
#link("https://portal.core.edu.au/conf-ranks/?by=all&page=1&search=icassp&sort=asource&source=all")[Multiconference].

#figure(
  table(
    columns: (2.2fr, 1.15fr, 0.75fr, 1.1fr, 2.6fr),
    align: (left, left, left, left, left),
    table.header([Công trình], [Nơi công bố, năm], [ICORE 2026], [Bản ghi], [Vai trò và giới hạn]),
    [Iwamoto và cộng sự, How Bad Are Artifacts? @artifacts], [Interspeech 2022], [A],
    [#link("https://www.isca-archive.org/interspeech_2022/iwamoto22_interspeech.html")[ISCA]],
    [Nền tảng của nghiên cứu này: chẩn đoán artifact và nhiễu bằng phép chiếu; phạm vi là các hệ được khảo sát.],
    [Hu và cộng sự, RobustGER @robustger], [ICLR 2024], [A\*],
    [#link("https://proceedings.iclr.cc/paper_files/paper/2024/hash/13f80f05afe56daf8b65fc4384ab6d09-Abstract-Conference.html")[ICLR]],
    [Sửa lỗi N-best có nhận biết nhiễu; phụ thuộc giả thuyết đầu vào và cần thêm mô hình và suy luận.],
    [Lin và cộng sự, DSUTA @dsuta], [EMNLP (main) 2024], [A\*],
    [#link("https://aclanthology.org/2024.emnlp-main.1116/")[ACL Anthology]],
    [Thích nghi nhanh/chậm và đặt lại động; cần cập nhật khi suy luận và có nguy cơ trôi.],
    [Wang và cộng sự, SSA @ssa], [Interspeech 2025], [A],
    [#link("https://www.isca-archive.org/interspeech_2025/wang25y_interspeech.html")[ISCA]],
    [Nhận dạng nhắm người nói, gồm nói chồng hoàn toàn; khác bài toán một người nói với nhiễu cộng.],
    [Ahn và cộng sự, HuBERT-VIC @vic], [Interspeech 2025], [A],
    [#link("https://www.isca-archive.org/interspeech_2025/ahn25_interspeech.html")[ISCA]],
    [Biểu diễn bền nhờ điều chuẩn VIC; cần huấn luyện.],
    [Kim và cộng sự, CAV2vec @cav], [ICLR 2025], [A\*],
    [#link("https://proceedings.iclr.cc/paper_files/paper/2025/hash/a452a7c6c463e4ae8fbdc614c6e983e6-Abstract-Conference.html")[ICLR]],
    [Mục tiêu từ tín hiệu sạch cho âm thanh/hình ảnh bị hỏng; cần video khi suy luận.],
    [Li và cộng sự, Conf-OA @conf], [Interspeech 2026], [A],
    [#link("https://www.isca-archive.org/interspeech_2026")[Chỉ mục ISCA], #link("https://arxiv.org/html/2602.20967v2")[arXiv v2]],
    [Bộ điều khiển OA không cần huấn luyện; giới hạn là độ tin cậy ở đầu mút và giải mã thêm. DOI 10.21437/Interspeech.2026-1096 theo chỉ mục ISCA.],
  ),
  caption: [Năm bài giai đoạn 2024–2025 (RobustGER, DSUTA, SSA, HuBERT-VIC, CAV2vec) có bản ghi kỷ yếu và
    được phân tích ở mục 3.],
) <venues>

Speech Robust Bench @speechbench là bài đánh giá (ICLR 2025, A\*), không phải phương pháp tăng cường. ClearerVoice-Studio
là bộ công cụ (có bản ghi kỷ yếu ISCA 2025), QuarkAudio là báo cáo kỹ thuật, và các mục khảo sát còn lại là tài liệu
ngữ cảnh; những mục này không được tính vào tiêu chí tối thiểu. Báo cáo không dùng phân hạng tạp chí chưa kiểm chứng.

#heading(level: 2, numbering: none)[B. Chi tiết phép phân rã và kiểm tra số học];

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
    table.header([Phạm vi], [Số mẫu], [Nhiễu dư, $w = 0$], [Artifact, $w = 0$], [Nhiễu dư, $w = "0,5"$], [Artifact, $w = "0,5"$]),
    [0 dB, tất cả], [480], [−22,03], [−13,64], [−5,46], [−19,81],
    [0 dB, không bão hòa], [428], [−21,82], [−13,50], [−5,41], [−19,56],
    [10 dB, tất cả], [480], [−26,02], [−19,82], [−14,94], [−25,86],
    [10 dB, không bão hòa], [470], [−25,99], [−19,77], [−14,93], [−25,83],
  ),
  caption: [Năng lượng trung vị của nhiễu dư và artifact so với thành phần đích (dB), MossFormerGAN, phép chiếu
    hữu hạn, 40 người nói.],
) <opd-levels>

_Bão hòa._ Số mẫu có biên độ $|y| >= "0,9999"$ là 4/160 (trắng), 7/160 (WHAM!) và 41/160 (MS-SNSD) ở 0 dB.
Với các mẫu không bão hòa, SNR đo được nằm trong ±0,001 dB; với MS-SNSD, sai số lên tới +1,99 dB. Phần dư
$y - s$ của mẫu bị cắt chứa thêm sai số bão hòa nên chỉ là phần dư lưu trữ, không phải nhiễu vật lý thuần;
các phép phân rã chính vì vậy dùng 428/480 mẫu không bão hòa ở 0 dB.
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
    bình của chính câu đó. Hằng số dev của lần chạy này là 0,34652.],
) <tab-frame>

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

Bảng gồm hai corpus, SRB và VIVOS. Thành phần đích riêng có lỗi thấp nhất ở ba hàng.
Ở VIVOS–RIRS, đích đạt 8,61% và đích cộng artifact đã hạ xuống mức năng lượng nhiễu dư đạt 8,44%.
Với wav2vec2 trên SRB, chênh lệch ở mức năng lượng cao là +6,68 pp [5,21; 8,24].
Ở mức cao trên VIVOS, chênh lệch là +8,78 pp [5,70; 12,12] với nhiễu trắng và +1,19 pp [−0,59; 3,05] với RIRS.
Ở mức thấp trên VIVOS–RIRS, chênh lệch là −0,60 pp [−1,19; −0,04].
Chiều và độ lớn của hiệu vì vậy
phụ thuộc loại nhiễu và mức năng lượng; các so sánh giữa bộ nhận dạng không tách được vai trò của mô hình.

#figure(
  image("figures/dsa-exact.png", width: 100%),
  caption: [DSA đã hiệu chỉnh: chênh lệch WER (SRB) hoặc tỷ lệ lỗi token (VIVOS) so với giải mã riêng thành phần đích $t$, tính theo pp, với
    KTC 95% ghép cặp theo người nói. A là artifact, N là nhiễu dư; "cùng mức A" và "cùng mức N" là các
    đối chứng cân bằng năng lượng. SRB gồm 428 trường hợp 0 dB không bão hòa của 40 người nói; VIVOS gồm
    208 trường hợp nhiễu cộng của 19 người nói (gồm cả dev và test). Hình của nhóm.],
) <dsa-exact>

#figure(
  table(
    columns: (2.1fr, 0.7fr, 1fr, 0.9fr, 1fr, 1fr, 0.9fr, 1fr),
    align: (left, right, right, right, right, right, right, right),
    table.header([Nhóm], [Lượt], [Từ tham chiếu], [Gốc], [Tăng cường], [OA cố định], [Conf-OA], [Chuyển cứng]),
    [Confidence chọn ít lỗi hơn], [113], [2.617], [11,62], [14,64], [6,69], [6,30], [6,50],
    [Confidence chọn nhiều lỗi hơn], [54], [1.214], [19,03], [13,67], [16,64], [16,72], [24,14],
    [Hai đầu bằng nhau], [157], [3.177], [3,78], [3,78], [3,31], [3,31], [3,78],
  ),
  caption: [WER % theo nhóm xếp hạng của confidence, SRB 0 dB, 108 câu test, Whisper-large-v3 (chạy lại, phân
    nhóm hậu nghiệm).],
) <rank-strata>

#heading(level: 2, numbering: none)[D. Ví dụ bản chép và trường hợp lỗi];

Các ví dụ dưới đây được chọn từ danh sách trường hợp lỗi để minh họa ba dạng sai lệch; chúng không ước
lượng tần suất. Số lỗi tính trên từ đã chuẩn hóa sau khi xử lý văn bản.

#figure(
  table(
    columns: (1.35fr, 2.4fr, 1.35fr),
    table.header([Trường hợp], [Bản chép (trích)], [Confidence và $S'$]),
    [Tăng cường làm mất tiếng nói\ WHAM! 10 dB, `3729-6852-0004`], [Gốc: "Her face was an enigma, for it inspired everyone with the warmest sympathy. …" (0 lỗi).
      Tăng cường: "Mm-hmm." (40 lỗi). Conf-OA: khôi phục bản chép của tín hiệu gốc.], [$c(y) = "0,969"$; $c(hat(x)) = "0,635"$; $S' = "0,604"$],
    [Nhiều từ thay đổi sau tăng cường\ Nhiễu trắng 0 dB, `7729-102255-0003`], [Gốc: "…the numerical strength of the factions was about equal…" (2 lỗi).
      Tăng cường: "…the numerical strength of this action was without equal…" (14 lỗi). Conf-OA (5 lỗi).], [$c(y) = "0,880"$; $c(hat(x)) = "0,820"$; $S' = "0,518"$],
    [Chép nhầm người nói nền\ MS-SNSD 0 dB, `8463-287645-0011`], [Gốc: "And I kind of just told them that we had an idea to do a 24-hour event. …" (34 lỗi).
      Tăng cường: "She was a large, tall woman. They were common white people. No reputation." (5 lỗi). Conf-OA (33 lỗi).], [$c(y) = "0,936"$; $c(hat(x)) = "0,760"$; $S' = "0,552"$],
  ),
  caption: [Ba trường hợp minh họa của Whisper-large-v3, chọn từ 160 câu SRB của lần chạy gốc. Tham chiếu của câu thứ hai là "For general service,
    therefore requiring no special effort the numerical strength of the factions was about equal while on
    extraordinary occasions the two thousand border ruffians were about equal in number…"],
) <failure-cases>

#heading(level: 2, numbering: none)[E. Ba hướng bổ trợ];

#figure(
  table(
    columns: (1.2fr, 1.65fr, 2.85fr, 1.75fr),
    table.header([Hướng], [Câu hỏi], [Kết quả chính (quan sát)], [Giới hạn]),
    [B · Mega-ASR], [Sự suy giảm âm học có báo hiệu adapter có ích không?], [Bộ định tuyến phát hiện suy giảm tốt (AUROC so với âm sạch 0,91–1,00 ở tiếng Anh, SNR $<=$ 10 dB), nhưng AUROC trên các lượt khác lỗi cho câu hỏi "adapter tốt hơn" chỉ 0,51; 0,43; 0,44 (tiếng Anh, tiếng Việt, tiếng Quan thoại); 50–75% lượt hòa (số lỗi bằng nhau). Chênh lệch giữa định tuyến và chọn nhánh ngoại tuyến trong lần chạy sơ bộ được giải thích bằng trôi trọng số khi chuyển LoRA tại chỗ; chênh lệch biến mất khi khôi phục trọng số chính xác.], [912 lượt gồm nhiều biến thể của cùng câu; kết luận theo ngôn ngữ phụ thuộc corpus và chuẩn hóa số.],
    [C · PixIT], [Thông tin người nói bị mất ở đâu giữa tách cục bộ và chép có gán người nói?], [Ở vùng chồng lấn 60% và 100%, cpWER giảm từ 50,0% xuống 6,2% và từ 54,8% xuống 13,7% trên tập xác nhận 48 hỗn hợp mới, đã chốt cấu hình trước khi chấm.], [Hỗn hợp tổng hợp hai người nói sạch; checkpoint học trên AMI nên lệch miền.],
    [D · CleanMel], [Phục hồi Mel có gì hơn tái tạo waveform cho ASR?], [Với backend ESPnet REVERB (lệch miền), nhiễu môi trường 0 dB: WER 72,2% (gốc), 35,2% (Mel trực tiếp), 36,2% (qua Vocos). Với Whisper, đường qua Vocos làm tăng WER ở nhiễu trắng 0 dB từ 10,0% lên 15,9%.], [Backend chính lệch miền; VoiceBank-DEMAND chỉ có hai người nói trong mẫu đánh giá.],
  ),
  caption: [Ba hướng nghiên cứu song song trong nhóm. Mỗi dòng dùng giao thức riêng nên các con số không so sánh
    giữa các dòng. Số liệu của nhóm.],
) <side-tracks>

#heading(level: 2, numbering: none)[F. Tái lập];

Mã và hồ sơ kết quả được quản lý phiên bản trong `experiments/A_se_control/`. Bảng chính thức
nằm ở `RESULTS.md`; các chẩn đoán và phép chuyển điều kiện nằm trong `followup/RESEARCH_EVIDENCE.md`
và `final_followup/EVIDENCE.md`, với cấu hình và đường dẫn ở `final_followup/RERUN.md`.
Hình trong báo cáo dùng dữ liệu đã lưu và có phiên bản Git LFS. Mã dựng hình nằm ở
`docs/report/figures/`.

Manifest, bộ nhớ đệm, đầu ra theo mẫu và WAV nằm trong `data/` cục bộ. Gradio đọc gói
`data/demo/` (manifest, bản chép, PNG và WAV) qua `demo/app.py`. Có thể đóng gói lại từ cache
sẵn có bằng `demo/prepare.py`; hướng dẫn ở `demo/README.md`. Mã và kết quả B, C, D nằm ở các
thư mục `experiments/B_mega_asr/`, `experiments/C_pixit/` và `experiments/D_cleanmel/`.

#heading(level: 2, numbering: none)[G. Thước đo hội thoại và độ tách tín hiệu];

Theo Tawara và cộng sự (§3.1), chỉ số trên hoặc dưới $"ov"$ chỉ vùng nói chồng, còn $"norm"$
chỉ cách chuẩn hóa theo số từ của vùng. Gọi $E^"ov"$ là số lỗi từ quy vào vùng nói chồng và
$N_"ref"^"ov"$ là số từ tham chiếu trong vùng đó. Với $N_"ref"$ đã định nghĩa ở @wer-definition,
hai tỷ lệ có ý nghĩa khác nhau:

$ "tcpWER"_"ov" = E^"ov" / N_"ref", quad
  "tcpWER"_"ov"^"norm" = E^"ov" / N_"ref"^"ov". $

Vế đầu đo đóng góp vào lỗi toàn cục, vế sau đo độ khó riêng vùng nói chồng
(khi vùng này có từ tham chiếu). Việc quy lỗi vào vùng dựa trên căn chỉnh từ của tcpWER. @who

tcpSemER (time-constrained minimum permutation semantic error rate) tính sai số cho từng cặp đoạn
đã căn chỉnh: một trừ độ tương tự cosine của embedding câu, nhân số từ tham chiếu.
Đoạn chèn hoặc xóa toàn bộ nhận sai số bằng số từ ở phía hiện diện. Tổng sai số chia cho
$N_"ref"$ (phương trình 2 của @who). Chỉ số phụ thuộc sentence encoder; khi áp dụng tiếng Việt,
cần đánh giá độ nhạy với phủ định, số và tên riêng.

Theo Le Roux và cộng sự (§2.3, phương trình 4–5), xét hai vector mẫu cùng độ dài:
$bold(s)$ là nguồn đích tham chiếu khác vector không (các mẫu của tín hiệu đích),
$hat(bold(s))$ là vector ước lượng. Gọi $alpha$ là hệ số chiếu tối ưu,
$bold(e)_"target"$ là thành phần chiếu và $bold(e)_"res"$ là phần dư.
$norm(bold(s))$ là chuẩn Euclid của $bold(s)$; chỉ số trên $"T"$ biểu thị phép chuyển vị.
Các chỉ số dưới $"target"$ và $"res"$ lần lượt chỉ thành phần đích và phần dư.

$ alpha = (hat(bold(s))^"T" bold(s)) / norm(bold(s))^2, quad
  bold(e)_"target" = alpha bold(s). $

$ bold(e)_"res" = hat(bold(s)) - bold(e)_"target". $

$ "SI-SDR" = 10 log_10 (norm(bold(e)_"target")^2 / norm(bold(e)_"res")^2) . $ <sisdr-definition>

SI-SDR ở @sisdr-definition tính theo dB. Quy ước trừ trung bình, căn chỉnh và xử lý nguồn im lặng
ảnh hưởng phép đo và phải được xác định trong giao thức thực nghiệm.
SI-SDRi là chênh lệch SI-SDR sau và trước xử lý trên cùng tham chiếu.
STOI (short-time objective intelligibility) ước lượng độ dễ hiểu; PESQ và DNSMOS phản ánh chất lượng cảm nhận (DNSMOS không cần nguồn sạch).
Các chỉ số này giúp chẩn đoán nhưng không thay thế WER/CER. @sisdr @clearer @multidecouple
