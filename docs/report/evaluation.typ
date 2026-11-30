= Nguyên tắc đánh giá

== Dữ liệu theo mục đích <data-resources>

#figure(
  table(
    columns: (1.2fr, 1.7fr, 1.8fr),
    table.header([Mục đích], [Tài nguyên], [Điều kiện sử dụng]),
    [Tạo cặp sạch–nhiễu], [LibriSpeech, FLEURS, VIVOS @librispeech @fleurs @vivos], [Cùng nội dung và bản chép; kiểm tra split],
    [Mô phỏng], [MUSAN, RIRS_NOISES, WHAM! @musan @rirs @wham], [Nhiễu/RIR không tự cung cấp bản chép đích],
    [Nhiễu/vang một người], [VoiceBank-DEMAND, NOIZEUS, CHiME-4, REVERB @vbd @noizeus @chimefour @reverbench], [Tách thu thật và mô phỏng; nguồn sạch đồng bộ có thể thiếu],
    [Nói chồng và cuộc họp], [LibriMix, SparseLibriMix, AMI, AliMeeting @librimix @sparselibrimix @ami @alimeeting], [Nhãn người, nguồn hoặc thời gian tùy thước đo],
    [Độ bền và sửa bản chép], [Speech Robust Bench, Voices-in-the-Wild-Bench, Robust-HyPoradise @speechbench @megaasr @voiceswild @robusthp], [N-best không thay thế audio khi đánh giá frontend],
    [Tiếng Việt thực tế], [ViASR, G-Group, GigaSpeech 2 @viasr @vimd @ggroup @gigaspeech2], [ViASR chưa xác minh tải công khai; G-Group không có nhãn SNR; GigaSpeech 2 có test chép thủ công],
  ),
  caption: [Tài nguyên được nhóm theo câu hỏi đánh giá, không theo thứ hạng.],
)

Bản thu phát lại (ví dụ VOiCES) có đường truyền âm học thật nhưng vẫn giữ câu đọc tham chiếu.
Bản thu cuộc họp giữ hành vi hội thoại; bản pha số kiểm soát mức suy giảm. Ba chế độ không tương đương.
Cần kiểm tra giấy phép từng tập: CHiME-4/REVERB có thành phần truy cập hạn chế, WHAM! cần điều kiện
dữ liệu nguồn, và GigaSpeech 2 có điều khoản phi thương mại. @voices2018 @megaasr @chimefour @reverbench @wham @gigaspeech2

== Chọn thước đo theo đầu ra

=== Bản chép văn bản

Gọi $S$, $D$, $I$ lần lượt là số phép thay thế, xóa và chèn trong căn chỉnh Levenshtein tối thiểu;
$N_"ref"$ là tổng số từ tham chiếu. Theo định nghĩa WER trong MeetEval,

$ "WER" = (S + D + I) / N_"ref". $ <wer-definition>

WER ở đây là tỷ lệ; nhân 100 khi biểu diễn bằng phần trăm. WER gộp cộng lỗi và số từ trên toàn
tập trước khi chia, có thể vượt 100%. CER dùng cùng cách tính trên ký tự. @meeteval

Với tiếng Việt, token tách theo khoảng trắng thường gần đơn vị tiếng, nên ghi rõ quy tắc tách từ;
CER cần xác định chuẩn Unicode, khoảng trắng và dấu. Dùng cùng chuẩn hóa cho mọi cấu hình.
N-WER của PhoASR là WER sau chuẩn hóa văn bản, còn N-WER của HuBERT-VIC là WER trung bình qua
điều kiện nhiễu. @viasr @phoasr @vic

Nếu $"WER"_"base"$ và $"WER"_"new"$ là WER của baseline và phương pháp mới, với
$"WER"_"base" > 0$, tỷ lệ giảm tương đối là

$ ("WER"_"base" - "WER"_"new") / "WER"_"base". $

Chênh lệch tuyệt đối khi WER trình bày theo phần trăm có đơn vị điểm phần trăm; tỷ lệ giảm
tương đối nhân 100 để biểu diễn phần trăm. Khi baseline bằng 0 chỉ báo chênh lệch tuyệt đối.

=== Bản chép gắn người nói và thời gian

#figure(
  table(
    columns: (1fr, 2fr, 1.55fr),
    table.header([Thước đo], [Đo điều gì?], [Cần kiểm soát]),
    [cpWER], [Ghép các đoạn theo người, tìm hoán vị luồng có ít lỗi từ nhất], [Luồng thiếu/dư ghép với chuỗi rỗng],
    [tcpWER], [cpWER có ràng buộc căn chỉnh từ theo thời gian], [Collar và nội suy timestamp],
    [DER], [Thời lượng bỏ sót, báo nhầm và nhầm người trên tổng thời lượng nói tham chiếu], [Collar, vùng chấm, overlap],
    [tcpSemER], [Sai khác ngữ nghĩa trên cặp đoạn được căn chỉnh từ tcpWER], [Sentence encoder và độ nhạy ngôn ngữ],
  ),
  caption: [Các chỉ số bổ sung cho nhau; DER không đo đúng sai của từ. @meeteval @who @pixit],
)

Theo Tawara và cộng sự, gọi $E^"ov"$ là số lỗi từ quy vào vùng nói chồng và
$N_"ref"^"ov"$ là số từ tham chiếu trong vùng đó. Với $N_"ref"$ đã định nghĩa ở @wer-definition,
hai tỷ lệ có ý nghĩa khác nhau:

$ "tcpWER"_"ov" = E^"ov" / N_"ref", quad
  "tcpWER"_"ov"^"norm" = E^"ov" / N_"ref"^"ov". $

Vế đầu đo đóng góp vào lỗi toàn cục, vế sau đo độ khó riêng vùng nói chồng
(khi có từ tham chiếu). Báo cáo dùng ký hiệu riêng cho hai cách chuẩn hóa này; xem @who.
tcpSemER dùng độ tương tự cosine của embedding câu trên cặp đoạn, nhân số từ tham chiếu;
đoạn chèn/xóa toàn bộ tính theo độ dài phía hiện diện (@who).
Chỉ số này bổ sung WER; cần kiểm tra khả năng phân biệt phủ định, số và tên riêng khi áp dụng tiếng Việt.

=== Chất lượng và độ tách tín hiệu

Theo định nghĩa SI-SDR của Le Roux và cộng sự, xét hai vector mẫu cùng độ dài:
$s$ là nguồn đích tham chiếu (không có chỉ số người nói), $hat(s)$ là ước lượng.
Gọi $alpha$ là hệ số chiếu tối ưu, $e_"target"$ là thành phần chiếu và $e_"res"$ là phần dư;
$norm(s)$ là chuẩn Euclid của vector $s$; chỉ số trên T biểu thị phép chuyển vị.

$ alpha = (hat(s)^"T" s) / norm(s)^2, quad
  e_"target" = alpha s, quad e_"res" = hat(s) - e_"target". $

$ "SI-SDR" = 10 log_10 (norm(e_"target")^2 / norm(e_"res")^2) . $ <sisdr-definition>

SI-SDR tính theo dB; quy ước trừ trung bình, căn chỉnh và xử lý nguồn im lặng cần được công bố.
SI-SDRi là chênh lệch SI-SDR sau và trước xử lý trên cùng tham chiếu.
STOI ước lượng độ dễ hiểu; PESQ và DNSMOS phản ánh chất lượng cảm nhận (DNSMOS không cần nguồn sạch).
Các chỉ số này giúp chẩn đoán nhưng không thay thế WER/CER. @sisdr @cleanmel @clearer @multidecouple

== Độ tin cậy và chi phí

Điểm confidence cần được đánh giá qua khả năng chọn đầu vào có ít lỗi hơn; báo riêng trường hợp hòa.
Khi diễn giải điểm thành xác suất, định nghĩa biến cố, chẳng hạn bản chép không lỗi, rồi đo hiệu chuẩn
trên tập giữ riêng. Phân biệt khả năng phát hiện nhiễu với lợi ích WER của định tuyến. @conf @megaasr @calibration

RTF là thời gian xử lý chia cho thời lượng âm thanh. Ghi phần cứng, precision, batch size,
warm-up, số lượt giải mã và phạm vi đo; VRAM đỉnh phải dùng cùng quy ước. Streaming cần thêm
độ trễ đệm và thời điểm token đầu hoặc bản chép ổn định. @ssa @megaasr

== Ba mục đích đối chứng

#figure(
  table(
    columns: (1.15fr, 1.75fr, 1.75fr),
    table.header([Mục đích], [Câu hỏi], [Đối chứng]),
    [Baseline], [Có cải thiện đầu ra không?], [Âm thô và âm xử lý, cùng ASR và giải mã],
    [Độ bền], [Suy giảm bao nhiêu khi điều kiện đổi?], [Cặp sạch–nhiễu; phân tầng SNR, vang, overlap hoặc miền thực],
    [Ablation], [Thành phần nào đóng góp?], [Bỏ hoặc thay một khối của hệ đầy đủ, giữ các biến khác],
  ),
  caption: [Ba phép so sánh trả lời ba câu hỏi khác nhau. @speechbench @robustreal @conf @cleanmel],
)

Chọn cấu hình trên tập phát triển hoặc theo quy tắc xác định trước. Oracle dùng tham chiếu chỉ
để đo dư địa, không phải cấu hình triển khai. Đối chứng ghép cặp có thể dùng bootstrap theo
câu hoặc phiên nếu đủ dữ liệu; thí nghiệm nhỏ chỉ nên diễn giải mô tả. Khi phân tích lỗi,
tách quan sát thực nghiệm khỏi giả thuyết cơ chế và cải tiến chưa được kiểm chứng.
