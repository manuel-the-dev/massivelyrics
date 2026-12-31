import Foundation
import QuartzCore
import LyricsCore

/// Was über einen Song gelernt wurde. quality: wie sicher jede Zeile verstanden wurde, damit nur Besseres sie ersetzt.
struct Learned: Codable {
    var anchors: [Int: Double] = [:], lines: Set<Int> = [], words = 0, quality: [Int: Double] = [:], plays = 0
    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        anchors = try c.decode([Int: Double].self, forKey: .anchors); lines = try c.decode(Set<Int>.self, forKey: .lines); words = try c.decodeIfPresent(Int.self, forKey: .words) ?? 0
        quality = try c.decodeIfPresent([Int: Double].self, forKey: .quality) ?? [:]; plays = try c.decodeIfPresent(Int.self, forKey: .plays) ?? 0
    }
    func share(_ t: Timeline) -> Double { Double(anchors.count) / Double(max(1, t.words.count)) }
}

/// Die Ausgabe des Sprachmodells für den ganzen Song, in Blöcken von 10 s. Zwei Fassungen: ganzer Ton und hervorgehobene Stimme.
struct Emissions {
    static let block = 10.0, frame = 0.02, side = 5.0, per = 500
    private(set) var plain: [Float], voice: [Float], ready: [Bool]
    let classes = SoundModel.vocabulary.count
    init(duration: Double) {
        let n = max(1, Int((duration / Self.block).rounded(.up)))
        ready = [Bool](repeating: false, count: n); plain = [Float](repeating: 0, count: n * Self.per * classes); voice = plain
    }
    /// left und right: ganzer Song mit 16 kHz
    mutating func fill(_ b: Int, _ left: [Float], _ right: [Float], _ m: SoundModel) {
        let from = max(0, Double(b) * Self.block - Self.side), a = Int(from * 16000), z = min(left.count, Int((Double(b + 1) * Self.block + Self.side) * 16000))
        guard a < z else { return }
        let l = left[a..<z], r = right[a..<z], mono = zip(l, r).map { ($0 + $1) / 2 }
        guard let x = m.run(mono[...]), x.classes == classes else { return }
        // Bei Mono-Ton gibt es nichts hervorzuheben
        let wide = zip(l, r).contains { abs($0 - $1) > 1e-4 }, y = wide ? m.run(VoiceFilter.center(l, r, power: 1)[...]) ?? x : x
        for j in 0..<Self.per {
            let at = Double(b) * Self.block + Double(j) * Self.frame - from
            for (e, out) in [(x, \Emissions.plain), (y, \Emissions.voice)] {
                let i = min(e.emission.count / classes - 1, max(0, Int((at / e.frame).rounded())))
                for c in 0..<classes { self[keyPath: out][(b * Self.per + j) * classes + c] = e.emission[i * classes + c] }
            }
        }
        ready[b] = true
    }
}

/// Ordnet einen Songtext dem Gehörten zu: grob am Stück, dann fein pro Zeile.
enum Matcher {
    struct Line { var times: [Int: Double] = [:], quality = 0.0 }
    struct Outcome { var lines: [Int: Line] = [:]; var words = 0, heard = 0; var share: Double { Double(heard) / Double(max(1, words)) } }

    /// blocks: zusammenhängende fertige Blöcke. loose: Der Text hat gar keine Zeiten, nur eine Reihenfolge.
    static func match(_ t: Timeline, _ e: Emissions, _ blocks: Range<Int>, prior: Double = 0, loose: Bool = false) -> Outcome {
        let C = e.classes, o = Double(blocks.lowerBound) * Emissions.block, end = Double(blocks.upperBound) * Emissions.block
        let cut = blocks.lowerBound * Emissions.per * C..<blocks.upperBound * Emissions.per * C
        let A = Array(e.plain[cut]), B = Array(e.voice[cut]); var M = A
        for i in M.indices { M[i] = log(0.5 * exp(A[i]) + 0.5 * exp(B[i])) }
        let all = Aligner.lines(of: t).filter { loose || (t.words[$0.lowerBound].start + prior > o - 0.2 && t.words[$0.upperBound - 1].end + prior < end + 0.3) }
        guard let f = all.first, let z = all.last else { return Outcome() }
        let r = f.lowerBound..<z.upperBound
        func go(_ x: [Float], _ margin: Double, _ s: (Int) -> Double) -> [Int: (time: Double, score: Double)] {
            ForcedAligner.words(emission: x, classes: C, vocabulary: SoundModel.vocabulary, origin: o, frame: Emissions.frame, timeline: t, range: r, margin: margin, shift: s)
        }
        let rough = go(M, loose ? 1e6 : 3) { _ in prior }
        let s: [(at: Double, move: Double)] = all.compactMap { l in
            let k = l.filter { (rough[$0]?.score ?? 0) > 0.25 }; guard k.count * 2 >= l.count else { return nil }
            let v = Aligner.median(k.map { rough[$0]!.time - t.words[$0].start })
            return loose || abs(v - prior) < 5 ? (t.words[l.lowerBound].start, v) : nil
        }
        func near(_ i: Int) -> Double {
            let at = t.words[i].start
            return s.count < 3 ? prior : Aligner.median(s.sorted { abs($0.at - at) < abs($1.at - at) }.prefix(loose ? 1 : 5).map(\.move))
        }
        let fine = !loose && s.count >= 3 ? 1.0 : 2.0
        let m = loose ? rough : go(M, fine, near), a = loose ? go(A, 1e6) { _ in 0 } : go(A, fine, near), b = loose ? go(B, 1e6) { _ in 0 } : go(B, fine, near)
        var out = Outcome()
        for l in all {
            out.words += l.count
            var good: [Int: Double] = [:]
            for i in l { guard let h = m[i] else { continue }
                let both = [a[i], b[i]].allSatisfy { $0.map { abs($0.time - h.time) < 0.12 } ?? false }
                if h.score >= 0.3 || (both && h.score >= 0.05) { good[i] = h.time }
            }
            // Schwach verstandene Wörter zählen nur neben sicheren
            let firm = good
            for i in l where firm[i] == nil { if let h = m[i], h.score >= 0.05, firm[i - 1] != nil || firm[i + 1] != nil { good[i] = h.time } }
            if good.count * 4 < l.count { continue }
            if !loose {
                let off = Aligner.median(good.map { $0.value - t.words[$0.key].start }) - near(l.lowerBound)
                // Weit daneben heisst: falsche Stelle im Song erwischt
                if abs(off) > 1.5 || (abs(off) > 0.8 && good.count * 3 < l.count * 2) { continue }
            }
            out.heard += good.count
            out.lines[t.words[l.lowerBound].line] = Line(times: good, quality: l.reduce(0) { $0 + (good[$1] != nil ? m[$1]!.score : 0) } / Double(l.count))
        }
        return out
    }

    /// Übernimmt nur Zeilen, die besser verstanden wurden als bisher.
    static func merge(_ o: Outcome, _ t: Timeline, into l: inout Learned) {
        for (n, x) in o.lines where x.quality > (l.quality[n] ?? 0) {
            for i in t.words.indices where t.words[i].line == n { l.anchors[i] = x.times[i] }
            l.quality[n] = x.quality; l.lines.insert(n)
        }
        l.words = l.anchors.count
    }
}

/// Hört bei jedem Abspielen mit und lernt, wann jedes Wort wirklich gesungen wird. Was unklar blieb, wird beim nächsten Mal wieder versucht.
final class SongListener {
    var onUpdate: ((Timeline, Learned) -> Void)?
    var onSilence: ((Bool) -> Void)?
    /// Der Text passt schlecht zum Gehörten: andere Quellen holen und mit compare() prüfen lassen
    var onDoubt: (() -> Void)?
    var onSwitch: ((Timeline, Learned) -> Void)?
    private let queue = DispatchQueue(label: "lernen", qos: .utility), lock = NSLock()
    private var clock = SongClock()
    private var model: SoundModel?
    // Nur auf "queue":
    private var base: Timeline?, learned = Learned(), left: [Float] = [], right: [Float] = [], covered: [Bool] = [], heard = Emissions(duration: 1), cursor = -1, quiet = 0.0, lastCheck = 0.0, prior = 0.0
    private var loose = false, doubted = false, closed = false, counted = false, song = 0      // song: Nummer des Songs, zu dem die Daten auf "queue" gehören
    private var current = 0         // Nummer des laufenden Songs, nur unter "lock"
    private func isCurrent(_ n: Int) -> Bool { lock.lock(); defer { lock.unlock() }; return n == current }
    private static let cell = 1600      // 0,1 s

    private func hear(_ l: [Float], _ r: [Float], _ t: Double) {
        lock.lock(); let c = clock; lock.unlock()
        guard c.playing else { return }
        let pos = c.position(at: t)
        queue.async { self.append(l, r, pos) }
    }
    private func close() { SystemTap.shared.remove("lernen") }
    static var available: Bool { FileManager.default.fileExists(atPath: SoundModel.url.path) }

    func update(clock c: SongClock) { lock.lock(); clock = c; lock.unlock() }

    func begin(_ t: Timeline, duration: Double, learned l: Learned, prior p: Double, loose x: Bool = false) {
        lock.lock(); current += 1; let id = current; lock.unlock()
        queue.async { [self] in
            base = t; learned = l; prior = p; loose = x; cursor = -1; quiet = 0; lastCheck = 0; doubted = false; closed = false; counted = false; song = id
            if Self.enough(t, l) { return stopLater() }
            left = [Float](repeating: 0, count: Int((duration + 2) * SoundModel.rate)); right = left
            covered = [Bool](repeating: false, count: left.count / Self.cell + 1); heard = Emissions(duration: duration)
            if byHand { return }
            DispatchQueue.main.async { if !SystemTap.shared.add("lernen", { [weak self] in self?.hear($0, $1, $2) }) { self.onSilence?(true) } }
        }
    }
    func end() { lock.lock(); current += 1; lock.unlock(); queue.async { [self] in base = nil; clear() }; close() }
    private func clear() { left = []; right = []; covered = []; heard = Emissions(duration: 1); model = nil }
    private func stopLater() { clear(); DispatchQueue.main.async { self.close() } }

    /// Fast alles verstanden oder oft genug versucht
    static func enough(_ t: Timeline, _ l: Learned) -> Bool { l.quality.count > 0 && (l.share(t) >= 0.97 || l.plays >= 6) }

    /// Nur für den Prüfmodus: Ton von Hand statt vom Mac
    var byHand = false
    fileprivate func feed(_ l: [Float], _ r: [Float], _ pos: Double) { queue.sync { append(l, r, pos) } }
    private func append(_ l: [Float], _ r: [Float], _ pos: Double) {
        guard base != nil, !left.isEmpty else { return }
        let peak = l.lazy.map(abs).max() ?? 0
        if peak < 1e-6 { quiet += Double(l.count) / SoundModel.rate; if quiet > 6 { quiet = -1e9; DispatchQueue.main.async { self.onSilence?(true) } }; return }
        if quiet != 0 { quiet = 0; DispatchQueue.main.async { self.onSilence?(false) } }
        let want = Int(pos * SoundModel.rate)
        if cursor < 0 || abs(want - cursor) > 640 { cursor = want }       // Sprung oder mehr als 40 ms Abweichung
        guard cursor >= 0, cursor < left.count else { return }
        let n = min(l.count, left.count - cursor)
        left.replaceSubrange(cursor..<cursor + n, with: l.prefix(n)); right.replaceSubrange(cursor..<cursor + n, with: r.prefix(n))
        for c in cursor / Self.cell...(cursor + n - 1) / Self.cell { covered[c] = true }
        cursor += n
        if pos - lastCheck > 2 || pos < lastCheck { lastCheck = pos; listen(pos) }
    }

    /// Fertige Blöcke durch das Modell schicken, dann zuordnen
    private func listen(_ pos: Double) {
        guard let base else { return }
        if model == nil { model = SoundModel() }
        guard let model else { return stopLater() }
        let total = Double(left.count) / SoundModel.rate - 2
        for b in heard.ready.indices where !heard.ready[b] {
            let a = max(0, Double(b) * Emissions.block - 1.5) + 0.3, z = min(total - 1.5, Double(b + 1) * Emissions.block + Emissions.side)
            let x = Int(a * 10), y = min(covered.count - 1, Int(z * 10))
            // Der Anfang fehlt oft um Sekundenbruchteile, darum darf wenig fehlen
            guard z < pos, x < y, covered[x...y].lazy.filter({ !$0 }).count <= 3 else { continue }
            heard.fill(b, left, right, model)
            if !loose { learn(run(around: b, most: 6)) }
        }
        let last = (base.words.last?.start ?? 0) + 1.5, done = heard.ready.filter { $0 }.count
        guard !closed, pos > min(last, total - 4) || heard.ready.allSatisfy({ $0 }), done > 0 else { return }
        // Der letzte Block kann nie ganz gehört werden: mit dem auskommen, was da ist
        closed = true
        if let b = heard.ready.indices.last(where: { !heard.ready[$0] && Double($0) * Emissions.block < pos }), Double(b + 1) * Emissions.block > pos - 6 { heard.fill(b, left, right, model) }
        if loose { if heard.ready.filter({ $0 }).count + 1 >= heard.ready.count { learn(0..<(heard.ready.lastIndex(of: true) ?? 0) + 1) } }
        else { var b = 0; while b < heard.ready.count { if heard.ready[b] { let r = run(around: b, most: 99); learn(r); b = r.upperBound } else { b += 1 } } }
        if !counted, done * 3 >= heard.ready.count * 2 { counted = true; learned.plays += 1; publish() }
    }
    private func run(around b: Int, most: Int) -> Range<Int> {
        var a = b, z = b + 1
        while a > 0, heard.ready[a - 1], z - a < most { a -= 1 }
        while most > 90, z < heard.ready.count, heard.ready[z] { z += 1 }
        return a..<z
    }
    private func learn(_ r: Range<Int>) {
        guard let base, !r.isEmpty else { return }
        let o = Matcher.match(base, heard, r, prior: loose ? 0 : prior, loose: loose), before = learned.quality
        // Kaum etwas verstanden: Text oder Ton passt nicht, dann lieber nichts übernehmen
        let poor = o.share < (loose ? 0.4 : 0.35) && (loose || o.words >= 20)
        if !loose, !doubted, r.count >= 3, o.words >= 20, o.share < 0.5 { doubted = true; let n = song; DispatchQueue.main.async { if self.isCurrent(n) { self.onDoubt?() } } }
        if poor { return }
        Matcher.merge(o, base, into: &learned)
        if learned.quality != before { publish() }
    }
    private func publish() {
        guard let base else { return }
        let new = Self.improved(base, learned, prior: prior, loose: loose), l = learned, n = song
        DispatchQueue.main.async { if self.isCurrent(n) { self.onUpdate?(new, l) } }
    }

    /// Andere Fassungen des Texts am bisher Gehörten messen. Gewechselt wird nur bei klarem Vorsprung.
    func compare(_ others: [Timeline]) {
        queue.async { [self] in
            guard let old = base, !loose, let b = heard.ready.lastIndex(of: true) else { return }
            let r = run(around: b, most: 8), now = Matcher.match(old, heard, r, prior: prior)
            guard let best = others.filter({ $0 != old }).map({ ($0, Matcher.match($0, heard, r, prior: prior)) }).filter({ $0.1.words >= 20 }).max(by: { $0.1.share < $1.1.share }), best.1.share > now.share + 0.15 else { return }
            base = best.0; learned = Learned(); Matcher.merge(best.1, best.0, into: &learned)
            let l = learned, n = song
            DispatchQueue.main.async { if self.isCurrent(n) { self.onSwitch?(best.0, l) } }
            publish()
        }
    }

    static func improved(_ t: Timeline, _ l: Learned, prior: Double = 0, loose: Bool = false) -> Timeline {
        if loose { return Aligner.apply(l.anchors, to: Aligner.rebase(t, l.anchors)) }
        // Verschiebung und Tempo nur aus wirklich gehörten Wörtern, nicht aus übertragenen Refrains
        return Aligner.apply(Aligner.spread(l.anchors, over: t), to: t, prior: prior, trend: Aligner.trend(l.anchors, t))
    }
}

/// Prüfmodus: misst das Lernen an Hörproben (<i>.st: Stereo, 16 kHz, 30 s) mit bekannten Wortzeiten.
enum AlignTest {
    struct Item: Decodable { var i: Int; var trackName, syncedLyrics, lyricsfile: String; var duration: Double }
    static func run(_ folder: String) {
        guard let m = SoundModel() else { print("Modell fehlt"); return }
        let dir = URL(fileURLWithPath: folder), show = ProcessInfo.processInfo.environment["EINZELN"] != nil
        let items = try! JSONDecoder().decode([Item].self, from: Data(contentsOf: dir.appendingPathComponent("test.json")))
        var sum: [String: (err: [Double], heard: Int, all: Int, time: Double)] = [:], order: [String] = []
        for it in items {
            guard let raw = try? Data(contentsOf: dir.appendingPathComponent("\(it.i).st")), let truth = LyricsParser.lyricsfile(it.lyricsfile),
                  let est = LyricsParser.lrc(it.syncedLyrics, duration: it.duration) else { continue }
            let st = raw.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }, n = st.count / 2
            let L = (0..<n).map { st[$0 * 2] }, R = (0..<n).map { st[$0 * 2 + 1] }, mono = (0..<n).map { (L[$0] + R[$0]) / 2 }
            let same = est.words.filter { w in let k = ForcedAligner.letters(w.text); return truth.words.contains { abs($0.start - w.start) < 1.5 && ForcedAligner.letters($0.text) == k } }.count
            guard same * 10 >= est.words.count * 7 else { print("Quellen widersprechen sich:", it.trackName.prefix(30)); continue }
            guard let o = origin(mono, truth, m, it.duration) else { print("Lage unklar:", it.trackName.prefix(30)); continue }
            let size = Int((it.duration + 40) * 16000), at = Int(o * 16000)
            func full(_ x: [Float]) -> [Float] { var a = [Float](repeating: 0, count: size); let k = min(x.count, size - at); a.replaceSubrange(at..<at + k, with: x.prefix(k)); return a }
            // Auf das Blockraster schieben, damit die 30 s genau drei Blöcke füllen
            let move = (o / 10).rounded(.up) * 10 - o, shifted = Timeline(words: est.words.map { var w = $0; w.start += move; w.end += move; return w }, exact: false)
            var line = String(it.trackName.prefix(22)).padding(toLength: 23, withPad: " ", startingAt: 0)
            let l16 = full(L), r16 = full(R), pad = [Float](repeating: 0, count: Int(move * 16000)), t0 = CACurrentMediaTime()
            var e = Emissions(duration: it.duration + 45); let first = Int((o + move) / 10)
            for b in first..<first + 3 { e.fill(b, pad + l16, pad + r16, m) }
            // Dieselben Zeilen ganz ohne Zeiten, nur in ihrer Reihenfolge
            let inside = shifted.words.filter { $0.start > o + move && $0.end < o + move + Double(n) / 16000 - 0.5 }, whole = Set(inside.map(\.line)).filter { k in shifted.words.filter { $0.line == k }.allSatisfy { inside.contains($0) } }
            let bare = Timeline.untimed(whole.sorted().map { k in inside.filter { $0.line == k }.map(\.text) }, duration: 30)
            for (name, loose) in [("mit Zeilenzeiten", false), ("ohne jede Zeit", true)] {
                var l = Learned(); let t = loose ? bare : shifted
                Matcher.merge(Matcher.match(t, e, first..<first + 3, loose: loose), t, into: &l)
                let time = CACurrentMediaTime() - t0, new = SongListener.improved(t, l, loose: loose)
                var last = -1.0, d: [Double] = [], heard = 0, all = 0
                let ids = loose ? Array(t.words.indices) : t.words.indices.filter { t.words[$0].start > o + move && t.words[$0].start < o + move + 29 }
                for i in ids {
                    all += 1; if l.anchors[i] != nil { heard += 1 }
                    let k = ForcedAligner.letters(t.words[i].text), guess = loose ? new.words[i].start : t.words[i].start
                    guard let c = truth.words.filter({ ForcedAligner.letters($0.text) == k && $0.start + move > last }).min(by: { abs($0.start + move - guess) < abs($1.start + move - guess) }), abs(c.start + move - guess) < 3 else { continue }
                    last = c.start + move; d.append(new.words[i].start - last)
                }
                let off = Aligner.median(d); d = d.map { abs($0 - off) }
                if sum[name] == nil { sum[name] = ([], 0, 0, 0); order.append(name) }
                sum[name]!.err += d; sum[name]!.heard += heard; sum[name]!.all += all; sum[name]!.time += time
                line += String(format: " | %3d%% %.3f", heard * 100 / max(1, all), Aligner.median(d))
            }
        if show { print(line) }
        }
        for k in order { let s = sum[k]!, e = s.err.sorted(); guard !e.isEmpty else { continue }
            print(k.padding(toLength: 26, withPad: " ", startingAt: 0), String(format: "gehört %2d%%  mittlerer Fehler %.3f  80%% unter %.3f  95%% unter %.3f  innerhalb 0,15 s: %2d%%  %.0f s", s.heard * 100 / max(1, s.all), e[e.count / 2], e[e.count * 8 / 10], e[e.count * 95 / 100], e.filter { $0 < 0.15 }.count * 100 / e.count, s.time)) }
    }
    /// Spielt Hörproben wie echte Songs vor: häppchenweise, zweimal, einmal mit falschem Text und einmal ohne Zeiten.
    static func live(_ folder: String) {
        guard let m = SoundModel() else { return }
        let dir = URL(fileURLWithPath: folder), items = try! JSONDecoder().decode([Item].self, from: Data(contentsOf: dir.appendingPathComponent("test.json")))
        func load(_ name: String) -> (Timeline, [Float], [Float])? {
            guard let it = items.first(where: { $0.trackName.contains(name) }), let raw = try? Data(contentsOf: dir.appendingPathComponent("\(it.i).st")), let truth = LyricsParser.lyricsfile(it.lyricsfile), let est = LyricsParser.lrc(it.syncedLyrics, duration: it.duration) else { return nil }
            let st = raw.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }, L = (0..<st.count / 2).map { st[$0 * 2] }, R = (0..<st.count / 2).map { st[$0 * 2 + 1] }
            guard let o = origin(zip(L, R).map { ($0 + $1) / 2 }, truth, m, it.duration) else { return nil }
            // Ein "Song" aus genau diesen 30 s
            var w = est.words.filter { $0.start > o + 0.2 && $0.end < o + 29.5 }; for i in w.indices { w[i].start -= o; w[i].end -= o }
            return (Timeline(words: w, exact: false), L, R)
        }
        guard let a = load("Alle Fragen"), let b = load("Haus am See") else { print("Proben fehlen"); return }
        func play(_ name: String, _ t: Timeline, _ L: [Float], _ R: [Float], _ start: Learned = Learned(), loose: Bool = false, others: [Timeline] = [], jump: Bool = false) -> Learned {
            let s = SongListener(); s.byHand = true; var got = start, text = t, n = 0, doubts = 0, switched = false, shown: Timeline?
            s.onUpdate = { shown = $0; got = $1; n += 1 }; s.onDoubt = { doubts += 1; s.compare(others) }; s.onSwitch = { text = $0; got = $1; switched = true }
            s.begin(t, duration: 30, learned: start, prior: 0, loose: loose)
            var p = jump ? 9 * 16000 : 0
            while p + 1600 <= L.count { s.feed(Array(L[p..<p + 1600]), Array(R[p..<p + 1600]), Double(p) / 16000); RunLoop.main.run(until: Date().addingTimeInterval(0.001)); p += 1600 }
            RunLoop.main.run(until: Date().addingTimeInterval(1.5))
            let sorted = shown.map { t in t.words.indices.dropFirst().allSatisfy { t.words[$0].start >= t.words[$0 - 1].start } } ?? false
            print(name.padding(toLength: 28, withPad: " ", startingAt: 0), "gehört", Int(got.share(text) * 100), "% Meldungen", n, "Zweifel", doubts, "gewechselt", switched, "Durchgänge", got.plays, "Reihenfolge gut", sorted)
            return got
        }
        let first = play("erstes Hören", a.0, a.1, a.2); _ = play("zweites Hören", a.0, a.1, a.2, first)
        _ = play("mittendrin eingestiegen", a.0, a.1, a.2, jump: true)
        let lines = Aligner.lines(of: a.0).map { l in l.map { a.0.words[$0].text } }
        _ = play("ohne Zeiten", .untimed(lines, duration: 30), a.1, a.2, loose: true)
        _ = play("falscher Text", b.0, a.1, a.2, others: [b.0, a.0])
        var old = Learned(); for i in a.0.words.indices { old.anchors[i] = a.0.words[i].start + 0.9 }; old.lines = Set(a.0.words.map(\.line))
        let fixed = play("alte schlechte Zeiten", a.0, a.1, a.2, old); print("davon ersetzt", fixed.anchors.filter { abs($0.value - old.anchors[$0.key]!) > 0.1 }.count, "von", old.anchors.count)
    }
    /// Wo im Song liegt die Hörprobe? Die Stelle, an der die ersten Buchstaben der Wörter am besten zum Ton passen.
    static func origin(_ a: [Float], _ t: Timeline, _ m: SoundModel, _ duration: Double) -> Double? {
        guard let x = m.run(a.prefix(320_000)), let y = m.run(a.suffix(from: min(a.count, 160_000))) else { return nil }
        let half = Int(10 / x.frame), e = x.emission.prefix((half + half / 2) * x.classes) + y.emission.dropFirst(half / 2 * x.classes), T = e.count / x.classes
        let firsts = t.words.compactMap { w in ForcedAligner.letters(w.text).first.flatMap { SoundModel.vocabulary[$0] }.map { (w.start, $0) } }
        var best: [(Double, Double)] = []
        for k in 0..<Int(max(1, duration - 25) / 0.05) {
            let o = Double(k) * 0.05; var s = 0.0, n = 0.0
            for (at, id) in firsts where at > o + 0.3 && at < o + Double(T) * x.frame - 0.3 {
                let f = Int((at - o) / x.frame), g = max(0, f - 5)...min(T - 1, f + 5)
                s += Double(g.map { e[$0 * x.classes + id] }.max()!); n += 1
            }
            if n > 12 { best.append((max(s / n, -20), o)) }
        }
        best.sort { $0.0 > $1.0 }
        guard let b = best.first, let second = best.first(where: { abs($0.1 - b.1) > 1 }) else { return nil }
        if ProcessInfo.processInfo.environment["PASSUNG"] != nil { print(String(format: "  Passung %.2f, nächste %.2f, Lage %.1f", b.0, second.0, b.1)) }
        return b.0 - second.0 > 0.35 && b.0 > -4.6 ? b.1 : nil
    }
}