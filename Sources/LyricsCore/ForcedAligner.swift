import Foundation

/// Sucht den Zeitpunkt jedes bekannten Buchstabens in der Ausgabe des Sprachmodells (CTC, Viterbi).
public enum ForcedAligner {
    public struct Token { public var id: Int; public var from, to: Double      // erlaubte Bilder, weiche Leitplanken
        public init(id: Int, from: Double, to: Double) { self.id = id; self.from = from; self.to = to } }

    /// emission: Zeilen = Bilder, Spalten = Zeichen (Logarithmus); id -1 = beliebiger Laut
    public static func run(emission e: [Float], classes: Int, tokens: [Token]) -> [(frame: Int, score: Double)]? {
        let T = e.count / classes, L = tokens.count * 2 + 1
        guard T > tokens.count, !tokens.isEmpty else { return nil }
        let neg: Float = -1e9
        var d = [Float](repeating: neg, count: L), next = d
        var back = [UInt8](repeating: 0, count: T * L)
        func value(_ t: Int, _ s: Int) -> Float {
            if s % 2 == 0 { return e[t * classes] }
            let id = tokens[s / 2].id
            return id < 0 ? 0 : e[t * classes + id]
        }
        func rail(_ t: Int, _ s: Int) -> Float {
            let x = Double(t), a = s % 2 == 1 ? s / 2 : max(0, s / 2 - 1), b = min(tokens.count - 1, s / 2)
            return (s > 0 && x < tokens[a].from) || (s < L - 1 && x > tokens[b].to) ? -3 : 0
        }
        d[0] = value(0, 0); d[1] = value(0, 1)
        for t in 1..<T {
            for s in 0..<L {
                var best = d[s], k: UInt8 = 0
                if s > 0, d[s - 1] > best { best = d[s - 1]; k = 1 }
                if s > 2, s % 2 == 1, tokens[s / 2].id != tokens[s / 2 - 1].id, d[s - 2] > best { best = d[s - 2]; k = 2 }
                next[s] = best <= neg / 2 ? neg : best + value(t, s) + rail(t, s)
                back[t * L + s] = k
            }
            swap(&d, &next)
        }
        var s = d[L - 1] >= d[L - 2] ? L - 1 : L - 2
        guard d[s] > neg / 2 else { return nil }
        var first = [Int](repeating: -1, count: tokens.count), sum = [Double](repeating: 0, count: tokens.count), n = sum
        for t in stride(from: T - 1, through: 0, by: -1) {
            if s % 2 == 1 { let k = s / 2; first[k] = t; sum[k] += Double(exp(value(t, s))); n[k] += 1 }
            s -= Int(back[t * L + s])
        }
        return tokens.indices.map { (first[$0], n[$0] > 0 ? sum[$0] / n[$0] : 0) }
    }

    /// Kleinbuchstaben a–z und Apostroph; andere Schriften werden in lateinische Laute umgeschrieben.
    public static func letters(_ w: String) -> String {
        var s = w.lowercased()
        for (a, b) in [("ß", "ss"), ("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("’", "'")] { s = s.replacingOccurrences(of: a, with: b) }
        s = s.applyingTransform(.toLatin, reverse: false)?.applyingTransform(.stripDiacritics, reverse: false)?.lowercased() ?? s
        return s.filter { ("a"..."z").contains($0) || $0 == "'" }.trimmingCharacters(in: CharacterSet(charactersIn: "'"))
    }

    /// Findet die Startzeit jedes Worts der Zeilen in einem Tonstück, das bei Songzeit origin beginnt.
    public static func words(emission: [Float], classes: Int, vocabulary: [Character: Int], origin: Double, frame: Double,
                             timeline t: Timeline, range: Range<Int>, shift: Double, margin: Double) -> [Int: (time: Double, score: Double)] {
        words(emission: emission, classes: classes, vocabulary: vocabulary, origin: origin, frame: frame, timeline: t, range: range, margin: margin) { _ in shift }
    }
    /// shift: Verschiebung der Zeile, die mit Wort i beginnt
    public static func words(emission: [Float], classes: Int, vocabulary: [Character: Int], origin: Double, frame: Double,
                             timeline t: Timeline, range: Range<Int>, margin: Double, shift: (Int) -> Double) -> [Int: (time: Double, score: Double)] {
        var tokens: [Token] = [], place: [(word: Int, first: Int, count: Int)] = []
        var i = range.lowerBound
        while i < range.upperBound {
            var j = i; while j < range.upperBound, t.words[j].line == t.words[i].line { j += 1 }
            let shift = shift(i), start = t.words[i].start + shift
            let end = max(j < t.words.count ? t.words[j].start + shift : t.words[j - 1].end + shift + 2, t.words[j - 1].start + shift + 0.5)
            let from = (start - margin - origin) / frame, to = (end + margin - origin) / frame
            tokens.append(Token(id: -1, from: from - 50, to: to))        // Zwischenrufe und Musik vor der Zeile
            for k in i..<j {
                let ids = letters(t.words[k].text).compactMap { vocabulary[$0] }
                if !ids.isEmpty { place.append((k, tokens.count, ids.count)) }
                tokens += ids.map { Token(id: $0, from: from, to: to) }
            }
            i = j
        }
        guard !place.isEmpty, let r = run(emission: emission, classes: classes, tokens: tokens) else { return [:] }
        var out: [Int: (time: Double, score: Double)] = [:]
        for p in place where r[p.first].frame >= 0 {
            let s = r[p.first..<p.first + p.count].map(\.score).reduce(0, +) / Double(p.count)
            out[p.word] = (origin + Double(r[p.first].frame) * frame, s)
        }
        return out
    }
}
