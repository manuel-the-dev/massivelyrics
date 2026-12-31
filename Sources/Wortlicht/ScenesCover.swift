/// Szenen aus dem Cover des laufenden Songs
extension SceneCode {
    static let partCover = """
    constexpr sampler cm(filter::linear, mip_filter::linear, address::mirrored_repeat);
    /// Cover füllt die Breite; soft: 0 scharf, höher weicher (Mittel über kleine Stufen des Bildes)
    float3 cov(T tex, float2 p, float soft) {
        float2 q = float2(p.x, -p.y) * 0.5 + 0.5; if (soft <= 0) return tex.sample(cm, q).rgb;
        float lod = max(0.0, log2(float(tex.get_width()) * soft * 0.35)); float3 s = 0; float w = 0;
        for (int i = 0; i < 24; i++) { float r = sqrt((i + 0.5) / 24.0), a = i * 2.39996, k = exp(-r * r * 2.0); s += k * tex.sample(cm, q + soft * r * float2(cos(a), sin(a)), level(lod)).rgb; w += k; }
        return s / w;
    }
    float3 vivid(float3 c, float k) { float g = dot(c, float3(0.3, 0.59, 0.11)); return max(0.0, g + (c - g) * k); }

    float3 sc_coverblur(float2 p, constant U& u, T tex) {
        float F = follow(u), B = pulse(u, 0.35), t = u.time * 0.12 + u.travel * 0.10;
        float2 q = p / (1.95 + 0.10 * B + 0.12 * F);
        q += 0.10 * float2(sin(q.y * 2.6 + t * 2.0), cos(q.x * 2.2 - t * 1.7)) + 0.05 * float2(sin(t), cos(t * 0.8));
        float3 c = vivid(cov(tex, rot(q, 0.12 * sin(t * 0.6)), 0.20), 1.25);
        c *= 0.62 + 0.22 * F + 0.30 * B; return c * (1 - 0.38 * smoothstep(0.5, 2.1, length(p)));
    }

    float3 sc_coverpuls(float2 p, constant U& u, T tex) {
        float F = follow(u), B = pulse(u, 0.22), t = u.time; float3 c = vivid(cov(tex, p / (1.9 + 0.12 * B) + 0.04 * float2(sin(t * 0.2), cos(t * 0.17)), 0.22), 1.2) * (0.34 + 0.12 * F + 0.16 * B);
        float s = 0.62 + 0.02 * F + 0.05 * B; float2 q = rot(p, 0.02 * sin(t * 0.5)), d = abs(q) - s + 0.05; float e = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 0.05;
        float a = atan2(q.x, q.y) / 3.14159; int b = clamp(int(abs(a) * 31), 0, 31); float l = u.bands[b] * u.strength;
        c *= 1 - 0.55 * exp(-max(e, 0.0) * 7);
        float3 glow = vivid(cov(tex, normalize(q + 1e-4) * 0.75, 0.16), 1.5) + 0.06; c += glow * exp(-max(e, 0.0) * (9 - 5 * l)) * (0.25 + 0.9 * l + 0.5 * B) * step(0.0, e);
        float w = 1.5 * fwidth(e); float2 k = q / s; float sp = 0.006 * B; float3 im = float3(cov(tex, k + float2(sp, 0), 0).r, cov(tex, k, 0).g, cov(tex, k - float2(sp, 0), 0).b);
        return mix(c, im * (0.80 + 0.25 * B), smoothstep(w, -w, e));
    }

    float3 sc_coverwelle(float2 p, constant U& u, T tex) {
        float F = follow(u), t = u.time; float2 g = 0; float hl = 0;
        for (int i = 0; i < 4; i++) { float4 h = u.hits[i]; if (h.w <= 0) continue; float2 o = (h.yz - 0.5) * float2(2.4, 1.4), v = p - o; float r = length(v) + 1e-4, x = r - h.x * 1.5, k = h.w * u.strength * exp(-h.x * 1.3) * exp(-x * x * 26); g += v / r * sin(x * 20) * k; hl += k * cos(x * 20); }
        g += 0.22 * (0.4 + F) * float2(sin(p.y * 5 + t * 0.9) + sin(p.y * 9 - t * 1.3) * 0.4, cos(p.x * 4 - t * 0.8) + 0.4 * cos(p.x * 8 + t));
        float2 q = p / (1.85 + 0.05 * sin(t * 0.13)) + 0.05 * g; float3 c = vivid(cov(tex, q, 0.018), 1.1);
        return (c * (0.60 + 0.15 * F) + max(0.0, hl) * 0.16) * (1 - 0.4 * smoothstep(0.6, 2.1, length(p)));
    }

    """
}
