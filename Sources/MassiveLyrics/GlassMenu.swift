import AppKit
import QuartzCore
import SwiftUI
import LyricsCore

enum GlassStyle: String, CaseIterable { case clear = "Klar", regular = "Milchig", tinted = "Getönt" }

/// Menü aus schwebenden Glasteilen unter dem Symbol in der Menüleiste.
final class GlassMenu {
    private let state: AppState, actions: Actions
    private var panel: Panel?, monitors: [Any] = []
    struct Actions { var settings: () -> Void, close: () -> Void }
    static let width = 392.0
    var test = false      // Prüfmodus: ausserhalb des Bildschirms, ohne Tastatur
    /// Prüfmodus: Klick ins eigene Menü, Punkt von oben links
    func click(_ x: Double, _ y: Double) {
        guard let p = panel else { return }
        for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let e = NSEvent.mouseEvent(with: t, location: NSPoint(x: x, y: p.frame.height - y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: p.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) { p.sendEvent(e) }
        }
    }
    var number: Int? { panel?.windowNumber }
    var isOpen: Bool { panel != nil }
    init(state: AppState, settings: @escaping () -> Void) {
        self.state = state
        var close: () -> Void = {}
        actions = Actions(settings: { close(); settings() }, close: { close() })
        close = { [weak self] in self?.close() }
    }

    func toggle(below button: NSStatusBarButton) { isOpen ? close() : open(below: button) }
    func open(below button: NSStatusBarButton) {
        guard panel == nil, let bw = button.window, let screen = bw.screen ?? NSScreen.main else { return }
        let host = Host(rootView: GlassMenuView(state: state, actions: actions)), h = min(host.fittingSize.height, screen.visibleFrame.height - 8)
        let at = bw.convertToScreen(button.convert(button.bounds, to: nil)), x = min(max(at.midX - Self.width / 2, screen.frame.minX + 8), screen.frame.maxX - Self.width - 8)
        let p = Panel(contentRect: NSRect(x: x, y: screen.visibleFrame.maxY - h - 2, width: Self.width, height: h), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isReleasedWhenClosed = false; p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = .popUpMenu; p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]; p.contentView = host; p.cancelled = { [weak self] in self?.close() }
        panel = p; state.menuOpen = true; Previews.shared.start(state)
        if test { p.setFrameOrigin(NSPoint(x: -6000, y: 0)); p.orderFrontRegardless() } else { p.makeKeyAndOrderFront(nil) }; button.highlight(true)
        // Klick ausserhalb schliesst. Der eigene Knopf schaltet selbst um.
        if !test, let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in self?.close() }) { monitors.append(m) }
        closeButton = { button.highlight(false) }
    }
    static func windowImage(_ number: Int) -> CGImage? {
        guard let f = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
        typealias F = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        return unsafeBitCast(f, to: F.self)(.null, 8, UInt32(number), 0)?.takeRetainedValue()
    }
    /// Prüfbild: eigenes Menü über den eigenen Fenstern. Fremde Fenster sieht macOS ohne Erlaubnis nicht her.
    func photo(_ url: URL) {
        guard let p = panel, let main = NSScreen.screens.first, let f = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return }
        typealias F = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let r = CGRect(x: p.frame.minX - 60, y: main.frame.maxY - p.frame.maxY - 30, width: p.frame.width + 120, height: p.frame.height + 60)
        if let i = unsafeBitCast(f, to: F.self)(r, 1, 0, 0)?.takeRetainedValue() { Snapshot.save(i, url.path) }
    }
    private var closeButton: (() -> Void)?
    func close() {
        monitors.forEach(NSEvent.removeMonitor); monitors = []; closeButton?(); closeButton = nil; state.menuOpen = false
        guard let p = panel else { return }
        panel = nil
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.14; p.animator().alphaValue = 0 }, completionHandler: { p.orderOut(nil); p.contentView = nil })
    }
    private final class Panel: NSPanel {
        var cancelled: (() -> Void)?
        override var canBecomeKey: Bool { true }
        override func cancelOperation(_ s: Any?) { cancelled?() }
    }
    private final class Host: NSHostingView<GlassMenuView> { override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true } }
}

struct GlassMenuView: View {
    @ObservedObject var state: AppState
    let actions: GlassMenu.Actions
    @State private var shown = false
    enum Kind { case templates, scenes }
    /// Offene Übersicht: zuerst die Kategorien, dann eine davon
    struct Page: Equatable { var kind: Kind, group: String? = nil }
    @State private var page: Page?
    @State private var full = 0.0      // Höhe der Anfangsseite, die Übersicht bleibt gleich hoch

    private func glass(_ on: Color? = nil) -> Glass {
        let g: Glass = state.glass == .clear ? .clear : .regular
        if let on { return g.tint(on.opacity(0.75)) }
        return state.glass == .tinted ? g.tint(Color(state.colors.highlight).opacity(0.32)) : g
    }
    /// Die Teile fliessen nacheinander herein
    private func part<V: View>(_ n: Int, _ v: V) -> some View {
        v.scaleEffect(shown ? 1 : 0.86, anchor: .top).offset(y: shown ? 0 : -18 - Double(n) * 6).opacity(shown ? 1 : 0)
            .animation(.spring(duration: 0.42, bounce: 0.26).delay(Double(n) * 0.028), value: shown)
    }

    var body: some View {
        GlassEffectContainer(spacing: 6) {
            VStack(spacing: 10) {
                part(0, player)
                part(1, switches)
                if let page { browser(page) } else {
                    part(2, strip("Szenen", more: "Alle Szenen", { open(Page(kind: .scenes)) }) { sceneRow })
                    part(3, strip("Textvorlagen", more: "Alle Vorlagen", { open(Page(kind: .templates)) }) { templateRow })
                    part(4, colors)
                }
                part(5, footer)
            }.padding(12).onGeometryChange(for: Double.self) { $0.size.height } action: { if page == nil { full = $0 } }
                .frame(height: page == nil || full == 0 ? nil : full)
        }
        .frame(width: GlassMenu.width).tint(Color(state.colors.highlight))
        .onAppear { shown = true }
    }

    // MARK: Musik

    private var player: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                Group { if let i = state.cover { Image(nsImage: i).resizable().aspectRatio(contentMode: .fill) } else { ZStack { Color(state.colors.highlight); Image(systemName: "music.note").font(.system(size: 28)).foregroundStyle(.white) } } }
                    .frame(width: 76, height: 76).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)).shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                VStack(alignment: .leading, spacing: 3) {
                    Text(state.track?.title ?? "Keine Musik").font(.system(size: 16, weight: .bold)).lineLimit(1)
                    Text(state.track?.artist ?? "Starte einen Song in Spotify oder Music").font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                    if state.track != nil { SongProgress(state: state) }
                }
            }
            if state.track != nil {
                HStack {
                    Levels(state: state).frame(width: 40, height: 22)
                    Spacer()
                    key("backward.fill", "Zurück", 16) { state.control(.previous) }
                    key(state.playing ? "pause.fill" : "play.fill", state.playing ? "Pause" : "Abspielen", 26) { state.control(.toggle) }
                    key("forward.fill", "Weiter", 16) { state.control(.next) }
                    Spacer()
                    Menu {
                        Text(state.own ? "Eigene Textdatei" : state.status)
                        Divider()
                        Button("Text 0,1 s früher") { state.shift(0.1) }; Button("Text 0,1 s später") { state.shift(-0.1) }; Button("Songtext neu suchen") { state.reload() }
                    } label: { Image(systemName: "quote.bubble").font(.system(size: 16)) }.menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 40).help("Songtext").accessibilityLabel("Songtext")
                }
            }
        }.padding(16).glassEffect(glass(), in: .rect(cornerRadius: 30))
    }
    private func key(_ i: String, _ n: String, _ s: Double, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { Image(systemName: i).font(.system(size: s)).contentTransition(.symbolEffect(.replace)).frame(width: 44, height: 34).contentShape(Rectangle()) }.buttonStyle(.plain).help(n).accessibilityLabel(n)
    }

    // MARK: Schalter

    private var switches: some View {
        HStack(spacing: 8) {
            toggle("text.quote", "Text", state.visible) { state.visible.toggle() }
            toggle("sparkles.tv", "Szene", state.hasScene) { if state.hasScene { state.scene = "" } else { state.nextScene() } }
            toggle("rectangle.fill", "Schwarz", state.isBlack) { state.isBlack.toggle() }
            toggle("square.3.layers.3d.top.filled", "Davor", state.above) { state.above.toggle() }
            toggle("shuffle", "Zufall", state.shuffle) { state.shuffle.toggle() }
            toggle("face.smiling", "Emojis", state.emoji) { state.emoji.toggle(); if state.emoji { state.icons = true } }
        }
    }
    private func toggle(_ i: String, _ n: String, _ on: Bool, _ f: @escaping () -> Void) -> some View {
        Button { withAnimation(.spring(duration: 0.3)) { f() } } label: {
            VStack(spacing: 4) { Image(systemName: i).font(.system(size: 18, weight: .medium)).frame(height: 22); Text(n).font(.system(size: 10, weight: .medium)) }
                .frame(maxWidth: .infinity).frame(height: 58).foregroundStyle(on ? Color.white : Color.primary).contentShape(.rect(cornerRadius: 22))
        }.buttonStyle(.plain).glassEffect(glass(on ? Color(state.colors.highlight) : nil).interactive(), in: .rect(cornerRadius: 22)).accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Szenen und Vorlagen

    private func strip<V: View>(_ title: String, more: String, _ all: @escaping () -> Void, @ViewBuilder _ row: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack { Text(title).font(.system(size: 13, weight: .semibold)); Spacer()
                Button(action: all) { HStack(spacing: 4) { Text(more).font(.system(size: 12)); Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)) }.foregroundStyle(.tint).padding(.vertical, 4).contentShape(Rectangle()) }.buttonStyle(.plain)
            }.padding(.horizontal, 16)
            row()
        }.padding(.vertical, 13).glassEffect(glass(), in: .rect(cornerRadius: 28)).clipShape(.rect(cornerRadius: 28))
    }
    private func menuLabel(_ s: String) -> some View { Text(s).font(.system(size: 12)).lineLimit(1) }
    // MARK: Übersicht aller Vorlagen und Szenen

    private func open(_ p: Page?) { withAnimation(.spring(duration: 0.32, bounce: 0.12)) { page = p } }
    private struct Entry: Identifiable { let id: String, title: String, on: Bool, pick: () -> Void }
    private func groups(_ k: Kind) -> [(String, [Entry])] {
        switch k {
        case .templates: Template.groups.map { g in (g.0, g.1.map { t in Entry(id: "t." + t.rawValue, title: t.rawValue, on: state.liveTemplate == t) { choose(t) } }) }
        case .scenes: SceneInfo.groups.map { g in (g, SceneInfo.all.filter { $0.group == g }.map { s in Entry(id: "s." + s.id, title: s.title, on: state.scene == s.id) { state.scene = state.scene == s.id ? "" : s.id } }) }
        }
    }
    private func browser(_ p: Page) -> some View {
        let all = groups(p.kind), list = p.group.map { n in all.filter { $0.0 == n } }, name = p.kind == .templates ? "Alle Vorlagen" : "Alle Szenen"
        return VStack(alignment: .leading, spacing: 8) {
            Button { open(p.group == nil ? nil : Page(kind: p.kind)) } label: {
                HStack(spacing: 8) { Image(systemName: "chevron.left").font(.system(size: 12, weight: .semibold)).foregroundStyle(.tint); Text(p.group ?? name).font(.system(size: 14, weight: .semibold)); Spacer() }.padding(.vertical, 5).contentShape(Rectangle())
            }.buttonStyle(.plain).padding(.horizontal, 16).accessibilityLabel("Zurück, \(p.group ?? name)")
            ScrollView {
                if let list {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(108), spacing: 9), count: 3), alignment: .center, spacing: 12) {
                        ForEach(list.first?.1 ?? []) { e in thumb(e.id, e.title, e.on, e.pick) }
                    }.padding(.horizontal, 12).padding(.vertical, 3)
                } else {
                    VStack(spacing: 2) { ForEach(all, id: \.0) { g in category(g.0, g.1) { open(Page(kind: p.kind, group: g.0)) } } }.padding(.horizontal, 8)
                }
            }.id(p.group ?? "").scrollIndicators(.automatic)
        }.padding(.top, 11).padding(.bottom, 8).frame(maxWidth: .infinity, maxHeight: .infinity).glassEffect(glass(), in: .rect(cornerRadius: 28)).clipShape(.rect(cornerRadius: 28))
            .transition(.opacity)
    }
    private func category(_ n: String, _ l: [Entry], _ f: @escaping () -> Void) -> some View {
        let active = l.first(where: \.on)
        return Button(action: f) {
            HStack(spacing: 12) {
                Preview(key: (active ?? l.first)?.id ?? "").frame(width: 72, height: 41).clipShape(.rect(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 2) { Text(n).font(.system(size: 13, weight: .medium)); if let active { Text(active.title).font(.system(size: 11)).foregroundStyle(.tint) } }
                Spacer(); Text("\(l.count)").font(.system(size: 12)).monospacedDigit().foregroundStyle(.secondary); Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
            }
        }.buttonStyle(Row())
    }
    private struct Row: ButtonStyle {
        @State private var over = false
        func makeBody(configuration c: Configuration) -> some View {
            c.label.padding(.horizontal, 8).padding(.vertical, 6).background(.primary.opacity(c.isPressed ? 0.18 : over ? 0.10 : 0), in: .rect(cornerRadius: 14)).contentShape(Rectangle()).onHover { over = $0 }
        }
    }
    private func choose(_ t: Template) { state.shuffle = false; state.template = t; state.visible = true }
    private var sceneRow: some View {
        // Favoriten zuerst
        row(SceneInfo.all.filter { state.sceneFavorites.contains($0.id) } + SceneInfo.all.filter { !state.sceneFavorites.contains($0.id) }, current: state.scene) { s in thumb("s." + s.id, s.title, state.scene == s.id) { state.scene = state.scene == s.id ? "" : s.id } }
    }
    private var templateRow: some View {
        row((Template.allCases.filter { state.favorites.contains($0.rawValue) } + Template.allCases.filter { !state.favorites.contains($0.rawValue) }).map { Item(id: $0.rawValue, t: $0) }, current: state.liveTemplate.rawValue) { i in thumb("t." + i.id, i.id, state.liveTemplate == i.t) { choose(i.t) } }
    }
    private struct Item: Identifiable { let id: String; let t: Template }
    private func row<T: Identifiable, V: View>(_ l: [T], current: T.ID, @ViewBuilder _ v: @escaping (T) -> V) -> some View {
        ScrollViewReader { r in ScrollView(.horizontal, showsIndicators: false) { LazyHStack(spacing: 9) { ForEach(l) { v($0) } }.padding(.horizontal, 16).padding(.vertical, 2) }.frame(height: 84).onAppear { r.scrollTo(current, anchor: .center) } }
    }
    private func thumb(_ k: String, _ n: String, _ on: Bool, _ f: @escaping () -> Void) -> some View {
        Button { withAnimation(.spring(duration: 0.3)) { f() } } label: {
            VStack(spacing: 5) {
                Preview(key: k)
                    .frame(width: 108, height: 61).clipShape(.rect(cornerRadius: 13)).overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(.white, lineWidth: on ? 2.5 : 0))
                Text(n).font(.system(size: 10, weight: on ? .bold : .regular)).lineLimit(1).frame(width: 108)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(n).accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Farben

    private var colors: some View {
        VStack(spacing: 11) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 13), spacing: 3) {
                dot([Color.pink, .orange, .yellow, .green, .blue, .purple, .pink], "Farben aus dem Cover", state.colorSource == .cover) { state.colorSource = state.colorSource == .cover ? .fixed : .cover }
                ForEach(Palette.all) { p in dot([Color(p.highlight), Color(p.secondary), Color(p.highlight)], p.name, state.colorSource == .fixed && state.palette == p.name) { state.colorSource = .fixed; state.palette = p.name } }
                dot([Color(Palette.named(state.ownColor).highlight)], "Eigene Farbe", state.usesCustom) { state.colorSource = .fixed; state.palette = state.ownColor }
            }
            Spectrum(state: state)
            HStack {
                pick("Leuchten", state.glow.rawValue) { ForEach(GlowMode.allCases, id: \.self) { g in Button(g.rawValue) { state.glow = g } } }
                Spacer()
                pick("Abdunkeln", state.backdrop.rawValue) { ForEach(BackdropMode.choices, id: \.self) { b in Button(b.rawValue) { state.backdrop = b } } }
            }
        }.padding(.horizontal, 16).padding(.vertical, 13).glassEffect(glass(), in: .rect(cornerRadius: 28))
    }
    private func dot(_ c: [Color], _ n: String, _ on: Bool, _ f: @escaping () -> Void) -> some View {
        Button { withAnimation { f() } } label: { Circle().fill(AngularGradient(colors: c, center: .center)).frame(width: 20, height: 20).overlay(Circle().strokeBorder(.white, lineWidth: on ? 2.5 : 0)).scaleEffect(on ? 1.18 : 1).frame(width: 25, height: 26).contentShape(Rectangle()) }.buttonStyle(.plain).help(n).accessibilityLabel(n).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func pick<M: View>(_ n: String, _ v: String, @ViewBuilder _ m: () -> M) -> some View {
        HStack(spacing: 4) { Text(n).font(.system(size: 11)).foregroundStyle(.secondary); Menu(content: m) { menuLabel(v) }.menuStyle(.borderlessButton).fixedSize() }
    }

    // MARK: Fuss

    private var footer: some View {
        HStack(spacing: 10) {
            Gauges(color: Color(state.colors.highlight))
                .padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: 44).glassEffect(glass(), in: .capsule)
            Menu {
                if state.combos.isEmpty { Text("Noch keine Kombination gespeichert") }
                ForEach(state.combos) { c in Button(c.name) { state.use(c) } }
                Divider(); Button("Jetziges Aussehen speichern") { state.combos.append(Combo(name: "Kombination \(state.combos.count + 1)", look: state.look)) }
            } label: { Image(systemName: "square.stack.fill").font(.system(size: 15)) }.menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 44, height: 44).glassEffect(glass().interactive(), in: .circle).help("Kombinationen").accessibilityLabel("Kombinationen")
            round("gearshape.fill", "Einstellungen", actions.settings)
            round("power", "Beenden") { NSApp.terminate(nil) }
        }
    }
    private func round(_ i: String, _ n: String, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { Image(systemName: i).font(.system(size: 15, weight: .medium)).frame(width: 44, height: 44).contentShape(Circle()) }.buttonStyle(.plain).glassEffect(glass().interactive(), in: .circle).help(n).accessibilityLabel(n)
    }
}

/// Eigene Ansicht: Würde das ganze Menü alle 1,5 s neu gebaut, klappten offene Listen zu.
private struct Gauges: View {
    let color: Color
    @State private var stats = Stats.now()
    private let clock = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()
    var body: some View { HStack(spacing: 12) { gauge("CPU", stats.cpu); gauge("GPU", stats.gpu); gauge("RAM", stats.memory); gauge("SSD", stats.disk) }.onReceive(clock) { _ in stats = Stats.now() } }
    private func gauge(_ n: String, _ v: Double) -> some View {
        VStack(spacing: 4) {
            Text("\(n) \(Int(v * 100))").font(.system(size: 9, weight: .medium)).monospacedDigit().lineLimit(1).fixedSize()
            GeometryReader { g in Capsule().fill(.primary.opacity(0.15)).overlay(alignment: .leading) { Capsule().fill(v > 0.85 ? Color.orange : color).frame(width: g.size.width * v) } }.frame(height: 4)
        }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel("\(n) \(Int(v * 100)) Prozent")
    }
}

private struct Preview: View {
    let key: String
    @ObservedObject private var previews = Previews.shared
    var body: some View { ZStack { Color.black.opacity(0.5); if let i = previews.images[key] { Image(nsImage: i).resizable().aspectRatio(contentMode: .fill) } } }
}

private struct Levels: View {
    let state: AppState
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !state.playing)) { _ in
            Canvas { c, z in
                let s = state.analyzer.state(at: CACurrentMediaTime() - state.output.delay).0, w = z.width / 13
                for i in 0..<7 {
                    let h = z.height * min(1, max(0.14, Double(s.bands[[1, 5, 9, 13, 17, 21, 26][i]])))
                    c.fill(Path(roundedRect: CGRect(x: Double(i) * 2 * w, y: (z.height - h) / 2, width: w, height: h), cornerRadius: w / 2), with: .color(Color(state.colors.highlight)))
                }
            }
        }.accessibilityHidden(true)
    }
}

private struct SongProgress: View {
    let state: AppState
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            let d = max(1, state.track?.duration ?? 1), p = min(d, max(0, state.clock.position(at: CACurrentMediaTime())))
            VStack(spacing: 2) {
                GeometryReader { g in
                    Capsule().fill(.primary.opacity(0.18)).overlay(alignment: .leading) { Capsule().fill(.primary).frame(width: g.size.width * p / d) }
                        .frame(height: 5).frame(maxHeight: .infinity).contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0).onEnded { state.control(.seek(min(1, max(0, $0.location.x / g.size.width)) * d)) })
                }.frame(height: 12)
                HStack { Text(time(p)); Spacer(); Text("−" + time(d - p)) }.font(.system(size: 10)).monospacedDigit().foregroundStyle(.secondary)
            }
        }
    }
    private func time(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
}
