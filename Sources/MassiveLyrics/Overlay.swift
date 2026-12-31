import AppKit
import Combine
import QuartzCore
import LyricsCore

final class LyricsView: NSView {
    private let state: AppState, renderer: Renderer
    private let metal = CAMetalLayer()
    private var link: CADisplayLink?
    static var drawn = 0      // nur für den Prüfmodus
    private var last: ([[Sprite]], Float, CGSize, String)?, lastGlow = 0.0

    init(state: AppState, renderer: Renderer) {
        self.state = state; self.renderer = renderer
        super.init(frame: .zero)
        metal.device = renderer.device; metal.pixelFormat = .bgra8Unorm; metal.isOpaque = false
        metal.maximumDrawableCount = 2      // kein Bild auf Vorrat: das Wort erscheint ein Bild früher
        metal.framebufferOnly = true; metal.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { nil }
    override func makeBackingLayer() -> CALayer { metal }

    override func viewDidMoveToWindow() {
        link?.invalidate(); link = nil
        guard window != nil else { return }
        let l = displayLink(target: self, selector: #selector(frame(_:)))
        l.add(to: .main, forMode: .common); link = l
    }
    func stop() { link?.invalidate(); link = nil }

    @objc private func frame(_ l: CADisplayLink) {
        let fps: Float = state.saving ? 60 : 120
        if l.preferredFrameRateRange.preferred != fps { l.preferredFrameRateRange = CAFrameRateRange(minimum: fps / 2, maximum: fps, preferred: fps) }
        guard let window, window.occlusionState.contains(.visible) else { return }
        let scale = window.backingScaleFactor, px = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        guard px.width > 1, px.height > 1 else { return }
        renderer.glyphs.setFont(state.font); renderer.glyphs.emoji = state.emoji
        let tpl = state.template(on: window.screen)
        var moments: [[Sprite]] = [[]], dim: Float = 0
        if let tpl, let (tl, t) = state.scene(at: l.targetTimestamp) {
            let c = LayoutContext(timeline: tl, palette: state.colors, aspect: px.width / px.height, size: state.size, icons: state.icons,
                                  measure: renderer.glyphs.measure)
            moments = state.moving ? Shutter.moments(tpl, at: t, c) : [Layout.sprites(tpl, at: t, c)]
            dim = state.above ? 0 : state.backdrop.alpha      // im Vordergrund nie etwas verdecken
        }
        // Steht das Bild still, wird nichts gezeichnet. Das spart Strom.
        let key = state.font + (state.emoji ? "e" : ""), glow = state.above || tpl == nil || (state.glow.aura && !state.moving) ? nil : state.glowValues(l.targetTimestamp)
        // Der Leuchtrand fliesst langsam, 30 Bilder pro Sekunde reichen dafür.
        if let last, last.0 == moments, last.1 == dim, last.2 == px, last.3 == key, (glow == nil) == (lastGlow == 0), glow == nil || l.targetTimestamp - lastGlow < 0.03 { return }
        lastGlow = glow == nil ? 0 : l.targetTimestamp
        if metal.drawableSize != px { metal.drawableSize = px; metal.contentsScale = scale }
        guard let d = metal.nextDrawable(), let cb = renderer.queue.makeCommandBuffer() else { return }
        renderer.draw(moments, backdrop: SIMD4(0, 0, 0, dim), glow: glow, wall: state.glow.aura && glow != nil ? state.auraImage(window.screen, renderer.device) : nil, to: d.texture, in: cb)
        cb.present(d); cb.commit(); Self.drawn += 1
        last = (moments, dim, px, key)
    }
}

/// Ein durchsichtiges Fenster pro Bildschirm, hinter allen Apps und unter den Schreibtisch-Symbolen.
final class OverlayController {
    private let state: AppState, renderer: Renderer, scenes: SceneRenderer
    private var windows: [NSWindow] = [], sceneWindows: [NSWindow] = []
    private var bag = Set<AnyCancellable>()

    init(state: AppState, renderer: Renderer, scenes: SceneRenderer) {
        self.state = state; self.renderer = renderer; self.scenes = scenes
        state.$scene.map { $0.isEmpty ? 0 : $0 == AppState.black ? 1 : 2 }.removeDuplicates().combineLatest(state.$sceneOff.removeDuplicates()).receive(on: RunLoop.main).sink { [weak self] _ in self?.rebuildScenes() }.store(in: &bag)
        state.$visible.combineLatest(state.$above).receive(on: RunLoop.main).sink { [weak self] _ in self?.rebuild() }.store(in: &bag)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main).sink { [weak self] _ in self?.rebuild(); self?.rebuildScenes() }.store(in: &bag)
    }

    var sceneNumbers: [Int] { sceneWindows.map(\.windowNumber) }
    private func rebuildScenes() {
        for w in sceneWindows { (w.contentView as? SceneView)?.stop(); w.orderOut(nil) }
        sceneWindows = state.scene.isEmpty ? [] : NSScreen.screens.filter { !state.sceneOff.contains($0.localizedName) }.map { s in
            let w = window(s, level: Int(CGWindowLevelForKey(.desktopWindow)) + 1); w.isOpaque = true; w.backgroundColor = .black
            if state.hasScene { w.contentView = SceneView(state: state, renderer: scenes) }; w.setFrame(s.frame, display: true); w.orderFrontRegardless(); return w
        }
    }
    private func window(_ s: NSScreen, level: Int) -> NSWindow {
        let w = NSWindow(contentRect: s.frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false; w.isOpaque = false; w.backgroundColor = .clear; w.hasShadow = false; w.ignoresMouseEvents = true
        w.level = NSWindow.Level(rawValue: level); w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        return w
    }

    private func rebuild() {
        for w in windows { (w.contentView as? LyricsView)?.stop(); w.orderOut(nil) }
        windows = []
        guard state.visible else { return }
        for s in NSScreen.screens {
            let w = window(s, level: state.above ? NSWindow.Level.floating.rawValue : Int(CGWindowLevelForKey(.desktopWindow)) + 2)
            w.contentView = LyricsView(state: state, renderer: renderer)
            w.setFrame(s.frame, display: true)
            w.orderFrontRegardless()
            windows.append(w)
        }
    }
}
