# Dàn ý trình bày ~15 phút (19 slide chính, 10 slide phụ lục, gồm demo)

Số trang theo chân trang của slide (trang tiêu đề không đánh số). Mỗi trang chỉ đọc một con số chính; số liệu lấy từ báo cáo.
Thời lượng cộng lại khoảng 13 phút 40 giây, còn khoảng 1 phút 20 giây cho chuyển trang và khởi động demo.

| Trang | Phút | Nội dung và bằng chứng | Câu chuyển |
|---|---|---|---|
| Tiêu đề, 1 | 0:15 | Nhiễu, vang và nói chồng che hoặc làm méo bằng chứng ngữ âm (cùng một câu đọc, bốn điều kiện) | Có nhiều cách can thiệp, đặt ở các vị trí khác nhau |
| 2 | 0:30 | Sáu nhóm can thiệp trong chuỗi ASR. Các nhóm chồng lấn: nhiều người nói là phân loại theo tác vụ, các nhóm còn lại theo cơ chế hoặc vị trí | Nhóm chọn 11 công trình để đọc kỹ |
| 3 | 0:25 | 11 công trình trọng tâm, chọn theo cơ chế và giá trị bằng chứng, không xếp hạng | Một ví dụ cho thấy phục hồi âm không bảo đảm giảm lỗi |
| 4 | 0:35 | Li và cộng sự 2026: với GR-KAN MP-SENet, âm thô 6,48% → chỉ khử nhiễu 15,75% → Conf-OA 5,86% (WER-OA 5,36% là oracle). Với Demucs, Conf-OA 6,60% vẫn cao hơn 6,48%. CleanMel 13,1% → 7,7% là giao thức khác | Hội thoại nhiều người thêm một lớp khó |
| 5 | 0:20 | PixIT: cpWER 38,3% → 31,7% (AMI-SDM, cùng Whisper large-v2); SSA điều kiện hóa encoder theo người nói | Còn tiếng Việt |
| 6 | 0:20 | Tiếng Việt: 38,02% → 23,10% trên VIVOS-noise 5 dB nhờ thêm dữ liệu nhiễu; chưa có đối chứng có kiểm soát theo SNR hoặc vang | Từ khảo sát, ba vấn đề lặp lại |
| 7 | 0:30 | Ba vấn đề: bảo toàn bằng chứng ngữ âm, ghép frontend–backend, mức can thiệp. Năm công trình 2024–2025 (RobustGER, DSUTA, SSA, HuBERT-VIC, CAV2vec), mỗi công trình một cơ chế và một giới hạn. Xếp hạng nơi công bố nằm ở Phụ lục A của báo cáo | Câu hỏi của nhóm |
| 8 | 0:25 | Câu hỏi: confidence có phải căn cứ phù hợp để quyết định mức tăng cường? Vấn đề đã được nghiên cứu (Ochiai, CleanMel, Conf-OA); nhóm không nhận là khoảng trống mới | Hai phương pháp |
| 9 | 0:50 | OA: $w y + (1-w)\hat{x}$, $w$ cố định chọn theo WER trên dev (Ochiai: lưới 0,0 đến 1,0 bước 0,1). Conf-OA: $S' = c(y)/(c(y)+c(\hat{x}))$, ba lần nhận dạng. Hai bài báo không có hàng OA cố định chọn trên dev, nên nhóm đặt hai phương án cạnh nhau (không phải bản tái hiện) | Thiết lập và vấn đề |
| 10 | 0:40 | SRB, 108 câu test của 27 người nói; "gộp 7 điều kiện" gồm điều kiện sạch. Whisper-large-v3 ở nhiễu trắng 0 dB: tăng cường làm WER tăng 7,32 điểm [5,11; 9,77]; wav2vec2 giảm ở cả sáu điều kiện nhiễu | Vì sao có hại: DSA |
| 11 | 1:00 | DSA (chẩn đoán dùng tham chiếu; Whisper-large-v3, 428 mẫu): đích 1,98%, đích+nhiễu dư 2,25%, đích+artifact 6,01%. Ở năng lượng của artifact, A−N = +3,64 điểm [2,79; 4,54]; ở năng lượng của nhiễu dư, +0,13 [−0,04; +0,34]. Chỉ áp dụng cho bộ tăng cường, dữ liệu, phép chiếu và mức năng lượng đã thử | OA đổi artifact lấy nhiễu gốc |
| 12 | 0:30 | Artifact của bản trộn bằng $(1-w)$ lần artifact của tín hiệu tăng cường, nhiễu gốc quay lại. Đồ thị là trực giác; bằng chứng có kiểm soát là DSA | Trộn có tốt hơn các đầu mút, còn Conf-OA thì sao |
| 13 | 0:55 | OA cố định thấp hơn cả tín hiệu nhiễu và chỉ tăng cường ở ba bộ nhận dạng. Conf-OA trừ OA cố định: Whisper-large-v3 −0,04 [−0,16; +0,07]. wav2vec2: lưới thô đặt trước −0,53 [−1,05; −0,04], lưới mịn thêm sau khi xem kết quả +0,58 [+0,29; +0,85]; FRCRN +0,41 [−0,20; +1,01]. Nói rõ phần hậu nghiệm | Có phải chỉ là một độ lệch? |
| 14 | 0:55 | Hằng số lấy từ dev: Whisper SRB −0,11 [−0,37; +0,13], VIVOS −0,05 [−0,43; +0,30], không phân biệt được. wav2vec2 −2,41 [−3,42; −1,42] nhưng vẫn cao hơn OA cố định (+1,11). Đây là chẩn đoán hậu nghiệm; hằng số toàn cục không tách thông tin theo điều kiện khỏi thông tin giữa các câu | Vì sao confidence chưa đủ |
| 15 | 0:50 | AUROC 0,75 (Whisper-large-v3) và 0,87 (wav2vec2), tính trên lượt khác lỗi. $S'$ trung vị 0,498; 48,5% lượt hòa (hai đầu mút 3,78%, trộn 3,31%). Chuyển cứng cao hơn OA cố định +1,44 [0,80; 2,18] | Từ chẩn đoán đến đề xuất |
| 16 | 1:05 | Oracle (chẩn đoán): OA cố định 6,88%, WER-OA 5,74%, tối thiểu trên lưới đã thử 4,07%. Đề xuất: ba ứng viên quanh $w_0$, bộ ước lượng lỗi có huấn luyện, quay về $w_0$ nếu lợi ích ước lượng không vượt $\tau$. Nói rõ: thiết kế chưa cài đặt hay đo, không tuyên bố mới (Cui 2025, Huang 2025, e-WER, NoRefER) | Kiểm tra trên tiếng Việt |
| 17 | 0:30 | VIVOS 84 câu, $w = 0,5$ giữ từ tiếng Anh: OA cố định 14,27%, Conf-OA 13,80% (−0,47 [−0,88; −0,05]); với bộ giải mã gốc −0,05 [−0,34; +0,20]; CER −0,02 [−0,23; +0,27]. RIRS là nhiễu điểm, không phải vang | Demo |
| 18 | 2:00 | Demo (xem kịch bản dưới) và bảng số lỗi trên slide | Kết luận |
| 19 | 0:50 | Khuyến nghị: OA cố định hiệu chỉnh trên dev là phương án đầu tiên trong điều kiện đã thử. Cải tiến chưa kiểm chứng: ước lượng lỗi ứng viên có dự phòng. Giới hạn: 27 và 14 người nói, lưới mịn hậu nghiệm, phụ thuộc bộ giải mã, khoảng chứa 0 chưa phải tương đương | Hỏi đáp |

Phụ lục (không trình bày, dùng khi có câu hỏi): 20 mục lục; 21 chỉ số đánh giá; 22 WER ba điều kiện 0 dB; 23 DSA theo loại nhiễu; 24 oracle; 25 Conf-OA − OA cố định theo điều kiện; 26 OA theo khung; 27 CHiME-6; 28 RTF 0,130 so với 0,310 (2,39 lần); 29 ba hướng bổ trợ; 30 nguồn chính.

## Kịch bản demo (trang 18, khoảng 90 giây trên ứng dụng và 30 giây trên slide)

Chuẩn bị trước giờ trình bày: từ worktree `feat/asr-demo`, chạy `demo/app.py` với bundle `data/demo` và mở tab A. Giao diện ghi "Cached inference result", nên cần nói đây là kết quả đã lưu, không chạy trực tiếp. Bundle có `A/VIVOSDEV14_163` với âm sạch và thư mục `white0`, `rirs0` (raw, enh, fixed, conf). Nếu ứng dụng không chạy, dùng bảng trên trang 18 và hình phổ trong báo cáo.

1. 0:00–0:20. Câu `VIVOSDEV14_163`, nhiễu trắng 0 dB. Đọc công thức $z = w y + (1-w)\hat{x}$ ($y$ là waveform có nhiễu). Phát có nhiễu rồi tăng cường: cả hai 5/14 lỗi.
2. 0:20–0:45. Phát Conf-OA: $w = 0,639/(0,639+0,786) = 0,449$, tức 45% tín hiệu gốc cộng 55% tín hiệu tăng cường. Conf-OA và OA cố định đều 3/14 lỗi.
3. 0:45–1:15. Đổi sang nhiễu điểm RIRS 0 dB (cùng câu, cùng ASR): có nhiễu 5/14, tăng cường 3/14, cả hai cách trộn 7/14.
4. 1:15–1:30. Kết luận: cùng câu và cùng SNR, trộn lại waveform có nhiễu có thể giúp hoặc hại tùy loại nhiễu. Hai ca được chọn sau khi xem kết quả, không chứng minh Conf-OA hơn OA cố định; bằng chứng định lượng là các trang 13 và 17.

## Nếu thiếu giờ

Bỏ trang 5 và 6 (khoảng 40 giây), rút trang 12 còn 15 giây, gộp trang 17 vào một câu ở phần kết luận. Giữ nguyên trang 11, 13, 14, 16 và demo.

## Câu hỏi dự kiến

- *Vì sao Conf-OA không thắng OA cố định?* Với Whisper, hai điểm confidence cao và gần nhau nên $S'$ quanh 0,5; một hằng số lấy từ dev cho kết quả gần Conf-OA (trang 14). Gần một nửa số lượt có hai đầu mút cùng số lỗi (trang 15).
- *Lưới mịn của wav2vec2 có phải chỉnh sau khi thấy kết quả?* Có. Lưới thô đặt trước cho $w = 0$ và Conf-OA hơn 0,53 điểm; lưới mịn được thêm sau, cho $w = 0,1$ và Conf-OA cao hơn 0,58 điểm. FRCRN dùng lưới mịn xác định trước (+0,41 [−0,20; +1,01]).
- *DSA có chứng minh artifact luôn hại hơn nhiễu không?* Không. Kết quả áp dụng cho một bộ tăng cường, dữ liệu, định nghĩa phép chiếu và mức năng lượng; ở năng lượng của nhiễu dư, khoảng chứa 0.
- *Đề xuất có mới không?* Không tuyên bố mới. Cui 2025 dùng vector WER trên các hệ số OA để huấn luyện bộ dự đoán hệ số, Huang 2025 dùng CER, e-WER và NoRefER ước lượng chất lượng không cần tham chiếu. Đề xuất chưa được cài đặt hay đo.
- *Oracle 4,07% có đạt được không?* Không. Đó là tối thiểu trên các ứng viên đã giải mã, dùng bản chép tham chiếu.
- *Demo có đại diện không?* Không. Câu và hai điều kiện được chọn sau khi xem kết quả; so sánh định lượng dùng 84 câu VIVOS test.
- *WER tiếng Việt tính theo gì?* Token tách khoảng trắng; CER báo cáo kèm trong báo cáo (Conf-OA trừ OA cố định −0,02, khoảng chứa 0).
- *Chi phí?* RTF toàn pipeline 0,130 (OA cố định) và 0,310 (Conf-OA), tức 2,39 lần thời gian; ba lần nhận dạng không đồng nghĩa với ba lần thời gian.
- *CHiME-6 cho thấy gì?* Mô tả trên hai phiên và 75 lượt nói đơn: hai cách trộn đều thấp hơn tín hiệu gốc ở cả sáu ô phiên–phòng, không suy rộng.
