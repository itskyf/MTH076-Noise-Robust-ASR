#import "@preview/calmly-touying:0.2.0": *
#import "@preview/touying:0.6.1": config-common, config-page, config-methods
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
  config-methods(init: (self: none, body) => {
    set par(leading: 0.7em)
    show math.equation: set text(size: 1.15em)
    body
  }),
  config-info(
    title: report-title,
    subtitle: [Noise-Robust Vietnamese Speech Recognition \ Nhóm 6],
    author: grid(
      columns: (auto, auto),
      column-gutter: 36pt,
      row-gutter: 8pt,
      align: left,
      ..members,
    ),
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

#import "@preview/touying:0.6.1": slide as frame
#let accent = rgb("#945503")
#let thin = rgb("#ced7df")
#let sections = ("Mục lục", "Phát biểu bài toán", "Tổng quan nghiên cứu", "Phương pháp", "Thực nghiệm và thảo luận")
#let bold(body, color: ink) = text(weight: "bold", fill: color, body)
#let green = bold.with(color: c-mel)
#let gold = bold.with(color: accent)
#let small(body) = block(above: 9pt, below: 8pt, text(size: 14pt, fill: ink2, body))
#let split(a, b, left: 1fr, right: 1fr) = grid(columns: (left, right), gutter: 25pt, align: horizon, a, b)
#let lead(body) = block(width: 100%, inset: (left: 13pt, y: 7pt), stroke: (left: 3pt + accent), fill: rgb("#faf5eb"), body)
#let tab(cols, ..cells, size: 16pt, pad: 7pt, numeric: false) = {
  set text(size: size)
  set par(leading: 0.42em)
  table(columns: cols, stroke: none, inset: (x: 8pt, y: pad),
    align: (x,y) => (if numeric and x > 0 {right} else {left}) + horizon,
    fill: (x,y) => if y == 0 {ink} else if calc.even(y) {rgb("#edf2f6")},
    ..cells.pos().enumerate().map(((i,c)) => if i < cols.len() {bold(c,color:white)} else {c}))
}
#let go(dest, body) = link(dest, bold(body, color: c-raw))
#let p(s, id, title, src, nav, body, back: none) = frame(
  config: config-page(margin: (x: 38pt, top: 24pt, bottom: 22pt), header: none, footer: none),
)[
  #set text(size: 18pt, fill: ink)
  #set par(leading: 0.55em, spacing: 0.9em)
  #show strong: it => bold(it.body)
  #set align(left)
  #block(width: 100%, height: 420pt, breakable: false)[
    #metadata(title)#label(id)
    #text(size: 13pt)[#gold[Nhóm 6] #h(9pt) #if s>0 [#s   ·   ]#sections.at(s) #h(1fr) #if back != none [#go(back)[‹ Bài nói] #h(12pt)]#if id=="index" {go(<end>)[Kết luận]} else {go(<index>)[Tra cứu]} #h(12pt) #context here().page()]
    #v(12pt)
    #text(size: 26pt, weight: "bold")[#title]
    #v(1fr)
    #body
    #v(1fr)
    #line(length:100%,stroke: 0.8pt + thin)
    #v(2pt)
    #text(size: 12pt, fill: ink2)[#src #h(1fr) #nav]
  ]
]
#let nd(body, fill: white, stroke: 0.9pt + ink, w: auto, size: 14pt) = box(width: w, inset: (x: 7pt, y: 5pt), radius: 3pt, fill: fill, stroke: stroke, align(center + horizon, text(size: size, body)))
#let tr(body, w: auto, size: 14pt) = nd(body, fill: rgb("#f6efe2"), stroke: (paint: accent, thickness: 0.9pt, dash: "dashed"), w: w, size: size)
#let ar = text(size: 17pt, fill: ink2)[→]
#let dn = text(size: 15pt, fill: ink2)[↓]
#let note(body) = text(size: 14pt, fill: ink2, body)
#let spec(file,title) = align(center)[
  #text(size:16pt,weight:"bold",title)
  #v(5pt)
  #image("assets/mel_"+file+".png",width:100%,alt:title)
]
#p(0,"agenda","Nhận dạng tiếng nói trong điều kiện nhiễu",[ASR · Automatic Speech Recognition · Nhận dạng tiếng nói tự động],go(<end>)[Kết luận])[
  #for (i, dest) in ((<sound>,[Micro thu được gì?]),(<pipeline>,[Can thiệp ở đâu?]),(<paths>,[CleanMel phục hồi gì?]),(<setup>,[Khi người nói di chuyển])).enumerate() [
    #v(8pt)
    #grid(columns:(55pt,1fr,295pt),align:horizon,
      text(size:23pt, gold[0#(i+1)]), text(size:22pt, link(dest.first(),bold(sections.at(i+1)))),text(size:17pt,fill:ink2,dest.last()))
    #v(8pt)
  ]
]

#p(1,"sound","Micro thu lời nói cùng tạp âm, vang và người nói khác",[Nhóm 6 · Câu của demo B · Tạp âm MS-SNSD · RIR đo thực RWCP · Người nói khác lấy từ LibriSpeech],[#go(<stft>)[STFT] · #go(<ctf>)[RIR và CTF]])[
  #grid(columns:(1.6fr,1fr),gutter:14pt,align:horizon,
    image("assets/acoustic-marked.png",width:100%,alt:"Phổ của cùng một câu ở bốn điều kiện, các ô đánh số chỉ vùng bị ảnh hưởng."),
    [
      #set par(leading:0.5em)
      #text(size:16pt)[$ y(t) = (s * h_s)(t) + (i * h_i)(t) + n(t) $]
      #set text(size:14.5pt)
      *Nguồn:* $s$ là lời người nói đích, $i$ là lời người nói khác. \
      *Đường truyền:* $h_s$, $h_i$ là đáp ứng xung từ mỗi nguồn đến micro, $*$ là tích chập. \
      *Tại micro:* các thành phần cộng lại với tạp âm $n$ thành bản thu $y$.
      #v(6pt)
      #gold[1] Tạp âm lấp khoảng lặng. \
      #gold[2] Phần lời yếu bị tạp âm che. \
      #gold[3] Đuôi vang tràn vào khoảng lặng. \
      #gold[4] Người nói khác có cấu trúc hài như lời đích.
    ])
  #small[Ô đánh số chỉ cùng một vùng trên phổ sạch (khung mờ). Thí nghiệm của nhóm và CleanMel chỉ xét một người nói đích, tức $i = 0$.]
]

#p(1,"room","Phòng biến mỗi mẫu lời thành một chuỗi bản sao trễ dần",[RIR đo thực RWCP, phòng jr2, như phổ vang ở trang trước · CleanMel, mục II, phương trình 1–2],go(<ctf>)[Tích chập và CTF])[
  *Room Impulse Response (RIR)* – đáp ứng xung của phòng: tín hiệu micro nhận khi nguồn phát một xung.
  #v(2pt)
  #grid(columns:(auto,auto),gutter:22pt,align:horizon+center,
    [#motion-geometry(k:23pt,moving:false) \ #note[Nét liền: đường thẳng · nét đứt: phản xạ]],
    image("assets/rir-measured.png",height:128pt,alt:"Mức RIR đo thực theo thời gian: đỉnh đường thẳng, các phản xạ sớm dày đặc trong 50 ms đầu, vang muộn giảm dần."))
  #v(2pt)
  #grid(columns:(0.85fr,1fr),gutter:22pt,align:top,
    [
      $ y[n] = sum_k h[k] s[n-k] + e[n] $
      #text(size:14.5pt)[Mẫu lời phát trước đó $k$ bước đến micro với hệ số $h[k]$. Micro cộng mọi bản trễ với tạp âm $e$.]
    ],[
      #set text(size:14.5pt)
      Khi phòng và nguồn đứng yên, đường truyền là hệ *tuyến tính, bất biến theo thời gian*: mọi mẫu dùng chung $h$, nên tổng các bản trễ là *tích chập*. \
      Trên STFT, vang xấp xỉ thành tích chập *dọc thời gian trong từng dải tần*. CleanMel ước lượng Mel của *phần đi thẳng*.
    ])
]

#p(2,"pipeline","Mỗi hướng can thiệp ở một bước của chuỗi nhận dạng",[Nhóm 6 tổng hợp · Khung nền: khi suy luận · Khung đứt: khi huấn luyện · Danh sách đầy đủ ở phụ lục],[#go(<landscape>)[Bảng đầy đủ] · #go(<multi>)[PixIT, SSA]])[
  #set text(size:14pt)
  #let st(body) = nd(body, w:100%, fill:rgb("#eef2f6"), stroke:1pt+ink)
  #let ch(body, c:ink) = nd(text(fill:c, body), w:100%, fill:white, stroke:0.8pt+c, size:13.5pt)
  #grid(columns:(70pt,1fr,14pt,1fr,14pt,1fr,14pt,1fr,14pt,1fr),row-gutter:6pt,align:center+horizon,
    note[Suy luận],
    grid.cell(colspan:3, stack(spacing:4pt, ch(c:c-enh)[*SE* · Demucs, FullSubNet, MossFormerGAN], ch(c:c-enh)[*OA, Conf-OA* cộng lại bản thu])), [],
    ch(c:c-mel)[*CleanMel* phục hồi log-Mel], [],
    ch[*DSUTA* thích nghi lúc kiểm thử], [],
    ch[*RobustGER* sửa từ nhiều ứng viên],
    [], grid.cell(colspan:3,dn), [], dn, [], dn, [], dn,
    [], st[Dạng sóng], ar, st[Phổ STFT], ar, st[Đặc trưng log-Mel], ar, st[Mô hình ASR], ar, st[Bản chép],
    [], [], [], [], [], grid.cell(colspan:3, text(size:15pt,fill:ink2)[↑]), [], [],
    note[Huấn luyện], [], [], [], [], grid.cell(colspan:3, stack(spacing:4pt, tr(w:100%,size:13.5pt)[*Whisper, Cohere Transcribe 2* học từ dữ liệu lớn], tr(w:100%,size:13.5pt)[*HuBERT-VIC* học biểu diễn ít nhạy nhiễu])), [], [],
  )
  #v(4pt)
  #line(length:100%,stroke:thin)
  #grid(columns:(70pt,1fr),gutter:0pt,align:horizon,note[Nhiều \ người nói],
    [*PixIT* tách dạng sóng theo người và xác định ai nói lúc nào, rồi đưa từng luồng vào ASR. \ *SSA* đưa hoạt động của người nói vào bộ mã hóa ASR, không tách dạng sóng.])
]

#p(2,"compare","Mỗi hướng đổi một lợi ích lấy một chi phí khác",[Tổng hợp từ các bài gốc và thực nghiệm của nhóm · OA: Observation Addition, cộng lại một phần bản thu],[#go(<landscape>)[Bảng đầy đủ] · #go(<serisk>)[Sai lệch sau SE]])[
  #tab((1.05fr,1.5fr,1.75fr),size:15pt,pad:6pt,
    [Hướng],[Lợi ích chính],[Đánh đổi],
    [Dữ liệu lớn · Whisper],[Tổng quát trên nhiều miền, không cần khâu xử lý riêng],[Tốn dữ liệu, tính toán; khó tách yếu tố tạo ra độ bền],
    [SE dạng sóng · Demucs],[Nghe được, đưa vào nhiều ASR],[Nhiễu dư, âm giả, có thể xóa cả lời yếu],
    [OA · Conf-OA],[Bù phần lời SE đã xóa],[Đưa nhiễu trở lại; Conf-OA cần hai lượt chấm thêm],
    [#green[CleanMel]],[Phục hồi đúng đặc trưng ASR dùng; tạo âm qua Vocos khi cần],[Phải khớp quy ước Mel của ASR; mục tiêu học không phải WER],
    [Học biểu diễn · HuBERT-VIC],[Biểu diễn câu nhiễu gần câu sạch],[Phải huấn luyện lại mô hình với mục tiêu riêng])
  #lead[Nhóm xét *một micro, một người nói đích*. Với CleanMel, nhóm đo được cả sai số phổ lẫn lỗi từ mà không sửa ASR.]
]

#p(3,"se","SE ước lượng lại lời sạch từ chính bản thu",[Nhóm 6 · Câu của demo B, máy điều hòa, 0 dB · Mặt nạ tính từ bản sạch, chỉ để minh họa],[#go(<serisk>)[Sai lệch sau SE] · #go(<oa>)[OA]])[
  *Speech Enhancement (SE)* – tăng cường tiếng nói: giảm tạp âm (denoising), khử vang (dereverberation). Ví dụ: *nhân mặt nạ trên biên độ STFT*.
  #align(center)[#image("assets/se-mask.png",height:146pt,alt:"Phổ bản thu nhiễu, mặt nạ từ 0 đến 1 và phổ sau khi nhân mặt nạ.")]
  #grid(columns:(auto,1fr),gutter:16pt,align:horizon,
    text(size:17pt)[$ |hat(S)(f,t)| = M(f,t) dot |Y(f,t)| $],
    text(size:14pt)[#text(fill:c-raw)[①] STFT bản thu $Y$, dải tần $f$, khung $t$. #text(fill:c-raw)[②] Mạng dự đoán $M$ từ 0 đến 1: gần 1 giữ ô do lời chiếm ưu thế, gần 0 làm yếu ô do tạp âm chiếm. #text(fill:c-mel)[③] Nhân từng ô, ghép pha của $Y$, biến đổi ngược (iSTFT) ra dạng sóng.])
  #small[Mặt nạ chỉ là một cách làm: Demucs dự đoán thẳng mẫu âm. Khi chạy, mạng chỉ có bản thu và tự dự đoán $M$.]
]

#p(3,"paths","CleanMel đưa thẳng log-Mel phục hồi vào ASR",[Demo B · LibriSpeech 5683-32865-0004, máy điều hòa 0 dB · Log-Mel: logarit công suất trong 80 dải Mel],[#go(<mel>)[Thang Mel] · #go(<vocos>)[Vocos]])[
  #let lane(c, name, ..xs) = grid(columns:(98pt,) + (auto,)*(xs.pos().len()*2-1),column-gutter:6pt,align:horizon,
    bold(name,color:c), ..xs.pos().enumerate().map(((i,x)) => if i == 0 {(x,)} else {(ar,x)}).flatten())
  #lane(c-enh,[Dạng sóng],nd[Bản thu],nd(fill:rgb("#fbe9df"))[SE],nd[Dạng sóng],nd[Trích log-Mel],nd[ASR])
  #v(4pt)
  #lane(c-mel,[CleanMel],nd[Bản thu],nd[STFT phức],nd(fill:rgb("#dcefe6"))[CleanMel],nd[log-Mel],nd[ASR cùng quy ước Mel])
  #pad(left:420pt,note[↳ Vocos → dạng sóng để nghe hoặc cho ASR khác])
  #v(2pt)
  #grid(columns:(1fr,1fr,1fr),gutter:8pt,
    spec("raw","Bản thu nhiễu"),spec("direct","CleanMel phục hồi"),spec("clean","Bản sạch tham chiếu"))
]

#p(3,"arch","CleanMel đọc phổ theo khung và theo dải tần",[Trên: CleanMel, Hình 2a, CC BY 4.0 · Dưới: Nhóm 6, STFT bản thu ở demo B],[#go(<shape>)[Kích thước] · #go(<domains>)[Hai miền tần số] · #go(<reverse>)[Mamba hai chiều]])[
  #align(center)[#image("assets/cleanmel-fig2a.png",height:116pt,alt:"Phổ phức qua các khối cross-band và narrow-band, bộ lọc Mel rồi lớp chiếu đầu ra.")]
  #grid(columns:(auto,1fr),gutter:16pt,align:horizon,
    image("assets/axes.png",height:168pt,alt:"Phổ bản thu với một cột và một hàng được phóng to."),
    [
      #set text(size:15pt)
      #bold([Cross-band · một khung],color:c-enh) \
      Kết hợp mọi dải tần trong khung, nơi tiếng nói có cấu trúc hài.
      #v(5pt)
      #bold([Narrow-band · một dải tần],color:c-raw) \
      Theo dõi dải đó qua các khung. Vang và tạp âm ổn định để lại dấu vết theo thời gian.
      #v(5pt)
      #note[Hình dưới chỉ minh họa hai trục. Mạng nhận STFT phức, các khối xử lý đặc trưng ẩn.]
    ])
]

#p(3,"supervision","CleanMel học từ cặp mô phỏng của cùng một câu sạch",[CleanMel, mục II, III-A · Data loader công khai · Phổ minh họa: câu demo B, RIR RWCP, 5 dB],[#go(<pairs>)[Tạo cặp dữ liệu] · #go(<map>)[Mapping] · #go(<mask>)[Masking]])[
  #set text(size:14pt)
  #grid(columns:(64pt,auto,auto,auto,auto,auto,auto,auto),column-gutter:5pt,row-gutter:7pt,align:horizon,
    grid.cell(rowspan:2,nd[Câu sạch \ $s$]), ar, nd[$*$ toàn bộ RIR \ $+$ tạp âm], ar, nd[Bản thu $y$ \ #image("assets/sup-input.png",width:92pt)], ar, nd(fill:rgb("#dcefe6"))[STFT phức \ → CleanMel], [→ #h(3pt) dự đoán],
    ar, nd[$*$ đoạn đi thẳng \ của RIR], ar, nd[Âm đi thẳng $x$ \ #image("assets/sup-target.png",width:92pt)], ar, nd[Mel công suất \ $X_"mel"$], [→ #h(3pt) đích],
  )
  #v(2pt)
  #grid(columns:(1fr,1fr),gutter:14pt,
    lead[#green[Mapping] dự đoán thẳng log-Mel \ $Z = ln(max(X_"mel", epsilon))$ · sai số tuyệt đối (MAE)],
    lead[#gold[Masking] dự đoán mặt nạ $M in [0,1]$ cho Mel nhiễu \ $hat(Z) = ln(max(hat(M)^2 Y_"mel", epsilon))$ · sai số bình phương (MSE)])
  #small[Huấn luyện cần cả hai nhánh. Khi chạy chỉ có bản thu $y$, không cần câu sạch. Nhóm dùng checkpoint tác giả công bố, không huấn luyện lại.]
]

#p(3,"paper","Theo tác giả, CleanMel giảm lỗi trên ba tập thu thực",[Kết quả do tác giả báo cáo · CleanMel (2025), Bảng VI, trích 3 cột · Mỗi cột dùng một ASR riêng của tác giả],[#go(<vocos>)[Bảng VIII] · #go(<shape>)[S và L]])[
  #small[Tỷ lệ lỗi từ (WER) hoặc lỗi ký tự (CER), càng thấp càng tốt. #text(fill:c-enh)[Màu cam]: cao hơn khi chưa xử lý.]
  #let worse(x) = text(fill:c-enh,weight:"bold",x)
  #tab((1.28fr,1fr,1fr,1fr),numeric:true,pad:5pt,
    [Tiền xử lý],[CHiME4 thực \ WER (%)],[REVERB xa, thực \ WER (%)],[RealMAN tĩnh \ CER (%)],
    [Chưa xử lý],[13,1],[6,3],[20,1],
    [FullSubNet],[#worse[17,3]],[6,0],[#worse[22,0]],
    [SpatialNet-Mamba],[#worse[13,7]],[4,9],[16,5],
    [CleanMel-S-map],[9,8],[4,5],[16,7],
    [CleanMel-S-mask],[9,3],[4,3],[16,5],
    [CleanMel-L-map],[8,1],[3,3],[14,9],
    [CleanMel-L-mask],[7,7],[3,6],[14,4])
  #small[SpatialNet-Mamba xử lý trên lưới tần số tuyến tính. Số tham số và đầu ra cũng khác, nên chưa tách được tác động riêng của Mel. Bảng VIII so Mel trực tiếp với Vocos.]
]

#let raw = bold.with(color:c-raw)
#let voc = bold.with(color:c-voc)
#p(4,"setup","Nhóm đưa cùng 84 câu qua ba đường đầu vào",[Nhóm 6 · LibriSpeech test-clean · Pha nhiễu theo Speech Robust Bench, có điều chỉnh],[#go(<protocol>)[Chọn mẫu] · #go(<snr>)[SNR] · #go(<boot>)[Bootstrap]])[
  *84 câu tiếng Anh*  ·  28 người × 3 câu  ·  1.513 từ tham chiếu mỗi điều kiện
  #tab((0.75fr,2fr,1.15fr),size:16pt,pad:7pt,
    [Đầu vào],[Cách xử lý],[Bộ nhận dạng],
    [#raw[Gốc]],[Dạng sóng → bộ trích đặc trưng của ASR],[ESPnet, Whisper],
    [#green[Mel trực tiếp]],[CleanMel L-map ngoại tuyến → log-Mel],[ESPnet],
    [#voc[Vocos]],[CleanMel → Vocos → dạng sóng → trích đặc trưng],[ESPnet, Whisper])
  #text(size:15pt)[*Sáu điều kiện:* sạch, nhiễu trắng 0 dB, nhiễu môi trường MS-SNSD 10, 0 và −5 dB, vang RWCP.  *SNR* là tỷ số công suất lời trên công suất nhiễu. *0 dB*: hai công suất bằng nhau trên cả câu.]
  #lead[ESPnet REVERB nhận được Mel trực tiếp nhưng học trên miền khác LibriSpeech: WER với tiếng sạch đã là 22,2%. Chỉ so các đường trong cùng một bộ nhận dạng.]
  #small[Khoảng tin cậy 95% (KTC) lấy mẫu lại theo người nói, giữ nguyên cặp câu giữa các đường xử lý.]
]

#p(4,"results","ESPnet giảm lỗi nhờ Mel; Whisper sai thêm sau Vocos",[Nhóm 6 · Mỗi hàng: hai đường, cùng câu, cùng bộ nhận dạng · Hiệu tính trước khi làm tròn],[#go(<full>)[Bảng đầy đủ] · #go(<diff>)[Mọi hiệu số] · #go(<cases>)[Demo]])[
  #text(size:14pt)[#box(circle(radius:5pt,fill:c-raw)) Gốc #h(10pt) #box(circle(radius:5pt,fill:c-mel)) Mel trực tiếp #h(10pt) #box(circle(radius:5pt,fill:c-voc)) Vocos #h(1fr) Hiệu số WER và KTC 95%, điểm phần trăm]
  #v(4pt)
  #grid(columns:(auto,auto),gutter:52pt,align:top,
    dumbbell((
      ([ESPnet · MS-SNSD 0 dB], 72.2, 35.2, "72,2", "35,2", c-raw, c-mel, []),
      ([ESPnet · MS-SNSD 0 dB], 35.2, 36.2, "35,2", "36,2", c-mel, c-voc, []),
      ([Whisper · trắng 0 dB], 10.0, 15.9, "10,0", "15,9", c-raw, c-voc, []),
    ), 0, 80, (0, 20, 40, 60, 80), lw:178pt, pw:230pt, nw:0pt, rh:46pt, axis:[WER (%)]),
    forest((
      ([], -37.0, -43.8, -30.4, c-mel, [Mel − gốc: −37,0 \ [−43,8; −30,4]]),
      ([], 1.06, -0.4, 2.5, ink2, [Vocos − Mel: +1,1 \ [−0,4; +2,5]]),
      ([], 5.9, 2.6, 9.2, c-voc, [Vocos − gốc: +5,9 \ [+2,6; +9,2]]),
    ), -45, 12, (-40, -20, 0), lw:4pt, pw:150pt, nw:150pt, rh:46pt),
  )
  #lead[Khoảng thứ hai chứa 0: chưa đủ bằng chứng Vocos và Mel trực tiếp khác nhau. Whisper không có đường Mel trực tiếp, nên chưa tách được phần do Vocos với phần do bộ nhận dạng.]
]

#p(4,"ablation","Kích thước tạo khác biệt rõ hơn mục tiêu học",[Ablation trên 4 checkpoint tác giả công bố · Nhóm 6 · 84 câu, ESPnet, Mel trực tiếp, MS-SNSD],go(<ablci>)[WER từng checkpoint])[
  #grid(columns:(auto,1fr),gutter:18pt,align:horizon,
    [
      #note[Hiệu số WER so với L-map, điểm phần trăm · dương là sai nhiều hơn L-map]
      #v(4pt)
      #forest((
        ([S-map · 0 dB], 3.2, 0.6, 5.7, ink2, [+3,2 [+0,6; +5,7]]),
        ([S-map · −5 dB], 7.9, 4.6, 11.4, c-raw, [+7,9 [+4,6; +11,4]]),
        ([L-mask · 0 dB], -0.3, -2.7, 1.8, ink2, [−0,3 [−2,7; +1,8]]),
        ([L-mask · −5 dB], 3.4, 0.1, 6.9, ink2, [+3,4 [+0,1; +6,9]]),
      ), -4, 13, (0, 5, 10), lw:130pt, pw:200pt, nw:150pt, rh:40pt)
    ],[
      #set text(size:15pt)
      *Kích thước.* S có 8 lớp, 96 chiều ẩn; L có 16 lớp, 144 chiều. Độ sâu và độ rộng đổi cùng lúc.
      #v(4pt)
      *Mục tiêu học.* Ở 0 dB, KTC của L-mask chứa 0. Ở −5 dB, L-mask sai hơn 3,4 điểm với cận dưới sát 0.
    ])
  #lead[Mapping và masking khác nhau đồng thời ở đại lượng dự đoán, ràng buộc đầu ra và hàm mất mát. Chưa thể quy chênh lệch cho riêng MAE, MSE hay một khối mạng.]
]

#p(4,"motion","Khi người nói di chuyển, đường phản xạ thay đổi",[Nhóm 6 · CleanMel, mục II · ESPnet, L-map ngoại tuyến · Cung đậm minh họa quãng đường ở 0,5 m/s],go(<rirsim>)[Thông số phòng])[
  #split([
    #align(center)[#motion-geometry(k:43pt)]
    #small[Nhìn từ trên xuống · Bán kính 1,5 m. Nét đứt minh họa hai đường phản xạ.]
  ],[
    CleanMel giả định *người nói đứng yên*: RIR không đổi theo thời gian.

    #green[Nhóm cho nguồn đi theo vòng tròn quanh micro.] \
    Khoảng cách và đuôi vang giữ nguyên. Sáu phản xạ sớm đổi theo vị trí.

    *0  ·  0,5  ·  1,5 m/s* \
    Mỗi tốc độ có hai điều kiện: chỉ vang, và vang cộng cùng đoạn nhiễu 0 dB.
  ],left:0.72fr)
  #small[84 câu × 3 tốc độ × 2 điều kiện = 504 bản thu mô phỏng. Mỗi bản được nhận dạng trước và sau CleanMel.]
]

#p(4,"gain","CleanMel giảm WER ở cả sáu điều kiện mô phỏng",[Nhóm 6 · ESPnet, L-map · 84 câu, 1.513 từ mỗi hàng · Mức giảm tính trước khi làm tròn],[#go(<forest>)[KTC] · #go(<boot>)[Bootstrap] · #go(<parts>)[Phân rã]])[
  #text(size:14pt)[#box(circle(radius:5pt,fill:c-raw)) WER gốc #h(10pt) #box(circle(radius:5pt,fill:c-mel)) WER Mel trực tiếp #h(1fr) *Mức giảm* = WER gốc − WER Mel]
  #v(2pt)
  #dumbbell((
    ([Chỉ vang],),
    ([#h(10pt) Đứng yên], 35.29, 22.93, "35,29", "22,93", c-raw, c-mel, [12,36]),
    ([#h(10pt) 0,5 m/s], 35.23, 23.79, "35,23", "23,79", c-raw, c-mel, [11,43]),
    ([#h(10pt) 1,5 m/s], 35.16, 24.06, "35,16", "24,06", c-raw, c-mel, [11,10]),
    ([Vang và nhiễu 0 dB],),
    ([#h(10pt) Đứng yên], 92.27, 41.44, "92,27", "41,44", c-raw, c-mel, [50,83]),
    ([#h(10pt) 0,5 m/s], 89.36, 45.60, "89,36", "45,60", c-raw, c-mel, [*43,75*]),
    ([#h(10pt) 1,5 m/s], 90.22, 43.16, "90,22", "43,16", c-raw, c-mel, [47,06]),
  ), 0, 100, (0, 25, 50, 75, 100), lw:150pt, pw:420pt, nw:110pt, ngap:58pt, rh:21pt, axis:[WER (%)])
  #lead[*Chênh lệch* = mức giảm khi di chuyển − khi đứng yên. Có nhiễu, 0,5 m/s: *−7,07 điểm*, KTC 95% [−10,30; −3,88]. 1,5 m/s: −3,77 [−7,51; +0,06]. Chỉ vang: hai KTC chứa 0.]
]

#p(4,"end","Kết luận và giới hạn",[Nhóm 6 · LibriSpeech, một phòng mô phỏng · Demo tiếng Việt là phép thử OA, tab A],[#go(<vi>)[Tiếng Việt] · #go(<limits>)[Giới hạn] · #go(<plus>)[CleanMel+]])[
  #grid(columns:(200pt,1fr),gutter:20pt,align:horizon,
    green[ESPnet],[Với nhiễu môi trường 0 dB, Mel trực tiếp giảm lỗi rõ so với âm gốc. So với Vocos, chưa thấy khác biệt rõ.],
    bold([Whisper],color:c-voc),[Qua Vocos, lỗi tăng với nhiễu trắng 0 dB. Cần thử trên chính bộ nhận dạng sẽ dùng.],
    gold[Người nói di chuyển],[CleanMel vẫn giảm lỗi trong mô phỏng. Mức giảm nhỏ hơn ở 0,5 m/s khi có nhiễu, chưa thấy xu hướng theo tốc độ.])
  #lead[Mô phỏng chỉ đổi phản xạ sớm trong một phòng. Cần kiểm tra trên bản thu chuyển động thực và với bộ nhận dạng khác. Nhóm chưa biết vì sao mức giảm thay đổi.]
]

#let topics = (
  (("stft","Lấy mẫu và STFT"),("mel","Thang Mel và log"),("ctf","Tích chập và CTF"),("snr","SNR, cách pha nhiễu")),
  (("landscape","Bảng so sánh đầy đủ"),("survey","Whisper, Cohere"),("vic","HuBERT-VIC"),("adapt","DSUTA, RobustGER"),("serisk","Sai lệch sau SE"),("oa","OA và Conf-OA"),("oares","Kết quả OA"),("multi","PixIT và SSA"),("vi","Tiếng Việt")),
  (("shape","Kích thước tensor"),("variants","Bốn lựa chọn"),("domains","Hai miền tần số"),("mamba","Trạng thái Mamba"),("reverse","Mamba hai chiều"),("pairs","Tạo cặp dữ liệu"),("map","Mapping và MAE"),("mask","Masking và MSE"),("plus","CleanMel+"),("vocos","Vocos và chi phí")),
  (("protocol","Chọn mẫu, ASR"),("boot","Bootstrap theo người"),("full","WER đầy đủ"),("diff","Hiệu số WER"),("ablci","Ablation"),("floor","Ngưỡng log, VBD"),("cases","Ví dụ, demo B"),("rirsim","Mô phỏng phòng"),("forest","KTC chuyển động"),("parts","Phân rã 7,07 điểm"),("limits","So với RealMAN")),
)
#p(0,"index","Tra cứu khi thảo luận",[Chọn chủ đề để mở trang. Nút “Bài nói” đưa về phần trình bày liên quan.],go(<end>)[Kết luận],back:<agenda>)[
  #grid(columns:(0.9fr,1fr,1fr,1.1fr),gutter:12pt,..topics.enumerate().map(((i,group)) => [
    #set text(size:14pt)
    #block(height:40pt,gold(sections.at(i+1)))
    #for (key,name) in group [
      #block(below:8pt,above:0pt)[#link(label(key))[#context text(fill:ink2,str(locate(label(key)).page()))  #text(fill:c-raw,name)]]
    ]
  ]))
]
#let qa(s,back,id,title,src,body) = p(s,id,title,src,go(<agenda>)[Mục lục chính],back:back,[
  #set text(size:17pt)
  #body
])

// ---------- 1 · Phát biểu bài toán ----------
#let dsp = qa.with(1,<sound>)
#dsp("stft","16 kHz, cửa sổ 512 mẫu và 257 hệ số phức mỗi khung",[CleanMel · Mục IV-B · Cấu hình ngoại tuyến nhóm dùng · STFT của tín hiệu thực])[
  #tab((1fr,1fr,2.4fr),pad:7pt,size:15pt,
    [Tham số],[Giá trị],[Ý nghĩa],
    [Tần số lấy mẫu],[16.000 Hz],[16.000 mẫu biên độ mỗi giây; tần số Nyquist 8 kHz.],
    [Cửa sổ Hann],[512 mẫu],[Mỗi khung dài 32 ms; cửa sổ làm mượt hai mép khung.],
    [Bước trượt],[128 mẫu],[Cứ 8 ms tính một khung mới.],
    [Độ dài FFT],[512 điểm],[Lưới tần số cách nhau 31,25 Hz.])
  *STFT* (biến đổi Fourier thời gian ngắn) lặp biến đổi Fourier trên cửa sổ trượt. Tín hiệu thực cho phổ đối xứng liên hợp, nên giữ 0 Hz, 255 hệ số dương và hệ số Nyquist: *257 hệ số*.
  #lead[Mỗi hệ số phức có độ lớn (biên độ) và góc (pha). Bình phương độ lớn cho phổ công suất. Nếu không lọc chống chồng phổ trước khi lấy mẫu, âm 10 kHz có thể hiện thành 6 kHz.]
]
#dsp("mel","Phổ Mel gộp 257 ô tần số thành 80 dải rồi lấy log",[Shao và cộng sự (2025) · CleanMel, mục III-A, phương trình 3 · Hình: Nhóm 6, câu sạch của demo B])[
  #split(spec("clean","Log-Mel của câu sạch"),[
    *Đổi thang tần số* \
    Mỗi dải là một bộ lọc tam giác, cộng có trọng số công suất của các ô lân cận. 80 dải chồng lấn nhau; dải ở tần số cao rộng hơn.

    *Lấy logarit tự nhiên* \
    $ln(max(X_"mel", epsilon))$ nén khoảng biến thiên. Hai cặp mức có cùng tỷ lệ thì cách nhau như nhau, miễn là đều trên ngưỡng $epsilon$.
  ])
  #lead[Log-Mel không lưu pha. Muốn có lại dạng sóng phải ước lượng pha, ví dụ bằng Vocos.]
]
#qa(1,<room>,"ctf","Từ tích chập trên mẫu đến tích chập trong từng dải tần",[CleanMel · Mục II, phương trình 1–2 · Xấp xỉ hàm truyền tích chập (CTF), Talmon và cộng sự, 2009])[
  #grid(columns:(1fr,1fr),gutter:20pt,
    [
      *Miền thời gian* (phương trình 1)
      $ y(n) = s(n) * a(n) + e(n) $
      #text(size:15pt)[Bài báo ký hiệu RIR là $a$. Phần đi thẳng $a_"dp"$ cho tín hiệu đích $x(n) = s(n) * a_"dp" (n)$.]
    ],[
      *Miền STFT* (phương trình 2)
      $ Y(f,t) approx S(f,t) * A(f,t) + E(f,t) $
      #text(size:15pt)[Tích chập $*$ chạy dọc trục khung $t$, riêng cho từng dải $f$. $A(f,t)$ là bộ lọc của dải $f$.]
    ])
  #v(4pt)
  *Ví dụ.* Đường thẳng hệ số 1, một phản xạ trễ 160 mẫu hệ số 0,3: mỗi mẫu lời đến micro hai lần, cách nhau 10 ms. Với bước 128 mẫu, trên STFT phần trễ lệch khoảng 1,25 khung, vẫn ở cùng dải tần.
  #lead[CTF bỏ các thành phần chéo giữa các dải và giả định RIR không đổi. Tác giả dựa vào xấp xỉ này để thiết kế khối narrow-band. Mạng không ước lượng $A$, mà dự đoán thẳng Mel của phần đi thẳng.]
]
#qa(1,<setup>,"snr","SNR đo trên cả câu; mức nhiễu được đặt trước khi giới hạn đỉnh",[Nhóm 6 · prep\_D.py và motion/prep.py · Mỗi câu dùng một hệ số nhiễu cho toàn bộ mẫu])[
  $ "SNR"_"dB" = 10 log_10 (P_s / P_n) = 20 log_10 ("RMS"(s) / "RMS"(n)) quad quad y = s + alpha n, quad alpha = "RMS"(s) / ("RMS"(n) dot 10^(r slash 20)) $
  #text(size:15pt)[$P$ là công suất trung bình (biên độ số bình phương), RMS là căn của nó. $alpha$ đưa nhiễu về SNR đích $r$ dB. 0 dB: hai công suất bằng nhau trên cả câu, nhưng một phụ âm yếu vẫn có thể bị che.]
  #tab((1fr,3fr),size:15pt,pad:5pt,
    [Điều kiện],[Cách chuẩn bị],
    [MS-SNSD],[Cắt nhiễu từ đầu tệp, lặp nếu thiếu. Đo RMS trên đoạn đã khớp độ dài. 80/84 câu dùng ba tệp khác nhau ở ba mức SNR.],
    [Trắng Gaussian],[Nhiễu chuẩn phương sai 1, không đo lại RMS từng đoạn. 0 dB là mức danh định.],
    [Chuyển động],[Đưa RMS của lời có vang và của nhiễu về RMS lời sạch, rồi đo lại SNR giữa hai thành phần.])
  #small[Nếu đỉnh vượt 0,95, giảm đều biên độ cả bản thu. Mô phỏng chuyển động dùng một hệ số chung cho sáu bản của mỗi câu.]
]

// ---------- 2 · Tổng quan nghiên cứu ----------
#let survey = qa.with(2,<pipeline>)
#survey("landscape","Cơ chế và đánh đổi của từng hướng",[Tổng hợp từ các bài gốc · Biến thể CleanMel ở trang Phương pháp])[
  #tab((1.35fr,1.45fr,1.6fr),size:15pt,pad:4pt,
    [Hướng · đại diện],[Cơ chế],[Đánh đổi],
    [Dữ liệu lớn · Whisper, Cohere],[Học âm → chữ trên dữ liệu đa dạng],[Tốn dữ liệu, tính toán; khó tách từng yếu tố],
    [Học biểu diễn · HuBERT-VIC],[Kéo biểu diễn câu nhiễu về câu sạch],[Phải huấn luyện lại],
    [SE · Demucs, FullSubNet, MossFormerGAN],[Ước lượng dạng sóng hoặc phổ phức sạch],[Nhiễu dư, âm giả, xóa lời yếu],
    [Sau SE · OA, Conf-OA],[Cộng lại một phần bản thu],[Đưa nhiễu trở lại; Conf-OA cần thêm lượt chấm],
    [Đặc trưng · CleanMel],[Dự đoán log-Mel của âm đi thẳng],[Phụ thuộc quy ước Mel của ASR; mục tiêu học không phải WER],
    [Thích nghi · DSUTA],[Cập nhật mô hình bằng âm chưa có nhãn],[Sai lệch có thể tích lũy],
    [Sửa bản chép · RobustGER],[Mô hình ngôn ngữ sửa từ danh sách ứng viên],[Khó cứu khi mọi ứng viên cùng sai],
    [Nhiều người nói · PixIT, SSA],[Tách luồng theo người, hoặc báo ai đang nói],[Lỗi tách, lỗi xác định người nói truyền sang ASR])
]
#survey("survey","Whisper và Cohere Transcribe 2 dựa vào quy mô dữ liệu",[Radford và cộng sự · ICML 2023, Hình 5 · Mack và cộng sự · Cohere Transcribe 2.0, Bảng 3])[
  *Whisper gốc* học từ 680.000 giờ âm thanh có văn bản. Mô hình dùng ngay trên miền mới, không huấn luyện thêm cho từng loại nhiễu.

  #lead[Trên LibriSpeech test-clean, tác giả thêm nhiễu trắng hoặc tiếng quán ăn. WER tăng khi nhiễu mạnh. Con số 680.000 giờ thuộc bài gốc, không mô tả riêng large-v3.]

  *Cohere Transcribe 2.0* dùng bộ mã hóa FastConformer. WER trung bình trên Far-field ASR Leaderboard là 8,13%. Báo cáo kèm phép đo độ lệch mốc thời gian của từ.

  #small[Hai nghiên cứu dùng tập thử khác nhau. Cả hai đều đo toàn hệ thống, nên chưa tách được riêng phần do quy mô dữ liệu.]
]
#survey("vic","HuBERT-VIC học cách giữ thông tin lời nói trong nhiễu",[Ahn và cộng sự · Interspeech 2025 · Hình 1 và Bảng 1])[
  #split(lead[Âm sạch → mô hình thầy cố định \ Biểu diễn làm mốc],lead[Cùng câu có nhiễu → mô hình trò \ Cập nhật khi huấn luyện])
  #tab((1fr,3fr),pad:8pt,size:16pt,
    [Thành phần],[Tác dụng khi học biểu diễn],
    [Invariance],[Kéo biểu diễn của trò về gần biểu diễn của thầy.],
    [Variance],[Giữ độ phân tán ở từng chiều để đầu ra không co về hằng số.],
    [Covariance],[Phạt hiệp phương sai ngoài đường chéo để các chiều ít lặp thông tin.])
  #small[Với nhiễu MUSAN 0–15 dB, WER trung bình là 5,6% trên test-clean và 15,1% trên test-other. Phải huấn luyện mô hình trò.]
]
#survey("adapt","Thích nghi mô hình hay sửa bản chép?",[Lin và cộng sự · EMNLP 2024, DSUTA · Hu và cộng sự · ICLR 2024, RobustGER])[
  #tab((1fr,1.5fr,1.5fr),pad:9pt,size:16pt,
    [Điểm so sánh],[DSUTA],[RobustGER],
    [Dữ liệu],[Âm mới chưa có nhãn],[Danh sách câu ASR đề xuất],
    [Cách làm],[Cập nhật nhanh theo câu, tích lũy thông tin qua nhiều câu.],[Dùng khác biệt giữa các câu để hướng dẫn mô hình ngôn ngữ sửa lỗi.],
    [Ưu điểm],[Không cần bản chép chuẩn.],[Dùng ngữ cảnh để phân biệt từ dễ nhầm.],
    [Giới hạn],[Sai lệch có thể tích lũy; cần phát hiện đổi miền để đặt lại.],[Nếu mọi ứng viên cùng sai, còn ít thông tin để khôi phục.])
  #small[Nhóm minh họa sửa câu ở demo F. Hai cách này can thiệp sau bước trích đặc trưng.]
]
#qa(2,<se>,"serisk","Bộ tăng cường có thể làm mất cả tiếng nói",[Défossez và cộng sự · Interspeech 2020, Demucs · Nhóm 6, thực nghiệm A, ví dụ F1])[
  *Demucs* dùng bộ mã hóa và giải mã để phục hồi mẫu âm. Khi học, mô hình giảm sai số tuyệt đối của mẫu và sai số phổ ở nhiều độ phân giải STFT.
  #tab((1fr,2.5fr),pad:8pt,size:16pt,
    [Sai lệch],[Điều có thể nghe thấy],
    [Nhiễu dư],[Tiếng nền vẫn còn sau xử lý.],
    [Méo lời],[Âm sắc hoặc biên độ lời thay đổi. Lọc quá mạnh có thể xóa cả một âm tiết.],
    [Âm giả (artifact)],[Âm lạ do xử lý, chẳng hạn tiếng ríu ngắn.])
  #lead[Trong một câu WHAM! 10 dB, MossFormerGAN làm mất gần hết lời dù Whisper chép đúng bản gốc. Đây là một ví dụ riêng, không cho biết tần suất.]
]
#survey("oa","OA cộng lại một phần bản thu sau SE; Conf-OA chọn tỷ lệ theo độ tin cậy",[Demo A, VIVOS, nhiễu trắng 0 dB · Li và cộng sự (2026), phương trình 1, 3–5 · Nhóm 6 đổi cách lấy độ tin cậy của Whisper])[
  #grid(columns:(0.95fr,1fr),gutter:16pt,align:horizon,
    image("assets/vivos-oa.png",width:100%,alt:"Dạng sóng bản nhiễu, bản tăng cường và bản kết hợp đều hai tín hiệu."),
    [
      #set text(size:15pt)
      $ z = w y + (1-w) hat(x) $
      $y$ bản thu, $hat(x)$ bản sau SE, $z$ tín hiệu kết hợp, căn theo mẫu. $w$ là tỷ trọng bản thu, từ 0 đến 1.
      #v(3pt)
      *OA cố định* chọn $w$ trên tập phát triển, chỉ nhận dạng $z$ một lần.
      #v(3pt)
      *Conf-OA* lấy $w = c(y) slash (c(y) + c(hat(x)) + 10^(-8))$. Cần thêm hai lượt nhận dạng để có độ tin cậy $c$.
    ])
  #small[Whisper dùng trung bình nhân xác suất token. wav2vec2 lấy độ tin cậy thấp nhất trong các khung của token (entropy Tsallis) rồi trung bình nhân theo câu. Điểm vẫn có thể cao khi chép sai.]
]
#survey("oares","Độ tin cậy giúp thêm bao nhiêu so với OA đặt trước?",[Nhóm 6 · Speech Robust Bench · 108 câu, 27 người, gộp 7 điều kiện kể cả sạch · MossFormerGAN])[
  #tab((1.7fr,1fr,1fr,1fr,1fr),numeric:true,size:16pt,
    [WER (%)],[Gốc],[Sau SE],[OA đặt trước],[Conf-OA],
    [Whisper-large-v3],[5,10],[5,79],[4,28],[4,24],
    [wav2vec2-large-960h],[26,49],[9,04],[9,04],[8,51])
  *Whisper* · OA cố định 50% đã giảm lỗi. Conf-OA trừ OA cố định: −0,04 điểm, KTC 95% [−0,16; +0,07].

  *wav2vec2* · WER giảm mạnh ngay sau SE. Lưới đặt trước chọn 0% bản thu trên tập phát triển. Lưới mịn hơn, thử *sau khi xem kết quả*, chọn 10% và cho 7,93% trên tập thử.

  #small[Riêng nhiễu trắng 0 dB, wav2vec2 giảm từ 77,61% xuống 25,47% sau SE. Chưa tách kiến trúc, dữ liệu huấn luyện hay cách giải mã để xác định nguyên nhân.]
]
#survey("multi","Khi nói chồng, cần biết cả ai nói và nói gì",[Kalda và cộng sự · Odyssey 2024, Hình 1 · Wang và cộng sự · Interspeech 2025, Hình 1 và Bảng 5])[
  #split([
    #gold[PixIT] \
    Học đồng thời tách dạng sóng và xác định ai nói lúc nào. Nhãn hoạt động gắn nguồn với người; phần tách học bằng cách cộng hai bản thu rồi tách lại.

    Tạo luồng âm riêng, nhưng lỗi tách truyền sang ASR.
  ],[
    #gold[Self-Speaker Adaptation (SSA)] \
    Đưa hoạt động của từng người vào bộ mã hóa ASR. Không cần mẫu giọng đăng ký, nhưng phụ thuộc chất lượng dự đoán hoạt động.

    Trên CH109, cpWER 26,21% so với 27,38% của hệ ghép nối.
  ])
  #lead[DER tính thời lượng bỏ sót, báo nhầm và gán sai người trên tổng thời lượng lời chuẩn. cpWER ghép từ theo người rồi chọn hoán vị có ít lỗi nhất.]
]
#survey("vi","Bằng chứng tiếng Việt đến từ hai phép thử riêng",[Nguyễn Thu Phương và cộng sự · Vinh University Journal of Science 2025, Bảng 1 · Nhóm 6, VIVOS])[
  *Huấn luyện hệ lai trên tiếng Việt* · WER trên VIVOS-noise 5 dB
  #tab((1fr,1fr,1fr,1fr),size:15pt,
    [Học sạch],[Thêm lời Anh, nhạc],[Đổi sang lời Việt, nhạc],[Thêm nhãn nhiễu],
    [38,02%],[25,90%],[25,03%],[23,10%])
  Nhãn nhiễu giúp ở đây, nhưng trên VLSP 2018 lỗi tăng từ 5,45% lên 5,65%.

  #lead[*Nhóm 6* · 84 câu VIVOS, 14 người, 168 bản nhiễu. Whisper-large-v3: tỷ lệ lỗi theo đơn vị tách bằng khoảng trắng giảm từ 16,88% xuống 12,97% với OA trọng số đều. Conf-OA đạt 12,92%.]
  #small[Đây là phép thử OA. Nhóm chưa đo CleanMel trên tiếng Việt. Demo A phát cùng câu với hai loại nhiễu.]
]

// ---------- 3 · Phương pháp ----------
#let method = qa.with(3,<arch>)
#method("shape","Từ phổ phức đến một giá trị cho mỗi ô Mel",[Shao và cộng sự (2025) · Hình 2a, Bảng III · CleanMel.forward trong model/arch/cleanmel.py · Bỏ chiều lô])[
  #tab((1.6fr,1fr,2fr),size:15pt,pad:6pt,
    [Bước của L-map],[Kích thước],[Phép xử lý],
    [STFT phức],[257 × T × 2],[Phần thực và phần ảo, giữ thông tin pha.],
    [Tích chập thời gian],[257 × T × 144],[Bộ lọc dài 5 khung trên từng tần số.],
    [Một cặp khối],[257 × T × 144],[Cross-band rồi narrow-band trên lưới tuyến tính.],
    [Bộ lọc Mel cố định],[80 × T × 144],[Gộp đặc trưng ẩn theo trục tần số.],
    [15 cặp khối trên Mel],[80 × T × 144],[Tiếp tục học trên ít dải hơn.],
    [Lớp tuyến tính học được],[80 × T],[Chiếu 144 chiều thành một giá trị mỗi ô.])
  #small[T đếm khung, 257 ô phổ, 80 dải Mel, 144 chiều ẩn. S có 8 cặp khối và 96 chiều. Mapping dùng thẳng đầu ra làm log-Mel; masking đưa qua sigmoid thành mặt nạ.]
]
#method("variants","Bốn lựa chọn khi dùng CleanMel",[Shao và cộng sự (2025) · Bảng III, VI, VIII · Nhóm 6 dùng L-map ngoại tuyến, Mel trực tiếp])[
  #tab((1fr,1.5fr,1.6fr,1.6fr),size:15pt,pad:4pt,
    [Lựa chọn],[Cơ chế],[Lợi ích],[Đánh đổi],
    [Mel trực tiếp / Vocos],[Đưa log-Mel vào ASR, hoặc tạo lại dạng sóng],[Mel: không thêm bước. Vocos: nghe được, dùng cho ASR bất kỳ],[Mel: ASR phải cùng quy ước Mel. Vocos: thêm 13,2 M tham số, đặc trưng trích lại khác Mel],
    [Ngoại tuyến / trực tuyến],[Mamba hai chiều, bước 128; hoặc chỉ chiều xuôi, bước 256],[Ngoại tuyến thấy cả khung tương lai. Trực tuyến chạy theo luồng],[Ngoại tuyến phải chờ hết câu. Trực tuyến có ít ngữ cảnh hơn],
    [Mapping / masking],[Dự đoán log-Mel, hoặc tỷ lệ trên Mel nhiễu],[Mapping có thể tạo năng lượng ở ô bị che. Masking chỉ giữ hoặc giảm, không thêm năng lượng],[Masking không phục hồi được phần đã mất hẳn. Khác biệt WER nhỏ, không đều],
    [S / L],[8 lớp, 96 chiều; hoặc 16 lớp, 144 chiều],[L giảm lỗi rõ hơn ở −5 dB trong phép thử của nhóm],[L tốn khoảng 4 lần phép tính: 127,8 so với 32,9 tỷ FLOP/s])
  #small[Không biến thể nào được huấn luyện để tối ưu WER. Ablation của nhóm chỉ đổi kích thước và mục tiêu học trên checkpoint phát hành.]
]
#method("domains","Bộ lọc Mel đổi thang tần số của đặc trưng ẩn, không lấy log",[Shao và cộng sự (2025) · Mục III-B, Hình 2c (CC BY 4.0) · CleanMel.forward, CleanMelLayer.\_full])[
  #split([
    #align(center)[#image("assets/cleanmel-fig2c.png",width:92%,alt:"Hai tích chập theo nhóm ở hai bên phép chiếu toàn dải.")]
    #small[Cross-band: hai tích chập cục bộ theo tần số, ở giữa là phép chiếu nối mọi dải trong *một khung*. Mỗi bước chuẩn hóa đầu vào rồi cộng nhánh tắt.]
  ],[
    #set text(size:15pt)
    #tab((0.9fr,1.6fr),size:14pt,pad:5pt,
      [Phép biến đổi],[Vai trò trong CleanMel],
      [Đổi thang],[Ma trận Mel cố định gộp 257 vector ẩn thành 80, theo trọng số tam giác.],
      [Log công suất],[Chỉ ở đích học: $ln(max(X_"mel", epsilon))$.],
      [Chiếu tuyến tính],[Học được: phép chiếu toàn dải trong cross-band và lớp 144 → 1 ở đầu ra.])
    *Vì sao hai miền?* Lưới tuyến tính giữ chi tiết của STFT đầu vào. Lưới Mel gọn hơn cho 15 cặp khối sau và cùng thang với đích.
  ])
  #small[Đây là lập luận thiết kế của tác giả. Các checkpoint công khai không cô lập vai trò của từng miền.]
]
#method("mamba","Mamba mang thông tin qua các khung bằng một trạng thái ẩn có chọn lọc",[Gu và Dao · Mamba, mục 2–3, 2023 · Shao và cộng sự (2025), Hình 2b (CC BY 4.0)])[
  #grid(columns:(0.62fr,1fr),gutter:16pt,align:horizon,
    image("assets/cleanmel-fig2b.png",width:100%,alt:"Khối narrow-band của CleanMel có Mamba xuôi và Mamba ngược."),
    [
      #set text(size:15pt)
      #grid(columns:(auto,auto,auto,auto,auto),column-gutter:5pt,align:horizon,
        nd[$h_(t-1)$], ar, nd(fill:rgb("#dce8f5"))[$h_t = overline(A)_t h_(t-1) + overline(B)_t u_t$], ar, nd[$y_t = C_t h_t$])
      #align(center)[#text(size:14pt,fill:ink2)[↑ #h(4pt) $u_t$: đặc trưng của khung $t$ trong một dải]]
      #v(4pt)
      *Trạng thái ẩn* $h_t$ tóm tắt các khung đã đọc. Mỗi bước cập nhật từ $h_(t-1)$ và đầu vào $u_t$.

      *Chọn lọc:* $overline(A)_t$, $overline(B)_t$, $C_t$ phụ thuộc $u_t$ qua bước thời gian $Delta_t$. Nội dung khung quyết định giữ lâu hay quên nhanh.
    ])
  #lead[CleanMel dùng chung trọng số cho mọi dải, mỗi dải có chuỗi trạng thái riêng. Chi phí tăng tuyến tính theo số khung. Chưa có bằng chứng trạng thái này lưu RIR.]
]
#method("reverse","Hai Mamba độc lập đọc mỗi dải theo hai chiều",[model/arch/cleanmel.py, CleanMelLayer.forward · Hình: Nhóm 6, cùng khung và dải như trang kiến trúc])[
  #align(center)[#image("assets/axes-bidir.png",height:178pt,alt:"Chuỗi biên độ của một dải tần, Mamba xuôi đọc từ đầu, Mamba ngược đọc từ cuối, gặp nhau tại khung đang xét.")]
  #grid(columns:(1fr,1fr),gutter:18pt,
    text(size:14.5pt)[*Theo mã nguồn:* chuẩn hóa → Mamba xuôi trên khung $1..T$. Nhánh ngược đảo trục thời gian, qua Mamba thứ hai, rồi đảo lại cho khớp khung. Mỗi nhánh cộng lại đầu vào của nó; lấy trung bình hai nhánh.],
    text(size:14.5pt)[*Trực tuyến* chỉ có nhánh xuôi, không phải chờ khung tương lai. \ *Mamba ngược* là một bước tính đầu ra, khác *lan truyền ngược* dùng để tính đạo hàm khi học.])
]
#method("pairs","Đích là câu sạch chập với đoạn RIR quanh đỉnh",[Data loader và model/io/stft.py trong mã công khai · CleanMel mục III-D, IV-A, Bảng I–II])[
  #grid(columns:(1fr,1fr),gutter:16pt,align:horizon,
    image("assets/sup-rir.png",height:120pt,alt:"RIR đầy đủ và đoạn 4 ms quanh đỉnh dùng làm đường đi thẳng."),
    [
      #set text(size:14.5pt)
      *Lý thuyết:* $x = s * a_"dp"$, với $a_"dp"$ là phần đi thẳng của RIR. \
      *Mã công khai:* tìm đỉnh của RIR; bản thu dùng RIR từ 32 mẫu trước đỉnh, đích chỉ dùng 64 mẫu quanh đỉnh (4 ms). \
      *20% mẫu không chập RIR:* đích là câu sạch.
    ])
  #tab((1fr,3fr),size:14pt,pad:5pt,
    [Bước],[Cách làm trong mã công khai],
    [Tạp âm],[SNR ngẫu nhiên từ −5 đến 20 dB, tính so với lời đã có vang.],
    [Mức tín hiệu],[Nhân bản thu và đích với cùng hệ số $0,9 slash max|y|$. Ngoại tuyến: đưa đỉnh bản thu về −6 đến −1 dBFS khi học, −3 dBFS khi chạy, đích dùng cùng hệ số. Trực tuyến: chia STFT cho trung bình đệ quy của độ lớn, đích chia cùng mức.],
    [Dữ liệu tác giả],[Khoảng 200 giờ tiếng Anh, 200 giờ tiếng Trung; RIR đo thực từ 8 bộ; nhiễu DNS và RealMAN.])
  #small[Cùng hệ số cho bản thu và đích giữ mức log-Mel khớp nhau. Nhóm không huấn luyện lại; dữ liệu đánh giá của nhóm là LibriSpeech test-clean tự pha.]
]
#method("map","Mapping học trực tiếp log-Mel bằng sai số tuyệt đối trung bình",[CleanMel · Mục III-A, phương trình 3–4 · model/CleanMelTrainer\_map.py, training\_step trả về logmel\_l1])[
  #grid(columns:(1fr,1fr),gutter:18pt,
    [
      $ Z(f,t) = ln(max(X_"mel" (f,t), epsilon)) $
      $ L_"MAE" = 1/(F_"mel" T) sum_(f=1)^(F_"mel") sum_(t=1)^T |hat(Z)(f,t) - Z(f,t)| $
    ],[
      #set text(size:14.5pt)
      $X_"mel"$: công suất Mel của âm đi thẳng. $f$: chỉ số dải Mel, $t$: chỉ số khung. $F_"mel" = 80$ dải, $T$ khung. \
      $epsilon = 10^(-5)$: ngưỡng tránh log của giá trị gần 0. \
      $Z$: log-Mel đích. $hat(Z)$: giá trị mạng dự đoán. \
      Lấy sai số tuyệt đối từng ô, cộng mọi ô rồi chia cho số ô: sai số trung bình.
    ])
  #grid(columns:(1fr,1fr),gutter:14pt,
    lead[*Huấn luyện* \ So $hat(Z)$ với $Z$, tính MAE, lan truyền ngược để cập nhật tham số.],
    lead[*Suy luận* \ Chỉ có bản thu. Mạng xuất $hat(Z)$, đưa vào ASR dùng cùng quy ước Mel.])
  #small[Mã cũng ghi MSE của log-Mel để theo dõi. Hàm mất mát được tối ưu là MAE.]
]
#method("mask","Masking học tỷ lệ biên độ trên Mel nhiễu",[CleanMel · Mục III-A, phương trình 5–7 · model/CleanMelTrainer\_mask.py · Hình: Nhóm 6, cặp ở trang trước])[
  #grid(columns:(1.05fr,1fr),gutter:14pt,
    [
      #set text(size:14pt)
      $ M(f,t) = min(sqrt(X_"mel" (f,t) slash Y_"mel" (f,t)), 1) $
      $ L_"MRM" = 1/(F_"mel" T) sum_f sum_t (hat(M)(f,t) - M(f,t))^2 $
      $ hat(Z)(f,t) = ln(max(hat(M)(f,t)^2 Y_"mel" (f,t), epsilon)) $
    ],[
      #set text(size:14pt)
      $X_"mel"$, $Y_"mel"$: công suất Mel của đích và bản thu. Căn bậc hai đổi tỷ lệ công suất sang biên độ. Chặn ở 1: chỉ giảm hoặc giữ. Sigmoid giữ $hat(M)$ trong (0, 1). Sai số bình phương tính trên mặt nạ. Bình phương $hat(M)$ để về công suất rồi lấy log.
    ])
  #grid(columns:(1.15fr,1fr),gutter:14pt,align:horizon,
    image("assets/sup-mask.png",width:100%,alt:"Log-Mel bản thu, mặt nạ đích và log-Mel đích của cùng câu."),
    [
      #set text(size:14pt)
      *Ví dụ:* $X = 4$, $Y = 16$ → $M = 0,5$ → $0,5^2 dot 16 = 4$. Nếu $X = 9 > Y = 4$, $M$ bị chặn ở 1 và ô giữ mức 4.       *Huấn luyện* cần bản sạch để tính $M$. *Suy luận* chỉ dùng $hat(M)$.       Mã cộng $10^(-10)$ vào mẫu số để tránh chia cho 0, khác ngưỡng log $epsilon = 10^(-5)$.
    ])
]
#method("plus","CleanMel+ thay phép chiếu trong một khung bằng Mamba toàn dải",[Audio-WestlakeU · Trang dự án CleanMel+ và README, kiểm tra 12/12/2026 · Kết quả do tác giả báo cáo])[
  #let view(mode) = box(width:232pt,height:96pt,{
    place(top+left,image("assets/cleanmel-case-raw-plot.png",width:232pt))
    let band(x,y,w,h,c) = place(top+left,dx:x,dy:y,rect(width:w,height:h,stroke:2pt+c,fill:c.transparentize(78%)))
    if mode==1 {band(2pt,66pt,228pt,10pt,rgb("#88dfff"))}
    else {for x in (if mode==2 {(106,)} else {(66,106,146)}) {band(x*1pt,2pt,12pt,92pt,rgb("#ffbf65"))}}
  })
  #grid(columns:(1fr,1fr,1fr),gutter:8pt,align:center,
    view(1),view(2),view(3),
    [Narrow-band: một dải qua thời gian],[Cross-band: mọi dải trong một khung],[CleanMel+: cấu trúc toàn dải qua thời gian])
  #small[Phổ minh họa của nhóm · Thời gian sang phải, dải Mel tăng lên trên.]

  CleanMel+ dùng *Mamba toàn dải* để theo dõi cấu trúc phổ toàn dải thay đổi theo thời gian, có thể chỉnh mức mở rộng chiều ẩn. Tác giả báo cáo PESQ và WER tốt hơn ở phần lớn điều kiện, nhưng không đều: REVERB thực xa 3,3 với L so với 3,6 với L+.

  #small[Chưa có bài toàn văn, mã huấn luyện hay checkpoint. Nhóm chưa chạy CleanMel+ và không suy ra nó khắc phục được chuyển động của người nói.]
]
#qa(3,<paper>,"vocos","Vocos tạo lại dạng sóng, đổi lại chi phí và sai lệch đặc trưng",[Shao và cộng sự (2025) · CleanMel, Bảng VIII (L-mask), IV, V và X])[
  #tab((1.6fr,1fr,1fr,1fr,1fr),numeric:true,size:15pt,pad:5pt,
    [Đầu vào ASR · Bảng VIII],[CHiME4 \ thực],[REVERB \ thực gần],[REVERB \ thực xa],[RealMAN \ tĩnh],
    [Mel trực tiếp],[7,7],[3,5],[3,6],[14,4],
    [Qua Vocos],[8,4],[3,4],[3,7],[15,7])
  #small[WER (%) tiếng Anh, CER (%) RealMAN. Bảng VIII đổi đường đưa Mel vào ASR; Bảng VI so các mô hình phục hồi khác nhau.]
  #tab((1.6fr,1fr,1fr,1fr,1fr),numeric:true,size:15pt,pad:5pt,
    [Ngoại tuyến],[Triệu tham số],[Tỷ FLOP/s],[PESQ \ CHiME4 giả lập],[DNSMOS \ CHiME4 thực],
    [SpatialNet-Mamba],[1,7],[35],[1,90],[2,94],
    [L-map + Vocos],[7,2 + 13,2],[128 + 3],[2,23],[3,36],
    [L-mask + Vocos],[7,2 + 13,2],[128 + 3],[2,35],[3,30])
  #small[FLOP/s đếm phép tính mỗi giây âm thanh, không đo độ trễ. PESQ so với bản chuẩn; DNSMOS dự đoán điểm nghe không cần bản chuẩn. Cả hai không đếm lỗi từ.]
]

// ---------- 4 · Thực nghiệm và thảo luận ----------
#let exp = qa.with(4,<setup>)
#exp("protocol","Nhóm cố định mẫu, bộ nhận dạng và cách chấm trước khi so",[Nhóm 6 · prep\_D.py, espnet\_asr\_D.py · 12 người ở tập phát triển, 28 người ở tập thử])[
  *Chọn trước khi nhận dạng.* Loại các câu đã dùng ở bước thăm dò. Với mỗi người, sắp các câu dài 4–10 giây theo mã rồi lấy đầu, giữa, cuối.

  *Sáu điều kiện trên cùng câu.* Hạt giống ngẫu nhiên cố định. Thêm mức −5 dB. Vang dùng RIR đo thực RWCP, căn theo đường đi thẳng.

  #lead[*ESPnet REVERB* nhận được Mel trực tiếp. Tìm kiếm chùm rộng 20, mô hình ngôn ngữ ký tự. *Whisper-large-v3* dùng 128 dải Mel, FFT 400, bước 160 mẫu, khác đầu ra CleanMel, nên chỉ nhận âm.]
  #small[Hai hệ dùng cùng bộ chuẩn hóa văn bản. 27 trong 84 câu ở điều kiện vang nhận RIR đo trong phòng tiêu âm (mã ane, dài 0,1 s), nên điều kiện này chỉ có vang nhẹ ở một phần mẫu.]
]
#exp("boot","Khoảng tin cậy lấy mẫu lại người nói, không lấy mẫu lại từng câu",[Nhóm 6 · motion/score.py · Phân phối thật của 10.000 lần lặp, hạt giống 0 · Vang và nhiễu 0 dB])[
  #grid(columns:(1fr,1.25fr),gutter:14pt,align:top,
    [
      #set text(size:14pt)
      #set par(leading:0.45em)
      + Có 28 người, mỗi người 3 câu.
      + Rút 28 người *có hoàn lại*; một người có thể xuất hiện nhiều lần.
      + Giữ mọi câu của người được rút, dùng *cùng danh sách* cho mọi đường xử lý và tốc độ.
      + Tính lại WER toàn tập: tổng lỗi chia tổng số từ.
      + Tính lại hiệu số cần so.
      + Lặp 10.000 lần.
      + Lấy phân vị 2,5% và 97,5%.
    ],[
      #image("assets/bootstrap-motion.png",width:100%)
      #text(size:14pt)[*Vì sao theo người?* Ba câu của cùng người có lỗi tương quan. \ *Vì sao ghép cặp?* Mọi đường xử lý dùng cùng câu, nên phần khác biệt do câu bị triệt tiêu.]
    ])
  #small[KTC mô tả độ dao động khi lấy mẫu lại 28 người này, trong mô phỏng đã chọn. Không có nghĩa 95% xác suất giá trị thật nằm trong khoảng. KTC chứa 0 không chứng minh hai cách tương đương.]
]
#qa(4,<results>,"full","WER đầy đủ của ba đường trên sáu điều kiện",[Nhóm 6 · Thang 0–100% · MS-SNSD là nhiễu môi trường · RWCP là RIR đo thực])[
  #let row(name,a,b,c,d,e) = (name,bar(a,c-raw),bar(b,c-mel),bar(c,c-voc),bar(d,c-raw),bar(e,c-voc))
  #tab((1.24fr,1fr,1fr,1fr,1fr,1fr),pad:5pt,size:15pt,
    [WER (%)],[ESPnet \ Gốc],[ESPnet \ Mel trực tiếp],[ESPnet \ Vocos],[Whisper \ Gốc],[Whisper \ Vocos],
    ..row([Sạch],"22,2","22,4","21,7","1,6","1,7"),
    ..row([Trắng · 0 dB],"76,2","45,5","45,8","10,0","15,9"),
    ..row([MS-SNSD · 10 dB],"42,6","22,9","23,5","2,0","1,5"),
    ..row([MS-SNSD · 0 dB],"72,2","35,2","36,2","12,0","10,0"),
    ..row([MS-SNSD · −5 dB],"97,0","49,0","51,0","22,7","23,4"),
    ..row([Vang RWCP],"23,7","22,2","22,8","1,5","1,5"))
  #small[ESPnet học trên miền khác LibriSpeech, sai 22,2% ngay với tiếng sạch. 80/84 câu dùng tệp nhiễu khác nhau giữa các mức SNR, nên không quy mọi thay đổi giữa các hàng cho riêng SNR. 27/84 câu ở hàng vang dùng RIR phòng tiêu âm.]
]
#qa(4,<results>,"diff","Hiệu số WER ghép cặp và KTC 95% cho mọi điều kiện",[Nhóm 6 · Điểm phần trăm · Mỗi cột trừ trong cùng một bộ nhận dạng · Hiệu tính trước khi làm tròn])[
  #tab((1.1fr,1.2fr,1.2fr,1.2fr),size:15pt,pad:8pt,
    [Điều kiện],[ESPnet \ Mel − gốc],[ESPnet \ Vocos − Mel],[Whisper \ Vocos − gốc],
    [Trắng 0 dB],[−30,7 [−34,7; −26,5]],[+0,3 [−2,8; +3,3]],[+5,9 [+2,6; +9,2]],
    [MS-SNSD 10 dB],[−19,6 [−24,1; −15,4]],[+0,5 [−0,7; +1,8]],[−0,5 [−1,3; +0,1]],
    [MS-SNSD 0 dB],[−37,0 [−43,8; −30,4]],[+1,1 [−0,4; +2,5]],[−1,9 [−7,1; +3,1]],
    [MS-SNSD −5 dB],[−48,0 [−54,9; −41,3]],[+2,0 [−0,3; +4,2]],[+0,7 [−5,7; +7,6]],
    [Vang RWCP],[−1,5 [−2,4; −0,5]],[+0,6 [−0,7; +2,1]],[0,0 [−0,5; +0,4]])
  #lead[Với ESPnet, cả năm KTC của Vocos − Mel đều chứa 0. Chưa đủ bằng chứng hai đường khác nhau, và cũng chưa chứng minh chúng tương đương.]
  #small[Ví dụ MS-SNSD 0 dB: 532 lỗi với Mel, 548 lỗi qua Vocos trên 1.513 từ, chênh 16 lỗi = 1,06 điểm.]
]
#qa(4,<ablation>,"ablci","WER của bốn checkpoint trên cùng câu",[Nhóm 6 · Ablation trên checkpoint phát hành · ESPnet, Mel trực tiếp · KTC 95% theo người nói])[
  #tab((1.1fr,1fr,1fr,1.3fr,1.3fr),size:15pt,pad:8pt,
    [WER (%)],[0 dB],[−5 dB],[− L-map, 0 dB],[− L-map, −5 dB],
    [Gốc],[72,2],[97,0],[+37,0 [+30,2; +43,8]],[+48,0 [+41,2; +54,9]],
    [L-map],[35,2],[49,0],[—],[—],
    [S-map],[38,4],[56,9],[+3,2 [+0,6; +5,7]],[+7,9 [+4,6; +11,4]],
    [L-mask],[34,8],[52,4],[−0,3 [−2,7; +1,8]],[+3,4 [+0,1; +6,9]],
    [S-mask],[37,5],[57,1],[+2,4 [−0,6; +4,9]],[+8,1 [+3,9; +12,7]])
  *Thứ tự map và mask* đảo giữa 0 dB và −5 dB ở bản L. Đây là quan sát trên ước lượng điểm, chưa phải bằng chứng về tương tác giữa SNR và mục tiêu học. S-mask − S-map: −0,9 [−3,8; +2,1] ở 0 dB và +0,2 [−3,2; +3,8] ở −5 dB.
  #small[Tác giả báo cáo mask tốt hơn một chút (Bảng VI), với ASR học trên tập thử của họ. Checkpoint trực tuyến dùng bước 256 mẫu, không khớp ESPnet, nên không đánh giá.]
]
#qa(4,<results>,"floor","Ngưỡng trước phép log làm mất chi tiết yếu",[CleanMel, Hình 1, CC BY 4.0 · Nhóm 6, chẩn đoán trên âm sạch · VBD: VoiceBank-DEMAND])[
  #split([
    #align(center)[#image("assets/cleanmel-fig1.png",width:86%,alt:"Cùng phổ với hai ngưỡng 10 mũ âm 10 và 10 mũ âm 5, vùng năng lượng thấp trở thành đồng màu.")]
    #small[Với công suất Mel $P$, lấy $ln(max(P, epsilon))$. Đổi $epsilon$ làm các ô yếu đổi màu.]
  ],[
    #tab((1.6fr,1fr,0.75fr),size:14pt,pad:6pt,numeric:true,
      [WER (%), âm sạch],[LibriSpeech],[VBD],
      [ESPnet gốc],[23,6],[18,7],
      [Mel CleanMel, $epsilon = 10^(-5)$],[23,2],[23,1],
      [Mel CleanMel, $epsilon = 10^(-10)$],[23,6],[18,7])
    #small[28 câu LibriSpeech, 24 câu VBD. Giữ STFT, bộ lọc Mel và mức đỉnh; chỉ đổi ngưỡng.]
    #tab((1.6fr,1fr,1fr),size:14pt,pad:5pt,numeric:true,
      [VBD, 48 cặp · ESPnet],[Gốc],[L-map],
      [Sạch],[20,6],[27,6],
      [Có nhiễu],[28,7],[25,1])
  ])
  #lead[Với ngưỡng 10⁻¹⁰, bản chép trùng từng từ với ESPnet gốc. VBD có khoảng lặng rất nhỏ: chạy L-map trên âm sạch làm WER tăng 7,0 điểm. VBD chỉ có hai người nói, chỉ mô tả mẫu hiện có.]
]
#qa(4,<results>,"cases","Phổ gần bản sạch hơn vẫn có thể cho thêm lỗi từ",[Nhóm 6 · Demo B · Hai ví dụ ESPnet · Sai số đặc trưng xét sau khi trừ trung bình theo dải])[
  #split(spec("direct","Máy điều hòa · Mel phục hồi"),[
    *Câu 5683-32865-0004* \
    ESPnet sai 8 trên 16 từ với âm gốc, còn 4 lỗi với Mel hoặc qua Vocos.

    *Câu 7176-92135-0005 có vang* \
    Sai số tuyệt đối trung bình của log-Mel giảm khoảng 4%, nhưng số lỗi từ tăng từ 3 lên 7 với Mel trực tiếp.
  ])
  #lead[Trên 84 câu MS-SNSD 0 dB, sai số log-Mel trung bình so với bản sạch giảm từ 1,738 xuống 0,645 (thang log tự nhiên). Qua Vocos rồi trích lại: 0,725.]
  #small[Bản sạch chỉ dùng để chẩn đoán. Chỉ số phổ lấy trung bình nhiều ô; WER đếm lỗi rời rạc sau giải mã. Demo: `pixi run --offline --as-is demo`.]
]
#qa(4,<motion>,"rirsim","Quỹ đạo tròn giữ khoảng cách nguồn đến micro",[Nhóm 6 · spikes/cleanmel\_motion.py, motion/prep.py · RIR gồm âm đi thẳng, phản xạ sớm và đuôi vang muộn])[
  #split([
    #align(center)[#motion-geometry(k:39pt)]
    #small[Phòng 6 × 5 × 3,2 m. Nguồn và micro cao 1,4 m. Cung đậm: quãng đường ở 0,5 m/s trong 6,1 giây.]
  ],[
    *Đường thẳng* luôn dài 1,5 m, căn về mốc của lời gốc để không lẫn ảnh hưởng của khoảng cách.

    *Sáu phản xạ sớm* từ bốn tường, sàn, trần đổi độ trễ và biên độ tương đối. Tổng bình phương hệ số phản xạ giữ nguyên.

    *Đuôi vang* dùng chung từ 40 ms. RT60 danh định 0,45 s: thời gian để năng lượng vang giảm 60 dB.
  ],left:0.7fr)
]
#let motion = qa.with(4,<gain>)
#motion("forest","Mức giảm và chênh lệch so với lúc đứng yên, kèm KTC 95%",[Nhóm 6 · KTC 95% theo người nói, 10.000 lần lấy mẫu ghép cặp · Chưa hiệu chỉnh cho nhiều phép so sánh])[
  #tab((1.2fr,0.6fr,1.5fr,1.6fr),numeric:true,size:14pt,pad:5pt,
    [Điều kiện],[m/s],[Mức giảm WER],[Chênh lệch so với đứng yên],
    [Chỉ vang],[0],[12,36 [9,57; 15,22]],[—],
    [Chỉ vang],[0,5],[11,43 [8,96; 14,08]],[−0,93 [−2,93; +1,14]],
    [Chỉ vang],[1,5],[11,10 [8,36; 13,84]],[−1,26 [−3,41; +0,88]],
    [Vang + 0 dB],[0],[50,83 [45,37; 56,20]],[—],
    [Vang + 0 dB],[0,5],[43,75 [37,89; 49,40]],[−7,07 [−10,30; −3,88]],
    [Vang + 0 dB],[1,5],[47,06 [40,77; 53,11]],[−3,77 [−7,51; +0,06]])
  #align(center)[
    #forest((
      ([Chỉ vang · 0,5 m/s], -0.93, -2.93, 1.14, ink2, []),
      ([Chỉ vang · 1,5 m/s], -1.26, -3.41, 0.88, ink2, []),
      ([Vang + 0 dB · 0,5 m/s], -7.07, -10.30, -3.88, accent, []),
      ([Vang + 0 dB · 1,5 m/s], -3.77, -7.51, 0.06, ink2, []),
    ), -11, 3, (-10,-5,0),lw:185pt,pw:300pt,nw:10pt,rh:24pt)
  ]
  #small[Giá trị âm: CleanMel giúp ít hơn khi di chuyển. Chưa kiểm định trực tiếp 0,5 với 1,5 m/s; ba tốc độ chưa đủ để xác lập xu hướng.]
]
#motion("parts","7,07 điểm tương ứng khoảng 107 lỗi từ trên 1.513 từ",[Nhóm 6 · Vang và nhiễu 0 dB · Đếm từ perutt.jsonl · Cùng người, câu, đoạn nhiễu và mức nhiễu])[
  #tab((1.5fr,1fr,1fr,1fr),numeric:true,pad:8pt,size:16pt,
    [Trên 1.513 từ],[Đứng yên],[0,5 m/s],[Thay đổi],
    [#raw[Lỗi với âm gốc]],[1.396 (92,27%)],[1.352 (89,36%)],[−44 (−2,91 điểm)],
    [#green[Lỗi với Mel trực tiếp]],[627 (41,44%)],[690 (45,60%)],[+63 (+4,16 điểm)],
    [Số lỗi giảm nhờ CleanMel],[769],[662],[−107])
  $ (769 - 662) / 1513 times 100 approx 7,07 "điểm phần trăm" $
  #lead[*Cả hai nhánh cùng thay đổi.* Phản xạ khác làm đầu vào của ASR gốc thay đổi, và nhánh gốc sai ít hơn. Nhóm chưa biết vì sao. Không quy chênh lệch cho Mamba hay cross-band.]
]
#qa(4,<end>,"limits","Mô phỏng còn cách bản thu chuyển động thực bao xa?",[Nhóm 6 · Kiểm tra âm học · Yang và cộng sự, RealMAN, NeurIPS 2024, Hình 1 và 4])[
  *Tỷ số âm đi thẳng trên âm vang (DRR)* so năng lượng phần đi thẳng với phần phản xạ, tính bằng dB. Các phản xạ giao thoa nên DRR đo trên lời vẫn có thể khác dù khoảng cách giữ nguyên.

  #lead[Trong cùng câu, độ chênh DRR lớn nhất giữa các tốc độ có trung vị 0,31 dB và tối đa 1,17 dB. Nhóm chỉ đổi phản xạ bậc một trong một phòng.]

  *Ngoài thực tế*, khoảng cách, hướng phát, phản xạ bậc cao và đuôi vang đều có thể đổi. RealMAN ghi loa di chuyển trong cảnh thực, có thể dùng để kiểm tra.

  #small[Chưa thử trên bản thu chuyển động thực hay ASR thứ hai. Cột RealMAN trong Bảng VI chỉ xét nguồn đứng yên. Chưa thử CleanMel+ với người nói di chuyển.]
]
