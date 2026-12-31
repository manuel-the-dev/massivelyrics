import AppKit
import LyricsCore

/// Holt aus einem Bild drei gut lesbare Farben: Highlight, Secondary und Text.
enum ImageColors {
    static func palette(_ image: CGImage, name: String) -> Palette? {
        let n = 48
        guard let g = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        g.interpolationQuality = .medium
        g.draw(image, in: CGRect(x: 0, y: 0, width: n, height: n))
        guard let d = g.data?.bindMemory(to: UInt8.self, capacity: n * n * 4) else { return nil }
        // 24 Farbtöne, gewichtet nach Sättigung und Helligkeit
        var weight = [Double](repeating: 0, count: 24), sat = weight, x = weight, y = weight, total = 0.0
        for i in 0..<n * n {
            let c = hsb(Double(d[i * 4]) / 255, Double(d[i * 4 + 1]) / 255, Double(d[i * 4 + 2]) / 255), w = c.s * c.s * c.b, k = min(23, Int(c.h * 24))
            weight[k] += w; sat[k] += c.s * w; x[k] += cos(c.h * 2 * .pi) * w; y[k] += sin(c.h * 2 * .pi) * w; total += w
        }
        guard total > Double(n * n) * 0.004 else {       // Schwarzweiss-Cover
            return Palette(name: name, text: RGB(0xF4F4F6), highlight: RGB(0xD8DAE0), secondary: RGB(0x9A9CA6))
        }
        let best = weight.indices.max { weight[$0] < weight[$1] }!
        func hue(_ k: Int) -> Double { let a = atan2(y[k], x[k]) / (2 * .pi); return a < 0 ? a + 1 : a }
        let h1 = hue(best), s1 = min(0.9, max(0.5, sat[best] / weight[best]))
        // Zweite Farbe: anderer Ton, wenn das Bild einen hat, sonst heller Nachbar
        let far = weight.indices.filter { let q = abs($0 - best); return min(q, 24 - q) >= 3 && weight[$0] > weight[best] * 0.12 }.max { weight[$0] < weight[$1] }
        let h2 = far.map(hue) ?? (h1 + 0.03).truncatingRemainder(dividingBy: 1)
        return Palette(name: name, text: readable(h1, 0.13, 0.93), highlight: readable(h1, s1, 0.52), secondary: readable(h2, s1 * 0.6, 0.74))
    }
    static func hsb(_ r: Double, _ g: Double, _ b: Double) -> (h: Double, s: Double, b: Double) {
        let hi = max(r, g, b), lo = min(r, g, b), d = hi - lo
        guard d > 0.0001 else { return (0, 0, hi) }
        let h = hi == r ? (g - b) / d : hi == g ? 2 + (b - r) / d : 4 + (r - g) / d
        return ((h < 0 ? h + 6 : h) / 6, d / hi, hi)
    }
    /// Farbe mit fester wahrgenommener Helligkeit, damit sie auf Dunkel immer lesbar ist
    static func readable(_ h: Double, _ s: Double, _ light: Double) -> RGB {
        func rgb(_ v: Double, _ s: Double) -> RGB {
            let k = h * 6, i = Int(k) % 6, f = k - Double(Int(k)), p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s)
            var c = RGB(0); (c.r, c.g, c.b) = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i]; return c
        }
        func lum(_ c: RGB) -> Double { 0.3 * c.r + 0.59 * c.g + 0.11 * c.b }
        var c = rgb(1, s), s = s
        while lum(c) < light, s > 0.02 { s -= 0.02; c = rgb(1, s) }
        if lum(c) > light { c = rgb(max(0.55, light / lum(c)), s) }
        return c
    }
    static func wallpaper(_ screen: NSScreen?) -> CGImage? {
        guard let s = screen ?? NSScreen.main, let u = NSWorkspace.shared.desktopImageURL(for: s), let src = CGImageSourceCreateWithURL(u as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 1920] as CFDictionary)
    }
}
