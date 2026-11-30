# Một câu, hai loại nhiễu

Demo minh hoạ chọn sau khi xem kết quả. Cùng một câu test VIVOS được pha nhiễu trắng hoặc nhiễu điểm RIRS ở 0 dB. Cả hai điều kiện giữ nguyên lời nói và dùng cùng Whisper-large-v3 ép tiếng Việt. Câu gốc là «Chú bộ đội qua những câu chuyện của ông mới gần gũi làm sao». Số lỗi dưới đây tính trên 14 token theo khoảng trắng, giữ nguyên dấu tiếng Việt.

| Điều kiện | Sạch | Nhiễu | Tăng cường | Cố định .5 | Conf-OA |
| --- | ---: | ---: | ---: | ---: | ---: |
| Trắng 0 dB | 1 | 5 | 5 | 3 | 3 |
| Điểm RIRS 0 dB | 1 | 5 | 3 | 7 | 7 |

Ở nhiễu trắng, bản trộn cố định giữ được «Chú bộ đội» và nhiều từ hơn ở cuối câu. Ở nhiễu điểm, bản tăng cường nghe được «gần gũi» và ít lỗi nhất trong các phương án có nhiễu. Cùng một trọng số cho hai chuyển biến trái chiều. Các đoạn minh họa chỉ phục vụ trình bày. So sánh chính dùng toàn bộ 84 câu test. [Kết quả](RESEARCH_EVIDENCE.md#vivos-transfer-results)

```bash
OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 data/envs/pya/bin/python \
  experiments/A_se_control/followup/pack_examples.py VIVOSDEV14_163
for cfg in white0 rirs0; do
  for method in clean raw enh fixed conf; do
    ffplay -nodisp -autoexit -loglevel error \
      "data/silver/A/followup/demo/VIVOSDEV14_163/$cfg/$method.wav"
  done
done
```

Mỗi thư mục có `case.jsonl` với tham chiếu, transcript gốc, transcript đã chuẩn hóa, số lỗi và hash mẫu âm thanh đã được đối chiếu với đầu vào giải mã. Nếu hết thời gian trình bày, phát một lượt nhiễu → tăng cường → trộn cố định cho mỗi điều kiện. Bản demo FLEURS trước đây có thể phát độc lập với các cache này. [Demo FLEURS](../vi_transfer/DEMO_INDEX.md)

Nguồn phát âm VIVOS theo CC BY-NC-SA 4.0, đã thêm nhiễu, điều chỉnh gain, tăng cường và trộn phục vụ minh họa. Nhiễu điểm từ OpenSLR 28. Waveform nằm trong cache cục bộ. [VIVOS](https://zenodo.org/records/7068130) · [OpenSLR 28](https://www.openslr.org/28/)
