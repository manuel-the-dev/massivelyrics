import Foundation
import CryptoKit
import LyricsCore

enum LyricsResult { case found(Timeline), missing, untimed(Timeline), instrumental, offline }

/// Sucht bei LRCLIB und merkt sich Gefundenes auf dem Mac.
struct LyricsService {
    private struct Entry: Decodable { var duration: Double?; var hasWordSync: Bool?; var syncedLyrics: String?; var lyricsfile: String?; var plainLyrics: String?; var instrumental: Bool? }

    static let folder: URL = {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MassiveLyrics/Songtexte")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()
    private static func file(_ t: Track) -> URL {
        folder.appendingPathComponent("v2-" + SHA256.hash(data: Data(t.key.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined() + ".json")
    }

    private static func learnedFile(_ t: Track) -> URL { file(t).deletingPathExtension().appendingPathExtension("gelernt.json") }
    static func learned(_ t: Track) -> Learned { (try? JSONDecoder().decode(Learned.self, from: Data(contentsOf: learnedFile(t)))) ?? Learned() }
    static func save(_ l: Learned, _ t: Track) { try? JSONEncoder().encode(l).write(to: learnedFile(t)) }
    static func forget(_ t: Track) { for f in [file(t), looseFile(t), learnedFile(t)] { try? FileManager.default.removeItem(at: f) } }

    /// Eigene Datei für diesen Song, hat immer Vorrang
    private static func ownFile(_ t: Track) -> URL { file(t).deletingPathExtension().appendingPathExtension("eigen.json") }
    /// Text ohne Zeiten: aufbewahren, weil die gelernten Zeiten an genau dieser Wortfolge hängen
    private static func looseFile(_ t: Track) -> URL { file(t).deletingPathExtension().appendingPathExtension("ohnezeit.json") }
    static func replace(_ tl: Timeline, _ t: Track) { try? JSONEncoder().encode(tl).write(to: file(t)) }
    static func hasOwn(_ t: Track) -> Bool { FileManager.default.fileExists(atPath: ownFile(t).path) }
    static func setOwn(_ url: URL, _ t: Track) -> Bool {
        guard let d = try? Data(contentsOf: url), let s = String(data: d, encoding: .utf8) ?? String(data: d, encoding: .isoLatin1),
              let tl = LyricsParser.file(s, ext: url.pathExtension, duration: t.duration), let out = try? JSONEncoder().encode(tl) else { return false }
        try? FileManager.default.removeItem(at: learnedFile(t))
        return (try? out.write(to: ownFile(t))) != nil
    }
    static func removeOwn(_ t: Track) { for f in [ownFile(t), learnedFile(t)] { try? FileManager.default.removeItem(at: f) } }

    static func find(_ track: Track) async -> LyricsResult {
        if let d = try? Data(contentsOf: ownFile(track)), let t = try? JSONDecoder().decode(Timeline.self, from: d) { return .found(t) }
        if let d = try? Data(contentsOf: file(track)), let t = try? JSONDecoder().decode(Timeline.self, from: d) { return .found(t) }
        var all: [Entry] = [], reached = false
        let cleaned = clean(track.title)
        let artist = track.artist.components(separatedBy: CharacterSet(charactersIn: ",&")).first?.trimmingCharacters(in: .whitespaces) ?? track.artist
        // Alle Quellen gleichzeitig fragen, damit der Text beim Songwechsel schneller da ist
        async let full = cleaned == track.title ? nil : search(track.title, artist)
        async let short = search(cleaned, artist)
        async let second = NetEase.find(cleaned, track)
        for r in [await full, await short] { if let r { reached = true; all += r } }
        // Fehlen Wortzeiten, bei NetEase nachsehen
        if best(all, track)?.exact != true, let t = await second {
            try? JSONEncoder().encode(t).write(to: file(track))
            return .found(t)
        }
        guard let t = best(all, track) else {
            guard reached else { return .offline }
            let kept = (try? Data(contentsOf: looseFile(track))).flatMap { try? JSONDecoder().decode(Timeline.self, from: $0) }
            if let kept { return .untimed(kept) }
            let plain = all.filter { !($0.plainLyrics ?? "").isEmpty && abs(($0.duration ?? 0) - track.duration) <= 8 }.min { abs(($0.duration ?? 0) - track.duration) < abs(($1.duration ?? 0) - track.duration) }
            if let p = plain?.plainLyrics {
                let lines = p.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty && !($0.hasPrefix("[") && $0.hasSuffix("]")) }
                let tl = Timeline.untimed(lines.map { $0.split(separator: " ").map(String.init) }, duration: track.duration)
                if tl.words.count >= 10 { try? JSONEncoder().encode(tl).write(to: looseFile(track)); return .untimed(tl) }
            }
            return all.contains { $0.instrumental == true } ? .instrumental : .missing
        }
        try? JSONEncoder().encode(t).write(to: file(track))
        return .found(t)
    }

    /// Alle weiteren Fassungen dieses Songs, höchstens sechs
    static func others(_ track: Track) async -> [Timeline] {
        let title = clean(track.title), artist = track.artist.components(separatedBy: CharacterSet(charactersIn: ",&")).first?.trimmingCharacters(in: .whitespaces) ?? track.artist
        var out: [Timeline] = []
        for e in (await search(title, artist) ?? []).filter({ abs(($0.duration ?? 0) - track.duration) <= 8 }).sorted(by: { abs($0.duration! - track.duration) < abs($1.duration! - track.duration) }) {
            for t in [e.hasWordSync == true ? e.lyricsfile.flatMap { LyricsParser.lyricsfile($0) } : nil, e.syncedLyrics.flatMap { LyricsParser.lrc($0, duration: track.duration) }] { if let t, !out.contains(t), out.count < 5 { out.append(t) } }
        }
        if let n = await NetEase.find(title, track) { out.append(n) }
        return out
    }

    /// Die Dauer entscheidet, ob es dieselbe Fassung ist. Wortzeiten sind besser als Zeilenzeiten.
    private static func best(_ list: [Entry], _ track: Track) -> Timeline? {
        let ranked = list.compactMap { e -> (Entry, Double)? in
            guard let d = e.duration, abs(d - track.duration) <= 5 else { return nil }; return (e, abs(d - track.duration))
        }.sorted { $0.1 < $1.1 }
        for (e, diff) in ranked where e.hasWordSync == true && diff <= 2.5 {
            if let y = e.lyricsfile, let t = LyricsParser.lyricsfile(y) { return t }
        }
        for (e, _) in ranked { if let s = e.syncedLyrics, let t = LyricsParser.lrc(s, duration: track.duration) { return t } }
        return nil
    }

    private static func search(_ title: String, _ artist: String) async -> [Entry]? {
        var c = URLComponents(string: "https://lrclib.net/api/search")!
        c.queryItems = [.init(name: "track_name", value: title), .init(name: "artist_name", value: artist)]
        c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        var r = URLRequest(url: c.url!, timeoutInterval: 20)
        r.setValue("LyricsClient/1.0", forHTTPHeaderField: "User-Agent")
        guard let (d, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode([Entry].self, from: d)
    }

    /// "Song (feat. X) - Remastered 2011" → "Song"
    static func clean(_ s: String) -> String {
        var t = s.replacingOccurrences(of: #"\s*[\(\[][^\)\]]*(feat|ft\.|with|remaster|version|edit|bonus|deluxe)[^\)\]]*[\)\]]"#, with: "", options: [.regularExpression, .caseInsensitive])
        t = t.replacingOccurrences(of: #"\s+-\s+.*(remaster|version|edit|mono|stereo|single).*$"#, with: "", options: [.regularExpression, .caseInsensitive])
        return t.isEmpty ? s : t
    }
}

/// Zweite Quelle für genaue Wortzeiten. Es werden nur Titel und Künstler gesendet.
enum NetEase {
    private struct Search: Decodable {
        struct Result: Decodable { var songs: [Song]? }
        struct Song: Decodable { var id: Int; var name: String; var duration: Double; var artists: [Artist] }
        struct Artist: Decodable { var name: String }
        var result: Result?
    }
    private struct Lyric: Decodable { struct Body: Decodable { var lyric: String? }; var yrc: Body? }

    static func find(_ title: String, _ t: Track) async -> Timeline? {
        guard let s: Search = await get("https://music.163.com/api/search/get", ["s": "\(title) \(t.artist)", "type": "1", "limit": "8"]) else { return nil }
        let plain = { (x: String) in LyricsService.clean(x).lowercased().filter { $0.isLetter || $0.isNumber } }
        let artist = plain(t.artist), wanted = plain(title)
        let hits = (s.result?.songs ?? []).filter { song in
            abs(song.duration / 1000 - t.duration) <= 2.5 && plain(song.name) == wanted
                && song.artists.contains { let a = plain($0.name); return !a.isEmpty && (artist.contains(a) || a.contains(artist)) }
        }
        for h in hits.prefix(3) {
            if let l: Lyric = await get("https://music.163.com/api/song/lyric/v1", ["id": "\(h.id)", "lv": "-1", "kv": "-1", "tv": "-1", "yv": "-1"]),
               let y = l.yrc?.lyric, let tl = LyricsParser.yrc(y) { return tl }
        }
        return nil
    }

    private static func get<T: Decodable>(_ url: String, _ q: [String: String]) async -> T? {
        var c = URLComponents(string: url)!
        c.queryItems = q.map { URLQueryItem(name: $0.key, value: $0.value) }
        c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        var r = URLRequest(url: c.url!, timeoutInterval: 8)
        r.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        r.setValue("https://music.163.com/", forHTTPHeaderField: "Referer")
        guard let (d, _) = try? await URLSession.shared.data(for: r) else { return nil }
        return try? JSONDecoder().decode(T.self, from: d)
    }
}
