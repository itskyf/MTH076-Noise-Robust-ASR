# Kịch bản trình bày · 15 phút

Số trang theo [PDF trình chiếu](../../data/submission/Nhom6_slide.pdf), tính cả bìa. Phần chính đến hết trang 14, dự kiến 14 phút 30 giây, gồm hai phút demo VIVOS. Chừa 30 giây để chuyển cửa sổ. Các dòng *in nghiêng* là ghi chú thao tác.

*Trước khi chiếu, kiểm tra `data/demo/manifest.json` và thử loa. Từ thư mục gốc, chạy `pixi run demo`. Mở `http://127.0.0.1:7860`, để sẵn tab **A · Speech Enhancement & Conf-OA**, tình huống **Cùng một câu tiếng Việt (VIVOS)**, loại nhiễu **Nhiễu trắng · 0 dB**. Mở sẵn PDF ở một cửa sổ riêng để quay lại trang 11 sau demo.*

## Trang 1 · 0:00–0:10 · Bìa

Em xin chào thầy cô và các bạn. Nhóm 6 trình bày về nhận dạng tiếng nói trong điều kiện nhiễu.

## Trang 2 · 0:10–1:00 · Lọc nhiễu có luôn giúp?

Bài toán của nhóm em là nhận dạng tiếng nói, gọi tắt là ASR, trên âm thanh có nhiễu. Cách phổ biến là đưa âm thanh qua bộ tăng cường rồi mới nhận dạng. Tiếng nền có thể nhỏ đi, nhưng bộ tăng cường cũng có thể làm biến dạng những âm giúp ASR phân biệt từ.

Câu hỏi là khi nào tăng cường làm bản chép sai hơn. Nhóm em thử cộng lại một phần tín hiệu gốc, rồi xem chọn trọng số theo từng câu có giúp thêm không. Trước hết, nhiễu ở đây gồm những gì?

## Trang 3 · 1:00–1:40 · Nhiễu là gì?

*Chỉ công thức, rồi chỉ ô sạch và lần lượt ba ô còn lại.*

Nhiễu là mọi thứ micro thu được ngoài lời của người cần chép, gồm ba phần như công thức.

Bốn ô là phổ đồ của cùng một câu: trục ngang là thời gian, trục dọc là tần số, chỗ càng sáng âm càng mạnh. Ở ô sạch, các vệt sáng là lời nói, tách rõ từng âm.

Tạp âm phủ lên cả nền và che bớt lời; ở 0 dB, lời và tạp âm mạnh ngang nhau. Vang làm mỗi âm kéo dài sang âm sau, các vệt bị nhòe. Người nói khác thì thêm vệt lời thật, ASR dễ chép nhầm người.

Phần phân tích sâu của nhóm em tập trung vào tạp âm.

## Trang 4 · 1:40–3:20 · Có thể can thiệp ở đâu?

*Chỉ đường suy luận ở giữa sơ đồ, từ trái sang phải, rồi đi theo sáu hướng. Dừng một nhịp ở hướng 1 để nối với ba hình ở trang trước.*

Đọc sơ đồ từ trái sang phải, ta đi từ âm thanh thu được đến bản chép. Các ô xanh lá là những bước có thể thêm vào đường suy luận. Ô màu be là các cách tác động từ bên ngoài, chẳng hạn ở lúc huấn luyện hoặc qua cảm biến.

Ở đầu vào, CleanMel phục hồi đặc trưng âm học để đưa vào bộ nhận dạng. Với OA và Conf-OA, ta cộng lại một phần tín hiệu gốc. Hai cách này cho phép nhóm em giữ nguyên bộ tăng cường và bộ nhận dạng, rồi đo xem chỉ đổi tín hiệu đầu vào thì bản chép thay đổi thế nào.

Nếu hai người nói chồng lên nhau, trước hết phải xác định lời nào thuộc về ai. PixIT tách các luồng âm thanh rồi ghép theo người. SSA đưa thông tin về lúc người đích đang nói vào bộ nhận dạng.

Ta cũng có thể thay cách mô hình học. HuBERT-VIC tập cho mô hình biểu diễn bản sạch và bản nhiễu của cùng câu gần nhau hơn. Cách này cần huấn luyện. DSUTA thì cập nhật mô hình khi gặp dữ liệu mới. Nếu các dự đoán dùng để cập nhật bị sai, lỗi có thể tích lũy.

Sau khi nhận dạng, RobustGER dùng các bản chép ứng viên để sửa văn bản. Nếu có video hoặc nhiều micro, CAV2vec hay beamforming còn có thêm nguồn thông tin, với điều kiện thiết bị được đồng bộ.

Với tiếng Việt, bằng chứng nhóm em tìm được chủ yếu nói về cách huấn luyện trong nhiễu.

## Trang 5 · 3:20–4:05 · Vì sao thử trên tiếng Việt?

Ở nghiên cứu của Nguyễn Thu Phương và cộng sự, hệ TDNN–LSTM được huấn luyện với dữ liệu có thêm nhiễu và nhãn nhiễu. Trên VIVOS-noise ở 5 dB, tỷ lệ từ bị chép sai, tức WER, giảm từ 38,02% xuống 23,10%.

Kết quả đó nói về cách huấn luyện. Trong các công trình nhóm em khảo sát, PhoWhisper và PhoASR báo WER chung, còn ViSQA và ViASR có dữ liệu nhiễu nhưng chưa tách kết quả theo mức nhiễu.

Trong phạm vi khảo sát, nhóm em chưa thấy phép đo riêng tác động của bộ tăng cường lên bản chép tiếng Việt. Nhóm em dùng VIVOS để thử việc đó với cùng một bộ nhận dạng.

## Trang 6 · 4:05–4:50 · Cùng bộ tăng cường, tác động đổi theo loại nhiễu

*Chỉ từng cặp cột. Trong mỗi cặp, chỉ cột gốc rồi đến cột sau tăng cường.*

Đây là 108 câu test tiếng Anh của 27 người nói, pha nhiễu ở 0 dB. Ba cặp cột đều dùng Whisper-large-v3 và bộ tăng cường MossFormerGAN.

Với nhiễu trắng, WER tăng từ 9,08% lên 16,40%. Sang WHAM!, WER giảm rõ; với MS-SNSD, WER cũng giảm nhưng khoảng tin cậy còn chứa 0. Với wav2vec2, tăng cường giúp ở cả sáu điều kiện có nhiễu đã thử.

Chỉ cần đổi loại nhiễu hoặc bộ nhận dạng, kết quả có thể đổi. Vậy nếu giữ lại một phần tín hiệu gốc, bản chép sẽ ra sao?

## Trang 7 · 4:50–5:50 · Cộng lại một phần tín hiệu gốc

*Chỉ hai tín hiệu ở sơ đồ, rồi chỉ chỗ chúng được cộng lại.*

Trong bài Conf-OA, Li và cộng sự dùng observation addition, gọi tắt là OA. Ta nhân tín hiệu gốc với `w`, nhân tín hiệu đã tăng cường với `1 − w`, rồi cộng lại. Với `w = 0,5`, ta lấy một nửa biên độ của mỗi tín hiệu.

Để làm đối chứng, nhóm em dùng OA cố định theo Ochiai và cộng sự. Ta chọn một trọng số trên tập phát triển, gọi là dev, rồi giữ nguyên trên test. Mỗi câu chỉ cần nhận dạng một lần.

Phần Li và cộng sự đề xuất là chọn trọng số theo confidence của từng câu. Họ chạy ASR trên hai đầu vào rồi dùng trọng số lớn hơn cho tín hiệu có điểm cao hơn. Lượt ASR thứ ba đọc tín hiệu kết hợp để lấy bản chép cuối.

Bảng 1 và 2 của bài Conf-OA thiếu đối chứng chọn trọng số cố định trên dev. Nhóm em bổ sung đối chứng này để đo riêng phần lợi ích do thay trọng số theo từng câu.

## Trang 8 · 5:50–6:35 · Thiết kế đối chứng và chia tập

Nhóm em so hai cách kết hợp với bản gốc và bản đã tăng cường. Để xem đổi trọng số theo từng câu có giúp thêm không, nhóm em đặt Conf-OA cạnh OA cố định và cạnh OA dùng trung bình trọng số Conf-OA trên dev.

Phép so cuối là chọn hẳn tín hiệu mà ASR tin hơn. Nhóm em cũng dùng bản chép tham chiếu để đo xem một bộ chọn lý tưởng còn có thể giảm bao nhiêu lỗi.

Thí nghiệm chính dùng ba bộ nhận dạng trên Speech Robust Bench, gọi tắt là SRB. Mỗi câu có một bản sạch và sáu bản pha nhiễu. Nhóm em chọn trọng số trên dev, gồm 13 người nói, rồi chấm trên test với 27 người nói khác.

## Trang 9 · 6:35–8:05 · Kết hợp có lợi, Conf-OA chưa vượt ổn định

*Chỉ hai cột đầu rồi đến cột OA cố định. Sau đó mới so hai cột kết hợp.*

Đây là WER gộp cả bảy điều kiện của Whisper-large-v3. Bản gốc là 5,10%, tăng cường riêng lên 5,79%. Khi kết hợp với trọng số cố định chọn trên dev, WER xuống 4,28%. Whisper-small cũng có kết quả cùng chiều.

Conf-OA đạt 4,24%. Chênh lệch chỉ 0,04 điểm phần trăm, khoảng tin cậy vẫn chứa 0. Với wav2vec2, kết luận phụ thuộc lưới trọng số: trên lưới đặt trước, Conf-OA hơn OA cố định; trên lưới mịn hơn, được thêm sau khi đã xem test, OA cố định lại hơn. Vì vậy với wav2vec2, nhóm em chưa kết luận được cách nào hơn.

Chọn hẳn một đầu vào theo confidence cũng có WER cao hơn OA cố định với Whisper-small và wav2vec2. Trên 24 lượt dev VIVOS dùng để đo thời gian, Conf-OA mất khoảng 2,4 lần thời gian của OA cố định.

*Chỉ dòng kết quả VIVOS và CHiME-6 dưới biểu đồ.*

Giữ trọng số 0,5 từ dev tiếng Anh, OA cố định giảm lỗi token so với bản gốc trên VIVOS, từ 16,30% xuống 14,27%. Trên các lượt nói đơn của hai phiên thu CHiME-6, WER cũng giảm, từ 27,27% xuống 23,26%. Giờ nhóm em mở một câu VIVOS để xem kết quả thay đổi thế nào khi đổi loại nhiễu.

## Trang 10 · 8:05–10:05 · Demo A, cùng một câu VIVOS

*Nếu Gradio hoặc loa gặp trục trặc, bấm **Bản chép dự phòng A6** trên slide. Dùng hai cột số lỗi `5–5–3–3` và `5–3–7–7` để nói về hai điều kiện. Sau câu chuyển ở mốc 9:45, về trang PDF 11.*

### 8:05–8:40 · Nghe bản gốc và bản tăng cường

*Chuyển sang Gradio. Ở **Nhiễu trắng · 0 dB**, chỉ hàng **Tham chiếu**.*

Câu tham chiếu là “Chú bộ đội qua những câu chuyện của ông mới gần gũi làm sao”. Demo phát lại âm thanh và bản chép Whisper-large-v3 đã lưu.

*Phát **Tín hiệu gốc có nhiễu**, chờ hết, rồi phát **Tín hiệu sau tăng cường**. Mỗi đoạn khoảng ba giây. Chỉ cụm “Chú bộ đổi” và cột số lỗi.*

Cả hai bản đều chép “Chú bộ đội” thành “Chú bộ đổi”, và đều sai năm trên mười bốn tiếng.

### 8:40–9:10 · Thử kết hợp ở nhiễu trắng

*Phát **Conf-OA**. Chỉ thanh trọng số, rồi lần lượt chỉ hai hàng **Fixed OA** và **Conf-OA**.*

Trên thanh này, Conf-OA nhân tín hiệu gốc với khoảng 0,45 trước khi cộng. Cả Conf-OA lẫn mức 50/50 đều chép đúng “Chú bộ đội”. Hai bản còn ba lỗi, dù chép phần cuối câu khác nhau.

### 9:10–9:45 · Đổi sang nhiễu điểm RIRS

*Chọn **Nhiễu điểm RIRS · 0 dB** ngay trong mục **Loại nhiễu (cùng câu nói)**. Phát **Tín hiệu sau tăng cường**. Chỉ “gần gũi” ở hàng đó rồi chỉ số lỗi của hai hàng kết hợp.*

Vẫn câu đó, vẫn mức 0 dB. Lần này bản gốc có năm lỗi. Bản đã tăng cường chép được “gần gũi” và còn ba lỗi. Cả hai tín hiệu kết hợp lại lên bảy lỗi.

Trọng số Conf-OA chỉ nhích từ 0,449 lên 0,465. Ở điều kiện này, chỉ tăng cường cho bản chép ít lỗi nhất.

### 9:45–10:05 · Quay lại câu hỏi trên slide

Đây là hai tình huống nhóm em chọn để minh họa. Khi thêm tín hiệu gốc, ta đưa một phần nhiễu trở lại. Vì sao có lúc bản chép vẫn tốt lên?

*Quay lại PDF, trang 11.*

## Trang 11 · 10:05–11:20 · Artifact gây nhiều lỗi hơn ở mức cao

Để trả lời, nhóm em dùng tiếng nói sạch và nhiễu đã biết làm tham chiếu. Phép chiếu tách đầu ra tăng cường thành phần lời nói đích, nhiễu dư và phần sai lệch còn lại, gọi là artifact.

*Chỉ nhóm cột «Mức gốc», rồi chỉ hai nhóm cột đã cân bằng năng lượng.*

Nhóm em giữ phần đích rồi thêm riêng từng thành phần. Ở mức gốc, thêm artifact làm WER tăng nhiều hơn thêm nhiễu dư, nhưng hai thành phần vốn có năng lượng khác nhau. Vì vậy, nhóm em so lại ở cùng năng lượng, lần lượt lấy mức của artifact và mức của nhiễu dư.

Trên 428 lượt SRB ở 0 dB, khi lấy mức năng lượng của artifact, thêm artifact gây nhiều lỗi hơn. Hiệu WER là 3,64 điểm phần trăm. Ở mức của nhiễu dư, chênh lệch chưa rõ. Kết quả ở mức cao cũng chưa rõ với nhiễu điểm VIVOS.

Cộng lại tín hiệu gốc đưa nhiễu trở lại và làm phần artifact nhỏ đi. Phép đo này gợi ý vì sao sự đánh đổi đó có lúc làm bản chép tốt lên. Còn trên một bản thu mới, nên chọn trọng số nào?

## Trang 12 · 11:20–12:35 · Xếp hạng đầu vào và chọn trọng số

Khi hai đầu vào có số lỗi khác nhau, confidence giúp xếp xem đầu vào nào ít lỗi hơn. Với Whisper-large-v3 trên các lượt test SRB có nhiễu, phép xếp hạng đạt AUROC 0,75.

Nhớ lại ca nhiễu trắng vừa nghe. Hai đầu vào đều có năm lỗi, còn tín hiệu kết hợp có ba. Trên SRB ở 0 dB, gần một nửa số lượt cũng có hai đầu vào cùng số lỗi. Tính riêng nhóm đó, OA cố định vẫn giảm WER từ 3,78% xuống 3,31%.

*Chỉ hai cột xám từ trái sang phải.*

Hai cột xám đều dùng bản chép tham chiếu. Cột thứ nhất chọn đầu vào ít lỗi hơn. Cột cuối chọn bản chép ít lỗi nhất trong các trọng số đã giải mã cho từng câu. So với OA cố định, cột cuối còn giảm được gần ba điểm phần trăm WER.

Xếp được hai đầu vào vẫn chưa cho biết bản chép của tín hiệu kết hợp sẽ ra sao. Đó là chỗ nhóm em muốn sửa.

## Trang 13 · 12:35–13:50 · Ước lượng lỗi rồi mới chọn

*Đi từ trái sang phải theo sơ đồ.*

Nhóm em bắt đầu từ trọng số cố định đã chọn trên dev. Thử thêm hai mức lệch 0,25 về hai phía, rồi chạy ASR trên từng tín hiệu kết hợp.

Bộ ước lượng dùng bản chép và thông tin lúc giải mã, như số token và điểm confidence, để dự đoán WER. Lấy bản có WER dự đoán thấp nhất. Nhóm em chỉ đổi nếu mức giảm ước lượng so với OA cố định vượt ngưỡng.

Tập huấn luyện bộ ước lượng và tập chọn ngưỡng đều có bản chép tham chiếu, với hai nhóm người nói khác nhau. Khi chạy trên câu mới, bộ chọn chỉ dùng lỗi ước lượng từ tối đa ba lượt nhận dạng.

Nhóm em chưa thử cách này. Trên người nói mới, phép thử sẽ so với OA cố định, Conf-OA và bộ chọn bỏ ngưỡng. Dùng bản chép tham chiếu để tính oracle trên đúng các trọng số ứng viên, rồi đo cả WER và thời gian xử lý.

## Trang 14 · 13:50–14:30 · Kết luận

Tăng cường có lúc giúp, có lúc làm bản chép sai hơn. Trên SRB, OA cố định giảm WER ở hai mô hình Whisper. Với wav2vec2, kết quả này xuất hiện khi dùng lưới bổ sung. Xu hướng có lợi của trọng số cố định cũng thấy trên VIVOS và các lượt nói đơn CHiME-6.

Conf-OA cần ba lượt nhận dạng mỗi câu và chưa cho lợi ích tăng thêm nhất quán. Kết quả chính dựa trên tiếng đọc pha nhiễu của 27 người nói test, với một bộ tăng cường chính. Bước tiếp theo là thử chọn trọng số theo lỗi ước lượng của từng bản chép ứng viên.

Nhóm em xin cảm ơn và xin mời thầy cô và các bạn đặt câu hỏi.

## Demo dự phòng khi có câu hỏi

### Tab B · CleanMel · Nối với phục hồi tín hiệu ở trang 4

*Mở **Tiếng vang phòng (reverb)**. Chỉ hai cột **Raw** và **Direct Mel**.*

Ở tab A, ta xử lý dạng sóng rồi đưa vào ASR. Với CleanMel, nhóm em phục hồi phổ log-Mel. Có thể đưa phổ thẳng vào ESPnet REVERB, hoặc dùng Vocos dựng lại dạng sóng để bộ nhận dạng tự trích phổ.

Ở câu có vang đang chiếu, phổ CleanMel gần phổ sạch hơn theo phép đo L1, nhưng đưa Mel trực tiếp vào ASR làm số lỗi tăng từ 3 lên 7 trên 21 từ. Nhưng tính trên cả 84 câu test có vang RWCP với cùng bộ nhận dạng, WER lại giảm từ 23,7% xuống 22,2%: số lỗi bớt đi ở những câu được lợi nhiều hơn số lỗi tăng thêm ở những câu như câu đang chiếu.

*Kết quả gộp trên tập có vang nằm trong [kết quả CleanMel, mục 4](../../experiments/D_cleanmel/RESULTS.md#4-main-result-raw-vs-direct-cleanmel-mel-vs-cleanmelvocos-two-recognizers-observed). Nếu cần thêm một tình huống, chọn **Tiếng máy điều hòa 0 dB** và chỉ số lỗi theo ba cột. Mục **Kết quả tổng hợp trên toàn tập** và A9 ở trang 24 cho số liệu MS-SNSD 0 dB. A8 ở trang 23 cho thấy CleanMel và OA can thiệp ở đâu.*

Với câu có tiếng máy điều hòa, bản gốc sai 8 trên 16 từ. Đưa Mel trực tiếp và đi qua Vocos đều còn 4 lỗi. Trên tập test nhiễu MS-SNSD 0 dB, WER gộp của ESPnet REVERB giảm từ 72,2% xuống 35,2% với Mel trực tiếp.

### Tab C · PixIT và tab D · SSA · Nối với lời nói chồng nhau ở trang 3

*Ở tab C, chọn **Hai người nói chồng lấn nhiều**. Chỉ hai nguồn tham chiếu, rồi chỉ bảng so sánh hai cấu hình PixIT và timeline của cấu hình mặc định. Chuyển sang tab D, giữ đúng tình huống đó để so cách biểu diễn đầu ra.*

Khi hai người nói cùng lúc, ta còn cần gán lời cho đúng người. Ở ca này, bộ lọc của PixIT mặc định loại cả hai embedding. Hệ thống cuối cùng chỉ gom được một cụm. Bản điều chỉnh lấy embedding từ âm thanh đã tách và nới điều kiện lọc. Ở ca này, kết quả có hai cụm. Cách lấy embedding từ tín hiệu đã tách có tiền lệ ở công trình của Kalda và cộng sự tại DISPLACE 2024.

Sang SSA, cùng đoạn thu đi thẳng vào bộ nhận dạng, kèm thông tin Sortformer dự đoán về lúc từng người nói. Nhìn hàng `speaker_2` trên timeline. Sortformer đánh dấu có hoạt động, còn bộ nhận dạng không xuất đoạn chép nào cho hàng này.

*Nếu cần đối chiếu hai quy trình, mở trang 22 (A7). Tab D hiển thị timeline và bản chép của ca đã lưu.*

### Tab E · Mega-ASR · Nối với câu hỏi về cách chọn ở trang 12

*Nếu đã mở demo với `pixi run demo --with-mega`, chọn ca FLEURS **Nhiễu điểm RIRS, −5 dB**, rồi chỉ điểm `p(degraded)` và ba bản chép. Có thể dùng trang 24 (A9) nếu tab đang ẩn.*

Bộ định tuyến chấm âm thanh có nhiễu và chọn nhánh LoRA. Trên câu này, mô hình gốc chép đúng, còn nhánh được chọn sai hai chỗ. Điểm nhận ra âm thanh bị nhiễu cũng cần được kiểm tra xem có giúp chọn đúng cách nhận dạng hay không.

### Tab F · RobustGER · Nối với sửa lỗi sau nhận dạng ở trang 4

*Chọn **Ca hiệu chỉnh tốt**, chỉ N-best và hai bản chép cuối. Đổi sang **Ca hiệu chỉnh sai** để chỉ số lỗi tăng.*

Tab A can thiệp trước khi chép. Ở đây, RobustGER dùng năm giả thuyết Whisper đã sinh để viết lại bản chép. Demo phát bản sạch làm tham chiếu và hiển thị các giả thuyết cùng bản hiệu chỉnh đã lưu.

Ở ca đầu, bản viết lại hết lỗi. Ở ca thứ hai, số lỗi tăng từ hai lên ba. Cũng như với bước xử lý âm thanh, cần đối chiếu bản chép cuối để biết bước sửa có giúp hay không.

## Trang dự phòng trong PDF

- **15** · Mục lục phụ lục.
- **16 (A1)** · Kết quả đầy đủ của ba bộ nhận dạng, bộ tăng cường FRCRN và phép thử chọn hẳn một tín hiệu.
- **17 (A2)** · Đối chứng OA dùng trung bình trọng số của Conf-OA. Phân tích bổ sung trên SRB 0 dB và VIVOS.
- **18 (A3)** · Tỷ lệ lỗi token và lỗi ký tự (CER) trên VIVOS, kèm kết quả giải mã lại bằng Whisper gốc.
- **19 (A4)** · Phân tích artifact và nhiễu dư theo loại nhiễu trên SRB và VIVOS.
- **20 (A5)** · Hai phiên CHiME-6 và chi phí suy luận. Hệ số thời gian thực RTF là 0,130 với OA cố định và 0,310 với Conf-OA, đo trong lượt chạy riêng với 24 lượt dev VIVOS.
- **21 (A6)** · Bản chép và số lỗi của hai tình huống demo VIVOS.
- **22 (A7)** · Hai cách xử lý lời nói chồng nhau, PixIT và SSA.
- **23 (A8)** · Ba cách can thiệp vào tín hiệu trước ASR: phục hồi waveform, phục hồi log-Mel và kết hợp hai tín hiệu.
- **24 (A9)** · Kết quả bổ trợ của Mega-ASR, PixIT, CleanMel và nguồn chính.
