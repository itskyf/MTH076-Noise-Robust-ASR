# Đối chiếu bằng chứng A–D

Ngày 30/11/2026. B và C đã có báo cáo kết quả. Các số của A và D lấy từ bảng kết quả mới nhất
trong lúc hai nhánh đang chạy. Bảng dùng để thảo luận lựa chọn đề tài thực nghiệm sau khi nhận đủ
kết quả. Mỗi dòng dùng giao thức riêng, nên mức giảm lỗi chỉ so được giữa các cấu hình trong dòng.
Các điểm chính đã được tính lại từ bản chép hoặc số lỗi lưu ở cấp mẫu.

| Nhánh | Đối chứng và kết quả quan sát | Khả năng demo và phân tích sâu | Giới hạn |
| --- | --- | --- | --- |
| **A · Conf-OA** | Speech Robust Bench, 108 câu thử từ 27 người nói, mỗi câu có 7 điều kiện. Với Whisper-large-v3 và MossFormerGAN, WER gộp của âm thô, âm đã phục hồi, trộn đều và Conf-OA lần lượt là 5,10%, 5,79%, 4,28% và 4,24%. Chênh lệch Conf-OA trừ trộn đều là −0,04 điểm, KTC 95% [−0,16 đến +0,07]. Với wav2vec2, Conf-OA giảm 0,53 điểm so với chỉ dùng âm phục hồi, KTC [−1,05 đến −0,04]. | Có thể nghe ba đường âm và đọc bản chép từ cùng đầu vào. Đối chứng hệ số cố định, chuyển cứng và thay recognizer kiểm tra lợi ích của trọng số tin cậy. Phân rã tín hiệu và thay đổi biên độ thành phần giúp kiểm tra nhiễu dư với sai lệch do bộ lọc sinh ra. | Tiếng Anh đọc pha nhiễu. Phần dư `y − s` chứa cả sai lệch clipping ở một số mẫu. Cần kết quả cập nhật cho các kiểm soát bổ sung của A. |
| **B · Mega-ASR** | 912 lượt từ LibriSpeech, FLEURS tiếng Việt và Voices-in-the-Wild-Bench. Trên các lượt mà hai nhánh khác điểm, AUROC của xác suất suy giảm khi dự đoán lợi ích LoRA là 0,51 / 0,43 / 0,44 ở tiếng Anh / Việt / Quan thoại. Khoảng 50–75% lượt có hai nhánh bằng điểm. Khi khôi phục chính xác trọng số sau mỗi lần chuyển, chênh bản chép giữa định tuyến trực tiếp và chọn lại ngoại tuyến biến mất trên 224 lượt thăm dò. | Có thể demo hai bản chép cùng điểm router trên FLEURS hoặc phát lại ví dụ chuyển trọng số. Phân tách hai câu hỏi có đối chứng riêng về chất lượng định tuyến và làm tròn BF16. | 912 lượt gồm nhiều biến thể trên cùng câu. Kết luận theo ngôn ngữ chịu ảnh hưởng của corpus và chuẩn hóa số. Phân tích nhóm chứa chữ số thực hiện sau khi xem kết quả. |
| **C · PixIT** | Giữ Whisper-large-v3 cố định trên SparseLibriMix. Ở tập xác nhận gồm 48 hỗn hợp mới, cpWER gộp 36,1% → 14,5% khi tính cả frame nói chồng trong lọc embedding và trích embedding trên nguồn đã tách. Chênh mặc định trừ biến thể là 21,6 điểm, KTC 95% [15,2 đến 28,2]. Ở mức chồng danh định 0%, chênh lệch chưa rõ. | Có trường hợp mặc định ghép hai nguồn vào một luồng và tạo một luồng toàn số 0. Có thể nghe các luồng, so bản chép và dùng chẩn đoán số embedding, số cụm, đối chứng chỉ thay bộ lọc, đối chứng thay thêm nguồn embedding và oracle gán người. | Cấu hình được chọn sau khi xem chẩn đoán của tập chính. Tập xác nhận dùng câu nguồn mới nhưng người nói có thể lặp. Phiên tiếng Anh ngắn, hai người, mức chồng thực thấp hơn mức danh định. Cần giữ riêng kết quả có thêm RIRS 5 dB. |
| **D · CleanMel** | Tập LibriSpeech chính có 28 người nói, một câu/người ở mỗi điều kiện. Ở nhiễu môi trường 0 dB, giữ ESPnet REVERB cố định cho WER 84,4% với âm thô, 46,9% với Mel phục hồi trực tiếp và 49,4% qua Vocos. Vocos trừ Mel là +2,6 điểm, KTC 95% [−0,2 đến +5,3]. Với Whisper, đường qua Vocos làm WER ở nhiễu Gaussian 0 dB tăng từ 7,3% lên 15,6%. | Có thể nghe waveform trước và sau Vocos và xem phổ cho đường Mel. Có đối chứng bộ trích đặc trưng và tái tạo trên âm sạch, cùng các biến thể map/mask và kích cỡ. | Kết quả Whisper dùng giao diện waveform. VoiceBank-DEMAND chỉ có hai người nói trong mẫu đánh giá. CleanMel+ mới có tài liệu và trang demo công khai. D đang kiểm tra sàn log-Mel và mở rộng số câu cho ESPnet. |

## Nguồn đối chiếu trong checkout thí nghiệm

Các đường dẫn trỏ sang checkout gốc `MTH076-Noise-Robust-ASR`. Các tệp thí nghiệm cần được lưu cùng
cấu hình và kết quả sau khi chốt nhánh.

- A · `experiments/A_se_control/STATUS.md` và `data/gold/A/{tables_lv3,tables_w2v,dsa_stats}.md`.
- B · `experiments/B_mega_asr/RESULTS.md` và `data/gold/B/{metrics,replay_metrics,drift_gpu}.json`.
- C · `experiments/C_pixit/RESULTS.md` và `data/gold/C/{metrics_main,metrics_confirm,metrics_rirs5}.json`.
- D · `experiments/D_cleanmel/STATUS.md` và `data/gold/D/{metrics_main_core,abl_metrics,mech}.json`.
