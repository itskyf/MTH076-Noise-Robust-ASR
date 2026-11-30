= Nguyên tắc đánh giá

== Dữ liệu và tài nguyên đánh giá <data-resources>

- *Tiếng đọc và đối chứng sạch.* LibriSpeech cung cấp tiếng Anh đọc từ sách nói, có văn bản tham
  chiếu và các tập train, dev, test tách riêng. FLEURS cung cấp tiếng đọc song song đa ngôn ngữ, gồm
  cấu hình tiếng Việt, với bản văn gốc và bản chuẩn hóa. VIVOS là tiếng Việt thu trong môi trường
  yên tĩnh. Có thể đánh giá WER/CER trên các tập này hoặc giữ nguyên bản chép khi tự tạo bản nhiễu
  ghép cặp. LibriSpeech và FLEURS công bố theo CC BY 4.0, VIVOS theo CC BY-NC-SA 4.0. @librispeech
  @fleurs @vivos
- *Vật liệu mô phỏng.* MUSAN cung cấp tiếng nói, nhạc và nhiễu. RIRS_NOISES có RIR đo thực và mô
  phỏng cùng nhiễu đẳng hướng và nguồn điểm. WHAM! có nhiễu nền thu tại các địa điểm công cộng và bộ
  hỗn hợp WSJ0 hai người nói có nhiễu. Tiếng nền và RIR là nguyên liệu huấn luyện hoặc tạo kiểm thử,
  chưa có bản chép đích cho ASR. Phần nhiễu WHAM! hạn chế sử dụng thương mại và dựng hỗn hợp cần
  WSJ0 riêng. @musan @rirs @wham
- *Nhiễu và vang một người nói.* VoiceBank-DEMAND và NOIZEUS ghép tiếng sạch với nhiễu thu thực, nên
  có cặp tín hiệu để tính SI-SDR hoặc chỉ số nghe. VoiceBank-DEMAND phát hành bản chép train và test
  để có thể chấm WER/CER. NOIZEUS công bố danh sách các câu đọc. CHiME-4 cung cấp phần thu tại các
  môi trường thật và phần mô phỏng, với bản chép và giao thức chọn kênh. REVERB mô phỏng bằng cách
  chập tiếng WSJCAM0 với RIR đo trong phòng rồi cộng nhiễu nền đã thu. Phần thu thực dùng MC-WSJ-AV
  với mảng micro. Ở phần thu thật, việc có bản chép không bảo đảm có nguồn sạch đồng bộ để đo chỉ số
  tín hiệu. CHiME-4 dùng dữ liệu CHiME-3 và WSJ theo giấy phép tương ứng. Bộ dữ liệu REVERB phân
  phối qua LDC. @vbd @noizeus @chimefour @reverbench
- *Hỗn hợp nhiều người và cuộc họp.* LibriMix dựng hỗn hợp hai hoặc ba người từ LibriSpeech, có các
  đích nguồn và tùy chọn nhiễu WHAM!. SparseLibriMix là bộ kiểm thử mô phỏng với các mức nói chồng
  danh định. Khi cần cpWER, ghép bản chép nguồn theo định danh và đoạn tương ứng. AMI và AliMeeting
  là bản thu cuộc họp đa kênh có chú giải người nói và bản chép, lần lượt chủ yếu bằng tiếng Anh và
  tiếng Quan thoại. Có thể chấm cpWER/tcpWER hoặc DER với mốc thời gian phù hợp. Kênh headset ở cuộc
  họp thật vẫn có thể rò tiếng và cần căn chỉnh trước khi dùng làm tham chiếu tín hiệu. Giữ điều
  khoản dữ liệu nguồn khi tái tạo hỗn hợp. @librimix @sparselibrimix @ami @alimeeting @meeteval
- *Kiểm thử độ bền và sửa bản chép.* Speech Robust Bench tạo 114 kịch bản đánh giá biến đổi và dịch
  chuyển phân phối. Voices-in-the-Wild-Bench gồm 3.500 clip mô phỏng và 1.500 clip có nguồn thu thật
  theo bài báo, với bản chép tiếng Anh và tiếng Quan thoại. Nhãn *real* mô tả nguồn bản ghi và bản
  phát hành có cả dấu vết xử lý âm thanh, nên kiểm tra nguồn và điều khoản từng phần trước khi phân
  phối lại. Thẻ dữ liệu chưa nêu giấy phép audio. Robust-HyPoradise cung cấp N-best Whisper và văn
  bản tham chiếu để đánh giá GER. Ở tác vụ GER, WER đo bản chép trước và sau sửa. Muốn so sánh trực
  tiếp frontend phải lấy đúng audio và bản chép gốc. @speechbench @megaasr @voiceswild @robusthp
- *Đánh giá tiếng Việt ngoài tiếng đọc.* ViASR có tiếng nền và nói chồng trong một phần video nhưng
  chưa xác minh được liên kết tải công khai. G-Group vi-asr-tech-test công bố một tập test mở gồm
  508 đoạn MP3 và bản chép do bên phát hành cung cấp, với chủ đề công nghệ và giấy phép CC BY-NC
  4.0. Thẻ dữ liệu không nêu nhãn SNR hoặc quy trình thẩm định bản chép. GigaSpeech 2 có dữ liệu
  huấn luyện gán nhãn tự động và các tập dev/test tiếng Việt được chép thủ công. Bản đầy đủ yêu cầu
  chấp nhận điều khoản truy cập. Kho test công khai audio và bản chép tiếng Việt. Cả hai bản phát
  hành ghi điều khoản dùng cho nghiên cứu và giáo dục phi thương mại. #link(
    "https://huggingface.co/datasets/speechcolab/gigaspeech2-test/tree/main/vi",
  )[Tập test tiếng Việt] · #link(
    "https://huggingface.co/datasets/speechcolab/gigaspeech2-test#terms-of-access",
  )[Điều khoản tập test]. @viasr @vimd @ggroup @gigaspeech2

Các tên tập cần đi kèm chế độ thu. Chẳng hạn, VOiCES trong Bảng 2 của Mega-ASR dùng tiếng đọc phát
qua loa rồi thu lại bằng micro trong phòng, có tiếng gây nhiễu và đáp ứng đường truyền thực. Bản thu
phát lại cho phép giữ câu tham chiếu và thay điều kiện thu, trong khi bản thu cuộc họp giữ hành vi
hội thoại tự nhiên. Cần phân biệt hai loại này với bản pha số từ nguồn sạch. @voices2018 @megaasr

== Chọn thước đo theo đầu ra

=== Bản chép văn bản

Word error rate (WER) là tỷ lệ số phép thay thế $S$, xóa $D$ và chèn $I$ theo căn chỉnh Levenshtein
tối thiểu giữa giả thuyết và tham chiếu, chia cho số token tham chiếu $N$. CER (character error
rate) dùng cùng phép tính ở mức ký tự:
$ "WER" = (S + D + I) / N . $

Để tính WER gộp, cộng các lỗi và độ dài tham chiếu trước khi chia. WER có thể vượt 100% khi số từ
chèn lớn. Trung bình WER của các nhóm SNR là một phép tổng hợp khác và cần ghi rõ trọng số. Với
tiếng Việt, token theo khoảng trắng thường gần với tiếng hoặc âm tiết và có thể khác đơn vị từ ghép.
Cần nêu quy tắc tách từ, hoặc ghi rõ WER theo khoảng trắng. Khi tính CER, xác định chuẩn Unicode, có
tính khoảng trắng hay không và cách xử lý dấu. Dấu thanh và chữ cái có dấu mang thông tin từ vựng.
Nếu chuẩn hóa cách viết hoa, dấu câu hoặc dạng số, dùng cùng quy tắc cho mọi cấu hình và lưu bản
chép gốc để phân tích. N-WER trong PhoASR là WER sau chuẩn hóa văn bản. N-WER trong HuBERT-VIC là
WER trung bình qua điều kiện nhiễu. Nếu baseline có WER lớn hơn 0, mức giảm tương đối là
$ ("WER"_("base") - "WER"_("new")) / "WER"_("base") $
nhân 100%. Chênh lệch của hai tỷ lệ phần trăm là số điểm phần trăm. Với baseline bằng 0, chỉ báo cáo
chênh lệch tuyệt đối. @asrsurvey @meeteval @viasr @phoasr @vic

=== Bản chép gắn với người nói và thời gian

- *cpWER* (concatenated minimum-permutation WER) ghép các đoạn thành một chuỗi theo thời gian cho
  mỗi người nói. Sau đó chọn phép ghép một-một giữa luồng tham chiếu và giả thuyết sao cho tổng
  khoảng cách chỉnh sửa nhỏ nhất và chia cho tổng số từ tham chiếu. Luồng dư hoặc thiếu được ghép
  với chuỗi rỗng. Điểm này bỏ qua cách đặt tên định danh trong phiên, nhưng có thể cho phép ghép
  những từ ở xa nhau về thời gian.
- *tcpWER* (time-constrained minimum-permutation WER) áp thêm ràng buộc thời gian vào phép so khớp
  từ. Cần công bố dung sai thời gian (*collar*), cách nội suy thời điểm từ nếu chỉ có mốc đoạn và
  cách xử lý đoạn nói chồng. Với $E_("ov")$ lỗi được quy vào vùng chồng, $E_("ov") / N$ đo đóng góp
  vào lỗi toàn cục, còn $E_("ov") / N_("ov")$ đo tỷ lệ lỗi trong vùng chồng. Nêu cách quy lỗi chèn,
  xóa và vùng ranh giới theo phép căn chỉnh. Nếu vùng chồng không có từ tham chiếu thì tỷ lệ theo
  vùng không xác định. @who
- *DER* (diarization error rate) bằng tổng thời lượng bỏ sót lời nói, báo nhầm có lời và nhầm người,
  chia cho tổng thời lượng nói tham chiếu theo người. Trong vùng nói chồng được chấm, mỗi người đóng
  góp thời lượng hoạt động tương ứng. Cần ghi quy định tính phần chồng, vùng được chấm và collar.
  DER chấm hoạt động người nói theo thời gian, độc lập với đúng sai của từ.
- *tcpSemER* dùng căn chỉnh người nói và thời gian từ tcpWER để lập cặp đoạn. Với một cặp có cả hai
  phía, lỗi là $1 - "cosine similarity"$ giữa embedding câu, nhân số từ tham chiếu. Đoạn bị xóa toàn
  bộ hoặc chèn toàn bộ bị tính theo độ dài của phía hiện diện. Tổng lỗi được chia cho tổng số từ
  tham chiếu. Đây là thước đo bổ sung cho lỗi phá vỡ ý nghĩa và phụ thuộc sentence encoder. Khi áp
  dụng cho tiếng Việt, độ nhạy với phủ định, số, tên riêng và biến thể dấu cần được kiểm tra trực
  tiếp. @meeteval @who @pixit

Các điểm này trả lời các câu hỏi khác nhau. Một bản chép có thể được chấm tốt hơn bằng cpWER dù
timestamp lệch, hoặc có DER thấp dù một số từ quan trọng bị chép sai. Bởi vậy cần công bố điểm theo
yêu cầu đầu ra, và bổ sung phân tích lỗi định danh so với lỗi từ vựng khi diễn giải kết quả.
@meeteval @who

=== Chất lượng và độ tách của tín hiệu

SI-SDR (scale-invariant signal-to-distortion ratio) đo tỷ số năng lượng của thành phần chiếu ước
lượng lên nguồn tham chiếu so với phần dư, tính bằng dB. Với nguồn $s$ và ước lượng $hat(s)$, đặt
$s_("proj") = alpha s$ với $alpha = (sum_i hat(s)_i s_i) / (sum_i s_i^2)$.
$ "SI-SDR" = 10 log_10 (norm(s_("proj"))^2 / norm(hat(s) - s_("proj"))^2). $

Cần ghi quy ước loại thành phần trung bình trước khi tính. SI-SDRi lấy SI-SDR sau xử lý trừ điểm của
hỗn hợp trước xử lý theo cùng tham chiếu. Với nhiều nguồn, phải công bố tiêu chí ghép đầu ra–tham
chiếu, quy ước căn chỉnh thời gian và đích sạch, chẳng hạn thành phần đường truyền trực tiếp. SDR
theo các cách triển khai khác có thể xử lý bộ lọc hoặc độ méo khác SI-SDR. STOI ước lượng độ dễ
hiểu, còn PESQ và DNSMOS phản ánh các khía cạnh của chất lượng cảm nhận. DNSMOS là điểm dự đoán
không cần nguồn sạch. Các chỉ số tín hiệu giúp chẩn đoán, còn khả năng chép đúng được đo bằng chỉ số
nhận dạng trên đúng đầu ra của tác vụ. @sisdr @cleanmel @clearer @multidecouple

== Độ tin cậy và chi phí suy luận

Xếp hạng độ tin cậy kiểm tra liệu điểm cao hơn có chọn được bản chép ít lỗi hơn trong cặp. Báo số
cặp có cùng lỗi, số cặp hòa về điểm và tỷ lệ chọn đúng trên các cặp còn lại. Hiệu chuẩn cần định
nghĩa biến cố, chẳng hạn bản chép không có lỗi hoặc bật LoRA có lợi hơn trên cùng câu. Với điểm diễn
giải thành xác suất, dùng biểu đồ độ tin cậy và ECE (expected calibration error) trên tập giữ riêng.
Điểm trung bình log-xác suất token, entropy hoặc xác suất đầu vào có nhiễu không tự động là xác suất
bản chép đúng. Với Conf-OA, cần ghi rõ token timestamp, token kết thúc và cách gộp theo đoạn. Với
Mega-ASR, phân biệt độ chính xác phát hiện nhiễu với lợi ích WER của quyết định định tuyến. @conf
@megaasr
@calibration

RTF là thời gian xử lý chia cho thời lượng âm thanh. Báo cáo RTF đầu cuối của tuyến, kèm phần cứng,
precision, batch size, cách warm-up và phạm vi tính thời gian, đặc biệt khi có nhiều lượt giải mã.
Độ trễ trực tuyến cần ghi mốc từ lúc nhận đủ âm thanh đến token đầu hoặc bản chép ổn định, cùng độ
trễ đệm và look-ahead. VRAM đỉnh cần nêu phương pháp đo. Bộ cấp phát tensor của PyTorch, bộ nhớ giữ
trong cache và bộ nhớ tiến trình do công cụ GPU quan sát có phạm vi khác nhau. So sánh các tuyến
dưới cùng cách đo và điều kiện tải. @ssa @megaasr

== Phân biệt ba mục đích của đối chứng

- *So sánh baseline* hỏi phương pháp có cải thiện so với một tuyến tham chiếu hay không. Với một
  frontend, baseline tự nhiên là âm gốc đi vào cùng checkpoint ASR, giữ giải mã, tiền xử lý và chuẩn
  hóa bản chép. Khi hai hệ dùng khác số kênh, dữ liệu huấn luyện hoặc model, ghi rõ khác biệt để xác
  định phạm vi kết luận.
- *Đánh giá độ bền* hỏi hiệu năng suy giảm bao nhiêu khi điều kiện thay đổi. Một bộ đối chứng có thể
  gồm âm sạch hoặc âm gốc, các mức SNR, loại nhiễu, mức vang, nói chồng hoặc kết hợp, tùy câu hỏi.
  Cặp biến đổi từ cùng bản ghi kiểm soát nội dung, còn tập thực kiểm tra chuyển miền. Khi có điều
  kiện sạch, báo cáo đồng thời WER tuyệt đối và mức thay đổi so với sạch. Tách kết quả theo điều
  kiện đã gặp và chưa gặp, và mô tả cách gộp. @speechbench @robustreal
- *Ablation study* hỏi thành phần nào gây ra phần thay đổi. Bắt đầu từ hệ đầy đủ rồi bỏ hoặc thay
  một thành phần, giữ backbone, dữ liệu và các biến còn lại tương thích. Nếu thay đổi đòi huấn luyện
  lại, ghi lịch và ngân sách. Ví dụ, so sánh trộn theo tin cậy với trọng số cố định hoặc chuyển cứng
  có ý nghĩa về cơ chế chọn thông tin, còn so sánh với âm thô trước hết là so sánh baseline. @conf
  @cleanmel

Chọn cấu hình trên tập phát triển hoặc theo quy tắc xác định trước. Bản sạch đích, speaker label
chuẩn và WER theo từng tham chiếu kiểm thử có thể dùng như điều kiện oracle báo cáo riêng. Với bản
ghi dài, đo cả lỗi theo phiên, ghi rõ khi số lượt giải mã hoặc ngân sách suy luận khác nhau và đo độ
trễ hoặc real-time factor nếu chúng ảnh hưởng demo. Đối chứng ghép cặp có thể dùng bootstrap ở cấp
câu hoặc phiên, tùy đơn vị độc lập, để ước lượng độ bất định của chênh lệch. Phân tích định tính một
số trường hợp chèn, xóa, sai tên riêng, sai dấu thanh hoặc gán sai người giúp nối kết chỉ số với lỗi
quan sát được. @conf @meetreview @robustreal @who
