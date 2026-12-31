import Foundation
import NaturalLanguage

public enum LyricsParser {
    // MARK: LRC (Zeiten pro Zeile, optional <mm:ss.xx> pro Wort)

    public static func lrc(_ text: String, duration: Double) -> Timeline? {
        var lines: [(start: Double, text: String)] = []
        var offset = 0.0
        for raw in text.components(separatedBy: .newlines) {
            var rest = Substring(raw.trimmingCharacters(in: .whitespaces))
            if rest.lowercased().hasPrefix("[offset:"), let v = Double(rest.dropFirst(8).prefix { $0 != "]" }.trimmingCharacters(in: .whitespaces)) {
                offset = v / 1000; continue
            }
            var stamps: [Double] = []
            while rest.first == "[", let close = rest.firstIndex(of: "]"), let s = seconds(rest[rest.index(after: rest.startIndex)..<close]) {
                stamps.append(s)
                rest = rest[rest.index(after: close)...]
            }
            for s in stamps { lines.append((max(0, s - offset), rest.trimmingCharacters(in: .whitespaces))) }
        }
        lines.sort { $0.start < $1.start }
        var words: [Word] = [], exact = false
        let limits = lines.indices.map { $0 + 1 < lines.count ? lines[$0 + 1].start : max(duration, lines[$0].start + 4) }
        let rates = lines.indices.compactMap { i -> Double? in
            let w = weights(split(lines[i].text)).reduce(0, +)
            return w > 0 ? (limits[i] - lines[i].start) / w : nil
        }.sorted()
        let pace = rates.isEmpty ? 0.35 : rates[Int(Double(rates.count - 1) * 0.55)]
        for (i, line) in lines.enumerated() where !line.text.isEmpty {
            if let timed = inlineWords(line.text, start: line.start, limit: limits[i], line: i) {
                words += timed; exact = true
            } else {
                words += estimate(line.text, start: line.start, limit: limits[i], line: i, pace: pace)
            }
        }
        return words.isEmpty ? nil : Timeline(words: words, exact: exact)
    }

    static func seconds(_ s: Substring) -> Double? {
        let p = s.split(separator: ":")
        guard p.count == 2 || p.count == 3 else { return nil }
        var r = 0.0
        for x in p { guard let v = Double(x) else { return nil }; r = r * 60 + v }
        return r
    }

    static func inlineWords(_ text: String, start: Double, limit: Double, line: Int) -> [Word]? {
        guard text.contains("<"), text.contains(">") else { return nil }
        var out: [Word] = [], t = start, found = false
        for part in text.split(separator: "<", omittingEmptySubsequences: true) {
            var body = part
            if let close = part.firstIndex(of: ">"), let s = seconds(part[..<close]) {
                if !out.isEmpty { out[out.count - 1].end = s }
                t = s; found = true
                body = part[part.index(after: close)...]
            }
            let w = body.trimmingCharacters(in: .whitespaces)
            if !w.isEmpty { out.append(Word(text: w, start: t, end: limit, line: line)) }
        }
        return found && !out.isEmpty ? out : nil
    }

    // MARK: Schätzen, wenn es nur Zeilenzeiten gibt

    /// Gewichte an 66 Songs mit bekannten Wortzeiten eingestellt.
    static func weights(_ words: [String]) -> [Double] {
        var w = words.map { w -> Double in
            let pause = w.last.map { ",;.!?…".contains($0) } == true ? 1.0 : 0
            return 0.6 + Double(syllables(w)) + 0.16 * Double(w.count) + pause
        }
        if !w.isEmpty { w[w.count - 1] *= 1.5 }
        return w
    }

    /// pace: Sekunden pro Gewicht, typisch für diesen Song
    public static func estimate(_ text: String, start: Double, limit: Double, line: Int, pace: Double = 0.2) -> [Word] {
        let words = split(text), g = weights(words), sum = g.reduce(0, +)
        guard sum > 0 else { return [] }
        let sung = min((limit - start) * 0.95, sum * pace * 0.9)
        var t = start, out: [Word] = []
        for (w, x) in zip(words, g) {
            let d = sung * x / sum
            out.append(Word(text: w, start: t, end: t + d, line: line)); t += d
        }
        return out
    }

    public static func syllables(_ word: String) -> Int {
        let vowels = Set("aeiouyäöüàáâãåèéêëìíîïòóôõùúûýœæаеёиоуыэюя")
        var n = 0, prev = false
        for c in word.lowercased() {
            let v = vowels.contains(c)
            if v && !prev { n += 1 }
            prev = v
        }
        return n > 0 ? n : max(1, word.count / 2)
    }

    /// Schriften ohne Leerzeichen (Chinesisch, Japanisch, Thai, Khmer …)
    public static func isUnspaced(_ s: String) -> Bool {
        s.unicodeScalars.contains {
            switch $0.value {
            case 0x0E00...0x0EFF, 0x1000...0x109F, 0x1780...0x17FF, 0x3040...0x30FF, 0x3400...0x9FFF: return true
            default: return false
            }
        }
    }

    public static func split(_ text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).flatMap { chunk -> [String] in
            let s = String(chunk)
            guard isUnspaced(s) else {
                return s.contains(where: { $0.isLetter || $0.isNumber }) ? [s] : []
            }
            let tok = NLTokenizer(unit: .word)
            tok.string = s
            return tok.tokens(for: s.startIndex..<s.endIndex).map { String(s[$0]) }
        }
    }

    // MARK: "lyricsfile" von LRCLIB (YAML mit Zeiten pro Wort)

    public static func lyricsfile(_ yaml: String) -> Timeline? {
        var words: [Word] = []
        var line = -1, lineEnd = 0.0, inLines = false, inWords = false
        var pending: String?, glue = false

        func value(_ s: Substring) -> String { scalar(s.trimmingCharacters(in: .whitespaces)) }
        for raw in yaml.components(separatedBy: "\n") {
            let indent = raw.prefix { $0 == " " }.count
            let body = raw.dropFirst(indent)
            if indent == 0, !body.hasPrefix("-") {
                if body.hasPrefix("lines:") { inLines = true } else if !body.isEmpty { inLines = false }
                continue
            }
            guard inLines else { continue }
            if indent == 0 { line += 1; lineEnd = 0; inWords = false; glue = false; pending = nil; continue }
            if indent == 2, body.hasPrefix("words:") { inWords = true; continue }
            if indent == 2, body.hasPrefix("end_ms:") { lineEnd = (Double(value(body.dropFirst(7))) ?? 0) / 1000; continue }
            guard inWords else { continue }
            if body.hasPrefix("- text:") { pending = value(body.dropFirst(7)); continue }
            if body.hasPrefix("start_ms:"), let p = pending, let ms = Double(value(body.dropFirst(9))) {
                pending = nil
                let t = p.trimmingCharacters(in: .whitespaces)
                if t.isEmpty { glue = false; continue }
                if let l = words.last, l.line == line { words[words.count - 1].end = ms / 1000 }
                if glue, !isUnspaced(t), let l = words.last, l.line == line, p.first != " " {
                    words[words.count - 1].text += t      // Silben desselben Worts zusammensetzen
                    words[words.count - 1].end = max(lineEnd, ms / 1000)
                } else {
                    words.append(Word(text: t, start: ms / 1000, end: max(lineEnd, ms / 1000 + 0.2), line: line))
                }
                glue = p.last != " "
            } else if body.hasPrefix("end_ms:"), let ms = Double(value(body.dropFirst(7))), !words.isEmpty {
                words[words.count - 1].end = ms / 1000
            }
        }
        return words.isEmpty ? nil : Timeline(words: words, exact: true)
    }

    // MARK: YRC von NetEase: [Start,Dauer](Start,Dauer,0)Wort …

    public static func yrc(_ text: String) -> Timeline? {
        var words: [Word] = [], line = 0
        let re = try! NSRegularExpression(pattern: #"\((\d+),(\d+),\d+\)((?:(?!\(\d+,\d+,\d+\)).)*)"#)
        for raw in text.components(separatedBy: "\n") where raw.hasPrefix("[") {
            var glue = false
            for m in re.matches(in: raw, range: NSRange(raw.startIndex..., in: raw)) {
                let part = { (i: Int) in String(raw[Range(m.range(at: i), in: raw)!]) }
                let start = Double(part(1))! / 1000, end = start + Double(part(2))! / 1000, body = part(3)
                let t = body.trimmingCharacters(in: .whitespaces)
                if t.isEmpty { glue = false; continue }
                if glue, body.first != " ", !isUnspaced(t), !words.isEmpty {
                    words[words.count - 1].text += t; words[words.count - 1].end = end
                } else { words.append(Word(text: t, start: start, end: end, line: line)) }
                glue = body.last != " "
            }
            line += 1
        }
        return words.isEmpty ? nil : Timeline(words: words, exact: true)
    }

    static func scalar(_ s: String) -> String {
        if s.count >= 2, s.first == "'", s.last == "'" { return String(s.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'") }
        if s.count >= 2, s.first == "\"", s.last == "\"" {
            return (try? JSONDecoder().decode(String.self, from: Data(s.utf8))) ?? String(s.dropFirst().dropLast())
        }
        return s
    }
}
