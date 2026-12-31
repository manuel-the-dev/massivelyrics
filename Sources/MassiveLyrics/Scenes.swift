import Foundation

struct SceneInfo: Identifiable, Equatable {
    let id: String, title: String, group: String
    var picture: String? = nil
    var ranges = Ranges()

    static let groups = ["Album-Cover", "Räume in 3D", "Fahrten", "Natur", "Weltraum", "Fliessen", "Skulpturen", "Konturen", "Architektur"]
    static let all: [SceneInfo] = [
        .init(id: "coverblur", title: "Cover verschwommen", group: "Album-Cover", picture: "cover"), .init(id: "coverpuls", title: "Cover im Takt", group: "Album-Cover", picture: "cover"),
        .init(id: "coverwelle", title: "Cover in Wellen", group: "Album-Cover", picture: "cover"),
        .init(id: "neontunnel", title: "Neontunnel", group: "Räume in 3D"), .init(id: "nebelwald", title: "Nebelwald", group: "Räume in 3D"), .init(id: "gewitter", title: "Über dem Gewitter", group: "Räume in 3D"),
        .init(id: "kathedrale", title: "Lichtkathedrale", group: "Räume in 3D"), .init(id: "schwarzesloch", title: "Schwarzes Loch", group: "Räume in 3D"), .init(id: "chromtropfen", title: "Chromtropfen", group: "Räume in 3D"),
        .init(id: "laternen", title: "Himmelslaternen", group: "Räume in 3D"), .init(id: "labyrinth", title: "Labyrinth", group: "Räume in 3D"),
        .init(id: "burnout", title: "Roter Rauch", group: "Fahrten", picture: "wagen_hinten"), .init(id: "brand", title: "Brennender Wagen", group: "Fahrten", picture: "wagen_seite"),
        .init(id: "hochbahn", title: "Hochbahn", group: "Fahrten", picture: "wagen_oben"), .init(id: "reiter", title: "Feuerreiter", group: "Fahrten", picture: "reiter"),
        .init(id: "jet", title: "Überschall", group: "Fahrten"), .init(id: "schlucht", title: "Weisse Schlucht", group: "Fahrten"), .init(id: "papier", title: "Papierflug", group: "Fahrten"),
        .init(id: "absturz", title: "Freier Fall", group: "Fahrten"),
        .init(id: "fische", title: "Lichtschacht", group: "Natur"), .init(id: "polarlicht", title: "Polarlicht", group: "Natur"), .init(id: "duenen", title: "Neondünen", group: "Natur"),
        .init(id: "ozean", title: "Drahtmeer", group: "Natur"), .init(id: "terrassen", title: "Terrassen", group: "Natur"),
        .init(id: "lagune", title: "Leuchtlagune", group: "Natur"),
        .init(id: "gletscher", title: "Eisachat", group: "Natur"),
        .init(id: "schwarm", title: "Silberschwarm", group: "Natur"),
        .init(id: "boje", title: "Leuchtboje", group: "Natur"),
        .init(id: "planet", title: "Klötzchenplanet", group: "Weltraum"), .init(id: "spuren", title: "Lichtspuren", group: "Weltraum"), .init(id: "meteore", title: "Meteore", group: "Weltraum"),
        .init(id: "sturm", title: "Sturmauge", group: "Weltraum"), .init(id: "gang", title: "Farbgang", group: "Weltraum"),
        .init(id: "astronaut", title: "Feuerwirbel", group: "Weltraum"),
        .init(id: "risse", title: "Glutplanet", group: "Weltraum"),
        .init(id: "halo", title: "Ringplanet", group: "Weltraum"),
        .init(id: "flut", title: "Punktflut", group: "Fliessen"), .init(id: "seide", title: "Seide", group: "Fliessen"), .init(id: "metall", title: "Flüssigmetall", group: "Fliessen"),
        .init(id: "marmor", title: "Marmorstrudel", group: "Fliessen"), .init(id: "kaskade", title: "Kaskade", group: "Fliessen"), .init(id: "glut", title: "Glutschleier", group: "Fliessen"),
        .init(id: "stern", title: "Lichtfalten", group: "Fliessen"),
        .init(id: "strom", title: "Korallenstrom", group: "Fliessen"),
        .init(id: "filigran", title: "Filigran", group: "Fliessen"),
        .init(id: "linsen", title: "Linsenfeld", group: "Fliessen"),
        .init(id: "kloetze", title: "Klötzchenfluss", group: "Skulpturen"), .init(id: "kugel", title: "Punktkugel", group: "Skulpturen"), .init(id: "disco", title: "Lampenkugel", group: "Skulpturen"),
        .init(id: "ziffern", title: "Ziffernregen", group: "Skulpturen", picture: "zeichen"), .init(id: "wuerfel", title: "Samtwürfel", group: "Skulpturen"),
        .init(id: "tastatur", title: "Neontasten", group: "Skulpturen", picture: "zeichen"),
        .init(id: "schaedel", title: "Stiller Schrei", group: "Skulpturen"),
        .init(id: "spirale", title: "Magentaplanet", group: "Skulpturen"),
        .init(id: "murmel", title: "Glasmurmel", group: "Skulpturen"),
        .init(id: "goldstein", title: "Goldader", group: "Skulpturen"),
        .init(id: "echo", title: "Glasfigur", group: "Skulpturen"),
        .init(id: "zauber", title: "Zauberwürfel", group: "Skulpturen"),
        .init(id: "tonstern", title: "Tonstern", group: "Skulpturen"),
        .init(id: "achat", title: "Feuerachat", group: "Skulpturen"),
        .init(id: "perle", title: "Perlennetz", group: "Skulpturen"),
        .init(id: "bluete", title: "Lichtblüte", group: "Skulpturen"),
        .init(id: "falter", title: "Zeitfalter", group: "Skulpturen"),
        .init(id: "armillar", title: "Messingringe", group: "Skulpturen"),
        .init(id: "tasten", title: "Tastenfeld", group: "Skulpturen", picture: "zeichen"),
        .init(id: "schneekugel", title: "Schneekugel", group: "Skulpturen"),
        .init(id: "klavier", title: "Altes Klavier", group: "Skulpturen"),
        .init(id: "holz", title: "Maserung", group: "Konturen"), .init(id: "lava", title: "Lavascheiben", group: "Konturen"), .init(id: "kobalt", title: "Kobalt", group: "Konturen"),
        .init(id: "elfenbein", title: "Elfenbein", group: "Konturen"), .init(id: "moire", title: "Moiré", group: "Konturen"),
        .init(id: "wand", title: "Lamellenwand", group: "Konturen"),
        .init(id: "schichten", title: "Rosa Schichten", group: "Konturen"),
        .init(id: "kobaltflaechen", title: "Kobaltflächen", group: "Konturen"),
        .init(id: "stadt", title: "Nachtstadt", group: "Architektur"), .init(id: "schacht", title: "Hochhausschacht", group: "Architektur"), .init(id: "roehren", title: "Fernsehturm", group: "Architektur"),
        .init(id: "signal", title: "Signalraum", group: "Architektur"),
        .init(id: "matrix", title: "Metallkern", group: "Architektur"),
    ]
    static func named(_ id: String) -> SceneInfo? { all.first { $0.id == id } }
}

enum SceneCode {
    static var source: String { common + partCover + part1 + part2 + part3 + part4 + part5 + part6 + SceneInfo.all.map { """
    fragment float4 f_\($0.id)(O in [[stage_in]], constant U& u [[buffer(0)]], texture2d<float> tex [[texture(0)]]) {
        float2 p = (in.uv - 0.5) * float2(u.res.x / u.res.y, 1) * 2; p.y = -p.y;
        return finish(sc_\($0.id)(p, u, tex), in.uv, in.p.xy, u);
    }

    """ }.joined() }

    static let common = """
    #include <metal_stdlib>
    using namespace metal;
    struct U { float2 res; float time; float level; float bass; float mid; float high; float follow; float travel; float strength; float2 pad; float4 c1; float4 c2; float4 c3; float4 hits[8]; float bands[32]; };
    struct O { float4 p [[position]]; float2 uv; };
    typedef texture2d<float> T;
    constexpr sampler sm(filter::linear, mip_filter::linear, address::clamp_to_zero);
    vertex O scene_v(uint i [[vertex_id]]) { float2 q = float2((i << 1) & 2, i & 2); O o; o.p = float4(q * 2 - 1, 0, 1); o.uv = float2(q.x, 1 - q.y); return o; }
    float h1(float n) { return fract(sin(n * 91.345) * 47453.545); }
    float h2(float2 p) { p = fract(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
    float2 h22(float2 p) { float n = h2(p); return float2(n, h2(p + n + 3.1)); }
    float vn(float2 p) { float2 i = floor(p), f = fract(p); f = f * f * (3 - 2 * f); return mix(mix(h2(i), h2(i + float2(1, 0)), f.x), mix(h2(i + float2(0, 1)), h2(i + 1), f.x), f.y); }
    float fbm(float2 p) { float a = 0.5, s = 0; for (int i = 0; i < 5; i++) { s += a * vn(p); p = float2x2(1.6, 1.2, -1.2, 1.6) * p + 3.7; a *= 0.5; } return s; }
    float fbm3(float2 p) { float a = 0.5, s = 0; for (int i = 0; i < 3; i++) { s += a * vn(p); p = float2x2(1.6, 1.2, -1.2, 1.6) * p + 3.7; a *= 0.5; } return s; }
    float2 rot(float2 p, float a) { float c = cos(a), s = sin(a); return float2(c * p.x - s * p.y, s * p.x + c * p.y); }
    float box(float2 p, float2 b, float r) { float2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
    float cracks(float2 p);
    float box3(float3 p, float3 b) { float3 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0); }
    float seg(float2 p, float2 a, float2 b) { float2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
    // Nachklang des letzten Schlags: sofort hell, dann über "len" Sekunden aus
    float pulse(constant U& u, float len) { float s = 0; for (int i = 0; i < 4; i++) s = max(s, u.hits[i].w * exp(-u.hits[i].x / len)); return s * u.strength; }
    float follow(constant U& u) { return saturate(u.follow * u.strength); }
    float3 ray(float2 p, float3 ro, float3 ta, float zoom) { float3 f = normalize(ta - ro), r = normalize(cross(float3(0, 1, 0), f)), up = cross(f, r); return normalize(p.x * r + p.y * up + zoom * f); }
    // Ringe, die von Schlägen ausgehen
    float rings(float2 p, constant U& u, float speed, float width, float area, float fade) {
        float s = 0; for (int i = 0; i < 8; i++) { float4 h = u.hits[i]; if (h.w <= 0) continue;
            float2 c = (h.yz * 2 - 1) * area; float d = length(p - c) - h.x * speed; s += h.w * exp(-d * d / (width * width)) * exp(-h.x * fade); } return s * u.strength; }
    // Säulenlandschaft: schneller Strahl durch ein Raster
    template <typename F> bool columns(float3 ro, float3 rd, float top, int steps, F f, thread float& t, thread float3& n, thread float2& id) {
        float t0 = ro.y > top ? (top - ro.y) / rd.y : 0; if (t0 < 0) return false;
        float3 p = ro + rd * t0; id = floor(p.xz); float2 s = sign(rd.xz), inv = 1 / max(abs(rd.xz), 1e-5), side = (s * (id - p.xz) + s * 0.5 + 0.5) * inv;
        n = float3(0, 1, 0); float at = 0;
        for (int i = 0; i < steps; i++) {
            float h = f(id), out = min(side.x, side.y), y0 = p.y + rd.y * at, y1 = p.y + rd.y * out;
            if (y0 < h) { t = t0 + at; return true; }
            if (y1 < h && rd.y < 0) { t = t0 + (h - p.y) / rd.y; n = float3(0, 1, 0); return true; }
            if (rd.y > 0 && y1 > top) return false;
            at = out; if (side.x < side.y) { side.x += inv.x; id.x += s.x; n = float3(-s.x, 0, 0); } else { side.y += inv.y; id.y += s.y; n = float3(0, 0, -s.y); }
        }
        return false;
    }
    float4 finish(float3 c, float2 uv, float2 px, constant U& u) {
        float2 v = uv - 0.5; c *= 1 - 0.55 * dot(v, v); c = c / (1 + max(0.0, max(c.r, max(c.g, c.b)) - 0.85) * 0.55);
        c += (h2(px + fract(u.time) * 91) - 0.5) / 160; if (u.c1.w > 0) { float l = dot(c, float3(0.3, 0.55, 0.15)); float3 k = l < 0.5 ? mix(u.c3.rgb * 0.06, u.c1.rgb, l * 2) : mix(u.c1.rgb, mix(u.c2.rgb, float3(1), 0.35), l * 2 - 1); c = mix(c, k, u.c1.w); }
        return float4(saturate(c), 1);
    }

    """
}
