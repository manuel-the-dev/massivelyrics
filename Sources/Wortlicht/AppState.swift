import AppKit
import Combine
import Metal
import LyricsCore

enum BackdropMode: String, CaseIterable { case none = "Hintergrundbild pur", dim = "Leicht abgedunkelt", dark = "Stark abgedunkelt", black = "Schwarz"
    var alpha: Float { switch self { case .none: 0; case .dim: 0.4; case .dark: 0.72; case .black: 1 } }
    /// Schwarz ist jetzt ein eigener Hintergrund (AppState.black) und bleibt hier nur für alte Kombinationen lesbar.
    static let choices: [BackdropMode] = [.none, .dim, .dark]
}

final class AppState: ObservableObject {
    static let fonts: [(String, String)] = [
        ("Avenir Next", "AvenirNext-Heavy"), ("Futura", "Futura-Bold"), ("Helvetica Neue", "HelveticaNeue-Bold"), ("Didot", "Didot-Bold"),
        ("American Typewriter", "AmericanTypewriter-Bold"), ("Phosphate", "Phosphate-Solid"), ("Snell Roundhand", "SnellRoundhand-Black"), ("Marker Felt", "MarkerFelt-Wide"),
    ]
    private let d = UserDefaults.standard
    @Published var visible: Bool { didSet { d.set(visible, forKey: "visible") } }
    @Published var template: Template { didSet { d.set(template.rawValue, forKey: "template") } }
    @Published var palette: String { didSet { d.set(palette, forKey: "palette") } }
    @Published var font: String { didSet { d.set(font, forKey: "font") } }
    @Published var size: Double { didSet { d.set(size, forKey: "size") } }
    @Published var icons: Bool { didSet { d.set(icons, forKey: "icons") } }
    @Published var backdrop: BackdropMode { didSet { d.set(backdrop.rawValue, forKey: "backdrop") } }
    @Published var above: Bool { didSet { d.set(above, forKey: "above") } }
    @Published var emoji: Bool { didSet { d.set(emoji, forKey: "emoji") } }
    @Published var colorSource: ColorSource { didSet { d.set(colorSource.rawValue, forKey: "colorSource"); recolor() } }
    @Published var glow: GlowMode { didSet { d.set(glow.rawValue, forKey: "glow"); wall = nil } }
    @Published var scene: String { didSet { d.set(scene, forKey: "scene"); loadRanges(); if oldValue != scene { wall = nil; recolor() }; sound() } }
    /// «Schwarz» steht an der Stelle einer Szene, zeichnet aber nichts und braucht keinen Strom.
    static let black = "schwarz"
    private var beforeBlack = ""
    var isBlack: Bool {
        get { scene == Self.black }
        set { guard newValue != isBlack else { return }; if newValue { beforeBlack = scene; scene = Self.black } else { scene = beforeBlack } }
    }
    var hasScene: Bool { !scene.isEmpty && !isBlack }
    var sceneTitle: String { isBlack ? "Schwarz" : SceneInfo.named(scene)?.title ?? "Aus" }
    @Published var tint: Double { didSet { d.set(tint, forKey: "tint") } }
    @Published var fps: Int { didSet { d.set(fps, forKey: "fps") } }
    @Published var quality: Double { didSet { d.set(quality, forKey: "quality") } }
    @Published var saver: Bool { didSet { d.set(saver, forKey: "saver") } }
    @Published var rotation: Int { didSet { d.set(rotation, forKey: "rotation"); turned = CACurrentMediaTime() } }     // Minuten, 0 = aus
    @Published var ranges = Ranges() { didSet { analyzer.ranges = ranges; if ranges != oldValue, hasScene { d.set(try? JSONEncoder().encode(ranges), forKey: "ranges." + scene) } } }
    @Published var favorites: Set<String> { didSet { d.set(Array(favorites), forKey: "favorites") } }           // Vorlagen
    @Published var sceneFavorites: Set<String> { didSet { d.set(Array(sceneFavorites), forKey: "sceneFavorites") } }
    @Published var shuffle: Bool { didSet { d.set(shuffle, forKey: "shuffle") } }
    @Published var screenTemplates: [String: String] { didSet { d.set(screenTemplates, forKey: "screenTemplates") } }   // Bildschirm -> Vorlage, "-" = kein Text
    @Published var sceneOff: Set<String> { didSet { d.set(Array(sceneOff), forKey: "sceneOff") } }
    @Published var glass: GlassStyle { didSet { d.set(glass.rawValue, forKey: "glass") } }
    @Published var menuKey: Bool { didSet { d.set(menuKey, forKey: "menuKey") } }     // ⌘L öffnet das Menü
    @Published var menuOpen = false { didSet { sound() } }
    @Published var combos: [Combo] { didSet { d.set(try? JSONEncoder().encode(combos), forKey: "combos") } }
    @Published private(set) var autoPalette: Palette?
    @Published private(set) var cover: NSImage? { didSet { scenes?.setCover(cover?.cgImage(forProposedRect: nil, context: nil, hints: nil)); if colorSource == .wallpaper, SceneInfo.named(scene)?.picture == "cover" { recolor() } } }
    @Published private(set) var playing = false
    @Published private(set) var saving = false
    @Published private(set) var own = false
    @Published var recording: Double?
    @Published var lastVideo: URL?
    let analyzer = Analyzer(), motion = SceneMotion()
    var scenes: SceneRenderer?
    private var turned = 0.0, ruled: UUID?, beforeRule: Look?, wall: [String: MTLTexture]?, coverPalette: Palette?
    @Published var demo = false
    @Published var listen: Bool { didSet { d.set(listen, forKey: "listen"); follow() } }
    @Published private(set) var output = OutputDelay.current()
    @Published private(set) var deaf = false
    @Published private(set) var progress = ""
    @Published private(set) var offset = 0.0
    @Published private(set) var track: Track?
    @Published private(set) var source = ""
    @Published private(set) var status = "Kein Song"
    @Published private(set) var denied: String?
    @Published private(set) var timeline: Timeline?

    private(set) var clock = SongClock()
    private var demoStart = 0.0
    private let watcher = PlayerWatcher()
    private var search: Task<Void, Never>?
    private let listener = SongListener()
    private var base: Timeline?, learned = Learned(), loose = false

    init() {
        d.register(defaults: ["visible": true, "size": 1.0, "icons": true, "listen": true, "fps": 60, "quality": 0.5, "saver": true])
        visible = d.bool(forKey: "visible")
        template = Template(rawValue: d.string(forKey: "template") ?? "") ?? .visual
        palette = d.string(forKey: "palette") ?? "Violett"; ownColor = d.string(forKey: "ownColor") ?? "#FF3BD4"
        font = d.string(forKey: "font") ?? "AvenirNext-Heavy"
        size = d.double(forKey: "size")
        icons = d.bool(forKey: "icons")
        listen = d.bool(forKey: "listen")
        backdrop = BackdropMode(rawValue: d.string(forKey: "backdrop") ?? "") ?? .dim
        above = d.bool(forKey: "above")
        emoji = d.bool(forKey: "emoji"); colorSource = ColorSource(rawValue: d.string(forKey: "colorSource") ?? "") ?? .fixed; glow = GlowMode(rawValue: d.string(forKey: "glow") ?? "") ?? .off
        scene = d.string(forKey: "scene") ?? ""; tint = d.double(forKey: "tint"); fps = d.integer(forKey: "fps"); quality = d.double(forKey: "quality"); saver = d.bool(forKey: "saver"); rotation = d.integer(forKey: "rotation")
        favorites = Set(d.stringArray(forKey: "favorites") ?? []); sceneFavorites = Set(d.stringArray(forKey: "sceneFavorites") ?? []); shuffle = d.bool(forKey: "shuffle")
        screenTemplates = d.dictionary(forKey: "screenTemplates") as? [String: String] ?? [:]; sceneOff = Set(d.stringArray(forKey: "sceneOff") ?? [])
        glass = GlassStyle(rawValue: d.string(forKey: "glass") ?? "") ?? .regular
        menuKey = d.object(forKey: "menuKey") as? Bool ?? true
        combos = d.data(forKey: "combos").flatMap { try? JSONDecoder().decode([Combo].self, from: $0) } ?? []
    }

    // MARK: Aussehen

    /// Frei gewählte Textfarbe; steht als "#RRGGBB" dort, wo sonst der Name der Palette steht
    @Published var ownColor: String { didSet { d.set(ownColor, forKey: "ownColor") } }
    var usesCustom: Bool { colorSource == .fixed && palette.hasPrefix("#") }
    func pick(_ c: RGB) { let h = c.hex; guard palette != h || colorSource != .fixed else { return }; ownColor = h; palette = h; if colorSource != .fixed { colorSource = .fixed } }
    var colors: Palette { colorSource == .fixed ? .named(palette) : autoPalette ?? .named(palette) }
    /// Mit "Jeder Song anders" wählt der Song selbst eine Vorlage, immer dieselbe.
    var liveTemplate: Template {
        guard shuffle, let track else { return template }
        let l = favorites.isEmpty ? Template.allCases : Template.allCases.filter { favorites.contains($0.rawValue) }
        return l[Int(track.key.utf8.reduce(UInt64(5381)) { $0 &* 33 &+ UInt64($1) } % UInt64(l.count))]
    }
    func template(on screen: NSScreen?) -> Template? {
        guard let n = screen?.localizedName, let v = screenTemplates[n] else { return liveTemplate }
        return v == "-" ? nil : Template(rawValue: v) ?? liveTemplate
    }
    var look: Look {
        get { Look(template: template.rawValue, palette: palette, colors: colorSource, font: font, size: size, icons: icons, emoji: emoji, glow: glow, backdrop: backdrop.rawValue, scene: scene, tint: tint) }
        set {
            template = Template(rawValue: newValue.template) ?? template; palette = newValue.palette; font = newValue.font; size = newValue.size; icons = newValue.icons; emoji = newValue.emoji
            backdrop = BackdropMode(rawValue: newValue.backdrop) ?? backdrop; tint = newValue.tint; glow = newValue.glow
            if scene != newValue.scene { scene = newValue.scene }; colorSource = newValue.colors
        }
    }
    func use(_ c: Combo) { beforeRule = nil; ruled = nil; look = c.look }
    /// Passende Kombination einschalten; endet die Regel, kommt das alte Aussehen zurück.
    private func rules() {
        let h = Calendar.current.component(.hour, from: Date())
        let best = combos.map { ($0, $0.rank(track, hour: h)) }.filter { $0.1 > 0 }.max { $0.1 < $1.1 }?.0
        guard best?.id != ruled else { return }
        if let best { if beforeRule == nil { beforeRule = look }; ruled = best.id; look = best.look }
        else { ruled = nil; if let b = beforeRule { beforeRule = nil; look = b } }
    }
    private func loadRanges() { ranges = d.data(forKey: "ranges." + scene).flatMap { try? JSONDecoder().decode(Ranges.self, from: $0) } ?? SceneInfo.named(scene)?.ranges ?? Ranges() }
    func resetRanges() { d.removeObject(forKey: "ranges." + scene); loadRanges() }

    /// Der Tonanschluss ist nur offen, wenn ihn etwas braucht.
    private func sound() {
        if hasScene || menuOpen { if !SystemTap.shared.add("klang", { [analyzer] l, r, t in analyzer.feed(zip(l, r).map { ($0 + $1) / 2 }, t) }), hasScene { deaf = true } } else { SystemTap.shared.remove("klang") }
    }
    private func recolor() {
        switch colorSource {
        case .fixed: autoPalette = nil
        case .cover: autoPalette = coverPalette
        case .wallpaper:
            if let s = SceneInfo.named(scene), let scenes { let t = tint; DispatchQueue.global(qos: .utility).async { let i = scenes.still(s, 160, 90); DispatchQueue.main.async { if self.colorSource == .wallpaper, let i, t < 0.5 { self.autoPalette = ImageColors.palette(i, name: "Szene") } } } }
            else if isBlack { autoPalette = nil }
            else if let i = ImageColors.wallpaper(nil) { autoPalette = ImageColors.palette(i, name: "Hintergrund") }
        }
    }
    func glowValues(_ now: Double, _ m: GlowMode? = nil) -> Renderer.Glow? {
        let glow = m ?? self.glow
        guard glow != .off else { return nil }
        let p = coverPalette ?? colors, f = { (c: RGB) in SIMD4(Float(c.r), Float(c.g), Float(c.b), 1) }
        return Renderer.Glow(bg: .zero, a: f(p.highlight), b: f(p.secondary), c: f(p.highlight.mix(p.text, 0.45)), time: Float(now.truncatingRemainder(dividingBy: 3600)), mode: glow.number)
    }
    /// Bild hinter der Aura: laufende Szene oder das unbewegte Hintergrundbild
    func auraImage(_ screen: NSScreen?, _ device: MTLDevice) -> MTLTexture? {
        let n = screen?.localizedName ?? ""
        if let t = wall?[n] { return t }
        guard scene.isEmpty || sceneOff.contains(n), let i = ImageColors.wallpaper(screen) else { return nil }
        let t = Self.texture(i, device); wall = (wall ?? [:]).merging([n: t].compactMapValues { $0 }) { $1 }; return t
    }
    func keepScene(_ t: MTLTexture, _ screen: NSScreen?, _ cb: MTLCommandBuffer) {
        let n = screen?.localizedName ?? ""
        if wall?[n]?.width != t.width || wall?[n]?.height != t.height {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: t.width, height: t.height, mipmapped: false); d.storageMode = .private
            wall = (wall ?? [:]).merging([n: t.device.makeTexture(descriptor: d)].compactMapValues { $0 }) { $1 }
        }
        if let to = wall?[n], let b = cb.makeBlitCommandEncoder() { b.copy(from: t, to: to); b.endEncoding() }
    }
    private static func texture(_ i: CGImage, _ device: MTLDevice) -> MTLTexture? {
        guard let g = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        g.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: i.width, height: i.height, mipmapped: false)
        guard let t = device.makeTexture(descriptor: d), let p = g.data else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, i.width, i.height), mipmapLevel: 0, withBytes: p, bytesPerRow: g.bytesPerRow); return t
    }

    func control(_ c: PlayerWatcher.Command) { watcher.send(c) }
    func importLyrics(_ u: URL) -> Bool { guard let track, LyricsService.setOwn(u, track) else { return false }; load(track); return true }
    func removeOwnLyrics() { guard let track else { return }; LyricsService.removeOwn(track); load(track) }

    private func slow() {
        let s = saver && (Stats.onBattery || ProcessInfo.processInfo.isLowPowerModeEnabled); if s != saving { saving = s }
        rules()
        if rotation > 0, hasScene, playing, CACurrentMediaTime() - turned > Double(rotation) * 60 { nextScene() }
    }
    func nextScene() {
        let l = SceneInfo.all.map(\.id).filter { sceneFavorites.count < 2 || sceneFavorites.contains($0) }
        turned = CACurrentMediaTime()
        scene = l[((l.firstIndex(of: scene) ?? -1) + 1) % l.count]
    }

    func start() {
        Task { @MainActor [weak self] in ModelLoader.shared.onReady = { self?.follow() } }
        watcher.onResult = { [weak self] in self?.receive($0) }
        watcher.start(); loadRanges(); sound(); recolor()
        listener.onUpdate = { [weak self] t, l in
            guard let self, let track = self.track, self.base != nil, t.words.count == self.base?.words.count else { return }
            self.learned = l; self.timeline = t; LyricsService.save(l, track); if !self.loose { self.remember(l, track) }; self.describe()
        }
        // Passt der Text schlecht, werden andere Quellen am Gehörten gemessen
        listener.onDoubt = { [weak self] in
            guard let self, let t = self.track, !self.own, !self.demo else { return }
            Task { @MainActor [weak self] in let o = await LyricsService.others(t); if let self, self.track == t, !o.isEmpty { self.listener.compare(o) } }
        }
        listener.onSwitch = { [weak self] t, l in
            guard let self, let track = self.track else { return }
            self.base = t; self.learned = l; LyricsService.replace(t, track); LyricsService.save(l, track); self.describe()
        }
        listener.onSilence = { [weak self] in self?.deaf = $0 }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self else { return }
            let o = OutputDelay.current(); if o != self.output { let new = o.name != self.output.name; self.output = o; if new { SystemTap.shared.restart() } }
            self.slow()
        }
    }

    func toggleDemo() { demo.toggle(); demoStart = CACurrentMediaTime() }

    /// Was gerade gezeichnet werden soll
    /// Jedes Wort bewegt sich erst ins Bild. Der kleine Vorsprung gleicht das aus, damit es genau auf dem Ton lesbar ist.
    static let lead = 0.055
    func scene(at now: Double) -> (Timeline, Double)? {
        if demo { return (.demo, (now - demoStart).truncatingRemainder(dividingBy: Timeline.demoLength)) }
        guard let timeline else { return nil }
        // Der Ton kommt später aus dem Lautsprecher, also wartet auch der Text.
        return (timeline, clock.position(at: now) - output.delay + offset + Self.lead)
    }
    var moving: Bool { demo || clock.playing }

    func shift(_ by: Double) {
        guard let track else { return }
        offset = by == 0 ? 0 : ((offset + by) * 100).rounded() / 100
        d.set(offset, forKey: "offset." + track.key)
    }

    func reload() {
        guard let track else { return }
        LyricsService.forget(track); load(track)
    }

    private func receive(_ r: PlayerResult) {
        switch r {
        case .none:
            if denied != nil { denied = nil }
            guard track != nil || status != "Kein Song" else { return }
            cover = nil; coverPalette = nil; playing = false; if colorSource == .cover { recolor() }
            listener.end(); base = nil; search?.cancel(); track = nil; timeline = nil; source = ""; status = "Kein Song"
            clock = SongClock()
        case .denied(let app):
            if denied != app { denied = app; status = "Zugriff auf \(app) fehlt" }
        case .state(let s):
            if denied != nil { denied = nil }
            let new = s.track != track
            clock.report(position: s.position, playing: s.playing, at: s.time, reset: new)
            listener.update(clock: clock)
            if source != s.source { source = s.source }
            if playing != s.playing { playing = s.playing }
            if new {
                track = s.track
                offset = d.double(forKey: "offset." + s.track.key)
                load(s.track); rules()
                fetchCover(s.track, tries: 4)
            }
        }
    }

    /// Direkt nach dem Songwechsel fehlt das Cover manchmal noch, darum mehrere Versuche.
    private func fetchCover(_ t: Track, tries: Int) {
        watcher.artwork { [weak self] i in
            guard let self, self.track == t else { return }
            guard let i else {
                if tries > 1 { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { if self.track == t { self.fetchCover(t, tries: tries - 1) } } }
                else { self.cover = nil; self.coverPalette = nil; if self.colorSource == .cover { self.recolor() } }
                return
            }
            self.cover = i; self.coverPalette = i.cgImage(forProposedRect: nil, context: nil, hints: nil).flatMap { ImageColors.palette($0, name: "Cover") }
            if self.colorSource == .cover { self.recolor() }
        }
    }

    private func load(_ t: Track) {
        listener.end(); base = nil; own = LyricsService.hasOwn(t); progress = ""; search?.cancel(); timeline = nil; status = "Songtext wird gesucht …"
        search = Task { @MainActor [weak self] in
            let r = await LyricsService.find(t)
            guard let self, !Task.isCancelled, self.track == t else { return }
            switch r {
            case .found(let tl): self.loose = false; self.base = tl; self.learned = LyricsService.learned(t); self.timeline = SongListener.improved(tl, self.learned, prior: self.prior); self.follow(); if self.demo { self.demo = false }; self.describe()
            case .missing: self.status = "Kein Songtext gefunden"
            case .untimed(let tl):
                self.loose = true; self.base = tl; self.learned = LyricsService.learned(t)
                if !self.learned.anchors.isEmpty { self.timeline = SongListener.improved(tl, self.learned, loose: true); if self.demo { self.demo = false } }
                self.follow(); self.describe()
            case .instrumental: self.status = "Als Instrumental eingetragen"
            case .offline: self.status = "Textsuche nicht erreichbar"
            }
        }
    }

    /// Zuhören starten oder beenden
    private func follow() {
        guard listen, SongListener.available, let base, let track else { listener.end(); return }
        listener.update(clock: clock)
        listener.begin(base, duration: track.duration, learned: learned, prior: loose ? 0 : prior, loose: loose)
    }

    private func describe() {
        guard let base else { return }
        let part = learned.share(base)
        if loose && learned.anchors.isEmpty { status = "Text ohne Zeiten, wird beim ersten ganzen Hören gelernt"; progress = ""; return }
        status = part >= 0.85 ? "Wortzeiten selbst gelernt" : learned.lines.isEmpty ? (base.exact ? "Wortzeiten aus dem Internet, werden beim Hören geprüft" : "Wörter geschätzt, lernt beim Hören") : "Lernt mit: \(Int(part * 100)) %"
        progress = "\(learned.anchors.count) von \(base.words.count) Wörtern gehört"
    }

    /// Übliche Verschiebung zwischen Quelle und Gesang, aus den zuletzt gehörten Songs
    private var prior: Double {
        let v = (d.dictionary(forKey: "versatz." + source) as? [String: Double]) ?? [:]
        return v.count >= 2 ? min(0.8, max(-0.4, Aligner.median(Array(v.values)))) : 0
    }
    private func remember(_ l: Learned, _ t: Track) {
        guard let base else { return }
        let lines = Aligner.trend(l.anchors, base).lines
        guard lines.count >= 5 else { return }
        var v = (d.dictionary(forKey: "versatz." + source) as? [String: Double]) ?? [:]
        v[t.key] = Aligner.median(lines.map(\.shift))
        while v.count > 25, let k = v.keys.first(where: { $0 != t.key }) { v[k] = nil }
        d.set(v, forKey: "versatz." + source)
    }
}
