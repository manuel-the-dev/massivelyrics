import Foundation

/// Eigene Textdateien: SRT, VTT, TTML und JSON. LRC und YRC liest LyricsParser.
extension LyricsParser {
    public static func file(_ text: String, ext: String, duration: Double) -> Timeline? {
        let t = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\u{FEFF}", with: "")
        switch ext.lowercased() {
        case "srt", "vtt": return subtitles(t)
        case "ttml", "xml": return ttml(t)
        case "json": return json(t, duration: duration)
        case "yrc": return yrc(t)
        default: return yrc(t) ?? lrc(t, duration: duration)
        }
    }

    static func clock(_ s: String) -> Double? {
        let s = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if s.hasSuffix("ms") { return Double(s.dropLast(2)).map { $0 / 1000 } }
        if s.hasSuffix("s") { return Double(s.dropLast()) }
        return seconds(Substring(s)) ?? Double(s)
    }

    /// Zeilen mit Anfang und Ende auf Wörter verteilen
    static func spread(_ cues: [(Double, Double, String)]) -> Timeline? {
        let words = cues.sorted { $0.0 < $1.0 }.enumerated().flatMap { estimate($0.element.2, start: $0.element.0, limit: max($0.element.1, $0.element.0 + 0.3), line: $0.offset, pace: 10) }
        return words.isEmpty ? nil : Timeline(words: words, exact: false)
    }

    static func subtitles(_ text: String) -> Timeline? {
        var cues: [(Double, Double, String)] = []
        for block in text.components(separatedBy: "\n\n") {
            let l = block.components(separatedBy: "\n")
            guard let i = l.firstIndex(where: { $0.contains("-->") }) else { continue }
            let p = l[i].components(separatedBy: "-->")
            guard let a = clock(p[0]), let b = clock(p[1].trimmingCharacters(in: .whitespaces).components(separatedBy: " ")[0]) else { continue }
            let body = l[(i + 1)...].joined(separator: " ").replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
            cues.append((a, b, body))
        }
        return spread(cues)
    }

    static func ttml(_ text: String) -> Timeline? {
        final class Reader: NSObject, XMLParserDelegate {
            var words: [Word] = [], cues: [(Double, Double, String)] = [], line = -1, p: (Double, Double)?, span: (Double, Double)?, body = "", buffer = "", timed = false, glue = false
            func parser(_ x: XMLParser, didStartElement e: String, namespaceURI: String?, qualifiedName: String?, attributes a: [String: String]) {
                let r = a["begin"].flatMap(LyricsParser.clock).map { ($0, a["end"].flatMap(LyricsParser.clock) ?? $0 + 0.4) }
                if e == "p" || e.hasSuffix(":p") { p = r; line += 1; body = ""; timed = false; glue = false }
                else if e == "span" || e.hasSuffix(":span"), let r { span = r; buffer = "" }
                else if e == "br" { body += " " }
            }
            func parser(_ x: XMLParser, foundCharacters s: String) {
                body += s
                if span != nil { buffer += s } else if s.contains(where: \.isWhitespace) { glue = false }
            }
            func parser(_ x: XMLParser, didEndElement e: String, namespaceURI: String?, qualifiedName: String?) {
                if let r = span, e == "span" || e.hasSuffix(":span") {
                    let t = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty {
                        if glue, buffer.first?.isWhitespace != true, !LyricsParser.isUnspaced(t) { words[words.count - 1].text += t; words[words.count - 1].end = r.1 } else { words.append(Word(text: t, start: r.0, end: r.1, line: line)) }
                        glue = buffer.last?.isWhitespace != true; timed = true
                    }
                    span = nil
                } else if e == "p" || e.hasSuffix(":p"), let r = p, !timed { cues.append((r.0, r.1, body)); p = nil }
            }
        }
        let r = Reader(), x = XMLParser(data: Data(text.utf8)); x.delegate = r; x.parse()
        return r.words.isEmpty ? spread(r.cues) : Timeline(words: r.words.sorted { $0.start < $1.start }, exact: true)
    }

    /// Nimmt übliche Formen an: Liste aus {text/word, start/startTime/time, end}, in Sekunden oder Millisekunden, auch mit "words" pro Zeile.
    static func json(_ text: String, duration: Double) -> Timeline? {
        guard let o = try? JSONSerialization.jsonObject(with: Data(text.utf8)) else { return nil }
        if let d = o as? [String: Any] {
            if let s = d["syncedLyrics"] as? String { return lrc(s, duration: duration) }
            for k in ["lines", "words", "lyrics", "segments", "data"] { if let v = d[k], let t = list(v) { return t } }
            return nil
        }
        return list(o)
    }
    private static func list(_ o: Any) -> Timeline? {
        guard let a = o as? [[String: Any]] else { return nil }
        func num(_ d: [String: Any], _ keys: [String]) -> Double? {
            for k in keys { if let n = d[k] as? NSNumber { return k.lowercased().hasSuffix("ms") ? n.doubleValue / 1000 : n.doubleValue }; if let s = d[k] as? String, let v = clock(s) { return v } }
            return nil
        }
        let S = ["start", "startTime", "startTimeMs", "start_ms", "startMs", "time", "begin"], E = ["end", "endTime", "endTimeMs", "end_ms", "endMs"]
        func text(_ d: [String: Any]) -> String { (d["text"] ?? d["word"] ?? d["words"] ?? d["line"]) as? String ?? "" }
        var words: [Word] = [], cues: [(Double, Double, String)] = []
        for (i, d) in a.enumerated() {
            if let w = d["words"] as? [[String: Any]] {
                for x in w { if let s = num(x, S), !text(x).isEmpty { words.append(Word(text: text(x).trimmingCharacters(in: .whitespaces), start: s, end: num(x, E) ?? s + 0.3, line: i)) } }
            } else if let s = num(d, S) { cues.append((s, num(d, E) ?? (i + 1 < a.count ? num(a[i + 1], S) : nil) ?? s + 4, text(d))) }
        }
        let all = words.map(\.start) + cues.map(\.0)
        let k = (all.max() ?? 0) > 3000 ? 0.001 : 1        // offensichtlich Millisekunden
        if !words.isEmpty { return Timeline(words: words.map { Word(text: $0.text, start: $0.start * k, end: $0.end * k, line: $0.line) }, exact: true) }
        return spread(cues.map { ($0.0 * k, $0.1 * k, $0.2) })
    }
}
