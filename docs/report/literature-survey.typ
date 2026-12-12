= Giới thiệu <sec-intro>

Nhận dạng tiếng nói tự động (automatic speech recognition, ASR) ngày nay đạt tỷ lệ lỗi thấp trên tiếng đọc sạch,
nhưng các ứng dụng thật lại thu âm trong quán ăn, phòng họp, xe hơi hay qua micro đặt xa người nói. Tạp âm,
vang phòng và lời của người khác che khuất hoặc làm méo thông tin ngữ âm, khiến bản chép sai nhiều hơn.
Cách dễ nghĩ tới nhất là đặt một bộ tăng cường tiếng nói (speech enhancement, SE) trước bộ nhận dạng. Tuy vậy, bộ tăng
cường thường được tối ưu cho chất lượng nghe, không cho độ chính xác của bản chép: đầu ra có thể ít nhiễu hơn nhưng chứa
các sai lệch do xử lý (artifact) mà bộ nhận dạng chưa từng gặp khi huấn luyện, và artifact là nguyên nhân chính khiến tăng
cường một kênh làm giảm hiệu năng ASR trong các hệ được Iwamoto và cộng sự khảo sát @artifacts.

Báo cáo có hai phần. Phần đầu khảo sát các hướng tăng độ bền của ASR trước nhiễu, vang và tiếng nói cạnh tranh, kèm các nghiên cứu
và tài nguyên tại Việt Nam. Phần sau phân tích sâu một bài toán hẹp hơn: với một kênh thu và một người nói, giữ nguyên bộ tăng cường
và bộ nhận dạng có sẵn, rồi cộng lại một phần tín hiệu gốc vào tín hiệu đã tăng cường (observation addition, OA). OA cố định dùng
một trọng số chọn trên tập phát triển (dev) @ochiai2024; Conf-OA chọn trọng số cho từng câu từ độ tin cậy (confidence) của bộ nhận
dạng @conf. Câu hỏi của nhóm là: _vì sao kết hợp hai tín hiệu giúp ASR, và chọn trọng số theo từng câu bằng confidence có thêm lợi
ích so với một trọng số cố định đã hiệu chỉnh hay không?_

Nhóm cài đặt lại OA và Conf-OA mà không huấn luyện thêm mô hình nào. Thí nghiệm chính dùng Speech Robust Bench tiếng Anh với ba bộ
nhận dạng, chọn tham số trên dev và chấm trên người nói test khác dev; tiếng Việt (VIVOS) và bản thu thực (CHiME-6) chỉ để kiểm tra
chuyển điều kiện. Một trọng số cố định chọn trên dev đã cho WER thấp hơn cả tín hiệu gốc lẫn tín hiệu đã tăng cường (với wav2vec2,
nhờ lưới bổ sung hậu nghiệm), còn trọng số theo câu từ confidence chưa cho thấy lợi ích thêm rõ rệt mà phải nhận dạng gấp ba lần. Từ
đó nhóm đề xuất, nhưng chưa kiểm chứng, cách chọn trọng số theo lỗi ước lượng của chính các tín hiệu kết hợp. @sec-survey là tổng
quan, @sec-method phương pháp, @sec-exp thực nghiệm và demo, @sec-analysis phân tích và đề xuất, @sec-conclusion kết luận.

= Tổng quan nghiên cứu <sec-survey>

== Điều kiện âm học bất lợi và chỉ số đánh giá

=== Các hiện tượng âm học <sec-noise>

Tín hiệu micro thu được chứa nhiều hơn lời của người nói đích, tức người có lời cần chép. Với một micro, mô hình thường dùng là

$ y(t) = (h * s)(t) + sum_(k=1)^K (g_k * v_k)(t) + n(t), $ <eq-degraded>

trong đó $s$ là tiếng nói sạch của người nói đích, $v_k$ là lời của $K$ người nói khác, $n$ là tạp âm môi trường, $h$ và $g_k$ là
đáp ứng xung từ từng người nói đến micro, còn $*$ là phép tích chập. Đây là dạng mở rộng của mô hình "tích chập cộng nhiễu" mà
Li và cộng sự dùng để tổng quan ASR bền với nhiễu @li2014. Ba số hạng không cùng bản chất. Tạp âm là một tín hiệu độc lập được cộng
vào. Vang không thêm tín hiệu nào: nó biến đổi chính lời nói $s$ khi đi qua đáp ứng âm học của phòng. Người nói khác là một nguồn
tiếng nói thứ hai cùng dải phổ. Báo cáo gọi chung là _điều kiện âm học bất lợi_; trong tiêu đề, "nhiễu" nói về cả ba hiện tượng,
còn ở phần phân tích sâu, "nhiễu" chỉ tạp âm cộng $n$. Bản thu thực thường có cả ba cùng lúc: CHiME-6 thu các bữa tiệc tại nhà bằng
micro đặt xa, nên vừa có tạp âm sinh hoạt, vừa có vang phòng, vừa có người nói chồng @chime6. Mỗi hiện tượng được minh họa ở
@acoustic-conditions.

*Tạp âm môi trường* ($n$) là âm từ các nguồn không phải lời cần chép, như quạt, xe cộ, nhạc hay tiếng ồn quán ăn. Tạp âm cộng
thẳng vào tín hiệu nên còn gọi là nhiễu cộng. Tạp âm dừng như quạt hay nhiễu trắng có phổ gần như không đổi theo thời gian; tạp
âm không dừng như nhạc, tiếng bát đĩa hay tiếng xì xào của đám đông (babble) đổi liên tục nên khó ước lượng hơn. Tạp âm che
khuất năng lượng lời nói ở những vùng thời gian–tần số nó lấn át, làm mất âm vị. Mức tạp âm thường được mô tả bằng tỷ số tín hiệu
trên nhiễu $"SNR" = 10 log_10 (norm(s)^2 \/ norm(n)^2)$ dB: 0 dB nghĩa là hai năng lượng bằng nhau, 10 dB nghĩa là năng lượng tiếng
nói gấp mười lần năng lượng nhiễu. SNR mô tả điều kiện đầu vào chứ không đo kết quả nhận dạng, và cùng một SNR chưa chắc cùng độ
khó, vì phổ và thời điểm che lấp cũng quan trọng @li2014 @who.

*Vang phòng* ($h$) xuất hiện khi micro thu cả đường truyền thẳng lẫn các phản xạ từ tường, sàn và đồ vật, đến trễ hơn và yếu dần.
Khác với tạp âm, phần gây hại ở đây là các bản sao trễ của chính lời người nói: năng lượng của âm trước kéo dài sang âm sau, làm mờ
ranh giới âm. Vì phần này tương quan với $s$, bộ khử nhiễu cộng không xử lý trực tiếp được; các phương pháp khử vang phải khai thác
cấu trúc tích chập của $h$ @vinp. Độ vang của phòng thường được mô tả bằng RT60, thời gian để năng lượng vang giảm 60 dB sau khi
nguồn âm tắt; micro càng xa người nói thì phần phản xạ càng lớn so với đường truyền thẳng. Micro, codec và đường truyền cũng lọc
tín hiệu theo cách tương tự và thường được gộp vào $h$; khi đặc tính này khác dữ liệu huấn luyện, bộ nhận dạng gặp lệch kênh @li2014.

*Người nói cạnh tranh* ($v_k$) là người khác nói cùng lúc với người nói đích. Lời của họ có cùng dải phổ và cấu trúc ngữ âm với lời
cần chép, nên bộ nhận dạng không chỉ bỏ sót từ mà còn có thể chép đúng lời nhưng gán nhầm người, hoặc ghép từ của hai người thành một
câu. Mức lấn át được mô tả bằng tỷ số tín hiệu trên can nhiễu (SIR), tính như SNR nhưng thay $n$ bằng lời người khác. Ranh giới với
tạp âm nằm ở chỗ lời có nghe rõ và có cần chép hay không: babble gồm nhiều giọng xa, không nghe rõ lời, nên được xem là tạp âm.
Trong hội thoại, mỗi người lần lượt là người nói đích, nên đầu ra cần là bản chép của từng người, kèm thời điểm (@sec-multi[mục]).

Vì ba hiện tượng làm hỏng thông tin theo những cách khác nhau, mỗi hướng ở @sec-world[mục] nhắm tới một hoặc vài số hạng của
@eq-degraded. Phần phân tích sâu chỉ xét tạp âm với một người nói đích (@eq-signal); vang và lời nói chồng chỉ xuất hiện khi thử chuyển
sang bản thu thực.

#figure(
  placement: auto,
  image("../assets/acoustic-conditions.png", width: 70%,
    alt: "Phổ của cùng tiếng đọc ở điều kiện sạch, pha tạp âm, thêm vang và chồng tiếng nói thứ hai."),
  caption: [Phổ của cùng một câu LibriSpeech (`121-121726-0000`) khi sạch, pha tạp âm nguồn điểm ở SNR 0 dB ($n$),
    thêm vang bằng đáp ứng xung RWCP ($h$), và chồng 2 s lời của người thứ hai với năng lượng bằng người nói đích (SIR 0 dB, $v_1$).
    Các phổ dùng chung thang biên độ. Hình do nhóm tạo từ LibriSpeech và RIRS_NOISES. @librispeech @rirs],
) <acoustic-conditions>

=== Chỉ số đánh giá

Độ chính xác bản chép được đo bằng WER hoặc tỷ lệ lỗi ký tự (CER), định nghĩa ở @sec-metrics[mục]. Với hội thoại nhiều
người, cpWER ghép mỗi luồng bản chép với một người nói tham chiếu theo cách cho ít lỗi nhất rồi mới tính WER; tcpWER còn yêu cầu
từ khớp về thời điểm trong một ngưỡng dung sai; DER đo tỷ lệ thời gian bị gán sai người, bỏ sót hoặc báo nhầm lời nói @meeteval.
Các chỉ số tín hiệu đo những khía cạnh khác: SI-SDR đo độ trung thực so với dạng sóng sạch, STOI ước lượng độ dễ hiểu, DNSMOS dự đoán
điểm chất lượng cảm nhận. Chúng hữu ích để chẩn đoán nhưng không thay được WER khi đầu ra cần là văn bản @sisdr.

== Các hướng nghiên cứu trên thế giới <sec-world>

Nhóm khảo sát cơ sở dữ liệu học thuật và kỷ yếu, tập trung vào công bố từ 2024 đến tháng 11/2026 cùng một số công trình nền
tảng. Để so sánh, nhóm hình dung ASR là một chuỗi: âm thanh, biểu diễn âm học, mô hình nhận dạng, rồi bản chép. Các phương pháp
được xếp thành sáu hướng theo vị trí và cách can thiệp vào chuỗi này (@pipeline), không phải sáu nhóm loại trừ nhau: các hướng có
thể kết hợp, và một dạng suy giảm cũng có thể xử lý ở nhiều vị trí. Số liệu trích dưới đây giữ nguyên giao thức của từng bài và không dùng để xếp
hạng giữa các bài. Năm công trình RobustGER, CAV2vec (ICLR), DSUTA (EMNLP), SSA và HuBERT-VIC (Interspeech) được công bố tại hội
nghị hạng A\* hoặc A theo #link("https://portal.core.edu.au/conf-ranks/")[xếp hạng ICORE 2026], đáp ứng tiêu chí của môn học.

#figure(
  image("figures/asr-interventions.svg", width: 88%),
  caption: [Vị trí can thiệp của sáu hướng, đánh số (1)–(6) theo thứ tự các tiểu mục bên dưới. Mũi tên liền là luồng nhận dạng; mũi
    tên đứt là tác động hoặc thông tin bổ trợ. Khối xanh lá được thêm vào chuỗi nhận dạng; khối màu be tác động ngoài chuỗi nhận dạng
    (huấn luyện, thích nghi, cảm biến). Sơ đồ do nhóm tổng hợp từ các công trình trong mục này.],
) <pipeline>

=== Phục hồi tín hiệu một luồng

Hướng này giữ bộ nhận dạng và đặt bộ phục hồi phía trước; vấn đề chung là bộ phục hồi không được phá hỏng thông tin mà ASR
cần. Các công trình khác nhau ở biểu diễn mà chúng phục hồi: waveform, đặc trưng log-Mel mà bộ nhận dạng dùng, hoặc một tổng có
trọng số của tín hiệu gốc và tín hiệu đã tăng cường (@representations).

#figure(
  placement: auto,
  image("figures/signal-representations.svg", width: 90%,
    alt: "Ba hàng sơ đồ: tăng cường waveform, phục hồi log-Mel, và cộng có trọng số waveform gốc với waveform đã tăng cường."),
  caption: [Ba cách can thiệp vào tín hiệu trước ASR. $y$ là tín hiệu nhiễu, $hat(x)$ là đầu ra của bộ tăng cường, $w in [0, 1]$ là
    trọng số của $y$ và $z$ là tín hiệu kết hợp (@eq-oa). Hàng 1 theo @monodecouple, hàng 2 theo @cleanmel (đường qua vocoder để tạo
    lại waveform không vẽ), hàng 3 theo @ochiai2024 @conf. Sơ đồ do nhóm tổng hợp.],
) <representations>

_Decoupled Monaural Robust ASR_ huấn luyện riêng bộ phục hồi waveform và bộ nhận dạng, nên có thể thay bộ phục hồi mà không huấn
luyện lại cả chuỗi. Trên CHiME-2, TF-CrossNet kết hợp WRConformer học không thêm nhiễu đạt WER trung bình 5,6%, so với 9,2% của
WRConformer học trực tiếp trên dữ liệu nhiễu (Bảng 4) @monodecouple. CleanMel bỏ bước tái tạo waveform: mạng nhận phổ STFT của tín hiệu nhiễu, dự đoán log-Mel sạch và
đưa thẳng vào ASR, nên bộ nhận dạng không phải trích đặc trưng lại từ waveform. Với cùng E-Branchformer trên CHiME-4 thu thực một kênh, WER giảm từ 13,1% xuống 7,7% (Bảng VI); đi qua vocoder để
tạo lại waveform có thể làm tăng lỗi (Bảng VIII). Cái giá là phải khớp giao diện đặc trưng của ASR @cleanmel. OA can thiệp
lúc suy luận: cộng lại một phần tín hiệu gốc vào tín hiệu đã tăng cường để giữ lại thông tin bị bộ tăng cường làm mất. Iwamoto và
cộng sự đưa cách này vào ASR @artifacts, Ochiai và cộng sự phân tích tiếp và chọn trọng số trên tập phát triển @ochiai2024, còn
Conf-OA chọn trọng số theo từng câu @conf. Cách này không cần huấn luyện nhưng phụ thuộc cặp bộ tăng cường–bộ nhận dạng: trong bài Conf-OA, với GR-KAN MP-SENet, WER sau
khi kết hợp (5,86%) thấp hơn tín hiệu gốc (6,48%), còn khi thay bằng Demucs thì cao hơn (6,60%) (Bảng 1–2) @conf.

MossFormerGAN trong ClearerVoice-Studio nâng STOI trên DNS-2020 từ 91,52% lên 98,05% @clearer, nhưng đó là độ dễ hiểu chứ không phải
lỗi ASR; UniSE và QuarkAudio sinh token codec rồi giải mã về waveform @unise @quark.

=== Tách và nhận dạng nhiều người nói <sec-multi>

Khi nhiều người nói, đầu ra cần là lời của từng người, nên chất lượng tách và độ chính xác bản chép càng dễ lệch nhau. Hai cơ
chế tiêu biểu khác nhau ở chỗ có tạo waveform riêng cho từng người hay không (@multi-talker).

#figure(
  placement: auto,
  image("figures/multi-talker.svg", width: 88%,
    alt: "Hai hàng sơ đồ: PixIT tách nguồn rồi nhận dạng từng luồng; SSA nhận dạng trực tiếp hỗn hợp có điều kiện theo hoạt động từng người."),
  caption: [Hai cơ chế cho nhận dạng nhiều người nói. PixIT tạo waveform riêng cho từng người rồi nhận dạng từng luồng; SSA không
    tách waveform mà điều kiện hóa chính bộ nhận dạng theo hoạt động dự đoán của từng người. Sơ đồ do nhóm tổng hợp từ @pixit @ssa.],
) <multi-talker>

PixIT huấn luyện chung tách nguồn và hoạt động người nói trên cửa sổ ngắn, rồi dùng diarization nối các luồng cục bộ
thành luồng theo người. Trên AMI-SDM với cùng Whisper large-v2, cpWER giảm từ 38,3% (chép âm gốc) xuống 31,7%
(nhận dạng trên luồng PixIT; Bảng 2); giới hạn là rò tiếng giữa các luồng và lỗi ghép định danh @pixit.
_Elevating Robust Multi-Talker ASR_ cho thấy thứ tự theo chất lượng tách không trùng thứ tự theo WER: trên SMS-WSJ,
TF-CrossNet có SI-SDR cao hơn (19,2 so với 18,4 dB) nhưng WER cũng cao hơn (8,13% so với 7,91%) (Bảng 2) @multidecouple.
Self-speaker adaptation (SSA, Interspeech 2025) không tách waveform: mỗi bộ nhận dạng được điều kiện hóa theo hoạt động của một
người nói qua kernel chèn vào một số tầng encoder streaming, không cần mẫu giọng đăng ký. Trên CH109 thực, SSA đạt cpWER 26,21% so với 27,38% của hệ diarization–ASR dùng cùng
diarizer (Bảng 5). Ưu điểm là hỗ trợ streaming và nói chồng; nhược điểm là phụ thuộc dự đoán hoạt động người nói và chi phí
tăng theo số người @ssa. _Who Spoke What When?_ bổ sung góc nhìn đánh giá: trên Mixer-6, DiCoW có tcpWER thấp hơn VibeVoice
(14,7% so với 16,3%) nhưng sai số ngữ nghĩa lại cao hơn (7,8% so với 7,5%) (Bảng 2), nên cần chấm đồng thời từ, người nói
và thời điểm @who.

=== Huấn luyện bộ nhận dạng bền với nhiễu

Thay vì sửa tín hiệu, hướng này làm bộ nhận dạng ít nhạy với nhiễu. HuBERT-VIC (Interspeech 2025) kéo biểu diễn của cặp
câu sạch–nhiễu lại gần nhau bằng điều chuẩn variance–invariance–covariance, đồng thời giữ phương sai để tránh co cụm và giảm
tương quan giữa các chiều. Can thiệp nằm ở huấn luyện nên không tốn thêm gì lúc suy luận, nhưng phải tinh chỉnh lại mô hình
và hiệu quả phụ thuộc loại nhiễu đã gặp khi học @vic. DASH theo cùng tinh thần, so khớp phân phối prototype giữa các tầng
@dash. Mega-ASR kết hợp mô phỏng suy giảm, huấn luyện theo giai đoạn và một bộ định tuyến chọn giữa Qwen3-ASR gốc và nhánh
LoRA (bộ điều hợp hạng thấp được tinh chỉnh thêm). Trên LibriSpeech test-clean, luôn bật LoRA làm WER tăng từ 1,62% lên 1,78%, còn định tuyến giữ 1,63%; trên NOIZEUS
0 dB, định tuyến giữ được mức 19,80% của LoRA so với 23,97% của mô hình gốc (Bảng 2–3) @megaasr. Bài này gặp đúng vấn đề
mà OA cũng gặp: biết đầu vào bị suy giảm chưa đủ để biết nhánh xử lý nào cho bản chép tốt hơn.

=== Thích nghi miền lúc kiểm thử

Thích nghi lúc kiểm thử cập nhật một phần mô hình bằng dữ liệu không nhãn của miền đích. DSUTA (EMNLP 2024) dùng một mô hình
cập nhật nhanh và một mô hình chậm, kèm cơ chế đặt lại động khi phát hiện miền thay đổi, để thích nghi liên tục trên tiếng nói
có nhiễu. Ưu điểm là không cần huấn luyện lại ngoại tuyến; nhược điểm là tốn thêm bộ nhớ và thời gian cập nhật lúc suy luận,
và lỗi có thể tích lũy khi miền trôi @dsuta. DMSUTA và E-BATS mở rộng bằng ngân hàng trạng thái hoặc tìm prompt chỉ bằng lượt
tính tiến @dmsuta @ebats. Kết quả của hướng này phụ thuộc thứ tự mẫu, nên so sánh cần giữ cùng luồng dữ liệu và cùng ngân
sách cập nhật.

=== Sửa lỗi bằng mô hình ngôn ngữ

Khi tín hiệu đã mất thông tin, tầng ngôn ngữ có thể suy ra phần bị thiếu từ nhiều giả thuyết. RobustGER (ICLR 2024) dùng danh
sách N-best (N giả thuyết có điểm cao nhất) của Whisper và một embedding mô tả tình trạng nhiễu trong không gian văn bản, được chưng cất từ thông tin âm thanh
lúc huấn luyện, để điều kiện hóa mô hình ngôn ngữ lớn sinh bản chép sửa lỗi. Trên CHiME-4 thu thực, WER giảm từ 12,6%
(1-best) xuống 5,6%, thấp hơn cả việc chọn câu tốt nhất trong N-best (10,5%) (Bảng 1). Phương pháp phụ thuộc chất lượng giả
thuyết và dữ liệu tinh chỉnh, cần thêm một mô hình lớn lúc suy luận, và có nguy cơ sửa sai tên riêng, số hay phủ định khi
đổi miền @robustger.

=== Dùng thông tin ngoài một kênh âm thanh

Thông tin ngoài một kênh âm thanh có thể bù cho phần bị nhiễu che. CAV2vec (ICLR 2025) học biểu diễn nghe nhìn bằng cách cho mô
hình dự đoán mục tiêu âm thanh từ video bị suy giảm và mục tiêu hình ảnh từ âm thanh bị suy giảm, với mục tiêu do mô hình giáo
viên tạo từ đầu vào sạch. Biểu diễn nhờ đó bền hơn khi một kênh hỏng, nhưng cần video đồng bộ cả lúc huấn luyện lẫn lúc nhận
dạng @cav. Mảng micro cung cấp thông tin không gian cho beamforming; giới hạn là phần cứng, đồng bộ và mất kênh @beamform.

=== Đánh đổi giữa các hướng và lựa chọn của nhóm

@families tóm tắt sáu hướng theo hai trục đánh đổi. Trục thứ nhất là chi phí đặt ở đâu: huấn luyện lại (hướng 3), cập nhật lúc
triển khai (hướng 4), thêm tính toán lúc suy luận (bộ tăng cường trong OA, mô hình ngôn ngữ lớn trong RobustGER) hay thêm phần cứng (hướng 6). Trục thứ hai là thông tin được bảo toàn
ra sao: phục hồi tín hiệu, phục hồi đặc trưng, giữ lại tín hiệu gốc, hay suy luận lại từ nhiều giả thuyết. Một quan sát lặp lại
ở nhiều hướng là chỉ số tín hiệu tốt hơn không bảo đảm bản chép tốt hơn (ClearerVoice, Elevating Multi-Talker, vocoder của
CleanMel, Demucs trong bài Conf-OA).

#figure(
  table(
    columns: (1.5fr, 1.35fr, 1.45fr, 1.55fr),
    table.header([Hướng], [Ví dụ], [Ưu điểm], [Giới hạn]),
    [(1) Phục hồi một luồng], [Decoupled, CleanMel, OA/Conf-OA], [Dùng lại ASR có sẵn], [Artifact; chất lượng âm không bảo đảm WER],
    [(2) Nhiều người nói], [PixIT, SSA], [Tách hoặc chọn người ngay trong hệ], [Ghép luồng, đếm người, độ trễ],
    [(3) Huấn luyện bền vững], [HuBERT-VIC, Mega-ASR], [Không thêm chi phí suy luận], [Chi phí học; có thể giảm trên âm sạch],
    [(4) Thích nghi miền], [DSUTA, E-BATS], [Dùng dữ liệu đích không nhãn], [Tích lũy lỗi; phụ thuộc thứ tự],
    [(5) Tầng ngôn ngữ], [RobustGER], [Khai thác nhiều giả thuyết], [Thêm mô hình lớn; sửa sai chi tiết],
    [(6) Đa phương thức], [CAV2vec, beamforming], [Bằng chứng ngoài âm thanh], [Phần cứng, đồng bộ, mất kênh],
  ),
  caption: [Sáu hướng tiếp cận, tổng hợp từ các công trình đã trình bày.],
) <families>

Nhóm chọn OA và Conf-OA vì có thể đối chiếu trực tiếp lỗi bản chép khi thay đổi tín hiệu đầu vào và giữ nguyên các mô hình.
@sec-questions[Mục] giải thích cách nhóm kiểm tra lợi ích của việc chọn trọng số theo câu. Kết quả thử nhanh về định tuyến
Mega-ASR, PixIT và CleanMel nằm ở #link(<app-c>)[Phụ lục C].

== Nghiên cứu và tài nguyên tại Việt Nam

Trong phạm vi khảo sát, bằng chứng trực tiếp về ASR tiếng Việt trong nhiễu còn ít. Nguyễn Thu Phương và cộng sự (Đại học Thái Nguyên, BIVA) huấn luyện
hệ lai TDNN–LSTM trên 200 giờ tiếng sạch, bổ sung nhiễu thu trong nước và gán nhãn riêng cho vùng chỉ có nhiễu. Trên VIVOS-noise
5 dB, WER giảm từ 38,02% (học sạch) xuống 25,90% khi thêm dữ liệu nhiễu và 23,10% khi thêm nhãn nhiễu; phần lớn cải thiện đến
từ tăng cường dữ liệu, còn nhãn nhiễu làm WER trên VLSP 2018 tăng nhẹ (5,45% lên 5,65%) (Bảng 1) @vietnoise. Kết quả thuộc
hệ lai, chưa cho biết mức cải thiện trên ASR đầu cuối. Các công trình khác chạm tới nhiễu một cách gián tiếp: ViSQA thêm nhiễu
vào tập kiểm thử để đo lỗi lan từ ASR sang hỏi đáp @visqa; ViASR gom video có nhạc nền và vang nhưng không phân tầng kết quả
theo mức nhiễu @viasr; Gia và cộng sự chọn dữ liệu theo đặc tính âm học cho robot @audiocharacter; PhoWhisper pha nhiễu ESC-50
vào dữ liệu tinh chỉnh nhưng không đối chứng có/không nhiễu @phowhisper.

Về tài nguyên, PhoWhisper và PhoASR cung cấp mô hình ASR tiếng Việt mạnh; trên tập kiểm thử tinh lọc của PhoASR,
PhoASR-whisper-small đạt 8,20% WER sau chuẩn hóa, so với 8,97% của PhoWhisper-small (Bảng 6) @phoasr. Đây là hiệu năng chung,
không phải độ bền theo SNR hay vang. VIVOS gồm tiếng đọc thu trong môi trường yên tĩnh, phù hợp làm nguồn sạch để pha nhiễu có
kiểm soát @vivos. Như vậy, nghiên cứu trong nước tập trung vào dữ liệu huấn luyện và khớp miền; trong phạm vi khảo sát, nhóm chưa
tìm thấy phép đo có kiểm soát tác động của bộ tăng cường lên ASR tiếng Việt hiện đại. Nhóm dùng VIVOS để kiểm tra xem kết luận rút ra trên tiếng Anh có giữ khi
chuyển sang tiếng Việt hay không (@sec-transfer[mục]).
