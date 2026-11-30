# Demo ngoại tuyến A · tăng cường tiếng nói và trộn tín hiệu

Hai câu đọc tiếng Việt từ pilot FLEURS cũ được chọn sau khi xem bản chép để minh hoạ hai kết quả trái chiều. Cả hai được pha nhiễu điểm RIRS ở −5 dB. Với cùng bộ nhận dạng PhoASR, trộn giảm lỗi ở một ca và tăng lỗi ở ca kia. Kết quả thực nghiệm A dùng cho báo cáo nằm trong [RESULTS.md](../RESULTS.md).

## Phát ngoại tuyến

```bash
# Tái tạo bản nghe và case.json từ cache, chỉ dùng CPU
data/envs/pya/bin/python experiments/A_se_control/vi_transfer/pack_demo.py

demo_a=data/silver/A/vi_transfer_demo
for recording in 1020360004532126324 10205789067921017036; do
  for clip in raw enh fixed_0.25 fixed_0.5 oa; do
    ffplay -nodisp -autoexit -loglevel error "$demo_a/$recording/$clip.wav"
  done
done
```

Thứ tự phát là tín hiệu nhiễu, tín hiệu đã tăng cường, trộn cố định với trọng số tín hiệu nhiễu 0,25 rồi 0,5, cuối cùng là Conf-OA. Các tệp `case.json` chứa toàn văn tham chiếu FLEURS đã so với TSV chính thức, bản chép gốc và chuẩn hoá, số lỗi, thời gian giải mã lưu từ pilot, nguồn nhiễu, vị trí cắt và hash. WAV phát lại là PCM 16-bit mono 16 kHz. Hai tín hiệu trộn cố định và tín hiệu Conf-OA được tái tạo từ đầu vào cache theo công thức pilot `w*y + (1−w)*xhat`, không thay đổi gain hay căn lại thời gian. Hai ca đều có độ trễ tương quan 0 mẫu. SNR từ tín hiệu nhiễu trừ nguồn sạch có cùng gain xấp xỉ −5,00 dB ở cả hai ca.

| Ca · FLEURS `vi_vn/test` | Tham chiếu | Nhiễu | Tăng cường | Cố định 0,25 | Cố định 0,5 | Conf-OA |
| --- | --- | --- | --- | --- | --- | --- |
| `1020360004532126324` · prompt `1819`, 16,38 s, `noise-free-sound-0028.wav` | 43 token | 5 lỗi | 2 lỗi | 1 lỗi | 1 lỗi | 1 lỗi, w=0,49257 |
| `10205789067921017036` · prompt `1787`, 9,30 s, `noise-free-sound-0016.wav` | 27 token | 2 lỗi | 1 lỗi | 3 lỗi | 3 lỗi | 3 lỗi, w=0,49055 |

Token tiếng Việt tách theo khoảng trắng, tương ứng đơn vị chính tả. Chuẩn hoá NFC, chữ thường, bỏ dấu câu, giữ dấu tiếng Việt và `đ`. Số lỗi ký tự trong `case.json` tính cả khoảng trắng chuẩn hoá. Không có chữ số trong tham chiếu hay các bản chép của hai ca này.

## Kịch bản trình bày khoảng 75 giây

- **0–10 giây.** Giới thiệu một câu FLEURS tiếng Việt và nhiễu môi trường được pha ở −5 dB. Hiện đoạn đầu tham chiếu «Trung Hoa cổ đại có một cách thức độc đáo».
- **10–31 giây.** Phát khoảng 4 giây đầu lần lượt của `raw.wav`, `enh.wav`, `fixed_0.5.wav` và `oa.wav` trong ca đầu, dùng tuỳ chọn `-t 4` của ffplay. Hiện cùng đoạn trong bản chép lưu sẵn, lần lượt «Trung Hoa có đại có một thách thức», «Trung Hoa Cối Đại có một cách thức», và «Trung Hoa cổ đại có một cách thức» cho cả hai cách trộn. Số lỗi tính trên toàn câu.
- **31–52 giây.** Chuyển sang ca thứ hai, có tham chiếu «Blog là công cụ kích thích sự hợp tác». Nghe khoảng 4 giây đầu âm nhiễu, âm tăng cường và Conf-OA. Bản chép lần lượt mở đầu «LO là cung cụ», «LO là công cụ» và «LO là cung cử». Âm đã tăng cường ít lỗi nhất ở ca này. Cảm nhận khi nghe và độ đúng của bản chép là hai tiêu chí riêng.
- **52–76 giây.** Cho thấy Conf-OA đặt trọng số gần 0,5 ở cả hai ca và cho cùng bản chép với trộn đều. Nêu số liệu chính thức trên SRB tiếng Anh với Whisper-large-v3. Trộn đều chọn trên dev đạt WER 4,28%, Conf-OA đạt 4,24%, chênh −0,04 điểm phần trăm với KTC 95% [−0,16; +0,07]. Nếu âm thanh gặp sự cố, hiển thị bảng số lỗi và các cụm từ ở trên.

## Xuất xứ

Google FLEURS (Conneau và cộng sự, CC BY 4.0), TSV bản `70bb2e84b976b7e960aa89f1c648e09c59f894dd` khớp byte với TSV cache. Nhiễu từ [OpenSLR SLR28](https://www.openslr.org/28/) (Apache 2.0), hai tệp point-source có xuất xứ MUSAN. Ghi rõ biến đổi pha nhiễu, tăng cường, trộn và đổi định dạng khi dùng đoạn nghe. [FLEURS](https://huggingface.co/datasets/google/fleurs)

Bộ tăng cường là ClearerVoice `alibabasglab/MossFormerGAN_SE_16K` (Apache 2.0). Bộ nhận dạng là `Qualcomm-AI-Research/PhoASR-whisper-small` (snapshot cache `da2d9ae0ac0a6a6faba20add61c2e980ccd85037`), BF16, greedy, ép `vi`, tối đa 200 token mới. Trọng số confidence dùng log xác suất token, gồm EOT. Điều khoản PhoASR ghi trong model card. Revision trọng số MossFormerGAN của lần chạy cũ không được lưu trong manifest. [MossFormerGAN](https://huggingface.co/alibabasglab/MossFormerGAN_SE_16K) · [PhoASR](https://huggingface.co/Qualcomm-AI-Research/PhoASR-whisper-small) · [Công thức Conf-OA](https://arxiv.org/html/2602.20967v2)

Nền tảng pilot và thứ tự suy luận trong [spikes/RESULTS.md](../../../spikes/RESULTS.md), với `spikes/prep_data.py`, `spikes/enhance_clearvoice.py`, `spikes/confoa.py` và `spikes/confoa_controls.py`. Lệnh CPU ở trên chỉ cần WAV và các bản chép đã lưu. Bản chép pilot A liên kết với WAV qua manifest và mã ca. Cache cũ không lưu hash waveform đầu vào lúc giải mã.
