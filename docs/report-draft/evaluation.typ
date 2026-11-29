= Nguyên tắc đánh giá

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
WER trung bình qua điều kiện nhiễu. @asrsurvey @meeteval @viasr @phoasr @vic

=== Bản chép gắn với người nói và thời gian

- *cpWER* (concatenated minimum-permutation WER) ghép các đoạn thành một chuỗi theo thời gian cho
  mỗi người nói. Sau đó chọn phép ghép một-một giữa luồng tham chiếu và giả thuyết sao cho tổng
  khoảng cách chỉnh sửa nhỏ nhất và chia cho tổng số từ tham chiếu. Luồng dư hoặc thiếu được ghép
  với chuỗi rỗng. Điểm này bỏ qua cách đặt tên định danh trong phiên, nhưng có thể cho phép ghép
  những từ ở xa nhau về thời gian.
- *tcpWER* (time-constrained minimum-permutation WER) áp thêm ràng buộc thời gian vào phép so khớp
  từ. Cần công bố dung sai thời gian (*collar*), cách nội suy thời điểm từ nếu chỉ có mốc đoạn và
  cách xử lý đoạn nói chồng. Có thể tính phần lỗi theo vùng chồng chia cho tổng từ để xem đóng góp
  vào lỗi toàn cục, hoặc chia cho số từ trong vùng để đo độ khó của vùng đó.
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
