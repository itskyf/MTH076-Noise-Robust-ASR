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
    #text(size: 13pt)[#gold[Nhóm 6   /   MTH076] #h(9pt) #if s>0 [#s   ·   ]#sections.at(s) #h(1fr) #if back != none [#go(back)[‹ Bài nói] #h(12pt)]#if id=="index" {go(<end>)[Kết luận]} else {go(<index>)[Tra cứu]} #h(12pt) #context here().page()]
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
#p(0,"agenda","Nhận dạng tiếng nói trong điều kiện nhiễu",[ASR · Automatic Speech Recognition · Nhận dạng tiếng nói tự động],go(<end>)[Kết luận])[
  #for (i, dest) in ((<sound>,[Micro thu được gì?]),(<pipeline>,[Can thiệp ở đâu?]),(<paths>,[CleanMel phục hồi gì?]),(<setup>,[Khi người nói di chuyển])).enumerate() [
    #v(8pt)
    #grid(columns:(55pt,1fr,295pt),align:horizon,
      text(size:23pt, gold[0#(i+1)]), text(size:22pt, link(dest.first(),bold(sections.at(i+1)))),text(size:17pt,fill:ink2,dest.last()))
    #v(8pt)
  ]
]

#p(1,"sound","Cùng một câu, micro thu được gì?",[Nhóm 6 · LibriSpeech 121-121726-0000 · Cùng thang màu, vùng sáng có biên độ lớn hơn.],go(<snr>)[SNR và dB])[
  #split(image("../assets/acoustic-conditions.png",width:100%,alt:"Cùng câu đọc ở bốn điều kiện, thời gian từ trái sang phải, tần số tăng từ dưới lên."),[
    *Tạp âm* che lấp những âm yếu, khiến máy dễ bỏ sót từ.

    *Vang* kéo đuôi âm trước sang âm sau, làm mờ ranh giới âm.

    *Nói chồng* thêm lời của người khác. Máy có thể chép đúng từ nhưng nhầm người.
  ], left:1.85fr)
  #small[SNR là tỷ số công suất lời nói trên công suất tạp âm. SIR so lời đích với lời xen vào. Ở 0 dB, hai bên có công suất trung bình bằng nhau trên đoạn đo.]
]

#p(1,"room","Vì sao âm trước còn vang khi âm sau đã tới?",[Mô hình một người nói · CleanMel, Shao và cộng sự (2025), mục II, phương trình 1],go(<ctf>)[Từ tích chập đến phổ])[
  #split([
    #align(center)[#motion-geometry(k:31pt,moving:false)]
    #small[$ y = s ast h + n $
    $s$, $n$, $y$ là biên độ số của lời, tạp âm và bản thu. $h$ là RIR, $ast$ là tích chập.]
  ],[
    Micro nhận âm trực tiếp và các bản phản xạ đến trễ, yếu hơn.

    *Đáp ứng xung của phòng (RIR)* mô tả các đường truyền ấy khi nguồn phát một xung.

    #lead[Khi hệ tuyến tính và bất biến theo thời gian, mỗi mẫu tạo cùng một đáp ứng, dịch theo thời gian và nhân với biên độ mẫu. Cộng lại là *tích chập*.]
  ],left:0.71fr)
  #v(5pt)
  #small[Ở micro, tạp âm và tiếng của nguồn khác cộng vào tín hiệu đã truyền qua phòng.]
]

#p(2,"pipeline","Từ micro đến bản chép, có thể can thiệp ở đâu?",[Nhóm 6 tổng hợp · SSA (Self-Speaker Adaptation) dùng thông tin của người nói đích.], [#go(<multi>)[Nhiều người nói]   ·   #go(<oa>)[OA]])[
  #let node(a,b) = [
    #align(center)[#bold(a) #v(10pt) #text(size:15pt,fill:ink2,b)]
  ]
  #grid(columns:(1fr,30pt,1fr,30pt,1fr,30pt,1fr),align:top+center,
    node([Âm từ micro],[Phục hồi dạng sóng hoặc phổ phức. Có thể trộn lại âm gốc.]),[→],
    node([Đặc trưng],[Phục hồi phổ Mel trước khi giải mã]),[→],
    node([Mô hình ASR],[Thích nghi với miền âm thanh mới]),[→],
    node([Bản chép],[Sửa lỗi dựa trên các câu ứng viên]))
  #v(8pt)
  #line(length:100%,stroke:thin)
  *Khi huấn luyện* #h(8pt) Whisper học từ dữ liệu đa dạng. HuBERT-VIC học cách biểu diễn cùng một câu sao cho ít bị ảnh hưởng bởi nhiễu.

  *Nếu có nhiều người nói* #h(8pt) PixIT tách tiếng và xác định ai nói lúc nào. SSA dùng thông tin hoạt động của người nói để hướng dẫn ASR.
]

#p(2,"compare","Vì sao nhóm chọn phục hồi đặc trưng?",[OA (Observation Addition) trộn lại âm gốc. Conf-OA chọn tỷ lệ theo độ tin cậy.],[#go(<survey>)[Khảo sát] · #go(<vic>)[HuBERT-VIC]])[
  #tab((1.1fr,1.15fr,1fr),size:15pt,
    [Cách làm],[Lợi thế],[Giới hạn],
    [Huấn luyện · Whisper],[Học nhiều điều kiện âm học],[Tốn dữ liệu và tính toán],
    [Phục hồi âm · Demucs],[Nghe được, dễ nối với ASR],[Có thể làm mất âm yếu],
    [Trộn âm · OA / Conf-OA],[Bổ sung lại một phần âm gốc],[Đưa cả nhiễu trở lại],
    [#green[Phục hồi Mel · CleanMel]],[Giữ ASR, đo sai số phổ và lỗi từ],[Phải khớp đầu vào ASR],
    [Thích nghi · DSUTA],[Dùng tiếng mới chưa gán nhãn],[Có thể lệch khi đổi miền],
    [Sửa câu · RobustGER],[Tận dụng ngữ cảnh ngôn ngữ],[Có thể sửa sai từ đúng])
  #lead[Nhóm xét *một kênh thu, một người nói đích*, có tạp âm hoặc vang. Với ASR dùng phổ Mel, nhóm có thể đưa phổ phục hồi thẳng vào mô hình.]
]

#let spec(file,title) = align(center)[
  #text(size:16pt,weight:"bold",title)
  #v(5pt)
  #image("assets/mel_"+file+".png",width:100%,alt:title)
]
#p(3,"paths","Phục hồi dạng sóng hay đặc trưng cho ASR?",[Demo B · LibriSpeech 5683-32865-0004, tiếng máy điều hòa · Màu sáng hơn ứng với công suất lớn hơn.],go(<se>)[Sai lệch sau SE])[
  #grid(columns:(1fr,1fr,1fr),gutter:8pt,
    spec("raw","Bản thu nhiễu"),spec("direct","CleanMel phục hồi"),spec("clean","Bản sạch tham chiếu"))
  #bold([Dạng sóng],color:c-enh) #h(14pt) Bản thu → tăng cường tiếng nói → âm → trích đặc trưng → ASR

  #green[CleanMel] #h(25pt) Bản thu → phổ phức → CleanMel → log-Mel → ASR tương thích
  #small[Phổ phức lấy từ biến đổi Fourier thời gian ngắn (STFT). Log-Mel biểu diễn công suất theo dải Mel trên thang logarit. SE (Speech Enhancement) giúp giảm tạp âm hoặc khử vang.]
]

#p(3,"arch","CleanMel học phổ của âm truyền thẳng đến micro",[Shao và cộng sự (2025) · CleanMel, trích Hình 2a · CC BY 4.0],[#go(<shape>)[Kích thước] · #go(<reverse>)[Mamba hai chiều] · #go(<target>)[Hàm mất mát]])[
  #align(center)[#image("assets/cleanmel-fig2a.png", width:630pt,alt:"Phổ phức qua các khối cross-band và narrow-band, bộ lọc Mel rồi lớp chiếu đầu ra.")]
  #split([
    #bold([Cross-band],color:c-enh) nối các dải trong cùng một khung để nhận ra cấu trúc phổ.
  ],[
    #bold([Narrow-band],color:c-raw) theo dõi từng dải qua nhiều khung để khai thác dấu vết của vang.
  ])
  #small[L-map học bằng cách giảm sai số tuyệt đối trung bình trên log-Mel. F và $F_"mel"$ đếm ô tần số và dải Mel, T đếm khung, H là số chiều ẩn, L là số lần lặp cặp khối trên Mel.]
]

#p(3,"paper","Phục hồi âm có thể làm tăng hoặc giảm lỗi từ",[CleanMel (2025) · Bảng VI, trích 3 cột · So trong từng cột vì bộ nhận dạng khác nhau.],[#go(<vocos>)[Bảng VIII] · #go(<cost>)[Chi phí]])[
  #small[Kết quả tác giả công bố · Tỷ lệ lỗi từ (WER) hoặc ký tự (CER) càng thấp càng tốt.]
  #tab((1.28fr,1fr,1fr,1fr),numeric:true,pad:5pt,
    [Phương pháp],[CHiME4 thực \ WER (%)],[REVERB xa, thực \ WER (%)],[RealMAN tĩnh \ CER (%)],
    [Chưa xử lý],[13,1],[6,3],[20,1],
    [FullSubNet],[*17,3*],[*6,0*],[22,0],
    [SpatialNet-Mamba],[13,7],[4,9],[16,5],
    [CleanMel-S-map],[9,8],[4,5],[16,7],
    [CleanMel-S-mask],[9,3],[4,3],[16,5],
    [CleanMel-L-map],[8,1],[#green[3,3]],[14,9],
    [CleanMel-L-mask],[#green[7,7]],[3,6],[#green[14,4]])
  #small[SpatialNet-Mamba xử lý trên trục tần số tuyến tính. L-map có WER thấp hơn hệ này ở cả hai tập Anh. Số tham số và đầu ra cũng thay đổi, nên chưa tách được tác động riêng của Mel.]
]

#let raw = bold.with(color:c-raw)
#let voc = bold.with(color:c-voc)
#p(4,"setup","Nhóm đưa cùng một câu qua ba đường nhận dạng",[Nhóm 6 · LibriSpeech test-clean · Dữ liệu tự tạo theo Speech Robust Bench, có điều chỉnh.],[#go(<mix>)[Pha nhiễu] · #go(<protocol>)[Chọn mẫu] · #go(<unc>)[Thống kê]])[
  *84 câu tiếng Anh*  ·  28 người × 3 câu  ·  1.513 từ tham chiếu mỗi điều kiện
  #tab((0.75fr,2fr,1.15fr),size:16pt,pad:10pt,
    [Đầu vào],[Cách xử lý],[Bộ nhận dạng],
    [#raw[Gốc]],[Dạng sóng → bộ trích đặc trưng gốc],[ESPnet, Whisper],
    [#green[Mel trực tiếp]],[CleanMel → log-Mel],[ESPnet],
    [#voc[Vocos]],[CleanMel → Vocos → âm → trích đặc trưng],[ESPnet, Whisper])
  *CleanMel L-map ngoại tuyến* · ESPnet REVERB Transformer có mô hình ngôn ngữ ký tự. Whisper-large-v3 chỉ nhận âm trong thử nghiệm này.

  #small[Nhóm lấy tổng số lỗi chia cho tổng số từ chuẩn để tính WER. Khoảng tin cậy (KTC) 95% lấy từ 10.000 lần lấy mẫu lại theo người nói, ghép cặp giữa các đường xử lý.]
]

#p(4,"results","Với nhiễu trắng, Whisper sai nhiều hơn sau khi qua Vocos",[Nhóm 6 · Thang 0–100% · MS-SNSD là nhiễu môi trường. RWCP là nguồn RIR đo thực.],[#go(<diff>)[KTC] · #go(<floor>)[Ngưỡng log] · #go(<cases>)[Demo]])[
  #let row(name,a,b,c,d,e) = (name,bar(a,c-raw),bar(b,c-mel),bar(c,c-voc),bar(d,c-raw),bar(e,c-voc))
  #tab((1.24fr,1fr,1fr,1fr,1fr,1fr),pad:5pt,size:15pt,
    [WER (%)],[ESPnet \ Gốc],[ESPnet \ Mel trực tiếp],[ESPnet \ Vocos],[Whisper \ Gốc],[Whisper \ Vocos],
    ..row([Sạch],"22,2","22,4","21,7","1,6","1,7"),
    ..row([Trắng · 0 dB],"76,2","45,5","45,8","10,0","15,9"),
    ..row([MS-SNSD · 10 dB],"42,6","22,9","23,5","2,0","1,5"),
    ..row([*MS-SNSD · 0 dB*],"72,2","35,2","36,2","12,0","10,0"),
    ..row([MS-SNSD · −5 dB],"97,0","49,0","51,0","22,7","23,4"),
    ..row([Vang RWCP],"23,7","22,2","22,8","1,5","1,5"))
  #text(size:16pt)[Môi trường 0 dB · ESPnet giảm #green[37,0 điểm phần trăm] với Mel, KTC 95% [30,4; 43,8]. \ Trắng 0 dB · Whisper tăng #voc[5,9 điểm] qua Vocos, KTC 95% [+2,6; +9,2].]
  #small[ESPnet học trên miền khác LibriSpeech và sai 22,2% ngay với tiếng sạch. Tệp nhiễu thay đổi giữa các mức SNR.]
]

#p(4,"ablation","Bản lớn giảm lỗi với cả hai mục tiêu học",[Ablation · Nhóm 6 · Cùng 84 câu, cùng ESPnet, Mel trực tiếp · S nhỏ, L lớn · MS-SNSD],go(<ablci>)[Chênh lệch ghép cặp])[
  #split([
    #tab((1.2fr,1fr,1fr),numeric:true,pad:10pt,
      [WER (%)],[0 dB],[−5 dB],
      [S-map],[38,4],[56,9],
      [L-map],[35,2],[#green[49,0]],
      [S-mask],[37,5],[57,1],
      [L-mask],[#green[34,8]],[52,4])
  ],[
    *Giữ mục tiêu dự đoán log-Mel* \
    Ở −5 dB, S-map sai nhiều hơn L-map #green[7,9 điểm phần trăm] (KTC 95% từ 4,6 đến 11,4).

    *Giữ kích thước L* \
    Dự đoán hệ số lọc (mask) cho WER thấp hơn một chút ở 0 dB. Thứ tự đảo lại ở −5 dB.
  ])
  #lead[Nhóm so sánh bốn bộ trọng số tác giả đã phát hành. Chưa huấn luyện lại để đo đóng góp riêng của từng khối.]
]

#p(4,"motion","Khi người nói di chuyển, đường phản xạ thay đổi",[Nhóm 6 · CleanMel, mục II · ESPnet, L-map ngoại tuyến · Cung đậm minh họa chuyển động 0,5 m/s.],go(<rir>)[Thông số phòng])[
  #split([
    #align(center)[#motion-geometry(k:43pt)]
    #small[Nhìn từ trên xuống · Bán kính 1,5 m. Nét đứt minh họa hai đường phản xạ.]
  ],[
    CleanMel xét *người nói đứng yên*. Nếu phòng và micro cũng cố định, đáp ứng xung không đổi theo thời gian.

    #green[Nhóm cho nguồn âm đi theo vòng tròn.] \
    Sáu phản xạ bậc một đổi theo vị trí. Độ trễ đường thẳng và đuôi vang muộn giữ nguyên.

    *0  ·  0,5  ·  1,5 m/s* \
    Mỗi tốc độ có hai trường hợp, chỉ vang hoặc thêm cùng mẫu nhiễu ở 0 dB.
  ],left:0.72fr)
  #small[84 câu × 3 tốc độ × 2 điều kiện = 504 bản thu mô phỏng. Mỗi bản được nhận dạng trước và sau CleanMel.]
]

#p(4,"gain","CleanMel giảm WER ở cả sáu điều kiện mô phỏng",[Nhóm 6 · ESPnet · Lấy WER gốc trừ WER Mel trực tiếp trước khi làm tròn.],[#go(<motiondata>)[WER] · #go(<forest>)[KTC] · #go(<parts>)[Phân tích]])[
  #let gains(speed,a,b) = (speed,bar(a,c-mel,max:55,w:185pt),bar(b,c-mel,max:55,w:185pt))
  #small[Mức giảm WER sau khi phục hồi Mel trực tiếp, tính bằng điểm phần trăm.]
  #tab((1fr,2fr,2fr),pad:11pt,
    [Tốc độ],[Chỉ vang],[Vang và nhiễu 0 dB],
    ..gains([Đứng yên],"12,36","50,83"),
    ..gains([0,5 m/s],"11,43","43,75"),
    ..gains([1,5 m/s],"11,10","47,06"))
  #lead[Khi có nhiễu, ở *0,5 m/s* mức cải thiện nhỏ hơn lúc đứng yên *7,07 điểm*. KTC 95% của chênh lệch từ −10,30 đến −3,88 điểm.]
  #small[Ở 1,5 m/s, KTC từ −7,51 đến +0,06 điểm, vẫn chứa 0. Các khoảng chưa hiệu chỉnh cho nhiều phép so sánh.]
]

#p(4,"end","Khi nào nên đưa phổ Mel thẳng vào ASR?",[Nhóm 6 · Kết quả trên LibriSpeech và một phòng mô phỏng · Demo tiếng Việt ở tab A.],[#go(<vi>)[Tiếng Việt] · #go(<limits>)[Giới hạn] · #go(<plus>)[CleanMel+]])[
  #grid(columns:(190pt,1fr),gutter:20pt,align:horizon,
    green[ESPnet],[Với nhiễu môi trường 0 dB, Mel trực tiếp giảm lỗi so với âm gốc. So với Vocos, chênh lệch chưa rõ.],
    bold([Whisper],color:c-voc),[Tái tạo âm qua Vocos làm tăng lỗi trên nhiễu trắng. Cần thử trên chính bộ nhận dạng sẽ dùng.],
    gold[Người nói di chuyển],[CleanMel vẫn giúp trong mô phỏng. Nhóm chưa thấy mức cải thiện giảm đều theo tốc độ.])
  #lead[Thử nghiệm chuyển động chỉ thay đổi phản xạ sớm trong một phòng. Cần kiểm tra thêm trên bản thu thực và với bộ nhận dạng khác.]
]

#let topics = (
  (("sampling","Lấy mẫu"),("stft","STFT và pha"),("mel","Thang Mel"),("ctf","Vang và tích chập"),("snr","SNR và dB"),("mix","Cách pha nhiễu")),
  (("survey","Whisper, Cohere"),("vic","HuBERT-VIC"),("adapt","Thích nghi, sửa câu"),("se","Phục hồi âm"),("oa","Trộn dạng sóng"),("weight","Trọng số OA"),("oares","Kết quả OA"),("multi","PixIT và SSA"),("vi","Tiếng Việt")),
  (("shape","Kiến trúc"),("cross","Hai trục của phổ"),("mamba","Trạng thái Mamba"),("reverse","Hai chiều thời gian"),("target","Mapping, masking"),("train","Dữ liệu và chuẩn hóa"),("plus","CleanMel+"),("vocos","Tái tạo âm"),("cost","Chi phí và chất lượng")),
  (("protocol","Chọn mẫu, ASR"),("unc","WER và bootstrap"),("diff","Hiệu số WER"),("ablci","Ablation"),("floor","Ngưỡng log"),("cases","Sai số phổ, demo"),("rir","Mô phỏng phòng"),("motiondata","WER khi di chuyển"),("forest","Khoảng tin cậy"),("parts","Phân rã mức giảm"),("limits","So với RealMAN"),("vbd","VoiceBank-DEMAND")),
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
#let dsp = qa.with(1,<sound>)
#dsp("sampling","16 kHz cho phép biểu diễn dải tần nào?",[CleanMel · Mục IV · Cấu hình ngoại tuyến của nhóm])[
  #tab((1fr,1fr,2.4fr),pad:10pt,
    [Tham số],[Giá trị],[Ý nghĩa],
    [Tần số lấy mẫu],[16.000 Hz],[Mỗi giây có 16.000 mẫu biên độ.],
    [Tần số Nyquist],[8.000 Hz],[Bằng nửa tần số lấy mẫu.],
    [Cửa sổ Hann],[512 mẫu],[Quan sát 32 ms, giảm gián đoạn ở hai mép.],
    [Bước trượt],[128 mẫu],[Cứ 8 ms tính một khung mới.],
    [Độ dài FFT],[512 điểm],[Lưới tần số cách nhau 31,25 Hz.])
  #lead[Nếu thiếu lọc chống chồng phổ trước khi lấy mẫu, một âm 10 kHz có thể xuất hiện như âm 6 kHz. Đây là hiện tượng aliasing.]
]
#dsp("stft","Vì sao FFT 512 điểm chỉ giữ 257 hệ số?",[CleanMel · Mục III-B và IV · STFT của tín hiệu thực])[
  *Biến đổi Fourier* phân tích tín hiệu thành các thành phần dao động. STFT lặp phép biến đổi trên cửa sổ trượt để theo dõi phổ theo thời gian. FFT là thuật toán tính biến đổi Fourier rời rạc nhanh.

  #lead[Ở mỗi khung, tín hiệu thực cho phổ đối xứng liên hợp. Giữ hệ số một chiều ở 0 Hz, 255 hệ số dương ở giữa và hệ số Nyquist tại 8 kHz là đủ.]

  *Mỗi hệ số phức* có phần thực và phần ảo. Độ lớn cho biết biên độ theo quy ước FFT. Góc là pha, cho biết vị trí trong chu kỳ. Bình phương độ lớn cho phổ công suất theo cùng quy ước.

  #small[Độ dài cửa sổ chi phối khả năng phân biệt hai tần số gần nhau. Tăng độ dài FFT bằng đệm số 0 chỉ làm lưới dày hơn. Tần số cơ bản của giọng phụ thuộc chu kỳ rung dây thanh.]
]
#dsp("mel","Phổ Mel giữ lại thông tin gì?",[Shao và cộng sự (2025) · CleanMel, mục III-A và Hình 2a])[
  #split(spec("clean","Phổ log-Mel của câu sạch"),[
    *Từ 257 ô tần số đến 80 dải Mel* \
    Các bộ lọc tam giác chồng lấn cộng có trọng số công suất lân cận. Dải ở tần số cao thường rộng hơn.

    *Từ công suất đến logarit* \
    Lấy log tự nhiên để nén khoảng biến thiên. Hai mức cùng tỷ lệ sẽ cách nhau như nhau khi đều trên ngưỡng.
  ])
  #lead[Đặc trưng đích không lưu pha tường minh. Bên trong CleanMel, bộ lọc Mel tác động lên đặc trưng ẩn đã học từ phổ phức, trước khi mạng dự đoán log-Mel.]
]
#qa(1,<room>,"ctf","Vì sao xử lý vang theo từng dải tần?",[CleanMel · Mục II, phương trình 1–2 · Viết lại cho một nguồn, ký hiệu rời rạc])[
  $ y[n] = sum_k h[k] s[n-k] + e[n] $
  $n$ là chỉ số mẫu, $k$ là độ trễ tính bằng mẫu. $s$, $e$, $y$ lần lượt là biên độ số của lời nguồn, tạp âm tại micro và bản thu. $h[k]$ là hệ số đáp ứng xung ở độ trễ $k$.

  *Ví dụ* Với đường thẳng có hệ số 1 và một phản xạ trễ 160 mẫu có hệ số 0,3, mỗi mẫu lời đến hai lần, cách nhau 10 ms ở 16 kHz.

  #lead[Xấp xỉ hàm truyền tích chập (CTF) thay tích chập trên mẫu bằng tích chập dọc thời gian ở từng ô tần số STFT. Các khung trước có thể góp vào khung hiện tại.]
  #small[Đây là động cơ của khối narrow-band. Mạng dự đoán đặc trưng của phần âm truyền thẳng, không xuất RIR hay bộ lọc nghịch đảo.]
]
#dsp("snr","0 dB có nghĩa là hai công suất bằng nhau",[Nhóm 6 · Đo trên cả câu, cùng thang biên độ số · Chỉ xét hai thành phần khác 0])[
  $ "RMS"(x) = sqrt(1/N sum_(t=0)^(N-1) x[t]^2) $
  Với $N$ mẫu, $x[t]$ là biên độ ở mẫu $t$. Bình phương rồi lấy trung bình cho công suất tương đối $P_x$ (biên độ số bình phương). Lấy căn cho biên độ hiệu dụng RMS, cùng đơn vị với $x$.

  $ "SNR"_"dB" = 10 log_10(P_s / P_n) = 20 log_10("RMS"(s) / "RMS"(n)) $
  $s$ là phần lời, $n$ là tạp âm. Tỷ số tín hiệu trên nhiễu (SNR) dùng decibel (dB) để nén dải tỷ số rộng. Hệ số 20 xuất phát từ bình phương RMS.

  #lead[0 dB trên cả câu vẫn có thể che một phụ âm yếu. Nhiễu cùng công suất nhưng khác phổ hoặc thời điểm sẽ che những phần khác nhau.]
]
#qa(1,<setup>,"mix","Nhóm đặt mức nhiễu trước khi giới hạn đỉnh",[Nhóm 6 · prep_D.py và motion/prep.py · Mỗi câu dùng một hệ số cho toàn bộ mẫu])[
  $ y = s + alpha n quad quad alpha = "RMS"(s) / ("RMS"(n) 10^(r/20)) $
  $s$, $n$ và $y$ là các chuỗi biên độ số của lời, nhiễu và tổng. Hệ số $alpha$ không có đơn vị, đưa tỷ số RMS về mức ứng với SNR đích $r$ (dB).

  #tab((1fr,3fr),size:15pt,pad:5pt,
    [Điều kiện],[Cách chuẩn bị],
    [MS-SNSD],[Lời sạch. Cắt nhiễu từ đầu tệp, lặp nếu thiếu. Đo RMS trên đoạn đã khớp độ dài.],
    [Trắng Gaussian],[Lời sạch. Dùng nhiễu chuẩn có phương sai 1, không đo lại RMS từng đoạn. 0 dB là mức danh định.],
    [Chuyển động],[Đưa RMS của lời có vang và của nhiễu về cùng RMS lời sạch. Đo lại SNR giữa lời có vang và nhiễu.])
  #small[Nếu đỉnh vượt 0,95, giảm đều biên độ cả hỗn hợp. Phép thử chính xét từng bản. Mô phỏng dùng một hệ số chung cho sáu bản của mỗi câu.]
]

#let survey = qa.with(2,<pipeline>)
#survey("survey","Chép đúng từ và đặt đúng mốc thời gian là hai phép đo",[Radford và cộng sự · ICML 2023, Hình 5 · Mack và cộng sự · Cohere Transcribe 2.0, Bảng 3, 17 và Hình 8])[
  *Whisper gốc* học từ 680.000 giờ âm thanh ghép với văn bản. Có thể dùng ngay trên miền mới mà không huấn luyện riêng cho từng loại nhiễu.

  #lead[Trên LibriSpeech test-clean, tác giả thêm nhiễu trắng hoặc tiếng quán. WER tăng khi nhiễu mạnh, với hai đường biến thiên khác nhau. Con số 680.000 giờ thuộc bài gốc, không mô tả riêng large-v3.]

  *Cohere Transcribe 2.0* dùng bộ mã hóa FastConformer. WER trung bình trên Far-field ASR Leaderboard là 8,13%. Thử nghiệm mốc thời gian đo độ lệch khi căn từ vào âm thanh, kể cả khi có vang.

  #small[Hai nghiên cứu dùng tập thử khác nhau. Kết quả của cả hệ thống chưa tách riêng tác động của quy mô dữ liệu.]
]
#survey("vic","HuBERT-VIC học cách giữ thông tin lời nói trong nhiễu",[Ahn và cộng sự · Interspeech 2025 · Hình 1 và Bảng 1])[
  #split(lead[Âm sạch → mô hình thầy cố định \ Biểu diễn làm mốc],lead[Cùng câu có nhiễu → mô hình trò \ Cập nhật khi huấn luyện])
  #tab((1fr,3fr),pad:9pt,
    [Thành phần],[Tác dụng khi học biểu diễn],
    [Invariance],[Kéo biểu diễn của trò về gần biểu diễn của thầy.],
    [Variance],[Giữ độ phân tán ở từng chiều để đầu ra không co về hằng số.],
    [Covariance],[Phạt hiệp phương sai ngoài đường chéo để các chiều ít lặp thông tin.])
  #small[Ba ràng buộc bổ sung cho dự đoán phần bị che. Với nhiễu MUSAN ở 0–15 dB, WER trung bình trên test-clean là 5,6% và trên test-other là 15,1%. Phải huấn luyện mô hình trò.]
]
#survey("adapt","Thích nghi mô hình hay sửa bản chép?",[Lin và cộng sự · EMNLP 2024, DSUTA · Hu và cộng sự · ICLR 2024, RobustGER])[
  #tab((1fr,1.5fr,1.5fr),pad:10pt,
    [Điểm so sánh],[DSUTA],[RobustGER],
    [Dữ liệu],[Âm mới chưa có nhãn],[Danh sách câu ASR đề xuất],
    [Cách làm],[Cập nhật nhanh theo câu và tích lũy thông tin qua nhiều câu.],[Dùng khác biệt giữa các câu để hướng dẫn mô hình ngôn ngữ sửa lỗi.],
    [Ưu điểm],[Tận dụng môi trường mới mà không cần bản chép chuẩn.],[Dùng ngữ cảnh để phân biệt các từ dễ nhầm.],
    [Giới hạn],[Sai lệch có thể tích lũy. Cần phát hiện đổi miền để đặt lại mô hình.],[Nếu mọi ứng viên cùng sai, thông tin để khôi phục từ có thể rất ít.])
  #small[Nhóm minh họa sửa câu ở demo F. Hai cách này can thiệp sau bước trích đặc trưng.]
]
#qa(2,<paths>,"se","Bộ tăng cường có thể làm mất cả tiếng nói",[Défossez và cộng sự · Interspeech 2020, Demucs · Nhóm 6, thực nghiệm A, ví dụ F1])[
  *Ví dụ Demucs* dùng bộ mã hóa và giải mã để phục hồi mẫu âm. Khi học, mô hình giảm sai số tuyệt đối của mẫu và sai số phổ ở nhiều độ phân giải STFT.

  #tab((1fr,2.5fr),pad:8pt,
    [Sai lệch],[Điều có thể nghe thấy],
    [Nhiễu dư],[Tiếng nền vẫn còn sau xử lý.],
    [Méo lời],[Âm sắc hoặc biên độ tiếng nói thay đổi. Lọc quá mạnh có thể xóa cả một âm tiết.],
    [Âm giả (artifact)],[Xuất hiện âm lạ do xử lý, chẳng hạn tiếng ríu ngắn.])
  #lead[Trong một câu WHAM! 10 dB, MossFormerGAN làm mất gần hết lời dù Whisper chép đúng bản gốc. Đây là một ví dụ riêng, không cho biết tần suất.]
]
#survey("oa","Trộn lại âm gốc cũng đưa một phần nhiễu trở lại",[Demo A · VIVOSDEV14_163 · Nhiễu trắng 0 dB · Cùng thang biên độ số, thời gian tính bằng giây.])[
  #split(image("assets/vivos-oa.png",width:100%,alt:"Dạng sóng lần lượt là bản nhiễu, bản tăng cường và bản trộn đều hai tín hiệu."),[
    #raw[Bản thu] \
    Lời lẫn tiếng nền.
    #v(8pt)
    #bold([Sau tăng cường],color:c-enh) \
    Nền yếu hơn, có thể mất chi tiết lời.
    #v(8pt)
    #gold[Trộn đều] \
    Lấy trung bình hai biên độ tại từng mẫu.
  ],left:1.8fr)
  #lead[Observation Addition (OA) giữ một phần tín hiệu gốc. Muốn biết cách trộn có giúp nhận dạng hay không, cần đối chiếu bản chép với lời chuẩn.]
]
#survey("weight","Conf-OA chọn phần âm gốc theo độ tin cậy",[Li và cộng sự (2026) · Phương trình 1, 3–5 · Nhóm 6 điều chỉnh cách lấy độ tin cậy của Whisper.])[
  $ z = w y + (1-w) hat(x) quad quad w = c(y) / (c(y) + c(hat(x)) + 10^(-8)) $
  $y$ là âm gốc có nhiễu, $hat(x)$ là âm đã tăng cường và $z$ là âm trộn, cùng đơn vị biên độ số và căn theo mẫu. $w$ là tỷ trọng âm gốc, từ 0 đến 1.

  *OA cố định* chọn một trọng số trên tập phát triển. Chỉ cần nhận dạng âm trộn một lần khi kiểm thử.

  *Conf-OA* chạy thêm hai lần để lấy điểm tin cậy $c$ từ 0 đến 1 cho từng đầu vào. Chia cho tổng để chuẩn hóa trọng số. Số nhỏ ở mẫu tránh chia cho 0.

  #small[Whisper dùng trung bình nhân xác suất token. Với wav2vec2, lấy độ tin cậy thấp nhất trong các khung của từng token dựa trên entropy Tsallis rồi lấy trung bình nhân theo câu. Điểm có thể cao khi chép sai.]
]
#survey("oares","Độ tin cậy giúp thêm bao nhiêu so với trộn cố định?",[Nhóm 6 · Speech Robust Bench · 108 câu, 27 người, gộp 7 điều kiện kể cả sạch · MossFormerGAN])[
  #tab((1.7fr,1fr,1fr,1fr,1fr),numeric:true,
    [WER (%)],[Gốc],[Sau SE],[OA đặt trước],[Conf-OA],
    [Whisper-large-v3],[5,10],[5,79],[4,28],[4,24],
    [wav2vec2-large-960h],[26,49],[9,04],[9,04],[8,51])
  *Whisper* trộn cố định 50% đã giảm lỗi. Conf-OA trừ OA cố định là −0,04 điểm phần trăm, KTC 95% từ −0,16 đến +0,07.

  *wav2vec2* có WER giảm mạnh ngay sau SE. Trong lưới đặt trước, nhóm chọn 0% âm gốc trên tập phát triển. Khi nhóm thử lưới mịn hơn *sau khi xem kết quả*, tập phát triển chọn 10% và WER kiểm thử còn 7,93%.

  #small[Riêng nhiễu trắng 0 dB, WER của wav2vec2 giảm từ 77,61% xuống 25,47% sau SE. Thử nghiệm chưa tách riêng kiến trúc, dữ liệu huấn luyện hay cách giải mã để xác định nguyên nhân.]
]
#survey("multi","Khi nói chồng, cần biết cả ai nói và nói gì",[Kalda và cộng sự · Odyssey 2024, Hình 1 · Wang và cộng sự · Interspeech 2025, Hình 1 và Bảng 5])[
  #split([
    #gold[PixIT] \
    Học đồng thời tách dạng sóng và xác định ai nói lúc nào. Nhãn hoạt động giúp gắn nguồn với người, còn nhiệm vụ tách học từ hỗn hợp các bản thu.

    Tạo được luồng âm riêng, nhưng lỗi tách có thể truyền sang ASR.
  ],[
    #gold[Self-Speaker Adaptation (SSA)] \
    Đưa tín hiệu hoạt động của từng người vào bộ mã hóa ASR. Không cần mẫu giọng đăng ký, nhưng phụ thuộc chất lượng dự đoán hoạt động.

    Trên CH109, cpWER là 26,21% so với 27,38% của hệ ghép nối.
  ])
  #lead[DER tính thời lượng bỏ sót, báo nhầm và gán sai người so với tổng thời lượng lời chuẩn. cpWER ghép từ theo người rồi chọn hoán vị người nói có ít lỗi từ nhất.]
]
#survey("vi","Bằng chứng tiếng Việt đến từ hai phép thử riêng",[Nguyễn Thu Phương và cộng sự · Vinh University Journal of Science 2025, Bảng 1 · Nhóm 6, VIVOS])[
  *Huấn luyện hệ lai trên tiếng Việt* · WER trên VIVOS-noise 5 dB

  #tab((1fr,1fr,1fr,1fr),size:15pt,
    [Học sạch],[Thêm lời Anh, nhạc],[Đổi sang lời Việt, nhạc],[Thêm nhãn nhiễu],
    [38,02%],[25,90%],[25,03%],[23,10%])
  Nhãn nhiễu giúp ở đây nhưng trên VLSP 2018 lỗi tăng từ 5,45% lên 5,65%.

  #lead[*Nhóm 6* · 84 câu VIVOS, 14 người, 168 bản nhiễu. Với Whisper-large-v3 và bộ giải mã gốc, tỷ lệ lỗi tính theo đơn vị tách bằng khoảng trắng giảm từ 16,88% xuống 12,97% khi trộn đều. Conf-OA đạt 12,92%.]
  #small[Đây là phép thử OA. Nhóm chưa đo CleanMel trên tiếng Việt. Demo A phát cùng câu với hai loại nhiễu.]
]

#let method = qa.with(3,<arch>)
#method("shape","Từ phổ phức đến một giá trị cho mỗi ô Mel",[Shao và cộng sự (2025) · Hình 2a, Bảng III · CleanMel.forward · Bỏ chiều lô, thứ tự theo mã nguồn.])[
  #tab((1.6fr,1fr,2fr),size:15pt,pad:7pt,
    [Bước của L-map],[Kích thước],[Phép xử lý],
    [STFT phức],[257 × T × 2],[Phần thực và phần ảo giữ thông tin pha.],
    [Tích chập thời gian],[257 × T × 144],[Bộ lọc dài 5 khung trên từng tần số.],
    [Một cặp khối],[257 × T × 144],[Cross-band rồi narrow-band trên lưới tần số cách đều.],
    [Bộ lọc Mel cố định],[80 × T × 144],[Gộp đặc trưng ẩn theo trục tần số.],
    [15 cặp khối trên Mel],[80 × T × 144],[Tiếp tục học trên ít dải hơn.],
    [Lớp tuyến tính học được],[80 × T],[Chiếu 144 chiều thành một dự đoán log-Mel.])
  #small[Trong Hình 2a, T đếm khung, F đếm 257 ô phổ, $F_"mel"$ đếm 80 dải Mel, H là 144 chiều ẩn và L là 15 lần lặp sau bộ lọc. Phép lấy log thuộc cách tạo đích học.]
]
#method("cross","Một khung phổ và một dải tần cho hai góc nhìn",[Shao và cộng sự (2025) · CleanMel, Hình 2c (CC BY 4.0) · CleanMelLayer.forward])[
  #split([
    #align(center)[#image("assets/cleanmel-fig2c.png",width:100%,alt:"Hai tích chập theo nhóm ở hai bên phép chiếu toàn dải.")]
    #small[Cross-band có hai tích chập cục bộ theo tần số. Ở giữa là phép chiếu nối các dải xa nhau trong một khung. Mỗi bước chuẩn hóa đầu vào rồi cộng nhánh tắt.]
  ],[
    #bold([Theo cột · cross-band],color:c-enh) \
    Các dải cùng sáng lên trong một khung có thể thuộc cấu trúc hài của cùng một âm.

    #bold([Theo hàng · narrow-band],color:c-raw) \
    Một dải có thể còn năng lượng từ khung trước do vang.

    *Vì sao dùng cả hai miền?* \
    Lưới tuyến tính giữ chi tiết phổ phức ban đầu. Lưới Mel gọn hơn cho các lớp sâu và phù hợp với đích ASR.
  ])
  #small[Đây là trực giác thiết kế. So sánh các bộ trọng số chưa cô lập vai trò của từng miền.]
]
#method("mamba","Mamba truyền thông tin qua các khung như thế nào?",[Gu và Dao · Mamba, mục 2–3, 2023 · Shao và cộng sự (2025), Hình 2b (CC BY 4.0)])[
  #split(image("assets/cleanmel-fig2b.png",width:100%,alt:"Khối narrow-band của CleanMel có Mamba xuôi và Mamba ngược."),[
    *Mô hình không gian trạng thái* cập nhật một trạng thái ẩn từ trạng thái trước và đầu vào hiện tại. Đầu ra đọc thông tin từ trạng thái đã cập nhật.

    *Mamba có tính chọn lọc.* Đầu vào chi phối mức cập nhật, cách ghi và cách đọc. Vì thế ảnh hưởng của khung trước có thể kéo dài hoặc suy giảm theo nội dung.
  ],left:0.78fr)
  #lead[CleanMel dùng chung mạng cho các dải, mỗi dải có chuỗi trạng thái riêng. Chi phí quét tăng tuyến tính theo số khung. Chưa có bằng chứng trạng thái lưu đáp ứng xung của phòng.]
]
#method("reverse","Tại khung 3, hai nhánh thấy những khung nào?",[Mã chính thức · model/arch/cleanmel.py · CleanMelLayer.forward và `_mamba` · Đảo trên trục thời gian.])[
  #tab((1.5fr,1fr,1fr,1fr,1fr,1fr),size:18pt,pad:9pt,
    [Thứ tự đọc],[1],[2],[3],[4],[5],
    [Xuôi],[#raw[1 →]],[#raw[2 →]],[#gold[3]],[4],[5],
    [Ngược],[#raw[5 →]],[#raw[4 →]],[#gold[3]],[2],[1])
  *Ngoại tuyến* dùng hai Mamba riêng. Mỗi nhánh chuẩn hóa theo chiều ẩn trước Mamba, qua dropout rồi cộng lại đầu vào cùng chiều. Nhánh ngược nhận chuỗi đảo và đảo lại đầu ra. Mô hình lấy trung bình hai kết quả đã căn khung.

  #lead[Muốn dùng thông tin từ khung 4 và 5 để xử lý khung 3, phải đợi chúng tới. Bản trực tuyến chỉ dùng nhánh xuôi.]
  #small[Đọc ngược thời gian là một bước tính đầu ra. Lan truyền ngược khi học dùng đạo hàm để cập nhật tham số.]
]
#method("target","Hai cách học khác nhau ngay ở đại lượng dự đoán",[CleanMel · Mục III-A, phương trình 3–7 · Tính lỗi trung bình trên mọi khung và dải Mel.])[
  #small[X và Y lần lượt là công suất Mel của âm truyền thẳng và bản thu tại cùng một ô, cùng thang số. Dấu mũ chỉ giá trị dự đoán. Ngưỡng ε dương cùng đơn vị công suất giúp tránh log của 0.]
  #split([
    #green[Mapping · dự đoán log-Mel]
    $ Z = ln(max(X, epsilon)) $
    Mục tiêu $Z$ là log tự nhiên của công suất đã đặt ngưỡng. Mô hình giảm *sai số tuyệt đối trung bình* (MAE) giữa dự đoán và $Z$.
  ],[
    #gold[Masking · dự đoán hệ số]
    $ M = min(sqrt(X/Y),1) $
    Với $Y>0$, lấy căn đưa tỷ số về thang biên độ. Chặn ở 1 để chỉ giảm hoặc giữ. Mạng dùng sigmoid và giảm *sai số bình phương trung bình* (MSE) của hệ số không đơn vị.
  ])
  #lead[Đầu ra masking là $ln(max(hat(M)^2 Y,epsilon))$. Bình phương hệ số dự đoán để nhân vào công suất trước khi lấy log.]
]
#method("train","Mức tín hiệu phải khớp từ lúc học đến lúc nhận dạng",[CleanMel · Mục III-D, IV-A và Bảng I–II · Nhóm 6 dùng checkpoint có sẵn.])[
  *Dữ liệu của tác giả* · Khoảng 200 giờ tiếng Anh và 200 giờ tiếng Trung. Khoảng 80% mẫu dùng RIR đo thực. Thêm nhiễu từ DNS Challenge và RealMAN ở SNR từ −5 đến 20 dB. Đích chỉ giữ phần truyền thẳng.

  #tab((1fr,3fr),size:15pt,pad:9pt,
    [Giai đoạn],[Chuẩn hóa],
    [Ngoại tuyến],[Khi học, đặt đỉnh bản nhiễu từ −6 đến −1 dBFS (dB so với toàn thang số). Áp cùng hệ số cho đích. Nhóm suy luận ở −3 dBFS. Ngưỡng công suất là 10⁻⁵.],
    [Trực tuyến],[Làm trơn đệ quy trung bình độ lớn STFT qua các khung đã tới. Chia phổ cho mức này, dùng bước trượt 256 mẫu và ngưỡng 10⁻⁴.],
    [ESPnet REVERB],[Trừ trung bình từng dải theo câu. Thao tác này khử độ lệch hằng trong miền log, nhưng không khôi phục chi tiết dưới ngưỡng.])
]
#method("plus","CleanMel+ theo dõi cả cấu trúc phổ qua thời gian",[Audio-WestlakeU · Trang dự án CleanMel+ và README, kiểm tra 12/12/2026 · Kết quả do tác giả báo cáo.])[
  #let view(mode) = box(width:232pt,height:96pt,{
    place(top+left,image("assets/cleanmel-case-raw-plot.png",width:232pt))
    let band(x,y,w,h,c) = place(top+left,dx:x,dy:y,rect(width:w,height:h,stroke:2pt+c,fill:c.transparentize(78%)))
    if mode==1 {band(2pt,66pt,228pt,10pt,rgb("#88dfff"))}
    else {for x in (if mode==2 {(106,)} else {(66,106,146)}) {band(x*1pt,2pt,12pt,92pt,rgb("#ffbf65"))}}
  })
  #grid(columns:(1fr,1fr,1fr),gutter:8pt,align:center,
    view(1),view(2),view(3),
    [Một dải qua thời gian],[Mọi dải tại một khung],[Nhiều khung toàn dải])
  #small[Phổ minh họa của nhóm · Thời gian sang phải, dải Mel tăng lên trên. CleanMel xen kẽ hai thao tác đầu. Riêng phép chiếu toàn dải xử lý từng khung độc lập.]

  CleanMel+ thay phép chiếu bằng *Mamba toàn dải*, cho phép chỉnh mức mở rộng chiều ẩn. Tác giả báo cáo điểm chất lượng âm (PESQ) và ASR tốt hơn ở phần lớn điều kiện trên năm tập Anh và một tập Trung.

  #small[Dự án đã có bảng và âm mẫu. Chưa xác minh được bài toàn văn hay mã huấn luyện. Nhóm chưa thử CleanMel+ với người nói di chuyển.]
]
#qa(3,<paper>,"vocos","Sau khi có Mel, tái tạo dạng sóng để làm gì?",[Shao và cộng sự (2025) · CleanMel, Bảng VIII, trích L-mask · Tác giả dùng cấu hình ASR của bài báo.])[
  *Vocos* dự đoán hệ số STFT rồi dùng STFT ngược để tạo âm có thể phát hoặc đưa vào ASR cần tín hiệu âm thanh. Việc dựng lại pha và trích phổ lần nữa có thể làm thay đổi đặc trưng.

  #tab((1.6fr,1fr,1fr,1fr,1fr),numeric:true,
    [Đầu vào ASR],[CHiME4 \ thực],[REVERB \ thực gần],[REVERB \ thực xa],[RealMAN \ tĩnh],
    [Mel trực tiếp],[7,7],[3,5],[3,6],[14,4],
    [Qua Vocos],[8,4],[3,4],[3,7],[15,7])
  #small[WER (%) cho tiếng Anh, CER (%) cho RealMAN. Thứ tự đảo ở REVERB thực gần.]
  #lead[Bảng VIII thay đường đưa Mel đã phục hồi vào ASR. Bảng VI so các mô hình học phục hồi những đại lượng khác nhau.]
]
#qa(3,<paper>,"cost","Chất lượng âm và chi phí tính toán đo những gì?",[Shao và cộng sự (2025) · CleanMel, Bảng IV, V và X · Các điểm nghe tính trên dạng sóng.])[
  #tab((1.6fr,1fr,1fr,1fr,1fr),numeric:true,size:15pt,
    [Ngoại tuyến],[Triệu tham số],[Tỷ FLOP/s],[PESQ \ CHiME4 giả lập],[DNSMOS \ CHiME4 thực],
    [SpatialNet-Mamba],[1,7],[35],[1,90],[2,94],
    [L-map + Vocos],[7,2 + 13,2],[128 + 3],[2,23],[3,36],
    [L-mask + Vocos],[7,2 + 13,2],[128 + 3],[2,35],[3,30])
  #small[FLOP/s đếm phép tính dấu phẩy động mỗi giây âm thanh, không đo độ trễ. CleanMel-S riêng có 2,5 triệu tham số và 33 tỷ phép tính mỗi giây.]

  *PESQ* ước lượng chất lượng cảm nhận so với âm chuẩn. *DNSMOS* dự đoán điểm nghe không cần bản chuẩn, ở đây là điểm tổng thể P.835.

  *STOI* ước lượng độ dễ hiểu của lời. *SI-SDR* đo tỷ số tín hiệu trên sai lệch sau khi khớp hệ số biên độ (dB). Các chỉ số này không đếm lỗi từ.
]

#let exp = qa.with(4,<setup>)
#exp("protocol","Nhóm giữ cố định những gì khi so ba đường?",[Nhóm 6 · prep_D.py, espnet_asr_D.py · 12 người ở tập phát triển, 28 người ở tập thử.])[
  *Chọn trước khi nhận dạng.* Loại mã câu đã dùng ở bước thăm dò. Với mỗi người, sắp các câu dài 4–10 giây theo mã rồi lấy đầu, giữa, cuối. Người từng xuất hiện trong dữ liệu thăm dò thuộc tập phát triển.

  *Sáu điều kiện trên cùng câu.* Sạch, trắng Gaussian 0 dB, MS-SNSD ở 10, 0 và −5 dB, vang từ RIR đo thực RWCP. Nhóm cố định hạt giống ngẫu nhiên, thêm mức −5 dB và căn đường trực tiếp cho vang.

  #lead[*ESPnet REVERB* nhận được Mel trực tiếp. Nhóm giữ tìm kiếm chùm rộng 20 và mô hình ngôn ngữ ký tự. Dữ liệu học khác LibriSpeech có thể góp phần vào WER sạch 22,2%. Chưa cô lập nguyên nhân.]
  #small[Whisper-large-v3 dùng 128 dải Mel, FFT 400 và bước 160 mẫu, khác đầu ra CleanMel. Hai hệ dùng cùng cách chuẩn hóa văn bản. L-map là mốc ngoại tuyến dự đoán thẳng log-Mel, cho phép đo cả lỗi đặc trưng lẫn lỗi từ.]
]
#exp("unc","Vì sao lấy mẫu lại theo người nói?",[Nhóm 6 · LibriSpeech · Chấm điểm trên văn bản đã chuẩn hóa · KTC theo phân vị.])[
  *WER toàn tập* tính tổng số lần thay, xóa và chèn từ ít nhất để khớp bản chuẩn, chia cho tổng số từ chuẩn rồi nhân 100%. CER làm tương tự trên ký tự.

  #lead[Với 10 từ chuẩn, nếu máy chép đủ nhưng chèn thêm 12 từ, WER là 120%. Trung bình WER từng câu sẽ cho câu ngắn trọng số lớn hơn trên mỗi từ.]

  *Ghép cặp* vì cùng câu xuất hiện ở nhiều đường xử lý. Ba câu cùng người có thể cho lỗi tương quan. Mỗi lần rút 28 người có hoàn lại, giữ tất cả câu và điều kiện của họ rồi tính lại hiệu số WER toàn tập.

  #small[Lặp 10.000 lần. Phân vị 2,5% và 97,5% cho KTC 95%. Nếu KTC chứa 0 thì chưa xác định được chiều khác biệt. Muốn kết luận tương đương cần đặt biên tương đương và kiểm định riêng.]
]
#qa(4,<results>,"diff","Qua Vocos có làm thay đổi WER?",[Nhóm 6 · Điểm phần trăm và KTC 95% ghép cặp · Mỗi cột trừ trong cùng một bộ nhận dạng.])[
  #tab((1.1fr,1.2fr,1.2fr,1.2fr),size:14pt,pad:8pt,
    [Điều kiện],[ESPnet \ Mel − gốc],[ESPnet \ Vocos − Mel],[Whisper \ Vocos − gốc],
    [Trắng 0 dB],[−30,7 [−34,7; −26,5]],[+0,3 [−2,8; +3,3]],[*+5,9 [+2,6; +9,2]*],
    [MS-SNSD 10 dB],[−19,6 [−24,1; −15,4]],[+0,5 [−0,7; +1,8]],[−0,5 [−1,3; +0,1]],
    [MS-SNSD 0 dB],[*−37,0 [−43,8; −30,4]*],[*+1,1 [−0,4; +2,5]*],[−1,9 [−7,1; +3,1]],
    [MS-SNSD −5 dB],[−48,0 [−54,9; −41,3]],[+2,0 [−0,3; +4,2]],[+0,7 [−5,7; +7,6]],
    [Vang RWCP],[−1,5 [−2,4; −0,5]],[+0,6 [−0,7; +2,1]],[0,0 [−0,5; +0,4]])
  #lead[Trên ESPnet, cả năm KTC của Vocos trừ Mel đều chứa 0. Chưa thể kết luận hai đường tương đương.]
  #small[80 trong 84 câu dùng ba tệp MS-SNSD khác nhau ở ba mức nhiễu. Không thể quy mọi thay đổi WER giữa các hàng cho riêng SNR.]
]
#qa(4,<ablation>,"ablci","Đổi kích thước và đổi đích học cho kết quả khác nhau",[Nhóm 6 · Ablation trên checkpoint phát hành · ESPnet · Hiệu số WER tính bằng điểm phần trăm.])[
  #tab((1.2fr,1fr,1fr),pad:10pt,
    [So với L-map],[MS-SNSD 0 dB],[MS-SNSD −5 dB],
    [S-map − L-map],[+3,2 [+0,6; +5,7]],[+7,9 [+4,6; +11,4]],
    [L-mask − L-map],[−0,3 [−2,7; +1,8]],[+3,4 [+0,1; +6,9]],
    [S-mask − L-map],[+2,4 [−0,6; +4,9]],[+8,1 [+3,9; +12,7]])
  *Kích thước.* Bản S có 8 cặp khối, 96 chiều ẩn. Bản L có 16 cặp, 144 chiều. Cả độ sâu lẫn độ rộng thay đổi.

  *Mục tiêu.* Ở −5 dB, L-mask có WER cao hơn L-map. Với S, hai giá trị là 57,1% và 56,9%. Chưa thể chọn một mục tiêu chung cho mọi điều kiện.
  #small[KTC 95% cho từng đối chiếu. Hàng cuối thay cả hai yếu tố. Bảng không đo tác động của việc bỏ Mamba, cross-band hoặc narrow-band.]
]
#qa(4,<results>,"floor","Ngưỡng trước phép log làm mất chi tiết yếu",[Shao và cộng sự (2025) · Hình 1, CC BY 4.0 · Nhóm 6, chẩn đoán trên âm sạch, không chạy mạng phục hồi.])[
  #split([
    #align(center)[#image("assets/cleanmel-fig1.png",width:92%,alt:"Cùng phổ với hai ngưỡng 10 mũ âm 10 và 10 mũ âm 5, vùng năng lượng thấp trở thành đồng màu.")]
    #small[Với công suất Mel $P$, lấy $ln(max(P,epsilon))$. Ngưỡng $epsilon$ dương tránh log của 0.]
  ],[
    #tab((1.6fr,1fr,0.75fr),size:14pt,pad:8pt,numeric:true,
      [WER (%)],[LibriSpeech],[VBD],
      [ESPnet gốc],[23,6],[18,7],
      [CleanMel · 10⁻⁵],[23,2],[23,1],
      [CleanMel · 10⁻¹⁰],[23,6],[18,7])
    #small[28 câu LibriSpeech, 24 câu VoiceBank-DEMAND (VBD). Hai hàng cuối giữ cùng STFT, bộ lọc Mel và mức đỉnh. Đổi ngưỡng làm các ô yếu trên hình đổi màu.]
  ])
  #lead[Hạ ngưỡng trên âm sạch khôi phục bản chép gốc. Chưa biết liệu đổi ngưỡng có giúp khi chạy mạng phục hồi hay không.]
]
#qa(4,<results>,"cases","Phổ gần bản sạch hơn vẫn có thể cho thêm lỗi từ",[Nhóm 6 · Demo B · Hai ví dụ ESPnet riêng lẻ · Sai số đặc trưng xét sau khi trừ trung bình theo dải.])[
  #split(spec("direct","Máy điều hòa · Mel phục hồi"),[
    *Câu 5683-32865-0004* \
    ESPnet sai 8 trên 16 từ khi nhận âm gốc, còn 4 lỗi khi nhận Mel hoặc qua Vocos.

    *Câu 7176-92135-0005 có vang* \
    Sai số tuyệt đối trung bình của log-Mel giảm khoảng 4%. Số lỗi từ lại tăng từ 3 lên 7 khi nhận Mel trực tiếp.
  ])
  #lead[Trên cả 84 câu MS-SNSD 0 dB, sai số log-Mel trung bình so với bản sạch giảm từ 1,738 xuống 0,645 theo thang log tự nhiên. Qua Vocos rồi trích lại phổ, sai số là 0,725.]
  #small[Bản sạch chỉ dùng để chẩn đoán. Chỉ số phổ lấy trung bình nhiều ô, còn WER đếm lỗi rời rạc sau giải mã.]
]
#qa(4,<motion>,"rir","Quỹ đạo tròn giữ khoảng cách nguồn đến micro",[Nhóm 6 · cleanmel_motion.py, motion/prep.py · RIR gồm âm trực tiếp, phản xạ sớm và đuôi vang muộn.])[
  #split([
    #align(center)[#motion-geometry(k:39pt)]
    #small[Phòng 6 × 5 × 3,2 m. Nguồn và micro cao 1,4 m. Cung đậm minh họa quãng đường ở 0,5 m/s trong 6,1 giây.]
  ],[
    *Đường thẳng* luôn dài 1,5 m. Nhóm căn độ trễ này về mốc của lời gốc để tránh trộn ảnh hưởng của khoảng cách với chuyển động.

    *Sáu phản xạ sớm* từ bốn tường, sàn và trần thay đổi độ trễ và biên độ tương đối. Tổng bình phương hệ số phản xạ giữ nguyên.

    *Đuôi vang* dùng chung từ 40 ms. RT60 danh định là 0,45 s, tức thời gian để mức năng lượng vang giảm 60 dB.
  ],left:0.7fr)
]
#let motion = qa.with(4,<gain>)
#motion("motiondata","Mức giảm WER được tính riêng ở từng tốc độ",[Nhóm 6 · 84 cặp trong mỗi hàng, 1.513 từ chuẩn · Giá trị gốc được trừ trước khi làm tròn.])[
  #tab((1.2fr,0.85fr,0.8fr,0.85fr,1.7fr),numeric:true,size:15pt,pad:8pt,
    [Điều kiện],[m/s],[Gốc (%)],[Mel (%)],[Mức giảm và KTC 95%],
    [Chỉ vang],[0],[35,29],[22,93],[12,36 [9,57; 15,22]],
    [Chỉ vang],[0,5],[35,23],[23,79],[11,43 [8,96; 14,08]],
    [Chỉ vang],[1,5],[35,16],[24,06],[11,10 [8,36; 13,84]],
    [Vang + 0 dB],[0],[92,27],[41,44],[50,83 [45,37; 56,20]],
    [Vang + 0 dB],[0,5],[89,36],[45,60],[43,75 [37,89; 49,40]],
    [Vang + 0 dB],[1,5],[90,22],[43,16],[47,06 [40,77; 53,11]])
  #lead[Mức giảm là WER gốc trừ WER Mel trực tiếp, đơn vị điểm phần trăm. Mỗi KTC so sánh hai đường xử lý ở cùng tốc độ.]
]
#motion("forest","Khi di chuyển, mức giảm WER thay đổi bao nhiêu?",[Nhóm 6 · KTC 95% theo người nói, 10.000 lần lấy mẫu ghép cặp · Chưa hiệu chỉnh đa so sánh.])[
  Mỗi điểm là mức giảm WER khi di chuyển trừ mức giảm lúc đứng yên với cùng điều kiện nhiễu. Đơn vị là điểm phần trăm. Giá trị âm nghĩa là CleanMel giúp ít hơn.
  #align(center)[
    #forest((
      ([Chỉ vang · 0,5 m/s], -0.93, -2.93, 1.14, ink2, [−0,93 [−2,93; +1,14]]),
      ([Chỉ vang · 1,5 m/s], -1.26, -3.41, 0.88, ink2, [−1,26 [−3,41; +0,88]]),
      ([Vang + 0 dB · 0,5 m/s], -7.07, -10.30, -3.88, accent, [−7,07 [−10,30; −3,88]]),
      ([Vang + 0 dB · 1,5 m/s], -3.77, -7.51, 0.06, ink2, [−3,77 [−7,51; +0,06]]),
    ), -11, 3, (-10,-5,0),lw:185pt,pw:319pt,nw:190pt,rh:34pt)
  ]
  #lead[Chỉ khoảng ở 0,5 m/s kèm nhiễu nằm trọn bên trái mốc 0. Chưa thể kết luận hai vận tốc khác nhau từ hai phép so với đứng yên.]
]
#motion("parts","Vì sao mức cải thiện giảm 7,07 điểm?",[Nhóm 6 · Vang và nhiễu 0 dB · Cùng người, câu, đoạn nhiễu và mức nhiễu.])[
  #tab((1.5fr,1fr,1fr,1fr),numeric:true,pad:11pt,
    [Đại lượng],[Đứng yên],[0,5 m/s],[Thay đổi],
    [#raw[WER gốc]],[92,27%],[89,36%],[−2,91 điểm],
    [#green[WER Mel trực tiếp]],[41,44%],[45,60%],[+4,16 điểm],
    [Mức giảm WER],[50,83 điểm],[43,75 điểm],[−7,07 điểm])
  *Cả hai đường cùng thay đổi.* Bản thu có các phản xạ khác nên đầu vào của ASR gốc cũng thay đổi. Nhóm chưa biết vì sao thay đổi này làm giảm lỗi ở nhánh gốc.

  #lead[Ở 1,5 m/s, ước lượng chênh lệch là −3,77 điểm nhưng KTC vẫn chứa 0. Ba tốc độ chưa đủ để xác lập xu hướng hay quy nguyên nhân cho một khối mạng.]
]
#qa(4,<end>,"limits","Mô phỏng còn cách bản thu chuyển động thực bao xa?",[Nhóm 6 · Kiểm tra âm học · Yang và cộng sự, RealMAN, NeurIPS 2024, Hình 1 và 4.])[
  *Tỷ số âm trực tiếp trên âm vang (DRR)* so năng lượng phần truyền thẳng với phần phản xạ, tính bằng dB. Các phản xạ giao thoa nên DRR đo trên lời vẫn có thể khác dù giữ khoảng cách.

  #lead[Trong cùng câu, độ chênh DRR lớn nhất giữa các tốc độ có trung vị 0,31 dB và tối đa 1,17 dB. Nhóm chỉ thay phản xạ bậc một trong một phòng.]

  *Ngoài thực tế* khoảng cách, hướng phát, phản xạ bậc cao và đuôi vang đều có thể thay đổi. RealMAN ghi loa di chuyển trong cảnh thực bằng mảng micro, có thể dùng để kiểm tra thêm.

  #small[Nhóm chưa thử trên bản thu chuyển động thực hay trên ASR thứ hai trong phép thử này. Cột RealMAN trong Bảng VI chỉ xét nguồn đứng yên. Chưa có phép thử chuyển động với CleanMel+.]
]

#qa(4,<results>,"vbd","Trên VoiceBank-DEMAND, xử lý âm sạch có thể tăng lỗi",[Nhóm 6 · 48 cặp sạch và nhiễu, 355 từ mỗi điều kiện · Tham chiếu ghép từ VCTK theo mã câu.])[
  #tab((1.25fr,1fr,1fr,1fr,1fr,1fr),numeric:true,pad:10pt,size:15pt,
    [WER (%)],[ESPnet \ Gốc],[ESPnet \ Mel trực tiếp],[ESPnet \ Vocos],[Whisper \ Gốc],[Whisper \ Vocos],
    [Sạch],[20,6],[27,6],[22,0],[2,0],[2,5],
    [Có nhiễu],[28,7],[25,1],[22,3],[2,8],[2,3])
  #lead[Với ESPnet, chạy L-map trên bản sạch làm WER tăng 7,0 điểm. #go(<floor>)[Chẩn đoán ngưỡng log] dùng 24 câu sạch và chỉ thay cách trích đặc trưng.]
  Tập này chỉ có hai người nói. Nhóm lấy mẫu lại theo câu để mô tả mẫu hiện có. Chưa thể suy rộng sang người nói mới.
]
