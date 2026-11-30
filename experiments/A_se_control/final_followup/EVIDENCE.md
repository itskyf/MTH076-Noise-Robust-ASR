# Track A · Nghiên cứu bổ sung cuối cùng

30/11/2026, GMT+7. [Kế hoạch đã chốt trước giải mã](PLAN.md) · [Kết quả chính và kiểm toán DSA](../followup/RESEARCH_EVIDENCE.md) · [So sánh tiếng Anh chính thức](../RESULTS.md#4-fusion-comparison-on-held-out-test-experiment-1)

## Kiểm tra chuyển miền trên tiếng nói thu trong nhiễu thực

**Quan sát, mô tả ghép cặp.** CHiME-6 eval S01 và S21, 75 lượt lời, 946 từ, 250,66 giây, 8 người nói trong **2 phiên độc lập**. Đây là hội thoại tự nhiên trong bữa ăn tại nhà, thu qua Kinect đã đồng bộ. Dùng kênh 1 của mảng tham chiếu đã quy định cho từng phiên/phòng, cắt theo mốc thủ công trong JSON và chấm với bản chép chính thức. Loại đoạn có người nói khác trong vùng ±250 ms, độ dài ngoài 2–12 s hoặc có từ không nghe rõ. Giữ tối đa bốn lượt mỗi người nói/phòng bằng seed 20261130. Giữ nguyên các ca đã chốt và đạt 75/75 ở cả bốn điều kiện. [Nguồn CHiME-6](https://arxiv.org/html/2004.09249#S2) · [Định nghĩa JSON và mảng tham chiếu](https://chimechallenge.github.io/chime6/track1_data.html#Transcriptions) · [Bản dữ liệu CC BY 4.0 đã chốt](https://huggingface.co/datasets/chimechallenge/chime6/tree/efe5ac217c6d630ecd9cb94786baa8cd355cce4b)

MossFormerGAN và Whisper-large-v3 HF BF16 với thiết lập trước đây, ép tiếng Anh, greedy, không timestamp, batch 8 theo phòng. Dùng cùng waveform đầu vào và giữ nguyên mức waveform tương đối khi trộn. Lag tương quan chéo bằng 0 ở 75/75 cặp. Hệ số .50 lấy nguyên từ dev tiếng Anh ban đầu. Conf-OA tính lại độ tin cậy từ hai đầu mút rồi giải mã hỗn hợp mới. Không dùng ca CHiME-6 để chọn hệ số. Bảng theo phòng giữ riêng các mảng/điều kiện thu. Phòng là nhãn vị trí của người nói và có thể đồng biến với khoảng cách, vang và hoạt động nền.

| WER % (số phép sửa) | Lượt / từ | Tín hiệu gốc | SE | OA cố định .50 | Conf-OA |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bếp | 25 / 298 | 33,89 (101) | 50,67 (151) | 30,87 (92) | 31,54 (94) |
| Phòng ăn | 26 / 413 | 21,55 (89) | 21,55 (89) | 17,43 (72) | 16,95 (70) |
| Phòng khách | 24 / 235 | 28,94 (68) | 34,89 (82) | 23,83 (56) | 23,40 (55) |

| Phiên · phòng | Lượt / từ | Gốc % | SE − gốc, điểm % | .50 − gốc, điểm % | Conf − .50, điểm % |
| --- | ---: | ---: | ---: | ---: | ---: |
| S01 · bếp | 11 / 122 | 37,70 | +20,49 | −0,82 | −1,64 |
| S21 · bếp | 14 / 176 | 31,25 | +14,20 | −4,55 | +2,27 |
| S01 · phòng ăn | 14 / 216 | 16,20 | +0,46 | −6,02 | +0,93 |
| S21 · phòng ăn | 12 / 197 | 27,41 | −0,51 | −2,03 | −2,03 |
| S01 · phòng khách | 8 / 87 | 18,39 | +12,64 | −4,60 | −1,15 |
| S21 · phòng khách | 16 / 148 | 35,14 | +2,03 | −5,41 | 0,00 |

OA cố định .50 và Conf-OA đều giảm WER so với tín hiệu gốc trong cả sáu ô phiên–phòng. Thứ tự giữa hai cách trộn thay đổi theo ô. SE riêng gây hại rõ nhất về mặt mô tả tại bếp, với WER tăng 14,20 và 20,49 điểm ở hai nhà. Tính theo lượt, .50 giảm/tăng/giữ nguyên số lỗi ở 5/3/17 ca bếp, 10/1/15 ca phòng ăn và 6/3/15 ca phòng khách. Kết quả cho thấy hệ số .50 có thể chuyển sang một môi trường thu thực cụ thể. Hai phiên có quá ít cụm để suy rộng hoặc ước lượng KTC tin cậy. Dữ liệu đã cắt theo nhãn thời gian, ưu tiên lượt không chồng tiếng đã chú thích và không có cặp tham chiếu sạch–nhiễu vật lý. Vì vậy bảng đo WER đoạn đơn, với OPD/DSA vẫn dựa trên thí nghiệm kiểm soát trước đó. [Hình PDF](figures/real_noise_transfer.png) · [PNG](figures/real_noise_transfer.png)

**Lựa chọn nguồn.** Kiểm tra cả ID CHiME-6, phiên và bí danh mảng/người nói trong JSON/JSONL dự án hiện có, gồm dữ liệu của B và D. Không tìm thấy ứng viên trùng. Shard công khai `real_noise` của Voices-in-the-Wild-Bench có 75 dòng tiếng Anh và 75 dòng tiếng Trung. Bài báo mô tả nguồn internet và người tham gia ở cấp bộ dữ liệu. Shard thiếu thông tin đối chiếu văn bản gốc, người nói, cách thu hoặc cách thêm nhiễu cho từng dòng tiếng Anh, và thẻ bộ dữ liệu thiếu trường giấy phép. Dùng CHiME-6 vì có hồ sơ thu, bản chép, phiên và giấy phép rõ ràng. Audio CHiME-4 chuẩn nằm trong gói LDC, còn VoiceBank-DEMAND có nhiễu trộn. Các kết quả CHiME-3 của Ochiai và CHiME-4 của Li là kết quả bài báo với hệ thống/chia tập khác. [Mega-ASR §3.3](https://arxiv.org/html/2605.19833#S3.SS3) · [VitW dataset card](https://huggingface.co/datasets/zhifeixie/Voices-in-the-Wild-Bench) · [CHiME-4 audio](https://www.chimechallenge.org/challenges/chime4/data) · [Ochiai et al., §VIII-C](https://arxiv.org/html/2404.14860#S8.SS3) · [Li et al., §3.1](https://arxiv.org/html/2602.20967v2#S3.SS1)

## OA theo khung trên wav2vec2

**Quan sát, giải mã lại tập tiếng Anh SRB 0 dB.** 108 câu của 27 người nói test, mỗi câu lặp lại với 3 nhiễu. Mỗi điều kiện có 2.336 từ tham chiếu. WER gộp dùng tổng số phép sửa chia tổng số từ. KTC 95% ghép cặp dùng 10.000 lần lấy mẫu lại theo người nói, giữ cả ba nhiễu của cùng câu trong mỗi cụm. Cố định tất cả đầu vào và cách giải mã CTC greedy FP32, batch 1.

| WER % | Tín hiệu gốc | SE | OA cố định .10 | Conf-OA theo câu | OA theo khung | Hằng số theo câu bằng trung bình khung | Hằng số từ dev |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Nhiễu trắng | 77,61 | 25,56 | 19,61 | 20,16 | 23,93 | 24,74 | 30,86 |
| WHAM! | 40,75 | 7,53 | 6,98 | 8,43 | 9,20 | 10,10 | 10,87 |
| MS-SNSD | 42,94 | 16,35 | 15,92 | 17,21 | 17,72 | 18,36 | 20,16 |
| Gộp, 7.008 từ | 53,77 | 16,48 | 14,17 | 15,27 | 16,95 | 17,74 | 20,63 |
| Số phép sửa gộp | 3.768 | 1.155 | 993 | 1.070 | 1.188 | 1.243 | 1.446 |

| Chênh lệch WER gộp | Điểm % [KTC 95%] |
| --- | ---: |
| OA theo khung − Conf-OA theo câu | +1,68 [0,70; 2,83] |
| OA theo khung − OA cố định .10 | +2,78 [1,80; 3,95] |
| OA theo khung − hằng số bằng trung bình khung của từng câu | −0,78 [−1,82; +0,23] |
| OA theo khung − hằng số từ dev | −3,68 [−5,12; −2,22] |

So với Conf-OA theo câu, OA theo khung giữ nhiều tín hiệu gốc hơn (trung vị hệ số trung bình trong câu .337 so với .228). Hằng số chung .34652 được tính trên 156 lượt dev từ 13 người nói. Sau khi giữ cùng trung bình trong **từng câu**, lợi ích của thay đổi hệ số theo thời gian còn chưa rõ. So với Conf-OA theo câu, phần tăng lỗi chủ yếu đến từ nhiễu trắng (+3,77 điểm [1,75; 6,03]). Kết quả này ủng hộ việc kiểm soát mức trộn nền trước khi tăng độ phân giải thời gian. [Hình PDF](figures/frame_replay.png) · [PNG](figures/frame_replay.png)

**Kiểm toán ánh xạ.** Đọc trực tiếp 7 lớp tích chập hợp lệ của mô hình đã nạp. Kernel [10,3,3,3,3,2,2], stride [5,2,2,2,2,2,2], padding 0, dilation 1, không adapter. Bước là 320 mẫu (20 ms), trường tiếp nhận tích chập là 400 mẫu (25 ms). Với tín hiệu dài (N), thực tế kiểm được (1+lfloor(N-400)/320
floor) logit trên từng đầu mút. Khung (t) phủ ([320t,320t+399]), tâm (199{,}5+320t). Gán mẫu theo tâm gần nhất, đổi từ khung 0 sang khung 1 tại mẫu 360, kéo dài hai hệ số biên đến đầu và cuối tín hiệu. Kiểm thử ranh giới dùng hai khung trên 720 mẫu. Mô hình dùng ngữ cảnh Transformer và chuẩn hóa toàn câu nên trường tiếp nhận trên chỉ mô tả tầng tích chập. Hai đầu mút đều đồng độ dài, lag tương quan chéo đã ghi bằng 0 cho cả 324 lượt test. Giữ công thức Tsallis-exp (q=.33) và tỉ số Eq. (3) cho từng khung, kể cả blank. Spike trước đặt ranh giới đầu tại mẫu 320. Li §2.3 quy định hệ số theo khung nhưng chưa quy định cách xử lý tâm và biên ở cấp mẫu. [Code](frame.py) · [Li et al., §2.3 và §4.3, Bảng 4](https://arxiv.org/html/2602.20967v2#S2.SS3)

**Kết quả bài báo.** Li et al. báo WER OA theo câu/theo khung 24,03/25,30% trên CHiME-4 real với GR-KAN MP-SENet và 35,84/37,76% với Demucs. Li et al. giả thuyết việc đổi hệ số giữa các khung làm gián đoạn tính liên tục. Thí nghiệm của nhóm dùng MossFormerGAN và SRB, bổ sung hai đối chứng về hệ số trung bình. So sánh ghép cặp ở cùng mức trộn trung bình chưa cho thấy biến thiên giữa khung gây hại trong thiết lập này. So với lần chạy CTC trước, 480/480 hash đầu vào gốc, SE và fixed giống nhau. Bản chép chuẩn hóa giống tương ứng 453, 473 và 479/480. Trọng số Conf-OA sai khác tuyệt đối trung bình .00035 và tối đa .01133, nên hash tín hiệu trộn thay đổi. Bản chép giống 468/480. Dùng các lần giải mã mới cùng thiết lập RTX 4090 trong bảng này. Chênh lệch nhỏ với checkpoint và phiên bản thư viện giống nhau không xác định được cơ chế sai khác số học. [Bảng 4](https://arxiv.org/html/2602.20967v2#S4.SS3)

## Độ nhạy với cấu hình giải mã Whisper

**Quan sát, giải mã lại VIVOS test.** 84 câu, 14 người nói, 168 lượt nhiễu trắng/RIRS 0 dB, 960 token tham chiếu mỗi nhiễu. Token ở đây tách theo khoảng trắng. Tất cả các phương án trong mỗi hàng dùng cùng bộ giải mã. Ba đầu vào gốc, SE, fixed .50 có cùng hash giữa hai cấu hình trên cả 168 lượt. Mỗi cấu hình tính lại trọng số và giải mã riêng waveform của Conf-OA.

| Tỷ lệ lỗi token % | Tín hiệu gốc | SE | OA cố định .50 | Conf-OA |
| --- | ---: | ---: | ---: | ---: |
| Native FP16, nhiễu trắng | 20,42 | 25,52 | 15,52 | 15,42 |
| Native FP16, RIRS | 13,33 | 10,94 | 10,42 | 10,42 |
| Native FP16, gộp | 16,88 (324) | 18,23 (350) | 12,97 (249) | 12,92 (248) |
| HF BF16 trước đó, gộp | 16,30 (313) | 18,07 (347) | 14,27 (274) | 13,80 (265) |

Native Conf-OA trừ fixed là **−0,05 điểm [−0,34; +0,20]**, tương ứng một phép sửa trên 1.920 token. Với HF BF16, chênh lệch là −0,47 điểm [−0,88; −0,05]. Tương tác ghép cặp ((Conf-fixed)_{native}-(Conf-fixed)_{HF}) là **+0,42 điểm [0,10; 0,77]**. KTC 95% bootstrap theo người nói, 10.000 lần. CER native Conf-OA trừ fixed là +0,01 điểm [−0,12; +0,13]. Fixed .50 giảm lỗi so với tín hiệu gốc cả ở native (−3,91 điểm [−5,74; −2,35]) và ở thử nghiệm HF trước đó. Tăng cường riêng ở native làm tăng lỗi với nhiễu trắng (+5,10 điểm [1,33; 8,66]) và giảm lỗi với nhiễu điểm RIRS (−2,40 điểm [−4,55; −0,51]).

**Cách đo.** Native FP16, batch 1, ép tiếng Việt, `transcribe` với timestamps, ngưỡng no-speech .6, logprob −1.0, compression 2.4 và dãy nhiệt độ 0/.2/.4/.6/.8/1.0. Eq. (4) dùng (sum_k T_kexp(ar{ell}_k)/sum_k T_k), (T_k) là số token của segment trả về, gồm token timestamp. Logprob của nhiều segment trong một cửa sổ có thể được chia sẻ. Cả 672 lần giải mã native dùng một cửa sổ, nhiệt độ 0, không fallback và không bỏ cửa sổ do ngưỡng no-speech. Có 26 đầu vào sinh nhiều segment. Số token trung vị 21 ở cả bốn phương án. Median của hệ số Conf-OA là .5002 native và .4945 HF. Khớp bản chép đã chuẩn hóa trên 119/168 đầu vào gốc, 121/168 SE và 124/168 fixed. Native hoàn thành 168 lượt sau 501,7 giây giải mã và 505,1 giây nếu tính cả bước hash checkpoint cuối. Có chồng lấn với CTC và CHiME-6. HF dùng batch 8, BF16, không timestamp, greedy qua EOT. Hiệu ứng quan sát thuộc về cả cấu hình giải mã, chưa tách riêng vai trò timestamp, precision, xử lý token, batch hay phần cứng. Bài báo không định danh đủ tuỳ chọn để tái lập native chính xác. [Li et al., §2.1 Eq. (4)](https://arxiv.org/html/2602.20967v2#S2.SS1) · [Native Whisper phiên bản đã chốt](https://github.com/openai/whisper/blob/31243bad24cc746f07d4c8bfdd2d974872cb1803/whisper/transcribe.py) · [Code](native.py)

## Hàm ý cho báo cáo và phần trình bày

- Giữ nghiên cứu chính làm trục. Trên SRB, hiệu ứng SE đổi dấu giữa nhiễu trắng và WHAM; DSA đã kiểm toán tách mức năng lượng, thành phần nhiễu dư và artifact. Nguồn cho cơ chế, benchmark, OA cố định và Conf-OA lần lượt là phần kiểm toán, SRB, Ochiai và Li. [Bằng chứng đã sửa](../followup/RESEARCH_EVIDENCE.md) · [SRB, ICLR 2025](https://proceedings.iclr.cc/paper_files/paper/2025/hash/605e02ae04cba1ebf6a08206299e76b9-Abstract-Conference.html) · [Ochiai et al.](https://arxiv.org/html/2404.14860) · [Li et al.](https://arxiv.org/html/2602.20967v2)
- Dùng CHiME-6 làm kiểm tra ngoài miền có phạm vi hẹp và CTC để phân tích riêng mức trộn trung bình với biến thiên theo khung. Native VIVOS cho thấy lợi ích biên của Conf-OA thay đổi theo cấu hình trong khi fixed giảm lỗi ở cả hai cấu hình. Tách rõ bằng chứng mới CHiME-6 khỏi hai lần giải mã lại.
- Đề xuất thực tế là chọn một (w) cố định trên dev tách nhóm theo bộ tăng cường, ASR và miền dự kiến, rồi khoá trước test. RTF đầy đủ đã đo trên VIVOS dev là .130 fixed và .310 Conf-OA. Nếu nghiên cứu tiếp một bộ điều khiển thích ứng, dự đoán **lợi ích sau trộn** trên dev, so với fixed đã hiệu chỉnh, và xác nhận trên nhiều phiên thu thực hơn. Đó là giả thuyết cho bước tiếp theo. OA cố định đã được công bố. Đóng góp của nhóm là phép so sánh có đối chứng, giải thích cơ chế và đánh đổi sai số–chi phí. [Thời gian và demo VIVOS](../followup/RESEARCH_EVIDENCE.md#runtime-check) · [Demo offline](../followup/VIVOS_DEMO.md)
- Cho bài nói khoảng 15 phút, dành 3 phút cho khảo sát phổ rộng, 3 phút cho DSA, 4 phút cho đối chứng trọng số và chuyển miền, 3 phút cho demo, 2 phút cho đề xuất/giới hạn. Ngoài hai bài về OA, năm bài có kỷ yếu chính thức giúp giữ chiều rộng của khảo sát. SRB cung cấp benchmark, R-Spin học biểu diễn bất biến với nhiễu/người nói, continual test-time adaptation hiệu chỉnh khi triển khai, RobustGER sửa lỗi từ N-best, Whisper-Flamingo thêm tín hiệu hình ảnh. [SRB, ICLR 2025](https://proceedings.iclr.cc/paper_files/paper/2025/hash/605e02ae04cba1ebf6a08206299e76b9-Abstract-Conference.html) · [R-Spin, NAACL 2024](https://aclanthology.org/2024.naacl-long.36/) · [Continual TTA, EMNLP 2024](https://aclanthology.org/2024.emnlp-main.1116/) · [RobustGER, ICLR 2024](https://proceedings.iclr.cc/paper_files/paper/2024/hash/13f80f05afe56daf8b65fc4384ab6d09-Abstract-Conference.html) · [Whisper-Flamingo, Interspeech 2024](https://www.isca-archive.org/interspeech_2024/rouditchenko24_interspeech.html)

## Chi phí và kiểm tra

Chạy trên duy nhất RTX 4090 24 GB, instance 63301169 với đĩa 28 GB. Giá GPU và lưu trữ tối đa cùng lúc $0,38363/giờ. Mức bộ nhớ lấy mẫu cao nhất 21.473/24.564 MiB khi chạy đồng thời. CUDA cấp phát đỉnh lần lượt 1,45 GiB cho CTC, 8,75 GiB cho Whisper native và 6,89 GiB cho Whisper HF trên CHiME-6. CTC hoàn tất giải mã trong 101,5 s; HF CHiME-6 83,2 s sau khi nạp, gồm bốn lần nhận dạng mỗi đầu vào, và SE khoảng 19 s kể cả nạp. Các thời gian có một phần chạy đồng thời. GPU cục bộ dành cho C.

Provider ghi **$1,229** gồm GPU $0,083, đĩa $0,003, 21,2 GB tải vào $1,131 và 0,2 GB tải ra $0,012. Phần lớn chi phí đến từ tải dữ liệu và mô hình. Số dư ghi nhận từ $6,54496 xuống $5,31684. Xác nhận SHA-256 cho 167 tệp xuất và 75/75 cặp audio gốc/SE. Hủy instance lúc **17:05:11 +07**, API trả về **0 instance, 0 volume**. Đã xóa khóa SSH tạm thời. Các log, checkpoint hashes và audio đã chọn nằm trong đường dẫn ignored.

[Lệnh chạy lại và đường dẫn hiện vật](RERUN.md)
