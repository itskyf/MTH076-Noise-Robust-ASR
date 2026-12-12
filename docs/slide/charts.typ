// Biểu đồ vẽ bằng Typst từ số liệu đã lưu (không thêm gói mới). Màu dùng chung cho cả bộ slide:
// gốc xanh dương, tăng cường waveform cam, Mel trực tiếp xanh lá, qua Vocos tím;
// OA cố định nâu, Conf-OA hồng (chỉ ở phụ lục), oracle xám.
#let c-raw = rgb("#257de0")
#let c-enh = rgb("#f47230")
#let c-mel = rgb("#00a07a")
#let c-voc = rgb("#6a4ce2")
#let c-fixed = rgb("#8c6d3f")
#let c-conf = rgb("#c2417a")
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
    (title: [Cùng năng lượng với $A$], note: [+3,64 điểm \ [2,79; 4,54]], bars: (
      (2.37, "2,37", c-n, [$t+N$]), (6.01, "6,01", c-a, [$t+A$]))),
    (title: [Cùng năng lượng với $N$], note: [+0,13 điểm \ [−0,04; +0,34]], bars: (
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
  block(width: W, height: H, {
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


// Cột có khoảng tin cậy: groups = ((tiêu đề nhóm, ((giá trị, chuỗi, màu, cận dưới, cận trên, nhãn dưới), ...)), ...).
// ref = (giá trị, nhãn) vẽ một đường đứt nét tham chiếu.
#let ci-bars(groups, ymax: 80.0, h: 170pt, bw: 56pt, g: 10pt, gg: 34pt, ref: none, vsize: 14pt, lsize: 12pt) = {
  let pad = 22pt
  let widths = groups.map(grp => grp.at(1).len() * bw + (grp.at(1).len() - 1) * g)
  let W = widths.sum() + (groups.len() - 1) * gg
  let y(v) = pad + h - v / ymax * h
  block(width: W, height: pad + h + 48pt, {
    if ref != none {
      place(top + left, dx: 0pt, dy: y(ref.at(0)), line(length: W, stroke: (paint: ink2, thickness: 0.9pt, dash: "dashed")))
      place(top + left, dx: W + 4pt, dy: y(ref.at(0)) - 7pt, text(size: 11pt, fill: ink2)[#ref.at(1)])
    }
    let x = 0pt
    for (j, grp) in groups.enumerate() {
      for (i, b) in grp.at(1).enumerate() {
        let bx = x + i * (bw + g)
        place(top + left, dx: bx, dy: y(b.at(0)), rect(width: bw, height: b.at(0) / ymax * h, fill: b.at(2)))
        let cx = bx + bw / 2
        place(top + left, dx: cx, dy: y(b.at(4)), line(start: (0pt, 0pt), end: (0pt, y(b.at(3)) - y(b.at(4))), stroke: 1.3pt + ink))
        for v in (b.at(3), b.at(4)) {
          place(top + left, dx: cx - 6pt, dy: y(v), line(length: 12pt, stroke: 1.3pt + ink))
        }
        place(top + left, dx: bx - 8pt, dy: y(b.at(4)) - vsize - 5pt, box(width: bw + 16pt, align(center, text(size: vsize, weight: "bold", fill: ink)[#b.at(1)])))
        if b.len() > 5 and b.at(5) != none {
          place(top + left, dx: bx - 6pt, dy: pad + h + 4pt, box(width: bw + 12pt, align(center, text(size: lsize, fill: ink)[#b.at(5)])))
        }
      }
      if grp.at(0) != none {
        place(top + left, dx: x - 10pt, dy: pad + h + 24pt, box(width: widths.at(j) + 20pt, align(center, text(size: lsize, fill: ink2)[#grp.at(0)])))
      }
      x += widths.at(j) + gg
    }
    place(top + left, dx: 0pt, dy: pad + h, line(length: W, stroke: 0.8pt + ink2))
  })
}

// Hình học thí nghiệm người nói di chuyển (spikes/cleanmel_motion.py): phòng 6 × 5 m, micro (2,4; 2,1),
// quỹ đạo tròn bán kính 1,5 m, góc giữa câu 2,05 rad (câu đầu tiên trong manifest), hai phản xạ bậc một minh họa.
#let motion-geometry(k: 30pt) = {
  let P(x, y) = (x * k, (5 - y) * k)
  let mic = (2.4, 2.1)
  let ang = 2.05
  let src = (mic.at(0) + 1.5 * calc.cos(ang), mic.at(1) + 1.5 * calc.sin(ang))
  let arc(a0, a1, n: 40) = range(n + 1).map(i => {
    let a = a0 + (a1 - a0) * i / n
    P(mic.at(0) + 1.5 * calc.cos(a), mic.at(1) + 1.5 * calc.sin(a))
  })
  // Góc quét trong một câu có độ dài trung vị 6,1 s: 0,5 m/s ≈ 2,0 rad, 1,5 m/s ≈ 6,1 rad.
  let half-slow = 0.5 * 6.12 / 1.5 / 2
  let poly(pts, stroke) = curve(curve.move(pts.at(0)), ..pts.slice(1).map(p => curve.line(p)), stroke: stroke)
  box(width: 6 * k + 4pt, height: 5 * k + 4pt, {
    place(top + left, rect(width: 6 * k, height: 5 * k, stroke: 1.2pt + ink2, fill: rgb("#fbf6ee")))
    place(top + left, poly(arc(0, 2 * calc.pi, n: 72), (paint: c-conf.lighten(35%), thickness: 2.2pt)))
    place(top + left, poly(arc(ang - half-slow, ang + half-slow), (paint: c-fixed, thickness: 4pt)))
    // Hai phản xạ bậc một: tường x = 0 và tường y = 5 (điểm phản xạ tính theo nguồn ảnh).
    for wp in ((0.0, 2.877), (1.952, 5.0)) {
      place(top + left, line(start: P(..src), end: P(..wp), stroke: (paint: ink2, thickness: 1pt, dash: "dashed")))
      place(top + left, line(start: P(..wp), end: P(..mic), stroke: (paint: ink2, thickness: 1pt, dash: "dashed")))
    }
    place(top + left, line(start: P(..src), end: P(..mic), stroke: 1.6pt + ink))
    let (mx, my) = P(..mic)
    place(top + left, dx: mx - 5pt, dy: my - 5pt, circle(radius: 5pt, fill: ink))
    place(top + left, dx: mx + 6pt, dy: my + 2pt, text(size: 10pt)[micro])
    let (sx, sy) = P(..src)
    place(top + left, dx: sx - 6pt, dy: sy - 6pt, circle(radius: 6pt, fill: ink2))
    place(top + left, dx: sx - 38pt, dy: sy - 20pt, text(size: 10pt)[người nói])
  })
}
