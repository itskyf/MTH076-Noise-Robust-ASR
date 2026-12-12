#let ink = rgb("#182b42")
#let ink2 = rgb("#445469")
#let c-raw = rgb("#2363ac")
#let c-mel = rgb("#006950")
#let c-voc = rgb("#6745ae")
#let c-enh = rgb("#b24a18")
#let c-conf = rgb("#ae396c")
#let c-fixed = rgb("#865510")
// Biểu đồ khoảng: mỗi hàng (nhãn, ước lượng, cận dưới, cận trên, màu, chuỗi số).
#let forest(rows, xmin, xmax, ticks, lw: 150pt, pw: 250pt, nw: 130pt, rh: 27pt) = {
  let W = lw + pw + nw
  let H = rows.len() * rh + 24pt
  let px(v) = lw + (v - xmin) / (xmax - xmin) * pw
  block(width: W, height: H, {
    for t in ticks {
      place(top + left, dx: px(t) - 16pt, dy: rows.len() * rh + 3pt, box(width: 32pt, align(center, text(size: 14pt, fill: ink2)[#str(t).replace("-", "−").replace(".", ",")])))
      place(top + left, dx: px(t), dy: 0pt, line(start: (0pt, 0pt), end: (0pt, rows.len() * rh), stroke: (paint: rgb("#e3e3e3"), thickness: 0.6pt)))
    }
    place(top + left, dx: px(0), dy: 0pt, line(start: (0pt, 0pt), end: (0pt, rows.len() * rh), stroke: 1.2pt + ink2))
    for (i, r) in rows.enumerate() {
      let y = i * rh + rh / 2
      place(top + left, dx: 0pt, dy: y - 8pt, box(width: lw - 8pt, text(size: 14pt, fill: ink)[#r.at(0)]))
      place(top + left, dx: px(r.at(2)), dy: y, line(length: px(r.at(3)) - px(r.at(2)), stroke: 2.2pt + r.at(4)))
      place(top + left, dx: px(r.at(1)) - 5pt, dy: y - 5pt, circle(radius: 5pt, fill: r.at(4), stroke: none))
      place(top + left, dx: lw + pw + 8pt, dy: y - 8pt, text(size: 14pt, fill: ink)[#r.at(5)])
    }
  })
}


#let motion-geometry(k: 30pt, moving: true) = {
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
    if moving { place(top + left, poly(arc(0, 2 * calc.pi, n: 72), (paint: c-conf.lighten(35%), thickness: 2.2pt))) }
    if moving { place(top + left, poly(arc(ang - half-slow, ang + half-slow), (paint: c-fixed, thickness: 4pt))) }
    // Hai phản xạ bậc một: tường x = 0 và tường y = 5 (điểm phản xạ tính theo nguồn ảnh).
    for wp in ((0.0, 2.877), (1.952, 5.0)) {
      place(top + left, line(start: P(..src), end: P(..wp), stroke: (paint: ink2, thickness: 1pt, dash: "dashed")))
      place(top + left, line(start: P(..wp), end: P(..mic), stroke: (paint: ink2, thickness: 1pt, dash: "dashed")))
    }
    place(top + left, line(start: P(..src), end: P(..mic), stroke: 1.6pt + ink))
    let (mx, my) = P(..mic)
    place(top + left, dx: mx - 5pt, dy: my - 5pt, circle(radius: 5pt, fill: ink))
    place(top + left, dx: mx + 6pt, dy: my + 2pt, text(size: 13pt)[micro])
    let (sx, sy) = P(..src)
    place(top + left, dx: sx - 6pt, dy: sy - 6pt, circle(radius: 6pt, fill: ink2))
    place(top + left, dx: sx + 17pt, dy: sy - 24pt, text(size: 13pt)[người nói])
  })
}

// Cột số dùng chung miền đo trong mỗi bảng.
#let bar(value, color, max: 100, w: 68pt) = {
  let v = float(value.replace(",", "."))
  assert(v >= 0 and v <= max)
  box(width:w,height:9pt,fill:color.lighten(87%),baseline:1pt,
    rect(width:w*v/max,height:9pt,fill:color))
  h(5pt)
  text(weight:"semibold",fill:color,value)
}


// Biểu đồ hai điểm: mỗi hàng (nhãn, a, b, chữ a, chữ b, màu a, màu b, ghi chú). Hàng một phần tử là tiêu đề nhóm.
#let dumbbell(rows, xmin, xmax, ticks, lw: 150pt, pw: 300pt, nw: 150pt, rh: 28pt, ngap: 10pt, axis: none) = {
  let W = lw + pw + nw
  let n = rows.len()
  let H = n * rh + 24pt + (if axis != none { 18pt } else { 0pt })
  let px(v) = lw + (v - xmin) / (xmax - xmin) * pw
  block(width: W, height: H, {
    for t in ticks {
      place(top + left, dx: px(t), dy: 0pt, line(start: (0pt, 0pt), end: (0pt, n * rh), stroke: (paint: rgb("#e3e3e3"), thickness: 0.6pt)))
      place(top + left, dx: px(t) - 16pt, dy: n * rh + 3pt, box(width: 32pt, align(center, text(size: 13pt, fill: ink2)[#str(t).replace("-", "−")])))
    }
    if axis != none { place(top + left, dx: lw, dy: n * rh + 21pt, box(width: pw, align(center, text(size: 13pt, fill: ink2, axis)))) }
    for (i, r) in rows.enumerate() {
      let y = i * rh + rh / 2
      if r.len() == 1 {
        place(top + left, dx: 0pt, dy: y - 8pt, text(size: 14pt, weight: "bold", fill: ink, r.at(0)))
      } else {
        let (label, a, b, sa, sb, ca, cb, note) = r
        let lo = calc.min(a, b)
        let hi = calc.max(a, b)
        place(top + left, dx: 0pt, dy: y - 8pt, box(width: lw - 6pt, text(size: 14pt, fill: ink, label)))
        place(top + left, dx: px(lo), dy: y, line(length: px(hi) - px(lo), stroke: 3pt + rgb("#c9d3df")))
        place(top + left, dx: px(a) - 6pt, dy: y - 6pt, circle(radius: 6pt, fill: ca, stroke: none))
        place(top + left, dx: px(b) - 6pt, dy: y - 6pt, circle(radius: 6pt, fill: cb, stroke: none))
        let (sl, cl, sh, ch) = if a < b { (sa, ca, sb, cb) } else { (sb, cb, sa, ca) }
        place(top + left, dx: px(lo) - 50pt, dy: y - 8pt, box(width: 42pt, align(right, text(size: 13pt, weight: "semibold", fill: cl, sl))))
        place(top + left, dx: px(hi) + 9pt, dy: y - 8pt, text(size: 13pt, weight: "semibold", fill: ch, sh))
        place(top + left, dx: lw + pw + ngap, dy: y - 8pt, text(size: 14pt, fill: ink, note))
      }
    }
  })
}
