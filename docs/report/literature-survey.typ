= Giới thiệu

Nhận dạng tiếng nói tự động (automatic speech recognition, ASR) chuyển tín hiệu âm thanh thành văn bản.
Trong cuộc gọi, cuộc họp hoặc tương tác với thiết bị thu xa, tạp âm, vang phòng và lời của người khác
có thể làm mất hoặc sai lệch thông tin ngữ âm. Với tác vụ chép hội thoại có gán người nói và thời gian, hệ thống còn phải xác định đúng người
nói và thời điểm phát ngôn. Độ bền ASR vì vậy được xét qua mức suy giảm của đầu ra khi điều kiện
âm học thay đổi. @li2014 @who

Báo cáo khảo sát các cơ chế tăng độ bền trước nhiễu môi trường, vang và tiếng nói cạnh tranh.
Tổng quan tập trung vào cơ chế xử lý, không giới hạn ở một ngôn ngữ; phần khảo sát trong nước xét tiếng Việt.
Độ chính xác bản chép thường được đo bằng tỷ lệ lỗi từ (word error rate, WER) hoặc tỷ lệ lỗi ký tự
(character error rate, CER); các định nghĩa được trình bày ở @wer-definition.
Các số liệu trong phần tổng quan lấy từ từng nghiên cứu và giữ nguyên giao thức đánh giá của tác giả.

Báo cáo gồm hai phần. Phần một (mục 2–6) trình bày cơ sở kiến thức, tổng quan trong nước và quốc tế, so
sánh ưu nhược điểm các hướng và nguyên tắc đánh giá. Phần hai (mục 7–12) đi sâu một hướng đã chọn, với
câu hỏi trọng tâm: _tại sao tăng cường tiếng nói không phải lúc nào cũng cải thiện ASR, và làm thế nào
hạn chế tác động tiêu cực của nó?_ Nhóm cài đặt lại phương pháp hiện có, thực hiện ablation trên dữ liệu
tiếng Anh và tiếng Việt, phân tích ưu nhược điểm và đề xuất một hướng cải tiến.

= Cơ sở lý thuyết và kỹ thuật

== Tín hiệu thu và các dạng suy giảm

Gọi $s_k(t)$ là tín hiệu nguồn của người nói thứ $k$ tại thời điểm $t$, với $k = 1, ..., K$
và $K$ là số người nói. Gọi $m$ là chỉ số micro,
$h_(m,k)(t)$ là đáp ứng xung từ nguồn $k$ đến micro $m$, và $n_m(t)$ là nhiễu cộng tại micro đó.
Ký hiệu $ast$ chỉ phép chập. Trong mô hình truyền âm tuyến tính giản lược, tín hiệu quan sát tại micro $m$ là

$ x_m(t) = sum_(k=1)^K (h_(m,k) ast s_k)(t) + n_m(t). $ <acoustic-model>

Mô hình @acoustic-model biểu diễn nhiễu cộng, vang phòng và tiếng nói cạnh tranh trong cùng
một tín hiệu; chưa xét clipping, nén hoặc các biến dạng phi tuyến của thiết bị. @li2014

Ba dạng suy giảm có cơ chế và hệ quả khác nhau (@degradation-types).

#figure(
  table(
    columns: (1fr, 1.65fr, 1.65fr),
    table.header([Dạng suy giảm], [Cơ chế], [Hệ quả với ASR]),
    [Tạp âm], [Năng lượng nhiễu che khuất lời nói], [Mất âm vị, thay thế hoặc chèn từ],
    [Vang phòng], [Phản xạ kéo dài và làm chồng năng lượng của các âm kế tiếp], [Mờ ranh giới âm, sai nhận dạng],
    [Tiếng nói cạnh tranh], [Nhiều nguồn mang thông tin ngữ âm cùng tồn tại], [Bỏ sót lời, lẫn từ hoặc gán sai người],
  ),
  caption: [Các dạng suy giảm có thể đồng thời xuất hiện trong cùng bản thu. Tổng hợp từ @li2014 @who.],
) <degradation-types>

SNR (signal-to-noise ratio) là 10 lần logarit cơ số 10 của tỷ số công suất tín hiệu đích và nhiễu cộng.
SIR (signal-to-interference ratio) được tính tương tự nhưng dùng công suất tiếng nói cạnh tranh
làm mẫu số. Cả hai có đơn vị dB; cần xác định thành phần tín hiệu đích và khoảng thời gian đo.
Cùng SNR không đồng nghĩa cùng độ khó nhận dạng: phổ và thời điểm che lấp cũng có ảnh hưởng.
Thời gian vang $T_(60)$ là thời gian mức năng lượng suy giảm 60 dB.
Với hội thoại cần xét thêm tỷ lệ nói chồng và số người nói. @li2014 @vinp @who

// Cấu hình nhiễu và vang: data/silver/manifest.jsonl trong repository.
@acoustic-conditions minh họa cách ba dạng suy giảm biến đổi phổ của cùng một câu đọc. Đây là ví dụ về tín hiệu, không phải phép đo WER.

#figure(
  image("../assets/acoustic-conditions.png", width: 100%,
    alt: "Phổ của cùng tiếng đọc ở điều kiện sạch, pha tạp âm, thêm vang và trộn với tiếng nói thứ hai."),
  caption: [Ví dụ trên câu `121-121726-0000` của LibriSpeech test-clean. Từ cùng tín hiệu đích,
    tạp âm nguồn điểm từ RIRS_NOISES được trộn ở SNR 0 dB theo toàn câu và vang được thêm bằng đáp
    ứng xung RWCP. Ô nói chồng thêm 2 s đầu câu `4077-13754-0003` từ mốc 1,5 s, với SIR 0 dB
    trong khoảng trộn. Các ô dùng biến đổi Fourier thời gian ngắn (STFT) với cửa sổ Hann 25 ms và bước 10 ms, cùng thang biên độ so với đỉnh phổ
    của ô sạch. Hình do nhóm tạo từ dữ liệu LibriSpeech và RIRS_NOISES. @librispeech @rirs],
) <acoustic-conditions>

== Bộ nhận dạng và vị trí can thiệp

ASR đầu cuối thường gồm trích đặc trưng (chẳng hạn log-Mel), encoder và giải mã.
Connectionist temporal classification (CTC) cộng xác suất qua các căn chỉnh đơn điệu có token trống; transducer kết hợp biểu diễn âm thanh với lịch sử token;
attention encoder–decoder sinh token dựa trên biểu diễn âm thanh và văn bản đã sinh.
Conformer là kiến trúc encoder, còn Whisper là ví dụ encoder–decoder tự hồi quy. @asrsurvey

@pipeline phân biệt luồng suy luận với hai cơ chế thay đổi trọng số: huấn luyện bền vững và
thích nghi miền đích. Các số (1)–(6) tương ứng với sáu nhóm trong phần tổng quan quốc tế. Các nhóm có thể phối hợp
trong một hệ thống; chẳng hạn SSA điều kiện hóa encoder theo người đích.

#figure(
  image("figures/asr-interventions.svg", width: 100%),
  caption: [Vị trí can thiệp của sáu nhóm phương pháp. Mũi tên liền biểu thị luồng suy luận chính;
    mũi tên đứt biểu thị đường can thiệp hoặc thông tin bổ trợ.
    Sơ đồ khái niệm do nhóm tổng hợp từ các cơ chế trình bày ở phần tổng quan quốc tế.],
) <pipeline>

Frontend độc lập thường nhận và trả sóng âm. Can thiệp vào Mel đòi hỏi khớp số dải, cửa sổ,
thang log và chuẩn hóa; can thiệp trạng thái ẩn còn phụ thuộc tầng encoder. Xử lý ở đầu ra
dùng điểm token, danh sách giả thuyết hoặc văn bản. Với streaming, kích thước khối và
ngữ cảnh tương lai ảnh hưởng độ trễ. @cleanmel @conf

== Khôi phục nguồn và yêu cầu đầu ra

*Speech enhancement* và *dereverberation* giảm tạp âm và vang; beamforming tận dụng thông tin
không gian từ nhiều micro. *Speech separation* ước lượng nhiều nguồn, còn *target speaker extraction*
chọn một nguồn theo thông tin chỉ dẫn. *Speaker diarization* xác định ai nói lúc nào, kể cả
hoạt động đồng thời. @beamform @pixit @ssa

Yêu cầu đầu ra quyết định phép đo phù hợp (@output-types).

#figure(
  table(
    columns: (1.15fr, 1.85fr, 1.3fr),
    table.header([Tác vụ], [Đầu ra cần có], [Đánh giá chính]),
    [Một người nói], [Một bản chép cho lời đích], [WER/CER],
    [Nhiều người nói], [Lời của mọi người, có thể là các luồng ẩn danh], [ORC-WER (ghép phát ngôn vào luồng), tùy quy cách đầu ra],
    [Bản chép gắn người], [Lời và định danh nhất quán trong phiên; thời điểm nếu yêu cầu], [cpWER, tcpWER, DER],
  ),
  caption: [Các dạng đầu ra và chỉ số tương ứng. @meeteval @who],
) <output-types>

Chất lượng âm thanh và độ chính xác bản chép là hai mục tiêu khác nhau. Một bộ lọc có thể giảm
nhiễu nhưng tạo biến dạng (artifact) gây lỗi nhận dạng. Một bộ tách có thể cho tín hiệu nghe rõ
nhưng vẫn bỏ sót lời của một người. Iwamoto và cộng sự phân tích tác hại của artifact trong các
hệ được khảo sát; kết quả Conf-OA ở @conf-oa-wer cho thấy WER có thể tăng sau phục hồi. @artifacts @conf

= Tổng quan nghiên cứu quốc tế

== Phạm vi và lựa chọn công trình

Tổng quan tập trung vào các nghiên cứu về nhiễu môi trường, vang phòng và tiếng nói cạnh tranh
trong ASR. Nhóm khảo sát các công bố giai đoạn 2024–tháng 11/2026 qua cơ sở dữ liệu học thuật, kỷ yếu hội nghị,
trang nhà xuất bản và danh mục tài liệu liên quan; các công trình nền tảng được dùng để giải thích
cơ chế và thước đo. Đây là tổng quan theo chủ đề, không phải tìm kiếm hệ thống toàn bộ công bố.

Nhóm lựa chọn 11 công trình để phân tích sâu hơn dựa trên mức độ liên quan đến bài toán,
sự khác biệt về cơ chế và giá trị của bằng chứng hoặc tài nguyên đánh giá. Công bố gần đây,
uy tín của nơi xuất bản và khả năng tiếp cận bài báo, mã nguồn, checkpoint là các yếu tố
được xem xét. Không yêu cầu mọi công trình phải có mã nguồn công khai.
@focus-works phân biệt phương pháp ASR, tài nguyên phục hồi và công trình đánh giá.

#figure(
  table(
    columns: (1.45fr, 2.55fr, 1.25fr),
    table.header([Chủ đề], [Công trình trọng tâm], [Vai trò]),
    [Phục hồi một luồng], [Decoupled Monaural Robust ASR @monodecouple; CleanMel @cleanmel;
      Conf-OA @conf], [Phương pháp],
    [Phục hồi và sinh âm thanh], [ClearerVoice-Studio @clearer; UniSE @unise; QuarkAudio @quark],
      [UniSE: phương pháp phục hồi; ClearerVoice-Studio và QuarkAudio: tài nguyên],
    [Nhiều người nói], [PixIT @pixit; Elevating Robust Multi-Talker ASR @multidecouple; SSA @ssa],
      [Phương pháp],
    [Hiệu chỉnh ngôn ngữ], [RobustGER @robustger], [Phương pháp],
    [Đánh giá hội thoại], [Who Spoke What When? @who], [Thước đo],
  ),
  caption: [Mười một công trình được lựa chọn để phân tích trọng tâm; thứ tự theo chủ đề, không phải xếp hạng.],
) <focus-works>

Sáu nhóm trong @pipeline tổ chức tổng quan theo vị trí và mục tiêu can thiệp. Các nhóm chồng lấn nhau:
nhiều người nói là sự phân biệt theo tác vụ và đầu ra, còn các nhóm khác nhấn vào cơ chế hoặc vị trí can
thiệp, nên một công trình có thể thuộc hơn một nhóm (SSA vừa là nhiều người nói vừa điều kiện hóa encoder).
Các công trình bổ trợ, trong đó có Mega-ASR về huấn luyện và định tuyến, giúp làm rõ những cơ chế ngoài
phạm vi phân tích trọng tâm.

== Phục hồi âm học cho một luồng lời nói

=== Tách rời frontend và ASR

Yang, Pandey và Wang huấn luyện độc lập bộ phục hồi waveform (ARN, TF-CrossNet hoặc MP-SENet)
và WRConformer. Backend học từ tín hiệu đích phù hợp giao thức: sạch hoặc có vang nhưng không
thêm nhiễu. Thiết kế cho phép tận dụng dữ liệu đích và thay frontend mà không huấn luyện lại cả chuỗi.
Trên CHiME-2 track 2, WER trung bình qua sáu mức SNR từ −6 đến 9 dB là 5,6% với TF-CrossNet
và WRConformer học không thêm nhiễu, so với 9,2% của WRConformer học trên 320 nghìn mẫu nhiễu
không dùng frontend (Bảng 4). Trên WSJ có nhiễu và vang, WER ARN–STOI tăng từ 14,5% lên 23,0%
khi chuyển từ nhóm thời gian vang 0,2–0,4 s sang 0,8–1,0 s (Bảng 3).
Lợi ích của kiến trúc tách rời phụ thuộc chất lượng phục hồi và độ tương hợp giữa hai khối. @monodecouple

=== Phục hồi đặc trưng và kiểm soát tác hại của frontend

CleanMel dự đoán log-Mel hoặc mặt nạ tỷ số Mel từ STFT. Mạng học cấu trúc thời gian trong từng
dải và quan hệ giữa các dải. Trên CHiME-4 một kênh, cùng E-Branchformer, CleanMel-L-mask giảm WER
test-real từ 13,1% xuống 7,7% (Bảng VI). Bảng VIII cho thấy vocoder có thể tăng lỗi so với
đưa đặc trưng trực tiếp. Ưu điểm là tránh bước tái tạo waveform; giới hạn là phải khớp giao diện
đặc trưng của ASR. #link("https://github.com/Audio-WestlakeU/CleanMel/tree/asr_infer")[Mã CleanMel]. @cleanmel

Conf-OA (confidence-guided observation addition) giữ lại thông tin từ tín hiệu thô bằng cách trộn
nó với tín hiệu đã phục hồi. ASR cố định ước lượng độ tin cậy cho hai đầu vào, sau đó giải mã
tín hiệu trộn. Trọng số trộn dựa trên độ tin cậy của hai đầu vào: tín hiệu thô nhận trọng số lớn hơn khi độ tin cậy của nó tăng tương đối so với tín hiệu đã lọc. Bài báo còn xét chuyển cứng và trộn theo frame. @conf

#figure(
  image("figures/conf-oa-wer.svg", width: 88%),
  caption: [WER trên CHiME-4 test-real, kênh 5, 1.320 câu; Whisper-large và GR-KAN MP-SENet
    học trên VoiceBank-DEMAND. Vẽ lại số liệu Bảng 1 của @conf. WER-OA dùng bản chép tham chiếu
    để xác định trọng số nên chỉ là đối chứng oracle, không phải cấu hình triển khai.],
) <conf-oa-wer>

@conf-oa-wer minh họa rằng lọc âm không bảo đảm giảm WER. Conf-OA không cần huấn luyện thêm,
nhưng phải giải mã nhiều lần và dựa vào độ tin cậy chưa chắc phản ánh đúng lỗi.
Với GR-KAN MP-SENet, WER sau trộn là 5,86%, thấp hơn âm thô 6,48% (Bảng 1); khi thay frontend bằng Demucs,
WER sau trộn là 6,60%, cao hơn âm thô 6,48% (Bảng 2). Vì vậy cần giữ đối chứng âm thô và đánh giá từng cặp
frontend–backend. @conf

=== Bộ công cụ và mô hình sinh âm thanh

ClearerVoice-Studio phát hành checkpoint cho tăng cường, tách nguồn, tăng độ phân giải và trích xuất
đích. Trên DNS-2020 không vang, MossFormerGAN SE 16K đạt STOI 98,05% so với 91,52% âm thô
(Bảng 1). STOI đo độ dễ hiểu của tín hiệu; kết quả này không đo lỗi ASR.
#link("https://github.com/modelscope/ClearerVoice-Studio")[Mã và checkpoint]. @clearer

UniSE sinh token codec từ đặc trưng WavLM và token tác vụ, rồi giải mã về waveform.
Tinh chỉnh ưu tiên chất lượng nâng DNSMOS OVRL trên DNS-2020 có vang từ 3,41 lên 3,64;
tác giả ghi nhận nguy cơ giảm độ tương tự người nói khi tối ưu chất lượng quá mức (Bảng 2).
QuarkAudio dùng decoder-only LM và H-Codec cho nhiều tác vụ; WER 3,02% trên VCTK ở Bảng 6
thuộc chuyển đổi giọng nói, không phải ASR sau khử nhiễu. Hai công trình liên quan cùng hướng sinh
token, cần đối chứng bảo toàn nội dung và chi phí sinh khi dùng cho ASR.
#link("https://github.com/alibaba/unified-audio")[Unified Audio]. @unise @quark

== Tách nguồn, theo dõi người nói và nhận dạng nhiều luồng

Hai kiến trúc trong @multi-talker khác nhau ở vị trí sử dụng thông tin người nói.

#figure(
  image("figures/multi-talker.svg", width: 100%),
  caption: [Hai cách tạo bản chép nhiều người: tách và ghép luồng trước ASR (ví dụ PixIT);
    hoặc nhận dạng có điều kiện theo hoạt động người nói (ví dụ SSA).
    Sơ đồ giản lược do nhóm tổng hợp từ @pixit @ssa.],
) <multi-talker>

PixIT kết hợp permutation invariant training (PIT) cho hoạt động người nói với mixture invariant
training (MixIT) cho tách nguồn ở cửa sổ ngắn. MixIT học từ các hỗn hợp mà không cần nguồn sạch
cô lập; PIT tối ưu phép ghép nhãn không phụ thuộc thứ tự đầu ra.
Khi suy luận, diarization giúp nối luồng cục bộ thành luồng theo người trong cả cuộc họp.
Trên AMI-SDM test, cùng Whisper large-v2, cpWER (WER tối thiểu sau hoán vị các luồng theo người) giảm từ 38,3% (chép âm gốc, gán người bằng
pyannote 3.1) xuống 35,7% (diarization PixIT) và 31,7% (ASR trên luồng PixIT; Bảng 2).
Nhãn hoạt động, chất lượng ghép định danh và rò tiếng giữa các luồng là các giới hạn.
#link("https://github.com/joonaskalda/PixIT")[Mã PixIT]. @pixit

Yang và cộng sự khảo sát thiết kế tách rời cho nhiều người. Trên Libri2Mix, cùng tuyến tách,
backend học nguồn sạch đạt 5,1% WER, backend phụ thuộc nhiễu đạt 4,9% (Bảng 1).
Trên SMS-WSJ một kênh, TF-CrossNet đạt SI-SDR (tỷ số tín hiệu trên méo bất biến theo hệ số khuếch đại) 19,2 dB và WER 8,13%, còn TF-GridNet hai tầng
đạt 18,4 dB và 7,91% (Bảng 2): thứ tự theo chất lượng tín hiệu không trùng thứ tự theo WER.
Kết quả này cho thấy chất lượng tách và độ chính xác nhận dạng cần được đánh giá riêng. @multidecouple

Self-speaker adaptation (SSA) đưa mặt nạ hoạt động người
đích vào encoder, tạo các lượt nhận dạng dùng chung trọng số thay vì khôi phục từng waveform.
Trên CH109 thực, SSA đạt cpWER 26,21% so với 27,38% của diarization–ASR dùng cùng diarizer,
ở cấu hình độ trễ 1.120 ms (Bảng 5). Ưu điểm là hỗ trợ streaming; giới hạn là phụ thuộc dự đoán
hoạt động, số người và chi phí theo số luồng.
#link("https://huggingface.co/nvidia/multitalker-parakeet-streaming-0.6b-v1")[Checkpoint NeMo]. @ssa

Tawara và cộng sự bổ sung đánh giá ngữ nghĩa và phân rã lỗi theo vùng nói chồng.
Trên Mixer-6 một kênh, DiCoW và VibeVoice lần lượt đạt tcpWER 14,7% và 16,3%, nhưng tcpSemER
7,8% và 7,5%; DER (tỷ lệ lỗi phân đoạn và gán người nói) là 21,1% và 9,9% (Bảng 2). Trên DiPCo, tcpWER tương ứng 36,8% và 70,7%.
Kết quả cho thấy cần đánh giá đồng thời từ, người nói và thời điểm; đây là nghiên cứu đánh giá
chứ không phải phương pháp phục hồi âm học.
#link("https://github.com/popcornell/tcpsemer")[Cài đặt tcpSemER]. @who

== Huấn luyện bộ nhận dạng bền vững

Huấn luyện bền vững thay đổi phân phối dữ liệu hoặc mục tiêu học để giảm độ nhạy của
recognizer với nhiễu. HuBERT-VIC kéo biểu diễn của cặp sạch–nhiễu lại gần nhau bằng điều chuẩn
variance–invariance–covariance (VIC), đồng thời hạn chế co cụm và dư thừa biểu diễn. Ưu điểm là can thiệp nằm ở
giai đoạn huấn luyện nên không thêm bước nào khi suy luận; giới hạn là phải huấn luyện hoặc tinh chỉnh lại
mô hình và hiệu quả phụ thuộc nhiễu đã gặp khi học. DASH so khớp phân phối prototype giữa các tầng encoder; hai
hướng cùng minh họa học biểu diễn nhất quán. @vic @dash

Mega-ASR mở rộng mô phỏng suy giảm âm học kết hợp, huấn luyện theo giai đoạn và tối ưu theo
WER. Khi suy luận, bộ phân loại môi trường chọn Qwen3-ASR gốc hoặc adapter LoRA
(low-rank adaptation). Trên LibriSpeech test-clean, WER của mô hình gốc, luôn bật LoRA
và định tuyến lần lượt là 1,62%, 1,78% và 1,63%; trên NOIZEUS 0 dB là 23,97%, 19,80%
và 19,80% (Bảng 2–3). Định tuyến có thể hạn chế suy giảm trên âm sạch, nhưng phụ thuộc
khả năng chọn trọng số phù hợp. Bằng chứng của báo cáo kỹ thuật tập trung vào tiếng Anh
và tiếng Quan thoại. @megaasr

== Thích nghi với miền triển khai

Thích nghi lúc kiểm thử cập nhật một phần mô hình bằng dữ liệu miền đích không nhãn. Thích nghi episodic đặt
lại trạng thái theo mẫu; continual giữ trạng thái qua nhiều mẫu. DSUTA (EMNLP 2024) cho nhận dạng đầu cuối
trên tiếng nói có nhiễu kết hợp cập nhật nhanh và chậm với cơ chế đặt lại động khi phát hiện đổi miền. Ưu
điểm là dùng dữ liệu miền đích không nhãn mà không phải huấn luyện lại ngoại tuyến; giới hạn là phải cập nhật
thêm khi suy luận (độ trễ, bộ nhớ) và có nguy cơ tích lũy lỗi khi miền trôi. DMSUTA giữ ngân hàng trạng thái;
E-BATS tìm prompt bằng các lượt tính tiến. So sánh phải giữ thứ tự mẫu và ngân sách cập nhật.
@dsuta @dmsuta @ebats

== Xử lý bất định ở tầng ngôn ngữ

Rescoring chọn lại trong danh sách N-best; generative error correction (GER) có thể tạo câu mới
từ nhiều giả thuyết. RobustGER học embedding tình trạng nhiễu trong không gian văn bản bằng
chưng cất thông tin âm thanh khi huấn luyện, rồi dùng N-best và embedding để điều kiện hóa LLM.
Trên CHiME-4 test-real, Bảng 1 ghi WER 12,6% cho Whisper 1-best, 12,2% cho LM rescoring, 6,5%
cho GER và 5,6% cho RobustGER. N-best oracle 10,5% là đối chứng chọn một câu có sẵn, nên
bộ sinh có thể vượt mốc này. Phương pháp phụ thuộc chất lượng ứng viên và dữ liệu tinh chỉnh;
cần kiểm tra sửa sai tên riêng, số và phủ định khi chuyển miền hoặc ngôn ngữ.
#link("https://github.com/YUCHEN005/RobustGER")[Mã và dữ liệu]. @robustger

== Âm thanh, hình ảnh và cảm biến bổ trợ

CAV2vec (ICLR 2025) học biểu diễn âm thanh–hình ảnh bằng cách dự đoán mục tiêu lấy từ tín hiệu sạch (giáo
viên sạch) cho đầu vào âm thanh hoặc hình ảnh bị làm hỏng, để biểu diễn vẫn dùng được khi một kênh suy giảm.
Giới hạn là phải huấn luyện và suy luận nghe nhìn cần có video đồng bộ. Mảng micro cung cấp thông tin không
gian để lọc và chọn nguồn. Cả hai hướng cần thêm dữ liệu cảm biến, đồng bộ và đối chứng khi thiếu kênh hoặc
hình ảnh. @cav @beamform

= Nghiên cứu và tài nguyên tại Việt Nam

Các nghiên cứu trong nước được xét theo mức độ liên quan đến điều kiện âm học bất lợi.
PhoWhisper (VinAI) và PhoASR (Qualcomm AI Research tại Việt Nam) cũng cung cấp tài nguyên ASR
tiếng Việt để đối chiếu khả năng nhận dạng. @phowhisper @phoasr

== Bằng chứng trực tiếp về điều kiện bất lợi

Nguyễn Thu Phương, Nguyễn Thị Dung và Nguyễn Quốc Bảo (Đại học Thái Nguyên và BIVA) xây dựng
TDNN–LSTM với LF-MMI trên 200 giờ tiếng sạch và kho 2.000 giờ nhiễu thu trong nước.
Phương pháp bổ sung nhiễu và gán nhãn riêng cho vùng chỉ có nhiễu.
@viet-noise-table cho thấy phần lớn cải thiện ở VIVOS-noise đến từ tăng cường dữ liệu; thêm
nhãn nhiễu tiếp tục giảm lỗi ở VIVOS-noise và MeetingNote nhưng làm WER VLSP 2018 tăng.
Kết quả này thuộc hệ lai TDNN–LSTM; chưa xác lập mức cải thiện tương ứng trên ASR đầu cuối. @vietnoise

#figure(
  table(
    columns: (1.7fr, 1fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right, right),
    table.header([Tập kiểm thử], [S1], [S2], [S3], [S4]),
    [VLSP 2018], [6,28], [5,63], [*5,45*], [5,65],
    [VLSP 2019], [35,29], [31,71], [30,86], [*30,66*],
    [VIVOS-noise, 5 dB], [38,02], [25,90], [25,03], [*23,10*],
    [VoiceNote], [37,87], [32,84], [31,97], [*31,80*],
    [MeetingNote], [42,15], [36,40], [35,51], [*33,98*],
  ),
  caption: [WER (%) từ Bảng 1 của @vietnoise; đậm là thấp nhất mỗi hàng.
    S1: học sạch; S2: thêm nhiễu có tiếng nói/nhạc tiếng Anh; S3: thay bằng nguồn tiếng Việt;
    S4: bổ sung nhãn nhiễu.],
) <viet-noise-table>

Các công trình liên quan còn tiếp cận bài toán ở cấp dữ liệu, tín hiệu và tác vụ đầu cuối (@vn-evidence).

#figure(
  table(
    columns: (1.2fr, 1.55fr, 1.8fr),
    table.header([Công trình], [Can thiệp hoặc dữ liệu], [Bằng chứng và giới hạn]),
    [PhoWhisper @phowhisper], [Pha ESC-50 vào một nửa dữ liệu tinh chỉnh], [WER benchmark chung; thiếu đối chứng cùng mô hình có/không nhiễu],
    [Gia, Huỳnh, Hoàng @audiocharacter], [Chọn dữ liệu theo thuộc tính âm học và giọng nói], [Đánh giá khớp miền robot; chưa đủ thông tin toàn văn để đối chiếu giao thức],
    [ViASR @viasr], [Video tiếng Việt; 1.388/4.276 đoạn có nhiễu, nhạc hoặc vang], [WER/CER chung; không phân tầng theo loại hoặc mức nhiễu],
    [ViSQA @visqa], [Thêm nhiễu và hiệu ứng âm học vào kiểm thử], [Đo WER và lan truyền lỗi đến hỏi đáp; tác vụ chính là hỏi đáp],
  ),
  caption: [Các dạng bằng chứng trực tiếp và liên quan. Mỗi kết quả thuộc giao thức riêng.],
) <vn-evidence>

== Tài nguyên nhận dạng và đánh giá

PhoASR tổng hợp và lọc dữ liệu tiếng Việt, phục hồi định dạng văn bản và căn chỉnh timestamp.
Bảng 6 của bài báo cho thấy trên tập kiểm thử tinh lọc, PhoASR-whisper-small-3100h đạt
11,70% WER giữ định dạng và 8,20% WER sau chuẩn hóa; PhoWhisper-small lần lượt đạt
33,90% và 8,97%. Các số liệu phản ánh hiệu năng ASR tổng quát và quy ước chấm,
không phải bằng chứng về độ bền theo SNR hoặc vang. Checkpoint PhoASR công khai dùng
3.000 giờ thay vì 3.100 giờ do điều kiện cấp phép. @phoasr

VIVOS gồm tiếng đọc thu trong môi trường yên tĩnh, có thể làm nguồn cho đối chứng sạch–nhiễu.
Khi dùng checkpoint tiếng Việt, cần kiểm tra sự trùng lặp dữ liệu kiểm thử với dữ liệu huấn luyện.
@vivos @phowhisper @phoasr

Trong phạm vi công trình khảo sát, bằng chứng tiếng Việt tập trung vào tăng cường huấn luyện và
khớp miền. Các đối chứng có kiểm soát trên recognizer hiện đại, qua nhiều mức và loại suy giảm, còn ít
trong các công trình tiếng Việt được khảo sát. Đây là giới hạn của bằng chứng hiện có,
đặc biệt khi muốn đánh giá riêng tác động của frontend hoặc khả năng chuyển miền.

= Đối chiếu các hướng nghiên cứu

Các nghiên cứu can thiệp ở những vị trí khác nhau (@pipeline). @families tổng hợp
lợi ích và điều kiện thất bại thay vì xếp hạng WER giữa các giao thức.

#figure(
  table(
    columns: (1.25fr, 1.3fr, 1.65fr, 1.7fr),
    table.header([Hướng], [Ví dụ], [Ưu điểm], [Giới hạn]),
    [Phục hồi âm học], [Decoupled, CleanMel, Conf-OA; ClearerVoice, UniSE, QuarkAudio], [Khôi phục tín hiệu hoặc đặc trưng; tái sử dụng ASR], [Artifact; khớp đặc trưng; chất lượng âm không bảo đảm WER],
    [Nhiều người nói], [PixIT, Decoupled Multi, SSA], [Tách nguồn hoặc chọn người ngay trong ASR], [Ghép luồng, đếm người, độ trễ],
    [Huấn luyện bền vững], [HuBERT-VIC, DASH, Mega-ASR], [Biểu diễn hoặc checkpoint thích hợp nhiễu], [Chi phí học; chuyển miền; suy giảm trên âm sạch],
    [Thích nghi], [DSUTA, DMSUTA, E-BATS], [Dùng dữ liệu miền đích không nhãn], [Tích lũy lỗi, thứ tự dữ liệu, độ trễ],
    [Ngôn ngữ], [RobustGER], [Khai thác nhiều giả thuyết], [Sửa sai chi tiết; thiếu thông tin âm học],
    [Cảm biến bổ trợ], [Beamforming, CAV2vec], [Bằng chứng không gian hoặc hình ảnh], [Phần cứng, đồng bộ, mất kênh],
  ),
  caption: [Tổng hợp sáu nhóm từ các công trình đã trình bày; ưu điểm và giới hạn phụ thuộc giao thức.],
) <families>

Ba vấn đề lặp lại ở nhiều nhóm, và chúng là cơ sở để chọn hướng phân tích sâu:

- _Bảo toàn bằng chứng ngữ âm._ Phục hồi tín hiệu và nhận dạng tối ưu các mục tiêu khác nhau. CleanMel thay
  đổi giao diện đặc trưng và tránh bước tái tạo waveform; Conf-OA giữ lại quan sát gốc; ClearerVoice-Studio
  và các mô hình sinh âm thanh chủ yếu cung cấp bằng chứng chất lượng tín hiệu; trong hội thoại, PixIT ghép
  luồng sau tách còn SSA dùng thông tin hoạt động ngay trong encoder. @cleanmel @conf @clearer @unise @quark @pixit @ssa
- _Tương thích giữa frontend và backend._ Hiệu quả của một frontend phụ thuộc bộ nhận dạng phía sau và giao
  diện giữa hai khối: kiến trúc tách rời của Yang và cộng sự cho phép thay frontend mà không huấn luyện lại
  backend, còn Conf-OA và Who Spoke What When? cho thấy thứ tự hệ thống đổi theo cặp frontend–backend và theo
  thước đo. @monodecouple @conf @who
- _Khi nào và can thiệp bao nhiêu._ HuBERT-VIC và CAV2vec can thiệp lúc huấn luyện; DSUTA cập nhật trong
  lúc suy luận; Mega-ASR chọn nhánh theo môi trường; RobustGER sửa ở tầng văn bản; Conf-OA điều chỉnh mức
  trộn theo từng câu. Mỗi cách dựa vào một loại bằng chứng có sẵn tại thời điểm can thiệp. @vic @cav @dsuta @megaasr @robustger @conf

Những khác biệt này giải thích vì sao cần đọc kết quả trong từng giao thức, thay vì xếp hạng các phương pháp
chỉ bằng WER hoặc một chỉ số tín hiệu.

== Hướng được lựa chọn để phân tích chuyên sâu

Từ ba nhận xét trên, nhóm chọn hướng _phục hồi âm học cho một luồng_, cụ thể là kiểm soát tác hại của
frontend bằng Observation Addition (OA) và Conf-OA. Bốn lý do: hướng này tiếp cận trực tiếp với nhiễu
cộng; không cần huấn luyện lại bộ nhận dạng; bài báo gốc đã nêu có cấu hình làm tăng WER; và có thể thực
hiện ablation có đối chứng trong phạm vi đồ án. Phạm vi đề tài không phụ thuộc ngôn ngữ; tiếng Việt là cơ
hội thực nghiệm và ứng dụng.

Ba hướng khác được nhóm khảo sát song song trong thời gian thực hiện (định tuyến mô hình theo môi trường
trên cơ sở Mega-ASR, tách nguồn và chép nhiều người với PixIT, phục hồi đặc trưng Mel với CleanMel) chỉ
đóng vai trò bổ trợ và được tóm tắt ở Phụ lục E.

= Nguyên tắc đánh giá

== Điều kiện và dữ liệu đánh giá

Các giao thức trong tổng quan khác nhau về cách tạo suy giảm và đầu ra cần đánh giá.
CHiME-4 có phần thu thực và mô phỏng trong các nghiên cứu CleanMel, Conf-OA;
AMI cung cấp bản thu cuộc họp trong nghiên cứu PixIT. Với dữ liệu mô phỏng, bản sạch
và bản suy giảm có thể dùng cùng bản chép tham chiếu. Bản thu thực kiểm tra khả năng
xử lý điều kiện tự nhiên nhưng không nhất thiết có nguồn sạch đồng bộ. @cleanmel @conf @pixit

Vì vậy cần đọc WER cùng điều kiện thu, mức nhiễu, số người nói, recognizer và quy tắc
chuẩn hóa. WER giữa các tập hoặc các backbone khác nhau không tạo thành một bảng xếp hạng.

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
điều kiện nhiễu. @phoasr @vic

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
Các chỉ số này giúp chẩn đoán nhưng không thay thế WER/CER. @sisdr @clearer @multidecouple

== Độ tin cậy và chi phí

Đối với phương pháp chọn giữa hai đầu vào, confidence có ích khi thứ tự điểm phù hợp với
thứ tự lỗi bản chép. Các trường hợp hòa cần được phân biệt khi tính tỷ lệ chọn đúng.
Khi diễn giải điểm thành xác suất, định nghĩa biến cố, chẳng hạn bản chép không lỗi, rồi đo hiệu chuẩn
trên tập giữ riêng. Phân biệt khả năng phát hiện nhiễu với lợi ích WER của định tuyến. @conf @megaasr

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
  caption: [Ba phép so sánh trả lời ba câu hỏi khác nhau. @conf @cleanmel @megaasr],
) <comparison-types>

Các đối chứng dùng tham chiếu (oracle) đo dư địa của hệ thống và không đại diện cho chế độ triển khai.
Phép so sánh ghép cặp kiểm soát nội dung phát ngôn; độ bất định của chênh lệch có thể được ước lượng
bằng bootstrap ở cấp câu hoặc phiên, tùy đơn vị độc lập. Cỡ mẫu nhỏ giới hạn khả năng khái quát hóa.
