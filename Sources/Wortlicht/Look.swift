import Foundation
import LyricsCore

enum ColorSource: String, CaseIterable, Codable { case fixed = "Feste Palette", cover = "Aus dem Cover", wallpaper = "Aus dem Hintergrund" }
enum GlowMode: String, CaseIterable, Codable {
    case off = "Aus", haze = "Weicher Dunst", flow = "Klarer Fluss", edge = "Kantenlicht"
    case blur = "Aura: Unschärfe", fog = "Aura: Nebel", focus = "Aura: Fokus", heat = "Aura: Hitze", silk = "Aura: Seide"
    var number: Float { Float(Self.allCases.firstIndex(of: self)!) }
    var aura: Bool { number > 3.5 }
}

/// Alles, was das Aussehen bestimmt. So lässt es sich als Kombination speichern.
struct Look: Codable, Equatable {
    var template = Template.visual.rawValue, palette = "Violett", colors = ColorSource.fixed, font = "AvenirNext-Heavy", size = 1.0, icons = true, emoji = false
    var glow = GlowMode.off, backdrop = BackdropMode.dim.rawValue, scene = "", tint = 0.0
}

struct Combo: Codable, Identifiable, Equatable {
    enum Rule: Codable, Equatable { case none, song(String, String), artist(String), hours(Int, Int) }
    var id = UUID()
    var name: String
    var look: Look
    var rule = Rule.none
    /// Je genauer die Regel, desto wichtiger: Song vor Künstler vor Tageszeit
    func rank(_ t: Track?, hour: Int) -> Int {
        switch rule {
        case .none: return 0
        case .song(let k, _): return t?.key == k ? 3 : 0
        case .artist(let a): return t.map { $0.artist.lowercased().contains(a.lowercased()) } == true ? 2 : 0
        case .hours(let a, let b): return (a <= b ? hour >= a && hour < b : hour >= a || hour < b) ? 1 : 0
        }
    }
    var text: String {
        switch rule { case .none: "von Hand"; case .song(_, let n): "beim Song «\(n)»"; case .artist(let a): "bei \(a)"; case .hours(let a, let b): "von \(a) bis \(b) Uhr" }
    }
}
