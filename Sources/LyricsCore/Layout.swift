import Foundation

public struct RGB: Equatable, Codable {
    public var r, g, b: Double
    public init(_ hex: UInt32) { r = Double(hex >> 16 & 255) / 255; g = Double(hex >> 8 & 255) / 255; b = Double(hex & 255) / 255 }
    public var hex: String { String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded())) }
    /// Wahrgenommene Helligkeit 0…1
    public var light: Double { 0.3 * r + 0.59 * g + 0.11 * b }
    public func mix(_ o: RGB, _ t: Double) -> RGB {
        var c = self; c.r += (o.r - r) * t; c.g += (o.g - g) * t; c.b += (o.b - b) * t; return c
    }
}

public struct Palette: Equatable, Identifiable {
    public var id: String { name }
    public let name: String
    public let text, highlight, secondary: RGB
    public init(name: String, text: RGB, highlight: RGB, secondary: RGB) { self.name = name; self.text = text; self.highlight = highlight; self.secondary = secondary }
    init(_ n: String, _ t: UInt32, _ h: UInt32, _ s: UInt32) { name = n; text = RGB(t); highlight = RGB(h); secondary = RGB(s) }
    public static let all: [Palette] = [
        .init("Violett", 0xF9D9FE, 0xA66CF5, 0xEEB0FF), .init("Magenta", 0xFFDBDE, 0xE252A5, 0xFFB3BF),
        .init("Gold", 0xF1E6B9, 0xCA7C00, 0xEBC852), .init("Cyan", 0xB7F3F0, 0x00A0C5, 0x1FE7E8),
        .init("Limette", 0xE3EBBE, 0x3CAC22, 0xC1D868), .init("Blau", 0xC8ECFF, 0x3290FF, 0x8ED5FF),
        .init("Rot", 0xFFDDCD, 0xF15054, 0xFFB899), .init("Jade", 0xCAF1D1, 0x00A987, 0x7DE59E),
        .init("Orange", 0xFAE2B9, 0xE36700, 0xFEBE55), .init("Gelb", 0xEBE8BA, 0xC77E00, 0xDECE56),
        .init("Orchidee", 0xFFD9ED, 0xC75ED6, 0xFFADE0), .init("Grün", 0xDAEEC3, 0x00AD56, 0xABDE7A),
        .init("Weiss", 0xFFFFFF, 0xFFFFFF, 0xC9CCD6), .init("Silber", 0xF1F3F8, 0x9AA3B5, 0xCDD3E0),
        .init("Pink", 0xFFD6EA, 0xFF2D8E, 0xFF9CCB), .init("Koralle", 0xFFDDD4, 0xFF6F52, 0xFFB7A3),
        .init("Pfirsich", 0xFFEBDC, 0xFF9E66, 0xFFCFAE), .init("Zitrone", 0xFFFBD0, 0xFFE100, 0xFFF07A),
        .init("Neongrün", 0xDDFFD6, 0x39FF14, 0xA2FF8E), .init("Mint", 0xD9FFF0, 0x2FE0A5, 0x9DF5D3),
        .init("Türkis", 0xD0FAF6, 0x14C8BE, 0x86EBE4), .init("Himmel", 0xDDF1FF, 0x58B7FF, 0xACDCFF),
        .init("Indigo", 0xDEDFFF, 0x5B5BFF, 0xAEB0FF), .init("Lavendel", 0xEFE6FF, 0xB79CFF, 0xDACBFF),
    ]
    /// Alle Töne aus einer frei gewählten Farbe: Sie färbt das gesungene Wort, die übrigen Wörter werden hellere Töne davon.
    public static func custom(_ c: RGB) -> Palette {
        let white = RGB(0xFFFFFF), name = c.hex, pale = c.light > 0.8
        // Sehr dunkle Töne so weit aufhellen, dass sie auf Schwarz lesbar bleiben
        let c = c.light < 0.24 ? c.mix(white, (0.24 - c.light) / (1 - c.light)) : c
        return Palette(name: name, text: c.mix(white, 0.8), highlight: c, secondary: pale ? c.mix(RGB(0x8A90A0), 0.35) : c.mix(white, 0.5))
    }
    public static func named(_ n: String) -> Palette {
        if n.count == 7, n.hasPrefix("#"), let v = UInt32(n.dropFirst(), radix: 16) { return custom(RGB(v)) }
        return all.first { $0.name == n } ?? all[0]
    }
}

/// Schnitt der gewählten Schrift
public enum Face: String, Hashable, CaseIterable { case main, light, italic, black, condensed, serif, mono, outline }

/// Räumliche Lage: Mittelpunkt und Richtung der Breite und Höhe. z zeigt vom Betrachter weg.
public struct Plane: Equatable {
    public var o, u, v: SIMD3<Double>
    public init(_ o: SIMD3<Double>, u: SIMD3<Double> = [1, 0, 0], v: SIMD3<Double> = [0, 1, 0]) { self.o = o; self.u = u; self.v = v }
}
public enum Warp: Equatable {
    case flat
    case plane(Plane)           // Fläche im Raum
    case sphere(Double)         // auf eine Kugel gelegt, Radius
    case arc(Double)            // entlang eines Bogens, Radius (negativ: nach unten offen)
}

/// Ein gezeichnetes Element. Einheit ist die Bildschirmhöhe, Nullpunkt die Bildmitte, y nach unten.
public struct Sprite: Equatable {
    public enum Content: Hashable {
        case text(String, Face), icon(String), label
        case round, soft, ring, paper, page
    }
    public var content: Content
    public var x, y, w, h: Double
    public var rotation = 0.0, shear = 0.0
    public var color: RGB
    public var alpha: Double
    public var warp = Warp.flat
    public var blur = 0.0            // Anteil der Höhe
    public var radius = 0.0          // Eckenradius
    public var stroke = 0.0          // > 0: nur Umriss
    public var cells = 0.0           // > 0: Leuchtpunkte, < 0: Pixel (Anzahl über die Höhe)
    public var crop = SIMD2<Double>(0, 1)
    public var clip: SIMD4<Double>?  // sichtbarer Ausschnitt: links, oben, rechts, unten
    public init(content: Content, x: Double, y: Double, w: Double, h: Double, rotation: Double = 0, shear: Double = 0, color: RGB, alpha: Double) {
        self.content = content; self.x = x; self.y = y; self.w = w; self.h = h
        self.rotation = rotation; self.shear = shear; self.color = color; self.alpha = alpha
    }
}

/// Masse eines Worts bei Schriftgrösse 1. Das Bild ist auf die Mitte der Grossbuchstaben zentriert.
public struct TextSize: Equatable {
    public var advance, imageW, imageH, cap: Double
    public init(advance: Double, imageW: Double, imageH: Double, cap: Double) {
        self.advance = advance; self.imageW = imageW; self.imageH = imageH; self.cap = cap
    }
}

public enum Template: String, CaseIterable, Codable {
    case ship = "Ship", visual = "Visual", scatter = "Scatter", reel = "Reel", mosaic = "Mosaic", slant = "Slant"
    case elastic = "Elastic", stomp = "Stomp", warp = "Warp", recoil = "Recoil", flex = "Flex"
    case fisheye = "Fisheye", fisheyeVisual = "Fisheye Visual", glide = "Glide", iris = "Iris", followFocus = "Follow Focus", constellation = "Constellation"
    case echo = "Echo", prism = "Prism", hinge = "Hinge", torque = "Torque", rush = "Rush"
    case broadside = "Broadside", typeset = "Typeset", clippings = "Clippings", silver = "Silver Type", highlighter = "Highlighter"
    case portal = "Portal", storyboard = "Storyboard", script = "Script", cutscene = "Cutscene", arcade = "Arcade"

    public static let groups: [(String, [Template])] = [
        ("Wörter", [.ship, .visual, .scatter, .reel, .mosaic, .slant]), ("Dehnen & Zuschlagen", [.elastic, .stomp, .warp, .recoil, .flex]),
        ("Kamera & Linse", [.fisheye, .fisheyeVisual, .glide, .iris, .followFocus, .constellation]), ("Ebenen & Tiefe", [.echo, .prism, .hinge, .torque, .rush]),
        ("Papier & Druck", [.broadside, .typeset, .clippings, .silver, .highlighter]), ("Fenster & Szenen", [.portal, .storyboard, .script, .cutscene, .arcade]),
    ]
}

public struct LayoutContext {
    public var timeline: Timeline
    public var palette: Palette
    public var aspect: Double
    public var size: Double          // 1 = Normalgrösse
    public var icons: Bool
    public var measure: (String, Face) -> TextSize
    public init(timeline: Timeline, palette: Palette, aspect: Double, size: Double, icons: Bool, measure: @escaping (String, Face) -> TextSize) {
        self.timeline = timeline; self.palette = palette; self.aspect = aspect; self.size = size; self.icons = icons; self.measure = measure
    }
}

public enum Layout {
    /// Gerade gezeichnete Vorlage (nur auf dem Hauptthread benutzt)
    nonisolated(unsafe) static var active = Template.ship
    /// Reine Funktion der Songposition: gleiche Zeit, gleiches Bild.
    public static func sprites(_ template: Template, at t: Double, _ c: LayoutContext) -> [Sprite] {
        guard let i = c.timeline.index(at: t) else { return [] }
        let g = presence(i, t, c.timeline)
        guard g > 0.001 else { return [] }
        active = template
        let list: [Sprite]
        switch template {
        case .ship: list = ship(i, t, c)
        case .visual: list = visual(i, t, c)
        default: let stage = Stage(i, t, c); stage.draw(template); list = stage.out
        }
        return list.compactMap { var s = $0; s.alpha *= g; return s.alpha > 0.002 ? s : nil }
    }

    static let longGap = 3.0

    /// Blendet in langen Pausen aus, statt das letzte Wort stehen zu lassen.
    static func presence(_ i: Int, _ t: Double, _ tl: Timeline) -> Double {
        let w = tl.words[i]
        let nextStart = i + 1 < tl.words.count ? tl.words[i + 1].start : .infinity
        guard nextStart - w.end > longGap else { return 1 }
        return 1 - smooth((t - w.end - 0.9) / 0.5)
    }

    static func progress(_ i: Int, _ t: Double, _ tl: Timeline, _ length: Double) -> Double {
        let start = tl.words[i].start
        let next = i + 1 < tl.words.count ? tl.words[i + 1].start : .infinity
        let d = max(0.03, min(length, (next - start) * 0.9))
        return ease((t - start) / d)
    }
    /// Harter Start, weiches Bremsen
    static func ease(_ x: Double) -> Double {
        if x <= 0 { return 0 }; if x >= 1 { return 1 }
        return 1 - pow(1 - x, 3.2)
    }
    static func smooth(_ x: Double) -> Double { let v = min(1, max(0, x)); return v * v * (3 - 2 * v) }
    static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    /// Fester "Zufall" (-1…1) aus Wort und Nummer
    static func noise(_ w: Word, _ i: Int, _ salt: UInt64) -> Double {
        var h: UInt64 = 14695981039346656037 &+ salt &* 0x9E3779B97F4A7C15
        for b in w.text.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        h = (h ^ UInt64(i)) &* 1099511628211
        h ^= h >> 31; h = h &* 0xBF58476D1CE4E5B9; h ^= h >> 29
        return Double(h % 20001) / 10000 - 1
    }

    // MARK: Ship

    struct Pose { var x, y, size, rot, shear, alpha: Double; var color: RGB }

    static func ship(_ i: Int, _ t: Double, _ c: LayoutContext) -> [Sprite] {
        let tl = c.timeline, p = progress(i, t, tl, 0.18)
        let camera = Double(i) - 1 + p
        var out: [Sprite] = []
        for k in max(0, i - 2)...min(tl.words.count - 1, i + 1) {
            let w = tl.words[k]
            // Nächstes Wort nach langer Pause noch nicht verraten
            if k == i + 1, w.start - tl.words[i].end > longGap { continue }
            let m = c.measure(w.text, .main)
            let slot = Double(k) - camera
            let lo = floor(slot), f = slot - lo
            let a = shipPose(Int(lo), w, k, m, c), b = shipPose(Int(lo) + 1, w, k, m, c)
            let size = exp(lerp(log(a.size), log(b.size), f))
            let color = a.color.mix(b.color, f), alpha = lerp(a.alpha, b.alpha, f)
            let x = lerp(a.x, b.x, f), y = lerp(a.y, b.y, f), rot = lerp(a.rot, b.rot, f), shear = lerp(a.shear, b.shear, f)
            // Etikett beim betonten Schlusswort einer Zeile
            if w.isLastInLine, noise(w, k, 7) > -0.3 {
                let la = alpha * (1 - smooth(max(0, -slot) * 1.6))
                out.append(Sprite(content: .label, x: x, y: y, w: (m.advance + 0.22) * size, h: (m.cap + 0.44) * size,
                                  rotation: rot - 0.022, color: c.palette.highlight, alpha: la))
                let onLabel = (c.palette.highlight.light > 0.6 ? c.palette.highlight.mix(RGB(0x14101C), 0.88) : c.palette.text).mix(c.palette.secondary, smooth(max(0, -slot)))
                out.append(text(w.text, m, x, y, size, rot, shear, onLabel, alpha))
            } else {
                out.append(text(w.text, m, x, y, size, rot, shear, color, alpha))
            }
        }
        return out
    }

    static func shipPose(_ slot: Int, _ w: Word, _ k: Int, _ m: TextSize, _ c: LayoutContext) -> Pose {
        let s = c.size, small = 0.053 * s
        let fit = { (want: Double) in min(want, c.aspect * 0.86 / max(m.advance, 0.1)) }
        let jx = noise(w, k, 1) * 0.045 * s
        switch slot {
        case 0: return Pose(x: 0, y: 0, size: fit(0.157 * s), rot: noise(w, k, 2) * 0.012, shear: 0, alpha: 1, color: c.palette.highlight)
        case -1: return Pose(x: jx, y: -0.185 * s, size: fit(small), rot: 0, shear: 0, alpha: 0.85, color: c.palette.secondary)
        case 1: return Pose(x: jx, y: 0.185 * s, size: fit(small), rot: 0, shear: 0.2, alpha: 1, color: c.palette.secondary)
        default:
            let d = slot < 0 ? -1.0 : 1.0
            return Pose(x: jx, y: d * 0.235 * s, size: fit(small * 0.85), rot: 0, shear: slot > 0 ? 0.2 : 0, alpha: 0, color: c.palette.secondary)
        }
    }

    static func text(_ s: String, _ m: TextSize, _ x: Double, _ y: Double, _ size: Double, _ rot: Double, _ shear: Double, _ color: RGB, _ alpha: Double) -> Sprite {
        Sprite(content: .text(s, .main), x: x, y: y, w: m.imageW * size, h: m.imageH * size, rotation: rot, shear: shear, color: color, alpha: alpha)
    }

    // MARK: Visual

    static let iconSize = 0.62, iconGap = 0.2

    /// Ruhelage: Wörter der Zeile gestapelt (höchstens vier), aktuelles unten und grösser.
    static func visualRest(_ i: Int, _ c: LayoutContext) -> [Int: Pose] {
        let words = c.timeline.words
        var ks = [i]
        while let f = ks.first, f > 0, ks.count < 4, words[f - 1].line == words[i].line { ks.insert(f - 1, at: 0) }
        let older = 0.66
        let units = Double(ks.count - 1) * older + 1
        let base = min(0.225 * c.size, 0.60 * c.size / (units * 1.22))
        let total = units * 1.22 * base
        var y = -total / 2, out: [Int: Pose] = [:]
        for k in ks {
            let active = k == i, want = base * (active ? 1 : older)
            let extra = c.icons && Pictograms.icon(words, k) != nil ? iconSize + iconGap : 0
            let size = min(want, c.aspect * 0.84 / (c.measure(words[k].text, .main).advance + extra))
            let h = 1.22 * want
            out[k] = Pose(x: 0, y: y + h / 2, size: size, rot: noise(words[k], k, 3) * 0.045, shear: 0, alpha: 1,
                          color: active ? c.palette.highlight : c.palette.secondary)
            y += h
        }
        return out
    }

    static func visual(_ i: Int, _ t: Double, _ c: LayoutContext) -> [Sprite] {
        let p = progress(i, t, c.timeline, 0.19)
        let now = visualRest(i, c)
        let before = i > 0 && p < 1 ? visualRest(i - 1, c) : [:]
        let words = c.timeline.words
        let sameLine = i > 0 && words[i - 1].line == words[i].line
        var out: [Sprite] = []
        for k in Set(now.keys).union(before.keys).sorted() {
            var pose: Pose
            switch (before[k], now[k]) {
            case let (a?, b?):
                pose = b
                pose.x = lerp(a.x, b.x, p); pose.y = lerp(a.y, b.y, p); pose.rot = lerp(a.rot, b.rot, p)
                pose.size = exp(lerp(log(a.size), log(b.size), p)); pose.color = a.color.mix(b.color, p)
            case let (a?, nil):       // verschwindet: oben hinaus, bei neuer Zeile alles zusammen
                pose = a; pose.alpha = pow(1 - p, 1.5)
                pose.y -= (sameLine ? 0.07 : 0.03) * p * c.size
            case let (nil, b?):
                pose = b; pose.alpha = min(1, p * 1.15)
                pose.y += 0.035 * (1 - p) * c.size
            default: continue
            }
            out += word(words[k], k, pose, c)
        }
        return out
    }

    /// Wort mit Piktogramm links oder rechts; beide drehen sich gemeinsam.
    static func word(_ w: Word, _ k: Int, _ p: Pose, _ c: LayoutContext) -> [Sprite] {
        let m = c.measure(w.text, .main)
        guard c.icons, let icon = Pictograms.icon(c.timeline.words, k) else {
            return [text(w.text, m, p.x, p.y, p.size, p.rot, p.shear, p.color, p.alpha)]
        }
        let left = noise(w, k, 5) < 0
        let total = m.advance + iconGap + iconSize
        let sign = left ? 1.0 : -1.0
        let tx = sign * (total - m.advance) / 2 * p.size, ix = -sign * (total - iconSize) / 2 * p.size
        let co = cos(p.rot), si = sin(p.rot)
        return [
            text(w.text, m, p.x + tx * co, p.y + tx * si, p.size, p.rot, p.shear, p.color, p.alpha),
            Sprite(content: .icon(icon), x: p.x + ix * co, y: p.y + ix * si, w: iconSize * p.size, h: iconSize * p.size,
                   rotation: p.rot, color: p.color, alpha: p.alpha),
        ]
    }
}
