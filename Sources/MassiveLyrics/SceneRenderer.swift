import AppKit
import MetalKit

/// Zeichnet eine Klangszene in eine Textur. Jede Szene wird erst beim ersten Gebrauch übersetzt.
final class SceneRenderer {
    struct Values {
        var res = SIMD2<Float>.zero, time: Float = 0, level: Float = 0, bass: Float = 0, mid: Float = 0, high: Float = 0, follow: Float = 0, travel: Float = 0, strength: Float = 1, pad = SIMD2<Float>.zero
        var c1 = SIMD4<Float>.zero, c2 = SIMD4<Float>.zero, c3 = SIMD4<Float>.zero
        var hits = [SIMD4<Float>](), bands = [Float]()
        var bytes: [Float] {
            var f: [Float] = [res.x, res.y, time, level, bass, mid, high, follow, travel, strength, 0, 0]
            for c in [c1, c2, c3] + hits + [SIMD4<Float>](repeating: .zero, count: 8 - hits.count) { f += [c.x, c.y, c.z, c.w] }
            return f + bands
        }
    }
    let device: MTLDevice, queue: MTLCommandQueue
    private var pipes: [String: MTLRenderPipelineState] = [:], busy = Set<String>(), pictures: [String: MTLTexture] = [:]
    private let lock = NSLock()
    private var library: MTLLibrary?
    private let work = DispatchQueue(label: "szenen", qos: .userInitiated)
    private(set) var failure: String?

    init(device: MTLDevice, queue: MTLCommandQueue) { self.device = device; self.queue = queue }

    /// Übersetzt im Hintergrund, damit nichts ruckelt; wait nur für Prüfbilder.
    func prepare(_ id: String, wait: Bool = false) -> Bool {
        lock.lock(); let ready = pipes[id] != nil, running = busy.contains(id); if !ready && !running { busy.insert(id) }; lock.unlock()
        if ready { return true }
        if !running { if wait { build(id) } else { work.async { self.build(id) } } }
        lock.lock(); defer { lock.unlock() }
        return pipes[id] != nil
    }
    private func build(_ id: String) {
        do {
            lock.lock(); let known = library; lock.unlock()
            let lib = try known ?? device.makeLibrary(source: SceneCode.source, options: nil)
            lock.lock(); library = lib; lock.unlock()
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = lib.makeFunction(name: "scene_v"); d.fragmentFunction = lib.makeFunction(name: "f_" + id)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm
            let p = try device.makeRenderPipelineState(descriptor: d)
            lock.lock(); pipes[id] = p; lock.unlock()
        } catch { failure = "\(error)" }
        lock.lock(); busy.remove(id); lock.unlock()
    }

    func draw(_ scene: SceneInfo, _ v: Values, to target: MTLTexture, in cb: MTLCommandBuffer) {
        lock.lock(); let pipe = pipes[scene.id]; lock.unlock()
        guard let pipe else { return }
        let d = MTLRenderPassDescriptor(); d.colorAttachments[0].texture = target; d.colorAttachments[0].loadAction = .dontCare; d.colorAttachments[0].storeAction = .store
        guard let e = cb.makeRenderCommandEncoder(descriptor: d) else { return }
        e.setRenderPipelineState(pipe)
        var v = v; v.res = SIMD2(Float(target.width), Float(target.height))
        let b = v.bytes
        e.setFragmentBytes(b, length: b.count * 4, index: 0)
        e.setFragmentTexture(picture(scene.picture ?? "leer"), index: 0)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
    }

    /// Standbild für Vorschau und Farben
    func still(_ s: SceneInfo, _ w: Int, _ h: Int) -> CGImage? {
        guard prepare(s.id, wait: true) else { return nil }
        var v = Values(); v.time = 11.1; v.travel = 5.5; v.follow = 0.7; v.level = 0.7; v.bands = (0..<32).map { 0.3 + 0.5 * abs(sin(Float($0) * 1.3)) }
        v.hits = [SIMD4(0.12, 0.62, 0.4, 0.9), SIMD4(0.75, 0.25, 0.7, 0.8)]
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false); d.usage = .renderTarget; d.storageMode = .shared
        guard let t = device.makeTexture(descriptor: d), let cb = queue.makeCommandBuffer() else { return nil }
        draw(s, v, to: t, in: cb); cb.commit(); cb.waitUntilCompleted()
        return Snapshot.cgImage(t)
    }

    /// Cover des laufenden Songs für die Cover-Szenen; ohne Cover gilt ein Farbverlauf
    func setCover(_ i: CGImage?) {
        let t = i.flatMap { upload($0) }
        lock.lock(); pictures["cover"] = t; lock.unlock()
    }
    private func upload(_ i: CGImage) -> MTLTexture? {
        let n = min(1024, max(i.width, i.height))
        guard let g = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // Quadrat füllen, breite Bilder (Videos) werden seitlich beschnitten
        let k = Double(n) / Double(min(i.width, i.height)), w = Double(i.width) * k, h = Double(i.height) * k
        g.interpolationQuality = .high; g.draw(i, in: CGRect(x: (Double(n) - w) / 2, y: (Double(n) - h) / 2, width: w, height: h))
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: n, height: n, mipmapped: true)
        guard let t = device.makeTexture(descriptor: d), let data = g.data else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, n, n), mipmapLevel: 0, withBytes: data, bytesPerRow: g.bytesPerRow)
        if let cb = queue.makeCommandBuffer(), let x = cb.makeBlitCommandEncoder() { x.generateMipmaps(for: t); x.endEncoding(); cb.commit() }
        return t
    }
    private static func placeholder() -> CGImage? {
        let g = CGContext(data: nil, width: 512, height: 512, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        g?.setFillColor(CGColor(red: 0.13, green: 0.10, blue: 0.36, alpha: 1)); g?.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
        for (x, y, r, c) in [(120.0, 380.0, 210.0, (0.95, 0.30, 0.55)), (400, 300, 170, (1.0, 0.62, 0.25)), (260, 90, 190, (0.20, 0.55, 0.95))] { g?.setFillColor(CGColor(red: c.0, green: c.1, blue: c.2, alpha: 0.85)); g?.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
        return g?.makeImage()
    }

    private func picture(_ name: String) -> MTLTexture? {
        lock.lock(); let known = pictures[name]; lock.unlock()
        if let known { return known }
        if name == "cover" { let t = Self.placeholder().flatMap { upload($0) }; lock.lock(); if pictures["cover"] == nil { pictures["cover"] = t }; lock.unlock(); return t }
        var w = 1, h = 1
        var image: CGImage?
        switch name {
        case "leer": break
        case "zeichen", "reiter": w = 1024; h = 1024
        default:
            let url = Bundle.main.url(forResource: name, withExtension: "png") ?? URL(fileURLWithPath: "Resources/\(name).png")
            image = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            if let image { w = image.width; h = image.height }
        }
        guard let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        if let image { g.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: g, flipped: false)
        if name == "zeichen" {
            for (i, c) in "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".enumerated() {
                let s = NSAttributedString(string: String(c), attributes: [.font: NSFont.monospacedSystemFont(ofSize: 104, weight: .medium), .foregroundColor: NSColor.white]), z = s.size()
                s.draw(at: NSPoint(x: Double(i % 8) * 128 + 64 - z.width / 2, y: 1024 - Double(i / 8 + 1) * 128 + 64 - z.height / 2))
            }
        } else if name == "reiter", let s = NSImage(systemSymbolName: "figure.equestrian.sports", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 700, weight: .regular)) {
            let k = min(960 / s.size.width, 960 / s.size.height), z = NSSize(width: s.size.width * k, height: s.size.height * k)
            s.draw(in: NSRect(x: 512 - z.width / 2, y: 512 - z.height / 2, width: z.width, height: z.height))
        }
        NSGraphicsContext.restoreGraphicsState()
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: w > 1)
        guard let t = device.makeTexture(descriptor: d), let data = g.data else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: data, bytesPerRow: g.bytesPerRow)
        if w > 1, let cb = queue.makeCommandBuffer(), let x = cb.makeBlitCommandEncoder() { x.generateMipmaps(for: t); x.endEncoding(); cb.commit() }
        lock.lock(); pictures[name] = t; lock.unlock()
        return t
    }
}
