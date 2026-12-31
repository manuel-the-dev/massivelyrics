import AppKit
import Metal
import LyricsCore

/// Zum Prüfen: rendert einzelne Bilder des Übungstexts in PNG-Dateien.
/// MassiveLyrics --snapshot <Vorlage> <Palette> <Schrift> <Ordner> <Zeit> [<Zeit> …]
enum Snapshot {
    static func run(_ a: [String]) {
        guard a.count >= 5, let r = Renderer(), let tpl = Template(rawValue: a[0]) else { print("Aufruf falsch"); exit(1) }
        r.glyphs.setFont(a[2])
        let c = context(r, .demo, a[1])
        for s in a[4...] { save(image(r, Shutter.moments(tpl, at: Double(s)!, c), 1440, 810), a[3] + "/\(tpl.rawValue)-\(s).png") }
    }

    /// Übersicht: eine Reihe pro Vorlage, acht Momente. --sheet <Ordner> <Palette> <Schrift>
    static func sheets(_ a: [String]) {
        guard a.count >= 3, let r = Renderer() else { print("Aufruf falsch"); exit(1) }
        r.glyphs.setFont(a[2])
        let text = "Tanz unter Sternen|Regen über der Stadt|deine Augen sind das Licht|wir fahren durch die Nacht|Schmetterlinge fliegen heim|und mein Herz bleibt wach"
        var ws: [Word] = [], t = 0.0
        for (n, l) in text.split(separator: "|").enumerated() { for w in l.split(separator: " ") { ws.append(Word(text: String(w), start: t, end: t + 0.42, line: n)); t += 0.42 }; t += 0.35 }
        let c = context(r, Timeline(words: ws, exact: true), a[1]), w = 360, h = 203, all = Template.allCases
        for (page, from) in stride(from: 0, to: all.count, by: 8).enumerated() {
            let part = all[from..<min(all.count, from + 8)]
            let g = CGContext(data: nil, width: w * 8, height: h * part.count, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            for (row, tpl) in part.enumerated() { for k in 0..<8 {
                let time = [0.3, 1.0, 1.29, 2.4, 3.95, 5.35, 7.1, 9.75][k]
                g.draw(image(r, Shutter.moments(tpl, at: time, c), w * 2, h * 2), in: CGRect(x: k * w, y: (part.count - 1 - row) * h, width: w, height: h))
            } }
            save(g.makeImage()!, a[0] + "/vorlagen-\(page + 1).png")
        }
        print(all.map(\.rawValue).joined(separator: ", "))
    }

    /// Szenen: eine Reihe pro Szene, fünf Momente mit künstlichem Takt; misst auch die Rechenzeit. --scenes <Ordner> [ids]
    static func scenes(_ a: [String]) {
        guard let r = Renderer() else { exit(1) }
        let s = SceneRenderer(device: r.device, queue: r.queue), list = a.count > 1 ? a[1...].compactMap { SceneInfo.named($0) } : SceneInfo.all
        let w = 480, h = 270, n = 5
        func tex(_ w: Int, _ h: Int) -> MTLTexture { let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared; return r.device.makeTexture(descriptor: d)! }
        for (page, from) in stride(from: 0, to: list.count, by: 5).enumerated() {
            let part = list[from..<min(list.count, from + 5)]
            let g = CGContext(data: nil, width: w * n, height: h * part.count, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            for (row, sc) in part.enumerated() {
                guard s.prepare(sc.id, wait: true) else { print(s.failure?.prefix(6000) ?? "?"); exit(1) }
                for k in 0..<n {
                    var v = SceneRenderer.Values(); let loud: Float = [0, 0.35, 0.9, 0.6, 0.2][k]
                    v.time = [3, 7.3, 11.1, 15.4, 22][k]; v.travel = v.time * 0.5; v.level = loud; v.bass = loud; v.mid = loud; v.high = loud; v.follow = loud
                    v.bands = (0..<32).map { loud * (0.4 + 0.6 * abs(sin(Float($0) * 1.3 + Float(k)))) }
                    v.hits = k == 0 ? [] : [SIMD4(0.12, 0.62, 0.4, loud), SIMD4(0.75, 0.25, 0.7, 0.8), SIMD4(1.5, 0.8, 0.2, 0.8)]
                    let t = tex(w * 2, h * 2), cb = r.queue.makeCommandBuffer()!; s.draw(sc, v, to: t, in: cb); cb.commit(); cb.waitUntilCompleted()
                    g.interpolationQuality = .high; g.draw(cgImage(t), in: CGRect(x: k * w, y: (part.count - 1 - row) * h, width: w, height: h))
                }
                var v = SceneRenderer.Values(); v.time = 9; v.follow = 0.6; v.bands = [Float](repeating: 0.5, count: 32); v.hits = [SIMD4(0.2, 0.6, 0.4, 0.9), SIMD4(0.8, 0.3, 0.6, 0.8), SIMD4(1.4, 0.7, 0.2, 0.7)]
                let t = tex(1512, 982); var ms: [Double] = []
                for _ in 0..<6 { let cb = r.queue.makeCommandBuffer()!; s.draw(sc, v, to: t, in: cb); cb.commit(); cb.waitUntilCompleted(); ms.append((cb.gpuEndTime - cb.gpuStartTime) * 1000) }
                print(sc.id, String(format: "%.1f ms", ms.sorted()[2]))
            }
            save(g.makeImage()!, a[0] + "/szenen-\(page + 1).png")
        }
    }

    /// Szene, Leuchten und Text zusammen, wie auf dem Schreibtisch: alle Leuchtarten mit und ohne Szene
    static func compose(_ folder: String) {
        let r = Renderer()!, sc = SceneRenderer(device: r.device, queue: r.queue), st = AppState(), w = 480, h = 270
        st.scenes = sc; st.toggleDemo()
        let g = CGContext(data: nil, width: w * 5, height: h * 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let names = ["", "kloetze"], d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w * 2, height: h * 2, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared
        for (k, n) in names.enumerated() { for (i, m) in GlowMode.allCases.enumerated() {
            let t = r.device.makeTexture(descriptor: d)!, cb = r.queue.makeCommandBuffer()!
            Recorder.compose(st, r, sc, CACurrentMediaTime() + 3.0, t, cb, look: (n, m)); cb.commit(); cb.waitUntilCompleted()
            if let e = cb.error { print(n, m, e) }
            g.draw(cgImage(t), in: CGRect(x: (i % 5) * w, y: (3 - k * 2 - i / 5) * h, width: w, height: h))
        } }
        save(g.makeImage()!, folder + "/zusammen.png")
    }

    /// Drei Momente je Szene im Format der Vergleichsclips. --frames <Ordner> <ids>
    static func frames(_ a: [String]) {
        let r = Renderer()!, s = SceneRenderer(device: r.device, queue: r.queue), w = 1280, h = 800
        for sc in a.dropFirst().compactMap({ SceneInfo.named($0) }) {
            guard s.prepare(sc.id, wait: true) else { print(s.failure?.prefix(3000) ?? "?"); continue }
            for k in 0..<3 {
                var v = SceneRenderer.Values(); let l: Float = [0.25, 0.6, 0.9][k]
                v.time = [5, 9.3, 14.1][k]; v.travel = v.time * 0.5; v.level = l; v.bass = l; v.mid = l; v.high = l; v.follow = l
                v.bands = (0..<32).map { l * (0.4 + 0.6 * abs(sin(Float($0) * 1.3 + Float(k)))) }
                v.hits = [SIMD4(0.12, 0.62, 0.4, l), SIMD4(0.75, 0.25, 0.7, 0.8), SIMD4(1.5, 0.8, 0.2, 0.8)]
                let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared
                let t = r.device.makeTexture(descriptor: d)!, cb = r.queue.makeCommandBuffer()!; s.draw(sc, v, to: t, in: cb); cb.commit(); cb.waitUntilCompleted()
                save(cgImage(t), a[0] + "/\(sc.id)-\(k).png")
            }
        }
    }

    /// Rechenzeit des Textes in voller Bildschirmgrösse: stehend und in Bewegung
    static func speed() {
        let r = Renderer()!; r.glyphs.setFont("AvenirNext-Heavy"); let c = context(r, .demo, "Violett")
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 3024, height: 1964, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; d.storageMode = .private
        let t = r.device.makeTexture(descriptor: d)!
        func ms(_ m: [[Sprite]], _ g: Renderer.Glow?) -> String { var l: [Double] = []; for _ in 0..<8 { let cb = r.queue.makeCommandBuffer()!; r.draw(m, backdrop: SIMD4(0, 0, 0, 0.4), glow: g, to: t, in: cb); cb.commit(); cb.waitUntilCompleted(); l.append((cb.gpuEndTime - cb.gpuStartTime) * 1000) }; return String(format: "%.1f", l.sorted()[3]) }
        for tpl in [Template.ship, .visual, .followFocus, .constellation, .highlighter, .mosaic] { let m = Shutter.moments(tpl, at: 1.26, c); print(tpl.rawValue, "steht", ms([m[0]], nil), "bewegt", m.count, ms(m, nil), "ms") }
        print("Dunst", ms([Layout.sprites(.ship, at: 1, c)], .init(bg: .zero, a: .one, b: .one, c: .one, time: 3, mode: 1)), "Aura-Leerlauf", ms([[]], nil))
    }

    /// Storyboard mit eigenem Übungstext, der jeden Ort und jede Handlung einmal besucht
    static func story(_ folder: String) {
        guard let r = Renderer() else { return }
        r.glyphs.setFont("AvenirNext-Heavy")
        let text = "Ich laufe durch die Stadt bei Nacht|der Regen fällt auf meine Schuhe|dann renn ich los und bleib nicht stehen|wir fahren mit dem Auto weit|die Sonne brennt am Strand am Meer|ich schwimme in den Wellen|du tanzt mit mir im Club|und meine Liebe hält dich fest|dann gehst du weg mein Herz zerbrochen heartbroken|ich sitz zuhause auf dem Sofa|und Tränen fallen ich weine|ruf mich an am Telefon|ich schlafe ein und träume tief|wir fliegen wie ein Vogel frei|zu Planeten im Universum|ich falle runter durch die Wolken|der Schnee liegt kalt am hohen Berg|ich klettere die Treppe höher|der Sturm mit Donner und mit Blitz|ich kämpfe gegen alle Wut|ich singe laut mein Lied im Wald|die Sterne leuchten schau hinauf|ich bete leise zu Gott|die Wüste voller Sand und Hitze|ich springe hoch und lache|und meine Liebe hält dich fest"
        var ws: [Word] = [], t = 0.0
        for (n, l) in text.split(separator: "|").enumerated() { for w in l.split(separator: " ") { ws.append(Word(text: String(w), start: t, end: t + 0.36, line: n)); t += 0.36 }; t += 0.4 }
        let tl = Timeline(words: ws, exact: true), c = context(r, tl, "Violett"), lines = Aligner.lines(of: tl), w = 480, h = 300, cols = 4
        for (p, from) in stride(from: 0, to: lines.count, by: 12).enumerated() {
            let part = Array(lines[from..<min(lines.count, from + 12)]), rows = (part.count + cols - 1) / cols
            let g = CGContext(data: nil, width: w * cols, height: h * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            for (n, l) in part.enumerated() { let at = tl.words[l.upperBound - 1].start + 0.3; g.draw(image(r, Shutter.moments(.storyboard, at: at, c), w * 2, h * 2), in: CGRect(x: n % cols * w, y: (rows - 1 - n / cols) * h, width: w, height: h)) }
            save(g.makeImage()!, folder + "/story-\(p + 1).png")
        }
        // Fahrt von Bild zu Bild und Rechenzeit in voller Grösse
        let s = tl.words[lines[6].lowerBound].start; for (n, d) in [0.12, 0.25, 0.9].enumerated() { save(image(r, Shutter.moments(.storyboard, at: s + d, c), 1512, 982), folder + "/fahrt-\(n).png") }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 3024, height: 1964, mipmapped: false); d.usage = [.renderTarget]; d.storageMode = .private
        guard let tex = r.device.makeTexture(descriptor: d) else { return }
        var cpu: [Double] = [], gpu: [Double] = [], count = 0
        for k in 0..<60 { let a = CACurrentMediaTime(), m = Shutter.moments(.storyboard, at: 0.2 + Double(k) * 0.83, c), cb = r.queue.makeCommandBuffer()!; count = max(count, m[0].count); r.draw(m, backdrop: .zero, to: tex, in: cb); cpu.append((CACurrentMediaTime() - a) * 1000); cb.commit(); cb.waitUntilCompleted(); gpu.append((cb.gpuEndTime - cb.gpuStartTime) * 1000) }
        print(String(format: "Storyboard: bis %d Teile, Rechner %.1f ms, Grafik %.1f ms, schlechtestes Bild %.1f + %.1f ms", count, cpu.sorted()[30], gpu.sorted()[30], cpu.max()!, gpu.max()!))
    }

    /// Alle Symbole auf einem Bild und wie viele Wörter der gespeicherten Songs eines haben (nur Zahlen, keine Texte)
    static func symbols(_ folder: String) {
        guard let r = Renderer() else { return }
        let all = Pictograms.allIcons, cols = 20, rows = (all.count + cols - 1) / cols, A = Double(cols) / Double(rows)
        let s = all.enumerated().map { n, k in Sprite(content: .icon(k), x: (Double(n % cols) + 0.5) / Double(cols) * A - A / 2, y: (Double(n / cols) + 0.5) / Double(rows) - 0.5, w: 0.7 / Double(rows), h: 0.7 / Double(rows), color: RGB(0xF9D9FE), alpha: 1) }
        save(image(r, [s], cols * 80, rows * 80), folder + "/symbole.png")
        var words = 0, hit = 0, lines = 0, full = 0
        for f in (try? FileManager.default.contentsOfDirectory(at: LyricsService.folder, includingPropertiesForKeys: nil)) ?? [] where !f.lastPathComponent.contains("gelernt") {
            guard let d = try? Data(contentsOf: f), let t = try? JSONDecoder().decode(Timeline.self, from: d) else { continue }
            for l in Aligner.lines(of: t) { let n = l.filter { Pictograms.icon(t.words, $0) != nil }.count; words += l.count; hit += n; lines += 1; full += n > 0 ? 1 : 0 }
        }
        print("Symbole", all.count, "Einträge", Pictograms.wordCount, "Wörter mit Symbol", hit * 100 / max(1, words), "% Zeilen mit Symbol", full * 100 / max(1, lines), "%")
    }

    static func context(_ r: Renderer, _ t: Timeline, _ palette: String) -> LayoutContext {
        LayoutContext(timeline: t, palette: .named(palette), aspect: 16.0 / 9, size: 1, icons: true, measure: r.glyphs.measure)
    }
    static func save(_ i: CGImage, _ path: String) { try! NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) }

    static func image(_ r: Renderer, _ m: [[Sprite]], _ w: Int, _ h: Int) -> CGImage {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared
        let tex = r.device.makeTexture(descriptor: d)!, cb = r.queue.makeCommandBuffer()!
        r.draw(m, backdrop: SIMD4(0.06, 0.06, 0.08, 1), to: tex, in: cb)
        cb.commit(); cb.waitUntilCompleted()
        return cgImage(tex)
    }
    static func cgImage(_ tex: MTLTexture) -> CGImage {
        let w = tex.width, h = tex.height
        let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        tex.getBytes(g.data!, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
        return g.makeImage()!
    }
}
