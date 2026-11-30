= Giới thiệu

Nhận dạng tiếng nói tự động (automatic speech recognition, ASR) chuyển tín hiệu âm thanh thành văn
bản. Trong cuộc họp, cuộc gọi hoặc tương tác với thiết bị ở xa, tín hiệu thu có thể chứa tiếng xe,
nhạc, phản xạ trong phòng và lời của người khác. Cùng một câu nói có thể được chép đúng ở điều kiện
sạch nhưng mất âm tiết, nhận nhầm từ hoặc sinh thêm lời khi điều kiện thu thay đổi. Với nhiều người
nói, hệ thống còn có thể chép đúng lời nhưng gán sai người hoặc sai thời điểm. Vì vậy, độ bền của
ASR cần được đánh giá dựa trên mức suy giảm của đầu ra được yêu cầu khi điều kiện âm học thay đổi.
@li2014 @speechbench @who

Báo cáo khảo sát các cơ chế tăng độ bền ASR đối với tạp âm môi trường, vang phòng và tiếng nói cạnh
tranh, kể cả nói chồng. Sai lệch kênh thu được xét khi ảnh hưởng đến khả năng chuyển sang điều kiện
sử dụng mới. Phạm vi cơ chế độc lập với ngôn ngữ. Tiếng Việt là một ngữ cảnh để khảo sát công trình
trong nước và có thể dùng để minh họa hoặc đánh giá thực nghiệm. Phần tổng quan đi từ nguyên nhân
mất thông tin đến các điểm can thiệp và điều kiện đánh giá. Các con số ở phần khảo sát do tác giả
công bố trong từng giao thức.

= Cơ sở lý thuyết và kỹ thuật

== Tín hiệu thu và dạng suy giảm

Một mô hình đơn giản của tín hiệu tại micro $m$ là
$ x_m(t) = sum_(k=1)^K (h_(m,k) ast s_k)(t) + n_m(t), $
trong đó $s_k$ là tiếng nói nguồn, $h_(m,k)$ là đáp ứng xung từ nguồn đến micro, $ast$ là phép chập
và $n_m$ là thành phần nhiễu cộng. Đây là mô hình xấp xỉ để phân tích. Thiết bị thực còn có đáp ứng
tần số, clipping hoặc nén. Tạp âm cộng che khuất các vùng thời gian–tần số mang thông tin. Phản xạ
muộn kéo dài năng lượng của âm trước vào âm sau, làm mờ ranh giới và biến đổi phổ. Tiếng nói cạnh
tranh có cấu trúc ngữ âm như nguồn đích, nên có thể gây cả chèn từ, chuyển người nói và bỏ sót lời
trong đoạn chồng. Một đoạn thu có thể chứa đồng thời cả ba dạng suy giảm. @li2014 @vinp @who

SNR (signal-to-noise ratio) mô tả tỷ số công suất tín hiệu và nhiễu theo dB. Khi tiếng gây nhiễu là
một người nói khác, SIR (signal-to-interference ratio) thể hiện tỷ lệ giữa nguồn đích và tiếng cạnh
tranh. Hai hỗn hợp có cùng SNR vẫn có thể gây lỗi khác nhau vì phổ, tính dừng và thời điểm che lấp
khác nhau. Với vang phòng, có thể mô tả thêm thời gian suy giảm $T_(60)$ hoặc tỷ lệ năng lượng sớm
và muộn $C_(50)$. Trong hội thoại, tỷ lệ nói chồng và số người nói bổ sung thông tin mà SNR không
thể hiện. @li2014 @vinp @audiocharacter @who

== Bộ nhận dạng và giao diện can thiệp

Bộ nhận dạng đầu cuối thường trích đặc trưng từ sóng âm, chẳng hạn log-Mel hoặc đặc trưng học được,
rồi dùng encoder để tích hợp ngữ cảnh theo thời gian. CTC cộng xác suất trên các căn chỉnh đơn điệu
có token trống. Transducer kết hợp encoder với mạng dự đoán theo lịch sử token và mạng kết hợp hai
nguồn thông tin. Attention encoder–decoder sinh token tự hồi quy dựa vào biểu diễn âm thanh và văn
bản đã sinh. Conformer là một kiến trúc encoder, có thể dùng với nhiều tiêu chí huấn luyện. Whisper
là một ví dụ encoder–decoder dùng log-Mel và tự hồi quy. Các hệ lai DNN–HMM, như hệ TDNN–LSTM trong
khảo sát tiếng Việt, vẫn có ích để diễn giải mục tiêu âm học, từ điển và mô hình ngôn ngữ tách rời.
@asrsurvey @whisper @vietnoise

Sóng âm là giao diện phổ biến cho một frontend độc lập. Can thiệp ở Mel cần khớp số dải, tham số cửa
sổ, thang log và chuẩn hóa của recognizer. Can thiệp vào trạng thái ẩn còn cần đúng encoder và tầng.
Can thiệp ở đầu ra dùng điểm token, danh sách giả thuyết *N-best* hoặc văn bản. Huấn luyện bền vững
có thể chỉ đổi checkpoint và giữ nguyên đồ thị suy luận. Các phương pháp thích nghi lúc kiểm thử cần
thêm đường cập nhật trạng thái. Với hệ trực tuyến, kích thước khối và khả năng sử dụng mẫu tương lai
ảnh hưởng độ trễ thực tế. @asrsurvey @cleanmel @conf @ebats

#figure(
  block(width: 100%, fill: rgb("#f1f5f8"), inset: 11pt, radius: 4pt)[
    #align(center)[
      *Sóng âm thu* → *Frontend* → *Đặc trưng* → *Encoder* → *Giải mã* → *Bản chép* #v(0.35em)
      #text(
        size: 9pt,
      )[Phục hồi tín hiệu hoặc chọn nguồn → phục hồi Mel hoặc latent → điều chỉnh
        điểm và giả thuyết]
    ]
  ],
  caption: [Các giao diện can thiệp trong một tuyến ASR. Frontend và hiệu chỉnh đầu ra được thêm tùy
    bài toán. Thông tin người nói và thời gian có thể được dự đoán trong bộ nhận dạng hoặc ghép vào
    đầu ra.],
) <pipeline>

== Khôi phục nguồn, chọn người nói và quy cách đầu ra

*Speech enhancement* ước lượng lời ít tạp âm hoặc ít biến dạng hơn. *Dereverberation* nhắm vào ảnh
hưởng của đáp ứng phòng, đặc biệt phần phản xạ muộn. Khi có các kênh đồng bộ, beamforming tận dụng
khác biệt về pha và thời gian đến để ưu tiên nguồn theo không gian. *Speech separation* ước lượng
các luồng nguồn trong hỗn hợp, với bài toán ghép thứ tự giữa các đầu ra và người nói. *Target
speaker extraction* chỉ phục hồi người được chọn bằng tín hiệu chỉ dẫn như mẫu giọng, hoạt động theo
thời gian hoặc video. *Speaker diarization* xác định ai nói lúc nào và có thể đánh dấu nhiều người
hoạt động đồng thời. Diarization có thể hướng dẫn bộ tách hoặc gán nhãn cho đoạn chép sau nhận dạng.
@beamform @vinp @pixit @ssa @meetreview

ASR một người nói trả về một bản chép cho nội dung đích. ASR nhiều người nói có thể xuất nhiều luồng
văn bản ẩn danh hoặc chuỗi có dấu phân cách lượt nói. Khi cần bản chép gắn người nói, mỗi đoạn hoặc
từ phải được nối với một định danh nhất quán trong phiên. Nếu ứng dụng còn cần thời điểm, hệ thống
phải xuất timestamp đủ chính xác cho phép đo tương ứng. Việc chép đủ từ, ghép đúng người và đặt đúng
thời điểm là ba yêu cầu có thể thất bại độc lập. @sot @meeteval @who

Các chỉ số tín hiệu và lỗi nhận dạng đo các mục tiêu khác nhau. Bộ lọc có thể tăng độ dễ nghe nhưng
làm mất phụ âm yếu, làm mờ chuyển tiếp âm hoặc sinh artifact ngoài phân phối huấn luyện của ASR. Bộ
tách có thể tăng tỷ lệ năng lượng nguồn nhưng để sót một cụm từ của nguồn khác. Thí nghiệm phân rã
sai số của Iwamoto và cộng sự chỉ ra tác hại của artifact so với nhiễu dư trong các hệ được khảo
sát. Kết quả Conf-OA minh họa hậu quả ở đầu ra nhận dạng khi cùng một backend nhận sóng âm thô và đã
lọc. @artifacts @conf
