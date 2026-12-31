import AppKit
import QuartzCore
import LyricsCore

/// Gemeinsamer Takt aller Szenen: Klang abfragen, Fahrweg weiterzählen.
final class SceneMotion {
    private var last = 0.0, travel = 0.0, level = Sound()
    private(set) var values = SceneRenderer.Values()
    func update(_ now: Double, _ state: AppState) -> SceneRenderer.Values {
        guard now > last + 0.004 else { return values }
        let dt = min(0.1, now - last); last = now
        // Der Ton kommt später aus dem Lautsprecher an, also wartet auch das Bild.
        let heard = now - state.output.delay, (s, hits) = state.analyzer.state(at: heard), k = Float(state.ranges.strength)
        travel += dt * (0.12 + 1.5 * Double(min(1, s.follow * k)))
        var v = SceneRenderer.Values()
        v.time = Float(now.truncatingRemainder(dividingBy: 7200)); v.travel = Float(travel.truncatingRemainder(dividingBy: 4000)); v.strength = k
        v.level = s.level; v.bass = s.bass; v.mid = s.mid; v.high = s.high; v.follow = s.follow; v.bands = s.bands
        v.hits = hits.map { SIMD4(Float(heard - $0.time), $0.a, $0.b, $0.power) }
        if state.tint > 0.01 {
            let p = state.colors, f = { (c: RGB, a: Double) in SIMD4(Float(c.r), Float(c.g), Float(c.b), Float(a)) }
            v.c1 = f(p.highlight, state.tint); v.c2 = f(p.text, 1); v.c3 = f(p.secondary, 1)
        }
        values = v; return v
    }
}

/// Zeichnet die Klangszene hinter allem. Rechnet verkleinert und vergrössert dann weich.
final class SceneView: NSView {
    private let state: AppState, renderer: SceneRenderer
    private let metal = CAMetalLayer()
    private var link: CADisplayLink?
    static var drawn = 0
    init(state: AppState, renderer: SceneRenderer) {
        self.state = state; self.renderer = renderer
        super.init(frame: .zero)
        metal.device = renderer.device; metal.pixelFormat = .bgra8Unorm; metal.isOpaque = true; metal.framebufferOnly = false
        metal.colorspace = CGColorSpace(name: CGColorSpace.sRGB); metal.contentsGravity = .resize; metal.backgroundColor = .black
        wantsLayer = true
    }
    required init?(coder: NSCoder) { nil }
    override func makeBackingLayer() -> CALayer { metal }
    override func viewDidMoveToWindow() {
        stop(); guard window != nil else { return }
        let l = displayLink(target: self, selector: #selector(frame(_:))); l.add(to: .main, forMode: .common); link = l
    }
    func stop() { link?.invalidate(); link = nil }

    @objc private func frame(_ l: CADisplayLink) {
        let fps = Float(state.saving ? 30 : state.fps)
        if l.preferredFrameRateRange.preferred != fps { l.preferredFrameRateRange = CAFrameRateRange(minimum: fps / 2, maximum: fps, preferred: fps) }
        // Verdeckt von Fenstern oder Bildschirm aus: nichts tun
        guard let window, window.occlusionState.contains(.visible), let s = SceneInfo.named(state.scene), renderer.prepare(s.id) else { return }
        let k = window.backingScaleFactor * (state.saving ? 0.35 : state.quality), px = CGSize(width: (bounds.width * k).rounded(), height: (bounds.height * k).rounded())
        guard px.width > 1, px.height > 1 else { return }
        if metal.drawableSize != px { metal.drawableSize = px }
        let v = state.motion.update(l.targetTimestamp, state)
        guard let d = metal.nextDrawable(), let cb = renderer.queue.makeCommandBuffer() else { return }
        renderer.draw(s, v, to: d.texture, in: cb)
        if state.glow.aura { state.keepScene(d.texture, window.screen, cb) }
        cb.present(d); cb.commit(); Self.drawn += 1
    }
}
