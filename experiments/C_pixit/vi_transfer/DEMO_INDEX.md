# Demo ngoại tuyến C · gán lời cho người nói

Hai ví dụ được chọn sau khi xem kết quả trên tập test SparseLibriMix tiếng Anh. Dùng chúng để minh hoạ cơ chế và trường hợp bất lợi. Số tổng hợp cho báo cáo lấy từ tập xác nhận trong [kết quả C §5.3](../RESULTS.md#53-frozen-confirmation-set-48-new-utterance-mixtures-settings-fixed-beforehand-scored-once-datagoldctables_confirmmd). Nếu hướng chính là tăng cường tiếng nói, dùng [demo A](../../A_se_control/vi_transfer/DEMO_INDEX.md).

## Phát ngoại tuyến

Các đường dẫn trong khối lệnh tính từ gốc checkout thí nghiệm. Mỗi thư mục ca có `case.json` với thứ tự luồng, bản chép gốc, câu tham chiếu, dấu thời gian, số cụm, chẩn đoán cục bộ và hash. WAV là PCM 16-bit mono 16 kHz dùng để nghe. Các điểm và bản chép lấy từ tín hiệu gốc trong cache, trước khi đổi định dạng phát.

```bash
# Tạo lại WAV và case.json từ cache, chỉ dùng CPU, không cần mạng
data/envs/prep/bin/python experiments/C_pixit/vi_transfer/pack_demo.py

# Ca chồng lấn cao theo thứ tự trình bày, gồm luồng im lặng V0_auto_1
demo_c=data/silver/C/vi_transfer_demo
case_c="$demo_c/mix_0000481"
for clip in mix_single_0 V0_auto_0 V0_auto_1 V9_filt_sep_0 V9_filt_sep_1 oracle_sources_0 oracle_sources_1; do
  ffplay -nodisp -autoexit -loglevel error "$case_c/$clip.wav"
done

# Ca bất lợi. Năm tệp V9 tương ứng năm luồng đầu ra, theo đúng thứ tự lưu.
case_c="$demo_c/mix_0000199"
for clip in mix_single_0 V0_auto_{0,1} V9_filt_sep_{0,1,2,3,4} oracle_sources_{0,1}; do
  ffplay -nodisp -autoexit -loglevel error "$case_c/$clip.wav"
done
```

| Ca và dữ liệu | V0 mặc định | V9 |
| --- | --- | --- |
| `mix_0000481` · 2,95 s, một chunk. Chồng danh định 100%, chồng thực theo metadata 67,9% (giao/hợp các khoảng hoạt động), SIR −1,00 dB. Nguồn `2094-142345-0035`, `1580-141084-0035`. | Bộ lọc nhận 0/2 embedding cục bộ đang hoạt động, hai nguồn rơi vào một cụm, thêm một luồng toàn số 0. cpWER 66,7% (14/21), DER 0,56%. | Hai cụm, hai luồng có tiếng, cpWER 9,5% (2/21). |
| `mix_0000199` · 6,112 s, bốn chunk, chồng 0%, SIR −6,02 dB. Nguồn `5105-28240-0014`, `7176-92135-0025`. | Bộ lọc nhận 8/8 embedding cục bộ đang hoạt động, hai cụm, cpWER 13,0% (3/23). | Năm cụm và năm luồng có tiếng, cpWER 87,0% (20/23). |

Nguồn tham chiếu `oracle_sources_0` và `oracle_sources_1` là hai tín hiệu sạch đã căn thời gian và chỉnh mức để tạo hỗn hợp. Phát chúng để nghe nội dung gốc. Hai nguồn này chỉ dùng ngoại tuyến để đối chiếu và chẩn đoán. ASR bỏ qua luồng có biên độ đỉnh dưới `1e-6` và trả chuỗi rỗng. Trong ca cao, tệp `V0_auto_1.wav` thực sự toàn số 0.

### Bản chép hiển thị cho ca chồng lấn cao

| Nguồn hoặc luồng | Văn bản |
| --- | --- |
| Tham chiếu S1 | BUT NOT MORE THAN WHAT'S IN THE BIBLE AUNT SAID DINAH |
| Tham chiếu S2 | HE COULD EXAMINE THE PAPERS IN HIS OWN OFFICE |
| V0 luồng 0 | He could examine the papers in his own office, said Dinah. |
| V0 luồng 1 | ∅ |
| V9 luồng 0 | He could examine the papers in his own office. |
| V9 luồng 1 | Not more than what's in the Bible, Ant, said Dinah. |

### Bản chép hiển thị cho ca không chồng lấn

| Nguồn hoặc luồng | Văn bản |
| --- | --- |
| Tham chiếu S1 | ARE YOU CERTAIN THAT THIS IS THE MEDITERRANEAN |
| Tham chiếu S2 | IT IS TO LET HAMLET IF THAT HAPPEN TO BE THE NAME OF YOUR CHARACTER |
| V0 luồng 0 | It is to let Hamlet, if that happened to be the name of your character. |
| V0 luồng 1 | I'm certain that this is the Mediterranean. |
| V9 luồng 0 | It is to let Hamlet, if that happened to be the name of your character. |
| V9 luồng 1 | This is the Mediterranean. |
| V9 luồng 2 | This is the Mediterranean. |
| V9 luồng 3 | In the certain of the state of Mediterranean |
| V9 luồng 4 | I'm certain that this is the Mediterranean Ocean. |

## Kịch bản trình bày khoảng 80 giây

- **0–10 giây.** Phát hỗn hợp `mix_0000481`. Đặt câu hỏi «Hệ thống tìm được hai người đang nói thì có chép đúng lời của từng người không?»
- **10–28 giây.** Phát hai luồng V0 theo thứ tự, giữ nguyên khoảng im lặng của luồng thứ hai. Chỉ ra cụm «said Dinah» bị ghép vào lời người còn lại. DER đo lỗi thời gian hoạt động và nhãn người nói sau khi ghép nhãn. cpWER đo lỗi bản chép sau khi tìm hoán vị tốt nhất giữa các luồng và tính cả luồng thừa hoặc thiếu. Ca này có DER 0,56% nhưng cpWER 66,7%.
- **28–51 giây.** Cho thấy bộ tách cục bộ vẫn tạo được hai tín hiệu có lời của hai người (SI-SDR cục bộ 8,16 và 9,58 dB khi đối chiếu với nguồn oracle). Bộ lọc mặc định giữ 0/2 embedding và cả hai nguồn bị gán cùng cụm. Phát hai luồng V9. V9 gồm hai thay đổi nhóm cài đặt trên pipeline có sẵn: tính cả frame nói chồng khi lọc embedding đưa vào gom cụm (A), và lấy embedding từ tín hiệu đã tách (B). B đã được Kalda và cộng sự dùng cho DISPLACE 2024 ([§2.1.2](https://www.isca-archive.org/interspeech_2024/kalda24_interspeech.html), DOI 10.21437/Interspeech.2024-2462), nên không phải ý tưởng của nhóm. Nền tảng là [PixIT §2.2](https://arxiv.org/html/2403.02288#S2.SS2). Trong demo, V0 là «cấu hình mặc định» và V9 là «điều chỉnh gom cụm».
- **51–67 giây.** Chuyển sang `mix_0000199`. Hiện hai bản chép V0 và năm bản chép V9. Phát đoạn ngắn của hai luồng V9 lặp «This is the Mediterranean». Bộ gom cụm có thể chia lời của cùng một người ra nhiều luồng kể cả khi hai người không nói chồng.
- **67–82 giây.** Chỉ bảng xác nhận ở 60% và 100% danh định. Đây là tiếng Anh đọc, hai người nói trộn tổng hợp. Nếu phần phát âm thanh gặp sự cố, chiếu hai bảng bản chép và các số cụm ở trên.

## Xuất xứ

LibriSpeech test-clean (Vassil Panayotov và cộng sự, CC BY 4.0), hỗn hợp tạo từ metadata và mã SparseLibriMix ở `7ad4fe6c32380f24e1be17271af6307df4e7132e` (mã MIT). Hai ca dùng bản clean, không pha WHAM. Giữ tên corpus và ghi rõ các thay đổi trộn/tách/đổi định dạng khi trích dẫn các đoạn nghe. [LibriSpeech](https://www.openslr.org/12/) · [SparseLibriMix](https://github.com/popcornell/SparseLibriMix/tree/7ad4fe6c32380f24e1be17271af6307df4e7132e)

Checkpoint pipeline `pyannote/speech-separation-ami-1.0` cùng model tách `pyannote/separation-ami-1.0`. Snapshot cache kiểm tra tại máy lần lượt là `9486b106945ae0cc0784041a08bfcdba5edadfb9` và `4d38e95cfd067c894b8b60b00761831fb01e4a8c`. Cấu hình pipeline chỉ định ECAPA `speechbrain/spkrec-ecapa-voxceleb@5c0be3875fda05e81f3c004ed8c7c06be308de1e`. Cache hiện có `0f99f2d0ebe89ac095bcc5903c4dd8f72b367286` và manifest lần chạy cũ không ghi revision ECAPA thực tế. ASR cố định `openai/whisper-large-v3`, snapshot cache `06f233fe06e710322aca913c1bc4249a0d71fce1`, BF16, greedy, ép `en`, tối đa 200 token mới. Tái lập khâu suy luận từ đầu dùng lệnh trong [kết quả C §2](../RESULTS.md#re-run-commands-repo-root). Các bản chép trong demo đã được đối chiếu với SHA-1 waveform trong cache C.
