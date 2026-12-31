import Foundation

/// Bühne für einen Augenblick: sammelt Elemente und kennt Wort, Zeile und Fortschritt.
final class Stage {
    let i: Int, t: Double, c: LayoutContext, line: Range<Int>, lineNo: Int
    var out: [Sprite] = []
    var words: [Word] { c.timeline.words }
    var w: Word { words[i] }
    var hi: RGB { c.palette.highlight }
    var txt: RGB { c.palette.text }
    /// Schrift auf einer Fläche in der Hauptfarbe: hell, auf sehr hellen Farben dunkel
    var on: RGB { hi.light > 0.6 ? hi.mix(RGB(0x14101C), 0.88) : txt }
    /// Hauptfarbe auf hellem Papier: zu helle Töne werden dunkler
    var deep: RGB { hi.light > 0.5 ? hi.mix(RGB(0x1A1218), 1 - 0.36 / hi.light) : hi }
    var sec: RGB { c.palette.secondary }
    var S: Double { c.size }

    init(_ i: Int, _ t: Double, _ c: LayoutContext) {
        self.i = i; self.t = t; self.c = c
        let ws = c.timeline.words
        var a = i, b = i + 1
        while a > 0, ws[a - 1].line == ws[i].line { a -= 1 }
        while b < ws.count, ws[b].line == ws[i].line { b += 1 }
        line = a..<b; lineNo = ws[i].line
    }

    // MARK: Zeit
    func since(_ k: Int) -> Double { t - words[k].start }
    /// 0…1 seit Beginn des Worts k, hart gestartet und weich gebremst
    func p(_ k: Int, _ length: Double = 0.18) -> Double {
        let next = k + 1 < words.count ? words[k + 1].start : .infinity
        return Layout.ease(since(k) / max(0.03, min(length, (next - words[k].start) * 0.9)))
    }
    /// Anteil des Worts, der schon gesungen ist
    func sung(_ k: Int) -> Double { min(1, max(0, since(k) / max(0.05, words[k].end - words[k].start))) }
    func pop(_ x: Double) -> Double { if x <= 0 { return 0 }; if x >= 1 { return 1 }; let y = x - 1; return 1 + 2.4 * y * y * y + 1.4 * y * y }
    func mix(_ a: Double, _ b: Double, _ f: Double) -> Double { a + (b - a) * f }
    func smooth(_ x: Double) -> Double { Layout.smooth(x) }
    func rnd(_ k: Int, _ salt: UInt64) -> Double { Layout.noise(words[k], k, salt) }
    /// Fester Zufall pro Zeile, -1…1
    func lineRnd(_ salt: UInt64) -> Double { Layout.noise(words[line.lowerBound], lineNo &* 31, salt) }
    func pick(_ n: Int, _ salt: UInt64) -> Int { min(n - 1, Int((lineRnd(salt) + 1) / 2 * Double(n))) }

    // MARK: Wörter
    static let fillers = Set("the a an and or but of to in on at is are am was be it its it's i i'm im me my you your we us our he she they them this that for with from as so if can do will just over under der die das den dem des ein eine einen einem und oder aber von zu zum zur im in am an auf ist sind war bin bist ich mich mir mein meine du dich dir dein deine wir uns er sie es ihr so wenn dass für mit aus als wie nur noch schon da la le les de el un une et que y en".split(separator: " ").map(String.init))
    func plain(_ k: Int) -> String { words[k].text.lowercased().trimmingCharacters(in: .punctuationCharacters) }
    func filler(_ k: Int) -> Bool { Self.fillers.contains(plain(k)) }
    func icon(_ k: Int) -> String? { c.icons ? Pictograms.icon(words, k) : nil }
    func m(_ s: String, _ f: Face = .main) -> TextSize { c.measure(s, f) }
    /// Grösse, bei der der Text höchstens width breit wird
    func fit(_ s: String, _ size: Double, _ width: Double, _ f: Face = .main) -> Double { min(size, width / max(0.05, m(s, f).advance)) }
    func upper(_ k: Int) -> String { words[k].text.uppercased() }
    func joined(_ r: Range<Int>) -> String { r.map { words[$0].text }.joined(separator: " ") }
    /// Teilt die Zeile in Gruppen zu höchstens n Wörtern und liefert die Gruppe des aktuellen Worts
    func group(_ n: Int) -> (range: Range<Int>, index: Int) {
        let count = line.count, parts = max(1, Int((Double(count) / Double(n)).rounded(.up))), size = Int((Double(count) / Double(parts)).rounded(.up))
        let g = (i - line.lowerBound) / size
        let a = line.lowerBound + g * size
        return (a..<min(a + size, line.upperBound), g)
    }

    // MARK: Zeichnen
    @discardableResult
    func text(_ s: String, _ x: Double, _ y: Double, _ size: Double, _ color: RGB, _ alpha: Double = 1, face: Face = .main, rot: Double = 0, shear: Double = 0, _ change: (inout Sprite) -> Void = { _ in }) -> Double {
        let k = m(s, face)
        guard size > 0.0005, alpha > 0.002 else { return k.advance * size }
        var sp = Sprite(content: .text(s, face), x: x, y: y, w: k.imageW * size, h: k.imageH * size, rotation: rot, shear: shear, color: color, alpha: min(1, alpha))
        change(&sp); out.append(sp)
        return k.advance * size
    }
    func shape(_ k: Sprite.Content, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: RGB, _ alpha: Double = 1, rot: Double = 0, radius: Double = 0, stroke: Double = 0, _ change: (inout Sprite) -> Void = { _ in }) {
        guard w > 0.0002, h > 0.0002, alpha > 0.002 else { return }
        var sp = Sprite(content: k, x: x, y: y, w: w, h: h, rotation: rot, color: color, alpha: min(1, alpha))
        sp.radius = min(radius, min(w, h) / 2); sp.stroke = stroke
        change(&sp); out.append(sp)
    }
    func symbol(_ name: String, _ x: Double, _ y: Double, _ size: Double, _ color: RGB, _ alpha: Double = 1, rot: Double = 0, _ change: (inout Sprite) -> Void = { _ in }) {
        guard size > 0.0005, alpha > 0.002 else { return }
        var sp = Sprite(content: .icon(name), x: x, y: y, w: size, h: size, rotation: rot, color: color, alpha: min(1, alpha))
        change(&sp); out.append(sp)
    }
    func fill(_ color: RGB, _ alpha: Double = 1, kind: Sprite.Content = .label) { shape(kind, 0, 0, c.aspect + 0.02, 1.02, color, alpha) }

    /// Wort mit Piktogramm daneben, gemeinsam gedreht
    func iconWord(_ k: Int, _ x: Double, _ y: Double, _ size: Double, _ color: RGB, _ alpha: Double = 1, face: Face = .main, rot: Double = 0, shear: Double = 0, _ change: (inout Sprite) -> Void = { _ in }) {
        guard let ic = icon(k) else { text(words[k].text, x, y, size, color, alpha, face: face, rot: rot, shear: shear, change); return }
        let a = m(words[k].text, face).advance, g = 0.18, n = 0.62, total = a + g + n, left = rnd(k, 5) < 0 ? 1.0 : -1.0
        let tx = left * (total - a) / 2 * size, ix = -left * (total - n) / 2 * size
        text(words[k].text, x + tx * cos(rot), y + tx * sin(rot), size, color, alpha, face: face, rot: rot, shear: shear, change)
        symbol(ic, x + ix * cos(rot), y + ix * sin(rot), n * size, color, alpha, rot: rot, change)
    }
    func iconWidth(_ k: Int, _ face: Face = .main) -> Double { m(words[k].text, face).advance + (icon(k) == nil ? 0 : 0.8) }

    /// Einzelne Buchstaben mit ihrer Lage im Wort. Verbundene Schriften bleiben ganz.
    func letters(_ s: String, _ face: Face = .main) -> [(s: String, x: Double)] {
        let joinedScript = s.unicodeScalars.contains { (0x0590...0x08FF).contains($0.value) || (0x0900...0x0DFF).contains($0.value) || (0x0E00...0x0EFF).contains($0.value) }
        guard !joinedScript, s.count > 1, s.count < 28 else { return [(s, 0)] }
        let total = m(s, face).advance
        var prefix = "", out: [(String, Double)] = []
        for ch in s {
            let before = prefix.isEmpty ? 0 : m(prefix, face).advance
            prefix.append(ch)
            let after = m(prefix, face).advance
            out.append((String(ch), (before + after) / 2 - total / 2))
        }
        return out
    }
    /// Zeichnet Buchstaben nacheinander; each liefert (Skalierung, Deckkraft, dx, dy) zum Fortschritt des Buchstabens
    func spell(_ s: String, _ x: Double, _ y: Double, _ size: Double, _ color: RGB, _ alpha: Double = 1, face: Face = .main, rot: Double = 0, shear: Double = 0,
                        start: Double, step: Double, length: Double = 0.12, _ change: (inout Sprite) -> Void = { _ in },
                        _ each: (Double) -> (Double, Double, Double, Double)) {
        let ls = letters(s, face)
        for (n, l) in ls.enumerated() {
            let q = min(1, max(0, (start - Double(n) * step) / length))
            guard q > 0 else { continue }
            let (k, a, dx, dy) = each(q), lx = l.x * size + dx, ly = dy
            text(l.s, x + lx * cos(rot) - ly * sin(rot), y + lx * sin(rot) + ly * cos(rot), size * k, color, alpha * a, face: face, rot: rot, shear: shear, change)
        }
    }
    /// Buchstabenabstand so, dass auch kurze Wörter rechtzeitig fertig sind
    func step(_ k: Int, _ want: Double = 0.03) -> Double {
        let d = (k + 1 < words.count ? words[k + 1].start : words[k].end + 0.5) - words[k].start
        return min(want, d * 0.5 / Double(max(1, words[k].text.count)))
    }
}
