= Giới thiệu

Nhận dạng tiếng nói tự động (automatic speech recognition, ASR) chuyển tín hiệu âm thanh thành văn bản.
Trong cuộc gọi, cuộc họp hoặc tương tác với thiết bị thu xa, tạp âm, vang phòng và lời của người khác
có thể làm mất hoặc sai lệch thông tin ngữ âm. Với tác vụ chép hội thoại có gán người nói và thời gian, hệ thống còn phải xác định đúng người
nói và thời điểm phát ngôn. Độ bền ASR vì vậy được xét qua mức suy giảm của đầu ra khi điều kiện
âm học thay đổi. @li2014 @speechbench @who

Báo cáo khảo sát các cơ chế tăng độ bền trước nhiễu môi trường, vang và tiếng nói cạnh tranh.
Tổng quan tập trung vào cơ chế xử lý, không giới hạn ở một ngôn ngữ; phần khảo sát trong nước xét tiếng Việt.
Độ chính xác bản chép thường được đo bằng tỷ lệ lỗi từ (word error rate, WER) hoặc tỷ lệ lỗi ký tự
(character error rate, CER); các định nghĩa được trình bày ở @wer-definition.
Các số liệu trong phần tổng quan lấy từ từng nghiên cứu và giữ nguyên giao thức đánh giá của tác giả.

= Cơ sở lý thuyết và kỹ thuật

== Tín hiệu thu và các dạng suy giảm

Gọi $s_k(t)$ là tín hiệu nguồn của người nói thứ $k$ tại thời điểm $t$, với $k = 1, ..., K$
và $K$ là số người nói. Gọi $m$ là chỉ số micro,
$h_(m,k)(t)$ là đáp ứng xung từ nguồn $k$ đến micro $m$, và $n_m(t)$ là nhiễu cộng tại micro đó.
Ký hiệu $ast$ chỉ phép chập. Trong mô hình truyền âm tuyến tính giản lược, tín hiệu quan sát tại micro $m$ là

$ x_m(t) = sum_(k=1)^K (h_(m,k) ast s_k)(t) + n_m(t). $ <acoustic-model>

Mô hình @acoustic-model biểu diễn nhiễu cộng, vang phòng và tiếng nói cạnh tranh trong cùng
một tín hiệu; chưa xét clipping, nén hoặc các biến dạng phi tuyến của thiết bị. @li2014 @vinp

Ba dạng suy giảm có cơ chế và hệ quả khác nhau (@degradation-types).

#figure(
  table(
    columns: (1fr, 1.65fr, 1.65fr),
    table.header([Dạng suy giảm], [Cơ chế], [Hệ quả với ASR]),
    [Tạp âm], [Năng lượng nhiễu che khuất lời nói], [Mất âm vị, thay thế hoặc chèn từ],
    [Vang phòng], [Phản xạ kéo dài và làm chồng năng lượng của các âm kế tiếp], [Mờ ranh giới âm, sai nhận dạng],
    [Tiếng nói cạnh tranh], [Nhiều nguồn mang thông tin ngữ âm cùng tồn tại], [Bỏ sót lời, lẫn từ hoặc gán sai người],
  ),
  caption: [Các dạng suy giảm có thể đồng thời xuất hiện trong cùng bản thu. Tổng hợp từ @li2014 @vinp @who.],
) <degradation-types>

SNR (signal-to-noise ratio) là 10 lần logarit cơ số 10 của tỷ số công suất tín hiệu đích và nhiễu cộng.
SIR (signal-to-interference ratio) được tính tương tự nhưng dùng công suất tiếng nói cạnh tranh
làm mẫu số. Cả hai có đơn vị dB; cần xác định thành phần tín hiệu đích và khoảng thời gian đo.
Cùng SNR không đồng nghĩa cùng độ khó nhận dạng: phổ và thời điểm che lấp cũng có ảnh hưởng.
Thời gian vang $T_(60)$ là thời gian mức năng lượng suy giảm 60 dB; độ rõ $C_(50)$ là tỷ số
năng lượng đáp ứng xung trong 50 ms đầu so với phần sau, biểu diễn bằng 10 lần logarit cơ số 10
của tỷ số này (dB).
Với hội thoại cần xét thêm tỷ lệ nói chồng và số người nói. @li2014 @vinp @audiocharacter @who

// Cấu hình nhiễu và vang: data/silver/manifest.jsonl trong repository.
@acoustic-conditions minh họa cách ba dạng suy giảm biến đổi phổ của cùng một câu đọc. Đây là ví dụ về tín hiệu, không phải phép đo WER.

#figure(
  image("../assets/acoustic-conditions.png", width: 100%,
    alt: "Phổ của cùng tiếng đọc ở điều kiện sạch, pha tạp âm, thêm vang và trộn với tiếng nói thứ hai."),
  caption: [Ví dụ trên câu `121-121726-0000` của LibriSpeech test-clean. Từ cùng tín hiệu đích,
    tạp âm nguồn điểm từ RIRS_NOISES được trộn ở SNR 0 dB theo toàn câu và vang được thêm bằng đáp
    ứng xung RWCP. Ô nói chồng thêm 2 s đầu câu `4077-13754-0003` từ mốc 1,5 s, với SIR 0 dB
    trong khoảng trộn. Các ô dùng STFT Hann 25 ms và bước 10 ms, cùng thang biên độ so với đỉnh phổ
    của ô sạch. Hình do nhóm tạo từ dữ liệu LibriSpeech và RIRS_NOISES. @librispeech @rirs],
) <acoustic-conditions>

== Bộ nhận dạng và vị trí can thiệp

ASR đầu cuối thường gồm trích đặc trưng (chẳng hạn log-Mel), encoder và giải mã.
Connectionist temporal classification (CTC) cộng xác suất qua các căn chỉnh đơn điệu có token trống; transducer kết hợp biểu diễn âm thanh với lịch sử token;
attention encoder–decoder sinh token dựa trên biểu diễn âm thanh và văn bản đã sinh.
Conformer là kiến trúc encoder, còn Whisper là ví dụ encoder–decoder tự hồi quy. @asrsurvey @whisper

@pipeline phân biệt luồng suy luận với hai cơ chế thay đổi trọng số: huấn luyện bền vững và
thích nghi miền đích. Các số (1)–(6) tương ứng với sáu nhóm trong phần tổng quan quốc tế. Các nhóm có thể phối hợp
trong một hệ thống; chẳng hạn SSA điều kiện hóa encoder theo người đích.

#figure(
  image("figures/asr-interventions.svg", width: 100%),
  caption: [Vị trí can thiệp của sáu nhóm phương pháp. Mũi tên liền biểu thị luồng suy luận chính;
    mũi tên đứt biểu thị đường can thiệp hoặc thông tin bổ trợ.
    Sơ đồ khái niệm do nhóm tổng hợp từ @asrsurvey @cleanmel @conf @pixit @ssa @megaasr @dsuta @robustger @cav.],
) <pipeline>

Frontend độc lập thường nhận và trả sóng âm. Can thiệp vào Mel đòi hỏi khớp số dải, cửa sổ,
thang log và chuẩn hóa; can thiệp trạng thái ẩn còn phụ thuộc tầng encoder. Xử lý ở đầu ra
dùng điểm token, danh sách giả thuyết hoặc văn bản. Với streaming, kích thước khối và
ngữ cảnh tương lai ảnh hưởng độ trễ. @cleanmel @conf @ebats

== Khôi phục nguồn và yêu cầu đầu ra

*Speech enhancement* và *dereverberation* giảm tạp âm và vang; beamforming tận dụng thông tin
không gian từ nhiều micro. *Speech separation* ước lượng nhiều nguồn, còn *target speaker extraction*
chọn một nguồn theo thông tin chỉ dẫn. *Speaker diarization* xác định ai nói lúc nào, kể cả
hoạt động đồng thời. @beamform @vinp @pixit @ssa

Yêu cầu đầu ra quyết định phép đo phù hợp (@output-types).

#figure(
  table(
    columns: (1.15fr, 1.85fr, 1.3fr),
    table.header([Tác vụ], [Đầu ra cần có], [Đánh giá chính]),
    [Một người nói], [Một bản chép cho lời đích], [WER/CER],
    [Nhiều người nói], [Lời của mọi người, có thể là các luồng ẩn danh], [ORC-WER (ghép phát ngôn vào luồng), tùy quy cách đầu ra],
    [Bản chép gắn người], [Lời và định danh nhất quán trong phiên; thời điểm nếu yêu cầu], [cpWER, tcpWER, DER],
  ),
  caption: [Các dạng đầu ra và chỉ số tương ứng. @sot @meeteval @who],
) <output-types>

Chất lượng âm thanh và độ chính xác bản chép là hai mục tiêu khác nhau. Một bộ lọc có thể giảm
nhiễu nhưng tạo biến dạng (artifact) gây lỗi nhận dạng. Một bộ tách có thể cho tín hiệu nghe rõ
nhưng vẫn bỏ sót lời của một người. Iwamoto và cộng sự phân tích tác hại của artifact trong các
hệ được khảo sát; kết quả Conf-OA ở @conf-oa-wer cho thấy WER có thể tăng sau phục hồi. @artifacts @conf
