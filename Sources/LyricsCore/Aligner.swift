import Foundation

public struct HeardWord: Equatable {
    public var text: String
    public var start: Double     // Songzeit
    public init(text: String, start: Double) { self.text = text; self.start = start }
}

/// Ordnet gehörte Wörter dem bekannten Songtext zu und berichtigt damit die Zeiten.
public enum Aligner {
    public struct Result {
        /// Wortnummer → gehörte Startzeit
        public var anchors: [Int: Double]
        /// Typische Abweichung (gehört minus Zeitplan) und ihre Streuung
        public var offset: Double
        public var spread: Double
    }

    static func normal(_ s: String) -> [Character] {
        Array(s.lowercased().folding(options: .diacriticInsensitive, locale: nil).filter { $0.isLetter || $0.isNumber })
    }

    /// Ähnlichkeit 0…1 über die Editierdistanz; Slang und Verhörer sollen noch passen.
    static func similarity(_ a: [Character], _ b: [Character]) -> Double {
        if a == b { return 1 }
        if a.isEmpty || b.isEmpty { return 0 }
        var row = Array(0...b.count)
        for i in 1...a.count {
            var diag = row[0]; row[0] = i
            for j in 1...b.count {
                let up = row[j]
                row[j] = min(up + 1, row[j - 1] + 1, diag + (a[i - 1] == b[j - 1] ? 0 : 1)); diag = up
            }
        }
        return 1 - Double(row[b.count]) / Double(max(a.count, b.count))
    }

    /// window: grösste erlaubte Abweichung zum Zeitplan in Sekunden
    public static func align(_ heard: [HeardWord], to t: Timeline, shift: Double = 0, window: Double = 4) -> Result {
        let empty = Result(anchors: [:], offset: 0, spread: .infinity)
        let h = heard.map { (normal($0.text), $0.start) }.filter { !$0.0.isEmpty }
        guard let first = h.first?.1, let last = h.last?.1 else { return empty }
        let ids = t.words.indices.filter { t.words[$0].start + shift > first - window && t.words[$0].start + shift < last + window }
        guard !ids.isEmpty else { return empty }
        let words = ids.map { (normal(t.words[$0].text), t.words[$0].start + shift) }
        let n = h.count, m = words.count
        var score = [Float](repeating: 0, count: (n + 1) * (m + 1)), step = [UInt8](repeating: 0, count: (n + 1) * (m + 1))
        for i in 1...n { for j in 1...m {
            let at = i * (m + 1) + j, d = abs(h[i - 1].1 - words[j - 1].1)
            var match: Float = -9
            if d < window {
                let s = similarity(h[i - 1].0, words[j - 1].0)
                if s >= 0.6 { match = Float(2 * s - 0.9 - 0.25 * d / window + (words[j - 1].0.count <= 2 ? -0.4 : 0)) }
            }
            let a = score[at - m - 2] + match, b = score[at - m - 1], c = score[at - 1]
            if a > b && a > c { score[at] = a; step[at] = 1 } else if b >= c { score[at] = b; step[at] = 2 } else { score[at] = c; step[at] = 3 }
        } }
        var i = n, j = m, pairs: [(Int, Double, Double)] = []
        while i > 0 && j > 0 {
            switch step[i * (m + 1) + j] {
            case 1: pairs.append((ids[j - 1], h[i - 1].1, h[i - 1].1 - words[j - 1].1)); i -= 1; j -= 1
            case 2: i -= 1
            default: j -= 1
            }
        }
        guard pairs.count >= 3 else { return empty }
        // Ausreisser verwerfen: was gegenüber den Nachbarn stark abweicht, war meist ein Verhörer.
        pairs.reverse()
        let keep = pairs.indices.filter { k in
            let near = pairs[max(0, k - 4)...min(pairs.count - 1, k + 4)].map(\.2)
            return abs(pairs[k].2 - median(near)) < 0.9
        }.map { pairs[$0] }
        guard keep.count >= 3 else { return empty }
        let off = median(keep.map(\.2))
        return Result(anchors: Dictionary(uniqueKeysWithValues: keep.map { ($0.0, $0.1) }), offset: off + shift, spread: median(keep.map { abs($0.2 - off) }))
    }

    public static func median(_ v: [Double]) -> Double { v.isEmpty ? 0 : v.sorted()[v.count / 2] }

    /// Was die gehörten Zeilen über den Song verraten: Verschiebung am Zeilenanfang und Tempo in der Zeile.
    public struct Trend {
        public var lines: [(start: Double, shift: Double)] = []
        public var stretch = 1.0
        /// Verschiebung der Wörter nach dem ersten
        public var body: Double?
        public func shift(near t: Double, otherwise prior: Double) -> Double {
            guard lines.count >= 2 else { return prior }
            return median(lines.sorted { abs($0.start - t) < abs($1.start - t) }.prefix(7).map(\.shift))
        }
    }

    public static func trend(_ anchors: [Int: Double], _ t: Timeline) -> Trend {
        var r = Trend(), body: [(x: Double, y: Double)] = []
        for l in lines(of: t) {
            let start = t.words[l.lowerBound].start
            if let a = anchors[l.lowerBound] { r.lines.append((start, a - start)) }
            for i in l.dropFirst() { if let a = anchors[i] { body.append((t.words[i].start - start, a - start)) } }
        }
        // Das erste Wort trägt in vielen Quellen nur die Zeilenzeit. Die übrigen Wörter bekommen daher eine eigene Gerade.
        guard body.count >= 12 else { return r }
        func fit(_ b: Double) -> (a: Double, error: Double) {
            let a = median(body.map { $0.y - b * $0.x })
            return (a, body.map { min(0.8, abs($0.y - b * $0.x - a)) }.reduce(0, +) / Double(body.count))
        }
        var best = (b: 1.0, f: fit(1))
        for k in 0...21 {
            let b = 0.65 + Double(k) * 0.05, f = fit(b)
            if f.error < best.f.error * 0.93 { best = (b, f) }
        }
        r.stretch = best.b; r.body = best.f.a
        return r
    }

    /// Text ohne Zeiten: Jede Zeile rückt dorthin, wo sie zwischen den gehörten Zeilen liegen muss.
    public static func rebase(_ t: Timeline, _ anchors: [Int: Double]) -> Timeline {
        let all = lines(of: t)
        let known: [(at: Double, move: Double)] = all.compactMap { l in l.first { anchors[$0] != nil }.map { (t.words[$0].start, anchors[$0]! - t.words[$0].start) } }
        guard let first = known.first, let last = known.last else { return t }
        var w = t.words
        for l in all {
            let at = w[l.lowerBound].start
            let a = known.last { $0.at <= at } ?? first, b = known.first { $0.at > at } ?? last
            let f = b.at > a.at ? min(1, max(0, (at - a.at) / (b.at - a.at))) : 0, move = a.move + (b.move - a.move) * f
            for i in l { w[i].start += move; w[i].end += move }
        }
        return Timeline(words: w, exact: false)
    }

    public static func lines(of t: Timeline) -> [Range<Int>] {
        var out: [Range<Int>] = [], i = 0
        while i < t.words.count {
            var j = i; while j < t.words.count, t.words[j].line == t.words[i].line { j += 1 }
            out.append(i..<j); i = j
        }
        return out
    }

    /// Setzt gehörte Zeiten ein und überträgt Verschiebung und Tempo auf noch nicht gehörte Zeilen.
    /// prior: übliche Verschiebung aus früheren Songs
    public static func apply(_ anchors: [Int: Double], to t: Timeline, prior: Double = 0, trend given: Trend? = nil) -> Timeline {
        var words = t.words
        let all = lines(of: t), tr = given ?? trend(anchors, t)
        for (n, l) in all.enumerated() {
            let keys = l.filter { anchors[$0] != nil }
            if keys.isEmpty {
                let s = t.words[l.lowerBound].start, shift = tr.shift(near: s, otherwise: prior)
                var stretch = tr.stretch
                // Nicht über den Anfang der nächsten Zeile hinaus dehnen
                if n + 1 < all.count {
                    let room = t.words[all[n + 1].lowerBound].start - s, span = t.words[l.upperBound - 1].start - s
                    if stretch > 1, span > 0 { stretch = max(1, min(stretch, room * 0.92 / span)) }
                }
                let general = tr.lines.count >= 2 ? median(tr.lines.map(\.shift)) : shift
                for i in l {
                    // Örtliche Abweichung dieser Songstelle auch auf die übrigen Wörter übertragen
                    let move = i == l.lowerBound ? shift : (tr.body.map { $0 + (shift - general) * 0.5 } ?? shift)
                    words[i].start = s + move + (t.words[i].start - s) * stretch
                }
                continue
            }
            for i in l {
                if let a = anchors[i] { words[i].start = a; continue }
                let old = t.words[i].start
                switch (keys.last { $0 < i }, keys.first { $0 > i }) {
                case let (b?, a?):
                    let from = t.words[b].start, to = t.words[a].start, f = to > from ? (old - from) / (to - from) : 0.5
                    words[i].start = anchors[b]! + (anchors[a]! - anchors[b]!) * f
                case let (b?, nil): words[i].start = anchors[b]! + (old - t.words[b].start) * tr.stretch
                case let (nil, a?): words[i].start = anchors[a]! - (t.words[a].start - old) * tr.stretch
                default: break
                }
            }
        }
        for i in words.indices.dropFirst() where words[i].start < words[i - 1].start + 0.04 { words[i].start = words[i - 1].start + 0.04 }
        for i in words.indices {
            let length = max(0.05, t.words[i].end - t.words[i].start)
            words[i].end = i + 1 < words.count && words[i + 1].line == words[i].line ? words[i + 1].start : words[i].start + length
        }
        return Timeline(words: words, exact: t.exact)
    }

    /// Überträgt gelernte Zeiten auf gleichlautende Zeilen, etwa den nächsten Refrain.
    public static func spread(_ anchors: [Int: Double], over t: Timeline) -> [Int: Double] {
        let all = lines(of: t), key = { (l: Range<Int>) in l.map { String(normal(t.words[$0].text)) }.joined(separator: " ") }
        var known: [String: [Double]] = [:]
        let full = apply(anchors, to: t), tr = trend(anchors, t)
        for l in all where l.count > 1 && anchors[l.lowerBound] != nil && l.filter({ anchors[$0] != nil }).count * 3 >= l.count * 2 {
            known[key(l)] = l.map { full.words[$0].start - full.words[l.lowerBound].start }
        }
        var out = anchors
        for l in all where !l.contains(where: { anchors[$0] != nil }) {
            guard let r = known[key(l)] else { continue }
            let s = t.words[l.lowerBound].start, at = s + tr.shift(near: s, otherwise: 0)
            for (n, i) in l.enumerated() { out[i] = at + r[n] }
        }
        return out
    }
}
