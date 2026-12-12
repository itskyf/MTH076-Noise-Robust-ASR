# Nhận dạng tiếng nói trong điều kiện nhiễu

## Bài nói chính · 174 giây (2:54)

Lời nói có 471 đơn vị tách bằng khoảng trắng. Với nhịp dự kiến 3,3–3,5 tiếng mỗi giây, lời nói chiếm khoảng 135–143 giây. Phần còn lại dành cho tên tiếng Anh, ngắt câu, chỉ hình và chuyển trang. Còn 6 giây dự phòng trước mốc 3 phút. Đây là ước lượng theo văn bản.

Chỉ nói phần trích dẫn. Các mốc tính cả thời gian chỉ hình và chuyển trang. Dừng ở trang 15. Trang 16 mở mục lục tra cứu.

### Trang 1 · 0:00–0:05 · 5 giây · Bìa

Nhìn lớp, không đọc tên thành viên.

> Nhóm sáu xin trình bày về nhận dạng tiếng nói trong điều kiện nhiễu.

### Trang 2 · 0:05–0:10 · 5 giây · Mục lục

Đưa con trỏ từ dòng đầu xuống dòng cuối.

> Nhóm bắt đầu từ âm ở micro, rồi xét người nói di chuyển.

### Trang 3 · 0:10–0:21 · 11 giây · Phát biểu bài toán

Chỉ một khoảng tối trên phổ sạch, rồi chỉ cùng thời điểm ở ba hình còn lại.

> Đây là cùng một câu. Tạp âm che mất âm yếu. Vang kéo âm trước sang âm sau. Khi hai người cùng nói, máy còn phải chọn lời của ai để chép.

### Trang 4 · 0:21–0:33 · 12 giây · Đường truyền

Đi theo nét liền rồi đến nét đứt.

> Micro nhận cả âm trực tiếp lẫn những bản sao đến trễ. Khi phòng và nguồn cố định, mỗi mẫu âm tạo cùng kiểu phản xạ. Phép tích chập mô tả tổng các đáp ứng này.

### Trang 5 · 0:33–0:41 · 8 giây · Tổng quan nghiên cứu

Lướt dọc đường từ micro đến bản chép. Dừng ở đặc trưng.

> Có thể xử lý âm, cho máy học với nhiễu, hoặc sửa bản chép. Nhóm tập trung vào đặc trưng.

### Trang 6 · 0:41–0:49 · 8 giây · Lý do chọn Mel

Chỉ dòng xanh.

> Với một micro và một người nói, nhóm có thể giữ nguyên bộ nhận dạng, đo cả sai số phổ lẫn lỗi từ.

### Trang 7 · 0:49–0:59 · 10 giây · Phương pháp

Chỉ phổ giữa rồi đối chiếu với phổ sạch bên phải.

> Đường trên khôi phục âm rồi mới trích phổ. CleanMel dự đoán thẳng phổ cần dùng. Đây là câu lẫn tiếng điều hòa.

### Trang 8 · 0:59–1:11 · 12 giây · Kiến trúc

Chỉ cặp khối cam và xanh trước bộ lọc Mel, sau đó chỉ đầu ra.

> Đích học là phổ của âm truyền thẳng. Vì vang kéo dài, khối xanh theo dõi từng dải qua nhiều khung. Khối cam nối các dải trong cùng một khung.

### Trang 9 · 1:11–1:22 · 11 giây · Kết quả của tác giả

Chỉ cột CHiME4, từ hàng chưa xử lý xuống FullSubNet rồi L-map.

> Ở cột này, tác giả thấy FullSubNet làm tăng tỷ lệ lỗi từ, còn CleanMel giúp giảm lỗi. Nhóm thử lại trên dữ liệu tự pha.

### Trang 10 · 1:22–1:33 · 11 giây · Thực nghiệm và thảo luận

Chỉ ba hàng, dừng ở ô ESPnet giữa bảng.

> Nhóm thử tám mươi tư câu với hai bộ nhận dạng. Chỉ ESPnet nhận phổ trực tiếp. Whisper nhận âm gốc hoặc âm dựng lại.

### Trang 11 · 1:33–1:46 · 13 giây · Kết quả

Chỉ hàng MS-SNSD 0 dB bên ESPnet rồi hàng trắng 0 dB bên Whisper.

> Khi công suất lời và nhiễu môi trường bằng nhau, phổ phục hồi giúp ESPnet giảm ba mươi bảy điểm phần trăm. Nhưng với nhiễu trắng, Whisper sai nhiều hơn sau khi tái tạo âm.

### Trang 12 · 1:46–1:59 · 13 giây · Ablation

Khoanh hai hàng map ở cột phải rồi chỉ hai ô xanh.

> Nhóm so bốn bộ trọng số có sẵn. Ở cột phải, khi cùng dự đoán phổ, bản lớn giảm gần tám điểm so với bản nhỏ. Hai ô xanh cho thấy thứ tự hai cách học đảo chiều.

### Trang 13 · 1:59–2:20 · 21 giây · Thử giả định nguồn đứng yên

Chỉ vào nguồn, vạch cung tròn rồi lần theo nét đứt. Giữ trang đủ lâu để thấy khoảng cách không đổi.

> Bài gốc giả định người nói đứng yên. Nếu người nói đi lại thì sao? Nhóm cho nguồn âm đi vòng quanh micro. Sáu đường phản xạ sớm thay đổi. Khoảng cách đến micro và đuôi vang giữ nguyên. Ở mỗi tốc độ, nhóm thử cả phòng chỉ có vang và phòng có thêm cùng một đoạn nhiễu.

### Trang 14 · 2:20–2:42 · 22 giây · Mức giảm lỗi khi di chuyển

Giải thích chiều dài thanh trước. Chỉ từ trên xuống ba thanh bên phải. Dừng một nhịp ở thanh giữa.

> Thanh càng dài, máy càng bớt sai nhờ CleanMel. Cả sáu trường hợp đều có lợi. Khi có nhiễu, ở nửa mét mỗi giây, mức cải thiện thấp hơn lúc đứng yên khoảng bảy điểm. Ở tốc độ cao hơn, khoảng tin cậy của chênh lệch vẫn chứa số không. Chưa rõ hiệu quả có giảm dần theo tốc độ hay không.

### Trang 15 · 2:42–2:54 · 12 giây · Kết luận

Dừng ở giới hạn bên dưới. Giữ trang này khi mời giảng viên đặt câu hỏi.

> Với ESPnet, nhóm chưa thấy lợi thế rõ của phổ trực tiếp so với âm dựng lại. Nhóm mới thử chuyển động trong một phòng mô phỏng. Nhóm cần kiểm tra thêm trên bản thu thực.

## Tra cứu và demo sau bài nói

- **Trang 17–22** giải thích lấy mẫu, phổ và tích chập. Ở trang 20, chỉ ra hai phép cộng. Các bản sao trễ của cùng nguồn tạo thành tích chập. Tạp âm cộng vào sau đó. Trang 22 dùng lời sạch khi pha MS-SNSD, lời có vang khi đo SNR của mô phỏng.
- **Trang 23–31** đối chiếu từng nghiên cứu trong giao thức của chính nó. Trang 29 phân biệt tác dụng của SE với lợi ích tăng thêm của độ tin cậy. Ở nhiễu trắng 0 dB, wav2vec2 đã giảm 52,14 điểm khi chỉ chạy SE. Chưa biết vì sao hai bộ nhận dạng phản ứng khác nhau.
- **Trang 32–40** giải thích CleanMel. Trang 35 đọc từ trái sang phải ở cả hai hàng, dừng tại khung 3. Nhánh ngược đã đọc khung 5 và 4. Trang 38 tách giới hạn của phép chiếu trong một khung khỏi khả năng học theo thời gian của toàn mạng.
- **Trang 41–46** giải thích chọn mẫu và chấm điểm. Ở trang 43, ESPnet có 1.092 lỗi gốc, 532 lỗi Mel và 548 lỗi qua Vocos trên 1.513 từ ở MS-SNSD 0 dB. Chênh lệch 16 lỗi tương ứng 1,0575 điểm, làm tròn thành 1,1. Trừ hai số đã làm tròn trên trang 11 sẽ ra 1,0. Trang 44 cũng dùng hiệu trước làm tròn.
- **Trang 45** chỉ kiểm tra bộ trích đặc trưng trên âm sạch. Hai hàng dưới khác ngưỡng. Mẫu nhỏ hơn trang 11 nên WER sạch là 23,6% thay vì 22,2%. Không suy ra việc hạ ngưỡng sau mạng sẽ phục hồi thông tin đã mất.
- **Trang 47–51** giải thích chuyển động. Trang 48 so gốc với Mel ở từng tốc độ. Trang 49 so hai mức giảm. Trang 50 cho thấy cả hai nhánh đóng góp. Dùng số chưa làm tròn cho từng hiệu. Chưa kiểm định trực tiếp 0,5 với 1,5 m/s. Không quy chênh lệch cho Mamba hay suy ra CleanMel+ sẽ khắc phục được.
- **Demo B, trang 7 và 46.** Mở trước bằng `pixi run --offline --as-is demo`. Chọn tiếng điều hòa, chỉ 8 lỗi xuống 4. Mel trực tiếp không có nút nghe vì chỉ là đặc trưng. Chuyển sang vang để thấy 3 lỗi lên 7.
- **Demo A, trang 27 và 31.** Chọn cùng câu VIVOS. Với nhiễu trắng, gốc và SE đều có 5 lỗi trên 14 đơn vị, hai cách trộn còn 3. Đổi sang nhiễu điểm, lần lượt có 5, 3, 7 và 7 lỗi. Đây là OA tiếng Việt, tách biệt với thí nghiệm CleanMel tiếng Anh.
- **Trang 52** tách kết quả chạy L-map trên 48 cặp VoiceBank-DEMAND khỏi chẩn đoán ở trang 45. Chỉ có hai người nói, nên diễn giải mô tả.

## Nguồn để mở khi phản biện

- **Trang 3–4, 7–9 và 32–40.** [CleanMel, bản v2](https://arxiv.org/html/2502.20040v2) của Shao và cộng sự, IEEE TASLP 2025, [PDF](https://arxiv.org/pdf/2502.20040). Trích Hình 2a từ trang 4 ở 360 dpi, giữ các phần b và c riêng. Trang 45 dùng Hình 1. Hình của bài báo theo [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Bảng VI giữ ba cột và bảy hàng, VIII lấy L-mask, IV, V và X dùng cho chất lượng âm và chi phí. Cột CHiME4 dùng E-Branchformer, REVERB dùng Transformer, RealMAN dùng WenetSpeech Conformer.
- **Trang 32–38.** [Kho CleanMel](https://github.com/Audio-WestlakeU/CleanMel), [CleanMelLayer và CleanMel](https://github.com/Audio-WestlakeU/CleanMel/blob/main/model/arch/cleanmel.py), [Mamba](https://arxiv.org/pdf/2312.00752), [CleanMel+](https://audio-westlakeu.github.io/CleanMelPlus/) và [trạng thái mã nguồn](https://github.com/Audio-WestlakeU/CleanMelPlus). Khi kiểm tra ngày 12/12/2026, trang dự án có bảng kết quả và âm mẫu. Chưa xác minh được bài toàn văn hoặc nơi công bố CleanMel+. Hình trang 38 do nhóm minh họa trên cùng một phổ.
- **Trang 23–25.** [Whisper](https://arxiv.org/pdf/2212.04356), [Cohere Transcribe 2](https://github.com/Cohere-Labs/cohere-transcribe-2.0-tech-report/blob/main/cohere_transcribe_2_0_report.pdf), [HuBERT-VIC](https://www.isca-archive.org/interspeech_2025/ahn25_interspeech.pdf), [DSUTA](https://aclanthology.org/2024.emnlp-main.1116/) và [RobustGER](https://proceedings.iclr.cc/paper_files/paper/2024/hash/13f80f05afe56daf8b65fc4384ab6d09-Abstract-Conference.html).
- **Trang 26–31 và 51.** [Demucs](https://arxiv.org/pdf/2006.12847), [Conf-OA](https://arxiv.org/pdf/2602.20967), [PixIT](https://arxiv.org/pdf/2403.02288), [SSA](https://www.isca-archive.org/interspeech_2025/wang25y_interspeech.pdf), [Nguyễn Thu Phương và cộng sự](https://doi.org/10.56824/vujs.2025a0118a) và [RealMAN](https://arxiv.org/pdf/2406.19959).
- **Số liệu nhóm.** [CleanMel](../../experiments/D_cleanmel/RESULTS.md), [chuyển động](../../experiments/D_cleanmel/motion/RESULTS.md), [OA](../../experiments/A_se_control/RESULTS.md), [VIVOS](../track-evidence.md) và [demo](../../demo/README.md). Ba phổ của trang 7 lấy từ demo B. Dạng sóng trang 27 vẽ từ raw, enh và fixed của VIVOSDEV14_163, điều kiện white0 trong demo A. [VIVOS](https://zenodo.org/records/7068130) của AILAB VNUHCM theo [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
