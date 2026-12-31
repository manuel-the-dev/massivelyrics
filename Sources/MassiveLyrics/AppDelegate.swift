import AppKit
import Combine
import Metal
import SwiftUI
import LyricsCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let state = AppState()
    private var overlay: OverlayController?, glass: GlassMenu?, list = NSMenu(), recorder: Recorder?, renderer: Renderer?
    private var item: NSStatusItem!
    private var settings: NSWindow?
    private var levels: AnyCancellable?, keys: AnyCancellable?

    static func openAutomation() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
    }

    static func openCapture() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture")!)
    }

    /// Nur eine MassiveLyrics gleichzeitig: Zwei legen ihre Szenen übereinander, dann wirkt das Menü der verdeckten nicht. Die neu geöffnete ersetzt die alte.
    private func replaceOthers() {
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").filter { $0.processIdentifier != getpid() }
        guard !others.isEmpty else { return }
        others.forEach { $0.terminate() }
        let end = Date().addingTimeInterval(2)
        while Date() < end, others.contains(where: { !$0.isTerminated }) { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        others.filter { !$0.isTerminated }.forEach { $0.forceTerminate() }
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        let test = CommandLine.arguments.contains("--check") || CommandLine.arguments.contains("--menuetest") || CommandLine.arguments.contains("--szenentest")
        if !test { replaceOthers() }
        if CommandLine.arguments.contains("--nur-ersetzen") { return }
        guard let r = Renderer() else {
            let a = NSAlert(); a.messageText = "Die Grafikkarte konnte nicht gestartet werden."; a.runModal(); NSApp.terminate(nil); return
        }
        let sc = SceneRenderer(device: r.device, queue: r.queue)
        renderer = r; state.scenes = sc
        overlay = OverlayController(state: state, renderer: r, scenes: sc); recorder = Recorder(state: state, renderer: r, scenes: sc)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "quote.bubble.fill", accessibilityDescription: "MassiveLyrics")
        list.delegate = self
        item.button?.target = self; item.button?.action = #selector(clicked); item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        glass = GlassMenu(state: state) { [weak self] in self?.showSettings() }
        state.start()
        HotKey.register(.front) { [state] in state.above.toggle() }
        keys = state.$menuKey.removeDuplicates().sink { [weak self] on in
            if on { HotKey.register(.menu) { self?.toggleMenu() } } else { HotKey.remove(.menu) }
        }
        if CommandLine.arguments.contains("--demo") { state.toggleDemo() }
        if let i = CommandLine.arguments.firstIndex(of: "--menuetest"), i + 1 < CommandLine.arguments.count { menuTest(CommandLine.arguments[i + 1]); return }
        if let i = CommandLine.arguments.firstIndex(of: "--szenentest"), i + 1 < CommandLine.arguments.count { sceneTest(CommandLine.arguments[i + 1]); return }
        showSettings()
        if CommandLine.arguments.contains("--menu") { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [self] in item.button.map { glass?.open(below: $0) } } }
        if let i = CommandLine.arguments.firstIndex(of: "--check"), i + 1 < CommandLine.arguments.count { check(CommandLine.arguments[i + 1]) }
    }

    /// Prüfmodus: klickt sich ausserhalb des Bildschirms durch das Menü und fotografiert jede Seite.
    private func menuTest(_ folder: String) {
        glass?.test = true; toggleMenu()
        let own = state.ownColor, look = state.look, shuffle = state.shuffle, visible = state.visible
        let steps: [(String, Double, Double)] = [("1-anfang", 0, 0), ("1b-farbe", 300, 655), ("2-vorlagen", 330, 414), ("3-kategorie", 200, 422), ("4-zurueck", 40, 262), ("5-anfang", 40, 262), ("6-szenen", 330, 262), ("7-szenen-kategorie", 200, 312)]
        for (i, s) in steps.enumerated() {
            let t = 6 + Double(i) * 2.2
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [self] in if s.1 > 0 { glass?.click(s.1, s.2) }; print(s.0, state.palette) }
            // 2 s warten: länger als der Takt der CPU-Anzeige, die Seite muss offen bleiben
            DispatchQueue.main.asyncAfter(deadline: .now() + t + 2) { [self] in if let n = glass?.number, let img = GlassMenu.windowImage(n) { Snapshot.save(img, folder + "/\(s.0).png") } }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6 + Double(steps.count) * 2.2 + 0.5) { [state] in state.look = look; state.ownColor = own; state.shuffle = shuffle; state.visible = visible; NSApp.terminate(nil) }
    }

    /// Prüfmodus ohne Fenster: schaltet am Schreibtisch Szenen um und fotografiert die eigene Szenenebene.
    private func sceneTest(_ folder: String) {
        let before = state.scene, ids = ["stadt", AppState.black, "papier", ""]
        // Taste prüfen: ⌘L zweimal so auslösen, wie macOS sie meldet. Das Menü bleibt dabei ausserhalb des Bildschirms.
        glass?.test = true
        print("angemeldet:", HotKey.active); HotKey.fire(.menu); print("Menü nach ⌘L offen:", glass?.isOpen == true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.6) { [self] in
            if let n = glass?.number, let img = GlassMenu.windowImage(n) { Snapshot.save(img, folder + "/menue.png") }
            HotKey.fire(.menu); print("nach zweitem ⌘L offen:", glass?.isOpen == true); fflush(stdout)
        }
        for (i, id) in ids.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1 + Double(i) * 2) { [state] in state.scene = id }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8 + Double(i) * 2) { [self] in
                let n = SceneView.drawn; print(id.isEmpty ? "aus" : id, "Bilder:", n, "Fenster:", overlay?.sceneNumbers ?? []); fflush(stdout)
                if let w = overlay?.sceneNumbers.first, let img = GlassMenu.windowImage(w) { Snapshot.save(img, folder + "/live-\(id).png") }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2 + Double(ids.count) * 2) { [state] in state.scene = before; NSApp.terminate(nil) }
    }

    /// Prüfmodus: speichert nach 8 s das Einstellungsfenster als Bild und den Zustand als Text (ohne Songtitel).
    private func check(_ folder: String) {
        if CommandLine.arguments.contains("--umschalten") {
            for (t, v) in [(2.0, true), (5.0, false)] { DispatchQueue.main.asyncAfter(deadline: .now() + t) { [state] in state.above = v } }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [self] in
            let dir = URL(fileURLWithPath: folder)
            if glass?.isOpen == true { glass?.photo(dir.appendingPathComponent("menue.png")); return }
            if let v = settings?.contentView, let r = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
                v.cacheDisplay(in: v.bounds, to: r)
                try? r.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("fenster.png"))
            }
            for p in SettingsView.Page.allCases {
                let v = NSHostingView(rootView: SettingsView(state: state, page: p, record: { _ in })); v.frame = NSRect(x: 0, y: 0, width: 860, height: 900)
                let w = NSWindow(contentRect: v.frame, styleMask: .borderless, backing: .buffered, defer: false); w.isReleasedWhenClosed = false; w.contentView = v; v.layoutSubtreeIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.5))
                if let r = v.bitmapImageRepForCachingDisplay(in: v.bounds) { v.cacheDisplay(in: v.bounds, to: r); try? r.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("seite-\(p).png")) }
            }
            if let renderer, let sc = state.scenes {
                let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 1280, height: 720, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared
                if let t = renderer.device.makeTexture(descriptor: d), let cb = renderer.queue.makeCommandBuffer() { Recorder.compose(state, renderer, sc, CACurrentMediaTime(), t, cb); cb.commit(); cb.waitUntilCompleted(); Snapshot.save(Snapshot.cgImage(t), dir.appendingPathComponent("bild.png").path) }
            }
            if CommandLine.arguments.contains("--aufnahme") { recorder?.start(3, to: dir) }
            let snd = state.analyzer.state(at: CACurrentMediaTime() - 0.1)
            let a = state.clock.position(at: CACurrentMediaTime())
            let text = "Status: \(state.status)\nQuelle: \(state.source)\nZugriff fehlt: \(state.denied ?? "nein")\nSong erkannt: \(state.track != nil)\nspielt: \(state.clock.playing)\nPosition: \(Int(a))\nWörter: \(state.timeline?.words.count ?? 0)\nLautsprecher: \(state.output.name) \(Int(state.output.delay * 1000)) ms\nTon fehlt: \(state.deaf)\nGelernt: \(state.progress)\nGezeichnete Bilder: \(LyricsView.drawn)\nSzene: \(state.scene) \(SceneView.drawn) Bilder, Fehler: \(state.scenes?.failure ?? "keiner")\nKlang: \(snd.0.level) Bass \(snd.0.bass), Schläge \(snd.1.count)\nCover: \(state.cover != nil), Farben: \(state.colors)\n"
            try? text.write(to: dir.appendingPathComponent("zustand.txt"), atomically: true, encoding: .utf8)
        }
    }
    // Falls das Symbol hinter der Kerbe verschwindet: App nochmals öffnen zeigt das Fenster.
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { showSettings(); return false }

    private func toggleMenu() { if let b = item?.button { glass?.toggle(below: b) } }
    @objc private func clicked() {
        guard let b = item.button else { return }
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            glass?.close(); item.menu = list; b.performClick(nil); item.menu = nil
        } else { glass?.toggle(below: b) }
    }

    @objc private func showSettings() {
        if settings == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(state: state, record: { [weak self] in self?.recorder?.start($0) })))
            w.title = "MassiveLyrics"; w.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]; w.setContentSize(NSSize(width: 860, height: 680)); w.isReleasedWhenClosed = false
            w.center(); settings = w
            // Im Vordergrund-Modus muss das Fenster über dem Text bleiben
            levels = state.$above.sink { w.level = $0 ? NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1) : .normal }
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        let info = { (s: String) in let i = NSMenuItem(title: s, action: nil, keyEquivalent: ""); i.isEnabled = false; m.addItem(i) }
        if let t = state.track { info("\(t.title) – \(t.artist)") }
        info(state.status)
        if state.denied != nil { add(m, "Zugriff erlauben …") { Self.openAutomation() } }
        m.addItem(.separator())
        add(m, "Songtext anzeigen", on: state.visible) { [state] in state.visible.toggle() }
        add(m, "Über allen Fenstern (⌃⌥⌘L)", on: state.above) { [state] in state.above.toggle() }
        add(m, "Übungstext zeigen", on: state.demo) { [state] in state.toggleDemo() }
        sub(m, "Vorlage") { s in
            self.add(s, "Jeder Song anders", on: self.state.shuffle) { self.state.shuffle.toggle() }; s.addItem(.separator())
            for g in Template.groups { self.sub(s, g.0) { q in for t in g.1 { self.add(q, t.rawValue, on: self.state.liveTemplate == t) { self.state.shuffle = false; self.state.template = t } } } }
        }
        sub(m, "Szene") { s in
            self.add(s, "Keine", on: self.state.scene.isEmpty) { self.state.scene = "" }; self.add(s, "Schwarz", on: self.state.isBlack) { self.state.isBlack = true }; self.add(s, "Nächste Szene") { self.state.nextScene() }; s.addItem(.separator())
            for g in SceneInfo.groups { self.sub(s, g) { q in for i in SceneInfo.all where i.group == g { self.add(q, i.title, on: self.state.scene == i.id) { self.state.scene = i.id } } } }
        }
        if !state.combos.isEmpty { sub(m, "Kombinationen") { s in for c in self.state.combos { self.add(s, c.name) { self.state.use(c) } } } }
        sub(m, "Farben") { s in
            for c in ColorSource.allCases where c != .fixed { self.add(s, c.rawValue, on: self.state.colorSource == c) { self.state.colorSource = c } }; s.addItem(.separator())
            for p in Palette.all { self.add(s, p.name, on: self.state.colorSource == .fixed && self.state.palette == p.name) { self.state.colorSource = .fixed; self.state.palette = p.name } }
        }
        sub(m, "Leuchten") { s in for g in GlowMode.allCases { self.add(s, g.rawValue, on: self.state.glow == g) { self.state.glow = g } } }
        sub(m, "Abdunkeln") { s in for b in BackdropMode.choices { self.add(s, b.rawValue, on: self.state.backdrop == b) { self.state.backdrop = b } } }
        if state.track != nil {
            m.addItem(.separator())
            add(m, "Text 0,1 s früher") { [state] in state.shift(0.1) }
            add(m, "Text 0,1 s später") { [state] in state.shift(-0.1) }
            add(m, "Songtext neu suchen") { [state] in state.reload() }
        }
        m.addItem(.separator())
        add(m, "Einstellungen …") { [weak self] in self?.showSettings() }
        add(m, "Beenden") { NSApp.terminate(nil) }
    }

    private final class Action: NSObject { let f: () -> Void; init(_ f: @escaping () -> Void) { self.f = f }; @objc func run() { f() } }
    private func add(_ m: NSMenu, _ title: String, on: Bool = false, _ f: @escaping () -> Void) {
        let a = Action(f), i = NSMenuItem(title: title, action: #selector(Action.run), keyEquivalent: "")
        i.target = a; i.representedObject = a; i.state = on ? .on : .off; m.addItem(i)
    }
    private func sub(_ m: NSMenu, _ title: String, _ fill: (NSMenu) -> Void) {
        let i = NSMenuItem(title: title, action: nil, keyEquivalent: ""), s = NSMenu(); fill(s); i.submenu = s; m.addItem(i)
    }
}
