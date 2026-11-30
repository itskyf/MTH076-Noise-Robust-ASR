# Noise-Robust ASR · Demo MTH076 Nhóm 6

Demo Gradio dạng *interactive research explainer*: mỗi tab trả lời một câu hỏi, chỉ ra **vị trí can thiệp** của
phương pháp bằng sơ đồ (SVG), rồi cho nghe/nhìn/so sánh kết quả ngay cạnh sơ đồ. Không phải benchmark platform.
Năm tab hiển thị (A, B, C, D, F), 11 sample (cộng 3 sample Mega-ASR); Mega-ASR (tab E) ẩn khỏi luồng chính, bật bằng `--with-mega`.
Giao diện luôn ghi *Kết quả inference đã lưu · chạy ngoại tuyến*: đổi tình huống không chạy lại model. Mọi score, transcript và waveform
lấy từ cache; phần tính lại trên CPU chỉ là Mel và khoảng cách Mel (tab B), DER (tab C), spectrogram và timeline vẽ từ dữ liệu đã lưu. Không dùng GPU, không thuê Vast.ai.

| Tab | Câu hỏi dẫn dắt |
| --- | --- |
| A · Speech Enhancement & Conf-OA | Khử nhiễu rồi đưa lại một phần tín hiệu gốc có giúp ASR nhận dạng tốt hơn không? |
| B · CleanMel | Nếu ASR cần đặc trưng âm học, tại sao phải tái tạo waveform sau khi khử nhiễu? |
| C · PixIT | Làm thế nào tách và giữ đúng lời nói của từng người khi họ nói đồng thời? |
| D · SSA · NeMo Multitalker | Có thể nhận dạng riêng từng người mà không cần tách waveform không? |
| F · RobustGER | Có thể tận dụng những giả thuyết ASR chưa được chọn để sửa bản chép không? |

## Khởi chạy (pixi)

Gradio, matplotlib, librosa và scipy nằm trong `pyproject.toml` (gradio ghim 6.32.0 trong `pixi.lock`); không dùng môi trường trong `data/`.

```bash
pixi install
pixi run demo-prepare --data ../MTH076-Noise-Robust-ASR/data   # một lần; --bundle <thư mục> để dùng bundle thử
pixi run demo                                                    # http://127.0.0.1:7860
pixi run demo --port 7870 --with-mega                            # đổi cổng / hiện tab Mega-ASR (phụ lục)
```

`demo-prepare` đọc `silver/`, `gold/` và `bronze/robust_hyporadise/test_lf_Babble_0dB.pt` (tab F; cần `torch` CPU), kết xuất hình
bằng CPU, chuẩn bị WAV PCM 16-bit mono 16 kHz và ghi `data/demo/` (khoảng 15 MB, 14 sample, 66 tệp, đã kiểm). Mặc định `--data` là
`data/` của worktree; từ worktree bên cạnh checkout có cache, truyền `--data ../MTH076-Noise-Robust-ASR/data`.
Terminal báo sample nào thiếu; tab tiếp tục với các sample còn lại, và UI báo thiếu ngay tại component.

**Máy bảo vệ (offline).** App chỉ cần `demo/` và bundle; audio được phát bằng thẻ `<audio>` từ chính app, không cần Internet:

```bash
python3.13 -m venv .venv
.venv/bin/python -m pip install -r demo/requirements.txt          # gradio==6.32.0
.venv/bin/python demo/app.py --bundle /duong/dan/den/data/demo
```

Xây lại bundle cần `demo/requirements-prepare.txt` (gồm `torch`) và cache.
Kiểm thử: `cd demo && pixi run python -m unittest test_words test_parts`.

## Kịch bản bảo vệ · 90 giây (Track A)

Tab A, tình huống “Cùng một câu tiếng Việt (VIVOS)”, loại nhiễu chọn ở hàng selector trên cùng.

1. **0–20 giây.** Nhiễu trắng 0 dB. Đọc sơ đồ: SE là nhánh trên, nhánh dưới là ASR trực tiếp, OA hợp nhất hai nhánh
   `z = w·y + (1−w)·x̂` (y là toàn bộ waveform có nhiễu). Trong bảng, nghe *Không xử lý* và *Speech Enhancement*: cả hai 5/14 lỗi.
2. **20–45 giây.** Chỉ hai confidence đầu mút (c_raw 0,639, c_enh 0,786) và thanh hệ số ≈ 45% gốc + 55% tăng cường (w = 0,449).
   Nghe *Conf-OA*; Fixed OA 50/50 và Conf-OA đều 3/14 lỗi.
3. **45–75 giây.** Đổi sang *Nhiễu điểm RIRS · 0 dB* (cùng câu, cùng ASR): SE 5→3 lỗi, nhưng Conf-OA và Fixed OA tăng lên 7/14.
4. **75–90 giây.** Kết luận ở khung nhận xét: OA có thể giúp hoặc hại tùy loại nhiễu; hai ca chọn sau khi xem kết quả, không chứng minh Conf-OA hơn Fixed OA.
   Dải *Tổng hợp Track A* ngay dưới: SRB tiếng Anh, Whisper-large-v3, Fixed 0,5 WER 4,28% vs Conf-OA 4,24%, −0,04 pp, KTC 95% [−0,16; +0,07] chứa 0.

(Số liệu trên dùng để tự kiểm tra; UI lấy mọi số từ manifest, nhận xét được dựng từ số lỗi của chính sample đang chọn.)

## Mỗi tab

| Tab | Điều cần quan sát | Vùng mở rộng |
| --- | --- | --- |
| A | Sơ đồ phân nhánh (nét liền = waveform, nét đứt = confidence) với c_raw, c_enh, w thật của sample; thanh hệ số trộn; bảng tham chiếu / raw / SE / Fixed 50/50 / Conf-OA (audio + bản chép tô lỗi + số lỗi, WER, thanh cùng thang). VIVOS có hai loại nhiễu trên cùng câu; hai ca FLEURS (PhoASR, khác backend, không so trực tiếp với VIVOS). | Đối chứng Fixed OA (FLEURS có 25/75 và 50/50, mỗi mức giải mã riêng), Quan sát phổ (panel Fixed luôn 50/50), Chi tiết bản chép, cấu hình |
| B | Đầu vào chung + log-Mel sạch (oracle); sơ đồ ba đường; ba cột raw / direct Mel / Vocos, mỗi cột có log-Mel thật (cùng thang màu), khoảng cách Mel, audio (direct Mel không có), bản chép tô lỗi, WER. Ca reverb: Mel chỉ gần sạch hơn raw 4% và direct Mel làm số lỗi tăng 3→7. | Kết quả tổng hợp Track D |
| C | Hỗn hợp + tham chiếu theo nguồn (oracle); sơ đồ pipeline; hai cột V0 / V9: cpWER nổi bật, DER nhỏ, chuỗi slot → cụm → luồng, timeline cùng trục thời gian, audio và bản chép từng luồng (luồng im lặng/dummy ghi rõ). `mix_0000481`: V0 gom 2 nguồn vào 1 cụm; `mix_0000199`: V9 over-clustering 5 cụm. | “Vì sao V9 thay đổi kết quả?”: lọc embedding, cosine mixture vs tín hiệu tách, bảng V0/V8/V3/V9, slot → cụm V0 + SI-SDR |
| D | Cùng hai mixture như PixIT; sơ đồ PixIT vs SSA (mixture đi thẳng vào Parakeet); timeline chung activity (RTTM) + segment ASR (SegLST) theo speaker, danh sách segment đánh số. `speaker_2` ở `mix_0000481` chỉ có hoạt động; segment vượt mốc cuối audio được giữ nguyên và ghi chú. | Định dạng đầu ra và lưu ý |
| F | Ground truth một lần; N-best 5 vị trí thật (thứ tự gốc, ghi “trùng rank N”, tô từ khác top-1) → RobustGER → so sánh top-1 / bản chép mới theo số lỗi. Ca tốt 1→0 lỗi (bản chép mới ngoài N-best); ca xấu 2→3 lỗi. Text-stage demo, không có audio đúng ID. | Chi tiết embedding và score (`am_score` raw, `emb_diff` 20×384, cặp ‖Δ‖) |
| E (ẩn) | `--with-mega`: `p(degraded)` là điểm classifier, không phải SNR/WER; Routed là replay policy. Giữ nguyên, không redesign. | |

## Phân loại nguồn của những gì hiển thị

| Loại | Gồm |
| --- | --- |
| Cached inference | transcript, confidence, số lỗi, waveform đầu ra, spectrogram, timeline (A–D, F), N-best và `am_score` phát hành |
| Tính lại trên CPU (không phải inference mới) | Mel của raw/Vocos (tab B, quy ước CleanMel, khớp `mel_metrics_main.jsonl` trong 0,05), DER = (fa+miss+conf)/total (tab C), spectrogram từ waveform đã lưu |
| Oracle / reference | tham chiếu, waveform sạch, nguồn LibriSpeech, log-Mel sạch, SI-SDR so với oracle |
| Replay policy | tab E (Mega-ASR) |
| Schematic (minh họa cơ chế, đã ghi trên hình) | mọi sơ đồ; chuỗi slot → cụm → luồng của tab C chỉ dùng số đếm thật, không phải trace từng slot |

## Kiểm chứng

`prepare.py` kiểm bằng assert: hash waveform VIVOS (sạch giống nhau giữa hai điều kiện), hash bản phát FLEURS/PixIT, Conf-OA
`w = c_raw/(c_raw+c_enh)` áp lên waveform có nhiễu, Fixed OA VIVOS w = 0,5, tra output theo khóa `method`, diagnostics và số cụm PixIT khớp biến thể,
CleanMel: shape và khoảng cách Mel khớp `mel_metrics_main.jsonl`, RobustGER: N-best/ground truth khớp lượt chạy và hàng `emb_diff` bằng 0 đúng ở cặp trùng văn bản,
SSA và PixIT cùng waveform/manifest/thời lượng. Tab B chỉ tô lỗi khi số lỗi tính lại bằng số lỗi đã lưu.
`test_parts.py` kiểm nhận xét động (SE giúp/không, OA hại, over-clustering, RobustGER làm xấu), escaping HTML, thanh hệ số và timeline vượt mốc audio.

Giới hạn đã biết: FLEURS chỉ có hash bản phát PCM (pilot cũ không lưu hash waveform lúc giải mã); PixIT không lưu assignment từng slot của V9 và
số embedding qua bộ lọc của V9 nên chỉ có số cụm; V8/V3 chưa có cpWER; SSA không có cpWER (không đưa vào UI); `am_score` không có định nghĩa
trong dataset card; ý nghĩa hai khối `emb_diff` chưa xác minh; VIVOS chỉ có Fixed OA 50/50; tab F không có audio đúng ID và N-best không được tạo lại bằng Whisper.
Các ca chọn sau khi xem kết quả. Chưa thử trên máy bảo vệ thật hay ngắt mạng thật; đã duyệt UI bằng Chromium (Playwright) ở 1366×768.

## Nguồn dữ liệu, model và giấy phép

Bundle dành cho trình diễn đồ án. Những ca được chọn sau khi xem kết quả.
Waveform VIVOS và FLEURS đã được pha nhiễu, tăng cường hoặc trộn. Các
đoạn SparseLibriMix đã căn thời gian, chỉnh mức, trộn và tách; các đoạn
tham chiếu dùng đối chiếu. Phiên bản phát là PCM 16-bit. Điểm và transcript
lấy từ đầu vào giải mã gốc. Đã đối chiếu hash waveform VIVOS và hash bản phát FLEURS, PixIT.
Các ghi chú thí nghiệm dưới đây mô tả provenance và cấu hình chi tiết.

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
