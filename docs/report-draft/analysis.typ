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
    table.header(
      [Cơ chế], [Quan sát và đầu ra], [Giới hạn chi phối phép so sánh]
    ),
    [Phục hồi âm học],
    [Waveform, Mel hoặc latent được phục hồi cho ASR],
    [Mục tiêu phục hồi, artifact, mức nhiễu và khả năng ghép với backbone. @cleanmel @conf @unise],

    [Tách và nhận dạng nhiều người],
    [Hỗn hợp ra các luồng waveform hoặc văn bản theo người],
    [Số kênh, nhãn hoặc mẫu giọng, nói chồng, rò luồng và ghép định danh. @pixit @multidecouple
      @ssa],

    [Huấn luyện bền vững],
    [Dữ liệu biến đổi, biểu diễn sạch–nhiễu hoặc thưởng theo bản chép tạo trọng số ASR],
    [Phạm vi suy giảm, dữ liệu và mục tiêu học, nguy cơ giảm chất lượng trên tiếng sạch. @vic @dash
      @megaasr],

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
đầu vào khác nhau. Báo cáo của Tawara và cộng sự cho thấy ngay trong một giao thức hội thoại, thứ tự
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

=== Phân biệt lợi ích học bền vững và lợi ích định tuyến

HuBERT-VIC và DASH gợi ý kiểm tra biểu diễn trên các cặp sạch–nhiễu. Khi huấn luyện encoder, có thể
so sánh mục tiêu ASR có augmentation với cùng mục tiêu bổ sung ràng buộc nhất quán, giữ backbone,
mức nhiễu và ngân sách cố định. Với Mega-ASR, có thể đối chiếu ở lúc suy luận giữa Qwen3-ASR gốc,
LoRA cố định và định tuyến bằng cùng thiết lập giải mã. Giữ âm thanh theo cặp qua điều kiện sạch,
nhiễu đơn, vang và suy giảm kết hợp. Báo WER/CER, số lỗi chèn/xóa, tỷ lệ bật LoRA và chênh lệch chi
phí. Dùng quyết định router để chọn lại giữa hai bản chép đã lưu, rồi so với đầu ra của đường chuyển
trọng số thực tế. Đối chứng chọn nhánh bằng tham chiếu cho biết dư địa giảm lỗi. Chọn ngưỡng trên
tập phát triển và xem xác suất router liên hệ ra sao với việc LoRA giảm lỗi. Muốn xác định đóng góp
của mô phỏng kết hợp, curriculum hoặc từng thành phần thưởng cần huấn luyện lại, thay đổi từng yếu
tố với cùng backbone, lượng dữ liệu và ngân sách. @megaasr @megacode @vic @dash

== Hàm ý từ thăm dò khả thi nội bộ <spike-implications>

Kết quả thăm dò dùng để thiết kế phép kiểm chứng. Các đường dẫn nguồn nội bộ dưới đây trỏ đến bản
làm việc thí nghiệm của dự án. Dữ liệu ban đầu có tám câu nguồn mỗi ngôn ngữ rồi tái sử dụng qua
nhiều điều kiện. Do đó số lượt giải mã lớn hơn số câu độc lập. Trên tiếng Anh với Whisper-large-v3
và MossFormerGAN, WER gộp của Conf-OA và trộn đều cùng làm tròn thành 3,0% trên 56 lượt theo điều
kiện. Hệ số trộn tập trung gần 0,5. Mốc đối chứng ưu tiên là trộn đều, thêm đối chứng RMS và chuyển
cứng, trước khi quy hiệu quả cho độ tin cậy. Khi đổi chế độ timestamp, cần tính lỗi trên chính các
bản chép của chế độ đó. Kiểm tra định tuyến và hiệu chuẩn phải giữ nguyên đơn vị phân tích hoặc phân
tầng theo câu nguồn. _Nguồn nội bộ_ data/gold/confoa/lv3_en.controls.metrics.json và
data/gold/confoa/conf_audit_lv3_en.json.

Với UniSE, một số bản chép sau phục hồi lệch xa câu gốc ở mức nhiễu mạnh. Cần nghe âm thanh đầu ra,
đếm lỗi chèn/xóa và kiểm tra ý nghĩa trước khi quy nguyên nhân cho codec, cách chia đoạn hay
recognizer. Thăm dò CleanMel đã chạy Mel trực tiếp và đường qua Vocos trên cùng ESPnet REVERB
Transformer, một recognizer huấn luyện trên tiếng đọc kiểu WSJ có tăng cường nhiễu và vang. Đường
Mel có đối chứng là đặc trưng từ âm thô của chính backend đó. Đường Vocos → Whisper kiểm tra tính
tương thích ở giao diện sóng âm. Với RobustGER, adapter phát hành đã chạy trên N-best có sẵn. Chênh
lệch WER thay đổi theo loại nhiễu và số câu kiểm thử, nên cần đối chiếu với top-1, đếm số bản chép
hỏng sau sửa và ghi nguồn N-best. _Nguồn nội bộ_ spikes/RESULTS.md, mục 4, 5 và 8.

Trong thăm dò Mega-ASR, luôn bật LoRA làm WER thấp hơn trên nhóm tiếng Anh nhiễu mạnh và cao hơn
trên nhóm tiếng Việt tương ứng, dù router chọn LoRA cho 23 trong 24 lượt tiếng Việt. Mỗi nhóm chỉ có
tám câu nguồn được lặp qua ba mức nhiễu. Tiếng Việt nằm ngoài hai ngôn ngữ mô tả trong bản phát hành
huấn luyện. Việc chọn đúng nhãn âm thanh suy giảm và việc chọn nhánh có ít lỗi từ hơn là hai mục
tiêu đánh giá khác nhau. Kiểm tra lại bản chép đã lưu cho thấy cả 24 mẫu Quan thoại có nguồn thu
thật đều được chuyển sang LoRA. Bản chép sau chuẩn hóa CER khác nhau giữa hai chế độ ở 2 trong 24
mẫu. Cần kiểm tra tính lặp lại và ảnh hưởng của thứ tự chuyển trọng số trước khi quy chênh lệch CER
cho bộ phân loại. _Nguồn nội bộ_ spikes/RESULTS.md, mục 13, và data/gold/mega/mega_all.jsonl.

Ở các hỗn hợp hai người ban đầu, PixIT và MossFormer2 đổi thứ tự theo mức nói chồng dù dùng cùng
Whisper. Cần đo thêm lỗi theo đoạn chỉ có một người, vùng nói chồng và nguồn bị rò, dùng đúng số
luồng và đúng quy tắc ghép hoán vị. Hệ Parakeet đa người nói có backbone và diarizer riêng, phù hợp
với đối chứng cấp hệ thống. Các đoạn AMI dùng chung một phiên, nên chấm theo phiên và ghi cách tạo
vùng hoạt động từ chú giải khi diễn giải DER. Với G-Group, cách chọn mẫu theo chênh lệch mức khung
chỉ sàng lọc theo dấu hiệu âm học. Nó không cho giá trị SNR có nguồn tách. _Nguồn nội bộ_
spikes/RESULTS.md, spikes/prep_ami.py và spikes/prep_real_vi.py.

== Xác minh công bố và xếp hạng <venue-verification>

@venues ghi 12 công trình ưu tiên. Với hội nghị, hạng lấy theo ICORE2026 và lĩnh vực FoR. Với tạp
chí, quartile gắn với nguồn, năm và ngành cụ thể. Các mức SCImago 2025 dưới đây là hạng của tạp chí
trong năm dữ liệu xếp hạng, còn hai bài của Yang và cộng sự thuộc số tạp chí năm 2026.

#figure(
  table(
    columns: (2fr, 1.55fr, 2.15fr),
    table.header([Công trình], [Công bố], [Hạng đã đối chiếu]),
    [Monaural Decoupled ASR @monodecouple],
    [Computer Speech & Language, tập 95, 2026],
    [#link(
      "https://www.scimagojr.com/journalsearch.php?q=27869&tip=sid",
    )[SCImago 2025 Q2,
      Theoretical Computer Science]],

    [Multi-talker Decoupled ASR @multidecouple],
    [Speech Communication, tập 182, 2026],
    [#link(
      "https://www.scimagojr.com/journalsearch.php?q=23671&tip=sid",
    )[SCImago 2025 Q1,
      Linguistics and Language]],

    [CleanMel @cleanmel],
    [IEEE Transactions on Audio, Speech and Language Processing, tập 33, 2025],
    [#link("https://www.scimagojr.com/journalsearch.php?q=21100368801&tip=sid")[SCImago 2025 Q1,
        Speech and Hearing] cho tên IEEE/ACM tiền nhiệm],

    [Conf-OA @conf, UniSE @unise, Who Spoke What When? @who],
    [Interspeech 2026],
    [#link(
      "https://portal.core.edu.au/conf-ranks/494/",
    )[ICORE2026 A, 4602 Artificial
      Intelligence]],

    [ClearerVoice-Studio @clearer, SSA @ssa],
    [Interspeech 2025],
    [#link(
      "https://portal.core.edu.au/conf-ranks/494/",
    )[ICORE2026 A, 4602 Artificial
      Intelligence]],

    [RobustGER @robustger],
    [ICLR 2024],
    [#link(
      "https://portal.core.edu.au/conf-ranks/2273/",
    )[ICORE2026 A\*, 4611 Machine Learning]],

    [PixIT @pixit], [Odyssey 2024, kỷ yếu workshop], [Chưa xác minh hạng A/A\*],
    [QuarkAudio @quark, Mega-ASR @megaasr],
    [Báo cáo kỹ thuật arXiv, 2025 và 2026],
    [Chưa xác minh công bố phản biện],
  ),
  caption: [Hồ sơ công bố và xếp hạng của 12 công trình ưu tiên. DOI và địa chỉ xuất bản được ghi
    trong danh mục tài liệu.],
) <venues>

CleanMel xuất bản dưới tên IEEE hiện hành, eISSN 2998-4173. Danh mục IEEE tháng 9 năm 2026 quy mức
JIF Q1 được liệt kê cho tên IEEE/ACM tiền nhiệm. Chưa xác minh được quartile riêng cho ISSN hiện
hành, nên báo cáo dùng hạng hội nghị đã xác minh khi đối chiếu ngưỡng học phần. #link("https://open.ieee.org/wp-content/uploads/IEEE-Title-List-September-2026-CAPES.pdf")[Danh mục IEEE và chú thích về tên tiền nhiệm]. @cleanmel

Các bài bổ trợ đã rà soát gồm Speech Robust Bench và CAV2vec ở ICLR 2025 (A\*), DSUTA ở EMNLP 2024
(A\*, FoR 4602), E-BATS ở NeurIPS 2025 (A\*, FoR 4611), và HuBERT-VIC ở Interspeech 2025 (A). Các
mục này và sáu bài hội nghị được xếp hạng trong @venues vượt ngưỡng năm bài của học phần. #link("https://portal.core.edu.au/conf-ranks/448/")[ICORE EMNLP] · #link("https://portal.core.edu.au/conf-ranks/98/")[ICORE NeurIPS]. @speechbench
@cav @dsuta @ebats @vic
