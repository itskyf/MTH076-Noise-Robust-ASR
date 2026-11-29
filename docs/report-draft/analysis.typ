= So sánh phương pháp và cơ hội nghiên cứu

== Điều kiện để đọc các đối chứng

Mỗi tuyến giải quyết một phần của vấn đề và cần bằng chứng tương ứng. Khi có một luồng đích, chất
lượng kết nối giữa frontend và recognizer quyết định tác động của phục hồi. Khi có nhiều luồng, hệ
thống còn phải nhận ra số người, giữ định danh nhất quán và giải mã đoạn nói chồng. Ở miền đích thay
đổi, hiệu quả của TTA còn phụ thuộc trạng thái được giữ lại. Các đường can thiệp này có thể cùng tồn
tại trong một hệ thống. @cleanmel @multidecouple @who @dsuta

#figure(
  table(
    columns: (1.45fr, 2fr, 2.4fr),
    table.header([Cơ chế], [Quan sát và đầu ra], [Giới hạn chi phối phép so sánh]),
    [Phục hồi âm học],
    [Waveform, Mel hoặc latent được phục hồi cho ASR],
    [Mục tiêu phục hồi, artifact, mức nhiễu và khả năng ghép với backbone. @cleanmel @conf @unise],

    [Tách và nhận dạng nhiều người],
    [Hỗn hợp ra các luồng waveform hoặc văn bản theo người],
    [Số kênh, nhãn hoặc mẫu giọng, nói chồng, rò luồng và ghép định danh. @pixit @multidecouple
      @ssa],

    [Huấn luyện bền vững],
    [Dữ liệu biến đổi hoặc teacher tạo checkpoint ASR],
    [Ngân sách, độ phủ huấn luyện, độ chuyển sang nhiễu và kênh chưa thấy. @rspin @vic],

    [Thích nghi triển khai],
    [Quan sát miền đích tạo trạng thái để nhận dạng],
    [Thứ tự dữ liệu, số lượt cập nhật, bộ nhớ, độ trễ và tích lũy lỗi. @dsuta @ebats],

    [Hiệu chỉnh ngôn ngữ],
    [Điểm hoặc N-best ra bản chép đã hiệu chỉnh],
    [Chất lượng ứng viên, ngôn ngữ, kiểu giải mã và nguy cơ sửa sai. @robustger],

    [Cảm biến bổ trợ],
    [Tín hiệu âm thanh và video hoặc thông tin không gian],
    [Thiết bị, đồng bộ, định danh nguồn và dữ liệu thiếu hoặc suy giảm. @cav @avb @beamform],
  ),
  caption: [Giao diện và điều kiện chi phối các nhóm phương pháp.],
) <families>

Các WER của CleanMel, Conf-OA và RobustGER trên CHiME-4 có ý nghĩa trong từng bài báo. CleanMel dùng
đặc trưng Mel với E-Branchformer. Conf-OA trộn waveform và đo trên các recognizer cố định. RobustGER
học phép hiệu chỉnh hậu-ASR từ giả thuyết Whisper và bản chép huấn luyện. Cùng tên tập không bảo đảm
cùng checkpoint, tài nguyên học, phiên bản dữ liệu, giao diện và quy tắc giải mã. Tương tự, chỉ số
nghe và tách của ClearerVoice-Studio, UniSE và QuarkAudio cung cấp thông tin về frontend, còn kết
luận về bản chép cần thước đo đầu ra. PixIT và SSA giải quyết các điều kiện người nói với cấu trúc
đầu vào khác nhau; báo cáo của Tawara và cộng sự cho thấy ngay trong một giao thức hội thoại, thứ tự
các mô hình có thể đổi theo chỉ số. @cleanmel @conf @robustger @clearer @unise @quark @pixit @ssa
@who

== Các cơ hội có thể kiểm chứng <opportunities>

=== Xác định khi nào nên giữ âm gốc

Conf-OA chỉ ra rằng hiệu quả trộn thay đổi theo frontend, trong khi CleanMel cho thấy giao diện đặc
trưng có thể giữ tín hiệu tốt hơn đường qua vocoder. Một câu hỏi mở là độ tin cậy dự đoán được
trường hợp frontend gây hại đến đâu, nhất là khi chuyển recognizer hoặc ngôn ngữ. Các biến có thể
xét gồm mức và loại nhiễu, backend, frontend, hệ số trộn, quy tắc chuyển cứng, và cách làm trơn theo
thời gian. Bằng chứng cần gồm chênh lệch WER/CER ghép cặp giữa âm thô, âm phục hồi và biến thể trộn,
tần suất chọn sai theo WER tham chiếu dùng cho phân tích hậu nghiệm, tác động trên âm sạch và số
lượt giải mã. Một phép chọn bằng tham chiếu có thể đo dư địa nhưng chỉ xuất hiện như oracle chẩn
đoán. @conf @cleanmel @artifacts

=== Đo khả năng giữ nguyên nội dung khi sinh lại tiếng nói

UniSE và QuarkAudio đặt ra vấn đề đánh đổi giữa chất lượng cảm nhận và độ trung thực, trong khi
ClearerVoice-Studio cung cấp các lựa chọn phục hồi phân biệt để đối chiếu. Những biến có thể khảo
sát gồm đường tái tạo qua codec, phiên bản trước và sau tinh chỉnh ưu tiên nếu có checkpoint tương
ứng, cường độ nhiễu và vang, và loại frontend. Bằng chứng cần có recognizer cố định, thay đổi về
xóa, chèn và thay thế từ, lỗi ở tên riêng hoặc dấu thanh, điểm tín hiệu khi có tham chiếu và thời
gian suy luận. Nếu chỉ có đầu ra của mô hình cuối, so sánh waveform qua riêng codec có thể chẩn đoán
độ méo tái tạo, trong phạm vi pipeline cho phép. @unise @quark @clearer @cleanmel

=== Tách lỗi nguồn, lỗi định danh và lỗi nhận dạng

Bảng của Yang và cộng sự cho thấy SI-SDR tốt hơn có thể đi cùng WER cao hơn. PixIT ghép nguồn qua
cửa sổ, còn SSA chọn người trong encoder theo hoạt động dự đoán. Điều này mở ra câu hỏi lỗi đến từ
rò nguồn, biên thời gian, đổi nhãn hay phần giải mã. Các biến có thể gồm tỷ lệ nói chồng, SIR, số
người, cách gán hoạt động và độ dài cửa sổ hoặc khối. Bằng chứng cần có các phép đối chứng giữ
nguyên phần nhận dạng hoặc giữ nguyên diarizer khi có thể, kèm cpWER/tcpWER, DER, lỗi theo vùng
chồng và SI-SDR nếu có nguồn tách tham chiếu. Phép chấm với diarization tham chiếu có thể định lượng
một phần sai số do định tuyến người nói. Tác dụng của một khối khi đổi cả hai pipeline vẫn phụ thuộc
cấu hình. @multidecouple @pixit @ssa @who

=== Giới hạn sửa sai khi dùng ngữ cảnh

RobustGER hưởng lợi từ các giả thuyết đa dạng. Khi tiếng nói bị mất hoặc recognizer gán độ tin cậy
cao cho bản chép sai, mô hình sinh có thể điền nội dung trôi chảy nhưng thiếu bằng chứng âm học. Có
thể xét kích thước và độ đa dạng N-best, ràng buộc từ vựng, điều kiện giữ nguyên 1-best, hay dùng
tín hiệu tin cậy tại tầng âm học. Các đối chứng có ý nghĩa gồm 1-best, rescoring, bộ hiệu chỉnh
không điều kiện nhiễu và bộ hiệu chỉnh đầy đủ. Bên cạnh WER, cần đếm sửa đúng và sửa sai trên từ
nhạy nghĩa, bao gồm phủ định, tên riêng, số và tiếng nói bị gán sang người khác nếu đầu ra có nhãn
người nói. @robustger @conf @who

=== Kiểm tra độ chuyển miền từ mô phỏng sang ghi âm thật

Các kết quả trong nước cho thấy pha nhiễu, khớp miền và chất lượng bản chép huấn luyện đều có liên
quan đến ASR, nhưng mỗi nghiên cứu dùng điều kiện khác nhau. Một khảo sát có thể giữ nguyên
checkpoint tiếng Việt và đối chiếu nhiễu mô phỏng theo SNR với điều kiện thu thật có văn bản tham
chiếu, hoặc đối chiếu các backbone dưới cùng một frontend. Các biến khả dĩ gồm nguồn nhiễu, RIR,
giọng vùng miền và quy tắc chuẩn hóa. Cần kiểm tra trùng dữ liệu, ghi riêng điểm trên âm sạch và bản
thu thật, và đánh giá phân bố chênh lệch trên từng điều kiện. Khi dùng thích nghi liên tục, thêm thứ
tự chuyển miền và quy tắc đặt lại vào thiết kế đối chứng. @vietnoise @audiocharacter @phoasr
@speechbench @robustreal @dsuta

== Xác minh công bố và xếp hạng <venue-verification>

Bảng dưới đây ghi tám bài hội nghị chính được dùng để đối chiếu yêu cầu học phần. Tất cả công bố
trong giai đoạn 2024–2026. Các nguồn xếp hạng là hồ sơ ICORE2026 theo lĩnh vực *Field of Research*
(FoR). Hiện trạng công bố lấy từ kỷ yếu, cùng bản tác giả khi cần đối chiếu nội dung. Xếp hạng của
hội nghị phản ánh danh sách tại năm ghi trong bảng.

#figure(
  table(
    columns: (2fr, 1.12fr, 1.8fr),
    table.header([Bài báo và hồ sơ kỷ yếu], [Hội nghị chính], [ICORE2026 và FoR]),
    [RobustGER @robustger],
    [ICLR 2024],
    [#link("https://portal.core.edu.au/conf-ranks/2273/")[A\* · 4611, Machine learning]],

    [Speech Robust Bench @speechbench],
    [ICLR 2025],
    [#link("https://portal.core.edu.au/conf-ranks/2273/")[A\* · 4611, Machine learning]],

    [CAV2vec @cav],
    [ICLR 2025],
    [#link("https://portal.core.edu.au/conf-ranks/2273/")[A\* · 4611, Machine learning]],

    [DSUTA @dsuta],
    [EMNLP 2024],
    [#link("https://portal.core.edu.au/conf-ranks/?by=acronym&search=EMNLP&source=ICORE2026")[A\* ·
      4602, Artificial intelligence]],

    [E-BATS @ebats],
    [NeurIPS 2025],
    [#link("https://portal.core.edu.au/conf-ranks/98/")[A\* · 4611, Machine learning]],

    [HuBERT-VIC @vic],
    [Interspeech 2025],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[A · 4602, Artificial intelligence]],

    [SSA @ssa],
    [Interspeech 2025],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[A · 4602, Artificial intelligence]],

    [Conf-OA @conf],
    [Interspeech 2026],
    [#link("https://portal.core.edu.au/conf-ranks/494/")[A · 4602, Artificial intelligence]],
  ),
  caption: [Các công bố đối chiếu yêu cầu A hoặc A\* của học phần. Các mục dẫn đến hồ sơ kỷ yếu qua
    danh mục tài liệu.],
) <venues>

Các bài tạp chí CleanMel, monaural decoupling và multi-talker decoupling được trích dẫn theo ấn bản
tạp chí. Việc đáp ứng ngưỡng công bố ở @venues dựa trên xếp hạng hội nghị, do đó không cần suy hạng
Q cho các ấn bản tạp chí này. PixIT thuộc Odyssey, PhoWhisper thuộc Tiny Papers, PhoASR thuộc
Findings và QuarkAudio là báo cáo kỹ thuật trên arXiv. Những nguồn này hỗ trợ lập luận theo vai trò
riêng của chúng. Danh mục dẫn DOI xuất bản khi hồ sơ có DOI và dùng URL kỷ yếu cho những bài hội
nghị mà hồ sơ kỷ yếu không cấp DOI. @cleanmel @monodecouple @multidecouple @pixit @phowhisper
@phoasr @quark
