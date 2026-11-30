= Giới thiệu <sec-intro>

Nhận dạng tiếng nói tự động (automatic speech recognition, ASR) ngày nay đạt tỷ lệ lỗi thấp trên tiếng đọc sạch,
nhưng các ứng dụng thật lại thu âm trong quán ăn, phòng họp, xe hơi hay qua micro đặt xa người nói. Tạp âm,
vang phòng và lời của người khác che khuất hoặc làm méo thông tin ngữ âm, khiến bản chép sai nhiều hơn.
Cách dễ nghĩ tới nhất là đặt một bộ tăng cường tiếng nói (speech enhancement, SE) trước bộ nhận dạng
để "làm sạch" tín hiệu. Tuy vậy, bộ tăng cường thường được tối ưu cho chất lượng nghe hoặc độ giống tín hiệu
sạch, không cho độ chính xác của bản chép. Đầu ra có thể ít nhiễu hơn nhưng chứa các sai lệch do xử lý
(artifact) mà bộ nhận dạng chưa từng gặp khi huấn luyện. Iwamoto và cộng sự cho thấy trong các hệ được khảo sát, artifact là nguyên nhân
chính khiến tăng cường một kênh làm giảm hiệu năng ASR @artifacts. Trong thí nghiệm của nhóm, cùng một bộ tăng cường
làm tỷ lệ lỗi từ (word error rate, WER) của Whisper-large-v3 tăng từ 9,08% lên 16,40% với nhiễu trắng 0 dB,
nhưng giảm từ 5,95% xuống 4,11% với nhiễu môi trường WHAM! ở cùng mức nhiễu.

Báo cáo có hai phần. Phần đầu khảo sát các hướng tăng độ bền của ASR trước nhiễu, vang và tiếng nói cạnh
tranh, không giới hạn ở một ngôn ngữ, kèm các nghiên cứu và tài nguyên tại Việt Nam. Phần sau phân tích sâu một
hướng: kiểm soát tác động của bộ tăng cường lúc suy luận bằng cách cộng lại một phần tín hiệu gốc
vào tín hiệu đã tăng cường (observation addition, OA). OA cố định dùng một trọng số chọn trên tập phát triển (dev) @ochiai2024; Conf-OA chọn
trọng số cho từng câu từ độ tin cậy (confidence) của chính bộ nhận dạng @conf. Câu hỏi nhóm đặt ra là:
_vì sao việc kết hợp hai tín hiệu giúp ASR, và chọn trọng số theo từng câu bằng confidence có thêm lợi ích so với một
trọng số cố định đã hiệu chỉnh hay không?_

Nhóm cài đặt lại OA và Conf-OA với bộ tăng cường và bộ nhận dạng dùng nguyên bản, không huấn luyện thêm.
Thí nghiệm chính dùng Speech Robust Bench tiếng Anh với ba bộ nhận dạng và người nói test giữ riêng; kết quả
được kiểm tra thêm trên tiếng Việt (VIVOS) và bản thu thực (CHiME-6). Phép phân rã tín hiệu thành thành phần
đích, nhiễu dư và artifact được dùng để giải thích vì sao kết hợp có lợi. Từ đó, nhóm đề xuất cách chọn trọng số
dựa trên lỗi ước lượng của chính các tín hiệu kết hợp. @sec-survey trình bày tổng quan; @sec-method mô tả OA và Conf-OA;
@sec-exp trình bày thực nghiệm và demo; @sec-analysis phân tích cơ chế và đề xuất cải tiến; @sec-conclusion kết luận.

= Tổng quan nghiên cứu <sec-survey>

== Vì sao bản thu thực khó nhận dạng, và đo kết quả bằng chỉ số nào?

Bản thu thực thường chịu nhiều dạng suy giảm cùng lúc (@acoustic-conditions), và mỗi dạng làm hỏng bản chép theo một cách riêng. Tạp âm che khuất năng lượng
lời nói và làm mất âm vị. Vang phòng kéo dài năng lượng của âm trước sang âm sau, làm mờ ranh giới âm.
Tiếng nói cạnh tranh mang thông tin ngữ âm thật, nên hệ thống có thể chép đúng lời nhưng gán nhầm người nói.
Micro, codec hay môi trường khác dữ liệu huấn luyện gây lệch miền. Cùng một tỷ số tín hiệu trên nhiễu
(SNR) chưa chắc cùng độ khó nhận dạng, vì phổ và thời điểm che lấp cũng quan trọng. @li2014 @who

#figure(
  image("../assets/acoustic-conditions.png", width: 92%,
    alt: "Phổ của cùng tiếng đọc ở điều kiện sạch, pha tạp âm, thêm vang và chồng tiếng nói thứ hai."),
  caption: [Phổ của cùng một câu LibriSpeech (`121-121726-0000`) khi sạch, pha tạp âm nguồn điểm ở SNR 0 dB,
    thêm vang bằng đáp ứng xung RWCP, và chồng 2 s lời của người thứ hai ở SIR 0 dB. Cùng thang biên độ.
    Hình do nhóm tạo từ LibriSpeech và RIRS_NOISES. @librispeech @rirs],
) <acoustic-conditions>

Độ chính xác bản chép được đo bằng WER hoặc tỷ lệ lỗi ký tự (CER). Với hội thoại nhiều người, cpWER và tcpWER
chấm thêm việc gán lời cho đúng người và đúng thời điểm, còn DER đo lỗi phân đoạn người nói @meeteval. Các chỉ số
tín hiệu như SI-SDR, STOI hay DNSMOS đo độ giống tín hiệu sạch hoặc chất lượng cảm nhận; chúng hữu ích để chẩn đoán
nhưng không thay được WER khi đầu ra cần là văn bản @sisdr. Chất lượng tín hiệu và độ chính xác bản chép không phải lúc nào cũng đi cùng nhau, và nhiều công trình dưới đây gặp lại đúng điều đó.

== Các nhóm nghiên cứu trên thế giới tăng độ bền cho ASR theo những hướng nào?

Nhóm khảo sát cơ sở dữ liệu học thuật và kỷ yếu, tập trung vào công bố từ 2024 đến tháng 11/2026 cùng một số
công trình nền tảng. Các phương pháp được xếp vào sáu hướng theo vị trí can thiệp trong hệ thống (@pipeline); số thứ tự (1)–(6) trong hình và trong @families tương ứng với thứ tự các tiểu mục dưới đây.
Các hướng có thể kết hợp với nhau, và dạng suy giảm (nhiễu, vang, nói chồng, lệch miền) cũng không ứng với một cách xử lý duy nhất:
cùng một dạng suy giảm có thể xử lý ở nhiều vị trí. Số liệu trích dưới đây giữ nguyên giao thức của
từng bài và không dùng để xếp hạng giữa các bài. Năm công trình RobustGER, CAV2vec (ICLR), DSUTA (EMNLP),
SSA và HuBERT-VIC (Interspeech) được công bố tại hội nghị hạng A\* hoặc A theo
#link("https://portal.core.edu.au/conf-ranks/")[xếp hạng ICORE 2026], đáp ứng tiêu chí của môn học.

#figure(
  image("figures/asr-interventions.svg", width: 96%),
  caption: [Vị trí can thiệp của sáu hướng (1)–(6). Mũi tên liền là luồng suy luận; mũi tên đứt là can thiệp
    hoặc thông tin bổ trợ. Sơ đồ do nhóm tổng hợp.],
) <pipeline>

=== Phục hồi tín hiệu một luồng mà không làm mất thông tin ASR cần

Hướng này giữ bộ nhận dạng và đặt bộ phục hồi phía trước. Vấn đề chung là làm sao để bộ phục hồi không phá hỏng
thông tin mà ASR cần, và mỗi công trình xử lý ở một khâu khác nhau. _Decoupled Monaural Robust ASR_ huấn luyện riêng bộ phục hồi waveform và bộ nhận dạng, nên có thể thay frontend mà không huấn luyện lại cả
chuỗi. Trên CHiME-2, TF-CrossNet kết hợp WRConformer học không thêm nhiễu đạt WER trung bình 5,6%, so với 9,2% của
WRConformer học trực tiếp trên dữ liệu nhiễu (Bảng 4) @monodecouple. CleanMel tránh bước tái tạo waveform: mạng dự đoán
log-Mel sạch và đưa thẳng vào ASR. Với cùng E-Branchformer trên CHiME-4 thu thực một kênh, WER giảm từ 13,1% xuống 7,7%
(Bảng VI); đi qua vocoder để tạo lại waveform có thể làm tăng lỗi (Bảng VIII). Cái giá là phải khớp giao diện đặc trưng
của ASR @cleanmel. OA và Conf-OA can thiệp lúc suy luận: cộng lại một phần tín hiệu gốc vào tín hiệu đã tăng cường để giữ lại thông
tin bị bộ tăng cường làm mất @ochiai2024 @conf. Cách này không cần huấn luyện nhưng phụ thuộc cặp frontend–backend: trong
bài Conf-OA, với GR-KAN MP-SENet, WER sau khi kết hợp (5,86%) thấp hơn tín hiệu gốc (6,48%), còn khi thay bằng Demucs thì cao hơn
(6,60%) (Bảng 1–2) @conf.

Các bộ công cụ và mô hình sinh âm thanh cho thấy chỉ số tín hiệu tăng chưa chắc kéo theo bản chép tốt hơn. ClearerVoice-Studio phát hành checkpoint
tăng cường, tách nguồn và trích xuất người nói; MossFormerGAN nâng STOI trên DNS-2020 từ 91,52% lên 98,05% @clearer,
nhưng đây là độ dễ hiểu, không phải lỗi ASR. UniSE và QuarkAudio sinh token codec rồi giải mã về waveform cho nhiều
tác vụ @unise @quark; tối ưu chất lượng cảm nhận có thể làm giảm độ tương tự người nói, nên khi dùng cho ASR cần
kiểm tra riêng việc giữ nội dung. Decoupled, CleanMel và OA cùng hướng tới bảo toàn thông tin cho nhận dạng, nhưng
đặt chi phí ở các chỗ khác nhau: huấn luyện, khớp đặc trưng, hay giải mã thêm lúc suy luận.

=== Khi nhiều người nói cùng lúc: tách nguồn, theo dõi người nói và nhận dạng từng luồng

Khi nhiều người nói, đầu ra cần là lời của từng người, nên chất lượng tách và độ chính xác bản chép càng dễ lệch nhau.
PixIT huấn luyện chung tách nguồn và hoạt động người nói trên cửa sổ ngắn, rồi dùng diarization nối các luồng cục bộ
thành luồng theo người. Trên AMI-SDM với cùng Whisper large-v2, cpWER giảm từ 38,3% (chép âm gốc) xuống 31,7%
(nhận dạng trên luồng PixIT; Bảng 2); giới hạn là rò tiếng giữa các luồng và lỗi ghép định danh @pixit.
_Elevating Robust Multi-Talker ASR_ cho thấy thứ tự theo chất lượng tách không trùng thứ tự theo WER: trên SMS-WSJ,
TF-CrossNet có SI-SDR cao hơn (19,2 so với 18,4 dB) nhưng WER cũng cao hơn (8,13% so với 7,91%) (Bảng 2) @multidecouple.
Self-speaker adaptation (SSA, Interspeech 2025) không tách waveform mà đưa mặt nạ hoạt động của người đích vào encoder
streaming để điều kiện hóa nhận dạng. Trên CH109 thực, SSA đạt cpWER 26,21% so với 27,38% của hệ diarization–ASR dùng cùng
diarizer (Bảng 5). Ưu điểm là hỗ trợ streaming và nói chồng; nhược điểm là phụ thuộc dự đoán hoạt động người nói và chi phí
tăng theo số người @ssa. _Who Spoke What When?_ bổ sung góc nhìn đánh giá: trên Mixer-6, DiCoW có tcpWER thấp hơn VibeVoice
(14,7% so với 16,3%) nhưng sai số ngữ nghĩa lại cao hơn (7,8% so với 7,5%) (Bảng 2), nên cần chấm đồng thời từ, người nói
và thời điểm @who.

=== Làm bộ nhận dạng bớt nhạy với nhiễu ngay từ khi huấn luyện

Thay vì sửa tín hiệu, hướng này làm bộ nhận dạng ít nhạy với nhiễu. HuBERT-VIC (Interspeech 2025) kéo biểu diễn của cặp
câu sạch–nhiễu lại gần nhau bằng điều chuẩn variance–invariance–covariance, đồng thời giữ phương sai để tránh co cụm và giảm
tương quan giữa các chiều. Can thiệp nằm ở huấn luyện nên không tốn thêm gì lúc suy luận, nhưng phải tinh chỉnh lại mô hình
và hiệu quả phụ thuộc loại nhiễu đã gặp khi học @vic. DASH theo cùng tinh thần, so khớp phân phối prototype giữa các tầng
@dash. Mega-ASR kết hợp mô phỏng suy giảm, huấn luyện theo giai đoạn và một bộ định tuyến chọn giữa Qwen3-ASR gốc và nhánh
LoRA. Trên LibriSpeech test-clean, luôn bật LoRA làm WER tăng từ 1,62% lên 1,78%, còn định tuyến giữ 1,63%; trên NOIZEUS
0 dB, định tuyến giữ được mức 19,80% của LoRA so với 23,97% của mô hình gốc (Bảng 2–3) @megaasr. Bài này gặp đúng vấn đề
mà OA cũng gặp: biết đầu vào bị suy giảm chưa đủ để biết nhánh xử lý nào cho bản chép tốt hơn.

=== Cho bộ nhận dạng thích nghi với miền triển khai ngay lúc kiểm thử

Thích nghi lúc kiểm thử cập nhật một phần mô hình bằng dữ liệu không nhãn của miền đích. DSUTA (EMNLP 2024) dùng một mô hình
cập nhật nhanh và một mô hình chậm, kèm cơ chế đặt lại động khi phát hiện miền thay đổi, để thích nghi liên tục trên tiếng nói
có nhiễu. Ưu điểm là không cần huấn luyện lại ngoại tuyến; nhược điểm là tốn thêm bộ nhớ và thời gian cập nhật lúc suy luận,
và lỗi có thể tích lũy khi miền trôi @dsuta. DMSUTA và E-BATS mở rộng bằng ngân hàng trạng thái hoặc tìm prompt chỉ bằng lượt
tính tiến @dmsuta @ebats. Kết quả của hướng này phụ thuộc thứ tự mẫu, nên so sánh cần giữ cùng luồng dữ liệu và cùng ngân
sách cập nhật.

=== Dùng tầng ngôn ngữ để suy ra phần tín hiệu đã mất

Khi tín hiệu đã mất thông tin, tầng ngôn ngữ có thể suy ra phần bị thiếu từ nhiều giả thuyết. RobustGER (ICLR 2024) dùng danh
sách N-best của Whisper và một embedding mô tả tình trạng nhiễu trong không gian văn bản, được chưng cất từ thông tin âm thanh
lúc huấn luyện, để điều kiện hóa mô hình ngôn ngữ lớn sinh bản chép sửa lỗi. Trên CHiME-4 thu thực, WER giảm từ 12,6%
(1-best) xuống 5,6%, thấp hơn cả việc chọn câu tốt nhất trong N-best (10,5%) (Bảng 1). Phương pháp phụ thuộc chất lượng giả
thuyết và dữ liệu tinh chỉnh, cần thêm một mô hình lớn lúc suy luận, và có nguy cơ sửa sai tên riêng, số hay phủ định khi
đổi miền @robustger.

=== Bù phần bị nhiễu che bằng thông tin ngoài một kênh âm thanh

Thông tin ngoài một kênh âm thanh có thể bù cho phần bị nhiễu che. CAV2vec (ICLR 2025) học biểu diễn nghe nhìn bằng cách cho mô
hình dự đoán mục tiêu âm thanh từ video bị suy giảm và mục tiêu hình ảnh từ âm thanh bị suy giảm, với mục tiêu do mô hình giáo
viên tạo từ đầu vào sạch. Biểu diễn nhờ đó bền hơn khi một kênh hỏng, nhưng cần video đồng bộ cả lúc huấn luyện lẫn lúc nhận
dạng @cav. Mảng micro cung cấp thông tin không gian cho beamforming; giới hạn là phần cứng, đồng bộ và mất kênh @beamform.

=== Sáu hướng đánh đổi những gì, và vì sao nhóm chọn phân tích OA?

@families tóm tắt sáu hướng theo hai trục đánh đổi. Trục thứ nhất là chi phí đặt ở đâu: huấn luyện lại (hướng 3), cập nhật lúc
triển khai (hướng 4), thêm lượt suy luận (OA, RobustGER) hay thêm phần cứng (hướng 6). Trục thứ hai là thông tin được bảo toàn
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

Nhóm chọn hướng (1), cụ thể là OA và Conf-OA, để phân tích sâu vì ba lý do. Thứ nhất, hướng này đụng thẳng vào mâu thuẫn giữa chất lượng
tín hiệu và độ chính xác bản chép. Thứ hai, OA dùng bộ tăng cường và bộ nhận dạng có sẵn, nên có thể đặt các đối chứng chặt (cùng đầu
vào, cùng bộ giải mã) để tách lợi ích của việc kết hợp khỏi lợi ích của việc chọn trọng số theo câu. Thứ ba, Conf-OA là công bố mới
(Interspeech 2026) và Bảng 1–2 của bài không có hàng OA cố định chọn trên dev, nên câu hỏi còn mở. Nhóm cũng thử nhanh ba hướng khác (định tuyến
Mega-ASR, PixIT, CleanMel); kết quả ở #link(<app-c>)[Phụ lục C].

== Ở Việt Nam đã có những nghiên cứu và tài nguyên nào về ASR trong nhiễu?

Bằng chứng trực tiếp về ASR tiếng Việt trong nhiễu còn ít. Nguyễn Thu Phương và cộng sự (Đại học Thái Nguyên, BIVA) huấn luyện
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
kiểm soát @vivos. Như vậy, nghiên cứu trong nước tập trung vào dữ liệu huấn luyện và khớp miền; tác động của bộ tăng cường lên
ASR tiếng Việt hiện đại chưa được đo có kiểm soát. Nhóm dùng VIVOS để kiểm tra xem kết luận rút ra trên tiếng Anh có giữ khi
chuyển sang tiếng Việt hay không (@sec-transfer[mục]).
