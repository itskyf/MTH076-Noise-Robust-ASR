// Biểu đồ vẽ bằng Typst từ số liệu đã lưu (không thêm gói mới). Màu khớp với các hình matplotlib:
// gốc xanh dương, tăng cường cam, OA cố định xanh lá, Conf-OA tím, oracle xám.
#let c-raw = rgb("#257de0")
#let c-enh = rgb("#f47230")
#let c-fixed = rgb("#00b894")
#let c-conf = rgb("#6a4ce2")
#let c-const = rgb("#9a7b4f")
#let c-orc = rgb("#8a8a8a")
#let c-n = rgb("#2a6f97")
#let c-a = rgb("#b5453a")
#let c-t = rgb("#8f8f8f")
#let ink = rgb("#191919")
#let ink2 = rgb("#555555")

// DSA: WER (%) của Whisper-large-v3, SRB 0 dB, 428 mẫu không bão hòa (RESEARCH_EVIDENCE.md, phép chiếu hữu hạn).
#let dsa-chart() = {
  let h = 175pt
  let ymax = 6.5
  let bw = 39pt
  let g = 8pt
  let gg = 23pt
  let yt = 36pt
  let groups = (
    (title: [Mức gốc], note: none, bars: (
      (1.98, "1,98", c-t, [$t$]), (2.25, "2,25", c-n, [$t+N$]), (6.01, "6,01", c-a, [$t+A$]))),
    (title: [Cùng năng lượng với $A$], note: [+3,64 pp \ [2,79; 4,54]], bars: (
      (2.37, "2,37", c-n, [$t+N$]), (6.01, "6,01", c-a, [$t+A$]))),
    (title: [Cùng năng lượng với $N$], note: [+0,13 pp \ [−0,04; +0,34]], bars: (
      (2.25, "2,25", c-n, [$t+N$]), (2.38, "2,38", c-a, [$t+A$]))),
  )
  let n = groups.map(x => x.bars.len()).sum()
  let W = n * bw + (n - groups.len()) * g + (groups.len() - 1) * gg
  let H = yt + h + 48pt
  box(width: W, height: H, {
    let x = 0pt
    for grp in groups {
      let k = grp.bars.len()
      let gw = k * bw + (k - 1) * g
      if grp.note != none {
        place(top + left, dx: x, dy: 0pt, box(width: gw, align(center, text(size: 11pt, fill: ink)[#grp.note])))
      }
      for (i, b) in grp.bars.enumerate() {
        let bx = x + i * (bw + g)
        let bh = b.at(0) / ymax * h
        place(top + left, dx: bx, dy: yt + h - bh, rect(width: bw, height: bh, fill: b.at(2)))
        place(top + left, dx: bx, dy: yt + h - bh - 17pt, box(width: bw, align(center, text(size: 13pt, weight: "bold", fill: ink)[#b.at(1)])))
        place(top + left, dx: bx, dy: yt + h + 4pt, box(width: bw, align(center, text(size: 13pt, fill: ink)[#b.at(3)])))
      }
      place(top + left, dx: x - 6pt, dy: yt + h + 26pt, box(width: gw + 12pt, align(center, text(size: 11pt, fill: ink2)[#grp.title])))
      x += gw + gg
    }
    place(top + left, dx: 0pt, dy: yt + h, line(length: W, stroke: 0.8pt + ink2))
  })
}

// Biểu đồ khoảng: mỗi hàng (nhãn, ước lượng, cận dưới, cận trên, màu, chuỗi số).
#let forest(rows, xmin, xmax, ticks, lw: 150pt, pw: 250pt, nw: 130pt, rh: 27pt) = {
  let W = lw + pw + nw
  let H = rows.len() * rh + 24pt
  let px(v) = lw + (v - xmin) / (xmax - xmin) * pw
  box(width: W, height: H, {
    for t in ticks {
      place(top + left, dx: px(t) - 16pt, dy: rows.len() * rh + 3pt, box(width: 32pt, align(center, text(size: 11pt, fill: ink2)[#str(t).replace("-", "−").replace(".", ",")])))
      place(top + left, dx: px(t), dy: 0pt, line(start: (0pt, 0pt), end: (0pt, rows.len() * rh), stroke: (paint: rgb("#e3e3e3"), thickness: 0.6pt)))
    }
    place(top + left, dx: px(0), dy: 0pt, line(start: (0pt, 0pt), end: (0pt, rows.len() * rh), stroke: 1.2pt + ink2))
    for (i, r) in rows.enumerate() {
      let y = i * rh + rh / 2
      place(top + left, dx: 0pt, dy: y - 8pt, box(width: lw - 8pt, text(size: 12pt, fill: ink)[#r.at(0)]))
      place(top + left, dx: px(r.at(2)), dy: y, line(length: px(r.at(3)) - px(r.at(2)), stroke: 2.2pt + r.at(4)))
      place(top + left, dx: px(r.at(1)) - 5pt, dy: y - 5pt, circle(radius: 5pt, fill: r.at(4), stroke: none))
      place(top + left, dx: lw + pw + 8pt, dy: y - 8pt, text(size: 11pt, fill: ink)[#r.at(5)])
    }
  })
}


// Cột đơn có nhãn: (giá trị, chuỗi, màu, nhãn dưới). Dùng cho slide kết quả ablation.
#let simple-bars(bars, ymax: 7.0, h: 170pt, bw: 62pt, g: 22pt) = {
  let W = bars.len() * bw + (bars.len() - 1) * g
  box(width: W, height: h + 62pt, {
    for (i, b) in bars.enumerate() {
      let bx = i * (bw + g)
      let bh = b.at(0) / ymax * h
      place(top + left, dx: bx, dy: 20pt + h - bh, rect(width: bw, height: bh, fill: b.at(2)))
      place(top + left, dx: bx, dy: 20pt + h - bh - 19pt, box(width: bw, align(center, text(size: 15pt, weight: "bold", fill: ink)[#b.at(1)])))
      place(top + left, dx: bx - 8pt, dy: 20pt + h + 5pt, box(width: bw + 16pt, align(center, text(size: 13pt, fill: ink)[#b.at(3)])))
    }
    place(top + left, dx: 0pt, dy: 20pt + h, line(length: W, stroke: 0.8pt + ink2))
  })
}

// Sơ đồ khối nằm ngang nối bằng mũi tên.
#let flow(steps, fill: rgb("#f6ecd9"), size: 14pt) = {
  let items = ()
  for (i, s) in steps.enumerate() {
    items.push(block(fill: fill, inset: 8pt, radius: 4pt, width: 100%, align(center + horizon, text(size: size)[#s])))
    if i < steps.len() - 1 { items.push(align(center + horizon, text(size: 20pt, fill: ink2)[→])) }
  }
  grid(columns: steps.map(_ => 1fr).intersperse(16pt), align: horizon, ..items)
}


// Cột ghép cặp theo nhóm: groups = ((nhãn nhóm, ((giá trị, chuỗi, màu), ...)), ...)
#let paired-bars(groups, ymax: 18.0, h: 165pt, bw: 44pt, g: 6pt, gg: 34pt) = {
  let k = groups.at(0).at(1).len()
  let gw = k * bw + (k - 1) * g
  let W = groups.len() * gw + (groups.len() - 1) * gg
  box(width: W, height: h + 50pt, {
    for (j, grp) in groups.enumerate() {
      let x0 = j * (gw + gg)
      for (i, b) in grp.at(1).enumerate() {
        let bx = x0 + i * (bw + g)
        let bh = b.at(0) / ymax * h
        place(top + left, dx: bx, dy: 20pt + h - bh, rect(width: bw, height: bh, fill: b.at(2)))
        place(top + left, dx: bx - 6pt, dy: 20pt + h - bh - 18pt, box(width: bw + 12pt, align(center, text(size: 14pt, weight: "bold", fill: ink)[#b.at(1)])))
      }
      place(top + left, dx: x0 - 10pt, dy: 20pt + h + 6pt, box(width: gw + 20pt, align(center, text(size: 14pt, fill: ink)[#grp.at(0)])))
    }
    place(top + left, dx: 0pt, dy: 20pt + h, line(length: W, stroke: 0.8pt + ink2))
  })
}

#let legend(items) = items.map(it => box[#box(width: 11pt, height: 11pt, fill: it.at(1), baseline: 1pt) #h(3pt) #text(size: 13pt)[#it.at(0)]]).join(h(14pt))
