= Nghiên cứu và tài nguyên tại Việt Nam

Phần này xét các nghiên cứu nhận dạng tiếng Việt và ghi rõ cơ sở thực hiện khi xác định được từ bài
báo. Hai nhóm giao nhau nhưng có phạm vi khác nhau. PhoWhisper là tài nguyên cho tiếng Việt do VinAI
Research ở Việt Nam công bố. PhoASR do nhóm Qualcomm AI Research tại Việt Nam thực hiện. VietASR
cũng nghiên cứu tiếng Việt, với nhóm tác giả thuộc Shanghai Jiao Tong University và Tencent AI Lab.
VietASR tập trung vào hiệu quả sử dụng nhãn bằng tiền huấn luyện quy mô lớn và một tập nhỏ tiếng
Việt gán nhãn. Mức độ phù hợp của từng công trình với bài toán nhiễu phụ thuộc phép đối chứng và
điều kiện đo được báo cáo. @phowhisper @phoasr @vietasr

== Bằng chứng về điều kiện âm học bất lợi

=== Mô hình hóa nhiễu và tăng cường dữ liệu

Nguyễn Thu Phương, Nguyễn Thị Dung và Nguyễn Quốc Bảo (Đại học Thái Nguyên và BIVA) xây dựng hệ
TDNN–LSTM dùng LF-MMI trong Kaldi. Tác giả dùng 200 giờ tiếng nói sạch, kho 2.000 giờ nhiễu thu
trong nước và sáu mốc SNR từ 0 đến 15 dB. Bộ đặc trưng ghép MFCC với dấu hiệu cao độ. Phương pháp
đưa các nhãn như babble, nhạc và giao thông vào vùng chỉ có nhiễu để mô hình âm học học các đơn vị
phi từ vựng riêng. Nghiên cứu đối chiếu mô hình học sạch (S1), mô hình thêm nhiễu gồm tiếng nói và
nhạc tiếng Anh (S2), thay bằng nguồn tiếng Việt (S3) và bổ sung nhãn nhiễu (S4). Bảng 1 cho phép
tách lợi ích của các bước trong chính hệ này. @vietnoise

#figure(
  table(
    columns: (1.6fr, 1fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right, right),
    table.header([Tập kiểm thử], [S1], [S2], [S3], [S4]),
    [VLSP 2018], [6,28], [5,63], [5,45], [5,65],
    [VLSP 2019], [35,29], [31,71], [30,86], [30,66],
    [VIVOS-noise, 5 dB], [38,02], [25,90], [25,03], [23,10],
    [VoiceNote], [37,87], [32,84], [31,97], [31,80],
    [MeetingNote], [42,15], [36,40], [35,51], [33,98],
  ),
  caption: [WER (%) do Nguyễn Thu Phương và cộng sự báo cáo ở Bảng 1. S1 đến S4 giữ kiến trúc
    TDNN–LSTM và thay đổi dữ liệu hoặc nhãn huấn luyện. @vietnoise],
) <viet-noise-table>

Trên VIVOS-noise, chênh lệch lớn nhất giữa hai biến thể liên tiếp là 12,12 điểm phần trăm từ S1 sang
S2. Bổ sung nhãn nhiễu từ S3 sang S4 giảm thêm 1,93 điểm ở VIVOS-noise và 1,53 điểm ở MeetingNote,
nhưng làm WER VLSP 2018 tăng 0,20 điểm. Mức giảm tương đối 39,2% trên VIVOS-noise thuộc so sánh S1
với S4 và phản ánh nhiều thay đổi đồng thời. Hai tập ghi âm ứng dụng và tập VIVOS mô phỏng cung cấp
hai dạng bằng chứng. Cấu hình pha nhiễu VIVOS được báo cáo ở một mức SNR, biên vùng nhiễu được gán
ngoại tuyến, và kết quả cho hệ lai cần kiểm tra lại với mô hình đầu cuối. @vietnoise

PhoWhisper của VinAI tinh chỉnh năm cỡ Whisper trên khoảng 844 giờ từ Common Voice tiếng Việt,
VIVOS, VLSP 2020 và dữ liệu nội bộ. Nhóm đưa âm thanh môi trường ESC-50 vào một nửa dữ liệu huấn
luyện. Đây là một can thiệp nhắm đến nhiễu, nhưng Bảng 2 so sánh các mô hình trên các benchmark nhận
dạng tổng hợp. Chẳng hạn, với PhoWhisper-small, WER là 6,33% trên VIVOS và 32,96% trên VLSP 2020
Task 2. Bài báo không có cặp tinh chỉnh có và không có nhiễu với cùng cấu hình, hoặc phân tầng WER
theo SNR. Do đó các kết quả này mô tả hiệu năng của checkpoint; phần lợi ích riêng của pha nhiễu cần
một phép đối chứng bổ sung. Bài xuất hiện ở tuyến Tiny Papers của ICLR 2024. #link(
  "https://github.com/VinAIResearch/PhoWhisper",
)[Mã và checkpoint PhoWhisper]. @phowhisper

=== Dữ liệu gần miền đích, ghi âm thực và đánh giá tác vụ

Gia, Huỳnh và Hoàng (Đại học Quốc tế Sài Gòn và Trường Đại học Công nghệ Thông tin, ĐHQG-HCM) khảo
sát cách chọn tập huấn luyện theo SNR, độ rõ $C_(50)$, tốc độ nói, biến đổi màu âm và độ tự nhiên,
rồi đánh giá với robot SIUBOT. Trọng tâm là khớp miền ở cấp tập dữ liệu, khác với khử nhiễu ở suy
luận. Trong phần kết quả SIUBOT mà nhà xuất bản lập chỉ mục, WER giảm từ 35,92% với tập gốc xuống
23,07% khi chọn dữ liệu theo tất cả các thuộc tính, chênh lệch 12,85 điểm phần trăm. So sánh này đo
lợi ích chung của chọn dữ liệu cho miền robot. Chưa truy cập ổn định được toàn văn để đối chiếu độc
lập toàn bộ bảng và giao thức. @audiocharacter

Trước nhóm công trình gần đây, Trịnh Tấn Đạt và cộng sự tại Trường Đại học Sài Gòn và Trường Đại học
Bách khoa, ĐHQG-HCM khảo sát ASR tiếng Việt trong bối cảnh nhiễu phòng mổ thu khi phẫu thuật gan,
dùng CNN, BLSTM và attention. Nguồn nhà xuất bản xác nhận thiết kế ở cấp tóm tắt. Đây là tiền lệ
thực địa cho khảo sát một môi trường cụ thể. @surgery

=== Tăng cường tín hiệu và tài nguyên kiểm thử

Nguyễn Hữu Bình và cộng sự (Đại học Bách khoa Hà Nội) dùng graph convolution trong U-Net để ước
lượng mặt nạ phổ phức cho beamformer MVDR. Trên tập phát triển mô phỏng ConferencingSpeech2021 với
mảng tròn tám micro, MVDR-GCN đạt PESQ 2,260 so với 2,129 của baseline LSTM, trong khi SI-SDR lần
lượt là 12,270 và 13,118 dB (Bảng I). Hai chỉ số cho thấy các mục tiêu tín hiệu có thể khác nhau
ngay trong cùng thiết lập. Nghiên cứu do nhóm trong nước thực hiện, dùng nguồn tiếng nói từ AISHELL
và chấm khả năng tăng cường tín hiệu, nên bằng chứng thuộc về phục hồi âm học đa kênh. @mvdrgcn

ViASR do các nhóm nghiên cứu tại Việt Nam xây dựng chủ yếu từ video tiếng Việt về tài chính, ngân
hàng và tín dụng trên YouTube. Tác giả ghi nhận 1.388 trong 4.276 đoạn (32,46%) có nhạc nền, tạp âm
hoặc vang. Một số đoạn có nhiều người nói. Bài báo công bố WER/CER chung, chưa có điểm theo mức SNR
hay loại nhiễu. Bài báo mở trên ACL Anthology và cho biết dữ liệu đã đăng ký với Hugging Face, nhưng
chú thích chỉ dẫn tới trang chủ. ViMD xếp bộ này vào diện truy cập hạn chế. Chưa xác minh được địa
chỉ tải công khai audio và bản chép ViASR. @viasr @vimd

ViSQA, do các nhóm tại ĐHQG Hà Nội và Đại học Thủy lợi cùng cộng tác, đưa nhiễu môi trường ESC-50
cùng các hiệu ứng như vang, lọc dải và clipping vào hai biến thể kiểm thử để đo WER và sự lan truyền
lỗi đến hỏi đáp tiếng nói. ViSQA cung cấp đối chứng theo điều kiện đầu vào, với mục tiêu chính là
đánh giá hỏi đáp. Điểm hỏi đáp và WER tổng hợp mô tả các khía cạnh khác nhau của pipeline. @visqa

== PhoASR và lựa chọn dữ liệu đánh giá tiếng Việt

PhoASR tập hợp 11 nguồn, chuẩn hóa âm thanh, xác minh hoặc dựng lại bản chép bằng độ khớp với ASR và
kiểm tra thủ công ở một số bước, phục hồi cách trình bày văn bản, rồi forced alignment để tạo
timestamp mức từ. PhoWhisper-large tham gia kiểm tra bản chép. Quy trình cho 502,67 giờ tinh lọc,
gồm 468,60 giờ huấn luyện, 18,70 giờ validation và 15,37 giờ kiểm thử. Bản huấn luyện khoảng 3.100
giờ ghép dữ liệu tinh lọc với dữ liệu xử lý nhẹ hơn. Bài báo lưu ý rằng lọc theo mức nhất quán có
thể làm mất mẫu khó hoặc chưa đại diện đủ về giọng vùng miền. @phoasr

#figure(
  table(
    columns: (2.4fr, 1fr, 1fr),
    align: (left, right, right),
    table.header([Mô hình], [O-WER (%)], [N-WER (%)]),
    [Whisper-small gốc], [70,16], [64,07],
    [PhoWhisper-small], [33,90], [8,97],
    [ChunkFormer-large-vi], [32,43], [6,89],
    [PhoASR-whisper-small-469h], [12,46], [8,69],
    [PhoASR-whisper-small-3100h], [11,70], [8,20],
  ),
  caption: [Kết quả trên PhoASR test đã tinh lọc, theo Bảng 6 của bài báo. O-WER giữ cách viết hoa
    và dấu câu. N-WER được tính sau khi chuẩn hóa văn bản. @phoasr],
) <phoasr-table>

Kết quả cho thấy độ nhạy với quy ước chấm và mục tiêu bản chép có định dạng. Hai biến thể PhoASR
được tinh chỉnh lần lượt 40 và 15 epoch. Chênh lệch giữa chúng chưa cô lập ảnh hưởng của quy mô hoặc
từng bước lọc. Bài báo không dùng phép kiểm soát theo SNR, loại nhiễu hoặc mức vang. Checkpoint công
khai ghi huấn luyện trên 3.000 giờ, loại 100 giờ có điều kiện cấp phép khác. Số liệu của biến thể
3.100 giờ ở @phoasr-table gắn với đúng mô hình thử nghiệm trong bài báo. #link(
  "https://huggingface.co/Qualcomm-AI-Research/PhoASR-whisper-small",
)[Thẻ mô hình công khai]. @phoasr

VIVOS của AILAB, Trường Đại học Khoa học Tự nhiên, ĐHQG-HCM, gồm khoảng 15 giờ tiếng đọc thu trong
môi trường yên tĩnh. Có thể dùng tập này để tạo cặp nguyên gốc–nhiễu có cùng câu tham chiếu. Common
Voice tiếng Việt bổ sung nguồn tiếng đọc từ cộng đồng. VLSP 2020 có các tập và quy cách chấm cho tác
vụ nhận dạng tiếng Việt; cần ghi rõ track và phần dữ liệu sử dụng. ViSQA bổ sung điều kiện nhiễu kết
hợp cho tác vụ hỏi đáp. Tập G-Group và GigaSpeech 2 bổ sung bản thu tiếng Việt ngoài tiếng đọc có
kiểm soát, với quy trình chú giải và điều khoản khác nhau. Xem @data-resources. Cần kiểm tra nguồn
trùng giữa tập thử và dữ liệu tinh chỉnh của mỗi checkpoint. PhoWhisper và PhoASR đều sử dụng hoặc
tổng hợp từ một số nguồn công khai, nên trùng tên corpus đòi hỏi kiểm tra ở mức split và bản ghi.
@vivos @vlsp @viasr @visqa @phowhisper @phoasr

Trong tập công trình được rà soát, bằng chứng trực tiếp tập trung vào tăng cường khi huấn luyện,
chọn dữ liệu theo điều kiện miền đích và đánh giá qua nhiễu mô phỏng hoặc bản thu ứng dụng. Đối với
frontend phục hồi, khoảng trống cụ thể của tập tài liệu này là phép kiểm tra có ghép cặp và giữ cố
định một recognizer tiếng Việt hiện đại, đối chiếu âm thô và âm đã xử lý qua nhiều loại, mức nhiễu
và tập thật tách riêng. Một phân tích theo vùng giọng hoặc tín hiệu thanh điệu có thể làm rõ lỗi bị
che bởi WER gộp. Khả năng gán lời cho đúng người và đúng thời gian dưới nói chồng cần nhãn bổ sung ở
cấp đoạn hoặc từ.
