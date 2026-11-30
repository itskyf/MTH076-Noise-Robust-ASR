= Nghiên cứu và tài nguyên tại Việt Nam

Khảo sát trong nước tập trung vào nghiên cứu ASR trong điều kiện âm học bất lợi và các tài nguyên tiếng Việt.
PhoWhisper (VinAI) và PhoASR (Qualcomm AI Research tại Việt Nam) là công trình tiếng Việt;
VietASR do nhóm Shanghai Jiao Tong University và Tencent AI Lab thực hiện, tập trung hiệu quả
sử dụng nhãn. @phowhisper @phoasr @vietasr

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
    [Gia, Huỳnh, Hoàng @audiocharacter], [Chọn dữ liệu theo SNR, độ rõ và thuộc tính giọng], [Đánh giá chọn dữ liệu cho miền robot; toàn văn không khả dụng để đối chiếu giao thức],
    [Trịnh Tấn Đạt và cộng sự @surgery], [ASR với nhiễu phòng mổ], [Tiền lệ thực địa; bằng chứng ở cấp tóm tắt],
    [MVDR-GCN @mvdrgcn], [Beamforming mảng tám micro], [PESQ 2,260 so với 2,129; SI-SDR 12,270 so với 13,118 dB; chưa đo ASR],
    [ViASR @viasr @vimd], [Video tiếng Việt; 1.388/4.276 đoạn có nhiễu, nhạc hoặc vang], [WER/CER chung; chưa xác minh link tải audio và bản chép],
    [ViSQA @visqa], [Thêm nhiễu và hiệu ứng âm học vào kiểm thử], [Đo WER và lan truyền lỗi đến hỏi đáp; tác vụ chính là hỏi đáp],
  ),
  caption: [Các dạng bằng chứng trực tiếp và liên quan. Mỗi kết quả thuộc giao thức riêng.],
) <vn-evidence>

== Tài nguyên nhận dạng và đánh giá

PhoASR chuẩn hóa và lọc 11 nguồn, phục hồi định dạng văn bản rồi forced alignment để tạo timestamp.
Bản tinh lọc có 502,67 giờ, gồm 15,37 giờ kiểm thử; bản huấn luyện mở rộng khoảng 3.100 giờ.
@phoasr-table cho thấy quy ước chấm có ảnh hưởng lớn đến WER. Đây là benchmark ASR chung,
không có đối chứng phân tầng theo SNR hoặc vang. Hai biến thể PhoASR có lịch tinh chỉnh khác nhau;
checkpoint công khai dùng 3.000 giờ thay vì 3.100 giờ do cấp phép. @phoasr

#figure(
  table(
    columns: (2.4fr, 1fr, 1fr),
    align: (left, right, right),
    table.header([Mô hình], [O-WER (%)], [N-WER (%)]),
    [Whisper-small gốc], [70,16], [64,07],
    [PhoWhisper-small], [33,90], [8,97],
    [ChunkFormer-large-vi], [32,43], [*6,89*],
    [PhoASR-whisper-small-469h], [12,46], [8,69],
    [PhoASR-whisper-small-3100h], [*11,70*], [8,20],
  ),
  caption: [PhoASR test tinh lọc, Bảng 6 của @phoasr. O-WER giữ viết hoa/dấu câu;
    N-WER chấm sau chuẩn hóa. Đậm là thấp nhất mỗi cột.],
) <phoasr-table>

VIVOS là tiếng đọc thu yên tĩnh, phù hợp dựng cặp sạch–nhiễu. Common Voice, VLSP, G-Group và
GigaSpeech 2 bổ sung miền dữ liệu khác; cần kiểm tra trùng split với dữ liệu huấn luyện
PhoWhisper/PhoASR và điều khoản truy cập (xem @data-resources).
@vivos @vlsp @ggroup @gigaspeech2 @phowhisper @phoasr

Trong phạm vi công trình khảo sát, bằng chứng tiếng Việt tập trung vào tăng cường huấn luyện và
khớp miền. Các đối chứng có kiểm soát trên recognizer hiện đại, qua nhiều mức và loại suy giảm, còn ít
trong các công trình tiếng Việt được khảo sát. Đây là giới hạn của bằng chứng hiện có,
đặc biệt khi muốn đánh giá riêng tác động của frontend hoặc khả năng chuyển miền.
