# Noise-Robust ASR · Demo MTH076 Nhóm 6

Gradio phát âm thanh và hiển thị bản chép, phổ và timeline từ dữ liệu đã lưu.
Các tab mặc định là A, B, C, D và F với 11 tình huống. Tab E có thêm ba tình huống khi chạy với `--with-mega`.
Vì vậy đổi tình huống chỉ đọc gói cục bộ, không chạy lại mô hình. Khi chuẩn bị bundle, các bước dựng hình và kiểm tra cache chạy trên CPU.

| Tab | Câu hỏi dẫn dắt |
| --- | --- |
| A · Speech Enhancement & Conf-OA | Khử nhiễu rồi đưa lại một phần tín hiệu gốc có giúp ASR nhận dạng tốt hơn không? |
| B · CleanMel | ASR vốn dùng đặc trưng âm học, vậy có cần tái tạo waveform sau khi khử nhiễu không? |
| C · PixIT | Làm thế nào tách và giữ đúng lời nói của từng người khi họ nói đồng thời? |
| D · SSA · NeMo Multitalker | Có thể nhận dạng riêng từng người mà không cần tách waveform không? |
| F · RobustGER | Có thể tận dụng những giả thuyết ASR chưa được chọn để sửa bản chép không? |

## Khởi chạy (pixi)

Từ thư mục gốc repo, dùng `data/demo/` đã có nếu bên trong có `manifest.json` và các tệp phát lại:

```bash
pixi run demo
```

Mở `http://127.0.0.1:7860`. Có thể dùng `pixi run demo --port 7870 --with-mega` để xem tab E.
Nếu đã chép bundle sang đường dẫn khác, truyền `--bundle /duong/dan/den/data/demo`.

Chỉ chạy `pixi run demo-prepare` khi cần đóng gói lại từ cache thực nghiệm. Lệnh đọc
`data/silver/`, `data/gold/` và `data/bronze/robust_hyporadise/test_lf_Babble_0dB.pt` (tab F, cần Torch CPU).
Nếu cache ở ngoài repo, truyền `--data /duong/dan/den/data`. Bundle lưu manifest, bản chép, PNG
và WAV PCM 16-bit mono 16 kHz. Lệnh chuẩn bị báo tình huống bị thiếu.

Trên máy trình bày, cài môi trường trước khi ngắt mạng. Với môi trường Pixi đã cài, dùng
`pixi run --offline --as-is demo` để chạy bằng cache cục bộ. Có thể dùng Python 3.13 với `demo/requirements.txt` (Gradio 6.32.0). Với môi trường Python đã cài, chạy
`python demo/app.py --bundle /duong/dan/den/data/demo`. Muốn xây lại bundle thì cần `demo/requirements-prepare.txt`.

Kiểm tra nhanh với `cd demo && pixi run python -m unittest test_words test_parts`.
Nếu Gradio hoặc loa lỗi, dùng slide A6 để đối chiếu bản chép đã lưu.

## Trình bày tab A

Chọn “Cùng một câu tiếng Việt (VIVOS)”. Ở nhiễu trắng 0 dB, phát lần lượt tín hiệu gốc
và tín hiệu sau tăng cường; mỗi bản có 5/14 lỗi. Sau đó cho nghe Conf-OA với `w = 0,449`: chỉ hai bản kết hợp (Conf-OA và OA cố định)
cùng xuống còn 3/14 lỗi. Trọng số `w` nhân với waveform gốc trong
`z = w·y + (1−w)·x̂`. Thanh trọng số biểu diễn hệ số nhân biên độ của hai waveform.

Chuyển sang nhiễu điểm RIRS 0 dB, nơi hai bản kết hợp đều làm số lỗi tăng so với tín hiệu gốc. Số lỗi lần lượt là 5/3/7/7 cho gốc, tăng cường,
OA cố định và Conf-OA. Conf-OA dùng `w = 0,465`, còn OA cố định giữ 0,50, mức lấy từ dev tiếng Anh.
Hai tình huống được chọn để minh họa. Dải “Kết quả chính thức” là kết quả SRB tiếng Anh
của Whisper-large-v3 trên test gộp bảy điều kiện gồm sạch.

## Mỗi tab

| Tab | Điều cần quan sát | Vùng mở rộng |
| --- | --- | --- |
| A | Sơ đồ phân nhánh (nét liền = waveform, nét đứt = confidence) với `c(y)`, `c(x̂)`, `w` của ca đã lưu; thanh trọng số; bảng tham chiếu / raw / SE / Fixed 50/50 / Conf-OA (audio + bản chép tô lỗi + số lỗi, tỷ lệ lỗi token tách khoảng trắng, thanh cùng thang). VIVOS có hai loại nhiễu trên cùng câu; hai ca FLEURS dùng checkpoint PhoASR công khai; mỗi ca có các mức Fixed OA đã giải mã riêng. | Đối chứng Fixed OA (FLEURS có 25/75 và 50/50, mỗi mức giải mã riêng), Quan sát phổ (gồm mọi mức Fixed OA đã lưu của điều kiện đang chọn), Chi tiết bản chép, cấu hình |
| B | Đầu vào chung + log-Mel sạch (oracle); sơ đồ ba đường; ba cột raw / direct Mel / Vocos, mỗi cột có log-Mel thật (cùng thang màu), khoảng cách Mel, audio (direct Mel không có), bản chép tô lỗi, WER. Ca reverb: khoảng cách L1 Mel giảm 4% nhưng direct Mel làm số lỗi tăng từ 3 lên 7. | Kết quả tổng hợp Track D |
| C | Hỗn hợp + tham chiếu theo nguồn (oracle); sơ đồ pipeline; hai cột PixIT gốc / PixIT điều chỉnh: cpWER nổi bật, DER nhỏ, chuỗi slot → cụm → luồng, timeline cùng trục thời gian, audio và bản chép từng luồng (luồng im lặng/dummy ghi rõ). `mix_0000481`: PixIT gốc gom 2 nguồn vào 1 cụm; `mix_0000199`: PixIT điều chỉnh over-clustering 5 cụm. | “Vì sao PixIT điều chỉnh thay đổi kết quả?”: lọc embedding, cosine mixture vs tín hiệu tách, bảng bốn biến thể, slot → cụm PixIT gốc + SI-SDR |
| D | Cùng hai mixture như PixIT; sơ đồ PixIT vs SSA (mixture đi thẳng vào Parakeet); timeline chung activity (RTTM) + segment ASR (SegLST) theo speaker, danh sách segment đánh số. `speaker_2` ở `mix_0000481` chỉ có hoạt động; segment vượt mốc cuối audio được giữ nguyên và ghi chú. | Định dạng đầu ra và lưu ý |
| F | Ground truth một lần; N-best 5 vị trí thật (thứ tự gốc, ghi “trùng rank N”, tô từ khác top-1) → RobustGER → so sánh top-1 / bản chép mới theo số lỗi. Ca tốt giảm từ 1 xuống 0 lỗi (bản chép mới nằm ngoài N-best); ca xấu tăng từ 2 lên 3 lỗi. Chỉ minh họa ở mức văn bản, không có audio đúng ID. | Chi tiết embedding và score (`am_score` raw, `emb_diff` 20×384, cặp ‖Δ‖) |
| E (ẩn) | `--with-mega`: `p(degraded)` là điểm phân loại tình trạng âm học. Routed áp dụng lại quy tắc trên bản chép đã lưu. | |

## Phân loại nguồn của những gì hiển thị

| Loại | Gồm |
| --- | --- |
| Đầu ra đã lưu | Bản chép, confidence, số lỗi, waveform, nhãn và thời điểm dự đoán. Tab F dùng N-best và `am_score` đã phát hành. |
| Tính lại trên CPU (không phải inference mới) | Mel của raw/Vocos (tab B, quy ước CleanMel, khớp `mel_metrics_main.jsonl` trong 0,05), DER = (fa+miss+conf)/total (tab C), phổ từ waveform đã lưu, timeline từ mốc đã lưu |
| Oracle / reference | tham chiếu, waveform sạch, nguồn LibriSpeech, log-Mel sạch, SI-SDR so với oracle |
| Replay policy | tab E (Mega-ASR) |
| Schematic (minh họa cơ chế, đã ghi trên hình) | mọi sơ đồ; chuỗi slot → cụm → luồng của tab C chỉ dùng số đếm thật, không phải trace từng slot |

## Kiểm chứng

`prepare.py` kiểm bằng assert: hash waveform VIVOS (sạch giống nhau giữa hai điều kiện), hash bản phát FLEURS/PixIT, Conf-OA
`w = c(y)/(c(y)+c(x̂)+1e-8)` áp lên waveform có nhiễu, Fixed OA VIVOS w = 0,5, tra output theo khóa `method`, diagnostics và số cụm PixIT khớp biến thể,
CleanMel: shape và khoảng cách Mel khớp `mel_metrics_main.jsonl`, RobustGER: N-best/ground truth khớp lượt chạy và hàng `emb_diff` bằng 0 đúng ở cặp trùng văn bản,
SSA và PixIT cùng waveform/manifest/thời lượng. Tab B chỉ tô lỗi khi số lỗi tính lại bằng số lỗi đã lưu.
`test_parts.py` kiểm nhận xét động (SE giúp/không, OA hại, over-clustering, RobustGER làm xấu), escaping HTML, thanh hệ số và timeline vượt mốc audio.

Giới hạn đã biết:

- FLEURS chỉ có hash bản phát PCM (pilot cũ không lưu hash waveform lúc giải mã).
- PixIT không lưu assignment từng slot và số embedding qua bộ lọc của PixIT điều chỉnh, nên chỉ có số cụm.
- Hai biến thể chỉ đổi một yếu tố chưa có cpWER; SSA không có cpWER (không đưa vào UI).
- `am_score` không có định nghĩa trong dataset card, và ý nghĩa hai khối `emb_diff` chưa xác minh.
- VIVOS chỉ có Fixed OA 50/50.
- Tab F không có audio đúng ID, và N-best không được tạo lại bằng Whisper.

Các ca được chọn sau khi xem kết quả. Bundle cục bộ nằm ngoài Git.

## Nguồn dữ liệu, model và giấy phép

Bundle dành cho trình diễn đồ án.
Waveform VIVOS và FLEURS đã được pha nhiễu, tăng cường hoặc kết hợp. Các
đoạn SparseLibriMix đã căn thời gian, chỉnh mức, trộn và tách; các đoạn
tham chiếu dùng đối chiếu. Phiên bản phát là PCM 16-bit. Điểm và transcript
lấy từ đầu vào giải mã gốc. Đã đối chiếu hash waveform VIVOS và hash bản phát FLEURS, PixIT.
Các ghi chú thí nghiệm dưới đây mô tả nguồn gốc dữ liệu và cấu hình chi tiết.

- **A.** VIVOS của AILAB VNUHCM, CC BY-NC-SA 4.0. FLEURS, CC BY
  4.0. Nhiễu điểm OpenSLR 28, Apache-2.0. MossFormerGAN_SE_16K,
  Apache-2.0. Whisper-large-v3 upstream, MIT. PhoASR-whisper-small
  mang BSD 3-Clause Clear và Qualcomm Responsible AI License.
  [VIVOS](https://zenodo.org/records/7068130) ·
  [FLEURS](https://huggingface.co/datasets/google/fleurs) ·
  [OpenSLR 28](https://www.openslr.org/28/) ·
  [MossFormerGAN](https://huggingface.co/alibabasglab/MossFormerGAN_SE_16K) ·
  [Whisper](https://github.com/openai/whisper#license) ·
  [PhoASR](https://huggingface.co/Qualcomm-AI-Research/PhoASR-whisper-small) ·
  [Demo VIVOS](../experiments/A_se_control/followup/VIVOS_DEMO.md) ·
  [Demo FLEURS](../experiments/A_se_control/vi_transfer/DEMO_INDEX.md).
- **B.** LibriSpeech test-clean, CC BY 4.0. Nhiễu từ MS-SNSD
  (mã MIT; xem giấy phép các nguồn audio trong README upstream)
  và RIR RWCP trong OpenSLR 28 (Apache-2.0). CleanMel và Vocos
  weights, BigScience OpenRAIL-M; model ESPnet REVERB, CC BY 4.0.
  Log-Mel đầu vào được tính lại theo quy ước CleanMel để vẽ. Feature
  phục hồi, waveform Vocos và ba bản chép lấy từ Track D.
  [LibriSpeech](https://www.openslr.org/12/) ·
  [MS-SNSD](https://github.com/microsoft/MS-SNSD) ·
  [CleanMel](https://huggingface.co/WestlakeAudioLab/CleanMel) ·
  [ESPnet REVERB](https://huggingface.co/espnet/kamo-naoyuki_reverb_asr_train_asr_transformer2_raw_en_char_rir_scpdata-truncated-0e9753) ·
  [Track D](../experiments/D_cleanmel/RESULTS.md).
- **C.** LibriSpeech CC BY 4.0, trộn theo SparseLibriMix (mã MIT).
  Các checkpoint pyannote `speech-separation-ami-1.0` và
  `separation-ami-1.0` mang MIT, ECAPA mang Apache-2.0, Whisper
  upstream mang MIT.
  [SparseLibriMix](https://github.com/popcornell/SparseLibriMix/tree/7ad4fe6c32380f24e1be17271af6307df4e7132e) ·
  [Pipeline](https://huggingface.co/pyannote/speech-separation-ami-1.0) ·
  [Checkpoint tách](https://huggingface.co/pyannote/separation-ami-1.0) ·
  [ECAPA](https://huggingface.co/speechbrain/spkrec-ecapa-voxceleb) ·
  [Demo PixIT](../experiments/C_pixit/vi_transfer/DEMO_INDEX.md).
- **D.** Cùng SparseLibriMix với PixIT. SSA (*self-speaker adaptation*)
  dùng `multitalker-parakeet-streaming-0.6b-v1` (revision `8749fc7`)
  cùng `diar_streaming_sortformer_4spk-v2.1` (revision `cd03eee`),
  NVIDIA Open Model License. Lượt chạy Track C dùng BF16, attention
  context `[70,13]`, batch 1 và speaker supervision từ diarization.
  `prepare.py` xác minh cùng waveform và manifest với PixIT.
  [Parakeet](https://huggingface.co/nvidia/multitalker-parakeet-streaming-0.6b-v1) ·
  [Sortformer](https://huggingface.co/nvidia/diar_streaming_sortformer_4spk-v2.1) ·
  [Lệnh gốc](../experiments/C_pixit/run_nemo.sh) ·
  [Track C](../experiments/C_pixit/RESULTS.md).
- **E.** LibriSpeech, FLEURS và OpenSLR 28 như trên. Mega-ASR và
  Qwen3-ASR-1.7B, Apache-2.0. Bản chép lấy từ hai lượt giải mã
  độc lập, quyết định routing áp dụng ngưỡng 0,5 vào điểm đã lưu,
  theo Track B sau khi phát hiện BF16 drift ở lượt merge/unmerge.
  [Mega-ASR](https://huggingface.co/zhifeixie/Mega-ASR) ·
  [Qwen3-ASR](https://huggingface.co/Qwen/Qwen3-ASR-1.7B) ·
  [Track B](../experiments/B_mega_asr/RESULTS.md).
- **F.** Robust-HyPoradise và adapter RobustGER, Apache-2.0 theo
  model/dataset card. Backbone Llama 2 theo Llama 2 Community
  License. N-best Whisper và sai khác embedding SBERT đã được
  chuẩn bị trong bộ test gốc.
  [Robust-HyPoradise](https://huggingface.co/datasets/PeacefulData/Robust-HyPoradise) ·
  [RobustGER](https://huggingface.co/PeacefulData/RobustGER) ·
  [Llama 2](https://huggingface.co/NousResearch/Llama-2-7b-hf/blob/main/LICENSE.txt) ·
  [Spike](../spikes/RESULTS.md#5-robustger-4-trained-released-adapters-run-on-the-original-method-path).
