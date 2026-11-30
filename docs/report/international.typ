= Tổng quan nghiên cứu quốc tế

Sáu nhóm cơ chế trong @pipeline phân biệt vị trí và mục tiêu can thiệp. Một frontend học cùng tiêu chí ASR
vẫn thuộc nhóm phục hồi; một router chọn trọng số đã học khác với thích nghi cập nhật mô hình
theo dữ liệu đích. Các phương pháp có thể kết hợp trong cùng hệ thống. @meetsurvey @meetreview @masuyama @ssa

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

VINP ước lượng tiếng nói và đáp ứng phòng bằng prior học từ tiếng không vang; beamforming dùng
thông tin nhiều micro; SuperM2M kết hợp dữ liệu mô phỏng có nguồn đích với tái tạo hỗn hợp trên
bản thu thật. Ba hướng lần lượt xử lý vang, thông tin không gian và thiếu nguồn sạch tham chiếu.
@vinp @beamform @superm2m

=== Phục hồi đặc trưng và kiểm soát tác hại của frontend

CleanMel dự đoán log-Mel hoặc mặt nạ tỷ số Mel từ biến đổi Fourier thời gian ngắn (STFT). Mạng học cấu trúc thời gian trong từng
dải và quan hệ giữa các dải. Trên CHiME-4 một kênh, cùng E-Branchformer, CleanMel-L-mask giảm WER
test-real từ 13,1% xuống 7,7% (Bảng VI). Bảng VIII cho thấy vocoder có thể tăng lỗi so với
đưa đặc trưng trực tiếp. Ưu điểm là tránh bước tái tạo waveform; giới hạn là phải khớp giao diện
đặc trưng của ASR. Biến đổi latent bằng flow matching cũng phụ thuộc backbone và thêm bước tích phân.
#link("https://github.com/Audio-WestlakeU/CleanMel/tree/asr_infer")[Mã CleanMel]. @cleanmel @latent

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
Khi thay frontend bằng Demucs, WER sau trộn là 6,60%, cao hơn âm thô 6,48% (Bảng 2).
Vì vậy cần giữ đối chứng âm thô và đánh giá từng cặp frontend–backend. @conf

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
#link("https://github.com/joonaskalda/PixIT")[Mã PixIT]. @pit @pixit

Yang và cộng sự khảo sát thiết kế tách rời cho nhiều người. Trên Libri2Mix, cùng tuyến tách,
backend học nguồn sạch đạt 5,1% WER, backend phụ thuộc nhiễu đạt 4,9% (Bảng 1).
Trên SMS-WSJ một kênh, TF-CrossNet đạt SI-SDR (tỷ số tín hiệu trên méo bất biến theo hệ số khuếch đại) 19,2 dB và WER 8,13%, còn TF-GridNet hai tầng
đạt 18,4 dB và 7,91% (Bảng 2): thứ tự theo chất lượng tín hiệu không trùng thứ tự theo WER.
Huấn luyện chung separator với tiêu chí ASR có thể giảm sai lệch mục tiêu, nhưng làm phụ thuộc
backend hơn. @multidecouple @masuyama

Serialized output training (SOT) biểu diễn nhiều phát ngôn bằng chuỗi có dấu chuyển người. Phương pháp SSA đưa mặt nạ hoạt động người
đích vào encoder, tạo các lượt nhận dạng dùng chung trọng số thay vì khôi phục từng waveform.
Trên CH109 thực, SSA đạt cpWER 26,21% so với 27,38% của diarization–ASR dùng cùng diarizer,
ở cấu hình độ trễ 1.120 ms (Bảng 5). Ưu điểm là hỗ trợ streaming; giới hạn là phụ thuộc dự đoán
hoạt động, số người và chi phí theo số luồng.
#link("https://huggingface.co/nvidia/multitalker-parakeet-streaming-0.6b-v1")[Checkpoint NeMo]. @sot @ssa

Tawara và cộng sự bổ sung đánh giá ngữ nghĩa và phân rã lỗi theo vùng nói chồng.
Trên Mixer-6 một kênh, DiCoW và VibeVoice lần lượt đạt tcpWER 14,7% và 16,3%, nhưng tcpSemER
7,8% và 7,5%; DER (tỷ lệ lỗi phân đoạn và gán người nói) là 21,1% và 9,9% (Bảng 2). Trên DiPCo, tcpWER tương ứng 36,8% và 70,7%.
Kết quả cho thấy cần đánh giá đồng thời từ, người nói và thời điểm; đây là nghiên cứu đánh giá
chứ không phải phương pháp phục hồi âm học.
#link("https://github.com/popcornell/tcpsemer")[Cài đặt tcpSemER]. @who

== Huấn luyện bộ nhận dạng bền vững

SpecAugment che vùng thời gian–tần số, còn pha nhiễu và chập RIR tạo suy giảm ở waveform.
WavLM và R-Spin dùng biến đổi để học biểu diễn ổn định hơn. @specaugment @wavlm @rspin

HuBERT-VIC dùng teacher nhận tiếng sạch và student nhận cùng câu có nhiễu. Mục tiêu gồm
invariance (kéo biểu diễn tương ứng gần nhau), variance và covariance (hạn chế co cụm và dư thừa).
Trên LibriSpeech pha MUSAN ở bốn mức SNR 0–15 dB, với cùng LM 4-gram, WER trung bình test-clean
pha nhiễu giảm từ 7,3% xuống 5,6% so với HuBERT tiền huấn luyện có nhiễu (Bảng 1).
DASH dùng teacher cập nhật trung bình trượt và so khớp phân phối prototype qua các tầng;
WER trên test-clean pha babble 0 dB giảm từ 13,78% xuống 13,11% so với tinh chỉnh nhiễu đơn thuần
(Bảng 1). Hai giao thức khác nhau; khả năng tổng quát cần được đo trên điều kiện giữ riêng. @vic @dash

=== Mega-ASR: suy giảm kết hợp và định tuyến

Mega-ASR khởi tạo từ Qwen3-ASR-1.7B, mô phỏng bảy nhóm suy giảm đơn và kết hợp.
A2S-SFT (Acoustic-to-Semantic Progressive Supervised Fine-Tuning) huấn luyện từ encoder và khối
căn chỉnh đến mô hình ngôn ngữ lớn rồi tinh chỉnh chung. DG-WGPO (Dual-Granularity WER-Gated Policy
Optimization) điều chỉnh thưởng mức token và câu theo WER trong huấn luyện.
Khi suy luận, router phân loại âm thanh để chọn mô hình gốc hoặc bật adapter LoRA (low-rank adaptation);
ngưỡng mặc định trong mã là 0,5. @megaasr @megacode

@mega-routing đối chiếu mô hình gốc, luôn bật adapter và định tuyến trên từng tập kiểm thử.

#figure(
  table(
    columns: (1.85fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right),
    table.header([Điều kiện], [Qwen3-ASR], [Luôn LoRA], [Router]),
    [LibriSpeech test-clean], [1,62], [1,78], [1,63],
    [NOIZEUS 0 dB], [23,97], [19,80], [19,80],
    [NOIZEUS trung bình], [—], [7,52], [7,90],
  ),
  caption: [WER (%) trong Bảng 2 và 3 của @megaasr. Dấu gạch chỉ giá trị không trích ở đây.
    Các hàng thuộc các điều kiện kiểm thử khác nhau.],
) <mega-routing>

Router giúp tránh một phần suy giảm trên âm sạch, nhưng có thể bỏ lỡ lợi ích của LoRA.
Bài báo tập trung tiếng Anh và tiếng Quan thoại; cần đánh giá khi chuyển ngôn ngữ.
Mã suy luận và A2S-SFT đã được phát hành; khả năng tái lập huấn luyện còn hạn chế vì phần DG-WGPO
chưa đầy đủ và ngưỡng WER trong phần phương pháp khác phụ lục (30% và 50%).
Bản dữ liệu công khai gồm 645.925 mẫu, trong khi bài báo mô tả quy trình dựng 2,4 triệu clip.
#link("https://arxiv.org/abs/2605.19833v1")[Báo cáo kỹ thuật]. @megaasr @megacode @voicestrain

== Thích nghi với miền triển khai

Thích nghi episodic đặt lại trạng thái theo mẫu; continual giữ trạng thái qua nhiều mẫu.
DSUTA cập nhật nhanh/chậm và phát hiện đổi miền; DMSUTA giữ ngân hàng trạng thái;
E-BATS tìm prompt bằng các lượt tính tiến. Ưu điểm là sử dụng dữ liệu miền đích không cần nhãn.
Giới hạn gồm tích lũy lỗi khi đổi miền, bộ nhớ và độ trễ. So sánh phải giữ thứ tự mẫu và
ngân sách cập nhật. @dsuta @dmsuta @ebats

== Xử lý bất định ở tầng ngôn ngữ

Rescoring chọn lại trong danh sách N-best; generative error correction (GER) có thể tạo câu mới
từ nhiều giả thuyết. RobustGER học embedding tình trạng nhiễu trong không gian văn bản bằng
chưng cất thông tin âm thanh khi huấn luyện, rồi dùng N-best và embedding để điều kiện hóa LLM.
Trên CHiME-4 test-real, Bảng 1 ghi WER 12,6% cho Whisper 1-best, 12,2% cho LM rescoring, 6,5%
cho GER và 5,6% cho RobustGER. N-best oracle 10,5% là đối chứng chọn một câu có sẵn, nên
bộ sinh có thể vượt mốc này. Phương pháp phụ thuộc chất lượng ứng viên và dữ liệu tinh chỉnh;
cần kiểm tra sửa sai tên riêng, số và phủ định khi chuyển miền hoặc ngôn ngữ.
#link("https://github.com/YUCHEN005/RobustGER")[Mã và dữ liệu]. @hyporadise @robustger

== Âm thanh, hình ảnh và cảm biến bổ trợ

AV-HuBERT và CAV2vec tận dụng chuyển động môi khi âm thanh bị che; mảng micro cung cấp
thông tin không gian để lọc và chọn nguồn. Những hướng này cần thêm dữ liệu cảm biến,
đồng bộ và đối chứng khi thiếu kênh hoặc hình ảnh. @avhubert @cav @avb @beamform @meetreview
