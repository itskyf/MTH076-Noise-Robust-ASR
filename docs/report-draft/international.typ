= Tổng quan nghiên cứu quốc tế

Có sáu nhóm cơ chế được dùng để tổ chức tổng quan. Phục hồi âm học xử lý chất lượng của tín hiệu
đích. Nhận dạng nhiều người nói xử lý việc phân bổ lời giữa các nguồn và có thể bao gồm tách nguồn.
Huấn luyện bền vững thay đổi những gì recognizer học được, còn thích nghi dùng dữ liệu miền đích để
thay đổi trạng thái trước hoặc trong suy luận. Hiệu chỉnh ngôn ngữ, hợp nhất giả thuyết và cảm biến
bổ trợ bổ sung bằng chứng ở các tầng khác. Cách phân nhóm này làm rõ hai ranh giới thường bị nhầm.
Một separator học với ASR teacher cố định vẫn là can thiệp frontend. Một mô-đun đổi biểu diễn theo
hoạt động người nói mà giữ nguyên trọng số khi suy luận thực hiện điều kiện hóa đầu vào. @meetsurvey
@meetreview @masuyama @ssa

== Phục hồi âm học cho một luồng lời nói

=== Tách rời bộ phục hồi và bộ nhận dạng

Yang, Pandey và Wang huấn luyện độc lập frontend ước lượng sóng âm và backend WRConformer. Attention
Recurrent Network (ARN) dùng các khối hồi quy và attention trên tín hiệu đã phân khung. Frontend
được huấn luyện có giám sát bằng các cặp hỗn hợp–đích, với hàm mất mát phase-constrained magnitude
(PCM). Nghiên cứu cũng xét chọn checkpoint theo STOI và thay frontend bằng TF-CrossNet hoặc
MP-SENet. Backend dùng đặc trưng log-Mel từ đầu ra và được huấn luyện trên tiếng nói đích phù hợp
với bài toán, chẳng hạn tiếng sạch không vang trên WSJ hoặc tiếng có vang nhưng không thêm nhiễu
trong giao thức khử nhiễu CHiME-2. Suy luận chỉ cần tín hiệu thu. Thiết kế này cho phép dùng dữ liệu
tiếng sạch dồi dào để huấn luyện recognizer và thay frontend mà không huấn luyện lại cả chuỗi.
@monodecouple

Ở track 2 CHiME-2, WER trung bình qua sáu mức SNR từ −6 đến 9 dB là 5,6% với TF-CrossNet và
WRConformer học trên tín hiệu không bổ sung nhiễu, so với 9,2% của WRConformer huấn luyện trên 320
nghìn mẫu có nhiễu mà không có frontend (Bảng 4). Bảng 8 trên CHiME-4 test-real cũng cho thấy WER
của Whisper-small giảm từ 11,0% xuống 8,3% với frontend của nghiên cứu. Trong Bảng 3 trên WSJ có
đồng thời vang và nhiễu, WER của cấu hình tách rời ARN–STOI tăng từ 14,5% ở nhóm $T_(60)$ 0,2–0,4 s
lên 23,0% ở nhóm 0,8–1,0 s. Độ khó còn lại khi vang mạnh là đáng kể. Các đối chứng cho thấy vai trò
của chất lượng frontend, dữ liệu huấn luyện và độ tương hợp giữa hai khối. @monodecouple

Phục hồi mục tiêu trực tiếp có thể thay bằng mô hình hóa nguyên nhân suy giảm. VINP kết hợp prior
tiếng nói không vang học bằng mạng và mô hình chập trong miền thời gian–tần số để ước lượng đồng
thời tiếng nói và đáp ứng phòng. Ở nhiều micro, bộ ước lượng mặt nạ có thể cung cấp ma trận hiệp
phương sai cho beamformer. Dữ liệu huấn luyện cũng quyết định độ chuyển miền. SuperM2M phối hợp giám
sát trên hỗn hợp mô phỏng có nguồn tách với tái tạo hỗn hợp trên bản thu thật, nơi thiếu nguồn tham
chiếu. Ba hướng xử lý ba điều kiện khác nhau gồm vang, thông tin không gian và thiếu đích sạch ngoài
thực tế. @vinp @beamform @superm2m

=== Giao tiếp bằng đặc trưng và giữ lại quan sát gốc

CleanMel phục hồi trực tiếp phổ Mel. Các khối mô hình hóa theo dải hẹp học cấu trúc thời gian trong
một dải, còn khối liên dải học quan hệ giữa các tần số. Mạng nhận thành phần thực và ảo của STFT.
Mục tiêu huấn luyện là dự đoán log-Mel sạch với mất mát sai số tuyệt đối hoặc ước lượng mặt nạ tỷ số
Mel. Dữ liệu huấn luyện gồm hỗn hợp với đáp ứng phòng và tiếng nhiễu. Đặc trưng đã phục hồi có thể
đưa thẳng vào ASR hoặc đổi về waveform bằng vocoder khi cần giao diện âm thanh. Ở CHiME-4 một kênh
với E-Branchformer cố định, CleanMel-L-mask giảm WER test-real từ 13,1% xuống 7,7% và test-simulated
từ 15,3% xuống 9,6% (Bảng VI). Bảng VIII cho thấy bước vocoder có thể tăng WER so với đưa đặc trưng
trực tiếp. Bảng IX cho thấy tinh chỉnh riêng frontend, riêng ASR hoặc cả hai đều hạ WER test-real từ
9,3% xuống 8,8% với bản S-mask. Mức tương đương trên tập này và lịch tinh chỉnh khác nhau giới hạn
kết luận về ưu thế của huấn luyện chung. Một lựa chọn tương tự ở tầng sâu hơn dùng flow matching để
biến đổi trạng thái ẩn nhiễu về trạng thái sạch của một encoder cố định, với chi phí thêm các bước
tích phân và phụ thuộc vào backbone. #link(
  "https://github.com/Audio-WestlakeU/CleanMel/tree/asr_infer",
)[Mã CleanMel cho ASR]. @cleanmel @latent

Conf-OA khai thác bằng chứng âm học mà bộ lọc có thể đã loại bỏ. Với sóng âm thô $y$ và đã phục hồi
$hat(x)$ cùng trục thời gian, hệ thống giải mã hai đầu vào, lấy độ tin cậy từ điểm của recognizer
rồi dùng tỷ lệ độ tin cậy để trộn hai sóng âm trước lượt giải mã cuối. Với Whisper, lấy hàm mũ của
log-xác suất trung bình theo đoạn rồi gộp theo số token để tính độ tin cậy cả câu. Phương án chuyển
cứng chọn một đầu vào. Phương án theo frame thay đổi tỷ lệ trộn theo thời gian. Các biến thể suy
luận này dùng trọng số ASR cố định và không cần huấn luyện bộ dự đoán hệ số riêng. @conf

Ở kênh 5 của CHiME-4 test-real (1.320 câu), frontend GR-KAN MP-SENet huấn luyện trên
VoiceBank-DEMAND làm WER của Whisper-large tăng từ 6,48% lên 15,75% khi chỉ dùng bản đã lọc. Conf-OA
giảm xuống 5,86%, còn biến thể dùng bản tham chiếu để tính trọng số theo WER đạt 5,36% (Bảng 1).
Thay bằng Demucs cho 6,60% sau trộn, cao hơn tín hiệu thô (Bảng 2). Với Wav2Vec2, Bảng 4 cũng cho
WER cao hơn khi trộn theo frame thay cho theo câu trong cả bốn ô được báo cáo. Độ tin cậy có thể sai
thứ tự giữa hai đầu vào, đặc biệt khi recognizer chép lưu loát một bản sai. Bài báo ghi
Whisper-large và chưa xác định biến thể cụ thể của checkpoint. Số lượt giải mã, tính đồng bộ của
waveform và độ biến thiên của hệ số theo thời gian đều ảnh hưởng giá trị thực tế của cách trộn.
@conf

=== Bộ công cụ và phục hồi sinh tín hiệu

ClearerVoice-Studio là bộ công cụ gồm các checkpoint và giao diện cho tăng cường, tách nguồn, tăng
độ phân giải và trích xuất đích bằng video. FRCRN mô hình hóa phổ phức với hồi quy theo tần số. Họ
MossFormer dùng attention cục bộ và toàn cục, và MossFormer2 bổ sung hồi quy. Quá trình huấn luyện
thay đổi theo tác vụ và dùng cả dữ liệu công khai lẫn nội bộ. Bảng 1 của bài báo cho STOI 98,05% với
MossFormerGAN SE 16K và 91,52% trên tín hiệu thô của DNS-2020 không vang, ở SNR mô phỏng 0–25 dB.
Bài báo đánh giá theo chất lượng âm, khả năng nghe hiểu hoặc độ tách tùy tác vụ. Muốn dùng bộ công
cụ làm baseline ASR cần ghép đúng chức năng, tần số lấy mẫu và đo lỗi của recognizer đích. #link(
  "https://github.com/modelscope/ClearerVoice-Studio",
)[Mã và checkpoint chính thức]. @clearer

UniSE chuyển từ dự đoán trực tiếp waveform hoặc mặt nạ sang sinh token codec. Mô hình nhận đặc trưng
WavLM cố định của tín hiệu suy giảm và, trong chế độ trích xuất đích, của mẫu giọng tham chiếu.
Token tác vụ điều khiển bộ sinh tự hồi quy. BiCodec tạo token toàn cục liên quan đến giọng và token
ngữ nghĩa biến thiên theo thời gian làm nhãn huấn luyện, rồi giải mã các token dự đoán về waveform
khi suy luận. Hàm mất mát dự đoán token được bổ sung bằng tinh chỉnh ưu tiên theo giai đoạn với
DNSMOS, NISQA và độ tương tự người nói tùy tác vụ. Bài báo đánh giá phục hồi trên DNS-2020 và URGENT
2025, trích xuất trên Libri2Mix và tách trên Libri2Mix cùng WSJ0-2mix. Ví dụ ở DNS-2020 có vang,
DNSMOS OVRL của TF-GridNet là 2,63, UniSE là 3,41 và UniSE sau tinh chỉnh ưu tiên là 3,64 (Bảng 2).
Bài báo ghi nhận điểm độ tương tự người nói có thể giảm mạnh khi tối ưu ưu tiên chất lượng quá mức.
Đánh giá ASR cần kiểm tra thêm việc giữ nguyên nội dung. Mô hình dùng ngữ cảnh toàn đoạn và quá
trình sinh tự hồi quy nên khả năng đáp ứng yêu cầu streaming nghiêm ngặt còn hạn chế. #link(
  "https://github.com/alibaba/unified-audio/tree/main/QuarkAudio-UniSE",
)[Mã UniSE]. @unise

QuarkAudio là báo cáo kỹ thuật về nền tảng sinh và xử lý âm thanh đa tác vụ, với decoder-only LM
điều kiện hóa theo chế độ và H-Codec tích hợp biểu diễn tự giám sát. H-Codec có cơ chế tốc độ frame
động và hỗ trợ tín hiệu đến 48 kHz. UniSE mô tả BiCodec trong thí nghiệm của bài báo. Hai tài liệu
liên quan về hướng sinh token và có tác giả chung, vì vậy các benchmark tương tự cung cấp bằng chứng
về hai cấu hình trong cùng dòng nghiên cứu. Bảng 6 của QuarkAudio báo cáo DNSMOS OVRL 3,41 cho phục
hồi trên DNS-2020 có vang. WER 3,02% ở cùng bảng thuộc *voice conversion* trên VCTK. Kết quả đó có ý
nghĩa về bảo toàn nội dung trong chuyển đổi giọng, còn số đo ASR sau khử nhiễu cần một phép thử
riêng. #link("https://github.com/alibaba/unified-audio")[Mã và tài nguyên QuarkAudio]. @quark

== Tách nguồn, theo dõi người nói và nhận dạng nhiều luồng

=== Tách rồi nhận dạng

Permutation invariant training (PIT) tối thiểu hóa mất mát trên các phép ghép giữa luồng dự đoán và
nguồn tham chiếu. MixIT có thể học từ bản thu thật bằng cách trộn các hỗn hợp đã có và yêu cầu các
nhóm đầu ra cộng lại thành hai hỗn hợp ban đầu. Cách học thứ hai giảm nhu cầu nguồn sạch cô lập,
nhưng có thể tách quá nhiều luồng nếu chỉ tối ưu tái tạo hỗn hợp. PixIT kết hợp PIT cho nhãn hoạt
động người nói và MixIT cho tách nguồn trên các cửa sổ ngắn. Hai nhánh dùng chung biểu diễn có đặc
trưng WavLM. Khi suy luận, mô hình dùng thông tin định danh từ diarization để ghép luồng cục bộ
thành luồng nhất quán trên cả cuộc họp. Nhãn diarization dùng khi huấn luyện, còn hệ thống dự đoán
hoạt động lúc suy luận. @pit @pixit

Trong đánh giá AMI và AliMeeting, tác giả PixIT đưa các luồng phục hồi vào recognizer có sẵn và đối
chiếu lỗi văn bản với các đầu vào từ tín hiệu gốc hoặc phương án tách đối chứng. Trên AMI-SDM test
với Whisper large-v2, cpWER là 38,3% khi chép âm gốc rồi gán người bằng pyannote 3.1, 35,7% khi gán
người bằng diarization PixIT và 31,7% khi chép trên luồng đã tách bởi PixIT (Bảng 2). Trên
AliMeeting kênh 1 với Whisper large-v2, cpCER giữa phương án pyannote và phương án chép luồng PixIT
là 65,1% và 48,3% (Bảng 4). Giá trị của PixIT là khai thác cuộc họp thật cho huấn luyện và duy trì
định danh khi ghép cửa sổ. Nhãn hoạt động, chất lượng gán định danh và phần rò sang luồng khác vẫn
chi phối kết quả. #link("https://github.com/joonaskalda/PixIT")[Mã đi kèm bài báo]. @pixit

Yang và cộng sự khảo sát tách rời frontend–backend cho nhiều người nói, với TF-CrossNet hoặc
SpatialNet và, trên LibriCSS, tách nguồn dựa vào diarization (SSND). Bài báo dùng các đích nguồn như
thành phần đường truyền trực tiếp, huấn luyện separator bằng tiêu chí miền phổ và SI-SDR trong các
cấu hình thích hợp, rồi đưa từng luồng vào ASR huấn luyện sạch, nhiễu hoặc đa điều kiện để so sánh.
Trên Libri2Mix test, cặp tách nguồn và backend huấn luyện trên nguồn sạch Libri2Mix đạt 5,1% WER,
backend huấn luyện phụ thuộc nhiễu đạt 4,9%, còn SOT-WavLM-Conformer được báo cáo ở 17,1% (Bảng 1
của bản tác giả). So sánh sạch–nhiễu trong cùng tuyến cho thấy hai backend có kết quả gần nhau. So
với SOT, nhiều thành phần và dữ liệu thay đổi cùng lúc. Trên SMS-WSJ một kênh, TF-CrossNet có SI-SDR
19,2 dB và WER 8,13%, còn TF-GridNet hai tầng có 18,4 dB và WER 7,91% (Bảng 2). Phân tích theo SNR,
$T_(60)$ và số kênh trên SMS-WSJ-Large cho thấy vùng có lợi của backend sạch rộng hơn khi separator
mạnh hơn, trong khi vang cao và nhiễu mạnh gây bất lợi cho cấu hình một kênh. @multidecouple

Trên LibriCSS, SSND có diarization dự đoán MC-EEND và backend E2E-SSL đạt 2,92% cpWER trung bình
theo giao thức Bảng 7. Thay bằng biên oracle có nới 250 ms đạt 2,13%, cho thấy dư địa ở chế độ phân
đoạn đặc quyền. @multidecouple

Huấn luyện chung là một phương án khi mục tiêu tách âm và nhận dạng lệch nhau. Masuyama và cộng sự
tích hợp TF-GridNet với biểu diễn WavLM rồi tinh chỉnh tiêu chí nhận dạng trên chuỗi. Ưu điểm tiềm
năng là giảm artifact có hại cho encoder. Đổi lại, bộ tách phụ thuộc hơn vào backend và việc thay
checkpoint cần đánh giá lại. Lựa chọn giữa huấn luyện tách rời và phối hợp phụ thuộc chất lượng
nguồn sau tách, dữ liệu ghép cặp và mục đích tái sử dụng mô-đun. @masuyama @multidecouple

=== Nhận dạng trực tiếp có điều kiện theo người nói

Serialized output training (SOT) biểu diễn các câu chồng lấn bằng một chuỗi đầu ra có dấu chuyển
người nói. SSA thực hiện chọn tiếng nói ngay trong recognizer bằng một mặt nạ hoạt động theo frame.
Mặt nạ điều khiển các phép chiếu tuyến tính cùng đường residual để đưa thông tin người đích vào
encoder. Mỗi lượt huấn luyện dùng hỗn hợp và một người đích, giữ tiêu chí nhận dạng của mô hình cơ
sở. Khi suy luận nhiều người, diarizer tạo vết hoạt động và các bản sao tính toán của ASR dùng chung
trọng số để nhận dạng từng người. Cấu hình streaming ghép Sortformer và FastConformer Transducer có
cache. Mẫu giọng đăng ký trước và nguồn waveform đã tách không xuất hiện ở đầu vào của phương pháp.
@sot @ssa

Trên LibriSpeechMix offline, SSA đạt cpWER 2,2%, 2,8% và 5,0% tương ứng 1, 2 và 3 nguồn. Bảng 2 ghi
3,3%, 4,3% và 6,0% cho E2E-SA với kích thước mô hình khác. Ở CH109 thực, tại cấu hình độ trễ 1.120
ms mà tác giả báo cáo, SSA đạt cpWER 26,21% so với 27,38% của tuyến diarization–ASR dùng cùng
diarizer (Bảng 5). Cấu hình nhiều người cần thêm tính toán theo số luồng kích hoạt. Sai sót về vết
hoạt động, số người và ranh giới có thể chuyển thành sai sót nhận dạng. Các mốc độ trễ của bài báo
gắn với cấu hình streaming cụ thể. #link(
  "https://huggingface.co/nvidia/multitalker-parakeet-streaming-0.6b-v1",
)[Checkpoint đa người nói trong hệ sinh thái NeMo]. @ssa

=== Đọc kết quả nhận dạng hội thoại

Tawara và cộng sự phát triển chỉ số tcpSemER và cách phân rã lỗi theo vùng nói chồng, rồi đối chiếu
pipeline mô-đun, spoken LLM chuyên biệt và mô hình đa phương thức đa năng trên Mixer-6, NOTSOFAR-1
và DiPCo. Trên Mixer-6 một kênh, DiCoW và VibeVoice lần lượt có tcpWER 14,7% và 16,3%, nhưng
tcpSemER 7,8% và 7,5%, DER 21,1% và 9,9% (Bảng 2). Trên DiPCo một kênh, tcpWER lần lượt là 36,8% và
70,7%. Các thước đo xếp thứ tự khác nhau vì chấm nội dung từ vựng, tương tự ngữ nghĩa và người nói
theo các tiêu chí khác nhau. Việc phân tầng theo nói chồng giúp xác định phần sai số do đầu ra của
người nói cạnh tranh. Bài báo cung cấp phương pháp đánh giá và bằng chứng về các điểm yếu của hệ
thống, đặc biệt trong điều kiện thu xa và nhiều người. #link(
  "https://github.com/popcornell/tcpsemer",
)[Cài đặt tcpSemER]. @who

== Huấn luyện bộ nhận dạng bền vững

Tăng cường dữ liệu tạo điều kiện để recognizer tiếp xúc với biến dạng khi học. SpecAugment che vùng
thời gian và tần số trong đặc trưng, còn mô phỏng âm học trộn nhiễu hoặc chập RIR để kiểm soát dạng
suy giảm. Whisper dùng dữ liệu đa ngôn ngữ, đa tác vụ, với giám sát yếu quy mô lớn. Với học tự giám
sát, WavLM trộn tiếng cạnh tranh và nhiễu ở đầu vào trong khi duy trì đích dự đoán từ tiếng nói
nguồn. R-Spin tối ưu tính nhất quán của các đơn vị âm học trên những phiên bản biến đổi về người nói
và nhiễu, đồng thời dùng các đơn vị dài hơn làm đích phụ. Những thiết kế này đưa tính bền vững vào
đặc trưng hoặc quyết định của recognizer, với chi phí chính ở giai đoạn huấn luyện. Phân phối nhiễu
dùng khi học và lượng dữ liệu vẫn ảnh hưởng đến khả năng chuyển miền. Speech Robust Bench mở rộng
đánh giá sang 114 kịch bản có nhiễu, biến đổi và sai lệch phân phối. Kết quả giữa các mô hình cho
thấy cần chỉ rõ dạng suy giảm đang xét thay vì suy độ bền từ kết quả trên một tập kiểm thử.
@specaugment @whisper @wavlm @rspin @speechbench

HuBERT-VIC dùng cặp sạch–nhiễu và các thành phần variance, invariance, covariance để hướng biểu diễn
nhiễu về nội dung ổn định đồng thời tránh nghiệm suy biến. Trên LibriSpeech pha MUSAN (babble, nhạc
và nhiễu tự nhiên, 0–15 dB), HuBERT-VIC và HuBERT tiền huấn luyện với nhiễu dùng cùng giao thức nhận
dạng và LM 4-gram. Trung bình WER trên các điều kiện nhiễu giảm từ 7,3% xuống 5,6% với bản có nhiễu
của test-clean, và từ 17,4% xuống 15,1% với bản có nhiễu của test-other (Bảng 1). Các tên tập chỉ
nguồn câu nói trước khi pha nhiễu. Một biến thể bổ sung, DASH, chưng cất giữa nhánh sạch và nhiễu ở
nhiều tầng để duy trì thông tin ASR trên dải biểu diễn. Nhu cầu giữ thông tin phụ thuộc đầu ra. Loại
bỏ dấu hiệu người nói có thể hữu ích cho nhận dạng một nguồn, trong khi nhận dạng có gán người nói
cần giữ hoặc truy xuất dấu hiệu đó ở nhánh khác. @vic @dash @ssa

== Thích nghi với miền triển khai

Thích nghi có thể diễn ra trước triển khai với dữ liệu miền đích hoặc trong quá trình kiểm thử khi
chỉ có âm thanh chưa gán nhãn. Thích nghi episodic đặt lại mô hình cho từng mẫu. Thích nghi
continual mang trạng thái qua nhiều mẫu để tận dụng tính liên tục của miền. DSUTA kết hợp cập nhật
nhanh cho câu hiện tại với cập nhật chậm dựa trên bộ đệm, kèm tiêu chí phát hiện thay đổi và đặt lại
mô hình. Trên chuỗi nhiễu MD-Hard, WER trung bình qua ba lượt của mô hình gốc, DSUTA và DSUTA có đặt
lại động lần lượt là 74,6%, 45,6% và 39,8% (Bảng 2). Việc đặt lại theo ranh giới miền biết trước là
một đối chứng oracle. DMSUTA giữ ngân hàng trạng thái và dùng độ tin cậy để chọn, cập nhật hoặc loại
trạng thái, hướng đến tình huống các miền lặp lại. @dsuta @dmsuta

E-BATS tìm prompt cho encoder CTC qua các lượt chạy tiến mà không lan truyền ngược. Phương pháp dùng
tìm kiếm CMA-ES, tổ hợp entropy với căn chỉnh đặc trưng cấp câu và token, rồi làm trơn trạng thái
tìm kiếm giữa các câu. Trên CHiME-3 mixed với Wav2Vec2-CTC-Base, WER gốc là 34,2%, E-BATS đạt 24,3%
và DSUTA đạt 24,1% (Bảng 1). Đổi bộ tối ưu gradient lấy nhiều lượt tính tiến làm thay đổi bộ nhớ và
độ trễ theo cách phụ thuộc phần cứng. Trong một luồng nhiễu thay đổi, thứ tự mẫu, số lượt cập nhật
và quy tắc đặt lại phải được xem như thành phần của hệ thống. Giảm entropy bằng tín hiệu tự sinh
cũng có thể củng cố giả thuyết sai. @ebats @dsuta

== Xử lý bất định ở tầng ngôn ngữ

Tích hợp LM trong giải mã điều chỉnh điểm giữa các token, còn rescoring chọn lại trong danh sách ứng
viên. Generative error correction (GER) có thể kết hợp các mảnh đúng từ nhiều ứng viên. HyPoradise
chuẩn hóa bài toán từ danh sách N-best sang bản chép tham chiếu. RobustGER mở rộng sang năm bộ dữ
liệu nhiễu, gồm CHiME-4, VoiceBank-DEMAND, NOIZEUS, LibriSpeech-FreeSound và RATS. Mô hình đo chênh
lệch các biểu diễn câu và token giữa các giả thuyết Whisper để tạo embedding cho tình trạng nhiễu
trong không gian văn bản. Trong huấn luyện, tín hiệu âm thanh cung cấp đích chưng cất thông qua ước
lượng thông tin tương hỗ. Khi suy luận, bộ hiệu chỉnh dùng N-best và embedding suy từ các giả thuyết
để điều kiện hóa LLM đã tinh chỉnh. @hyporadise @robustger

Trong Bảng 1 với LLaMA-2-7B, WER CHiME-4 test-real là 12,6% cho Whisper 1-best, 12,2% cho LM
rescoring, 6,5% cho GER và 5,6% cho RobustGER. Tác giả dùng cặp giả thuyết–bản tham chiếu từ tập
huấn luyện CHiME-4 để tinh chỉnh cho miền này. Mốc N-best oracle 10,5% dùng bản tham chiếu để chọn
một câu có sẵn, kiểm tra dư địa của rescoring thuần túy. Một bộ sinh có thể kết hợp lựa chọn giữa
các câu nên có thể vượt mốc đó. Khi mọi giả thuyết đều bỏ sót chi tiết hoặc lệch theo cùng một cách,
đa dạng giả thuyết đánh giá thiếu mức độ bất định. Kết quả trên tiếng Anh mới xác lập giá trị trong
các giao thức đã khảo sát. Đánh giá khi chuyển ngôn ngữ cần đo cả các lần sửa sai tên riêng, số, phủ
định và từ đúng ban đầu. #link("https://github.com/YUCHEN005/RobustGER")[Mã và dữ liệu RobustGER].
@robustger

== Âm thanh, hình ảnh và cảm biến bổ trợ

Chuyển động môi có thể bổ sung thông tin phát âm khi âm thanh bị che. AV-HuBERT học biểu diễn tự
giám sát từ đặc trưng hai phương thức và các đích cụm bị che. CAV2vec huấn luyện student nhận đầu
vào bị suy giảm và bắt chước teacher có đầu vào sạch, đồng thời dự đoán đích sạch của phương thức
kia để tăng khả năng bù trừ. Trên LRS3 với nhiễu âm thanh từ −10 đến 10 dB và video có che khuất
bằng vật thể kèm nhiễu hình ảnh, WER trung bình qua bốn loại nhiễu âm thanh và năm mốc SNR giảm từ
6,0% của AV-HuBERT xuống 5,1% (Bảng 1a). Bằng chứng gắn với video đồng bộ, dữ liệu và quy trình tiền
huấn luyện của nghiên cứu. @avhubert @cav

Video có thể mờ, bị che, mất frame hoặc nối nhầm khuôn mặt với luồng tiếng. Nghiên cứu MultiVSR đối
chiếu trên các điều kiện chưa thấy và cho thấy đánh giá trên LRS3 đơn lẻ cung cấp thông tin hạn chế
về khả năng chuyển miền. Với cuộc họp, tín hiệu khuôn mặt còn giúp chọn nguồn. ClearerVoice-Studio
đưa đặc trưng hình ảnh vào mạng trích xuất người đích. Với hạ tầng chỉ có nhiều micro, thông tin
không gian từ mảng thu có thể hỗ trợ tách và lọc mà không cần video. Khi so sánh cần ghi rõ cấu hình
quan sát, và đánh giá phương án hoạt động khi cảm biến bổ trợ bị thiếu. @avb @clearer @beamform
@meetreview
