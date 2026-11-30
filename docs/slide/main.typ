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
#let node(body, fill: rgb("#f6ecd9")) = box(fill: fill, inset: 6pt, radius: 3pt, stroke: 0.6pt + rgb("#dfcfb7"), body)

// ---------------------------------------------------------------- Khảo sát (~3 phút)

== Nhiễu, vang và nói chồng làm sai lệch bằng chứng ngữ âm

#align(center)[
  #image("../assets/acoustic-conditions.png", width: 100%, height: 290pt, fit: "contain",
    alt: "Bốn phổ của cùng câu đọc khi sạch, pha tạp âm, thêm vang và thêm người nói.")
]

#text(size: 12pt)[Minh họa từ LibriSpeech test-clean · RIRS_NOISES/RWCP · SNR 0 dB; SIR 0 dB trong vùng chồng · Cùng thang biên độ]

== Sáu nhóm can thiệp ở những vị trí khác nhau

#align(center)[
  #image("../report/figures/asr-interventions.svg", width: 100%, height: 200pt, fit: "contain")
]
#text(size: 14pt)[Các nhóm chồng lấn: nhiều người nói phân loại theo tác vụ và đầu ra, các nhóm còn lại theo cơ chế hoặc vị trí can thiệp. Nhóm được nghiên cứu sâu: phục hồi âm học cho một luồng (OA, Conf-OA).]
#fig-caption[Sơ đồ khái niệm do nhóm tổng hợp; đường đứt biểu diễn can thiệp hoặc thông tin bổ trợ.]

== 11 công trình trọng tâm theo cơ chế và bằng chứng

#table(
  columns: (1.35fr, 2.5fr),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Chủ đề*], [*Công trình*]),
  [Phục hồi một luồng], [Decoupled Monaural · CleanMel · Conf-OA],
  [Phục hồi và sinh âm], [ClearerVoice-Studio · UniSE · QuarkAudio],
  [Nhiều người nói], [PixIT · Decoupled Multi-Talker · SSA],
  [Hiệu chỉnh ngôn ngữ], [RobustGER],
  [Đánh giá hội thoại], [Who Spoke What When?],
)
#text(size: 12pt)[Chọn theo mức độ liên quan, cơ chế và giá trị bằng chứng; không xếp hạng phương pháp. Khảo sát còn có huấn luyện bền vững (HuBERT-VIC), thích nghi (DSUTA) và nghe nhìn (CAV2vec).]

== Lọc âm có thể làm tăng lỗi nhận dạng

#align(center)[
  #image("../report/figures/conf-oa-wer.svg", width: 78%, height: 190pt, fit: "contain")
]
#fig-caption[Li và cộng sự (2026), Bảng 1 · CHiME-4 test-real, kênh 5 · Whisper-large · WER-OA dùng bản chép tham chiếu (oracle).]

#text(size: 14pt)[Với Demucs (Bảng 2), Conf-OA đạt 6,60%, vẫn cao hơn âm thô 6,48%. *CleanMel:* đưa Mel phục hồi trực tiếp vào E-Branchformer giảm WER từ 13,1% xuống 7,7% trên cùng loại dữ liệu (Shao và cộng sự, 2025, Bảng VI). Hai kết quả thuộc hai giao thức riêng.]

== Nhiều người nói: tách luồng hoặc điều kiện hóa ASR

#align(center)[
  #image("../report/figures/multi-talker.svg", width: 100%, height: 190pt, fit: "contain")
]
#text(size: 14pt)[PixIT: cpWER 38,3% → 31,7% trên AMI-SDM với cùng Whisper large-v2. Ghép đúng người vẫn là một phần của bài toán.]
#fig-caption[PixIT (2024), Bảng 2; SSA (2025). Số liệu do tác giả công bố.]

== Tiếng Việt: thêm dữ liệu nhiễu giảm lỗi VIVOS-noise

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

== Ba vấn đề lặp lại trong các nhóm phương pháp

#text(size: 14pt)[Phục hồi tín hiệu và nhận dạng tối ưu hai mục tiêu khác nhau; hiệu quả phụ thuộc cặp frontend–backend; mỗi cách can thiệp dựa vào bằng chứng có sẵn tại thời điểm can thiệp.]

#text(size: 13pt)[
#table(
  columns: (1.7fr, 2.5fr, 2.2fr),
  inset: 4pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Công trình*], [*Cơ chế*], [*Giới hạn*]),
  [RobustGER (ICLR 2024)], [Sửa N-best có nhận biết nhiễu bằng LLM], [Phụ thuộc giả thuyết đầu vào; thêm mô hình],
  [DSUTA (EMNLP 2024)], [Thích nghi nhanh/chậm, đặt lại khi đổi miền], [Cập nhật khi suy luận; nguy cơ trôi],
  [SSA (Interspeech 2025)], [Điều kiện hóa encoder theo người nói đích], [Khác bài toán một người nói],
  [HuBERT-VIC (Interspeech 2025)], [Điều chuẩn VIC cho biểu diễn bền], [Cần huấn luyện],
  [CAV2vec (ICLR 2025)], [Mục tiêu từ tín hiệu sạch cho âm thanh hoặc hình ảnh bị hỏng], [Cần video khi suy luận],
)
]
#text(size: 11pt)[Xếp hạng nơi công bố (ICORE 2026) và nguồn: Phụ lục A của báo cáo.]

// ---------------------------------------------------------------- Phương pháp và thiết lập (~2 phút)

== Vì sao tăng cường không luôn giúp ASR?

#text(size: 22pt, weight: "semibold")[Confidence của ASR có phải căn cứ phù hợp để quyết định mức tăng cường?]

- Vấn đề đã được nghiên cứu: Ochiai và cộng sự (2024), CleanMel, Conf-OA (Li và cộng sự, 2026). Nhóm không coi đây là khoảng trống mới.
- Giả thuyết: bộ tăng cường bỏ được nhiễu nhưng thêm *artifact*. Phần DSA kiểm tra giả thuyết này bằng can thiệp trên waveform.
- Giải pháp đã có: *OA* trộn tín hiệu nhiễu $y$ và tín hiệu tăng cường $hat(x)$; *Conf-OA* chọn trọng số bằng confidence.
- Nhóm làm: cài đặt OA và Conf-OA, đối chứng với OA cố định hiệu chỉnh trên dev, phân tích nguyên nhân, đề xuất cải tiến.

== OA và Conf-OA: trộn lại một phần tín hiệu gốc

#align(center)[
  #image("../report/figures/oa-pipeline-report.svg", width: 100%, height: 300pt, fit: "contain")
]
#text(size: 13pt)[Tín hiệu trộn $w y + (1-w) hat(x)$. OA: $w$ cố định, chọn theo WER trên dev (Ochiai: lưới 0,0 đến 1,0, bước 0,1). Conf-OA: $S' = c(y) / (c(y) + c(hat(x)))$, 3 lần nhận dạng.]

== Tăng cường không đồng nhất có lợi

#align(center)[
  #image("assets/se-effect.png", width: 80%, height: 230pt, fit: "contain")
]
#text(size: 14pt)[
  Whisper-large-v3, nhiễu trắng 0 dB: tăng cường làm WER *tăng* 7,32 điểm [5,11; 9,77]; wav2vec2 giảm ở cả sáu điều kiện nhiễu.
]
#text(size: 12pt)[Speech Robust Bench, test 108 câu từ 27 người nói; "gộp 7 điều kiện" gồm điều kiện sạch và sáu điều kiện nhiễu (trắng, MS-SNSD, WHAM! ở 10 và 0 dB). MossFormerGAN_SE_16K; Whisper-large-v3, Whisper-small, wav2vec2. Khoảng tin cậy: bootstrap theo người nói.]

// ---------------------------------------------------------------- Kết quả chính (~3 phút 20 giây)

== DSA cùng năng lượng: artifact hại hơn nhiễu dư

#split(
  [
    #text(size: 15pt)[
      *Phân rã (OPD).* Đầu ra tăng cường $hat(x) = t + N + A$:
      - $t$: thành phần đích, diễn đạt được từ tiếng nói sạch
      - $N$: nhiễu dư, diễn đạt được từ tiếng nói và nhiễu gốc
      - $A$: artifact, phần còn lại (vuông góc)

      *DSA.* Giữ $t$, thêm lại $N$ hoặc $A$ (có thể co giãn cho khớp năng lượng), rồi giải mã lại.
    ]
  ],
  [
    #align(center)[#dsa-chart()]
    #text(size: 12pt)[WER (%) · Whisper-large-v3 · SRB 0 dB · 428 mẫu không bão hòa (dev + test) · KTC 95% theo người nói]
  ],
  ratio: (1fr, 1.55fr),
)

#text(size: 12pt)[Chẩn đoán dùng tham chiếu. Phụ thuộc bộ tăng cường, dữ liệu, định nghĩa phép chiếu và mức năng lượng; không xếp hạng artifact và nhiễu nói chung.]

== OA giảm artifact $(1-w)$ lần và đưa nhiễu gốc trở lại

#fig-text(
  [
    #image("assets/tradeoff-acoustic.png", width: 100%, height: 150pt, fit: "contain")
    #image("assets/tradeoff-wer.png", width: 100%, height: 165pt, fit: "contain")
  ],
  [
    #text(size: 14pt)[
      - Tín hiệu nhiễu có artifact bằng 0 nên artifact của bản trộn $= (1-w) times$ artifact của tín hiệu tăng cường.
      - Ở 0 dB: $w = 0$ cho artifact −13,5 dB, nhiễu dư −21,8 dB; $w = "0,5"$ cho −19,6 và −5,4 dB.
      - WER thấp nhất nằm trong $[0, 1]$ ở tập này. Đây là trực giác bổ trợ; bằng chứng có kiểm soát là DSA.
    ]
  ],
)

== Conf-OA chưa hơn OA cố định được hiệu chỉnh trên dev

#text(size: 14pt)[
#table(
  columns: (2.3fr, 0.8fr, 1fr, 1.25fr, 0.85fr, 1.9fr),
  align: (left, right, right, right, right, right),
  inset: 6pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*WER (%), test, gộp 7 điều kiện*], [*Nhiễu*], [*Chỉ tăng cường*], [*OA cố định ($w$)*], [*Conf-OA*], [*Conf-OA − OA cố định*]),
  [Whisper-large-v3], [5,10], [5,79], [4,28 (0,50)], [4,24], [−0,04 [−0,16; +0,07]],
  [Whisper-small], [9,64], [9,42], [7,18 (0,25)], [7,17], [−0,01 [−0,39; +0,33]],
  [wav2vec2, lưới thô (đặt trước)], [26,49], [9,04], [9,04 (0)], [8,51], [−0,53 [−1,05; −0,04]],
  [wav2vec2, lưới mịn (hậu nghiệm)], [26,49], [9,04], [7,93 (0,10)], [8,51], [+0,58 [+0,29; +0,85]],
)
]

#text(size: 14pt)[
  - OA cố định thấp hơn cả tín hiệu nhiễu và chỉ tăng cường ở cả ba bộ nhận dạng.
  - Với Whisper, khoảng tin cậy chứa 0. Với wav2vec2, dấu đổi theo lưới của đối chứng: lưới mịn được thêm sau khi xem kết quả của lưới thô; $w$ vẫn chọn trên dev.
  - FRCRN (bộ tăng cường thứ hai, lưới mịn xác định trước, 0 dB): +0,41 điểm [−0,20; +1,01].
]

== Một hằng số lấy từ dev cho kết quả gần Conf-OA ở Whisper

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
  - Whisper: lợi ích tăng thêm của Conf-OA so với một hằng số tương tự không phân biệt được. wav2vec2: thích nghi thêm giá trị so với hằng số dev, nhưng vẫn cao hơn OA cố định chọn trên lưới mịn (+1,11 [0,49; 1,76]).
  - Hằng số toàn cục không tách thông tin theo điều kiện nhiễu khỏi thông tin giữa các câu trong cùng điều kiện.
]

// ---------------------------------------------------------------- Phân tích và đề xuất (~2 phút)

== Confidence: xếp hạng được, chưa đủ để chọn mức trộn

#fig-text(
  [
    #image("assets/confidence.png", width: 100%, height: 290pt, fit: "contain")
  ],
  [
    #text(size: 14pt)[
      - AUROC trên lượt khác lỗi: 0,75 (Whisper-large-v3), 0,87 (wav2vec2).
      - Hai điểm cao và gần nhau: $S'$ trung vị 0,498, nên Conf-OA $approx$ OA cố định.
      - 48,5% lượt hòa: cả hai đầu mút 3,78% WER, trộn còn 3,31%; nhãn đầu mút không có nội dung.
      - Chuyển cứng cao hơn OA cố định +1,44 điểm [0,80; 2,18]; khi xếp sai, trộn mềm ít hại hơn.
    ]
  ],
)

== Đề xuất: ước lượng lỗi ứng viên, có dự phòng

#text(size: 15pt)[Whisper-large-v3, SRB 0 dB (chẩn đoán dùng tham chiếu): OA cố định *6,88%* · WER-OA *5,74%* · tối thiểu theo câu trên lưới đã thử *4,07%*. Oracle không phải hiệu năng của đề xuất.]

#v(4pt)
#align(center)[
  #grid(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    column-gutter: 5pt, align: horizon,
    node[#text(size: 14.5pt)[$y$, $"SE"(y)$]], [→],
    node[#text(size: 14.5pt)[$z_w = w y + (1-w) "SE"(y)$ \ $w in G = {w_0 - "0,25"; w_0; w_0 + "0,25"}$ (giới hạn trong $[0, 1]$)]], [→],
    node[#text(size: 14.5pt)[ASR đóng băng \ $h_w$ + thống kê]], [→],
    node[#text(size: 14.5pt)[Bộ ước lượng \ $hat(e)(z_w, h_w)$]],
  )
]
#v(2pt)
#align(center)[
  #node(fill: rgb("#eaf4ef"))[#text(size: 14.5pt)[$w_* = arg min hat(e)$; trả $h_(w_*)$ chỉ khi $hat(e)_0 - hat(e)_* > tau$, nếu không trả $h_(w_0)$ ($tau$ chọn trên dữ liệu hiệu chỉnh giữ riêng)]]
]

#text(size: 14.5pt)[
  - $w_0$: trọng số cố định chọn theo WER trên dev. Bước 0,25 là điểm xuất phát, chưa tối ưu. Tối đa 3 lần giải mã và 1 lần tăng cường.
  - Bộ ước lượng: hồi quy có huấn luyện trên WER thật của hỗn hợp, không dùng tham chiếu khi suy luận. *Thiết kế chưa cài đặt hay đo.*
  - Đã có: nhãn WER trên lưới hệ số (Cui 2025; Huang 2025, CER), ước lượng WER không tham chiếu (e-WER, NoRefER). Không tuyên bố mới.
]

// ---------------------------------------------------------------- Tiếng Việt và demo (~2 phút 30 giây)

== Tiếng Việt: cùng xu hướng, nhạy với bộ giải mã

#fig-text(
  [
    #image("../report/figures/vivos-transfer.png", width: 100%)
  ],
  [
    #text(size: 14pt)[
      Tỷ lệ lỗi token, 84 câu test, $w = "0,5"$ giữ từ tiếng Anh, không tinh chỉnh:
      - sạch 7,29 · nhiễu 16,30 · tăng cường 18,07
      - OA cố định *14,27* · Conf-OA *13,80* (−0,47 [−0,88; −0,05])
      - Bộ giải mã gốc: −0,05 [−0,34; +0,20]; CER: −0,02 [−0,23; +0,27]
      - Tăng cường hại với nhiễu trắng (+5,63), lợi với nhiễu điểm RIRS (−2,08); RIRS không phải vang
    ]
  ],
)

== Demo: cùng một câu, hai loại nhiễu, hai chiều ngược nhau

#text(size: 14pt)[`VIVOSDEV14_163` · Whisper-large-v3 · số lỗi trên 14 token tham chiếu · *kết quả suy luận đã lưu*, không chạy trực tiếp]

#text(size: 16pt)[
#table(
  columns: (1.4fr, 1fr, 1fr, 3fr),
  align: (left, center, center, left),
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
  - Conf-OA ở nhiễu trắng: $S' = "0,449"$ là trọng số của waveform có nhiễu, tức 45% tín hiệu gốc cộng 55% tín hiệu tăng cường.
  - Hai điều kiện chọn sau khi xem kết quả để cho thấy cả hai chiều; không phải bằng chứng đại diện và không chứng minh Conf-OA hơn OA cố định.
]

== Kết luận: bắt đầu từ OA cố định hiệu chỉnh trên dev

#split(
  [
    #text(size: 15pt)[
      *Khuyến nghị thực tế* (trong điều kiện đã thử): OA cố định với $w$ chọn trên dev cho từng cặp bộ tăng cường–bộ nhận dạng.

      *Cải tiến chưa kiểm chứng:* ước lượng lỗi ba hỗn hợp quanh $w_0$, quay về $w_0$ khi lợi ích nhỏ.

      *Đã quan sát:*
      - Trộn thấp hơn cả hai đầu mút; DSA: ở năng lượng của $A$, artifact gây hại hơn nhiễu dư.
      - Conf-OA xếp hạng được đầu mút nhưng chưa hơn OA cố định đã hiệu chỉnh; tốn 2,39 lần thời gian.
    ]
  ],
  [
    #text(size: 15pt)[
      *Giới hạn*
      - 27 người nói (Anh), 14 (VIVOS), hai phiên CHiME-6; một bộ tăng cường chính.
      - Lưới mịn của wav2vec2 là hậu nghiệm; các oracle chỉ là chẩn đoán.
      - Kết quả phụ thuộc bộ giải mã; VIVOS chưa cô lập ảnh hưởng của ngôn ngữ.
      - Khoảng tin cậy chứa 0 nghĩa là chưa phát hiện khác biệt, chưa phải tương đương.
    ]
  ],
)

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
#text(size: 13pt)[Chênh lệch WER so với giải mã riêng thành phần đích (điểm %), KTC 95% ghép cặp theo người nói. SRB: 428 mẫu 0 dB không bão hòa (40 người nói); VIVOS: 208 trường hợp (19 người nói). Chẩn đoán dùng tham chiếu.]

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
      wav2vec2, SRB 0 dB, chạy lại (WER %): Conf-OA theo câu 15,27 · OA theo khung 16,95 · hằng số bằng trung bình từng câu 17,74.

      OA theo khung − hằng số cùng trung bình: −0,78 điểm [−1,82; +0,23].
    ]
  ],
)

== A7. CHiME-6: mô tả trên hai phiên, không suy rộng

#align(center)[
  #image("../report/figures/chime6-transfer.png", width: 92%, height: 250pt, fit: "contain")
]
#text(size: 13pt)[75 lượt nói đơn, hai phiên độc lập (S01, S21); $w = "0,5"$ giữ từ tiếng Anh. Cả hai cách trộn thấp hơn tín hiệu gốc ở cả sáu ô phiên–phòng; thứ tự giữa hai cách đổi theo ô. Không ước lượng khoảng tin cậy.]

== A8. Chi phí suy luận toàn pipeline

#table(
  columns: (1.5fr, 1fr, 0.8fr, 1.2fr, 1fr),
  align: (left, right, right, right, right),
  inset: 8pt,
  stroke: (x: none, y: 0.45pt + rgb("#dfcfb7")),
  table.header([*Phương án*], [*Lần nhận dạng*], [*RTF*], [*Thời gian mỗi câu*], [*Tương đối*]),
  [OA cố định], [1], [0,130], [0,50 s], [1,00×],
  [Conf-OA], [3], [0,310], [1,17 s], [2,39×],
)
#text(size: 13pt)[Một GPU RTX PRO 5000, từng câu, 24 câu dev (95,06 s âm thanh), sau khi nạp mô hình. Ba lần nhận dạng không đồng nghĩa với thời gian gấp ba, vì tăng cường và nhập xuất giữ nguyên.]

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
