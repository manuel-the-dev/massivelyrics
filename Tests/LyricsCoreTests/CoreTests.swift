import XCTest
@testable import LyricsCore

final class CoreTests: XCTestCase {
    func testLRC() {
        let t = LyricsParser.lrc("[ar:x]\n[00:12.00] Der Mond steht, hier\n[00:15.40]\n[01:00.5]Hallo", duration: 70)!
        XCTAssertFalse(t.exact)
        XCTAssertEqual(t.words.map(\.text), ["Der", "Mond", "steht,", "hier", "Hallo"])
        XCTAssertEqual(t.words[0].start, 12)
        XCTAssertLessThanOrEqual(t.words[3].end, 15.4)
        XCTAssertTrue(t.words[3].isLastInLine)
        XCTAssertEqual(t.words[4].start, 60.5)
    }
    func testInlineTimes() {
        let t = LyricsParser.lrc("[00:01.00]<00:01.00>Eins <00:01.50>zwei", duration: 5)!
        XCTAssertTrue(t.exact)
        XCTAssertEqual(t.words.map(\.start), [1, 1.5])
        XCTAssertNil(LyricsParser.lrc("nur Text", duration: 5))
    }
    func testLyricsfile() {
        let y = "version: '1.0'\nmetadata:\n  title: x\nlines:\n- text: Hallo du, it's\n  start_ms: 1000\n  end_ms: 3000\n  words:\n  - text: Hal\n    start_ms: 1000\n  - text: 'lo '\n    start_ms: 1200\n  - text: 'du, '\n    start_ms: 1500\n  - text: it's\n    start_ms: 2000\n- text: Neu\n  start_ms: 4000\n  end_ms: 5000\n  words:\n  - text: Neu\n    start_ms: 4000\nplain: |\n  - text: falsch\n"
        let t = LyricsParser.lyricsfile(y)!
        XCTAssertEqual(t.words.map(\.text), ["Hallo", "du,", "it's", "Neu"])
        XCTAssertEqual(t.words.map(\.start), [1, 1.5, 2, 4])
        XCTAssertEqual(t.words[2].end, 3)
        XCTAssertNil(LyricsParser.lyricsfile("version: '1.0'\nlines: []"))
    }
    func testYRC() {
        let t = LyricsParser.yrc("{\"t\":0}\n[1000,900](1000,200,0)Wir (1200,100,0)sin(1300,100,0)d (1500,400,0)da\n[3000,500](3000,500,0)Ja (ja)")!
        XCTAssertEqual(t.words.map(\.text), ["Wir", "sind", "da", "Ja (ja)"])
        XCTAssertEqual(t.words.map(\.start), [1, 1.2, 1.5, 3])
        XCTAssertTrue(t.words[2].isLastInLine)
        XCTAssertNil(LyricsParser.yrc("nichts"))
    }
    func testUnspaced() { XCTAssertGreaterThan(LyricsParser.split("今日は雨です").count, 1) }

    func testClock() {
        var c = SongClock()
        c.report(position: 10, playing: true, at: 100)
        XCTAssertEqual(c.position(at: 101), 11, accuracy: 1e-9)
        c.report(position: 11.1, playing: true, at: 101)            // klein: kein Sprung
        XCTAssertEqual(c.position(at: 101), 11, accuracy: 1e-9)
        var last = 0.0
        for k in 0..<120 { let p = c.position(at: 101 + Double(k) / 60); XCTAssertGreaterThan(p, last); last = p }
        c.report(position: 60, playing: true, at: 103)               // Vorspulen
        XCTAssertEqual(c.position(at: 103), 60, accuracy: 1e-9)
        c.report(position: 61, playing: false, at: 104)              // Pause
        XCTAssertEqual(c.position(at: 200), 61, accuracy: 1e-9)
    }
    func testPictograms() {
        XCTAssertEqual(Pictograms.icon(for: "Regen,"), "cloud.rain.fill")
        XCTAssertEqual(Pictograms.icon(for: "Dancin'"), "ml.disco")
        XCTAssertEqual(Pictograms.icon(for: "EYES"), "eyes.inverse")
        XCTAssertNil(Pictograms.icon(for: "the"))
    }
    private func lines(_ l: [String]) -> Timeline {
        var t = 0.0, w: [Word] = []
        for (n, x) in l.enumerated() { for s in x.split(separator: " ") { w.append(Word(text: String(s), start: t, end: t + 0.3, line: n)); t += 0.3 }; t += 0.5 }
        return Timeline(words: w, exact: true)
    }
    func testWordsInContext() {
        let de = lines(["die Nacht ist hell und ich bin wach", "mein gebrochenes Herz"]), en = lines(["the men will die in hell for you"])
        XCTAssertNil(Pictograms.icon(de.words, 0)); XCTAssertEqual(Pictograms.icon(de.words, 3), "lightbulb.led.fill")
        XCTAssertEqual(Pictograms.icon(en.words, 3), "cross.case.fill"); XCTAssertEqual(Pictograms.icon(en.words, 5), "flame.fill")
        XCTAssertEqual(Pictograms.icon(de.words, de.words.count - 1), "heart.slash.fill")
        XCTAssertEqual(Pictograms.icon(for: "Sommerregen"), "cloud.rain.fill"); XCTAssertEqual(Pictograms.icon(for: "Träumer"), "moon.zzz.fill")
        XCTAssertGreaterThan(Pictograms.wordCount, 2500)
    }
    func testStory() {
        let s = Story(lines(["wir fahren mit dem Auto durch die Nacht", "der Regen fällt auf die Strasse", "ich schlafe in meinem Bett", "du bist weit weg von mir", "wir fahren mit dem Auto durch die Nacht"]))
        XCTAssertEqual(s.beats.count, 5); XCTAssertEqual(s.beats[0].act, .drive); XCTAssertEqual(s.beats[0].place, .road); XCTAssertEqual(s.beats[0].light, .night); XCTAssertTrue(s.beats[0].two)
        XCTAssertEqual(s.beats[1].weather, .rain); XCTAssertNotEqual(s.beats[1].act, .fall)
        XCTAssertEqual(s.beats[2].place, .room); XCTAssertEqual(s.beats[2].act, .sleep); XCTAssertEqual(s.beats[2].weather, .clear)
        // Die Wiederholung kehrt ins selbe Bild zurück, einen Schritt weiter
        XCTAssertEqual(s.beats[4].seed, s.beats[0].seed); XCTAssertEqual(s.beats[4].round, 1)
        XCTAssertTrue(Story(Timeline(words: [], exact: false)).beats.isEmpty)
    }
    func testUntimedText() {
        let t = Timeline.untimed([["eins", "zwei"], ["drei"], ["vier", "fünf"]], duration: 60)
        XCTAssertEqual(t.words.count, 5); XCTAssertTrue(zip(t.words, t.words.dropFirst()).allSatisfy { $0.start < $1.start })
        // Mittlere Zeile nicht gehört: Sie muss zwischen den beiden anderen landen
        let r = Aligner.apply([0: 10, 1: 10.5, 3: 20, 4: 20.4], to: Aligner.rebase(t, [0: 10, 1: 10.5, 3: 20, 4: 20.4]))
        XCTAssertEqual(r.words[0].start, 10, accuracy: 0.001); XCTAssertEqual(r.words[3].start, 20, accuracy: 0.001)
        XCTAssertGreaterThan(r.words[2].start, 11); XCTAssertLessThan(r.words[2].start, 19)
    }
    func testVoiceFilterKeepsCentre() {
        let n = 16000, mid = (0..<n).map { Float(sin(Double($0) * 0.2)) * 0.3 }, side = (0..<n).map { Float(sin(Double($0) * 0.71)) * 0.3 }
        func power(_ x: [Float]) -> Float { x[2000..<14000].reduce(0) { $0 + $1 * $1 } }
        let same = VoiceFilter.center(mid[...], mid[...]), out = VoiceFilter.center(side[...], side.map { -$0 }[...])
        XCTAssertEqual(power(same) / power(mid), 1, accuracy: 0.05); XCTAssertLessThan(power(out) / power(side), 0.01)
    }
    func testLayoutPureAndContinuous() {
        let c = LayoutContext(timeline: .demo, palette: .all[0], aspect: 1.6, size: 1, icons: true) {
            _ = $1; return TextSize(advance: Double($0.count) * 0.6, imageW: Double($0.count) * 0.6 + 0.2, imageH: 1.3, cap: 0.7)
        }
        for tpl in Template.allCases {
            XCTAssertEqual(Layout.sprites(tpl, at: 3.21, c), Layout.sprites(tpl, at: 3.21, c))
            if [.ship, .visual, .elastic, .prism, .portal].contains(tpl) { XCTAssertEqual(Layout.sprites(tpl, at: 2.0, c), Layout.sprites(tpl, at: 2.3, c), "steht zwischen den Wechseln still") }
            XCTAssertTrue(Layout.sprites(tpl, at: -1, c).isEmpty)
            for k in 0..<850 { for s in Layout.sprites(tpl, at: Double(k) / 100, c) {
                XCTAssertTrue(s.x.isFinite && s.y.isFinite && s.w > 0 && s.alpha <= 1)
                if tpl == .ship || tpl == .visual { XCTAssertLessThan(abs(s.x) + s.w / 2, 0.95) }
            } }
        }
    }

    func testOwnFiles() {
        let srt = LyricsParser.file("1\r\n00:00:01,000 --> 00:00:03,000\r\nHallo <i>du</i>\r\n\r\n2\r\n00:00:04,000 --> 00:00:05,000\r\nTschüss", ext: "srt", duration: 6)!
        XCTAssertEqual(srt.words.map(\.text), ["Hallo", "du", "Tschüss"]); XCTAssertEqual(srt.words[2].start, 4); XCTAssertLessThanOrEqual(srt.words[1].end, 3)
        XCTAssertEqual(LyricsParser.file("WEBVTT\n\n00:01.000 --> 00:02.000 align:start\nJa", ext: "vtt", duration: 3)!.words[0].start, 1)
        let t = LyricsParser.file("<tt><body><p begin=\"1.0\" end=\"3.0\"><span begin=\"1.0\" end=\"1.4\">But</span><span begin=\"1.4\" end=\"1.9\">ter</span> <span begin=\"2.0\" end=\"3.0\">fly</span></p></body></tt>", ext: "ttml", duration: 4)!
        XCTAssertEqual(t.words.map(\.text), ["Butter", "fly"]); XCTAssertEqual(t.words[1].start, 2); XCTAssertTrue(t.exact)
        XCTAssertEqual(LyricsParser.file("[{\"text\":\"eins zwei\",\"startTimeMs\":\"4000\"}]", ext: "json", duration: 9)?.words.count, 2)
        XCTAssertEqual(LyricsParser.file("{\"words\":[{\"word\":\"a\",\"start\":4.5,\"end\":5}]}", ext: "json", duration: 9)?.words[0].start, 4.5)
        XCTAssertEqual(LyricsParser.file("[00:02.00]Hey", ext: "lrc", duration: 9)?.words[0].start, 2)
        XCTAssertNil(LyricsParser.file("quatsch", ext: "json", duration: 9))
    }

    func testAligner() {
        let t = LyricsParser.lrc("[00:10]eins zwei drei vier fünf\n[00:14]sechs sieben acht neun\n[00:30]eins zwei drei vier fünf", duration: 34)!
        let truth: [(String, Double)] = [("eins", 10.4), ("zwei", 10.6), ("frei", 11.9), ("fünf", 12.6), ("sechs", 14.5), ("achd", 15.6), ("neun", 16.4)]
        let r = Aligner.align(truth.map { HeardWord(text: $0.0, start: $0.1) }, to: t)
        XCTAssertEqual(r.anchors[0], 10.4); XCTAssertEqual(r.anchors[2], 11.9); XCTAssertEqual(r.anchors[7], 15.6)
        let new = Aligner.apply(Aligner.spread(r.anchors, over: t), to: t)
        XCTAssertEqual(new.words.count, t.words.count)
        XCTAssertGreaterThan(new.words[3].start, 11.9); XCTAssertLessThan(new.words[3].start, 12.6)
        XCTAssertEqual(new.words[11].start - new.words[9].start, 1.5, accuracy: 0.01, "Refrain übernimmt die gelernten Zeiten")
        XCTAssertTrue(zip(new.words, new.words.dropFirst()).allSatisfy { $0.start < $1.start })
        XCTAssertTrue(Aligner.align([HeardWord(text: "xyz", start: 11)], to: t).anchors.isEmpty)
    }

    func testForcedAligner() {
        // Künstliche Ausgabe: "ab" bei Bild 10/14, "ba" bei Bild 40/44
        var e = [Float](repeating: -8, count: 60 * 3)
        for t in 0..<60 { e[t * 3] = -0.01 }
        for (t, c) in [(10, 1), (14, 2), (40, 2), (44, 1)] { e[t * 3] = -8; e[t * 3 + c] = -0.01 }
        let tl = Timeline(words: [Word(text: "ab", start: 100.9, end: 101.5, line: 0), Word(text: "Ba!", start: 103.8, end: 104.2, line: 1)], exact: false)
        let r = ForcedAligner.words(emission: e, classes: 3, vocabulary: ["a": 1, "b": 2], origin: 100, frame: 0.1, timeline: tl, range: 0..<2, shift: 0, margin: 1)
        XCTAssertEqual(r[0]!.time, 101.0, accuracy: 0.001); XCTAssertEqual(r[1]!.time, 104.0, accuracy: 0.001)
        XCTAssertGreaterThan(r[0]!.score, 0.9)
        XCTAssertEqual(ForcedAligner.letters("Über’m"), "ueber'm")
        XCTAssertFalse(ForcedAligner.letters("さくら").isEmpty)
    }
}
