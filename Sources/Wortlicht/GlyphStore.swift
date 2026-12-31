import AppKit
import CoreText
import Metal
import LyricsCore

/// Zeichnet Wörter und Piktogramme einmal gross in Masken; die Grafikkarte skaliert und färbt sie.
final class GlyphStore {
    static let em: CGFloat = 384
    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private(set) var fontName = ""
    private var font: CTFont = CTFontCreateWithName("AvenirNext-Heavy" as CFString, 384, nil)
    private struct Key: Hashable { var s: String; var f: Face }
    private var sizes: [Key: TextSize] = [:]
    private var faces: [Face: CTFont] = [:]
    private var textures: [Sprite.Content: (tex: MTLTexture, used: Int)] = [:]
    private var tick = 0
    var emoji = false { didSet { if emoji != oldValue { textures = textures.filter { if case .icon = $0.key { return false }; return true } } } }

    init(device: MTLDevice, queue: MTLCommandQueue) { self.device = device; self.queue = queue }

    func setFont(_ name: String) {
        guard name != fontName else { return }
        fontName = name
        font = CTFontCreateWithName(name as CFString, Self.em, nil)
        sizes = [:]; textures = [:]; faces = [:]
    }

    private func font(_ f: Face) -> CTFont {
        if let x = faces[f] { return x }
        let base = font as NSFont, m = NSFontManager.shared, family = base.familyName ?? "Avenir Next", e = Self.em
        let named = { (n: String) in CTFontCreateWithName(n as CFString, e, nil) }
        let r: CTFont
        switch f {
        case .main, .outline: r = font
        case .light: r = m.font(withFamily: family, traits: [], weight: 5, size: e) ?? named("AvenirNext-Regular")
        case .italic: r = m.convert(base, toHaveTrait: .italicFontMask)
        case .black: r = m.font(withFamily: family, traits: [], weight: 12, size: e) ?? font
        case .condensed: r = named(family.hasPrefix("Futura") ? "Futura-CondensedExtraBold" : "AvenirNextCondensed-Heavy")
        case .serif: r = named("Didot-Bold")
        case .mono: r = named("Menlo-Bold")
        }
        faces[f] = r
        return r
    }

    private func line(_ s: String, _ f: Face) -> CTLine {
        CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font(f),
            NSAttributedString.Key(kCTStrokeWidthAttributeName as String): f == .outline ? 2.6 : 0,
            NSAttributedString.Key(kCTStrokeColorAttributeName as String): CGColor(gray: 1, alpha: 1),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 1),
        ]))
    }

    func measure(_ s: String, _ f: Face) -> TextSize {
        let key = Key(s: s, f: f)
        if let m = sizes[key] { return m }
        let l = line(s, f), e = Double(Self.em)
        let adv = CTLineGetTypographicBounds(l, nil, nil, nil)
        let b = CTLineGetBoundsWithOptions(l, .useGlyphPathBounds)
        let cap = Double(CTFontGetCapHeight(font(f)))
        let halfH = max(b.maxY - cap / 2, cap / 2 - b.minY, cap / 2) + 0.06 * e
        let over = max(0, -b.minX, b.maxX - adv)      // Schwünge, die über die Breite hinausragen
        let m = TextSize(advance: adv / e, imageW: (adv + 2 * over) / e + 0.12, imageH: 2 * halfH / e, cap: cap / e)
        if sizes.count > 5000 { sizes = [:] }
        sizes[key] = m
        return m
    }

    func texture(_ c: Sprite.Content) -> MTLTexture? {
        tick += 1
        if let t = textures[c] { textures[c]!.used = tick; return t.tex }
        guard let t = make(c) else { return nil }
        if textures.count > 260 {
            for (k, _) in textures.sorted(by: { $0.value.used < $1.value.used }).prefix(90) { textures[k] = nil }
        }
        textures[c] = (t, tick)
        return t
    }

    private func make(_ c: Sprite.Content) -> MTLTexture? {
        let e = Self.em
        switch c {
        case .label, .round, .soft, .ring, .paper, .page: return nil
        case .text(let s, let f):
            let m = measure(s, f)
            let k = min(1, 16000 / (m.imageW * e))
            return bitmap(Int(m.imageW * e * k), Int(m.imageH * e * k)) { g, w, h in
                g.scaleBy(x: k, y: k)
                g.textPosition = CGPoint(x: (w / k - m.advance * e) / 2, y: h / k / 2 - m.cap * e / 2)
                CTLineDraw(self.line(s, f), g)
            }
        case .icon(let name):
            if emoji, let e = Pictograms.emoji(for: name) { return color(e) }
            let n = 300
            return bitmap(n, n) { g, w, h in
                if name.hasPrefix("ml.") { Drawings.draw(name, g, w); return }
                let cfg = NSImage.SymbolConfiguration(pointSize: 200, weight: .bold)
                guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else { return }
                let f = min(w / img.size.width, h / img.size.height) * 0.96
                let r = CGRect(x: (w - img.size.width * f) / 2, y: (h - img.size.height * f) / 2, width: img.size.width * f, height: img.size.height * f)
                // Symbole brauchen einen Farbkontext; danach zählt nur die Deckkraft.
                guard let c = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: Int(w) * 4,
                                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
                let old = NSGraphicsContext.current
                NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
                img.draw(in: r)
                NSGraphicsContext.current = old
                guard let from = c.data?.assumingMemoryBound(to: UInt8.self), let to = g.data?.assumingMemoryBound(to: UInt8.self) else { return }
                for y in 0..<Int(h) { for x in 0..<Int(w) { to[y * g.bytesPerRow + x] = from[y * c.bytesPerRow + x * 4 + 3] } }
            }
        }
    }

    private func color(_ e: String) -> MTLTexture? {
        let n = 256
        guard let g = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let l = CTLineCreateWithAttributedString(NSAttributedString(string: e, attributes: [.font: NSFont(name: "Apple Color Emoji", size: 200)!]))
        let b = CTLineGetImageBounds(l, g)
        g.textPosition = CGPoint(x: 128 - b.midX, y: 128 - b.midY); CTLineDraw(l, g)
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: n, height: n, mipmapped: true)
        guard let t = device.makeTexture(descriptor: d), let data = g.data else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, n, n), mipmapLevel: 0, withBytes: data, bytesPerRow: g.bytesPerRow)
        if let cb = queue.makeCommandBuffer(), let x = cb.makeBlitCommandEncoder() { x.generateMipmaps(for: t); x.endEncoding(); cb.commit() }
        return t
    }

    private func bitmap(_ w: Int, _ h: Int, _ draw: (CGContext, CGFloat, CGFloat) -> Void) -> MTLTexture? {
        guard w > 0, h > 0, let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
                                             bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return nil }
        g.setFillColor(gray: 1, alpha: 1); g.setStrokeColor(gray: 1, alpha: 1)
        draw(g, CGFloat(w), CGFloat(h))
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: w, height: h, mipmapped: true)
        d.usage = .shaderRead
        guard let t = device.makeTexture(descriptor: d), let data = g.data else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: data, bytesPerRow: g.bytesPerRow)
        if t.mipmapLevelCount > 1, let cb = queue.makeCommandBuffer(), let b = cb.makeBlitCommandEncoder() {
            b.generateMipmaps(for: t); b.endEncoding(); cb.commit()
        }
        return t
    }
}

/// Eigene Zeichnungen, wo Apple kein passendes Symbol hat.
enum Drawings {
    static func draw(_ name: String, _ g: CGContext, _ s: CGFloat) {
        g.saveGState(); defer { g.restoreGState() }
        g.scaleBy(x: s / 100, y: s / 100)
        g.setLineCap(.round); g.setLineJoin(.round)
        switch name {
        case "ml.disco":
            let c = CGPoint(x: 50, y: 43), r: CGFloat = 38
            g.setLineWidth(5.5)
            g.strokeEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            g.fill(CGRect(x: 44, y: 80, width: 12, height: 9))
            g.move(to: CGPoint(x: 50, y: 88)); g.addLine(to: CGPoint(x: 50, y: 97)); g.strokePath()
            g.saveGState()
            g.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)); g.clip()
            g.setLineWidth(3.6)
            for q in [0.36, 0.76] as [CGFloat] { g.strokeEllipse(in: CGRect(x: c.x - r * q, y: c.y - r, width: 2 * r * q, height: 2 * r)) }
            for y in [-24, -8, 8, 24] as [CGFloat] {
                let hw = (r * r - y * y).squareRoot()
                g.move(to: CGPoint(x: c.x - hw, y: c.y + y))
                g.addQuadCurve(to: CGPoint(x: c.x + hw, y: c.y + y), control: CGPoint(x: c.x, y: c.y + y - 7)); g.strokePath()
            }
            g.restoreGState()
            let p = CGPoint(x: 65, y: 57)
            g.setBlendMode(.clear); sparkle(g, p, 19); g.setBlendMode(.normal); sparkle(g, p, 13)
        case "ml.dreieck": poly(g, [(50, 98), (98, 2), (2, 2)])
        case "ml.geist":
            g.move(to: CGPoint(x: 16, y: 8)); g.addLine(to: CGPoint(x: 16, y: 58))
            g.addArc(center: CGPoint(x: 50, y: 58), radius: 34, startAngle: .pi, endAngle: 0, clockwise: true); g.addLine(to: CGPoint(x: 84, y: 8))
            for x in [73, 61, 50, 39, 27] as [CGFloat] { g.addLine(to: CGPoint(x: x, y: Int(x) % 2 == 1 && x != 61 && x != 39 ? 20 : 9)) }
            g.closePath(); g.fillPath(); g.setBlendMode(.clear)
            for x in [37, 63] as [CGFloat] { g.fillEllipse(in: CGRect(x: x - 6, y: 52, width: 12, height: 17)) }
            g.setBlendMode(.normal)
        case "ml.flasche":
            for r in [CGRect(x: 32, y: 4, width: 36, height: 52), CGRect(x: 43, y: 50, width: 14, height: 38), CGRect(x: 40, y: 88, width: 20, height: 9)] { g.addPath(CGPath(roundedRect: r, cornerWidth: 5, cornerHeight: 4, transform: nil)) }
            g.fillPath(); poly(g, [(32, 50), (68, 50), (57, 70), (43, 70)])
            g.setBlendMode(.clear); g.fill(CGRect(x: 38, y: 18, width: 24, height: 20)); g.setBlendMode(.normal)
        case "ml.kerze":
            g.addPath(CGPath(roundedRect: CGRect(x: 36, y: 4, width: 28, height: 54), cornerWidth: 5, cornerHeight: 5, transform: nil)); g.fillPath(); g.fill(CGRect(x: 48, y: 56, width: 4, height: 9))
            g.move(to: CGPoint(x: 50, y: 98)); g.addCurve(to: CGPoint(x: 50, y: 62), control1: CGPoint(x: 72, y: 78), control2: CGPoint(x: 64, y: 62)); g.addCurve(to: CGPoint(x: 50, y: 98), control1: CGPoint(x: 36, y: 62), control2: CGPoint(x: 28, y: 78)); g.fillPath()
        case "ml.tanne":
            for (y, w) in [(14, 40), (34, 32), (54, 24)] as [(CGFloat, CGFloat)] { poly(g, [(50, y + 34), (50 + w, y), (50 - w, y)]) }
            g.fill(CGRect(x: 43, y: 2, width: 14, height: 13)); sparkle(g, CGPoint(x: 50, y: 88), 11)
        case "ml.zaun":
            for x in [6, 29, 52, 75] as [CGFloat] { poly(g, [(x, 6), (x, 72), (x + 9.5, 90), (x + 19, 72), (x + 19, 6)]) }
            g.fill(CGRect(x: 0, y: 24, width: 100, height: 9)); g.fill(CGRect(x: 0, y: 54, width: 100, height: 9))
        case "ml.butterfly":
            for side in [-1, 1] as [CGFloat] {
                let x = { (v: CGFloat) in 50 + side * v }
                let up = CGMutablePath()
                up.move(to: CGPoint(x: x(5), y: 52))
                up.addCurve(to: CGPoint(x: x(43), y: 88), control1: CGPoint(x: x(12), y: 78), control2: CGPoint(x: x(30), y: 96))
                up.addCurve(to: CGPoint(x: x(5), y: 48), control1: CGPoint(x: x(52), y: 62), control2: CGPoint(x: x(34), y: 46))
                up.closeSubpath()
                let low = CGMutablePath()
                low.move(to: CGPoint(x: x(5), y: 43))
                low.addCurve(to: CGPoint(x: x(33), y: 14), control1: CGPoint(x: x(36), y: 44), control2: CGPoint(x: x(42), y: 24))
                low.addCurve(to: CGPoint(x: x(5), y: 36), control1: CGPoint(x: x(22), y: 4), control2: CGPoint(x: x(9), y: 20))
                low.closeSubpath()
                g.addPath(up); g.addPath(low); g.fillPath()
                g.setBlendMode(.clear)
                g.fillEllipse(in: CGRect(x: x(29) - 6, y: 68, width: 12, height: 12))
                g.fillEllipse(in: CGRect(x: x(22) - 4, y: 24, width: 8, height: 8))
                g.setBlendMode(.normal)
                g.setLineWidth(3.5)
                g.move(to: CGPoint(x: 50, y: 66)); g.addQuadCurve(to: CGPoint(x: x(13), y: 92), control: CGPoint(x: x(2), y: 84)); g.strokePath()
            }
            g.addPath(CGPath(roundedRect: CGRect(x: 46.5, y: 22, width: 7, height: 48), cornerWidth: 3.5, cornerHeight: 3.5, transform: nil)); g.fillPath()
        default: break
        }
    }
    private static func poly(_ g: CGContext, _ p: [(CGFloat, CGFloat)]) { g.addLines(between: p.map { CGPoint(x: $0.0, y: $0.1) }); g.closePath(); g.fillPath() }
    private static func sparkle(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        g.move(to: CGPoint(x: c.x, y: c.y + r))
        for (dx, dy) in [(1, 0), (0, -1), (-1, 0), (0, 1)] as [(CGFloat, CGFloat)] {
            g.addQuadCurve(to: CGPoint(x: c.x + dx * r, y: c.y + dy * r), control: c)
        }
        g.fillPath()
    }
}
