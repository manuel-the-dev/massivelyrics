import AppKit
import Metal
import QuartzCore
import simd
import LyricsCore

struct Backdrop: Equatable { var color: SIMD4<Float> }   // vormultipliziert

/// Zeichnet mehrere Zwischenmomente pro Bild und mischt sie: echte Bewegungsunschärfe.
final class Renderer {
    let device: MTLDevice
    let queue: MTLCommandQueue
    let glyphs: GlyphStore
    private let quad, blend, final: MTLRenderPipelineState
    private var layerTex: MTLTexture?, sumTex: MTLTexture?

    private struct Vertex { var pos: SIMD4<Float>; var uv: SIMD2<Float>; var pad = SIMD2<Float>.zero }
    private struct Style { var color: SIMD4<Float>; var kind: Float; var blur: Float; var radius: Float; var stroke: Float; var size: SIMD2<Float>; var cells: Float; var pad: Float = 0 }

    private static let source = """
    #include <metal_stdlib>
    using namespace metal;
    struct V { float4 pos; float2 uv; float2 pad; };
    struct S { float4 color; float kind; float blur; float radius; float stroke; float2 size; float cells; float pad; };
    struct O { float4 p [[position]]; float2 uv; };
    vertex O quad_v(uint i [[vertex_id]], constant V* v [[buffer(0)]]) { O o; o.p = v[i].pos; o.uv = v[i].uv; return o; }
    static float hash(float2 p) { return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
    static float vnoise(float2 p) { float2 i = floor(p), f = fract(p); f = f * f * (3 - 2 * f);
        return mix(mix(hash(i), hash(i + float2(1, 0)), f.x), mix(hash(i + float2(0, 1)), hash(i + 1), f.x), f.y); }
    fragment float4 quad_f(O in [[stage_in]], constant S& s [[buffer(0)]], texture2d<float> t [[texture(0)]]) {
        constexpr sampler smp(filter::linear, mip_filter::linear, max_anisotropy(4), address::clamp_to_zero);
        constexpr sampler soft(filter::linear, mip_filter::linear, address::clamp_to_zero);
        float a = 0; float3 rgb = s.color.rgb;
        float2 p = (in.uv - 0.5) * s.size;
        if (s.kind < -0.5) { return t.sample(smp, in.uv) * s.color.a; }
        if (s.kind < 0.5) {
            if (s.cells != 0) {
                float n = abs(s.cells); float2 cell = float2(n * s.size.x / s.size.y, n);
                float2 c = (floor(in.uv * cell) + 0.5) / cell, f = fract(in.uv * cell) - 0.5;
                float v = t.sample(soft, c, level(log2(max(1.0, t.get_height() / n)) - 0.6)).r;
                a = s.cells > 0 ? smoothstep(0.3, 0.6, v) * smoothstep(0.46, 0.3, length(f)) + 0.35 * v
                                : step(0.45, v) * step(max(abs(f.x), abs(f.y)), 0.46);
            } else if (s.blur > 0.002) {
                float lod = log2(max(1.0, s.blur * t.get_height() * 0.55)); float2 r = s.blur * float2(s.size.y / s.size.x, 1);
                float w = 0;
                for (int k = 0; k < 17; k++) { float an = k * 2.39996, d = sqrt((k + 0.3) / 17.0), g = exp(-d * d * 1.6);
                    a += g * t.sample(soft, in.uv + r * d * float2(cos(an), sin(an)), level(lod)).r; w += g; }
                a /= w;
            } else a = t.sample(smp, in.uv).r;
        } else if (s.kind < 1.5) {                       // Rechteck
            float2 d = min(in.uv, 1 - in.uv) / max(fwidth(in.uv), 1e-6); a = saturate(min(d.x, d.y));
        } else if (s.kind < 2.5) {                       // rund, optional nur Umriss, optional weich
            float2 q = abs(p) - s.size * 0.5 + s.radius + s.blur; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - s.radius;
            float px = max(fwidth(d), 1e-6);
            a = s.blur > 0 ? smoothstep(s.blur, -s.blur, d) : saturate(0.5 - d / px);
            if (s.stroke > 0) a *= saturate(0.5 + (d + s.stroke) / px);
        } else if (s.kind < 3.5) {                       // weicher Lichtfleck
            a = pow(saturate(1 - length(in.uv * 2 - 1)), 1.6);
        } else if (s.kind < 4.5) {                       // Ellipsenring
            float2 q = in.uv * 2 - 1; float l = length(q), px = max(fwidth(l), 1e-6), w = s.stroke / s.size.y * 2;
            a = saturate(0.5 + (1 - px - l) / px) * saturate(0.5 + (l - 1 + px + w) / px);
        } else {                                         // Papier mit Fasern, bei 5 mit dunklem Rand
            float n = vnoise(p * float2(9, 14)) * 0.5 + vnoise(p * 60) * 0.3 + hash(floor(p * 900)) * 0.2;
            rgb *= 0.93 + 0.09 * n; a = 1;
            if (s.kind < 5.5) { float2 q = in.uv * 2 - 1; rgb *= mix(1.0, 0.08, smoothstep(0.45, 1.25, length(q * float2(0.86, 1.0)))); }
        }
        return float4(rgb, 1) * (s.color.a * a);
    }
    struct G { float4 bg; float4 a; float4 b; float4 c; float2 size; float time; float mode; float img; float under; };
    vertex O full_v(uint i [[vertex_id]]) { float2 q = float2((i << 1) & 2, i & 2); O o; o.p = float4(q * 2 - 1, 0, 1); o.uv = q; return o; }
    fragment float4 blend_f(O in [[stage_in]], texture2d<float> t [[texture(0)]], constant float& w [[buffer(0)]]) { return t.read(uint2(in.p.xy)) * w; }
    fragment float4 final_f(O in [[stage_in]], texture2d<float> t [[texture(0)]], texture2d<float> wall [[texture(1)]], texture2d<float> back [[texture(2)]], constant G& g [[buffer(0)]]) {
        float4 c = t.read(uint2(in.p.xy)), bg = g.bg;
        if (g.mode > 3.5) {
            constexpr sampler ws(filter::linear, address::clamp_to_edge);
            float A = g.size.x / g.size.y, T = g.time; float2 uv = in.p.xy / g.size, p = (uv - 0.5) * float2(A, 1), k = g.img > A ? float2(A / g.img, 1) : float2(1, g.img / A);
            float m = smoothstep(0.62, 0.16, length(p * float2(0.62, 1.0))), r = 0.0, shade = 1.0; float2 o = 0; float3 add = 0;
            if (g.mode < 4.5) { r = 0.045; }
            else if (g.mode < 5.5) { float n = vnoise(p * 3 + float2(T * 0.12, -T * 0.05)) * 0.6 + vnoise(p * 7 - T * 0.1) * 0.4; r = 0.03; add = float3(0.16) * n; m *= 0.35 + 0.8 * n; }
            else if (g.mode < 6.5) { m = smoothstep(0.22, 0.60, length(p * float2(0.62, 1.0))); r = 0.035; shade = 0.72; }
            else if (g.mode < 7.5) { o = 0.014 * float2(vnoise(p * float2(14, 7) + float2(0, T * 1.9)) - 0.5, vnoise(p * float2(12, 6) + float2(5, T * 2.3)) - 0.5) * 2; add = float3(0.05, 0.015, 0.0); }
            else { float w = p.x * 9 + sin(p.y * 5 + T * 0.6) * 1.6 + T * 0.5; o = float2(0.020 * sin(w), 0.008 * cos(w * 0.7)); shade = 0.86 + 0.24 * cos(w); }
            float3 s = 0; float n = r > 0 ? 40 : 1; for (int i = 0; i < int(n); i++) { float a = i * 2.39996, q = r * sqrt((i + 0.5) / n); float2 u2 = uv + o * m + (r > 0 ? float2(cos(a) / A, sin(a)) * q : float2(0)); s += wall.sample(ws, (u2 - 0.5) * k + 0.5).rgb; }
            s = s / n * shade * 0.86 + add; bg = float4(s * m, m) + bg * (1 - m) * 1.0; bg.rgb = mix(bg.rgb, bg.rgb * (1 - g.bg.a), m);
        } else if (g.mode > 0.5) {
            float2 uv = in.p.xy / g.size, p = (uv - 0.5) * float2(g.size.x / g.size.y, 1); float T = g.time * 0.11;
            float edge = min(min(uv.x, 1 - uv.x) * g.size.x / g.size.y, min(uv.y, 1 - uv.y));
            float2 q = p + 0.35 * float2(vnoise(p * 1.6 + T), vnoise(p * 1.6 - T + 7)) ;
            float n = vnoise(q * 1.7 + float2(T, -T * 0.7)), m = vnoise(q * 1.5 - float2(T * 0.8, T) + 13), w = g.mode < 1.5 ? 0.34 : g.mode < 2.5 ? 0.3 : 0.075;
            float ww = w * (0.30 + 0.85 * n), ex = min(uv.x, 1 - uv.x) * g.size.x / g.size.y, ey = min(uv.y, 1 - uv.y);
            float a = (1 - (1 - exp(-pow(ex / ww, 1.4))) * (1 - exp(-pow(ey / ww, 1.4)))) * smoothstep(0.10, 0.80, n + 0.2);
            if (g.mode > 2.5) a = max(a, exp(-edge / 0.006) * 0.9);
            float3 rgb = mix(mix(g.a.rgb, g.b.rgb, smoothstep(0.3, 0.7, m)), g.c.rgb, smoothstep(0.55, 0.85, vnoise(q * 1.3 + 31 + T)));
            float grain = hash(in.p.xy + fract(g.time) * 61) - 0.5; a = saturate(a * 0.85 + grain * (g.mode < 1.5 ? 0.10 : 0.012) * a);
            bg = float4(rgb * a, a) + bg * (1 - a);
        }
        c = c + bg * (1 - c.a); if (g.under > 0.5) c += float4(back.read(uint2(in.p.xy)).rgb, 1) * (1 - c.a); return c;
    }
    """

    init?() {
        guard let d = MTLCreateSystemDefaultDevice(), let q = d.makeCommandQueue(),
              let lib = try? d.makeLibrary(source: Self.source, options: nil) else { return nil }
        device = d; queue = q; glyphs = GlyphStore(device: d, queue: q)
        func pipe(_ v: String, _ f: String, _ fmt: MTLPixelFormat, over: Bool, add: Bool) -> MTLRenderPipelineState? {
            let p = MTLRenderPipelineDescriptor()
            p.vertexFunction = lib.makeFunction(name: v); p.fragmentFunction = lib.makeFunction(name: f)
            let c = p.colorAttachments[0]!
            c.pixelFormat = fmt; c.isBlendingEnabled = over || add
            c.sourceRGBBlendFactor = .one; c.sourceAlphaBlendFactor = .one
            c.destinationRGBBlendFactor = add ? .one : .oneMinusSourceAlpha
            c.destinationAlphaBlendFactor = add ? .one : .oneMinusSourceAlpha
            return try? d.makeRenderPipelineState(descriptor: p)
        }
        guard let a = pipe("quad_v", "quad_f", .rgba8Unorm, over: true, add: false),
              let b = pipe("full_v", "blend_f", .rgba16Float, over: false, add: true),
              let c = pipe("full_v", "final_f", .bgra8Unorm, over: false, add: false) else { return nil }
        quad = a; blend = b; final = c
    }

    /// moments: Elemente zu mehreren Zeitpunkten innerhalb der Belichtung
    struct Glow { var bg: SIMD4<Float>; var a = SIMD4<Float>.zero, b = SIMD4<Float>.zero, c = SIMD4<Float>.zero; var size = SIMD2<Float>.zero; var time: Float = 0; var mode: Float = 0; var img: Float = 1.6; var under: Float = 0 }
    private lazy var tiny: MTLTexture? = { let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 1, height: 1, mipmapped: false); return device.makeTexture(descriptor: d) }()
    func draw(_ moments: [[Sprite]], backdrop: SIMD4<Float>, glow: Glow? = nil, wall: MTLTexture? = nil, under: MTLTexture? = nil, to target: MTLTexture, in cb: MTLCommandBuffer) {
        let w = target.width, h = target.height
        if layerTex?.width != w || layerTex?.height != h {
            func make(_ f: MTLPixelFormat) -> MTLTexture? {
                let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: w, height: h, mipmapped: false)
                d.usage = [.renderTarget, .shaderRead]; d.storageMode = .private
                return device.makeTexture(descriptor: d)
            }
            layerTex = make(.rgba8Unorm); sumTex = make(.rgba16Float)
        }
        guard let layerTex, let sumTex else { return }
        var verts: [Vertex] = []
        let prepared = moments.map { $0.map { sp -> (Sprite, Range<Int>) in
            let from = verts.count; mesh(sp, Float(w), Float(h), &verts); return (sp, from..<verts.count)
        } }
        let area = scissor(verts, w, h)
        let buffer = verts.isEmpty ? nil : device.makeBuffer(bytes: verts, length: MemoryLayout<Vertex>.stride * verts.count, options: .storageModeShared)
        var weight = Float(1) / Float(max(1, moments.count))
        for (n, list) in prepared.enumerated() {
            guard let e = pass(cb, layerTex, clear: true) else { return }
            var hidden = false
            if let area, let buffer {
                e.setRenderPipelineState(quad); e.setScissorRect(area); e.setVertexBuffer(buffer, offset: 0, index: 0)
                var cut: SIMD4<Double>?
                for (s, r) in list {
                    if s.clip != cut {
                        cut = s.clip; let H = Double(h), x = { (v: Double) in min(w, max(0, Int(v * H + Double(w) / 2))) }, y = { (v: Double) in min(h, max(0, Int(v * H + H / 2))) }
                        let k = cut.map { MTLScissorRect(x: x($0.x), y: y($0.y), width: x($0.z) - x($0.x), height: y($0.w) - y($0.y)) } ?? area
                        hidden = k.width < 1 || k.height < 1; if !hidden { e.setScissorRect(k) }
                    }
                    if hidden { continue }
                    var st = Style(color: SIMD4(Float(s.color.r), Float(s.color.g), Float(s.color.b), Float(s.alpha)), kind: 0, blur: Float(s.blur),
                                   radius: Float(s.radius), stroke: Float(s.stroke), size: SIMD2(Float(s.w), Float(s.h)), cells: Float(s.cells))
                    switch s.content {
                    case .label: st.kind = 1
                    case .round: st.kind = 2
                    case .soft: st.kind = 3
                    case .ring: st.kind = 4
                    case .paper: st.kind = 5
                    case .page: st.kind = 6
                    case .text, .icon:
                        guard let t = glyphs.texture(s.content) else { continue }
                        st.blur = Float(s.blur / max(s.h, 1e-6)); if t.pixelFormat == .rgba8Unorm { st.kind = -1 }; e.setFragmentTexture(t, index: 0)
                    }
                    e.setFragmentBytes(&st, length: MemoryLayout<Style>.stride, index: 0)
                    e.drawPrimitives(type: .triangle, vertexStart: r.lowerBound, vertexCount: r.count)
                }
            }
            e.endEncoding()
            guard let b = pass(cb, sumTex, clear: n == 0) else { return }
            if let area {
                b.setRenderPipelineState(blend); b.setScissorRect(area)
                b.setFragmentTexture(layerTex, index: 0); b.setFragmentBytes(&weight, length: 4, index: 0)
                b.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            }
            b.endEncoding()
        }
        if moments.isEmpty { pass(cb, sumTex, clear: true)?.endEncoding() }
        guard let f = pass(cb, target, clear: true) else { return }
        var bg = glow ?? Glow(bg: backdrop)
        bg.bg = backdrop; bg.size = SIMD2(Float(w), Float(h))
        f.setRenderPipelineState(final); f.setFragmentTexture(sumTex, index: 0); if let wall { f.setFragmentTexture(wall, index: 1); bg.img = Float(wall.width) / Float(wall.height) } else { f.setFragmentTexture(tiny, index: 1); if bg.mode > 3.5 { bg.mode = 0 } }
        f.setFragmentTexture(under ?? tiny, index: 2); bg.under = under == nil ? 0 : 1
        f.setFragmentBytes(&bg, length: MemoryLayout<Glow>.stride, index: 0)
        f.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        f.endEncoding()
    }

    private func pass(_ cb: MTLCommandBuffer, _ t: MTLTexture, clear: Bool) -> MTLRenderCommandEncoder? {
        let d = MTLRenderPassDescriptor()
        d.colorAttachments[0].texture = t
        d.colorAttachments[0].loadAction = clear ? .clear : .load
        d.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        d.colorAttachments[0].storeAction = .store
        return cb.makeRenderCommandEncoder(descriptor: d)
    }

    /// Zerlegt ein Element in Dreiecke und legt es flach, in den Raum, auf eine Kugel oder einen Bogen.
    private func mesh(_ s: Sprite, _ w: Float, _ h: Float, _ out: inout [Vertex]) {
        let co = cos(s.rotation), si = sin(s.rotation), depth = 1.6
        let (nx, ny): (Int, Int) = { switch s.warp { case .flat, .plane: return (1, 1); case .sphere: return (20, 6); case .arc: return (28, 2) } }()
        func point(_ u: Double, _ v: Double) -> Vertex {
            let vv = s.crop.x + (s.crop.y - s.crop.x) * v
            var x = (u - 0.5) * s.w, y = (vv - 0.5) * s.h, q = 1.0, px = 0.0, py = 0.0
            x -= y * s.shear
            switch s.warp {
            case .arc(let r):
                let a = x / r; x = (r + -y) * sin(a); y = r - (r - y) * cos(a)
                px = s.x + x * co - y * si; py = s.y + x * si + y * co
            case .plane(let p):
                let c = p.o + p.u * (s.x + x * co - y * si) + p.v * (s.y + x * si + y * co)
                q = max(0.05, (depth + c.z) / depth); px = c.x; py = c.y
            default:
                px = s.x + x * co - y * si; py = s.y + x * si + y * co
                if case .sphere(let r) = s.warp {
                    let th = max(-1.5, min(1.5, py / r)), ph = max(-1.5, min(1.5, px / r))
                    q = (depth + r - r * cos(ph) * cos(th)) / depth; px = r * sin(ph) * cos(th); py = r * sin(th)
                }
            }
            return Vertex(pos: SIMD4(Float(px) * h / w * 2, Float(-py) * 2, 0, Float(q)), uv: SIMD2(Float(u), Float(vv)))
        }
        for j in 0..<ny { for i in 0..<nx {
            let u0 = Double(i) / Double(nx), u1 = Double(i + 1) / Double(nx), v0 = Double(j) / Double(ny), v1 = Double(j + 1) / Double(ny)
            let a = point(u0, v0), b = point(u1, v0), c = point(u0, v1), d = point(u1, v1)
            out += [a, b, c, b, d, c]
        } }
    }

    private func scissor(_ verts: [Vertex], _ w: Int, _ h: Int) -> MTLScissorRect? {
        var lo = SIMD2<Float>(1, 1), hi = SIMD2<Float>(-1, -1)
        for v in verts { let p = SIMD2(v.pos.x, v.pos.y) / v.pos.w; lo = simd_min(lo, p); hi = simd_max(hi, p) }
        lo = simd_max(lo, SIMD2(-1, -1)); hi = simd_min(hi, SIMD2(1, 1))
        let x0 = max(0, Int((lo.x + 1) / 2 * Float(w)) - 2), x1 = min(w, Int((hi.x + 1) / 2 * Float(w)) + 3)
        let y0 = max(0, Int((1 - hi.y) / 2 * Float(h)) - 2), y1 = min(h, Int((1 - lo.y) / 2 * Float(h)) + 3)
        return x1 > x0 && y1 > y0 ? MTLScissorRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0) : nil
    }
}

/// Zwischenmomente nur dann, wenn sich etwas bewegt.
enum Shutter {
    static let length = 0.018
    static let samples = 8
    static func moments(_ template: Template, at t: Double, _ c: LayoutContext) -> [[Sprite]] {
        let end = Layout.sprites(template, at: t, c)
        // Gezeichneter Comic bleibt gestochen scharf, Unschärfe würde die Figur nur verdoppeln
        if template == .storyboard || Layout.sprites(template, at: t - length, c) == end { return [end] }
        return (0..<samples).map { Layout.sprites(template, at: t - length * Double($0) / Double(samples - 1), c) }
    }
}
