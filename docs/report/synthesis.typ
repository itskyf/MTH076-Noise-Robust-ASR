= Đối chiếu các hướng nghiên cứu

Các nhóm phương pháp thay đổi những phần khác nhau của hệ ASR. Vì thế, đơn vị so sánh có ích là
phép đối chứng giữ nguyên giao thức. CleanMel, Conf-OA và RobustGER đều có kết quả trên CHiME-4 với
các giao diện, recognizer và quy trình giải mã khác nhau. Mức giảm WER chỉ có ý nghĩa khi đọc cùng
đối chứng của từng nghiên cứu.
@cleanmel @conf @robustger

#figure(
  table(
    columns: (1.3fr, 1.9fr, 2.3fr),
    table.header([Hướng], [Bằng chứng tiêu biểu], [Điều kiện quyết định cách đọc]),
    [Phục hồi âm học], [CleanMel và Conf-OA đối chiếu các đường đầu vào với cùng ASR.
      @cleanmel @conf], [Cần đặc trưng tương thích và đối chứng với âm thô. Điểm chất lượng âm
      giúp tìm nguồn lỗi của bản chép.],
    [Nhận dạng nhiều người], [PixIT tách luồng trước ASR, còn SSA dùng hoạt động từng người trong
      encoder. @pixit @ssa], [Ghép phiên, nói chồng và độ trễ ảnh hưởng đến kết quả. Chấm cả từ
      lẫn người nói khi đầu ra đòi hỏi hai thông tin.],
    [Huấn luyện bền vững], [HuBERT-VIC đo lợi ích của học biểu diễn ghép cặp sạch–nhiễu. @vic],
    [Hiệu quả phụ thuộc phân phối nhiễu khi học. Cần ghi điểm trên âm sạch và điều kiện giữ riêng.],
    [Thích nghi triển khai], [DSUTA dùng dữ liệu đến tuần tự để thích nghi miền. @dsuta],
    [Thứ tự miền, trạng thái tích lũy và độ trễ phải được kiểm soát.],
    [Hiệu chỉnh ngôn ngữ], [RobustGER dùng danh sách giả thuyết để sửa bản chép. @robustger],
    [Phụ thuộc chất lượng ứng viên. Kiểm tra các ca sửa sai tên, số và phủ định.],
    [Cảm biến bổ trợ], [Beamforming dùng khác biệt giữa các kênh, còn CAV2vec học từ âm thanh và
      hình ảnh. @beamform @cav], [Cần phần cứng và đồng bộ. Cần kiểm tra khi kênh hoặc hình ảnh bị
      thiếu hoặc suy giảm.],
  ),
  caption: [Bằng chứng và điều kiện đánh giá của sáu nhóm phương pháp.],
) <families>

Hai dạng sai lệch nổi bật qua các nghiên cứu là thông tin bị mất ngay ở đầu vào và thông tin còn
trong tín hiệu nhưng đi sai đường trong hệ thống. Với phục hồi một luồng, cần đối chiếu âm thô và âm
đã xử lý trước khi quy ảnh hưởng cho một khối cụ thể. Khi có nhiều người nói, nên kiểm tra tách nguồn,
ghép định danh và nhận dạng bằng các đối chứng riêng. Với bộ định tuyến hoặc hiệu chỉnh ngôn ngữ,
phép đo chất lượng quyết định chọn nhánh nên dựa trên sai số bản chép theo cặp. @artifacts @conf
@pixit @who @megaasr

== Công bố và xếp hạng

#figure(
  table(
    columns: (2.3fr, 1.3fr, 2fr),
    table.header([Công trình], [Công bố], [Nguồn và hạng hội nghị]),
    [ClearerVoice-Studio, SSA, HuBERT-VIC @clearer @ssa @vic],
    [Interspeech 2025], [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A] · FoR 4602],
    [Conf-OA, UniSE, Who Spoke What When? @conf @unise @who],
    [Interspeech 2026], [#link("https://portal.core.edu.au/conf-ranks/494/")[ICORE2026 A] · FoR 4602],
    [RobustGER @robustger],
    [ICLR 2024], [#link("https://portal.core.edu.au/conf-ranks/2273/")[ICORE2026 A\*] · FoR 4611],
  ),
  caption: [Bảy công bố trong kỷ yếu hội nghị dùng để đối chiếu yêu cầu xếp hạng của học phần.],
) <venues>

Tổng quan còn xét công trình xuất bản ở tạp chí, workshop và báo cáo kỹ thuật. CleanMel xuất bản
trên IEEE Transactions on Audio, Speech, and Language Processing, eISSN 2998-4173. Danh mục IEEE
tháng 9/2026 có chú thích về việc dùng chỉ số của tên tiền nhiệm, nên CleanMel nằm ngoài phép đếm
ở @venues. #link("https://open.ieee.org/wp-content/uploads/IEEE-Title-List-September-2026-CAPES.pdf")[Danh mục IEEE]. @cleanmel
