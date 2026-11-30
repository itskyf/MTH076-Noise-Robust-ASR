#import "@preview/calmly-touying:0.2.0": *
#import "@preview/touying:0.6.1": config-common, config-page
#import "../metadata.typ": report-title, members, submission-date
#import "charts.typ": *

#show: minimal-style-theme.with(
  aspect-ratio: "16-9",
  variant: "light",
  colortheme: "warm-amber",
  block-fill: false,
  config-common(
    handout: sys.inputs.at("handout", default: "false") == "true",
    zero-margin-header: false,
    zero-margin-footer: false,
  ),
  config-info(
    title: report-title,
    subtitle: [Đồ án cuối kỳ · MTH076 · Nhóm 6],
    author: grid(
      columns: (auto, auto),
      column-gutter: 36pt,
      row-gutter: 8pt,
      align: left,
      ..members,
    ),
    institution: [Lớp KHMT_K35],
    date: submission-date,
  ),
)

#set document(author: "Nhóm 6, KHMT_K35")
#set text(font: "Noto Sans", lang: "vi")
#show raw: set text(font: "Noto Sans Mono")

#title-slide(
  layout: "centered",
  use-golden-ratio: false,
  config: config-page(
    margin: (x: 40pt, top: 68pt, bottom: 32pt),
    header: grid(
      columns: (auto, 1fr),
      align: horizon,
      image("assets/fit-hcmus-logo.png", height: 28pt),
      align(right)[
        #text(size: 13pt, weight: "semibold", fill: rgb("#101D7A"))[
          Đồ án môn học xử lý tiếng nói - KHMT_K35
        ]
      ],
    ),
  ),
)

#let fig-text(l, r) = grid(columns: (1.7fr, 1fr), column-gutter: 14pt, l, r)
#let split(l, r, ratio: (1fr, 1fr)) = grid(columns: ratio, column-gutter: 16pt, l, r)
#let box-note(body, fill: rgb("#f6ecd9")) = block(fill: fill, inset: 9pt, radius: 3pt, width: 100%, body)

== Từ câu hỏi đến kết quả

*Vì sao tăng cường tiếng nói có thể làm ASR sai nhiều hơn, và ta kiểm soát điều đó bằng cách nào?*

+ Tổng quan trong nước và quốc tế
+ Phương pháp và thiết kế
+ Kết quả và ablation
+ Demo
+ Đề xuất và kết luận

== 1 · Sáu nhóm can thiệp vào ASR

#align(center)[
  #image("../report/figures/asr-interventions.svg", width: 100%, height: 230pt, fit: "contain")
]
#text(size: 14pt)[Nhiễu, vang, nói chồng và lệch miền là các dạng suy giảm. Sáu nhóm trong hình mô tả cách xử lý; nhóm nhiều người nói còn xét yêu cầu đầu ra.]
#fig-caption[Sơ đồ khái niệm do nhóm tổng hợp; đường đứt biểu diễn can thiệp hoặc thông tin bổ trợ.]

== 1 · Tách luồng và nhận dạng theo người

#align(center)[
  #image("../report/figures/multi-talker.svg", width: 100%, height: 190pt, fit: "contain")
]
#text(size: 14pt)[PixIT: cpWER 38,3% → 31,7% trên AMI-SDM với cùng Whisper large-v2. PixIT cần ghép luồng qua các cửa sổ. SSA dùng hoạt động người đích để điều kiện hóa ASR với tham số đã học.]
#fig-caption[PixIT (2024), Bảng 2; SSA (2025). Số liệu do tác giả công bố.]

== 1 · Bằng chứng trên tiếng Việt

#two-col(
  [
    *Mô hình hóa nhiễu trong huấn luyện*

    #text(size: 29pt, weight: "semibold")[38,02% → 23,10%]

    WER VIVOS-noise ở 5 dB: hệ TDNN–LSTM học sạch so với hệ thêm dữ liệu và nhãn nhiễu.

    #fig-caption[Nguyễn và cộng sự (2025), Bảng 1]
  ],
  [
    *ViSQA* thay đổi điều kiện âm học để đo lỗi chép và lỗi hỏi đáp.

    *PhoASR* đối chiếu mô hình trên tập tiếng Việt tinh lọc. Bài báo đo WER chung, không có đối chứng theo SNR hoặc vang.
  ],
)

== 2 · Tăng cường có thể làm tăng WER

#align(center)[
  #image("assets/se-effect.png", width: 81%, height: 235pt, fit: "contain")
]
#text(size: 14pt)[Whisper-large-v3 sau tăng cường: WER tăng 7,32 pp với nhiễu trắng 0 dB và giảm 1,84 pp với WHAM! 0 dB. wav2vec2 giảm ở cả sáu điều kiện nhiễu.]
#text(size: 12pt)[Speech Robust Bench (SRB) · MossFormerGAN · test 108 câu, 27 người nói giữ riêng · mỗi câu ở 7 điều kiện gồm sạch. KTC 95% bootstrap ghép cặp theo người nói cho các chênh lệch.]

== 2 · Trộn lại một phần tín hiệu gốc

#align(center)[
  #image("../report/figures/oa-pipeline-report.svg", width: 100%, height: 255pt, fit: "contain")
]
#text(size: 14pt)[$z = w y + (1 - w) hat(x)$, với $hat(x) = "SE"(y)$. $w = 1$ giữ tín hiệu gốc, $w = 0$ dùng tín hiệu sau tăng cường. OA cố định chọn $w$ trên dev; Conf-OA đặt $w = S' = c(y) / (c(y) + c(hat(x)) + epsilon)$, $epsilon = 10^(-8)$.]

== 2 · Artifact gây hại rõ hơn ở mức năng lượng cao

#split(
  [
    #text(size: 15pt)[
      *Phân rã (OPD).* Đầu ra tăng cường $hat(x) = t + N + A$:
      - $t = s_"target"$: chiếu đầu ra lên không gian tiếng nói sạch
      - $N = e_"noise"$: nhiễu dư
      - $A = e_"artif"$: artifact (sai lệch do xử lý)

      *DSA.* Giữ $t$, thêm lại $N$ hoặc $A$ (có thể co giãn cho khớp năng lượng), rồi giải mã lại.
    ]
  ],
  [
    #align(center)[#dsa-chart()]
    #text(size: 12pt)[Cột là WER (%). Hiệu giữa $t+A$ và $t+N$ ở cùng năng lượng ghi bằng pp, kèm KTC 95%. \ Whisper-large-v3 · SRB 0 dB · 428 lượt không bão hòa, 40 người nói (dev + test)]
  ],
  ratio: (1fr, 1.55fr),
)

#text(size: 12pt)[DSA cần tham chiếu sạch và nhiễu. Ở mức thấp, phép so sánh chưa phát hiện khác biệt.]

== 3 · Lợi ích của Conf-OA tùy đối chứng

#text(size: 14pt)[
#table(
  columns: (2.3fr, 0.8fr, 1fr, 1.25fr, 0.85fr, 1.9fr),
  align: (left, right, right, right, right, right),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Backend và lưới*], [*Nhiễu*], [*Chỉ tăng cường*], [*OA cố định ($w$)*], [*Conf-OA*], [*Conf-OA − OA cố định (pp)*]),
  [Whisper-large-v3], [5,10], [5,79], [4,28 (0,50)], [4,24], [−0,04 [−0,16; +0,07]],
  [Whisper-small], [9,64], [9,42], [7,18 (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
  [wav2vec2, lưới thô (đặt trước)], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
  [wav2vec2, lưới mịn (hậu nghiệm)], [26,49], [9,04], [7,93 (0,10)], [8,51], [+0,58 [+0,29; +0,85]],
)
]

#text(size: 14pt)[
  - SRB test, WER (%) gộp 7 điều kiện, gồm sạch. Cột cuối là hiệu ghép cặp và KTC 95%.
  - Với hai Whisper, KTC chứa 0; chưa xác lập tương đương. Với wav2vec2, dấu đổi theo lưới của đối chứng: lưới mịn được thêm sau khi xem kết quả của lưới thô; $w$ vẫn chọn trên dev.
  - FRCRN (bộ tăng cường thứ hai, lưới mịn xác định trước, ba điều kiện 0 dB): +0,41 pp [−0,20; +1,01] với wav2vec2.
]

== 3 · Đổi trọng số theo câu có thêm lợi ích?

#text(size: 14pt)[
#table(
  columns: (2.6fr, 1fr, 1.5fr, 1fr),
  align: (left, right, right, right),
  inset: 5pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Dữ liệu, bộ nhận dạng*], [*OA cố định*], [*Hằng số dev ($w$)*], [*Conf-OA*]),
  [SRB 0 dB, Whisper-large-v3], [6,88], [6,86 (0,4995)], [6,75],
  [SRB 0 dB, wav2vec2], [14,17], [17,69 (0,2641)], [15,28],
  [VIVOS test, Whisper-large-v3], [14,27], [13,85 (0,4875)], [13,80],
)
]
#text(size: 11pt)[WER % (SRB, chạy lại) và tỷ lệ lỗi token % (VIVOS). Chẩn đoán hậu nghiệm.]

#align(center)[
  #forest(
    (
      ([Whisper, SRB], -0.11, -0.37, 0.13, c-const, [−0,11 [−0,37; +0,13]]),
      ([wav2vec2, SRB], -2.41, -3.42, -1.42, c-const, [−2,41 [−3,42; −1,42]]),
      ([Whisper, VIVOS], -0.05, -0.43, 0.30, c-const, [−0,05 [−0,43; +0,30]]),
    ),
    -4, 1, (-4, -3, -2, -1, 0, 1),
    lw: 130pt, pw: 270pt, nw: 140pt, rh: 24pt,
  )
]
#text(size: 11pt)[Conf-OA − hằng số dev (điểm, KTC 95%); âm: Conf-OA thấp hơn hằng số.]

#text(size: 13pt)[
  - Whisper: KTC chứa 0. wav2vec2: Conf-OA giảm WER so với hằng số dev và cao hơn OA cố định từ lưới mịn (+1,11 pp [0,49; 1,76]).
  - Hằng số dev là trung bình các hệ số Conf-OA. Đối chứng này chưa tách được tác động của điều kiện nhiễu khỏi khác biệt giữa các câu.
]

== 3 · Xếp hạng đầu mút và chọn mức trộn

#fig-text(
  [#image("assets/confidence.png", width: 100%, height: 245pt, fit: "contain")],
  [
    #text(size: 14pt)[
      *Test chính thức, sáu điều kiện nhiễu*       AUROC trên lượt khác lỗi: 0,75 (Whisper-large-v3) và 0,87 (wav2vec2).

      *Hình từ replay 0 dB*       Với Whisper-large-v3, hai điểm gần nhau nên $S'$ quanh 0,5. Hai đầu mút hòa ở 157/324 lượt (48,5%).
    ]
  ],
)

#text(size: 14pt)[Cùng replay: oracle chọn đầu mút 5,62%, WER-OA 5,74%, tối thiểu trên lưới đã giải mã 4,07% WER. Cả ba dùng bản chép tham chiếu.]

== 3 · Chuyển điều kiện sang VIVOS

#fig-text(
  [
    #image("../report/figures/vivos-transfer.png", width: 100%)
  ],
  [
    #text(size: 14pt)[
      84 câu test × 2 nhiễu 0 dB · 168 lượt, 1.920 token tách theo khoảng trắng · $w = "0,50"$ từ dev tiếng Anh.
      - HF BF16 (%): gốc 16,30 · tăng cường 18,07
      - OA cố định *14,27* · Conf-OA *13,80* (−0,47 [−0,88; −0,05])
      - Conf − cố định: Native −0,05 pp [−0,34; +0,20]. CER (HF) −0,02 pp [−0,23; +0,27].
      - Hằng số dev VIVOS 0,4875 (hậu nghiệm): 13,85%. Conf − hằng số −0,05 pp [−0,43; +0,30].
      - RIRS là nhiễu điểm cộng trực tiếp.
    ]
  ],
)

== 4 · Demo

#align(center + horizon)[
  #text(size: 25pt, weight: "semibold")[Gradio · Tab A]

  Cùng một câu VIVOS ở hai điều kiện nhiễu 0 dB

  Kết quả suy luận đã lưu · Phát ngoại tuyến
]

== 5 · Chọn theo lỗi ước lượng của bản trộn

#text(size: 16pt)[
+ Chọn $w_0$ trên dev. Tập $G$ gồm $w_0$ và hai mức $w_0 plus.minus "0,25"$, giới hạn trong $[0, 1]$ rồi bỏ trùng.
+ Giải mã mỗi $z_w = w y + (1 - w) hat(x)$ bằng cùng ASR đóng băng. Dùng bản chép và thống kê giải mã để dự đoán WER $hat(e)_w$.
+ Chọn $w^* = arg min_(w in G) hat(e)_w$. Chỉ rời $w_0$ nếu $hat(e)_0 - hat(e)^* > tau$ (điểm phần trăm WER). Ưu tiên baseline khi hòa.
]

#box-note[
  #text(size: 14pt)[Cần bản chép tham chiếu để huấn luyện bộ ước lượng và hiệu chỉnh ngưỡng. Khi suy luận, dùng lại bản chép của ứng viên đã giải mã. Đề xuất chưa được kiểm chứng.]
]

#text(size: 13pt)[Cui và Huang dự đoán hệ số từ đặc trưng âm học. e-WER ước lượng WER, NoRefER học điểm chất lượng. Thiết kế của nhóm chấm các ứng viên đã giải mã và dùng ngưỡng để giữ baseline.]

== 5 · Kết luận

- *Tăng cường có thể làm mất dấu hiệu nhận dạng.* Ở cùng mức năng lượng cao, DSA cho thấy artifact gây hại hơn nhiễu dư trong thiết lập SRB đã thử.
- *OA cố định hiệu chỉnh trên dev là mốc so sánh.* Conf-OA chưa cho thấy lợi ích tăng thêm nhất quán; kết quả wav2vec2 phụ thuộc lưới của đối chứng.
- *Cần đánh giá trên người nói giữ riêng.* So sánh fixed, Conf-OA, bộ chọn có hoặc không có ngưỡng và oracle trên cùng tập ứng viên. Đo WER gộp, regret và chi phí.

#fig-caption[Một bộ tăng cường chính; 27 người nói test SRB; VIVOS là kiểm tra chuyển điều kiện. Kết quả nhạy với cấu hình giải mã.]

// ---------------------------------------------------------------- Phụ lục (dự phòng cho câu hỏi)


== Phụ lục: các bằng chứng dự phòng

#text(size: 16pt)[
  - A1. Chỉ số đánh giá theo đầu ra
  - A2. WER ở ba điều kiện 0 dB (kết quả chính thức)
  - A3. DSA theo loại nhiễu
  - A4. Oracle và dư địa của việc chọn trọng số
  - A5. Hiệu Conf-OA − OA cố định theo từng điều kiện
  - A6. OA theo khung
  - A7. CHiME-6 (mô tả, hai phiên)
  - A8. Chi phí suy luận
  - A9. Ba hướng bổ trợ (B, C, D)
  - A10. Nguồn chính
  - A11. Bản chép VIVOS đã lưu
  - A12. Đánh đổi giữa nhiễu dư và artifact
  - A13. Ví dụ điều kiện âm học
]

== A1. Chỉ số đánh giá phải phù hợp với đầu ra

#table(
  columns: (1.55fr, 1fr, 2.2fr),
  inset: 8pt,
  stroke: 0.45pt + rgb("#dfcfb7"),
  table.header([*Đầu ra*], [*Chỉ số*], [*Điều được chấm*]),
  [Bản chép], [WER / CER], [Lỗi từ hoặc ký tự],
  [Bản chép theo người], [cpWER / tcpWER], [Lỗi từ sau ghép luồng; tcpWER có ràng buộc thời gian],
  [Ai nói lúc nào], [DER], [Thời lượng bỏ sót, báo nhầm hoặc nhầm người],
  [Sóng âm tách], [SI-SDR], [Tỷ số tín hiệu trên méo, bất biến theo hệ số khuếch đại],
)

#fig-caption[MeetEval (von Neumann và cộng sự, 2023); Le Roux và cộng sự (2019).]

== A2. WER ở ba điều kiện 0 dB cho bốn phương án

#align(center)[
  #image("assets/fusion-0db.png", width: 85%, height: 300pt, fit: "contain")
]
#text(size: 13pt)[Test, 108 câu, khoảng tin cậy 95% theo người nói; số ghi trên nhóm nhiễu trắng là WER của Whisper-large-v3. Kết quả chính thức.]

== A3. DSA theo loại nhiễu

#align(center)[
  #image("../report/figures/dsa-exact.png", width: 92%, height: 280pt, fit: "contain")
]
#text(size: 13pt)[Chênh lệch WER (SRB) hoặc tỷ lệ lỗi token (VIVOS) so với đích riêng (pp), KTC 95% ghép cặp theo người nói. SRB: 428 mẫu 0 dB không bão hòa (40 người nói); VIVOS: 208 trường hợp (19 người nói). Chẩn đoán dùng tham chiếu.]

== A4. Oracle chỉ đo dư địa

#align(center)[
  #image("assets/headroom.png", width: 80%, height: 240pt, fit: "contain")
]
#text(size: 13pt)[SRB 0 dB, chạy lại. Chọn đầu mút ít lỗi hơn: cận cho việc chọn một đầu mút. Tối thiểu theo câu: chỉ trên các ứng viên đã giải mã. Cả hai dùng bản chép tham chiếu.]

== A5. Hiệu Conf-OA − OA cố định theo từng điều kiện

#align(center)[
  #image("../report/figures/fixed-vs-conf.png", width: 62%, height: 300pt, fit: "contain")
]
#text(size: 13pt)[Kết quả chính thức. Giá trị âm: Conf-OA thấp hơn. Với Whisper mọi khoảng chứa 0; với wav2vec2 ba khoảng không chứa 0 và đều có Conf-OA cao hơn.]

== A6. OA theo khung: chưa thấy biến thiên gây hại

#fig-text(
  [
    #image("../report/figures/frame-level.png", width: 100%)
  ],
  [
    #text(size: 14pt)[
      wav2vec2, SRB 0 dB, chạy lại (WER %): Conf-OA theo câu 15,27 · OA theo khung 16,95 · hằng số theo câu 17,74 · hằng số dev 20,63 ($w = "0,34652"$).

      OA theo khung − hằng số cùng trung bình: −0,78 điểm [−1,82; +0,23].
    ]
  ],
)

== A7. CHiME-6: mô tả trên hai phiên, không suy rộng

#align(center)[
  #image("../report/figures/chime6-transfer.png", width: 92%, height: 250pt, fit: "contain")
]
#text(size: 13pt)[75 lượt đã cắt đơn người nói, hai phiên (S01, S21); $w = "0,5"$ giữ từ tiếng Anh. Cả hai cách trộn thấp hơn tín hiệu gốc ở cả sáu ô phiên–phòng; thứ tự giữa hai cách đổi theo ô. Không ước lượng khoảng tin cậy.]

== A8. Chi phí suy luận toàn pipeline

#table(
  columns: (1.5fr, 1fr, 0.8fr, 1.2fr, 1fr),
  align: (left, right, right, right, right),
  inset: 8pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Phương án*], [*Lần nhận dạng*], [*RTF*], [*Trung vị mỗi câu*], [*Tương đối*]),
  [OA cố định], [1], [0,130], [0,50 s], [1,00×],
  [Conf-OA], [3], [0,310], [1,17 s], [2,39×],
)
#text(size: 13pt)[RTX PRO 5000 · 24 lượt dev VIVOS từ 12 câu (95,06 s âm thanh), sau khi nạp mô hình. Cả hai phương án dùng một lần tăng cường. Đây là thời gian suy luận phục vụ thí nghiệm.]

== A9. Ba hướng bổ trợ (mỗi hướng một giao thức riêng)

#table(
  columns: (1fr, 3.6fr),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  [*B · Mega-ASR*], [Bộ định tuyến phát hiện suy giảm tốt (AUROC so với âm sạch 0,91–1,00, tiếng Anh, SNR ≤ 10 dB) nhưng AUROC cho câu hỏi "adapter tốt hơn" chỉ 0,51 (Anh), 0,43 (Việt), 0,44 (Quan thoại).],
  [*C · PixIT*], [Tập xác nhận 48 hỗn hợp, cấu hình chốt trước khi chấm: cpWER ở chồng lấn 60% giảm từ 50,0% xuống 6,2%, ở 100% từ 54,8% xuống 13,7%. Hỗn hợp tổng hợp, checkpoint học trên AMI.],
  [*D · CleanMel*], [Backend ESPnet REVERB (lệch miền), nhiễu môi trường 0 dB: WER 72,2% (gốc), 35,2% (Mel trực tiếp), 36,2% (qua Vocos).],
)

== A10. Nguồn chính

#text(size: 14pt)[
  - Ochiai và cộng sự, IEEE/ACM TASLP 32 (2024), arXiv 2404.14860: OPD, DSA, OA cố định.
  - Iwamoto và cộng sự, Interspeech 2022, DOI 10.21437/Interspeech.2022-318.
  - Li và cộng sự, Interspeech 2026, arXiv 2602.20967v2 (Conf-OA).
  - Shao và cộng sự, CleanMel, arXiv 2502.20040v2.
  - Shah và cộng sự, Speech Robust Bench, ICLR 2025.
  - Cui và cộng sự (ICASSP 2025), Huang và cộng sự (Interspeech 2025), Sato và cộng sự (ICASSP 2022), Ali và Renals (ACL 2018), Yuksel và cộng sự (Interspeech 2023).
  - Danh mục đầy đủ, kèm xếp hạng ICORE 2026: báo cáo, Phụ lục A và Tài liệu tham khảo.
]

== A11. Bản chép VIVOS đã lưu

#text(size: 14pt)[`VIVOSDEV14_163` · Whisper-large-v3 · số lỗi trên 14 token tham chiếu · *kết quả suy luận đã lưu*, không chạy trực tiếp]

#text(size: 16pt)[
#table(
  columns: (1.4fr, 1fr, 1fr, 3fr),
  align: (left, right, right, left),
  inset: 7pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Phương án*], [*Nhiễu trắng 0 dB*], [*Nhiễu điểm RIRS 0 dB*], [*Phần cuối bản chép, nhiễu trắng (tham chiếu: «gần gũi làm sao»)*]),
  [Có nhiễu], [5], [5], [«mới dòng dữ vậy»],
  [Tăng cường], [5], [3], [«mới còn nghĩ là»],
  [OA cố định 0,5], [3], [7], [«mới gần gửi lại»],
  [Conf-OA], [3], [7], [«mới gần rủ lần này»],
)
]

#text(size: 15pt)[
  - Conf-OA ở nhiễu trắng: $S' = "0,449"$ là trọng số của waveform có nhiễu, và $S' = "0,465"$ với nhiễu điểm RIRS. OA cố định giữ $w = "0,50"$ từ dev tiếng Anh.
  - Hai điều kiện chọn sau khi xem kết quả để cho thấy cả hai chiều; không phải bằng chứng đại diện và không chứng minh Conf-OA hơn OA cố định.
]

== A12. Đánh đổi giữa nhiễu dư và artifact

#fig-text(
  [
    #image("assets/tradeoff-acoustic.png", width: 100%, height: 150pt, fit: "contain")
    #image("assets/tradeoff-wer.png", width: 100%, height: 165pt, fit: "contain")
  ],
  [
    #text(size: 14pt)[
      - Trong phép chiếu chứa $y$, biên độ artifact của $z$ bằng $(1-w)$ lần biên độ artifact của $hat(x)$.
      - Ở 0 dB: $w = 0$ cho artifact −13,5 dB, nhiễu dư −21,8 dB; $w = "0,5"$ cho −19,6 và −5,4 dB.
      - WER thấp nhất nằm trong $[0, 1]$ ở tập này. Đây là trực giác bổ trợ; bằng chứng có kiểm soát là DSA.
    ]
  ],
)

== A13. Ví dụ điều kiện âm học

#align(center)[
  #image("../assets/acoustic-conditions.png", width: 100%, height: 290pt, fit: "contain",
    alt: "Bốn phổ của cùng câu đọc khi sạch, pha tạp âm, thêm vang và thêm người nói.")
]

#text(size: 12pt)[LibriSpeech test-clean · RIRS_NOISES/RWCP · SNR 0 dB; SIR 0 dB trong vùng chồng · Cùng thang biên độ]
