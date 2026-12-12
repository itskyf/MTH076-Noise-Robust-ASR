# Đối chiếu bằng chứng A–D

Ngày 30/11/2026, 17:08 GMT+7. A, B, C và D đã có báo cáo kết quả chính và các phép kiểm tra bổ sung
của A đã hoàn tất. Bảng dùng để đối chiếu bằng chứng trước khi chốt hướng của báo cáo.
Mỗi dòng dùng giao thức riêng, nên mức giảm lỗi chỉ so được giữa các cấu hình trong dòng.
Các điểm chính đã được tính lại từ bản chép hoặc số lỗi lưu ở cấp mẫu.

| Nhánh | Đối chứng và kết quả quan sát | Khả năng demo và phân tích sâu | Giới hạn |
| --- | --- | --- | --- |
| **A · Conf-OA** | Speech Robust Bench, 108 câu thử từ 27 người nói, mỗi câu có 7 điều kiện. Với Whisper-large-v3 và MossFormerGAN, WER gộp của âm thô, âm đã phục hồi, trộn đều và Conf-OA lần lượt là 5,10%, 5,79%, 4,28% và 4,24%. Chênh lệch Conf-OA trừ trộn đều là −0,04 điểm, KTC 95% [−0,16 đến +0,07]. Với wav2vec2, Conf-OA giảm 0,53 điểm so với âm phục hồi nhưng cao hơn 0,58 điểm so với trọng số cố định 0,10 chọn trên lưới mở rộng hậu nghiệm. | Có demo VIVOS cho âm thô, âm phục hồi và âm trộn. Các đối chứng trọng số cố định, chuyển cứng và trộn theo khung kiểm tra đóng góp của điểm tin cậy. Phân rã tín hiệu ghép mức năng lượng giúp xét riêng nhiễu dư và sai lệch do bộ lọc. | Kết quả chính dùng tiếng đọc pha nhiễu. Phân tích phân rã ưu tiên mẫu SRB không clipping. Đối chứng trộn theo khung chạy lại trên cùng tập tiếng Anh ở 0 dB. |
| **B · Mega-ASR** | 912 lượt từ LibriSpeech, FLEURS tiếng Việt và Voices-in-the-Wild-Bench. Trên các lượt mà hai nhánh khác điểm, AUROC của xác suất suy giảm khi dự đoán lợi ích LoRA là 0,51 / 0,43 / 0,44 ở tiếng Anh / Việt / Quan thoại. Khoảng 50–75% lượt có hai nhánh bằng điểm. Khi khôi phục chính xác trọng số sau mỗi lần chuyển, chênh bản chép giữa định tuyến trực tiếp và chọn lại ngoại tuyến biến mất trên 224 lượt thăm dò. | Có thể demo hai bản chép cùng điểm router trên FLEURS hoặc phát lại ví dụ chuyển trọng số. Phân tách hai câu hỏi có đối chứng riêng về chất lượng định tuyến và làm tròn BF16. | 912 lượt gồm nhiều biến thể trên cùng câu. Kết luận theo ngôn ngữ chịu ảnh hưởng của corpus và chuẩn hóa số. Phân tích nhóm chứa chữ số thực hiện sau khi xem kết quả. |
| **C · PixIT** | Giữ Whisper-large-v3 cố định trên SparseLibriMix. Ở tập xác nhận gồm 48 hỗn hợp mới, cpWER gộp 36,1% → 14,5% khi tính cả frame nói chồng trong lọc embedding và trích embedding trên nguồn đã tách. Chênh mặc định trừ biến thể là 21,6 điểm, KTC 95% [15,2 đến 28,2]. Trên VIVOS, cpWER giảm từ 80,5% xuống 41,0% ở 16 hỗn hợp chồng lấn cao và tăng từ 40,1% lên 59,0% ở 16 hỗn hợp không chồng lấn. | Có thể nghe luồng mặc định gộp hai nguồn kèm luồng toàn số 0 rồi đối chiếu với các luồng sau sửa. Đối chứng chỉ đổi bộ lọc, chỉ đổi nguồn embedding và oracle gán người giúp định vị lỗi ở bước phân cụm. | Cấu hình được chọn sau khi xem chẩn đoán của tập chính. Tập xác nhận có câu nguồn mới và người nói có thể lặp. VIVOS chỉ có tám cặp người nói độc lập nên dùng chênh lệch mô tả. Thử nhiễu RIRS 0 và +5 dB chạy lại trên các hỗn hợp tiếng Anh đã khảo sát. |
| **D · CleanMel** | Tập LibriSpeech hoàn chỉnh có 84 câu từ 28 người nói ở mỗi điều kiện. Ở nhiễu môi trường 0 dB, ESPnet REVERB cho WER 72,2% với âm thô, 35,2% với Mel phục hồi trực tiếp và 36,2% qua Vocos. Vocos trừ Mel là +1,1 điểm, KTC 95% [−0,4 đến +2,5]. Với Whisper, đường qua Vocos làm WER ở nhiễu Gaussian 0 dB tăng từ 10,0% lên 15,9%. | Có thể nghe sóng âm trước và sau Vocos và xem phổ cho đường Mel. Có đối chứng sàn log-Mel, bộ trích đặc trưng và tái tạo trên âm sạch, cùng các biến thể map/mask và kích cỡ. | Kết quả Whisper dùng giao diện sóng âm. ESPnet lệch miền so với LibriSpeech. VoiceBank-DEMAND chỉ có hai người nói trong mẫu đánh giá. CleanMel+ mới có tài liệu và trang demo công khai. |

## A · Đối chứng độ phân giải theo thời gian

Phép chạy lại giữ cùng wav2vec2-large-960h và âm phục hồi ở 0 dB trên 324 lượt từ 108 câu của 27
người nói (7.008 từ tham chiếu). Trọng số theo khung được đưa về trục mẫu bằng tâm trường tiếp nhận
của encoder. Giao thức do nhóm điều chỉnh cho Speech Robust Bench và dùng lại tập thử tiếng Anh.

| Âm thô | Phục hồi | Cố định 0,10 | Conf-OA theo câu | OA theo khung | Hằng bằng trung bình từng câu | Hằng bằng trung bình dev |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 53,77% | 16,48% | 14,17% | 15,27% | 16,95% | 17,74% | 20,63% |

WER của OA theo khung cao hơn Conf-OA theo câu 1,68 điểm (KTC 95% [0,70 đến 2,83]). So với hệ số
hằng bằng trung bình theo khung của chính từng câu, chênh lệch là −0,78 điểm (KTC 95% [−1,82 đến
+0,23]). Khi giữ cùng trọng số trung bình, ảnh hưởng của việc thay đổi trọng số theo thời gian
vẫn chưa rõ.

## A · Chạy lại VIVOS với bộ giải mã Whisper gốc

Hai cấu hình chạy trên cùng 168 lượt nhiễu từ 84 câu VIVOS của 14 người nói. Mã băm của âm thô,
âm đã phục hồi và âm trộn cố định khớp giữa hai cấu hình. Chỉ số là tỷ lệ lỗi token (%) với cùng
quy tắc chuẩn hóa tiếng Việt.

| Thiết lập Whisper-large-v3 | Âm thô | Phục hồi | Cố định 0,50 | Conf-OA |
| --- | ---: | ---: | ---: | ---: |
| Bộ giải mã gốc, FP16, có timestamp | 16,88 | 18,23 | 12,97 | 12,92 |
| Transformers, BF16 | 16,30 | 18,07 | 14,27 | 13,80 |

Với bộ giải mã gốc, trộn cố định giảm lỗi 3,91 điểm so với âm thô (KTC 95% của mức giảm [2,35 đến
5,74]). Conf-OA trừ trộn cố định là −0,05 điểm (KTC 95% [−0,34 đến +0,20]), so với −0,47 điểm
(KTC 95% [−0,88 đến −0,05]) ở Transformers. Chênh lệch ghép cặp giữa hai hiệu ứng là +0,42 điểm
(KTC 95% [0,10 đến 0,77]). Phép đối chứng cho thấy kết quả phụ thuộc vào cấu hình giải mã tổng thể.
Timestamp và độ chính xác số cùng thay đổi nên chưa thể quy riêng hiệu ứng cho một yếu tố.

## A · Kiểm tra trên bản thu CHiME-6

Chọn trước 75 lượt nói riêng lẻ từ hai căn nhà trong tập eval chính thức (S01 và S21). Dùng bản chép
do người chú giải, biên lượt nói có sẵn và kênh 1 của mảng Kinect tham chiếu theo từng lượt. Giữ
trọng số 0,50 đã chọn trước. Bảng ghi WER (%) theo phòng.

| Phòng | Lượt | Âm thô | Phục hồi | Cố định 0,50 | Conf-OA |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bếp | 25 | 33,89 | 50,67 | 30,87 | 31,54 |
| Phòng ăn | 26 | 21,55 | 21,55 | 17,43 | 16,95 |
| Phòng khách | 24 | 28,94 | 34,89 | 23,83 | 23,40 |

Cả hai cách trộn thấp hơn âm thô ở cả sáu tổ hợp nhà và phòng. Thứ tự giữa hai cách trộn thay đổi
theo phòng và nhà. Kết quả mô tả hai phiên thu với biên lượt nói từ chú giải, nên phạm vi là nhận
dạng trong các đoạn đã biết, còn giao thức challenge chấm hội thoại đầy đủ.

## D · Chuyển động của người nói

Thử nghiệm ngày 12/12/2026 trên Google Colab dùng lại 84 câu LibriSpeech của 28 người nói,
checkpoint CleanMel L-map và ESPnet REVERB nhận Mel trực tiếp. Mỗi câu được mô phỏng ở
0, 0,5 và 1,5 m/s, giữ khoảng cách 1,5 m, RT60 khoảng 0,45 s và cùng tín hiệu nhiễu ở 0 dB
SNR. Phép chạy còn có đối chứng chỉ có vang phòng.

CleanMel giảm WER ở cả sáu điều kiện. Với nhiễu 0 dB, mức giảm WER lần lượt là
50,83, 43,75 và 47,06 điểm phần trăm ở ba tốc độ. So với đứng yên, mức giảm WER ở 0,5 m/s
thấp hơn 7,07 điểm (KTC 95% [−10,30 đến −3,88]). Các khoảng tin cậy của chênh lệch còn lại
đều chứa 0. Phạm vi bằng chứng là mô phỏng chuyển động ở khoảng cách cố định trong một phòng.
[Báo cáo thí nghiệm](../experiments/D_cleanmel/motion/RESULTS.md)

## Nguồn đối chiếu trong checkout thí nghiệm

Các đường dẫn trỏ sang checkout gốc `MTH076-Noise-Robust-ASR`. Các tệp thí nghiệm cần được lưu cùng
cấu hình và kết quả sau khi chốt nhánh.

- A · `experiments/A_se_control/{RESULTS,STATUS}.md` và `experiments/A_se_control/followup/RESEARCH_EVIDENCE.md` cho kết quả chính và phân tích cơ chế. Trong `experiments/A_se_control/final_followup/`, xem `EVIDENCE.md` cho ba đối chứng cuối, `RERUN.md` cho lệnh tái chạy và `figures/{frame_replay,real_noise_transfer}.png` cho hình. Dữ liệu cấp mẫu ở `data/gold/A/final_followup/{frame,native,chime6}.jsonl`.
- B · `experiments/B_mega_asr/RESULTS.md` và `data/gold/B/{metrics,replay_metrics,drift_gpu}.json`.
- C · `experiments/C_pixit/RESULTS.md`, `experiments/C_pixit/vi_transfer/redirect/RESEARCH_EVIDENCE.md` và `data/gold/C/{metrics_main,metrics_confirm,metrics_rirs5}.json`.
- D · `experiments/D_cleanmel/RESULTS.md` và `data/gold/D/{metrics_main_all,abl_metrics,mech}.json`.
  Đối chứng chuyển động dùng `experiments/D_cleanmel/motion/RESULTS.md` và
  `data/gold/D/motion/test/{metrics,audit}.json`.
