import Foundation

public struct Word: Codable, Equatable {
    public var text: String
    public var start: Double
    public var end: Double
    public var line: Int
    public var isLastInLine: Bool
    public init(text: String, start: Double, end: Double, line: Int, isLastInLine: Bool = false) {
        self.text = text; self.start = start; self.end = end; self.line = line; self.isLastInLine = isLastInLine
    }
}

/// Zeitplan eines Songs. Vorlagen lesen nur daraus und führen nie eine eigene Stoppuhr.
public struct Timeline: Codable, Equatable {
    public var words: [Word]
    /// true: Zeiten pro Wort aus der Quelle, false: aus Zeilenzeiten geschätzt
    public var exact: Bool

    public init(words: [Word], exact: Bool) {
        var w = words.sorted { $0.start < $1.start }
        for i in w.indices {
            let next = i + 1 < w.count ? w[i + 1] : nil
            w[i].isLastInLine = next.map { $0.line != w[i].line } ?? true
            if let next { w[i].end = min(max(w[i].end, w[i].start + 0.02), max(next.start, w[i].start)) }
        }
        self.words = w
        self.exact = exact
    }

    /// Songtext, von dem nur die Reihenfolge bekannt ist: gleichmässig verteilt, bis die echten Zeiten gehört wurden.
    public static func untimed(_ lines: [[String]], duration: Double) -> Timeline {
        let l = lines.filter { !$0.isEmpty }, slot = max(0.5, duration - 4) / Double(max(1, l.count))
        return Timeline(words: l.enumerated().flatMap { n, w in w.enumerated().map { i, x in
            let step = min(0.35, slot / Double(w.count)), s = 2 + Double(n) * slot + Double(i) * step
            return Word(text: x, start: s, end: s + step, line: n)
        } }, exact: false)
    }

    /// Letztes Wort, das zur Zeit t schon begonnen hat.
    public func index(at t: Double) -> Int? {
        var lo = 0, hi = words.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if words[mid].start <= t { lo = mid + 1 } else { hi = mid }
        }
        return lo == 0 ? nil : lo - 1
    }

    /// Eigener Übungstext, im gleichmässigen Rhythmus.
    public static let demoLength = 8.5
    public static let demo: Timeline = {
        let t: [(String, Double, Int)] = [
            ("Tanz", 0, 0), ("im", 0.6, 0), ("Regen", 1.2, 0),
            ("die", 2.6, 1), ("Stadt", 3.2, 1), ("schläft", 3.8, 1), ("nie", 4.15, 1),
            ("Schmetterlinge", 5.6, 2), ("fliegen", 6.45, 2), ("heim", 6.85, 2),
        ]
        return Timeline(words: t.enumerated().map { i, w in
            Word(text: w.0, start: w.1, end: i + 1 < t.count ? t[i + 1].1 : demoLength, line: w.2)
        }, exact: true)
    }()
}
