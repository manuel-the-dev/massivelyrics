import AVFoundation
import AppKit
import LyricsCore

/// Nimmt Szene und Text als Video ohne Ton auf (1920×1080, 30 Bilder/s).
final class Recorder {
    private let state: AppState, renderer: Renderer, scenes: SceneRenderer
    private var timer: Timer?, writer: AVAssetWriter?, input: AVAssetWriterInput?, adaptor: AVAssetWriterInputPixelBufferAdaptor?, cache: CVMetalTextureCache?
    private var began = 0.0, length = 0.0, url: URL?
    init(state: AppState, renderer: Renderer, scenes: SceneRenderer) { self.state = state; self.renderer = renderer; self.scenes = scenes }

    func start(_ seconds: Double, to folder: URL? = nil) {
        guard timer == nil else { return finish() }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let u = (folder ?? FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask)[0]).appendingPathComponent("MassiveLyrics \(f.string(from: Date())).mp4")
        guard let w = try? AVAssetWriter(outputURL: u, fileType: .mp4) else { state.recording = nil; return }
        let i = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 1920, AVVideoHeightKey: 1080, AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 16_000_000]])
        i.expectsMediaDataInRealTime = true
        let a = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: i, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: 1920, kCVPixelBufferHeightKey as String: 1080, kCVPixelBufferMetalCompatibilityKey as String: true])
        w.add(i); guard w.startWriting() else { return }
        w.startSession(atSourceTime: .zero); CVMetalTextureCacheCreate(nil, nil, renderer.device, nil, &cache)
        writer = w; input = i; adaptor = a; url = u; length = seconds; began = CACurrentMediaTime(); state.recording = seconds
        let t = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in self?.frame() }
        RunLoop.main.add(t, forMode: .common); timer = t
    }
    private func frame() {
        let now = CACurrentMediaTime(), at = now - began
        if at >= length { return finish() }
        if let r = state.recording, abs(r - (length - at)) > 0.9 { state.recording = length - at }
        guard let input, input.isReadyForMoreMediaData, let pool = adaptor?.pixelBufferPool, let cache else { return }
        var b: CVPixelBuffer?, t: CVMetalTexture?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &b); guard let b else { return }
        CVMetalTextureCacheCreateTextureFromImage(nil, cache, b, nil, .bgra8Unorm, 1920, 1080, 0, &t)
        guard let t, let tex = CVMetalTextureGetTexture(t), let cb = renderer.queue.makeCommandBuffer() else { return }
        Self.compose(state, renderer, scenes, now, tex, cb)
        cb.commit(); cb.waitUntilCompleted()
        adaptor?.append(b, withPresentationTime: CMTime(seconds: at, preferredTimescale: 600))
    }
    /// Szene und Text in ein Bild
    static func compose(_ state: AppState, _ r: Renderer, _ sc: SceneRenderer, _ now: Double, _ tex: MTLTexture, _ cb: MTLCommandBuffer, look: (String, GlowMode)? = nil) {
        let scene = look?.0 ?? state.scene, mode = look?.1 ?? state.glow
        var moments: [[Sprite]] = [[]]
        r.glyphs.setFont(state.font); r.glyphs.emoji = state.emoji
        if let (tl, t) = state.scene(at: now) {
            moments = Shutter.moments(state.liveTemplate, at: t, LayoutContext(timeline: tl, palette: state.colors, aspect: Double(tex.width) / Double(tex.height), size: state.size, icons: state.icons, measure: r.glyphs.measure))
        }
        guard let s = SceneInfo.named(scene), sc.prepare(s.id, wait: true) else { return r.draw(moments, backdrop: scene == AppState.black ? SIMD4(0, 0, 0, 1) : SIMD4(0.05, 0.05, 0.07, 1), glow: state.glowValues(now, mode), wall: mode.aura ? state.auraImage(nil, r.device) : nil, to: tex, in: cb) }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: tex.width, height: tex.height, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; d.storageMode = .private
        guard let back = r.device.makeTexture(descriptor: d) else { return }
        sc.draw(s, state.motion.update(now, state), to: back, in: cb)
        r.draw(moments, backdrop: SIMD4(0, 0, 0, moments == [[]] ? 0 : state.backdrop.alpha), glow: state.glowValues(now, mode), wall: mode.aura ? back : nil, under: back, to: tex, in: cb)
    }
    private func finish() {
        timer?.invalidate(); timer = nil; input?.markAsFinished()
        let u = url, s = state; writer?.finishWriting { DispatchQueue.main.async { s.recording = nil; s.lastVideo = u } }
        writer = nil; input = nil; adaptor = nil
    }
}
