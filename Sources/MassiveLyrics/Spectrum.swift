import SwiftUI
import LyricsCore

/// Farbfeld für die Textfarbe: links nach rechts der Farbton, oben weiss, in der Mitte kräftig, unten dunkel.
struct Spectrum: View {
    @ObservedObject var state: AppState
    var height = 66.0
    @State private var held: CGPoint?       // beim Ziehen gilt der Finger, bei Weiss gibt es sonst keinen Farbton
    static let dark = 0.55

    static func color(_ x: Double, _ y: Double) -> RGB {
        let h = min(0.9999, max(0, x)) * 6, f = h - h.rounded(.down), y = min(1, max(0, y))
        var c = RGB(0); (c.r, c.g, c.b) = [(1, f, 0), (1 - f, 1, 0), (0, 1, f), (0, 1 - f, 1), (f, 0, 1), (1, 0, 1 - f)][Int(h)]
        return y < 0.5 ? RGB(0xFFFFFF).mix(c, y * 2) : c.mix(RGB(0), (y * 2 - 1) * dark)
    }
    static func place(_ c: RGB) -> CGPoint {
        let q = ImageColors.hsb(c.r, c.g, c.b)
        return CGPoint(x: q.h, y: q.b > 0.995 ? q.s / 2 : 0.5 + (1 - q.b) / dark / 2)
    }
    var body: some View {
        GeometryReader { g in
            let at = held ?? (state.usesCustom ? Self.place(state.colors.highlight) : nil)
            ZStack {
                LinearGradient(colors: (0...12).map { Color(Self.color(Double($0) / 12, 0.5)) }, startPoint: .leading, endPoint: .trailing)
                LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0), location: 0.5), .init(color: .black.opacity(0), location: 0.5), .init(color: .black.opacity(Self.dark), location: 1)], startPoint: .top, endPoint: .bottom)
                if let at {
                    Circle().fill(Color(state.colors.highlight)).frame(width: 20, height: 20).overlay(Circle().strokeBorder(.white, lineWidth: 2.5)).shadow(color: .black.opacity(0.5), radius: 2)
                        .position(x: min(g.size.width - 10, max(10, at.x * g.size.width)), y: min(g.size.height - 10, max(10, at.y * g.size.height)))
                }
            }
            .clipShape(.rect(cornerRadius: 14)).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                let p = CGPoint(x: min(1, max(0, v.location.x / g.size.width)), y: min(1, max(0, v.location.y / g.size.height)))
                held = p; state.pick(Self.color(p.x, p.y))
            })
        }
        .frame(height: height)
        .onChange(of: state.palette) { if let h = held, state.palette != Self.color(h.x, h.y).hex { held = nil } }
        .help("Textfarbe frei wählen").accessibilityElement().accessibilityLabel("Textfarbe frei wählen").accessibilityValue(state.usesCustom ? state.palette : "Keine eigene Farbe")
        .accessibilityAdjustableAction { d in let p = Self.place(state.colors.highlight), s = d == .increment ? 0.03 : -0.03; state.pick(Self.color((p.x + s + 1).truncatingRemainder(dividingBy: 1), p.y)) }
    }
}
