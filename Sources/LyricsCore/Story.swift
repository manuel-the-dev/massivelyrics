import Foundation

/// Macht aus dem Songtext eine Bildergeschichte: pro Zeile ein Bild mit Ort, Wetter, Tageszeit und Handlung.
/// Ort und Wetter bleiben, bis der Text etwas Neues sagt. Wiederholte Zeilen kehren ins selbe Bild zurück.
public struct Story {
    public enum Place: String, CaseIterable { case city, road, room, sea, nature, mountain, sky, space, club, desert }
    public enum Light { case day, dusk, night }
    public enum Weather { case clear, rain, snow, storm, wind, fog }
    public enum Act: String, CaseIterable { case walk, run, dance, fall, drive, sleep, sit, fly, hug, part, fight, sing, cry, phone, climb, swim, jump, pray, look, wave, stand }
    public struct Beat { public var line: Range<Int>, place: Place, light: Light, weather: Weather, act: Act, round = 0, seed = 0, two = false }
    public var beats: [Beat] = [], of: [Int] = []        // of: Wort → Bild

    static func hint(_ icon: String) -> (place: Place?, light: Light?, weather: Weather?, act: Act?) {
        switch icon {
        case "building.2.fill", "building.fill", "storefront.fill", "signpost.right.fill", "mappin.circle.fill", "building.columns.fill", "tram.fill", "tram.fill.tunnel", "bus.fill", "location.fill": return (.city, nil, nil, nil)
        case "car.fill", "steeringwheel", "road.lanes", "motorcycle.fill", "fuelpump.fill", "headlight.high.beam.fill", "gauge.with.dots.needle.67percent", "parkingsign": return (.road, nil, nil, .drive)
        case "house.fill", "house.lodge.fill", "door.left.hand.open", "door.right.hand.closed", "window.vertical.closed", "lamp.floor.fill", "shower.fill", "tv.fill": return (.room, nil, nil, nil)
        case "bed.double.fill", "moon.zzz.fill", "zzz", "alarm.fill": return (.room, .night, nil, .sleep)
        case "sofa.fill", "figure.seated.side", "cup.and.saucer.fill", "fork.knife", "book.fill", "books.vertical.fill", "gamecontroller.fill": return (.room, nil, nil, .sit)
        case "hourglass", "clock.fill", "clock.arrow.circlepath", "memories", "calendar", "wineglass.fill": return (nil, nil, nil, .sit)
        case "water.waves", "beach.umbrella.fill", "sailboat.fill", "ferry.fill", "fish.fill", "water.waves.and.arrow.down", "fossil.shell.fill": return (.sea, nil, nil, nil)
        case "figure.pool.swim", "drop.triangle.fill", "figure.surfing": return (.sea, nil, nil, .swim)
        case "tree.fill", "leaf.fill", "camera.macro", "laurel.leading", "tree.circle.fill", "ml.butterfly", "pawprint.fill", "tent.fill", "ladybug.fill", "leaf.arrow.circlepath": return (.nature, nil, nil, nil)
        case "mountain.2.fill", "mountain.2.circle.fill", "figure.skiing.downhill", "mountain.2": return (.mountain, nil, nil, nil)
        case "figure.climbing", "stairs", "figure.stairs", "stairs.circle", "arrow.up": return (nil, nil, nil, .climb)
        case "bird.fill", "bird.circle.fill", "airplane", "airplane.departure": return (.sky, nil, nil, .fly)
        case "cloud.fill": return (.sky, .day, nil, nil)
        case "star.leadinghalf.filled", "gauge.open.with.lines.needle.84percent.exclamation": return (.space, .night, nil, .fly)
        case "ml.disco", "figure.dance", "party.popper.fill", "fireworks", "metronome.fill", "opticaldisc.fill": return (.club, .night, nil, .dance)
        case "mug.fill", "ml.flasche": return (.club, .night, nil, nil)
        case "sun.dust.fill": return (.desert, .day, nil, nil)
        case "cloud.rain.fill", "umbrella.fill": return (nil, nil, .rain, nil)
        case "snowflake", "cloud.snow.fill", "thermometer.snowflake": return (nil, nil, .snow, nil)
        case "cloud.bolt.fill", "bolt.fill", "tornado": return (nil, nil, .storm, nil)
        case "wind": return (nil, nil, .wind, nil)
        case "cloud.fog.fill": return (nil, nil, .fog, nil)
        case "moon.fill", "moonphase.new.moon", "moonphase.full.moon": return (nil, .night, nil, nil)
        case "star.fill", "moon.stars.fill", "moon.stars.circle.fill": return (nil, .night, nil, .look)
        case "sun.max.fill", "cloud.sun.fill", "thermometer.sun.fill": return (nil, .day, .clear, nil)
        case "sunrise.fill", "sunset.fill", "sun.horizon.fill", "sun.haze.fill": return (nil, .dusk, .clear, nil)
        case "figure.walk", "arrow.right.circle.fill", "map.fill", "suitcase.fill", "shoe.fill": return (nil, nil, nil, .walk)
        case "figure.run", "hare.fill", "lock.open.fill": return (nil, nil, nil, .run)
        case "figure.fall", "figure.fall.circle.fill", "arrow.down", "trash.fill": return (nil, nil, nil, .fall)
        case "heart.fill", "heart.circle.fill", "mouth.fill", "person.2.fill", "figure.2.arms.open", "heart.text.square.fill", "ring": return (nil, nil, nil, .hug)
        case "heart.slash.fill", "figure.stand.line.dotted.figure.stand": return (nil, nil, nil, .part)
        case "figure.boxing", "figure.martial.arts", "flame.circle.fill", "bolt.shield.fill": return (nil, nil, nil, .fight)
        case "music.mic", "music.note", "music.quarternote.3", "waveform", "exclamationmark.bubble.fill", "guitars.fill": return (nil, nil, nil, .sing)
        case "drop.fill", "face.dashed", "cross.case.fill": return (nil, nil, nil, .cry)
        case "phone.fill", "iphone", "message.fill", "message.badge.fill", "envelope.fill": return (nil, nil, nil, .phone)
        case "figure.jumprope", "figure.arms.open", "face.smiling", "face.smiling.fill", "trophy.fill", "hands.clap.fill": return (nil, nil, nil, .jump)
        case "hands.and.sparkles.fill", "figure.mind.and.body": return (nil, nil, nil, .pray)
        case "eyes.inverse", "sparkles", "wand.and.stars": return (nil, nil, nil, .look)
        case "hand.wave.fill", "figure.wave": return (nil, nil, nil, .wave)
        case "figure.stand": return (nil, nil, nil, .stand)
        default: return (nil, nil, nil, nil)
        }
    }

    public init(_ t: Timeline) {
        let lines = Aligner.lines(of: t); of = [Int](repeating: 0, count: t.words.count)
        let hints = lines.map { l in l.compactMap { Pictograms.icon(t.words, $0) }.map(Self.hint) }
        let pair = Set("wir uns we we're we'll us together zusammen gemeinsam beide both nous noi nosotros".split(separator: " ").map(String.init))
        func togetherness(_ l: Range<Int>) -> Bool {
            let w = l.map { Pictograms.plain(t.words[$0].text) }
            return w.contains(where: pair.contains) || zip(w, w.dropFirst()).contains { ($0 == "mit" && ["mir", "dir", "ihr", "ihm"].contains($1)) || ($0 == "with" && ["me", "you", "her", "him"].contains($1)) }
        }
        // Bewegungen ohne eigenes Bild
        let verbs: [String: Act] = ["go": .walk, "going": .walk, "geh": .walk, "gehe": .walk, "gehen": .walk, "geht": .walk, "come": .walk, "komm": .walk, "komme": .walk, "kommst": .walk, "leave": .part, "leaving": .part, "bye": .wave, "goodbye": .wave, "tschüss": .wave]
        /// Je bestimmter die Handlung, desto eher wird sie gezeigt
        func weight(_ a: Act) -> Int { switch a { case .drive, .swim, .fly, .sleep, .phone, .climb, .part, .cry, .fight: 3; case .dance, .run, .fall, .sing, .pray, .jump, .wave, .hug: 2; default: 1 } }
        // Der Song beginnt dort, wo er am häufigsten spielt
        var often: [Place: Int] = [:]; for h in hints { for p in Set(h.compactMap(\.place)) { often[p, default: 0] += 1 } }
        var place = often.max { ($0.value, $1.key.rawValue) < ($1.value, $0.key.rawValue) }?.key ?? .city
        var light = hints.joined().first { $0.light != nil }?.light ?? .dusk, weather = Weather.clear, held = 0, stay = 0, last = Act.stand
        var known: [String: Int] = [:], rounds: [String: Int] = [:]
        for (n, l) in lines.enumerated() {
            for i in l { of[i] = n }
            let key = l.map { Pictograms.plain(t.words[$0].text) }.joined(separator: " ")
            if l.count > 2, let k = known[key] {
                rounds[key, default: 0] += 1
                var b = beats[k]; b.line = l; b.round = rounds[key]!; beats.append(b); (place, light, weather, last) = (b.place, b.light, b.weather, b.act); continue
            }
            let h = hints[n]
            if let p = h.compactMap(\.place).last { stay = p == place ? stay + 1 : 0; place = p } else { stay += 1 }
            if let x = h.compactMap(\.light).last { light = x }
            if let x = h.compactMap(\.weather).last { weather = x; held = 0 } else { held += 1; if held > 5 { weather = .clear } }
            // Lange nichts Neues: Die Geschichte zieht weiter, damit das Bild nicht stehen bleibt
            if stay > 7 { stay = 0; let way: [Place] = [.city, .road, .nature, .sea, .mountain, .room]; place = way[((way.firstIndex(of: place) ?? 0) + 1) % way.count]; if light == .day { light = .dusk } else if light == .dusk { light = .night } else { light = .dusk } }
            // "Der Regen fällt" meint nicht die Figur
            let wet = h.contains { $0.weather == .rain || $0.weather == .snow }
            let found = h.compactMap(\.act).filter { !(wet && $0 == .fall) } + l.compactMap { verbs[Pictograms.plain(t.words[$0].text)] }
            var act = found.enumerated().max { (weight($0.element), $0.offset) < (weight($1.element), $1.offset) }?.element
            // Wer Sterne sieht, rennt oder klettert, ist nicht mehr drinnen
            let named = h.contains { $0.place != nil }
            if !named, place == .club, let a = act, [.look, .walk, .run, .cry, .sit, .pray, .sleep].contains(a) { place = a == .cry || a == .sit || a == .sleep ? .room : .city }
            if !named, place == .room, let a = act, [.look, .walk, .run, .jump, .fight].contains(a) || h.contains(where: { $0.weather != nil }) { place = .city }
            if act == nil {
                let idle: [Act] = place == .club ? [.dance, .stand, .sing] : place == .road ? [.drive] : place == .sky || place == .space ? [.fly] : place == .room ? [.sit, .stand, .look] : weather == .storm || weather == .rain ? [.walk, .run, .stand] : [.walk, .look, .walk, .sit, .stand]
                act = idle[n % idle.count]; if act == last, idle.count > 1 { act = idle[(n + 1) % idle.count] }
            }
            if act == .drive { place = .road } else if place == .road, act != nil { place = act == .sleep ? .room : .city }
            if act == .swim { place = .sea }
            if act == .climb, place != .mountain && place != .city { place = .mountain }
            last = act!
            known[key] = beats.count
            beats.append(Beat(line: l, place: place, light: light, weather: [.room, .club, .space].contains(place) ? .clear : weather, act: act!, seed: n, two: togetherness(l)))
        }
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var kept: [(key: Int, story: Story)] = []
    /// Fertige Geschichte zum Songtext; hängt nur an den Wörtern, nicht an ihren Zeiten
    static func of(_ t: Timeline) -> Story {
        var h = Hasher(); h.combine(t.words.count)
        for i in stride(from: 0, to: t.words.count, by: max(1, t.words.count / 24)) { h.combine(t.words[i].text); h.combine(t.words[i].line) }
        let key = h.finalize()
        lock.lock(); defer { lock.unlock() }
        if let k = kept.first(where: { $0.key == key }), k.story.of.count == t.words.count { return k.story }
        let s = Story(t); kept.insert((key, s), at: 0); if kept.count > 3 { kept.removeLast() }
        return s
    }
}

/// Pinsel für ein Bild: eigene Mitte, eigener Massstab, nichts ragt über den Rahmen.
private struct Brush {
    let s: Stage, ox: Double, oy: Double, z: Double, clip: SIMD4<Double>, a: Double
    func put(_ k: Sprite.Content, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGB, _ alpha: Double = 1, rot: Double = 0, radius: Double = 0, stroke: Double = 0, blur: Double = 0) {
        let px = ox + x * z, py = oy + y * z, r = hypot(w, h) * z / 2
        if px + r < clip.x || px - r > clip.z || py + r < clip.y || py - r > clip.w { return }
        s.shape(k, px, py, w * z, h * z, c, alpha * a, rot: rot, radius: radius * z, stroke: stroke * z) { $0.clip = self.clip; $0.blur = blur * z }
    }
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGB, _ a: Double = 1, rot: Double = 0) { put(.label, x, y, w, h, c, a, rot: rot) }
    func round(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGB, _ a: Double = 1, rot: Double = 0, r: Double = 1, stroke: Double = 0, blur: Double = 0) { put(.round, x, y, w, h, c, a, rot: rot, radius: r, stroke: stroke, blur: blur) }
    func tri(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGB, _ a: Double = 1) { put(.icon("ml.dreieck"), x, y, w, h, c, a) }
    func icon(_ n: String, _ x: Double, _ y: Double, _ k: Double, _ c: RGB, _ a: Double = 1, rot: Double = 0) { put(.icon(n), x, y, k, k, c, a, rot: rot) }
    func glow(_ x: Double, _ y: Double, _ k: Double, _ c: RGB, _ a: Double) { put(.soft, x, y, k, k, c, a) }
    /// Glied vom Punkt aus; Winkel 0 hängt nach unten, plus zeigt nach rechts. Liefert das Ende.
    func limb(_ x: Double, _ y: Double, _ ang: Double, _ len: Double, _ th: Double, _ c: RGB) -> (Double, Double) {
        let ex = x + sin(ang) * len, ey = y + cos(ang) * len
        round((x + ex) / 2, (y + ey) / 2, th, len + th, c, rot: -ang); return (ex, ey)
    }
}

/// Haltung der Figur, Winkel in Bogenmass
private struct Pose { var lean = 0.0, rise = 0.0, spin = 0.0, legA = 0.0, kneeA = 0.0, legB = 0.0, kneeB = 0.0, armA = 0.0, elbowA = 0.2, armB = 0.0, elbowB = 0.2, head = 0.0 }

extension Stage {
    private func pose(_ a: Story.Act, _ t: Double, _ seed: Double) -> Pose {
        let q = t * 2 * .pi, beat = sin(q * 1.1 + seed), br = sin(q * 0.28 + seed)
        var p = Pose(); p.rise = 0.004 * br; p.armA = 0.12; p.armB = -0.12
        switch a {
        case .walk: let s = sin(q * 0.85); p.legA = 0.5 * s; p.legB = -0.5 * s; p.kneeA = -0.15 - 0.4 * max(0, cos(q * 0.85)); p.kneeB = -0.15 - 0.4 * max(0, -cos(q * 0.85)); p.armA = -0.45 * s; p.armB = 0.45 * s; p.elbowA = 0.35; p.elbowB = 0.35; p.lean = 0.06; p.rise = 0.008 * abs(s)
        case .run: let s = sin(q * 1.5); p.legA = 0.95 * s + 0.2; p.legB = -0.95 * s + 0.2; p.kneeA = -0.5 - 0.8 * max(0, cos(q * 1.5)); p.kneeB = -0.5 - 0.8 * max(0, -cos(q * 1.5)); p.armA = -0.9 * s; p.armB = 0.9 * s; p.elbowA = 1.5; p.elbowB = 1.5; p.lean = 0.28; p.rise = 0.025 * abs(cos(q * 1.5))
        case .dance: p.lean = 0.16 * beat; p.legA = 0.32 + 0.12 * beat; p.kneeA = -0.35 + 0.2 * beat; p.legB = -0.32 + 0.12 * beat; p.kneeB = 0.3 + 0.2 * beat; p.armA = 2.5 + 0.35 * beat; p.elbowA = 0.5 * beat; p.armB = -2.1 + 0.6 * beat; p.elbowB = -0.7; p.rise = 0.02 * abs(beat); p.head = 0.15 * beat
        case .fall: p.spin = 1.9 + 0.35 * sin(q * 0.25); p.legA = 0.6 + 0.2 * beat; p.kneeA = -0.7; p.legB = -0.4; p.kneeB = -0.9; p.armA = 2.3 + 0.3 * beat; p.armB = -2.2 + 0.3 * beat; p.rise = 0.10 + 0.02 * br
        case .drive: p.legA = 1.4; p.kneeA = -0.6; p.legB = 1.4; p.kneeB = -0.5; p.armA = 1.2; p.elbowA = 0.4; p.armB = 1.1; p.elbowB = 0.4
        case .sleep: p.spin = -1.571; p.legA = 0.05; p.legB = 0.12; p.kneeA = -0.1; p.kneeB = -0.3; p.armA = 0.3; p.armB = 0.2; p.rise = 0.004 * br
        case .sit: p.legA = 1.45; p.kneeA = -1.35; p.legB = 1.3; p.kneeB = -1.25; p.lean = 0.12 + 0.02 * br; p.armA = 0.75; p.elbowA = 0.5; p.armB = 0.6; p.elbowB = 0.6; p.head = 0.16
        case .fly: p.spin = 1.25 + 0.08 * br; p.armA = 2.95; p.elbowA = 0; p.armB = 0.1; p.elbowB = 0; p.legA = 0.05 + 0.08 * beat; p.legB = -0.1 - 0.08 * beat; p.kneeB = -0.25; p.rise = 0.12 + 0.02 * br
        case .hug: p.lean = 0.08; p.armA = 1.35; p.elbowA = 0.45; p.armB = 1.15; p.elbowB = 0.55; p.head = 0.12 + 0.03 * br; p.legB = -0.1
        case .part: p.lean = 0.1; p.head = 0.3; p.legA = 0.18; p.legB = -0.18; p.armA = 0.05; p.armB = -0.02
        case .fight: let j = max(0, sin(q * 1.2)); p.lean = 0.1 + 0.12 * j; p.legA = 0.45; p.kneeA = -0.4; p.legB = -0.45; p.kneeB = -0.2; p.armA = 1.0 + 0.55 * j; p.elbowA = 1.7 * (1 - j); p.armB = 0.8; p.elbowB = 1.8
        case .sing: p.lean = -0.08 + 0.05 * beat; p.armA = 1.0; p.elbowA = 1.75; p.armB = -1.9 + 0.2 * beat; p.elbowB = -0.4; p.legA = 0.18; p.legB = -0.18; p.head = -0.12
        case .cry: p.legA = 1.9; p.kneeA = -2.3; p.legB = 1.8; p.kneeB = -2.2; p.lean = 0.45 + 0.03 * sin(q * 0.8); p.armA = 1.0; p.elbowA = 1.0; p.armB = 0.9; p.elbowB = 1.1; p.head = 0.45
        case .phone: p.armA = 0.75; p.elbowA = 2.25; p.armB = -0.1; p.head = 0.08; p.legB = -0.12; p.legA = 0.05
        case .climb: let s = sin(q * 0.6); p.lean = 0.2; p.legA = 0.9 + 0.35 * s; p.kneeA = -1.1; p.legB = 0.1 - 0.35 * s; p.kneeB = -0.3; p.armA = 2.6 - 0.3 * s; p.armB = 2.2 + 0.3 * s; p.head = -0.25
        case .swim: let s = q * 0.6; p.spin = 1.45; p.armA = 1.57 + 1.5 * sin(s); p.armB = 1.57 - 1.5 * sin(s); p.legA = 0.25 * sin(s * 3); p.legB = -0.25 * sin(s * 3); p.rise = 0.01 * br
        case .jump: let u = (t * 1.1 + seed).truncatingRemainder(dividingBy: 1), h = 4 * u * (1 - u); p.rise = 0.13 * h; p.armA = 2.7; p.armB = -2.7; p.legA = 0.5 * h; p.kneeA = -0.9 * h; p.legB = -0.4 * h; p.kneeB = -0.8 * h
        case .pray: p.legA = 1.5; p.kneeA = -2.6; p.legB = 0.1; p.kneeB = -1.6; p.armA = 1.1; p.elbowA = 1.3; p.armB = 1.0; p.elbowB = 1.4; p.head = 0.25
        case .look: p.head = -0.35; p.lean = -0.06; p.armA = 0.1; p.armB = -0.15; p.legA = 0.1; p.legB = -0.1
        case .wave: p.armA = 2.6; p.elbowA = 0.45 * sin(q * 1.6); p.legA = 0.1; p.legB = -0.1
        case .stand: p.legA = 0.09; p.legB = -0.09
        }
        return p
    }

    /// Figur mit den Füssen bei (x, y). d: Blickrichtung. who 0: Hauptfigur, 1: Begleitung
    private func person(_ b: Brush, _ x: Double, _ y: Double, _ H: Double, _ d: Double, _ p: Pose, _ who: Int, _ t: Double, wind: Double, tint: RGB, _ f: Double) {
        let coat = (who == 0 ? hi : sec).mix(tint, f), scarf = (who == 0 ? RGB(0xFFF4E2) : hi).mix(tint, f * 0.7), skin = RGB(0xF2C9A8).mix(sec, 0.18).mix(tint, f), dark = RGB(0x1B1722).mix(tint, f), leg = RGB(0x2C2A3E).mix(tint, f), shade = coat.mix(RGB(0x120A1C), 0.28)
        let hipY = -0.47 * H - p.rise, cs = cos(p.spin), sn = sin(p.spin)
        // Dreht alles um die Hüfte; Winkel laufen mit
        func w(_ px: Double, _ py: Double) -> (Double, Double) { (x + d * (px * cs - (py - hipY) * sn), y + hipY + px * sn + (py - hipY) * cs) }
        func limb(_ px: Double, _ py: Double, _ a: Double, _ len: Double, _ th: Double, _ c: RGB) -> (Double, Double) {
            let e = (px + sin(a) * len, py + cos(a) * len), A = w(px, py), B = w(e.0, e.1)
            _ = b.limb(A.0, A.1, atan2(B.0 - A.0, B.1 - A.1), len, th, c); return e
        }
        let sx = sin(p.lean) * 0.29 * H, sy = hipY - cos(p.lean) * 0.29 * H        // Schultern
        // hinterer Arm und hinteres Bein
        let e2 = limb(sx, sy + 0.02 * H, p.armB, 0.155 * H, 0.058 * H, shade), h2 = limb(e2.0, e2.1, p.armB + p.elbowB, 0.135 * H, 0.05 * H, shade); let hb = w(h2.0, h2.1); b.round(hb.0, hb.1, 0.052 * H, 0.052 * H, skin)
        for (a, k, c) in [(p.legB, p.kneeB, leg.mix(RGB(0x08060E), 0.3)), (p.legA, p.kneeA, leg)] {
            let n = limb(0, hipY, a, 0.215 * H, 0.078 * H, c), g = limb(n.0, n.1, a + k, 0.21 * H, 0.062 * H, c), s = w(g.0 + 0.028 * H, g.1 + 0.012 * H)
            b.round(s.0, s.1, 0.105 * H, 0.05 * H, RGB(0xF4F1EE).mix(tint, f), rot: d * p.spin)
        }
        // Rumpf, Kopf, Haare
        let m = w(sx / 2, (hipY + sy) / 2); b.round(m.0, m.1, 0.155 * H, 0.36 * H, coat, rot: d * (p.lean + p.spin), r: 0.065 * H)
        let na = p.lean + p.head * 0.5, hx = sx + sin(na) * 0.115 * H, hy = sy - cos(na) * 0.115 * H, hc = w(hx, hy), ha = d * (p.head + p.lean + p.spin)
        let sc = w(sx + 0.003 * H, sy - 0.028 * H)
        // Schal flattert nach hinten
        var at = sc; for n in 0..<4 { let g = -d * (1.25 + 0.3 * wind + 0.28 * sin(t * 5.2 - Double(n) * 0.9)) + (p.spin > 0.8 ? -d * 0.6 : 0); at = b.limb(at.0, at.1, g, 0.055 * H, (0.05 - 0.006 * Double(n)) * H, scarf) }
        let face = { (u: Double, v: Double) in (hc.0 + (u * d * cos(ha) - v * sin(ha)) * H, hc.1 + (u * d * sin(ha) + v * cos(ha)) * H) }
        if who == 1 { let q = face(-0.045, 0.045); b.round(q.0, q.1, 0.125 * H, 0.2 * H, dark, rot: ha, r: 0.06 * H) }
        let hh = face(-0.012, -0.018); b.round(hh.0, hh.1, 0.175 * H, 0.172 * H, dark)
        let fc = face(0.018, 0.012); b.round(fc.0, fc.1, 0.138 * H, 0.145 * H, skin); let no = face(0.088, 0.02); b.round(no.0, no.1, 0.026 * H, 0.022 * H, skin)
        let fr = face(0.022, -0.055); b.round(fr.0, fr.1, 0.14 * H, 0.052 * H, dark, rot: ha - d * 0.12)
        let shut = p.head > 0.4 || abs(p.spin + 1.571) < 0.01 || (t * 0.31 + Double(who) * 0.4).truncatingRemainder(dividingBy: 1) < 0.035, ey = face(0.052, 0.008); b.round(ey.0, ey.1, 0.017 * H, (shut ? 0.005 : 0.024) * H, dark, rot: ha)
        let ck = face(0.035, 0.042); b.round(ck.0, ck.1, 0.03 * H, 0.018 * H, RGB(0xF08A8A), 0.45)
        b.round(sc.0, sc.1, 0.135 * H, 0.055 * H, scarf, rot: ha * 0.6)
        // vorderer Arm
        let e1 = limb(sx, sy + 0.02 * H, p.armA, 0.155 * H, 0.06 * H, coat.mix(RGB(0xFFFFFF), 0.07)), h1 = limb(e1.0, e1.1, p.armA + p.elbowA, 0.135 * H, 0.052 * H, coat.mix(RGB(0xFFFFFF), 0.07)), hf = w(h1.0, h1.1)
        b.round(hf.0, hf.1, 0.055 * H, 0.055 * H, skin)
    }

    /// Ein Bild der Geschichte, Mitte bei (cx, cy)
    private func panel(_ story: Story, _ n: Int, _ cx: Double, _ cy: Double, _ PW: Double, _ PH: Double, _ alpha: Double) {
        let b = story.beats[n], start = words[b.line.lowerBound].start, u = max(0, t - start), T = u + Double(b.seed) * 1.7, seed = Double(b.seed), d = b.seed % 5 == 3 ? -1.0 : 1.0
        func rn(_ k: Int, _ s: Int) -> Double { let v = sin(Double(k) * 127.1 + Double(s) * 311.7 + seed * 74.7) * 43758.5453; return v - v.rounded(.down) }
        shape(.round, cx, cy + 0.012, PW + 0.03, PH + 0.03, RGB(0), 0.35 * alpha, radius: 0.02) { $0.blur = 0.02 }
        shape(.round, cx, cy, PW + 0.022, PH + 0.022, RGB(0xFBF7F0), alpha, radius: 0.012)
        // Kamera: mal weit, mal nah, immer ein langsamer Zug
        let shot = [1.0, 1.22, 0.92, 1.42][(b.seed + b.round) % 4] * ([.fly, .fall, .climb, .swim, .drive].contains(b.act) ? 0.86 : 1), z = shot * (1 + 0.012 * min(8, u)), clip = SIMD4(cx - PW / 2, cy - PH / 2, cx + PW / 2, cy + PH / 2)
        let B = Brush(s: self, ox: cx, oy: cy - 0.22 * (shot - 1) * PH, z: z * PH, clip: clip, a: alpha), G = 0.32, L = PW / PH + 0.7      // G: Boden, L: Breite bei Bedarf
        let night = b.light == .night, ink = RGB(0x0B0A18)
        let top = night ? ink.mix(hi, 0.16) : b.light == .dusk ? hi.mix(RGB(0x3A1D5C), 0.45) : sec.mix(RGB(0x9CD4FF), 0.55), low = night ? ink.mix(hi, 0.5) : b.light == .dusk ? RGB(0xFFB98A).mix(sec, 0.35) : RGB(0xFFFDF4).mix(sec, 0.15)
        let grey = b.weather == .rain || b.weather == .storm || b.weather == .fog ? 0.4 : 0.0, haze = RGB(0x5C6478).mix(hi, 0.15)
        let far = low.mix(top, 0.45).mix(haze, grey), near = ink.mix(hi, night ? 0.22 : 0.34), mid = far.mix(near, 0.5)
        for k in 0..<9 { let f = Double(k) / 8; B.box(0, -0.75 + 1.25 * f, L + 1, 0.17, top.mix(low, f * f).mix(haze, grey)) }
        let speed = [.walk: 0.16, .run: 0.5, .drive: 1.1, .fly: 0.35, .swim: 0.14][b.act] ?? 0.0, go = u * speed * d
        /// Wiederholt Dinge über die Breite, die Welt zieht je nach Tiefe vorbei
        func row(_ step: Double, _ depth: Double, _ f: (Double, Int) -> Void) { let o = go * depth, a = Int(((o - L / 2 - step) / step).rounded(.down)), z = Int(((o + L / 2 + step) / step).rounded(.up)); for k in a...max(a, z) { f(Double(k) * step - o, k) } }
        let inside = b.place == .room || b.place == .club
        if !inside {
            if night || b.place == .space { for k in 0..<34 { let tw = 0.4 + 0.6 * abs(sin(t * (0.6 + rn(k, 3)) + Double(k))); B.round((rn(k, 1) - 0.5) * L, -0.55 + rn(k, 2) * (b.place == .space ? 1.1 : 0.62), 0.006 + 0.005 * rn(k, 4), 0.006 + 0.005 * rn(k, 4), RGB(0xFFFFFF), tw * (1 - grey)) } }
            let sx = 0.42 * (b.seed % 2 == 0 ? 1 : -1), sy = b.light == .dusk ? 0.10 : -0.27, disc = night ? RGB(0xFFF6DC) : b.light == .dusk ? RGB(0xFFE3A8) : RGB(0xFFF3C4)
            if b.place != .space { B.glow(sx, sy, night ? 0.6 : 0.95, disc, (night ? 0.35 : 0.6) * (1 - grey)); B.round(sx, sy, b.light == .dusk ? 0.3 : 0.17, b.light == .dusk ? 0.3 : 0.17, disc, 1 - grey); if night { B.round(sx + 0.045, sy - 0.02, 0.15, 0.15, top.mix(hi, 0.12), 1 - grey) } }
            if b.place != .space { row(0.62, 0.1) { x, k in let y = -0.33 + 0.2 * rn(k, 6), c = RGB(0xFFFFFF).mix(far, night ? 0.75 : 0.25).mix(haze, grey), x = x + 0.02 * t; for (dx, dy, w) in [(-0.07, 0.01, 0.13), (0.0, -0.02, 0.16), (0.08, 0.012, 0.12)] { B.round(x + dx, y + dy, w, w * 0.55, c, 0.75) }; B.round(x, y + 0.03, 0.3, 0.05, c, 0.75) } }
        }
        var ground = G
        switch b.place {
        case .city:
            row(0.16, 0.12) { x, k in let h = 0.24 + 0.3 * rn(k, 7); B.box(x, G - h / 2, 0.135, h, far.mix(near, 0.3)) }
            row(0.25, 0.4) { x, k in
                let h = 0.3 + 0.38 * rn(k, 8), w = 0.2; B.box(x, G - h / 2, w, h, mid); if rn(k, 9) > 0.6 { B.box(x, G - h - 0.03, 0.008, 0.07, mid) } else { B.box(x + 0.03, G - h - 0.012, 0.07, 0.03, mid) }
                for r in 0..<Int(h / 0.075) { for c in 0..<3 where rn(k * 31 + r * 7 + c, 10) > (night ? 0.35 : 0.6) { B.box(x - 0.06 + Double(c) * 0.06, G - h + 0.05 + Double(r) * 0.075, 0.028, 0.036, RGB(0xFFD98A).mix(sec, 0.2), night ? 0.95 : 0.55) } }
            }
            B.box(0, G + 0.3, L + 1, 0.6, near); B.box(0, G + 0.004, L + 1, 0.012, near.mix(RGB(0xFFFFFF), 0.25)); row(0.3, 1) { x, _ in B.box(x, G + 0.13, 0.14, 0.012, RGB(0xFFFFFF), 0.35) }
            row(1.15, 1) { x, _ in B.box(x + 0.4, G - 0.21, 0.012, 0.42, near); B.box(x + 0.37, G - 0.42, 0.07, 0.012, near); if night { B.glow(x + 0.34, G - 0.4, 0.34, RGB(0xFFDFA0), 0.6) }; B.round(x + 0.34, G - 0.41, 0.045, 0.022, RGB(0xFFE9B8)) }
        case .road:
            row(0.5, 0.12) { x, k in B.tri(x, G - 0.1 - 0.08 * rn(k, 7), 0.7, 0.3 + 0.16 * rn(k, 7), far.mix(near, 0.3)) }
            row(0.34, 0.45) { x, k in if rn(k, 8) > 0.4 { B.box(x, G - 0.05, 0.014, 0.1, near); B.round(x, G - 0.13, 0.12, 0.14, mid.mix(RGB(0x2F7D5B), 0.25)) } }
            B.box(0, G + 0.3, L + 1, 0.6, near.mix(RGB(0x24222E), 0.6)); B.box(0, G + 0.01, L + 1, 0.02, mid); row(0.34, 1) { x, _ in B.box(x, G + 0.14, 0.17, 0.014, RGB(0xFFF1C8), 0.85) }
        case .room:
            let wall = night ? near.mix(hi, 0.25) : sec.mix(RGB(0xFFF1E0), 0.5); B.box(0, -0.2, L + 1, 1.3, wall)
            for k in -5...5 { B.box(Double(k) * 0.24, -0.2, 0.1, 1.3, RGB(0xFFFFFF), 0.035) }
            let wx = 0.34 * d; B.box(wx, -0.12, 0.36, 0.42, RGB(0xFBF7F0)); B.box(wx, -0.12, 0.32, 0.38, top); B.box(wx, -0.02, 0.32, 0.18, low, 0.7); B.round(wx + 0.07, -0.21, 0.07, 0.07, RGB(0xFFF1C4)); B.box(wx, -0.12, 0.014, 0.38, RGB(0xFBF7F0)); B.box(wx, -0.12, 0.32, 0.014, RGB(0xFBF7F0))
            for s in [-1.0, 1.0] { B.round(wx + s * (0.2 + 0.008 * sin(t * 1.2 + s)), -0.09, 0.075, 0.5, hi.mix(wall, 0.3), r: 0.02) }
            B.box(0, G + 0.3, L + 1, 0.6, near.mix(RGB(0x5A3A30), 0.5)); B.round(-0.05, G + 0.07, 0.95, 0.07, hi.mix(near, 0.35)); B.box(0, G, L + 1, 0.012, RGB(0xFBF7F0), 0.5)
            let lx = -0.62 * d; B.box(lx, G - 0.2, 0.012, 0.4, RGB(0x2A2230)); B.tri(lx, G - 0.42, 0.16, 0.12, RGB(0xFFE3A6)); B.glow(lx, G - 0.38, 0.75, RGB(0xFFDFA0), night ? 0.55 : 0.2)
            B.box(-0.3 * d, -0.2, 0.17, 0.21, RGB(0x2A2230)); B.box(-0.3 * d, -0.2, 0.145, 0.185, sec); B.icon("heart.fill", -0.3 * d, -0.2, 0.08, hi)
        case .sea:
            let w = hi.mix(RGB(0x0B5C8A), 0.5).mix(ink, night ? 0.5 : 0.08); for k in 0..<4 { B.box(0, 0.16 + 0.05 * Double(k), L + 1, 0.06, w.mix(low, 0.5 - 0.13 * Double(k))) }
            for k in 0..<16 { B.round((rn(k, 5) - 0.5) * L + 0.02 * sin(t + Double(k)), 0.15 + 0.17 * rn(k, 6), 0.05 + 0.06 * rn(k, 7), 0.006, RGB(0xFFFFFF), 0.25 + 0.3 * abs(sin(t * 0.9 + Double(k)))) }
            if b.act == .swim { ground = 0.24; for r in 0..<3 { row(0.13, 0.6 + 0.3 * Double(r)) { x, k in B.round(x, 0.33 + 0.1 * Double(r) + 0.014 * sin(t * 2 + Double(k) * 0.9), 0.17, 0.11, w.mix(ink, 0.1 * Double(r))) }; B.box(0, 0.45 + 0.1 * Double(r), L + 1, 0.2, w.mix(ink, 0.1 * Double(r))) } }
            else { let bx = -0.35 * d + 0.02 * u; B.tri(bx + 0.02, 0.06, 0.12, 0.17, RGB(0xFBF7F0)); B.round(bx, 0.16, 0.2, 0.035, RGB(0x3A2A3A)); let sand = RGB(0xF3D9A6).mix(hi, night ? 0.35 : 0.08).mix(ink, night ? 0.45 : 0); B.round(0, G + 0.33, L * 1.5, 0.66, sand, r: 0.08); B.round(0.04 * sin(t * 0.8), G + 0.005, L * 1.4, 0.02, RGB(0xFFFFFF), 0.7) }
        case .nature:
            row(0.55, 0.12) { x, k in B.round(x, G + 0.12, 0.85, 0.5 + 0.2 * rn(k, 7), far.mix(RGB(0x3E8E6A), 0.35)) }
            let green = RGB(0x2C7A57).mix(hi, 0.25).mix(ink, night ? 0.5 : 0.05)
            row(0.27, 0.45) { x, k in let h = 0.24 + 0.2 * rn(k, 8), c = green.mix(far, 0.25); B.box(x, G - 0.04, 0.02, 0.1, near); if rn(k, 9) > 0.45 { for j in 0..<3 { B.tri(x, G - 0.1 - h * 0.27 * Double(j), 0.2 - 0.04 * Double(j), h * 0.5, c.mix(RGB(0xFFFFFF), 0.04 * Double(j))) } } else { B.box(x, G - h * 0.35, 0.02, h * 0.7, near); B.round(x + 0.006 * sin(t + Double(k)), G - h * 0.85, 0.2, 0.2, c); B.round(x - 0.05, G - h * 0.7, 0.13, 0.13, c) } }
            B.box(0, G + 0.3, L + 1, 0.6, green); row(0.17, 1) { x, k in let s = 0.012 * sin(t * 1.6 + Double(k)); B.round(x, G - 0.012, 0.006, 0.05, green.mix(RGB(0xFFFFFF), 0.2), rot: s * 6); if rn(k, 11) > 0.45 { B.round(x + s, G - 0.04, 0.024, 0.024, [sec, RGB(0xFFF4E2), hi][abs(k) % 3]) } }
        case .mountain:
            row(0.55, 0.08) { x, k in let h = 0.5 + 0.25 * rn(k, 7), c = far.mix(near, 0.3); B.tri(x, G - h / 2, 0.8, h, c); B.tri(x, G - h + h * 0.11, 0.176, h * 0.22, RGB(0xFFFFFF).mix(c, 0.12)) }
            row(0.7, 0.3) { x, k in B.tri(x + 0.2, G - 0.1, 0.95, 0.3 + 0.12 * rn(k, 8), mid) }
            B.box(0, G + 0.3, L + 1, 0.6, near)
            if b.act == .climb { for k in 0..<9 { B.box(-0.72 * d + 0.2 * d * Double(k), G + 0.05 - 0.075 * Double(k) + 0.4, 0.21, 0.8, near.mix(mid, 0.25 + 0.05 * Double(k % 2))) }; ground = G - 0.25 }
        case .sky:
            row(0.42, 0.8) { x, k in let y = 0.34 + 0.12 * rn(k, 8), c = RGB(0xFFFFFF).mix(far, night ? 0.6 : 0.12); for (dx, dy, w) in [(-0.13, 0.03, 0.24), (0.0, -0.03, 0.3), (0.14, 0.02, 0.24)] { B.round(x + dx, y + dy, w, w * 0.7, c) }; B.box(x, y + 0.2, 0.46, 0.3, c) }
            for k in 0..<4 { let x = ((rn(k, 5) + u * 0.04).truncatingRemainder(dividingBy: 1) - 0.5) * L * d, y = -0.28 + 0.2 * rn(k, 6), f = 0.35 + 0.3 * sin(t * 6 + Double(k)); for s in [-1.0, 1.0] { B.round(x + s * 0.016, y, 0.038, 0.007, near, rot: s * f) } }
            ground = 0.24
        case .space:
            let c = hi.mix(ink, 0.2), px = 0.42 * d; B.glow(-0.4 * d, -0.1, 0.9, hi, 0.35); B.round(px, -0.16, 0.34, 0.34, c); B.round(px - 0.03, -0.2, 0.2, 0.035, sec, 0.5, rot: -0.2); B.round(px + 0.02, -0.12, 0.26, 0.03, sec, 0.4, rot: -0.2); B.put(.ring, px, -0.16, 0.62, 0.13, sec, 0.9, rot: -0.3, stroke: 0.012)
            B.round(0, G + 0.62, L * 1.1, 1.0, RGB(0xD9D3E6).mix(hi, 0.25)); for k in 0..<7 { B.round((rn(k, 8) - 0.5) * L * 0.8, G + 0.19 + 0.1 * rn(k, 9), 0.12, 0.03, RGB(0x8F88A8).mix(hi, 0.2)) }; let s = (u * 0.35 + 0.2).truncatingRemainder(dividingBy: 1); B.round(0.7 - 1.3 * s, -0.42 + 0.35 * s, 0.2, 0.008, RGB(0xFFFFFF), sin(s * .pi), rot: -0.26); ground = b.act == .fly ? 0.2 : G - 0.01
        case .club:
            B.box(0, -0.1, L + 1, 1.3, ink.mix(hi, 0.18)); let bt = 0.5 + 0.5 * sin(t * 6.9)
            for k in 0..<5 { let a = 0.55 * sin(t * (0.7 + 0.13 * Double(k)) + Double(k) * 1.7), x = (Double(k) - 2) * 0.34; B.put(.label, x + 0.42 * sin(a), -0.52 + 0.42 * cos(a), 0.11, 0.95, [hi, sec, txt][k % 3], 0.17 + 0.1 * bt, rot: -a) }
            for r in 0..<3 { for k in -5...5 { B.box(Double(k) * 0.21 * (1 + 0.12 * Double(r)), G + 0.03 + 0.075 * Double(r), 0.2 * (1 + 0.12 * Double(r)), 0.07, (k + r + Int(t * 1.7)) % 2 == 0 ? hi : (k + r) % 3 == 0 ? sec : near, 0.85) } }
            B.box(0, -0.42, 0.006, 0.2, txt); B.icon("ml.disco", 0, -0.3, 0.2, RGB(0xFFFFFF)); B.glow(0, -0.3, 0.6, sec, 0.35 * bt)
            for k in 0..<9 where k != 4 { let x = (Double(k) - 4) * 0.23, h = 0.02 * abs(sin(t * 6.9 / 2 + Double(k))); B.round(x, G - 0.17 - h, 0.075, 0.08, ink); B.round(x, G - 0.02 - h, 0.13, 0.22, ink, r: 0.05); if k % 2 == 0 { B.round(x + 0.055, G - 0.17 - h, 0.026, 0.15, ink, rot: 0.35) } }
        case .desert:
            let s = RGB(0xF0C078).mix(hi, 0.15).mix(ink, night ? 0.45 : 0); row(0.7, 0.15) { x, k in B.round(x, G + 0.12, 1.1, 0.42 + 0.1 * rn(k, 7), s.mix(far, 0.45)) }
            B.box(0, G + 0.3, L + 1, 0.6, s); row(0.8, 0.7) { x, k in let c = RGB(0x3C8262).mix(ink, night ? 0.4 : 0.05), x = x + 0.33; B.round(x, G - 0.11, 0.05, 0.26, c); B.round(x + 0.05, G - 0.12, 0.032, 0.1, c); B.round(x + 0.03, G - 0.08, 0.06, 0.03, c); B.round(x - 0.05, G - 0.15, 0.032, 0.09, c); B.round(x - 0.03, G - 0.11, 0.06, 0.03, c) }
        }

        // Handlung
        let H = 0.42, P = pose(b.act, T, seed), tint = near, f = night && !inside ? 0.16 : 0.0, blow = b.weather == .wind || b.weather == .storm ? 1.6 : speed * 1.4
        let both = b.two || b.round >= 1, pair = b.act == .hug || b.act == .part || (both && [.walk, .dance, .sit, .look, .stand, .jump].contains(b.act)), x0 = pair && b.act != .part ? -0.1 * d : b.act == .part ? 0.2 * d + 0.02 * min(6, u) * d : -0.02 * d
        func shadow(_ x: Double, _ w: Double) { B.round(x, ground + 0.055, w, 0.03, RGB(0), 0.25) }
        let foot = ground + 0.05
        switch b.act {
        case .drive:
            let y = G + 0.075, x = 0.02 * sin(t * 0.9), j = 0.003 * sin(t * 19)
            shadow(x, 0.75); let cab = RGB(0x15131F), body = hi
            B.round(x - 0.03 * d, y - 0.18 + j, 0.36, 0.2, body, r: 0.08); B.round(x - 0.03 * d, y - 0.185 + j, 0.32, 0.155, sec.mix(RGB(0xE8F6FF), 0.6), r: 0.06)
            let hx = x + 0.035 * d; B.round(hx, y - 0.165 + j, 0.075, 0.08, cab); B.round(hx + 0.008 * d, y - 0.158 + j, 0.06, 0.064, RGB(0xF2C9A8)); B.round(hx - 0.01 * d, y - 0.105 + j, 0.1, 0.06, RGB(0xFFF4E2)); if both { B.round(hx - 0.13 * d, y - 0.16 + j, 0.078, 0.085, cab); B.round(hx - 0.122 * d, y - 0.152 + j, 0.058, 0.062, RGB(0xF2C9A8)) }
            B.box(x - 0.05 * d, y - 0.185 + j, 0.012, 0.16, body); B.round(x, y - 0.075 + j, 0.68, 0.12, body, r: 0.045); B.box(x, y - 0.05 + j, 0.64, 0.014, RGB(0xFFFFFF), 0.35)
            for s in [-0.2, 0.21] { B.round(x + s, y - 0.015, 0.115, 0.115, cab); B.round(x + s, y - 0.015, 0.056, 0.056, RGB(0xD8D4E0)); for k in 0..<2 { B.box(x + s, y - 0.015, 0.05, 0.008, cab, rot: t * 12 * d + Double(k) * 1.571) } }
            B.round(x + 0.325 * d, y - 0.085 + j, 0.03, 0.035, RGB(0xFFF6CF)); B.round(x - 0.33 * d, y - 0.085 + j, 0.018, 0.035, RGB(0xFF5A4E)); if night || b.weather != .clear { B.glow(x + 0.5 * d, y - 0.08, 0.6, RGB(0xFFF1BF), 0.45) }
        case .sleep:
            let y = G + 0.05; B.round(0, y - 0.05, 0.82, 0.12, RGB(0x3A2A3A), r: 0.02); B.box(-0.4, y - 0.12, 0.03, 0.3, RGB(0x3A2A3A)); B.round(0.0, y - 0.13, 0.78, 0.09, RGB(0xFBF7F0), r: 0.03); B.round(-0.28, y - 0.185, 0.2, 0.07, RGB(0xFFFFFF))
            person(B, -0.04, y - 0.005, H, 1, P, 0, t, wind: 0, tint: tint, f)
            B.round(0.09, y - 0.155 + P.rise, 0.58, 0.12, hi, r: 0.05); B.round(-0.18, y - 0.19 + P.rise, 0.07, 0.05, sec, r: 0.02)
            for k in 0..<3 { let q = (t * 0.35 + Double(k) / 3).truncatingRemainder(dividingBy: 1); B.s.text("z", B.ox + (-0.22 + 0.16 * q) * B.z, B.oy + (-0.02 - 0.32 * q) * B.z, (0.04 + 0.04 * q) * B.z, RGB(0xFFFFFF), sin(q * .pi) * alpha) { $0.clip = clip } }
        case .fall:
            for k in 0..<14 { let q = (rn(k, 5) - u * (0.7 + 0.5 * rn(k, 6))).truncatingRemainder(dividingBy: 1); B.box((rn(k, 7) - 0.5) * L, (q < 0 ? q + 1 : q) * 1.4 - 0.7, 0.005, 0.16, RGB(0xFFFFFF), 0.4) }
            person(B, 0.02 * sin(t * 1.3), 0.17, H, d, P, 0, t, wind: 1.6, tint: tint, f)
        case .fly:
            person(B, 0.03 * sin(t * 0.8), ground + 0.1, H, d, P, 0, t, wind: 1.4, tint: tint, f); if both { person(B, -0.34 * d + 0.02 * sin(t), ground + 0.2, H * 0.92, d, pose(.fly, T + 0.4, seed), 1, t + 0.3, wind: 1.4, tint: tint, f) }
        case .swim:
            person(B, 0, 0.43, H, d, P, 0, t, wind: 0.2, tint: tint, f)
            let w = hi.mix(RGB(0x0B5C8A), 0.5).mix(ink, night ? 0.5 : 0.08); row(0.11, 1.3) { x, k in B.round(x, 0.35 + 0.012 * sin(t * 2.4 + Double(k)), 0.15, 0.09, w.mix(RGB(0xFFFFFF), 0.06)) }; B.box(0, 0.5, L + 1, 0.26, w.mix(RGB(0xFFFFFF), 0.06)); for k in 0..<5 { let q = (t * 1.4 + Double(k) * 0.2).truncatingRemainder(dividingBy: 1); B.round((0.16 + 0.05 * Double(k % 3)) * d, 0.29 - 0.09 * sin(q * .pi), 0.014, 0.014, RGB(0xFFFFFF), 1 - q) }
        default:
            if b.act == .sit { let c = b.place == .room ? hi.mix(ink, 0.35) : RGB(0x6B4A3C); let w = pair ? 0.62 : 0.4, y = foot - 0.105; if b.place == .room { B.round(0, y - 0.09, w + 0.08, 0.2, c, r: 0.05); B.round(0, y + 0.02, w + 0.1, 0.1, c.mix(RGB(0xFFFFFF), 0.1), r: 0.03) } else { B.box(0, y - 0.01, w, 0.022, c); B.box(0, y - 0.09, w, 0.022, c); for s in [-1.0, 1.0] { B.box(s * w * 0.42, y + 0.05, 0.016, 0.12, c.mix(ink, 0.3)) } } }
            let up = b.act == .sit ? 0.0 : 0.0, sitDown = b.act == .sit ? 0.095 : b.act == .cry ? 0.17 : b.act == .pray ? 0.09 : 0
            if b.act != .jump { shadow(x0, 0.22) } else { shadow(x0, 0.2 - 0.5 * P.rise) }
            if pair {
                let x1 = b.act == .part ? -0.28 * d - 0.03 * min(6, u) * d : x0 + (b.act == .hug ? 0.155 : 0.21) * d, q = b.act == .part ? pose(.walk, T, seed + 1) : pose(b.act, T + 0.22, seed + 1), dd = b.act == .hug || b.act == .dance ? -d : b.act == .part ? -d : d
                shadow(x1, 0.2); person(B, x1, foot + sitDown + up, H * 0.95, dd, q, 1, t + 0.2, wind: blow, tint: tint, f)
            }
            person(B, x0, foot + sitDown, H, d, P, 0, t, wind: blow, tint: tint, f)
            switch b.act {
            case .hug: for k in 0..<4 { let q = (t * 0.4 + Double(k) / 4).truncatingRemainder(dividingBy: 1); B.icon("heart.fill", x0 + 0.08 * d + 0.09 * sin(Double(k) * 2.3 + q * 3), foot - 0.42 - 0.3 * q, 0.035 + 0.035 * q, k % 2 == 0 ? RGB(0xFF5D73) : sec, sin(q * .pi)) }
            case .part: B.icon("heart.slash.fill", -0.03 * d, foot - 0.5 + 0.01 * sin(t * 2), 0.09, RGB(0xFF5D73), 0.9)
            case .cry: for k in 0..<3 { let q = (t * 0.9 + Double(k) / 3).truncatingRemainder(dividingBy: 1); B.round(x0 + (0.115 + 0.01 * Double(k)) * d, foot - 0.12 + 0.13 * q * q, 0.012, 0.02, RGB(0x9FDCFF), 1 - q * 0.6) }
            case .sing: B.round(x0 + 0.098 * d, foot - 0.355, 0.026, 0.034, RGB(0x2A2230)); for k in 0..<4 { let q = (t * 0.45 + Double(k) / 4).truncatingRemainder(dividingBy: 1); B.icon(k % 2 == 0 ? "music.note" : "music.quarternote.3", x0 + (0.16 + 0.34 * q) * d, foot - 0.38 - 0.16 * q + 0.03 * sin(q * 9 + Double(k)), 0.06, k % 2 == 0 ? sec : RGB(0xFFFFFF), sin(q * .pi), rot: 0.2 * sin(t * 3)) }
            case .phone: B.round(x0 + 0.075 * d, foot - 0.355, 0.022, 0.045, RGB(0x15131F), rot: 0.2 * d, r: 0.006); for k in 1...3 { let q = (t * 0.9 + Double(k) / 3).truncatingRemainder(dividingBy: 1); B.put(.ring, x0 + 0.1 * d, foot - 0.37, 0.08 + 0.2 * q, 0.08 + 0.2 * q, sec, 0.7 * (1 - q), stroke: 0.007) }
            case .fight: let j = max(0, sin(t * 2 * .pi * 1.2)); B.icon("burst.fill", x0 + 0.27 * d, foot - 0.29, 0.16 * j, sec, j)
            case .pray, .look: for k in 0..<6 { let q = (t * 0.25 + rn(k, 12)).truncatingRemainder(dividingBy: 1); B.icon("sparkle", x0 + (rn(k, 13) - 0.4) * 0.5 * d, foot - 0.45 - 0.2 * rn(k, 14), 0.045 * sin(q * .pi), RGB(0xFFF6DC), 0.9) }
            case .run: for k in 0..<5 { let q = (t * 1.6 + rn(k, 12)).truncatingRemainder(dividingBy: 1); B.box(x0 - (0.16 + 0.3 * q) * d, foot - 0.07 - 0.3 * rn(k, 13), 0.12, 0.006, RGB(0xFFFFFF), 0.7 * (1 - q)) }
            default: break
            }
        }
        // Wetter liegt vor allem
        switch b.weather {
        case .rain, .storm:
            for k in 0..<60 { let q = (rn(k, 20) + t * (1.5 + 0.6 * rn(k, 21))).truncatingRemainder(dividingBy: 1), x = (rn(k, 22) - 0.5) * (L + 0.4) - 0.16 * q; B.box(x, q * 1.4 - 0.7, 0.004, 0.075, RGB(0xCFE8FF), 0.55, rot: 0.12) }
            if b.weather == .storm { let q = (t * 0.45 + seed * 0.37).truncatingRemainder(dividingBy: 1); if q < 0.1 { B.box(0, 0, L + 1, 1.6, RGB(0xFFFFFF), 0.5 * (1 - q * 10)); B.icon("bolt.fill", 0.3 * d, -0.22, 0.34, RGB(0xFFF6C4)) } }
        case .snow: for k in 0..<50 { let q = (rn(k, 20) + t * (0.1 + 0.1 * rn(k, 21))).truncatingRemainder(dividingBy: 1), s = 0.008 + 0.014 * rn(k, 23); B.round((rn(k, 22) - 0.5) * L + 0.03 * sin(t + Double(k)), q * 1.3 - 0.65, s, s, RGB(0xFFFFFF), 0.9) }; B.round(0, ground + 0.12, L * 1.4, 0.13, RGB(0xFFFFFF), 0.35, r: 0.03)
        case .wind: for k in 0..<9 { let q = (rn(k, 20) + t * 0.5).truncatingRemainder(dividingBy: 1); B.round((q - 0.5) * (L + 0.5) * d, -0.4 + 0.75 * rn(k, 21) + 0.03 * sin(q * 9), 0.2, 0.006, RGB(0xFFFFFF), 0.5 * sin(q * .pi)); B.round((q - 0.4) * (L + 0.5) * d, -0.35 + 0.7 * rn(k, 24) + 0.05 * sin(q * 12), 0.022, 0.012, sec, sin(q * .pi), rot: q * 14) }
        case .fog: for k in 0..<4 { B.round(0.15 * sin(t * 0.3 + Double(k) * 2), 0.0 + 0.13 * Double(k), L * 1.2, 0.16, RGB(0xE8EAF2), 0.3, blur: 0.06) }
        case .clear: break
        }
        // Jede Wiederholung des Refrains leuchtet etwas mehr
        if b.round > 0 { for k in 0..<min(14, b.round * 5) { let q = (t * 0.3 + rn(k, 30)).truncatingRemainder(dividingBy: 1); B.icon("sparkle", (rn(k, 31) - 0.5) * L * 0.8, 0.3 - 0.75 * q + 0.1 * rn(k, 32), 0.05 * sin(q * .pi), k % 2 == 0 ? RGB(0xFFF6DC) : sec) } }
    }

    /// Fortlaufender Comic: Die Kamera fährt von Bild zu Bild, das Wort des Augenblicks erscheint als Gedanke der Figur.
    func storyboard() {
        let story = Story.of(c.timeline), n = story.of[i], A = c.aspect
        let PW = min(1.36, A * 0.82) * min(1.05, S), PH = min(0.7, PW * 0.62), gap = 0.07, start = words[line.lowerBound].start
        let ride = Layout.smooth((t - start) / 0.5), zig = { (k: Int) in (k % 2 == 0 ? -0.018 : 0.018) }
        let camera = n == 0 ? 0 : Double(n) - 1 + ride, base = -0.085 - (n == 0 ? zig(0) : mix(zig(n - 1), zig(n), ride)) * 0.6
        for k in [n - 2, n - 1, n + 1, n] where story.beats.indices.contains(k) {
            let x = (Double(k) - camera) * (PW + gap)
            guard abs(x) < A / 2 + PW / 2 + 0.03 else { continue }
            if k > n {      // Das nächste Bild ist noch ein leeres Blatt
                shape(.round, x, base + zig(k), PW + 0.022, PH + 0.022, RGB(0xFBF7F0), 0.9, radius: 0.012); shape(.label, x, base + zig(k), PW, PH, RGB(0xE9E2D8).mix(hi, 0.12))
            } else { panel(story, k, x, base + zig(k), PW, PH, k == n ? 1 : mix(1, 0.75, ride)) }
        }
        // Gedankenblase mit dem Symbol des Worts, das gerade oder zuletzt gesungen wurde
        if let k = line.first(where: { $0 == i && icon($0) != nil }) ?? (line.lowerBound...i).last(where: { icon($0) != nil }), let ic = icon(k), since(k) < 2.6 {
            let q = pop((since(k) - 0.02) / 0.28) * (1 - Layout.smooth((since(k) - 2.2) / 0.4)), side = story.beats[n].seed % 2 == 0 ? -1.0 : 1.0, bx = side * PW * 0.3 + (Double(n) - camera) * (PW + gap), by = base - PH * 0.27
            shape(.round, bx, by + 0.006, 0.205 * q, 0.175 * q, RGB(0), 0.25, radius: 1) { $0.blur = 0.012 }
            shape(.round, bx, by, 0.2 * q, 0.17 * q, RGB(0xFFFFFF), 1, radius: 1)
            for (f, s) in [(0.42, 0.034), (0.6, 0.02)] { shape(.round, bx - side * PW * 0.3 * f, by + 0.13 * f + 0.045, s * q, s * q, RGB(0xFFFFFF), 1, radius: 1) }
            symbol(ic, bx, by, 0.105 * q, deep.mix(RGB(0x1A1020), 0.12), 1, rot: 0.06 * sin(t * 3))
        }
        caption(base + PH / 2 + 0.105, PW)
    }

    /// Textstreifen unter dem Bild: Die Zeile steht da, gesungene Wörter leuchten auf
    private func caption(_ y: Double, _ width: Double) {
        let W = min(c.aspect * 0.92, width * 1.12), size0 = 0.074 * S, space = 0.3
        // Auf höchstens zwei Zeilen umbrechen
        func total(_ r: Range<Int>) -> Double { r.map { m(words[$0].text).advance }.reduce(0, +) + space * Double(max(0, r.count - 1)) }
        var rows = [line]
        if total(line) * size0 > W, line.count > 1 {
            let half = total(line) / 2; let cut = (line.lowerBound + 1..<line.upperBound).min { abs(total(line.lowerBound..<$0) - half) < abs(total(line.lowerBound..<$1) - half) }!
            rows = [line.lowerBound..<cut, cut..<line.upperBound]
        }
        let size = rows.map { fitted($0, total($0), size0, W) }.min()!
        for (r, row) in rows.enumerated() {
            var x = -total(row) * size / 2; let yy = y + (Double(r) - Double(rows.count - 1) / 2) * size * 1.25
            for k in row {
                let a = m(words[k].text).advance * size, q = k <= i ? p(k, 0.2) : 0, now = k == i
                text(words[k].text, x + a / 2, yy - 0.012 * sin(q * .pi), size * (now ? 1 + 0.08 * (1 - q) : 1), now ? sec : k < i ? RGB(0xFFFFFF) : txt, k <= i ? 1 : 0.38); x += a + space * size
            }
        }
    }
    private func fitted(_ r: Range<Int>, _ total: Double, _ size: Double, _ W: Double) -> Double { min(size, W / max(0.1, total)) }
}
