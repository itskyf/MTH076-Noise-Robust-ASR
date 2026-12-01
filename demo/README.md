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

Chỉ chạy `pixi run demo-prepare` khi cần đóng gói lại từ cache thực nghiệm.
Hai phần dữ liệu bổ sung (2026-12-01, chạy lại trên GPU local) cần có trước khi đóng gói nếu muốn tab C có trace slot → cụm và tab D có xác suất Sortformer:
`HF_HUB_OFFLINE=1 data/envs/pya/bin/python experiments/C_pixit/vi_transfer/trace_demo.py` (ghi `trace.json`, assert số cụm và timeline khớp `case.json`) và
`experiments/C_pixit/nemo_dump_probs.py` với đúng tham số của `run_nemo.sh` trên manifest hai phiên, `probs_out=data/gold/C/nemo/sortformer_probs_demo.json`
(lần chạy lại cho RTTM và SegLST giống hệt bản đã lưu). Thiếu hai tệp này thì demo vẫn chạy, chỉ không vẽ phần đó. Lệnh đọc
Ca nhiễu máy điều hòa của tab B cần `data/gold/D/L_map_rerun/`: CleanMel offline L-map + Vocos chạy lại 2026-12-01 trên Vast RTX 3090 bằng `vm_setup_D.sh` (bỏ phần ASR), `cm_patch_D.py` và `cm_infer_D.sh L_map offline L map` cho 20 câu env 0 dB nhiễu máy móc cùng bản sạch. Track D chỉ giữ Mel/Vocos của 28/84 câu env 0 dB; ở 3 câu trùng, lần chạy lại khớp từng bit, và khoảng cách Mel của cả 20 câu khớp `mel_metrics_main.jsonl`.
`data/silver/`, `data/gold/`, `data/bronze/robust_hyporadise/test_lf_Babble_0dB.pt` (tab F, cần Torch CPU) và `data/bronze/librispeech/test-clean.tar.gz` (âm thanh sạch của tab F; nếu thiếu thì tab F chỉ có văn bản).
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
| B | Đầu vào chung + log-Mel sạch (oracle); sơ đồ ba đường; ba cột raw / direct Mel / Vocos, mỗi cột có log-Mel thật (cùng thang màu), khoảng cách Mel, audio (direct Mel không có), bản chép tô lỗi, WER. Ca nhiễu là `env_snr0__5683-32865-0004` (MS-SNSD `AirConditioner_9`, 0 dB): thay ca cũ dùng `Neighbor_4` vì nhiễu đó có tiếng người nói, lệch khỏi bài toán khử nhiễu. Quy tắc chọn (2026-12-01): trong các câu test env 0 dB có nhiễu máy móc không chứa lời nói (AirConditioner, VacuumCleaner, CopyMachine; 20 câu, WER gộp ESPnet raw/direct/Vocos = 46,2/28,9/29,2%), lấy câu ≥ 15 từ có WER ba đường gần WER gộp nhất: 8 → 4 → 4 lỗi trên 16 từ. Ca reverb: khoảng cách L1 Mel giảm 4% nhưng direct Mel làm số lỗi tăng từ 3 lên 7. | Kết quả tổng hợp trên toàn tập |
| C | Hỗn hợp + tham chiếu theo nguồn (oracle); sơ đồ pipeline có hai khâu bị đổi (① nguồn embedding, ② lọc embedding); bảng so sánh «cấu hình mặc định» / «điều chỉnh gom cụm» tại đúng hai khâu đó cùng số đếm thật của ca (embedding qua lọc, cụm, luồng, dummy); câu attribution; hai cột cpWER, DER nhỏ, timeline cùng trục, audio và bản chép từng luồng. `mix_0000481`: cấu hình mặc định không giữ embedding nào (0/2), 2 nguồn rơi vào 1 cụm kèm 1 luồng dummy; `mix_0000199`: cấu hình điều chỉnh chia thành 5 cụm (over-clustering). | «Đối chứng từng thay đổi» (bốn cấu hình V0/V8/V3/V9 chỉ có số cụm, cosine hỗn hợp vs tín hiệu tách) và «Chi tiết từng chunk và slot» (slot → cụm của cả hai cấu hình, SI-SDR oracle) |
| D | Cùng hai mixture như PixIT; sơ đồ PixIT vs SSA (mixture đi thẳng vào Parakeet, activity cắt ngưỡng 0,5 theo frame); hai thẻ «Sortformer học gì» và «Parakeet học gì, nhận điều kiện nào»; timeline chung: xác suất Sortformer từng frame 80 ms (dải đậm nhạt) + đoạn hoạt động sau hậu xử lý (khung viền) + segment ASR theo speaker, danh sách segment đánh số. `speaker_2` ở `mix_0000481` chỉ vượt 0,5 ở 1 frame (cao nhất 0,51) và không có bản chép; segment vượt mốc cuối audio được giữ nguyên và ghi chú. | Mô hình và điều kiện |
| F | Ground truth + bản LibriSpeech sạch để nghe (không phải audio đã sinh N-best); luồng «có sẵn trong bộ phát hành» → «nhóm chạy»; N-best 5 vị trí thật (thứ tự trong bộ phát hành, ghi “trùng rank N”, top-1 tô lỗi so với ground truth, rank 2–5 tô từ khác top-1) → bản chép RobustGER có số lỗi. Ca tốt giảm từ 1 xuống 0 lỗi (bản chép mới nằm ngoài N-best); ca xấu tăng từ 2 lên 3 lỗi. Chỉ minh họa ở mức văn bản. | Chi tiết embedding và score (`am_score` raw; `emb_diff` 20×384 với hai khối mức từ / mức câu theo script phát hành; cặp ‖Δ‖) |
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
- Hai biến thể chỉ đổi một yếu tố chưa có cpWER; SSA không có cpWER (không đưa vào UI).
- `am_score` không có định nghĩa trong dataset card, và ý nghĩa hai khối `emb_diff` chưa xác minh.
- VIVOS chỉ có Fixed OA 50/50.
- Tab F không có audio có nhiễu đúng ID: README của Robust-E2E-ASR chỉ có một liên kết Google Drive, gắn nhãn «custom noise datasets» (không rõ có chứa audio test có nhiễu), và liên kết đó không tải được (HTTP 404 ngày 2026-12-01); README cũng không nêu giấy phép. Player chỉ phát LibriSpeech test-clean sạch của cùng utterance, đọc từ `data/bronze/librispeech/test-clean.tar.gz` và chỉ nhận khi transcript khớp ground truth. N-best không được tạo lại bằng Whisper.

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
- **C.** PixIT: [Kalda và cộng sự, Odyssey 2024](https://arxiv.org/abs/2403.02288). Lấy embedding từ tín hiệu đã tách: [Kalda và cộng sự, Interspeech 2024 (DISPLACE)](https://www.isca-archive.org/interspeech_2024/kalda24_interspeech.html), §2.1.2. Hai thay đổi của «cấu hình điều chỉnh» do nhóm cài đặt trên checkpoint có sẵn; nhóm không nhận là ý tưởng mới. LibriSpeech CC BY 4.0, trộn theo SparseLibriMix (mã MIT).
  Các checkpoint pyannote `speech-separation-ami-1.0` và
  `separation-ami-1.0` mang MIT, ECAPA mang Apache-2.0, Whisper
  upstream mang MIT.
  [SparseLibriMix](https://github.com/popcornell/SparseLibriMix/tree/7ad4fe6c32380f24e1be17271af6307df4e7132e) ·
  [Pipeline](https://huggingface.co/pyannote/speech-separation-ami-1.0) ·
  [Checkpoint tách](https://huggingface.co/pyannote/separation-ami-1.0) ·
  [ECAPA](https://huggingface.co/speechbrain/spkrec-ecapa-voxceleb) ·
  [Demo PixIT](../experiments/C_pixit/vi_transfer/DEMO_INDEX.md).
- **D.** Cùng SparseLibriMix với PixIT. SSA (*self-speaker adaptation*, [Wang và cộng sự, Interspeech 2025](https://arxiv.org/abs/2506.22646); mô hình trong paper 238M, checkpoint 0,6B của NVIDIA huấn luyện khác)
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
  chuẩn bị trong bộ test gốc (Whisper large-v2, beam 50; [Hu và cộng sự, ICLR 2024](https://arxiv.org/abs/2401.10446), Phụ lục A.1; [script sinh dữ liệu](https://huggingface.co/datasets/PeacefulData/Robust-HyPoradise/blob/main/generate_robust_hp.py)). Âm thanh sạch lấy từ LibriSpeech test-clean (CC BY 4.0).
  [Robust-HyPoradise](https://huggingface.co/datasets/PeacefulData/Robust-HyPoradise) ·
  [RobustGER](https://huggingface.co/PeacefulData/RobustGER) ·
  [Llama 2](https://huggingface.co/NousResearch/Llama-2-7b-hf/blob/main/LICENSE.txt) ·
  [Spike](../spikes/RESULTS.md#5-robustger-4-trained-released-adapters-run-on-the-original-method-path).
