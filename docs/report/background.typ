= Giới thiệu

Nhận dạng tiếng nói tự động (automatic speech recognition, ASR) chuyển tín hiệu âm thanh thành văn bản.
Trong cuộc gọi, cuộc họp hoặc tương tác với thiết bị thu xa, tạp âm, vang phòng và lời của người khác
có thể làm mất hoặc sai lệch thông tin ngữ âm. Với hội thoại, hệ thống còn phải xác định đúng người
nói và thời điểm phát ngôn. Độ bền ASR vì vậy được xét qua mức suy giảm của đầu ra khi điều kiện
âm học thay đổi. @li2014 @speechbench @who

Báo cáo khảo sát các cơ chế tăng độ bền trước nhiễu môi trường, vang và tiếng nói cạnh tranh.
Phạm vi cơ chế độc lập với ngôn ngữ; tiếng Việt là một ngữ cảnh khảo sát và thực nghiệm.
Các kết quả trong phần tổng quan là số liệu do tác giả công bố, theo giao thức riêng của từng nghiên cứu.

= Cơ sở lý thuyết và kỹ thuật

== Tín hiệu thu và các dạng suy giảm

Gọi $s_k(t)$ là tín hiệu nguồn của người nói thứ $k$ tại thời điểm $t$, $K$ là số người nói,
$h_(m,k)(t)$ là đáp ứng xung từ nguồn $k$ đến micro $m$, và $n_m(t)$ là nhiễu cộng tại micro đó.
Ký hiệu $ast$ chỉ phép chập. Trong mô hình truyền âm tuyến tính giản lược, tín hiệu quan sát tại micro $m$ là

$ x_m(t) = sum_(k=1)^K (h_(m,k) ast s_k)(t) + n_m(t). $ <acoustic-model>

Phương trình này là quy ước của báo cáo để mô tả ba dạng suy giảm, không phải công thức trích nguyên văn.
Nó chưa mô hình hóa clipping, nén hoặc các biến dạng phi tuyến của thiết bị. @li2014 @vinp

#figure(
  table(
    columns: (1fr, 1.65fr, 1.65fr),
    table.header([Dạng suy giảm], [Cơ chế], [Hệ quả với ASR]),
    [Tạp âm], [Năng lượng nhiễu che khuất lời nói], [Mất âm vị, thay thế hoặc chèn từ],
    [Vang phòng], [Phản xạ kéo dài và làm chồng năng lượng của các âm kế tiếp], [Mờ ranh giới âm, sai nhận dạng],
    [Tiếng nói cạnh tranh], [Nhiều nguồn mang thông tin ngữ âm cùng tồn tại], [Bỏ sót lời, lẫn từ hoặc gán sai người],
  ),
  caption: [Các dạng suy giảm có thể đồng thời xuất hiện trong cùng bản thu. Tổng hợp từ @li2014 @vinp @who.],
)

SNR (signal-to-noise ratio) là tỷ số công suất tín hiệu đích và nhiễu cộng, tính theo dB.
SIR (signal-to-interference ratio) dùng tiếng nói cạnh tranh làm mẫu số thay cho nhiễu cộng.
Cùng SNR không đồng nghĩa cùng độ khó nhận dạng: phổ và thời điểm che lấp cũng có ảnh hưởng.
Thời gian vang $T_(60)$ là thời gian mức năng lượng suy giảm 60 dB; độ rõ $C_(50)$ là tỷ số
năng lượng đáp ứng xung trong 50 ms đầu so với phần sau, tính theo dB.
Với hội thoại cần xét thêm tỷ lệ nói chồng và số người nói. @li2014 @vinp @audiocharacter @who

== Bộ nhận dạng và vị trí can thiệp

ASR đầu cuối thường gồm trích đặc trưng (chẳng hạn log-Mel), encoder và giải mã.
CTC cộng xác suất qua các căn chỉnh đơn điệu; transducer kết hợp biểu diễn âm thanh với lịch sử token;
attention encoder–decoder sinh token dựa trên biểu diễn âm thanh và văn bản đã sinh.
Conformer là kiến trúc encoder, còn Whisper là ví dụ encoder–decoder tự hồi quy. @asrsurvey @whisper

@pipeline phân biệt luồng suy luận với hai cơ chế thay đổi trọng số: huấn luyện bền vững và
thích nghi miền đích. Sáu nhóm trong tổng quan có thể phối hợp; sơ đồ không phải kiến trúc của một paper.

#figure(
  image("figures/asr-interventions.svg", width: 100%),
  caption: [Vị trí can thiệp của sáu nhóm phương pháp. Mũi tên liền biểu thị luồng suy luận;
    mũi tên đứt biểu thị tác động lên mô hình hoặc cung cấp thông tin bổ trợ.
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

#figure(
  table(
    columns: (1.15fr, 1.85fr, 1.3fr),
    table.header([Tác vụ], [Đầu ra cần có], [Đánh giá chính]),
    [Một người nói], [Một bản chép cho lời đích], [WER/CER],
    [Nhiều người nói], [Lời của mọi người, có thể là các luồng ẩn danh], [WER theo quy cách luồng],
    [Bản chép gắn người], [Lời và định danh nhất quán trong phiên; thời điểm nếu yêu cầu], [cpWER, tcpWER, DER],
  ),
  caption: [Chọn yêu cầu đầu ra trước khi chọn phương pháp và chỉ số. @sot @meeteval @who],
)

Chất lượng âm thanh và độ chính xác bản chép là hai mục tiêu khác nhau. Một bộ lọc có thể giảm
nhiễu nhưng tạo biến dạng (artifact) gây lỗi nhận dạng. Một bộ tách có thể cho tín hiệu nghe rõ
nhưng vẫn bỏ sót lời của một người. Iwamoto và cộng sự phân tích tác hại của artifact trong các
hệ được khảo sát; Conf-OA cho thấy hậu quả qua WER của cùng một backend. @artifacts @conf
