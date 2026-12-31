import Foundation

extension Stage {
    func draw(_ tpl: Template) {
        switch tpl {
        case .ship, .visual: break
        case .scatter: scatter()
        case .reel: reel()
        case .mosaic: mosaic()
        case .slant: slant()
        case .elastic: elastic()
        case .stomp: stomp()
        case .warp: warp()
        case .recoil: recoil()
        case .flex: flex()
        case .fisheye: fisheye(false)
        case .fisheyeVisual: fisheye(true)
        case .glide: glide()
        case .iris: iris()
        case .followFocus: followFocus()
        case .constellation: constellation()
        case .echo: echo()
        case .prism: prism()
        case .hinge: hinge()
        case .torque: torque()
        case .rush: rush()
        case .broadside: broadside()
        case .typeset: typeset()
        case .clippings: clippings()
        case .silver: silver()
        case .highlighter: highlighter()
        case .portal: portal()
        case .storyboard: storyboard()
        case .script: script()
        case .cutscene: cutscene()
        case .arcade: arcade()
        }
    }

    // MARK: Wörter

    func scatter() {
        let q = p(i, 0.24)
        for k in max(line.lowerBound, i - 3)..<i {
            let age = i - k, side = (k - line.lowerBound) % 2 == 0 ? 1.0 : -1.0
            let slot = { (a: Int) -> (Double, Double, Double, Double) in
                a == 0 ? (0, 0.06, 0.15, 1) : a == 1 ? (side * 0.34, -0.13, 0.075, 1) : a == 2 ? (side * 0.40, -0.27, 0.068, 0.85) : (side * 0.52, -0.42, 0.06, 0) }
            let a = slot(age - 1), b = slot(age)
            text(words[k].text, mix(a.0, b.0, q) * S, mix(a.1, b.1, q) * S, fit(words[k].text, mix(a.2, b.2, q) * S, 0.7), hi.mix(sec, age == 1 ? q : 1), mix(a.3, b.3, q), rot: rnd(k, 1) * 0.14 * (age == 1 ? q : 1))
        }
        let size = fit(w.text, 0.15 * S, c.aspect * 0.7), a = m(w.text), rot = -0.05 + rnd(i, 2) * 0.04
        let x = (1 - q) * 0.42 * S, y = 0.06 * S + (1 - q) * 0.16 * S
        text(w.text, x, y, size, hi, min(1, q * 1.4), rot: rot * q)
        let f = Layout.ease((since(i) - 0.08) / 0.2), fw = (a.advance + 0.32) * size * f, fh = size * 1.25
        shape(.round, x, y, fw, fh, sec, f, rot: rot + 0.03, radius: 0.004, stroke: 0.0045)
        symbol("sparkle", x + fw / 2, y - fh / 2, size * 0.34 * f, sec, f, rot: 0.3)
    }

    func reel() {
        // Fährt fast dauernd: der Übergang verteilt sich über das halbe Wort
        let next = i + 1 < words.count ? words[i + 1].start : w.start + 1
        let d = max(0.12, min(0.55, (next - w.start) * 0.8)), cam = Double(i) - 1 + smooth(since(i) / d * 0.5 + 0.5) * 2 - 1 + (since(i) >= d ? 0 : 0)
        let drift = min(0.12, max(0, since(i) - d) * 0.05)
        for k in max(0, i - 3)...min(words.count - 1, i + 2) {
            if k > i, words[k].start - w.end > 3 { continue }
            let s = Double(k) - cam - drift, q = exp(-pow(abs(s), 1.3) * 1.15)
            text(words[k].text, 0, (s < 0 ? -1 : 1) * 0.21 * pow(abs(s), 0.72) * S, fit(words[k].text, 0.17 * q * S, c.aspect * 0.8, .light), hi.mix(sec, min(1, abs(s) * 0.7)), max(0, 1.15 - abs(s) * 0.42), face: .light, rot: rnd(k, 1) * 0.06 * min(1, q * 1.3))
        }
    }

    func mosaic() {
        if pick(2, 3) == 0 {        // riesig, vom Rand abgeschnitten
            let q = p(i, 0.26), a = m(w.text)
            if i > line.lowerBound, q < 1 { text(words[i - 1].text, -0.7 * q * c.aspect, 0, fit(words[i - 1].text, 0.52, 1.6), hi, 1 - q) { $0.blur = 0.05 * q } }
            let size = filler(i) ? 0.2 : min(0.56, c.aspect * 1.15 / a.advance)
            text(w.text, (1 - q) * 0.5 + rnd(i, 2) * 0.08, 0.02, size, filler(i) ? sec : hi, min(1, q * 1.3), rot: rnd(i, 4) * 0.05) { $0.blur = 0.06 * (1 - q) }
            if let ic = icon(i) { symbol(ic, c.aspect / 2 - 0.16, -0.36, 0.17 * pop(since(i) / 0.25), hi) }
            return
        }
        // Farbige Felder: Teilung wandert mit jedem Wort
        let q = p(i, 0.28), A = c.aspect
        func cut(_ k: Int, _ s: UInt64) -> Double { k < 0 ? 0 : rnd(k, s) }
        let vx = mix(cut(i - 1, 11), cut(i, 11), q) * 0.22 * A, hy = mix(cut(i - 1, 12), cut(i, 12), q) * 0.2, gap = 0.012
        let cells: [(Double, Double, Double, Double)] = [(-A / 2, -0.5, vx, hy), (vx, -0.5, A / 2, hy), (vx, hy, A / 2, 0.5), (-A / 2, hy, vx, 0.5)]
        let cols = [hi, sec, txt, hi.mix(sec, 0.5)]
        for n in 0..<4 {
            let r = cells[n], cx = (r.0 + r.2) / 2, cy = (r.1 + r.3) / 2, cw = r.2 - r.0 - gap, ch = r.3 - r.1 - gap
            let active = (i - line.lowerBound) % 4 == n
            shape(.label, cx, cy, cw, ch, cols[n], active ? 0.95 : 0.4)
            let k = line.lowerBound + (i - line.lowerBound) / 4 * 4 + n
            guard k <= i, k < line.upperBound else { continue }
            let z = k == i ? q : 1, dark = RGB(0x1A1016)
            text(words[k].text, cx, cy, fit(words[k].text, min(0.2, ch * 0.5), cw * 0.8) * (0.6 + 0.4 * z), dark, z)
            if k == i, let ic = icon(k) { symbol(ic, cx + cw / 2 - 0.06, cy - ch / 2 + 0.06, 0.07 * z, dark) }
        }
    }

    func slant() {
        let g = group(4), place: [(Double, Double)] = [(-0.13, -0.16), (0.17, -0.03), (-0.15, 0.09), (0.12, 0.22)], cols = [sec, hi, txt]
        let zoom = g.range.count == 1 ? 1.7 : 1 + 0.35 * Double(max(0, 3 - (i - g.range.lowerBound))) / 3
        for k in g.range where k <= i {
            let n = k - g.range.lowerBound, s = upper(k), size = fit(s, 0.17 * zoom * S, c.aspect * 0.62, .condensed)
            let o = g.range.count == 1 ? (0.0, 0.0) : place[n % 4]
            spell(s, o.0 * zoom * S, o.1 * zoom * S * 0.95, size, cols[(k - line.lowerBound) % 3], face: .condensed, rot: n % 2 == 0 ? -0.09 : -0.2, shear: 0.12, start: since(k), step: step(k), length: 0.09) { _ in } _: { (0.8 + 0.2 * $0, $0, 0, (1 - $0) * 0.03) }
        }
        leaving(0.12) { s, q in s.y += q * 0.5; s.alpha *= 1 - q }
    }

    /// Zeichnet beim Zeilenwechsel die letzte Zeile noch kurz weiter und schickt sie weg.
    func leaving(_ length: Double, _ change: (inout Sprite, Double) -> Void) {
        guard i == line.lowerBound, i > 0, since(i) < length, w.start - words[i - 1].end < 1.4 else { return }
        let old = Stage(i - 1, w.start - 0.0005, c)
        old.draw(current)
        let q = Layout.ease(since(i) / length)
        out = old.out.map { var s = $0; change(&s, q); return s } + out
    }
    var current: Template { Layout.active }

    // MARK: Dehnen und Zuschlagen

    func elastic() {
        let x = since(i), q = p(i, 0.07), wobble = min(1, x / 0.45), kick = 1 + 0.16 * (1 - wobble) * cos(x * 26) * (x < 0.45 ? 1 : 0)
        let size = fit(w.text, 0.17 * S, c.aspect * 0.72), a = m(w.text), W = (a.advance + 0.5) * size * mix(0.75, 1, q) * kick, H = size * 1.32 / kick, rot = -0.1
        shape(.round, 0, 0.05 * S, W, H, hi, 1, rot: rot, radius: 0.012) { $0.warp = .arc(2.6) }
        text(w.text, 0, 0.05 * S, size * mix(0.8, 1, q), on, 1, rot: rot) { $0.warp = .arc(2.6) }
        for n in 0..<2 {
            let d = 0.03 + 0.03 * Double(n), l = 0.045 * pop(x / 0.2)
            shape(.round, W / 2 * cos(rot) + d, 0.05 * S - H / 2 - 0.075 + W / 2 * sin(rot) * 0.6 + Double(n) * 0.03, 0.009, l, hi, 1, rot: 0.6 + 0.35 * Double(n), radius: 0.005)
        }
        if i > line.lowerBound {
            let s = joined(max(line.lowerBound, i - 3)..<i)
            text(s, -0.02 * S, -0.16 * S - (1 - q) * -0.04, fit(s, 0.066 * S, 0.9), sec, q, rot: rot * 0.8)
        }
    }

    func stomp() {
        let g = group(3), n = i - g.range.lowerBound
        let ys = g.range.count == 1 ? [0.0] : g.range.count == 2 ? [-0.17, 0.12] : [-0.29, -0.02, 0.27]
        for k in g.range where k <= i {
            let j = k - g.range.lowerBound, big = !filler(k), side = (k % 2 == 0 ? -1.0 : 1.0), A = c.aspect
            let size = fit(words[k].text, big ? 0.27 * S : 0.085 * S, A * 0.6), fade = k == i ? 1.0 : mix(1, 0.4, n > j ? p(i, 0.2) : 0)
            spell(words[k].text, side * (big ? 0.09 : 0.26) * A * 0.8, ys[min(j, ys.count - 1)] * S, size, big ? hi : sec, fade, rot: big ? side * 0.1 : 0, start: since(k), step: step(k, 0.035), length: 0.16) { _ in } _: { (pop($0), min(1, $0 * 3), 0, 0) }
        }
        leaving(0.3) { s, q in s.y += q * q * 1.1; s.rotation += q * 0.12 }
    }

    func warp() {
        let g = group(3), kind = min(3, Int((Layout.noise(words[g.range.lowerBound], g.range.lowerBound, 9) + 1) * 2)), s = joined(g.range), A = c.aspect, q = p(g.range.lowerBound, 0.25)
        let done = joined(g.range.lowerBound..<(i + 1))
        switch kind {
        case 0:     // breit über alles, Buchstaben werden gezogen
            let size = fit(s, 0.3 * S, A * 0.9)
            let ls = letters(s), reveal = Double(done.count) - (1 - p(i, 0.2)) * Double(w.text.count)
            for (n, l) in ls.enumerated() where Double(n) < reveal {
                let z = min(1, reveal - Double(n)), squash = 1 + 0.5 * (1 - z)
                text(l.s, l.x * size, 0, size, Double(n) > Double(done.count - w.text.count) - 1 ? hi : sec, z) { $0.h *= squash * 1.25; $0.w *= 2 - squash }
            }
        case 1:     // gewölbte Fläche
            let W = 0.95 * S * q
            shape(.round, 0, 0, W, 0.55 * S, hi, 1, radius: 0.012) { $0.warp = .sphere(0.75) }
            text(done, 0, 0, fit(s, 0.16 * S, 0.8 * S), on, p(i, 0.15)) { $0.warp = .sphere(0.75) }
        case 2:     // Bogen
            let size = fit(s, 0.15 * S, A * 0.75)
            text(done, 0, 0.02, size * mix(0.85, 1, p(i, 0.15)), hi, 1) { $0.warp = .arc(1.1 * S) }
        default:    // Noten in den Ecken
            text(done, 0, 0, fit(s, 0.17 * S, A * 0.72), hi, 1)
            for (n, e) in [(-1.0, -1.0), (1, -1), (-1, 1), (1, 1)].enumerated() { symbol(n % 2 == 0 ? "music.note" : "music.quarternote.3", e.0 * 0.4 * A * S, e.1 * 0.3 * S, 0.1 * pop((since(g.range.lowerBound) - Double(n) * 0.05) / 0.25), sec, rot: 0.12 * sin(t * 5 + Double(n))) }
        }
    }

    func recoil() {
        let q = p(i, 0.12), kind = Int((rnd(i, 8) + 1) * 1.5), from = i % 2 == 0 ? -1.0 : 1.0
        let size = fit(w.text, 0.21 * S, c.aspect * 0.66, .black), over = from * -0.03 * sin(min(1, since(i) / 0.3) * .pi)
        let x = from * (1 - q) * 0.9 + over
        switch kind {
        case 0:
            text(w.text, x, 0, size * 0.85, hi, 1, face: .black) { $0.warp = .arc(0.62 * S) }
            for s in [-1.0, 1.0] { symbol("sparkle", s * (m(w.text, .black).advance * size * 0.42 + 0.08), -0.1 * S, 0.07 * pop((since(i) - 0.1) / 0.2), sec) }
        case 1:
            iconWord(i, x, 0, fit(w.text, 0.2 * S, c.aspect * 0.55, .black), hi, 1, face: .black)
        default:    // durchgeschnitten
            let cut = Layout.ease((since(i) - 0.16) / 0.16) * 0.055 * S
            text(w.text, x + cut, 0, size * 1.15, hi, 1, face: .black) { $0.crop = [0, 0.5] }
            text(w.text, x - cut, 0, size * 1.15, hi, 1, face: .black) { $0.crop = [0.5, 1] }
        }
    }

    func flex() {
        let g = group(4), n = g.range.count, A = c.aspect
        if n <= 2 {         // zwei Wörter füllen das Bild
            for k in g.range where k <= i {
                let j = Double(k - g.range.lowerBound), q = p(k, 0.22), on = k == i
                text(words[k].text, 0, n == 1 ? 0 : (j - 0.5) * 0.4 * S, fit(words[k].text, 0.38 * S, A * 0.72, .black), on ? hi : sec, q, face: on ? .black : .main, shear: on ? 0.22 * q : 0.1) { $0.w *= on ? 0.8 + 0.3 * q : 1 }
            }
            return
        }
        let rows = [g.range.lowerBound..<(g.range.lowerBound + (n + 1) / 2), (g.range.lowerBound + (n + 1) / 2)..<g.range.upperBound]
        let base = 0.125 * S
        for (r, row) in rows.enumerated() where row.lowerBound <= i {
            func wide(_ k: Int) -> Double { k == i ? 1 + 0.32 * p(i, 0.2) : k == i - 1 ? 1.32 - 0.32 * p(i, 0.2) : 1 }
            let shown = row.filter { $0 <= i }
            let total = shown.reduce(0) { $0 + (m(words[$1].text).advance * wide($1) + 0.26) * base * ($1 == i ? p(i, 0.2) : 1) } - 0.26 * base, k0 = min(1, A * 0.86 / max(total, 0.01))
            var x = -total * k0 / 2
            for k in shown {
                let f = wide(k), W = m(words[k].text).advance * f * base * k0
                text(words[k].text, x + W / 2, (Double(r) - 0.5) * 0.18 * S, base * k0, k == i ? hi : sec, k == i ? p(i, 0.12) : 1, shear: (f - 1) * 0.7) { $0.w *= f }
                x += W + 0.26 * base * k0
            }
        }
    }

    // MARK: Kamera und Linse

    func fisheye(_ visual: Bool) {
        let q = p(i, 0.32), cam = Double(i) - 1 + q, R = 0.42 * S
        for k in max(0, i - 3)...min(words.count - 1, i + 1) {
            if k > i, words[k].start - w.end > 3 { continue }
            let s = Double(k) - cam
            let y = visual ? (s < 0 ? 0.13 + s * 0.2 : 0.13 + s * 0.3) : s * 0.23, near = max(0, 1 - abs(s))
            let size = fit(words[k].text, (visual ? mix(0.085, 0.17, near) : mix(0.13, 0.165, near)) * S, 0.95 * S), a = max(0, min(1, visual ? (s > 0.5 ? 0 : 2.6 + s) : 1.7 - abs(s)))
            let col = sec.mix(hi, near)
            let bend: (inout Sprite) -> Void = { $0.warp = .sphere(R); $0.blur = 0 }
            if visual { iconWord(k, 0, y * S, size, col, a, bend) } else { text(words[k].text, 0, y * S, size, col, a, bend) }
        }
        if !visual { for s in [-1.0, 1.0] { shape(.round, s * R * 1.12, 0, 0.005, 0.12 * S * (0.4 + 0.6 * abs(sin(cam * .pi / 2))), sec, 0.5, radius: 0.0025) } }
    }

    func glide() {
        let g = group(2), s = joined(g.range), prev = g.range.lowerBound > line.lowerBound, q = Layout.ease(since(g.range.lowerBound) / 0.5)
        let slow = since(g.range.lowerBound), thin = g.index % 2 == 0
        if prev {
            let old = joined(max(line.lowerBound, g.range.lowerBound - g.range.count)..<g.range.lowerBound)
            text(old, 0.02 * slow, mix(0.05, -0.2, q) * S, fit(old, 0.22 * S, c.aspect * 0.75, thin ? .main : .light) * mix(1, 0.85, q), hi.mix(sec, q), mix(1, 0.5, q), face: thin ? .main : .light, rot: -0.04)
        }
        let done = joined(g.range.lowerBound..<(i + 1)), size = fit(s, 0.23 * S, c.aspect * 0.78, thin ? .light : .main) * (0.94 + 0.02 * min(4, slow))
        text(done, -0.015 * slow, (prev ? mix(0.45, 0.13, q) : 0) * S, size, thin ? hi : sec, min(1, q * 1.5) * (0.4 + 0.6 * p(i, 0.2)), face: thin ? .light : .main, rot: lineRnd(4) * 0.05) { $0.blur = 0.05 * (1 - q) }
        if i + 1 < line.upperBound, g.range.upperBound == i + 1 { text(words[i + 1].text, 0.12 * S, 0.34 * S, 0.045 * S, sec, 0.55, face: thin ? .main : .light) }
    }

    func iris() {
        let last = i == line.upperBound - 1 && line.count > 2
        if last {           // alles schnappt zu einem Block zusammen
            let q = Layout.ease(since(i) / 0.25), head = joined(max(line.lowerBound, i - 4)..<i), size = fit(upper(i), 0.24 * S, 0.95 * S)
            text(head, 0, -0.12 * S * q, fit(head, 0.085 * S, 0.95 * S), hi, q)
            text(upper(i), 0, 0.03 * S, size * mix(1.5, 1, q), sec, q)
            return
        }
        let q = p(i, 0.25), turn = Double(i - line.lowerBound) - 1 + q
        shape(.ring, 0, 0, 0.88 * S, 0.62 * S, sec, 0.35, rot: -0.35 + turn * 0.25, stroke: 0.006)
        for k in max(line.lowerBound, i - 4)..<i {
            let ang = -0.4 - 0.62 * (Double(i - 1 - k) + q), e = k == i - 1 ? q : 1
            text(words[k].text, 0.38 * S * cos(ang) * e, 0.29 * S * sin(ang) * e, fit(words[k].text, mix(0.15, 0.072, e) * S, 0.42 * S), hi, 0.9 - 0.12 * Double(i - 1 - k), rot: (ang + .pi / 2) * 0.55 * e)
        }
        text(w.text, 0, 0, fit(w.text, 0.16 * S, 0.62 * S) * mix(0.4, 1, q), hi, q)
        if i + 1 < line.upperBound { text(words[i + 1].text, 0.06 * S, 0.17 * S, 0.055 * S, sec, q * 0.8) }
    }

    func followFocus() {
        let size = 0.16 * S, gap = 0.28 * size, rowH = 0.21 * S
        // Lage aller Wörter der Zeile, umgebrochen
        func place(_ r: Range<Int>) -> [(k: Int, x: Double, y: Double)] {
            var x = 0.0, y = 0.0, o: [(Int, Double, Double)] = []
            for k in r { let a = m(words[k].text).advance * size; if x > 0, x + a > 1.25 * S { x = 0; y += rowH }; o.append((k, x + a / 2, y)); x += a + gap }
            return o.map { (k: $0.0, x: $0.1, y: $0.2) }
        }
        let here = place(line), q = p(i, 0.35), a = here[max(0, i - line.lowerBound - 1)], b = here[i - line.lowerBound]
        let cx = mix(a.x, b.x, q), cy = mix(i == line.lowerBound ? -rowH : a.y, b.y, q), tilt = -0.05 + 0.03 * lineRnd(2)
        func put(_ k: Int, _ x: Double, _ y: Double, _ col: RGB, _ al: Double, _ far: Double) {
            let px = x - cx, py = y - cy
            text(words[k].text, px * cos(tilt) - py * sin(tilt), px * sin(tilt) + py * cos(tilt), size, col, al, rot: tilt) { $0.blur = 0.045 * far }
        }
        for w0 in here where w0.k <= i + 1 {
            let d = min(1, hypot(w0.x - cx, (w0.y - cy) * 1.6) / 0.95)
            put(w0.k, w0.x, w0.y, w0.k == i ? sec.mix(hi, 0.35 * q) : hi, w0.k > i ? 0.35 : w0.k == i ? 0.4 + 0.6 * q : 1, w0.k > i ? 1 : d * d)
        }
        if line.lowerBound > 0, w.start - words[line.lowerBound - 1].end < 3 {
            let old = Stage(line.lowerBound - 1, t, c).line, pl = place(old), bottom = pl.last!.y
            for o in pl { put(o.k, o.x, o.y - bottom - rowH * 1.05, sec, 0.6, 0.8) }
        }
    }

    func constellation() {
        for n in 0..<46 {   // Funken
            let a = Double((n * 7919) % 997) / 997, b = Double((n * 104729) % 991) / 991, x = (a + t * (0.004 + 0.012 * b)).truncatingRemainder(dividingBy: 1)
            shape(.soft, (x - 0.5) * c.aspect, (b - 0.5) + 0.02 * sin(t * 0.7 + Double(n)), 0.02 + 0.014 * a, 0.02 + 0.014 * a, n % 3 == 0 ? sec : hi, 0.35 + 0.4 * abs(sin(t * 1.3 + Double(n))))
        }
        let eye = line.first { ["eye", "eyes", "auge", "augen"].contains(plain($0)) || ["see", "look", "seh", "schau", "blick"].contains(plain($0)) }
        let q = p(i, 0.3), dots: (inout Sprite) -> Void = { $0.cells = 26 }
        if let eye, i >= eye - 1 {
            let o = Layout.ease(since(max(eye - 1, line.lowerBound)) / 0.5), y = 0.09 * S
            for k in 0..<4 { let f = Double(k) / 3, z = 1 - 0.13 * Double(k); shape(.ring, 0, y, 1.05 * S * z, 0.44 * S * o * z, hi.mix(sec, f * 0.7), 1, stroke: 1) }
            let px = 0.13 * sin(t * 0.9) * S
            shape(.round, px, y, 0.34 * S, 0.34 * S * min(1, o * 1.1), sec, 1, radius: 1); shape(.round, px * 1.12, y, 0.14 * S, 0.14 * S * o, RGB(0x0A0608), 1, radius: 1)
            shape(.soft, px * 1.12 - 0.03, y - 0.04, 0.07, 0.07, RGB(0xFFFFFF), 0.9)
        } else {
            let turn = (Double(i) + q) * 0.35, side = 0.5 * S
            for e in 0..<4 { for d in 0..<14 {      // drehender Rahmen aus Punkten
                let u = Double(d) / 14 - 0.5, base: (Double, Double) = [(u, -0.5), (0.5, u), (-u, 0.5), (-0.5, -u)][e], x = base.0 * side * 1.3, y = base.1 * side
                shape(.round, x * cos(turn) - y * sin(turn), x * sin(turn) + y * cos(turn), 0.009, 0.009, sec, 0.55, radius: 1)
            } }
        }
        let up = eye != nil && i >= (eye ?? 0) - 1
        for k in max(line.lowerBound, i - 3)..<i {
            let ang = -.pi / 2 - 0.62 * (Double(i - k) - 1 + q) + 0.3, r = (up ? 0.36 : 0.32) * S
            text(words[k].text, r * 1.35 * cos(ang), r * sin(ang) - (up ? 0.02 : 0), fit(words[k].text, 0.095 * S, 0.4), sec, 0.95 - 0.22 * Double(i - 1 - k), rot: ang + .pi / 2, dots)
        }
        let y = up ? 0.33 * S : 0, size = fit(w.text, 0.17 * S, 0.8 * S)
        shape(.soft, 0, y, m(w.text).advance * size * 1.7 + 0.1, size * 2.6, hi, 0.28 * q)
        text(w.text, 0, y, size * mix(1.5, 1, q), hi, q, dots)
    }

    // MARK: Ebenen und Tiefe

    func echo() {
        let x = since(i), q = p(i, 0.14), fan = sin(min(1, x / 0.55) * .pi), rot = -0.06 + rnd(i, 3) * 0.04, size = fit(w.text, 0.165 * S, c.aspect * 0.7)
        if fan > 0.01 { for n in (1...4).reversed() { text(w.text, Double(n) * 0.034 * fan * S, -Double(n) * 0.03 * fan * S, size, sec, (0.75 - 0.14 * Double(n)) * min(1, fan * 2), face: .outline, rot: rot - 0.015 * Double(n) * fan) } }
        text(w.text, 0.007, 0.008, size, sec, 0.7 * q, rot: rot)
        text(w.text, 0, (1 - q) * 0.05, size * mix(0.85, 1, q), hi, q, rot: rot)
        if i > line.lowerBound { let s = joined(max(line.lowerBound, i - 3)..<i); text(s, 0, -0.18 * S, fit(s, 0.068 * S, 0.9), sec, q) }
    }

    func prism() {
        let q = p(i, 0.16), size = fit(w.text, 0.18 * S, c.aspect * 0.7), rot = -0.07 + rnd(i, 3) * 0.03, n = 9, dark = hi.mix(RGB(0x000000), 0.55)
        for k in (1...n).reversed() {
            let f = Double(k) * 0.0042 * S * q, col = k > 6 ? dark : k > 3 ? sec : txt
            text(w.text, f * 0.75, f + (1 - q) * 0.03, size, col, q, rot: rot)
        }
        text(w.text, 0, (1 - q) * 0.03, size, hi, q, rot: rot)
        symbol("sparkle", m(w.text).advance * size / 2 + 0.05 * S, -0.13 * S, 0.06 * S * pop((x01(i) - 0.1) / 0.25), sec)
        if i > line.lowerBound { let s = joined(max(line.lowerBound, i - 3)..<i); text(s, -0.03, -0.24 * S, fit(s, 0.056 * S, 0.9), sec, q) }
    }
    func x01(_ k: Int) -> Double { min(1, max(0, since(k))) }

    func hinge() {
        // Zwei Wände stossen an einer senkrechten Kante zusammen; jede Zeile baut an der anderen Wand weiter.
        var from = i, rows = 0
        while from > 0, rows < 8, words[from].start - words[from - 1].end < 3 { from -= 1; rows += 1 }
        func h(_ k: Int) -> (size: Double, H: Double) { let s = min(0.34, 0.78 / max(0.4, m(upper(k)).advance)); return (s, s * 0.86) }
        func wall(_ k: Int) -> Double { words[k].line % 2 == 0 ? -1 : 1 }
        var bottom: [Double: Double] = [-1: 0, 1: 0], pos: [Int: Double] = [:]
        for k in from...i {
            let s = wall(k), x = h(k)
            if k == words.indices.first(where: { words[$0].line == words[k].line && $0 >= from }), k > from { bottom[s] = max(bottom[s]!, bottom[-s]! - x.H) }
            pos[k] = bottom[s]! + x.H / 2; bottom[s]! += x.H
        }
        let grow = p(i, 0.1), cam = Layout.ease(since(i) / 0.42), prevY = i > from ? pos[i - 1]! : pos[i]!
        let focus = mix(prevY, pos[i]!, cam) - 0.12, side = i > from ? mix(wall(i - 1), wall(i), cam) : wall(i)
        let yaw = side * 0.42, back = 0.55 + 0.12 * Double(min(4, i - from))
        for k in from...i {
            let s = wall(k), x = h(k), size = x.size * (k == i ? mix(0.3, 1, grow) : 1), str = upper(k)
            // Wand: Schrift beginnt an der Kante und läuft in die Tiefe
            let a = s * 0.62 + yaw, u = SIMD3(cos(a), 0, sin(a) * s), mid = m(str).advance * size / 2 + 0.015
            let o = u * (s * mid) + SIMD3(0, pos[k]! - focus, back)
            text(str, 0, 0, size, k == i ? hi : hi.mix(sec, 0.6), k == i ? 1 : max(0.12, 0.62 - 0.07 * Double(i - k))) { $0.warp = .plane(Plane(o * self.S, u: u, v: [0, 1, 0])) }
        }
    }

    func torque() {
        let q = p(i, 0.24), n = i - line.lowerBound
        if n % 3 == 0 {     // schlicht und allein
            text(w.text, 0, -0.02, fit(w.text, 0.15 * S, c.aspect * 0.6) * mix(1.4, 1, q), hi, q, rot: rnd(i, 2) * 0.12); return
        }
        let spin = (1 - q) * 1.5 + 0.35 * sin(t * 1.1), size = fit(w.text, 0.18 * S, 0.8 * S)
        for k in (0..<8).reversed() {
            let z = Double(k) * 0.011, u = SIMD3(cos(spin), 0.06, sin(spin)), nrm = SIMD3(-sin(spin), 0, cos(spin))
            text(w.text, 0, 0, size, k == 0 ? hi : k > 5 ? hi.mix(RGB(0), 0.5) : sec, q) { $0.warp = .plane(Plane(SIMD3(0, -0.12 * self.S, 0) + nrm * z, u: u)) }
        }
        for k in max(line.lowerBound, i - 2)..<i {  // klappen kopfüber nach unten
            let d = Double(i - k) - 1 + q, flip = min(.pi, d * 2.4)
            text(words[k].text, 0, 0, fit(words[k].text, 0.1 * S, 0.6), sec, max(0, 1 - d * 0.42)) { $0.warp = .plane(Plane(SIMD3(0.03 * d, (0.02 + 0.13 * d) * self.S, 0), u: [1, 0.07 * d, 0], v: SIMD3(0, cos(flip), sin(flip) * 0.8))) }
        }
    }

    func rush() {
        let q = p(i, 0.24), cam = Double(i) - 1 + q
        for n in 0..<26 where q < 1 {   // Striche wie beim Sternenflug
            let a = Double(n) * 2.39996 + rnd(i, 1), r0 = 0.22 + 0.5 * Double((n * 37) % 23) / 23 + q * 0.35, l = 0.07 * (1 - q) + 0.004
            shape(.round, r0 * 1.4 * cos(a), r0 * sin(a), l, 0.0028, sec, 0.8 * (1 - q), rot: atan2(sin(a), 1.4 * cos(a)), radius: 0.0014)
        }
        for k in (max(0, i - 1)...min(words.count - 1, i + 2)).reversed() {
            let s = Double(k) - cam
            if k > i, words[k].start - words[k - 1].end > 3 { continue }
            let z = s < 0 ? s * 1.35 : s * 2.4, x = s <= 0 ? 0 : 0.34 * s, y = s <= 0 ? 0.03 - s * 0.35 : -0.33 * s
            let al = s < 0 ? max(0, 1 + s * 1.4) : max(0, 1 - s * 0.3), zoom = S, lay: (inout Sprite) -> Void = { let px = $0.x; $0.x = 0; $0.y = 0; $0.warp = .plane(Plane(SIMD3(x + px, y, z) * zoom)) }
            iconWord(k, 0, 0, fit(words[k].text, 0.17 * S, c.aspect * 0.66, .black), s < 0.5 ? hi : sec, al, face: .black, lay)
        }
    }

    // MARK: Papier und Druck

    func broadside() {
        // Grosse Wörter ziehen als Band vorbei, Füllwörter kleben als Schild darauf
        var big = i; while big > 0, filler(big), words[big - 1].line == words[big].line { big -= 1 }
        let isTag = big != i || filler(i), q = p(big, 0.26), A = c.aspect
        func huge(_ k: Int, _ x: Double, _ a: Double) {
            let s = fit(words[k].text, 0.42 * S, A * 0.86)
            text(words[k].text, x + 0.012, 0.014, s, sec, a); text(words[k].text, x, 0, s, hi, a)
        }
        if q < 1, big > 0, let old = (max(0, big - 4)..<big).last(where: { !filler($0) }) { huge(old, -q * A * 0.95, 1) }
        if !filler(big) { huge(big, (1 - q) * A * 0.95, isTag ? 0.55 : 1) }
        if isTag {
            let z = pop(since(i) / 0.2), size = 0.13 * S, W = (m(w.text).advance + 0.5) * size, r = 0.1 + rnd(i, 2) * 0.1
            shape(.page, 0.02, 0.01, W * z, size * 1.5 * z, txt, 0.96, rot: r)
            text(w.text, 0.02, 0.01, size * z, hi, 1, rot: r)
        }
    }

    func typeset() {
        let q = min(1, since(i) / 0.2), size = 0.095 * S, a = m(w.text).advance * size
        if q < 1 {          // Seiten rattern durch, ein dunkler Balken huscht darüber
            let flick = Int(since(i) * 45)
            for n in -2...2 { let k = min(words.count - 1, max(0, i + n * 3 + flick)); text(joined(k..<min(words.count, k + 3)), Double(n) * 0.31 + 0.2 * q, Double((flick + n) % 3 - 1) * 0.05, 0.045 * S, sec, 0.5 * (1 - q)) { $0.blur = 0.01 } }
            shape(.round, mix(-0.55, 0.6, q), 0, 0.5 * S, 0.12 * S, RGB(0x0A0A0A), 1 - q * q, radius: 0.03) { $0.blur = 0.05 }
        }
        let on = Layout.ease((since(i) - 0.05) / 0.15), mark = w.isLastInLine || rnd(i, 6) > 0.35
        if mark { shape(.label, -a / 2 * (1 - on) , 0, (a + 0.05) * on, size * 1.25, hi, 0.45) }
        text(w.text, 0, 0, size, mark ? txt : hi, on)
    }

    static let filler1 = "It was still early when the first trams crossed the bridge and the river carried the light away"
    static let page: [String] = [
        "The letter had been lying on the table since the morning, and nobody had dared to open it before the evening train arrived",
        "along the harbour wall the lamps were lit one after another, while the last boats turned slowly towards the open water and",
        "she counted the windows of the old house again, although she knew very well that there were eleven on the northern side",
        "in the afternoon the wind had changed; it brought the smell of rain and the sound of a distant radio across the empty yard",
        "for a long time he said nothing, folded the newspaper twice and looked at the clock as if it owed him an explanation",
        "between the gardens a narrow path led up to the station, where the timetable had not been correct for several years",
        "somebody had left a chair in the middle of the square, and by noon it had become the most discussed object in the town",
        "the bookseller closed his shop at seven, carried the boxes inside and left one lamp burning above the row of atlases",
        "later they would all remember the evening differently, but everyone agreed about the colour of the sky above the roofs",
    ]

    func clippings() {
        fill(RGB(0xE9E3EC), 1, kind: .paper)
        let q = p(i, 0.3), size = 0.052 * S, gap = 0.3
        func centre(_ k: Int) -> Double { var x = 0.0; for j in line where j < k { x += (m(words[j].text).advance + gap) * size }; return x + m(words[k].text).advance * size / 2 }
        let cam = mix(centre(max(line.lowerBound, i - 1)), centre(i), q), ink = RGB(0x4A1D2B)
        let push = max(0, (m(w.text).advance + 0.3) * fit(w.text, 0.098 * S, 0.9) - m(w.text).advance * size) / 2 * q
        for k in line where k != i { text(words[k].text, centre(k) - cam + (k < i ? -push : push), 0, size, ink, 0.9) { $0.blur = min(0.012, abs(centre(k) - cam) * 0.012) } }
        for n in -4...4 where n != 0 {
            let s = Self.page[(n + 40 + lineNo * 3) % 9], y = Double(n) * 0.092 * S
            text(s, -cam * 0.6 + 0.1 * Double(n % 3), y, 0.04 * S, ink, 0.62, face: .main) { $0.blur = 0.004 + 0.004 * Double(abs(n)) }
        }
        let z = fit(w.text, 0.098 * S, 0.9) * mix(0.55, 1, q), W = (m(w.text).advance + 0.3) * z
        shape(.label, 0, 0, W * mix(0.7, 1, q), z * 1.15, sec, 0.96); text(w.text, 0, 0, z, deep.mix(ink, 0.25), 1)
        fill(RGB(0x000000), 0)
    }

    func silver() {
        let black = lineNo % 2 == 0, bg = RGB(black ? 0 : 0xFAFAFA), ink = RGB(black ? 0xF2F2F2 : 0x0C0C0C), open = Layout.ease(since(line.lowerBound) / 0.45)
        if open < 1, line.lowerBound > 0 { fill(ink) ; shape(.round, 0, 0, 2.4 * open * c.aspect, 2.4 * open * c.aspect, bg, 1, radius: 9) { $0.blur = 0.05 } } else { fill(bg) }
        let g = group(2), s = joined(g.range.lowerBound..<(i + 1)).uppercased(), full = joined(g.range).uppercased(), size = min(0.36, c.aspect * 0.62 / m(full, .serif).advance), q = p(i, 0.25)
        let draw: (inout Sprite) -> Void = { $0.h *= 1.75 }
        text(s, 0.006, 0, size, ink, 0.35, face: .serif, rot: -0.02) { $0.h *= 1.75; $0.blur = 0.03 }
        text(s, 0, 0, size * mix(1.05, 1, q), ink, 0.45 + 0.55 * q, face: .serif, rot: -0.02, draw)
        // Metall: Verlauf nach unten
        for n in 0..<10 { let a = 0.5 + 0.05 * Double(n); text(s, 0, 0, size, bg, 0.075 * Double(n), face: .serif, rot: -0.02) { $0.h *= 1.75; $0.crop = [a, a + 0.0502] } }
    }

    func highlighter() {
        fill(RGB(0xF4F1EC), 1, kind: .page)
        let q = Layout.ease(since(line.lowerBound) / 0.32), size = 0.062 * S, rowH = 0.088 * S, ink = deep.mix(RGB(0x2A0A10), 0.45)
        let slide = (1 - q) * 1.2, x0 = -0.32 * S + lineRnd(3) * 0.12
        for n in -6...6 where n != 0 {
            text(Self.page[(n + 60 + lineNo * 5) % 9], 0.06 * Double((n * 7) % 5) - slide * 0.3, Double(n) * rowH + slide, size, ink, 0.8, face: .serif, shear: (n + lineNo) % 5 == 0 ? 0.2 : 0) { $0.blur = 0.02 * (1 - q) }
        }
        var xs: [(Int, Double, Double)] = [], x = x0
        for k in line { let a = m(words[k].text).advance * size * 0.95; xs.append((k, x, a)); x += a + 0.26 * size }
        let shift = max(0, xs.first { $0.0 == i }!.1 + 0.1 - 0.45 * S) * q       // lange Zeilen wandern mit
        let last = xs.first { $0.0 == i }!, to = last.1 + last.2 * sung(i)
        text(String(Self.page[(lineNo + 4) % 9].prefix(38)), x0 - shift - m(String(Self.page[(lineNo + 4) % 9].prefix(38)), .serif).advance * size / 2 - 0.02, slide, size, ink, 0.8, face: .serif) { $0.blur = 0.02 * (1 - q) }
        shape(.round, (x0 + to) / 2 - shift, 0.004 + slide, to - x0 + 0.02, size * 1.12, sec, 0.9, rot: -0.004, radius: 0.012)
        for e in xs { text(words[e.0].text, e.1 + e.2 / 2 - shift, slide, size * 0.95, RGB(0x22080E), 1) { $0.blur = 0.02 * (1 - q) } }
        text(Self.page[(lineNo + 7) % 9], x - shift + m(Self.page[(lineNo + 7) % 9], .serif).advance * size / 2, slide, size, ink, 0.8, face: .serif) { $0.blur = 0.02 * (1 - q) }
    }

    // MARK: Fenster und Szenen

    func portal() {
        let q = p(i, 0.26), size = fit(w.text, 0.135 * S, c.aspect * 0.6), W = (m(w.text).advance + 0.75) * size, H = size * 1.75, rot = (1 - q) * -0.16
        for k in max(line.lowerBound, i - 2)..<i {
            let d = Double(i - k) - 1 + q, sz = size * 0 + 0.062 * S, w0 = (m(words[k].text).advance + 0.8) * sz, e = min(1, d)
            let x = 0.17 * max(0, d - 1) * S + 0.02, y = mix(0.05, -0.17, e) * S - max(0, d - 1) * 0.09 * S, a = max(0, 0.75 - 0.32 * (d - 1)) * e
            shape(.round, x, y, w0, sz * 1.7, sec, a * 0.35, radius: 1); text(words[k].text, x, y, sz, txt, a); arrow(x - w0 / 2 - 0.035, y, 0.036, a)
        }
        let y = 0.05 * S
        if q < 1 { shape(.round, 0.01, y, W * 1.05, H * 1.06, sec, 1 - q, rot: rot * 0.4, radius: 0.01, stroke: 0.003) }
        shape(.round, 0, y, W, H, hi, min(1, q * 2), rot: rot, radius: mix(0.008, H / 2, q))
        text(w.text, 0, y, size, on, min(1, q * 2), rot: rot); arrow(-W / 2 - 0.065 * S, y, 0.07 * S * q, 1)
    }
    func arrow(_ x: Double, _ y: Double, _ s: Double, _ a: Double) { shape(.round, x, y, s, s, hi, a, radius: 1); symbol("arrow.up.right", x, y, s * 0.5, on, a) }

    func code(_ r: Range<Int>) -> [(s: String, icon: String?, col: RGB, k: Int)] {
        let ks = Array(r.prefix(6)); var o: [(String, String?, RGB, Int)] = []
        let clean = { (k: Int) in self.words[k].text.trimmingCharacters(in: .punctuationCharacters) }
        for (n, k) in ks.enumerated() {
            let lastOne = n == ks.count - 1
            if ks.count == 1 { o.append(("// ", nil, sec, k)); o.append((clean(k), icon(k), hi, k)); break }
            o.append((clean(k), icon(k), n == 0 ? sec : hi, k))
            o.append((lastOne ? (n >= 2 ? ");" : "();") : n == ks.count - 2 && ks.count > 2 ? "(" : ".", nil, txt, k))
        }
        return o.map { (s: $0.0, icon: $0.1, col: $0.2, k: $0.3) }
    }
    func script() {
        let size0 = 0.088 * S, q = Layout.ease(since(line.lowerBound) / 0.25)
        func row(_ r: Range<Int>, _ y: Double, _ scale: Double, _ a: Double, _ blur: Double, _ typed: Bool) {
            let parts = code(r), W = parts.reduce(0) { $0 + m($1.s, .mono).advance + ($1.icon == nil ? 0 : 0.95) }, size = min(size0, c.aspect * 0.84 / W) * scale
            var x = -W * size / 2
            for pt in parts {
                if typed, pt.k > i { break }
                var s = pt.s; if typed, pt.k == i { s = String(s.prefix(max(1, Int((Double(s.count) * min(1, since(i) / 0.16)).rounded(.up))))) }
                if let ic = pt.icon { symbol(ic, x + 0.42 * size, y, 0.72 * size, sec, a) { $0.blur = blur }; x += 0.95 * size }
                let ad = m(s, .mono).advance * size; text(s, x + ad / 2, y, size, pt.col, a, face: .mono) { $0.blur = blur }; x += ad
            }
            if typed, Int(t * 2.2) % 2 == 0 || since(i) < 0.3 { shape(.label, x + 0.33 * size, y, 0.55 * size, 1.05 * size, sec) }
        }
        var r = line
        for n in 1...3 where r.lowerBound > 0 {
            r = Stage(r.lowerBound - 1, t, c).line
            let d = Double(n) - 1 + q
            row(r, 0.1 * S - (0.125 * d - 0.012 * d * d) * S, 1 - 0.17 * d, max(0, 0.95 - 0.3 * d), 0.004 * d, false)
        }
        row(line, 0.1 * S, 1, 1, 0, true)
    }

    func cutscene() {
        let g = group(3), first = g.range.lowerBound, x = since(first), q = Layout.ease(x / 0.3), s = joined(first..<(i + 1)), kind = abs(first &* 7 &+ lineNo) % 8, A = c.aspect
        let W = min(1.42, A * 0.9) * S, H = 0.86 * S, dark = RGB(0x0E0D10), light = RGB(0xE9E8EC), night = [1, 4].contains(kind)
        if kind == 3 { fill(light) } else { shape(.round, 0, 0, W, H, night ? dark : light, 1, radius: 0.02) }
        let ink = deep.mix(RGB(0x200810), 0.5)
        switch kind {
        case 0:     // Textauswahl
            let size = fit(joined(g.range), 0.13 * S, W * 0.7), a = m(s).advance * size
            shape(.label, 0, 0, a + 0.02, size * 1.15, sec, 0.55); text(s, 0, 0, size, ink); shape(.label, a / 2 + 0.012, 0, 0.005, size * 1.3, hi)
        case 1:     // Stadtplan mit Route
            for n in 0..<9 { let o = (Double(n) - 4) * 0.17; shape(.label, o * S, 0, 0.004, H, hi, 0.35); if abs(o) < 0.42 { shape(.label, 0, o * S, W, n % 3 == 0 ? 0.012 : 0.004, hi, 0.35) } }
            shape(.label, 0.1, 0, 0.014, H * 1.02, hi, 0.5, rot: 0.6)
            let l1 = min(1, x / 0.5), l2 = max(0, min(1, x / 0.5 - 1))
            shape(.round, -0.34, 0.18 - 0.17 * l1, 0.014, 0.34 * l1 + 0.014, sec, 1, radius: 0.007); shape(.round, -0.34 + 0.21 * l2, 0.01, 0.42 * l2 + 0.014, 0.014, sec, 1, radius: 0.007)
            shape(.round, -0.34 + 0.42 * l2, l2 > 0 ? 0.01 : 0.35 - 0.34 * l1, 0.042, 0.042, RGB(0xFFFFFF), 1, radius: 1); shape(.round, -0.34 + 0.42 * l2, l2 > 0 ? 0.01 : 0.35 - 0.34 * l1, 0.03, 0.03, RGB(0x3478F6), 1, radius: 1)
            text(s, -W / 2 + 0.08 + m(s).advance * 0.045 * S, H / 2 - 0.12, 0.09 * S, txt)
        case 2:     // Fotostapel mit grossen Piktogrammen
            for n in 0..<3 {
                let z = pop((x - Double(n) * 0.12) / 0.25), r = [0.09, -0.12, -0.03][n], k = min(first + n, line.upperBound - 1)
                shape(.round, Double(n - 1) * 0.03, -0.06, 0.74 * z, 0.52 * z, RGB(0xFFFFFF), 1, rot: r, radius: 0.006); shape(.round, Double(n - 1) * 0.03, -0.06, 0.7 * z, 0.48 * z, [hi, sec, ink][n], 1, rot: r, radius: 0.003)
                symbol(icon(k) ?? "music.note", Double(n - 1) * 0.03, -0.06, 0.24 * z, n == 0 ? on : n == 1 ? ink : RGB(0xFFFFFF), 1, rot: r)
            }
            text(s, 0, H / 2 - 0.1, fit(s, 0.095 * S, W * 0.85), ink)
        case 3:     // Laufbänder
            let band = (joined(line) + " · "), rep = String(repeating: band, count: max(2, 60 / max(1, band.count)))
            for n in -3...3 { let a = m(rep).advance * 0.085; text(rep, (n % 2 == 0 ? 1 : -1) * ((t * 0.16).truncatingRemainder(dividingBy: 1) - 0.5) * 0.4, Double(n) * 0.13 * S, 0.085 * S * min(1, W * 1.5 / a * 1.4), n % 2 == 0 ? ink : deep, 0.85, rot: -0.12) }
            let z = fit(s, 0.1 * S, A * 0.75); shape(.round, 0, 0, (m(s).advance + 0.8) * z, z * 1.7, sec, 1, radius: 1); text(s, 0, 0, z, ink)
        case 4:     // Kamera
            shape(.round, 0, -0.04, 0.62 * S, 0.5 * S, RGB(0x1D1B20), 1, radius: 0.05)
            for (a, b) in [(-1.0, -1.0), (1, -1), (-1, 1), (1, 1)] { shape(.label, a * 0.17, b * 0.12 - 0.04, 0.05, 0.004, txt); shape(.label, a * 0.195, b * 0.12 - 0.04 - b * 0.02, 0.004, 0.044, txt) }
            symbol("plus", 0, -0.04, 0.05, sec); text(s, 0, -0.04, fit(s, 0.15 * S, 0.54 * S) * mix(1.3, 1, p(i, 0.2)), hi, 1, rot: -0.06)
            shape(.round, 0, H / 2 - 0.075, 0.09, 0.09, txt, 1, radius: 1, stroke: 0.006); shape(.round, 0, H / 2 - 0.075, 0.07, 0.07, hi, 1, radius: 1)
        case 5:     // Bildbearbeitung
            shape(.round, 0, -0.02, 0.98 * S * q, 0.62 * S, RGB(0xFFFFFF), 1, rot: 0.05, radius: 0.016); shape(.label, 0.002, 0.02, 0.94 * S * q, 0.5 * S, dark, 1, rot: 0.05)
            for n in 0..<3 { shape(.round, -0.44 + Double(n) * 0.03, -0.325 + 0.0015 * Double(n), 0.018, 0.018, [RGB(0xFF5F57), RGB(0xFEBC2E), RGB(0x28C840)][n], 1, radius: 1) }
            text(s, 0, 0.02, fit(s, 0.16 * S, 0.84 * S), hi, 1, rot: 0.05)
            shape(.round, 0, H / 2 - 0.06, 0.4, 0.07, RGB(0xFFFFFF), 1, radius: 1); for n in 0..<5 { shape(.round, -0.12 + 0.06 * Double(n), H / 2 - 0.06, 0.03, 0.03, [hi, sec, txt, ink, dark][n], 1, radius: 1) }
        case 6:     // Spielautomat
            for (n, k) in g.range.enumerated() {
                let cx = (Double(n) - Double(g.range.count - 1) / 2) * 0.42 * S, spin = max(0, 1 - since(k) / 0.35), cell = 0.13 * S
                for r in -1...1 { let j = (k + r + words.count) % words.count, o = (spin * 6).truncatingRemainder(dividingBy: 1); text(words[k <= i ? j : (k + Int(t * 14) + r) % words.count].text, cx, (Double(r) + (k <= i ? o : (t * 14).truncatingRemainder(dividingBy: 1))) * cell, fit(words[j].text, 0.075 * S, 0.36 * S), r == 0 && spin == 0 ? ink : deep, r == 0 ? 1 : 0.3) }
                shape(.round, cx, 0, 0.38 * S, cell, sec, 0.3, radius: 0.012)
            }
        default:    // Nachricht
            let size = fit(joined(g.range), 0.1 * S, W * 0.7), b = (m(s).advance + 0.9) * size
            shape(.round, 0, 0, b * pop(x / 0.25), size * 1.9, sec, 1, radius: 0.05); text(s, 0, 0, size, ink)
        }
    }

    func arcade() {
        let q = p(i, 0.12), px: (inout Sprite) -> Void = { $0.cells = -15 }, y = icon(i) == nil ? 0.0 : 0.2 * S
        for n in 0..<18 { let a = Double((n * 73) % 101) / 101, b = ((Double((n * 31) % 97) / 97) + t * 0.05).truncatingRemainder(dividingBy: 1), s = 0.008; shape(.label, ((a - 0.5) * c.aspect / s).rounded() * s, ((b - 0.5) / s).rounded() * s, s, s, sec, 0.5) }
        if let ic = icon(i) { let hop = (abs(sin(min(1, since(i) / 0.5) * .pi)) * 0.05 * 60).rounded() / 60; symbol(ic, 0, -0.1 * S - hop, 0.36 * S * q, hi) { $0.cells = -20 } }
        text(upper(i), 0.012, y + 0.012, fit(upper(i), 0.17 * S, c.aspect * 0.8), sec, q * 0.6, px)
        text(upper(i), 0, y, fit(upper(i), 0.17 * S, c.aspect * 0.8), hi, q, px)
        let n = i - line.lowerBound + 1; for k in 0..<line.count { shape(.label, (Double(k) - Double(line.count - 1) / 2) * 0.035, 0.4 * S, 0.024, 0.024, k < n ? hi : sec, k < n ? 1 : 0.25) }
    }
}
