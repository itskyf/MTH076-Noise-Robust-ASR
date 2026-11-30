= Nguyên tắc đánh giá

== Dữ liệu theo mục đích <data-resources>

Các tập trong @dataset-types phục vụ những mục đích khác nhau: tạo điều kiện kiểm soát, kiểm thử
trên bản thu thực hoặc đánh giá đầu ra nhiều người.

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
) <dataset-types>

Bản thu phát lại (ví dụ VOiCES) có đường truyền âm học thật nhưng vẫn giữ câu đọc tham chiếu.
Bản thu cuộc họp giữ hành vi hội thoại; bản pha số kiểm soát mức suy giảm. Ba chế độ không tương đương.
Cần kiểm tra giấy phép từng tập: CHiME-4/REVERB có thành phần truy cập hạn chế, WHAM! cần điều kiện
dữ liệu nguồn, và GigaSpeech 2 có điều khoản phi thương mại. @voices2018 @megaasr @chimefour @reverbench @wham @gigaspeech2

== Chọn thước đo theo đầu ra

=== Bản chép văn bản

Gọi $S$, $D$, $I$ lần lượt là số phép thay thế, xóa và chèn trong căn chỉnh Levenshtein tối thiểu;
$N_"ref"$ là tổng số từ tham chiếu. Theo định nghĩa WER trong MeetEval (phương trình 1),

$ "WER" = (S + D + I) / N_"ref". $ <wer-definition>

Trong @wer-definition, WER là tỷ lệ; nhân 100 khi biểu diễn bằng phần trăm. WER gộp cộng lỗi và số từ trên toàn
tập trước khi chia, có thể vượt 100%. CER dùng cùng cách tính trên ký tự. @meeteval

Với tiếng Việt, token tách theo khoảng trắng thường gần đơn vị tiếng, nên ghi rõ quy tắc tách từ;
CER cần xác định chuẩn Unicode, khoảng trắng và dấu. Dùng cùng chuẩn hóa cho mọi cấu hình.
N-WER của PhoASR là WER sau chuẩn hóa văn bản, còn N-WER của HuBERT-VIC là WER trung bình qua
điều kiện nhiễu. @viasr @phoasr @vic

Mức giảm WER tuyệt đối là hiệu giữa WER đường cơ sở và WER phương pháp mới, tính bằng điểm phần
trăm khi cả hai giá trị là phần trăm. Mức giảm tương đối là hiệu này chia cho WER đường cơ sở
khác 0, rồi nhân 100 để biểu diễn theo phần trăm. Khi đường cơ sở bằng 0, mức giảm tương đối
không xác định.

=== Bản chép gắn người nói và thời gian

Bốn chỉ số trong @conversation-metrics phân biệt lỗi từ, thời điểm, người nói và ngữ nghĩa.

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
) <conversation-metrics>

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

=== Chất lượng và độ tách tín hiệu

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
Các chỉ số này giúp chẩn đoán nhưng không thay thế WER/CER. @sisdr @cleanmel @clearer @multidecouple

== Độ tin cậy và chi phí

Đối với phương pháp chọn giữa hai đầu vào, confidence có ích khi thứ tự điểm phù hợp với
thứ tự lỗi bản chép. Các trường hợp hòa cần được phân biệt khi tính tỷ lệ chọn đúng.
Khi diễn giải điểm thành xác suất, định nghĩa biến cố, chẳng hạn bản chép không lỗi, rồi đo hiệu chuẩn
trên tập giữ riêng. Phân biệt khả năng phát hiện nhiễu với lợi ích WER của định tuyến. @conf @megaasr @calibration

Real-time factor (RTF) là thời gian xử lý chia cho thời lượng âm thanh. So sánh chi phí cần cùng
phần cứng, độ chính xác số, batch size, warm-up và phạm vi đo; số lượt giải mã là một phần chi phí.
Bộ nhớ GPU đỉnh cần cùng quy ước đo. Với streaming, độ trễ đệm và thời điểm token đầu hoặc
bản chép ổn định là các đại lượng bổ sung. @ssa @megaasr

== Ba mục đích đối chứng

@comparison-types phân biệt hiệu quả tổng thể, độ bền và đóng góp của từng thành phần.

#figure(
  table(
    columns: (1.15fr, 1.75fr, 1.75fr),
    table.header([Mục đích], [Câu hỏi], [Đối chứng]),
    [Baseline], [Có cải thiện đầu ra không?], [Âm thô và âm xử lý, cùng ASR và giải mã],
    [Độ bền], [Suy giảm bao nhiêu khi điều kiện đổi?], [Cặp sạch–nhiễu; phân tầng SNR, vang, overlap hoặc miền thực],
    [Ablation], [Thành phần nào đóng góp?], [Bỏ hoặc thay một khối của hệ đầy đủ, giữ các biến khác],
  ),
  caption: [Ba phép so sánh trả lời ba câu hỏi khác nhau. @speechbench @robustreal @conf @cleanmel],
) <comparison-types>

Các đối chứng dùng tham chiếu (oracle) đo dư địa của hệ thống và không đại diện cho chế độ triển khai.
Phép so sánh ghép cặp kiểm soát nội dung phát ngôn; độ bất định của chênh lệch có thể được ước lượng
bằng bootstrap ở cấp câu hoặc phiên, tùy đơn vị độc lập. Cỡ mẫu nhỏ giới hạn khả năng khái quát hóa.
