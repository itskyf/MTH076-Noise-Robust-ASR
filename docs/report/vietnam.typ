= Nghiên cứu và tài nguyên tại Việt Nam

Các nghiên cứu trong nước được xét theo mức độ liên quan đến điều kiện âm học bất lợi.
PhoWhisper (VinAI) và PhoASR (Qualcomm AI Research tại Việt Nam) cũng cung cấp tài nguyên ASR
tiếng Việt để đối chiếu khả năng nhận dạng. @phowhisper @phoasr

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
    [Gia, Huỳnh, Hoàng @audiocharacter], [Chọn dữ liệu theo thuộc tính âm học và giọng nói], [Đánh giá khớp miền robot; chưa đủ thông tin toàn văn để đối chiếu giao thức],
    [ViASR @viasr], [Video tiếng Việt; 1.388/4.276 đoạn có nhiễu, nhạc hoặc vang], [WER/CER chung; không phân tầng theo loại hoặc mức nhiễu],
    [ViSQA @visqa], [Thêm nhiễu và hiệu ứng âm học vào kiểm thử], [Đo WER và lan truyền lỗi đến hỏi đáp; tác vụ chính là hỏi đáp],
  ),
  caption: [Các dạng bằng chứng trực tiếp và liên quan. Mỗi kết quả thuộc giao thức riêng.],
) <vn-evidence>

== Tài nguyên nhận dạng và đánh giá

PhoASR tổng hợp và lọc dữ liệu tiếng Việt, phục hồi định dạng văn bản và căn chỉnh timestamp.
Bảng 6 của bài báo cho thấy trên tập kiểm thử tinh lọc, PhoASR-whisper-small-3100h đạt
11,70% WER giữ định dạng và 8,20% WER sau chuẩn hóa; PhoWhisper-small lần lượt đạt
33,90% và 8,97%. Các số liệu phản ánh hiệu năng ASR tổng quát và quy ước chấm,
không phải bằng chứng về độ bền theo SNR hoặc vang. Checkpoint PhoASR công khai dùng
3.000 giờ thay vì 3.100 giờ do điều kiện cấp phép. @phoasr

VIVOS gồm tiếng đọc thu trong môi trường yên tĩnh, có thể làm nguồn cho đối chứng sạch–nhiễu.
Khi dùng checkpoint tiếng Việt, cần kiểm tra sự trùng lặp dữ liệu kiểm thử với dữ liệu huấn luyện.
@vivos @phowhisper @phoasr

Trong phạm vi công trình khảo sát, bằng chứng tiếng Việt tập trung vào tăng cường huấn luyện và
khớp miền. Các đối chứng có kiểm soát trên recognizer hiện đại, qua nhiều mức và loại suy giảm, còn ít
trong các công trình tiếng Việt được khảo sát. Đây là giới hạn của bằng chứng hiện có,
đặc biệt khi muốn đánh giá riêng tác động của frontend hoặc khả năng chuyển miền.
