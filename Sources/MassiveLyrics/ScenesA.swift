/// Fahrten und Natur
extension SceneCode {
    static let part1 = """
    float4 pic(T t, float2 p, float2 c, float h) { float2 q = (p - c) / h; float2 uv = float2(q.x * 9 / 16 + 0.5, 0.5 - q.y); return any(uv < 0) || any(uv > 1) ? float4(0) : t.sample(sm, uv); }
    float flame(float2 p, float t, float h) {   // p.y 0 = Boden, h = Höhe
        float2 q = float2(p.x * 3.2 + 0.5 * (vn(float2(p.y * 3 - t * 2.2, t)) - 0.5) * p.y * 6, p.y * 2.2 - t * 2.6);
        float n = fbm(q); return smoothstep(0.0, 0.46, n - 0.10 - p.y / max(h, 0.01) * 0.62) * smoothstep(-0.12, 0.05, p.y);
    }
    float3 fire(float f) { return float3(1.9, 0.62, 0.10) * f + float3(1.2, 1.0, 0.45) * f * f * f; }

    float3 sc_burnout(float2 p, constant U& u, T tex) {
        float t = u.time, g = -0.42, F = follow(u), B = pulse(u, 0.28), dr = max(F * 0.7, B);
        float2 q = p; bool wet = p.y < g; if (wet) { q.y = 2 * g - p.y; q.x += (vn(float2(p.x * 14, p.y * 60)) - 0.5) * 0.03; }
        float3 c = mix(float3(0.015, 0.05, 0.065), float3(0.045, 0.13, 0.17), smoothstep(-0.6, 0.9, q.y)) * (0.75 + 0.25 * sin(q.x * 34 + sin(q.x * 9) * 2));
        float side = abs(q.x), dr_ = t * 0.10 + u.travel * 0.10; float2 s = float2(q.x * 1.1 - dr_, q.y * 1.3 - t * 0.05), s2 = float2(q.x * 1.1 + dr_ + 9, s.y); float sm1 = mix(fbm(s2 * 1.5 + fbm3(s2 * 1.1 + 4) * 1.6), fbm(s * 1.5 + fbm3(s * 1.1 + 4) * 1.6), smoothstep(-0.35, 0.35, q.x));
        float top_ = 0.42 + 0.35 * smoothstep(0.2, 1.4, side) + 0.55 * (fbm(float2(q.x * 1.5 + t * 0.03, q.y * 1.2 + 3)) - 0.5); float cloud = smoothstep(0.10, -0.16, q.y - top_) * (0.78 + 0.22 * smoothstep(0.22, 0.60, sm1));
        float red = exp(-pow(length((q - float2(0, -0.12)) * float2(0.75, 1.35)), 2.0) * 3.0) * (0.45 + 1.3 * dr) * smoothstep(0.62, 0.05, q.y);
        c = mix(c, mix(float3(0.21, 0.27, 0.31), float3(0.56, 0.60, 0.63), smoothstep(0.25, 0.75, sm1 + 0.25 * (q.y - top_ + 0.5))), cloud * 0.94); c += float3(0.85, 0.05, 0.035) * red * (0.12 + cloud * 0.9);
        float4 a = pic(tex, q, float2(0, 0.035), 1.38);
        float lamp = smoothstep(0.10, 0.4, a.r - max(a.g, a.b) * 1.25) * smoothstep(0.02, -0.08, q.y);
        float3 body = a.rgb * float3(0.42, 0.5, 0.55) * 0.75 + float3(1.7, 0.06, 0.03) * lamp * (0.45 + 2.2 * dr);
        c = mix(c, body, a.a); c += float3(0.9, 0.05, 0.02) * (0.15 + dr) * exp(-pow(q.y + 0.16, 2.0) * 130) * smoothstep(0.62, 0.1, side) * 0.55;
        if (wet) { float d = g - p.y; float streak = exp(-pow(abs(abs(p.x) - 0.33) * 13, 2.0)) * exp(-d * 2.6); c = c * (0.36 * exp(-d * 1.4)) + float3(1.3, 0.04, 0.03) * streak * (0.18 + dr * 0.9) * (0.6 + 0.4 * vn(float2(p.x * 40, p.y * 30))); c += float3(0.016, 0.034, 0.045); }
        return c;
    }

    float3 sc_brand(float2 p, constant U& u, T tex) {
        float t = u.time, F = follow(u), g = -0.47; float bolt = 0; float2 bc = 0;
        for (int i = 0; i < 3; i++) if (u.hits[i].w > 0.62) { float b = exp(-u.hits[i].x * 5) * (0.6 + 0.4 * sin(u.hits[i].x * 60)); if (b > bolt) { bolt = b; bc = float2(u.hits[i].y * 2 - 1.3, 0.35 + u.hits[i].z * 0.4); } }
        float n = fbm(float2(p.x * 0.8 + t * 0.012, p.y * 2.4) + 2), n2 = fbm(float2(p.x * 1.6 + t * 0.02, p.y * 4) + 9);
        float3 sky = mix(float3(0.020, 0.095, 0.12), float3(0.05, 0.21, 0.24), n * 0.8 + 0.25 * smoothstep(0.7, -0.4, p.y)) * (0.75 + 0.5 * n2);
        sky += float3(0.35, 0.5, 0.55) * bolt * exp(-length((p - bc) * float2(1, 1.7)) * 2.4) * (0.4 + n2) * u.strength;
        { float2 v = p - float2(-0.42, 0.34); float wv = fbm(p * 1.3 + float2(t * 0.02, 4)), bl = fbm(float2(p.x * 1.4, p.y * 1.9) + wv * 1.6 + float2(-t * 0.015, t * 0.01)); float co = smoothstep(1.35, 0.15, length(v * float2(0.95, 1.75)) + 0.9 * (0.5 - bl)); float fl_ = 0.40 + 0.45 * F + 1.0 * bolt; sky = mix(sky, float3(0.34, 0.42, 0.50) * (0.45 + 1.15 * bl), co * (0.55 + 0.35 * F)); float2 lc = float2(-0.32 + 0.24 * sin(floor(t * 1.3) * 7.1), 0.20 + 0.06 * sin(floor(t * 1.3) * 3.7)), e = p - lc; sky += float3(0.72, 0.80, 0.95) * exp(-length(e * float2(1, 1.2)) * 5.5) * fl_ * (0.5 + bl); float zz = e.x - 0.10 * (vn(float2(e.y * 14, floor(t * 1.3))) - 0.5) - 0.04 * (vn(float2(e.y * 46, floor(t * 1.3) + 3)) - 0.5), hz_ = e.y + 0.02 - 0.09 * (vn(float2(e.x * 16, floor(t * 1.3) + 9)) - 0.5); sky += float3(0.95, 0.97, 1.1) * (exp(-abs(zz) * 230) * smoothstep(0.13, 0.05, abs(e.y)) + exp(-abs(hz_) * 260) * smoothstep(0.13, 0.03, abs(e.x + 0.05)) * 0.7) * saturate(0.25 + F + bolt); }
        sky = mix(sky, float3(0.12, 0.21, 0.24), 0.75 * exp(-abs(p.y - g) * 10));
        float2 car = float2(0.56, -0.49), f = p - car;
        float smoke = fbm(float2(f.x * 1.6 - (f.y) * 1.3, f.y * 1.4 - t * 0.35)) * smoothstep(0.45, -0.25, abs(f.x - 0.62 * f.y - 0.05) - f.y * 0.20) * smoothstep(0.0, 0.5, f.y);
        float3 c = mix(sky, float3(0.008, 0.012, 0.014), smoothstep(0.14, 0.50, smoke) * 0.85);
        float gl = exp(-length((p - car + float2(0.05, 0.05)) * float2(1, 1.6)) * 2.6) * (0.6 + F);
        if (p.y < g + 0.02 * vn(float2(p.x * 30, 1))) { float d = g - p.y; float gr = vn(float2(p.x * 90 / (1 + d * 2), p.y * 26)) * 0.6 + 0.4 * vn(float2(p.x * 200, p.y * 60)); float gb = 0; for (int i = 0; i < 4; i++) { float sc = 170 - i * 28; float2 q = float2(p.x * sc + p.y * sc * (0.15 + 0.13 * i) + 0.6 * sin(t * 1.3 + p.x * 5 + i), p.y * sc * 0.20 + i * 7); gb = max(gb, pow(vn(q), 3.0) * (0.5 + 0.15 * i)); } gr = 0.18 + 0.20 * gr + 0.62 * gb; c = mix(float3(0.10, 0.17, 0.19), float3(0.115, 0.125, 0.100), smoothstep(0.0, 0.16, d)) * (0.35 + 1.3 * gr) + float3(0.62, 0.24, 0.05) * gl * gr * 0.40;
            c += float3(1.2, 0.12, 0.04) * exp(-pow((p.x - 1.10) * 3.6, 2.0)) * smoothstep(0.30, 0.37, d) * smoothstep(0.35, 0.65, vn(float2(p.x * 5, p.y * 26 + t * 0.5))) * (0.45 + 0.4 * F); }
        float h = 0.62 + 0.5 * F + 0.25 * pulse(u, 0.25);
        float back = flame(float2(f.x * 2.0 - f.y * 0.9 + 0.03, f.y * 1.5 - 0.16), t, h * 1.15) * smoothstep(0.34, 0.16, abs(f.x + 0.06 - f.y * 0.42)); back *= 0.45 + 0.9 * smoothstep(0.25, 0.7, fbm(float2(f.x * 9 - f.y * 5, f.y * 7 - t * 4)));
        c += fire(back) * 1.35;
        float4 a = pic(tex, p, car + float2(0, 0.075), 1.08);
        float lamp = smoothstep(0.1, 0.35, a.r - max(a.g, a.b) * 1.3); float3 body = a.rgb * 0.16 + a.rgb * float3(1.1, 0.4, 0.08) * (0.35 + 0.5 * F) * vn(float2(t * 9, p.x * 4)) + float3(1.6, 0.14, 0.05) * lamp * 0.9;
        { float2 cb = (f - float2(-0.02, 0.165)) / float2(0.30, 0.075); float in_ = smoothstep(1.0, 0.6, length(cb)) * smoothstep(0.16, 0.05, dot(a.rgb, float3(0.33))); body += fire(0.45 + 0.6 * fbm(float2(f.x * 9, f.y * 9 - t * 2.5))) * in_ * (0.65 + 0.4 * F); }
        c = mix(c, body, a.a);
        float front = flame(float2(f.x * 1.5 + 0.2, f.y + 0.07), t * 1.15 + 5, h * 0.36) * smoothstep(0.17, 0.02, abs(f.x + 0.14)) * smoothstep(0.30, 0.62, fbm(float2(f.x * 11, f.y * 9 - t * 3))); c += fire(front) * 0.9;
        c += float3(1, 0.4, 0.1) * gl * 0.10; return c;
    }

    float road(float z) { return 3.2 * sin(z * 0.055) + 1.6 * sin(z * 0.021 + 1); }
    struct PaperCity { float t; float operator()(float2 id) const { float2 b = floor(id / 6); float2 m = (b + 0.5) * 6; float d = abs(m.x - road(m.y)); float2 e = id - b * 6; if (abs(id.x + 0.5 - road(id.y)) < 3.2 || (e.x < 1 && h2(b + 7) > 0.3) || (e.y < 1 && h2(b + 17) > 0.5)) return 0; float h = 4 + 11 * pow(h2(b), 0.8); return d < 9 ? min(h, 9.6 + h2(b + 5) * 2.5) : h; } };
    float3 sc_hochbahn(float2 p, constant U& u, T tex) {
        float z0 = u.travel * 5 + u.time * 2.2, H = 8.2; float3 ro = float3(road(z0) * 0.9, H + 4.5, z0), ta = float3(road(z0 + 15), H - 0.6, z0 + 15), rd = ray(p, ro, ta, 1.75);
        float3 fog = mix(float3(0.95, 0.86, 0.64), float3(0.92, 0.82, 0.58), smoothstep(0.1, 0.9, p.y)) * (1.08 + 0.04 * vn(p * 7)); float3 c = fog;
        float t = 1e4, tt = 0; float3 n; float2 id; PaperCity f;
        if (columns(ro, rd, 15.2, 130, f, tt, n, id)) { t = tt; float3 h = ro + rd * t; float2 b = floor(id / 6); float k = h2(b + 3);
            float3 wall = k > 0.86 ? float3(0.86, 0.26, 0.06) : k > 0.62 ? float3(0.015, 0.055, 0.22) : float3(0.010, 0.105, 0.38);
            float3 col = n.y > 0.5 ? (h.y < 0.1 ? float3(0.03, 0.05, 0.14) : k > 0.86 ? float3(0.9, 0.4, 0.14) : float3(1.02, 0.90, 0.64)) : wall * (abs(n.x) > 0.5 ? 1.0 : 0.62);
            if (n.y < 0.5) { float2 w = float2(abs(n.x) > 0.5 ? h.z : h.x, h.y) * 1.1; float2 wi = floor(w), wf = fract(w) - 0.5; if (h2(wi + b * 3) > 0.93 - 0.15 * follow(u)) col = mix(col, float3(1.0, 0.78, 0.32) * (1 + 0.6 * pulse(u, 0.3)), step(abs(wf.x) + abs(wf.y) * 0.7, 0.2)); col *= 0.75 + 0.25 * smoothstep(0, 9, h.y); }
            col *= 0.93 + 0.12 * vn(h.xz * 9 + h.y * 7); c = mix(fog, col, exp(-max(0.0, t - 18) * 0.026)); }
        float tr = (H - ro.y) / rd.y; if (tr > 0 && tr < t + 4) { float3 h = ro + rd * tr; float d = h.x - road(h.z), a = abs(d);
            if (a < 2.0) { float3 col = mix(float3(0.29, 0.34, 0.50), float3(0.66, 0.58, 0.60), smoothstep(5, 30, tr)); col *= 0.9 + 0.1 * vn(float2(d * 8, h.z * 0.6)); if (a > 1.62) col = float3(0.93, 0.80, 0.56); if (a > 1.62) col = mix(col, float3(0.05, 0.08, 0.22), step(a, 1.74)); if (a > 1.28 && a < 1.32) col = float3(0.95, 0.42, 0.12) * (0.7 + 1.2 * pulse(u, 0.3)); if (a > 1.9) col = float3(0.35, 0.25, 0.2); c = mix(fog, col, exp(-max(0.0, tr - 8) * 0.026)); } }
        float3 fw = normalize(ta - ro), rt = normalize(cross(float3(0, 1, 0), fw)), up = cross(fw, rt), cp = float3(road(z0 + 9.2), H + 0.55, z0 + 9.2) - ro; float dz = dot(cp, fw); float2 sc = float2(dot(cp, rt), dot(cp, up)) / dz * 1.75;
        float2 q = p - sc; c *= 1 - 0.5 * exp(-pow(length((q + float2(0, 0.115)) * float2(5.5, 16)), 2.0));
        float4 a = pic(tex, rot(q, -0.05 * cos(z0 * 0.055)), 0, 0.58); float lum = dot(a.rgb, float3(0.4)); float3 body = mix(float3(0.30, 0.20, 0.12), float3(0.98, 0.84, 0.56), smoothstep(0.0, 0.32, lum)) + float3(1.2, 0.1, 0.05) * smoothstep(0.1, 0.3, a.r - max(a.g, a.b) * 1.3) * (0.4 + pulse(u, 0.3));
        return mix(c, body, a.a);
    }

    // Pferd im Galopp mit Reiter, Blick nach links; Beine laufen mit der Phase
    float leg(float2 p, float2 hip, float ph, float s) { float a = 0.95 * sin(ph), k = s * (0.5 + 0.75 * saturate(cos(ph))); float2 kn = hip + 0.058 * float2(sin(a), -cos(a)); float2 hf = kn + 0.062 * float2(sin(a + k), -cos(a + k)); return min(seg(p, hip, kn) - 0.0115, min(seg(p, kn, hf) - 0.0062, seg(p, hf, hf + float2(-0.008, -0.004)) - 0.007)); }
    float smin2(float a, float b, float k) { float h = saturate(0.5 + 0.5 * (b - a) / k); return mix(b, a, h) - k * h * (1 - h); }
    float horse(float2 p, float g) {
        p *= 0.60; float nod = 0.010 * sin(g * 0.5 + 0.8); float d = seg(p, float2(-0.062, 0.004), float2(0.072, 0.002)) - 0.033; d = smin2(d, length((p - float2(0.075, 0.004)) * float2(1, 0.95)) - 0.040, 0.02);
        d = smin2(d, seg(p, float2(-0.075, 0.015), float2(-0.128, 0.068 + nod)) - 0.019, 0.022); d = smin2(d, seg(p, float2(-0.130, 0.072 + nod), float2(-0.172, 0.046 + nod)) - 0.0115, 0.010); d = min(d, seg(p, float2(-0.126, 0.082 + nod), float2(-0.122, 0.099 + nod)) - 0.004);
        d = min(d, min(leg(p, float2(-0.070, -0.012), g * 0.5, 1), leg(p, float2(-0.058, -0.012), g * 0.5 - 0.7, 1))); d = min(d, min(leg(p, float2(0.082, -0.010), g * 0.5 + 2.3, -0.9), leg(p, float2(0.070, -0.012), g * 0.5 + 1.7, -0.9)));
        d = min(d, seg(p, float2(0.108, 0.022), float2(0.165, 0.012 + 0.012 * sin(g * 0.5 + p.x * 30))) - 0.008);
        d = min(d, seg(p, float2(0.010, 0.040), float2(-0.018, 0.094)) - 0.0145); d = min(d, length(p - float2(-0.030, 0.122)) - 0.0145); d = min(d, seg(p, float2(-0.018, 0.090), float2(-0.070, 0.062)) - 0.006); return min(d, min(seg(p, float2(0.008, 0.040), float2(-0.022, 0.006)) - 0.010, seg(p, float2(-0.022, 0.006), float2(-0.008, -0.036)) - 0.007)); }
    float3 sc_reiter(float2 p, constant U& u, T tex) {
        float t = u.time, F = follow(u), run = t * 1.3 + u.travel * 0.5; float ridge = 0.52 + 0.09 * p.x + 0.10 * (vn(float2(p.x * 0.7 - run * 0.02, 3)) - 0.5) + 0.004 * vn(float2(p.x * 26 - run * 0.7, 1));
        float n = fbm(float2(p.x * 0.8 + t * 0.02, p.y * 3.2)); float3 c = mix(float3(0.02, 0.13, 0.17), float3(0.12, 0.36, 0.42), n) * (0.55 + 0.75 * n);
        float2 o = float2(-0.05, -0.085), q = p - o; float gait = run * 9; float G = -0.30, glow = exp(-length((p - float2(0.0, G)) * float2(1.1, 4.5)) * 2.2) * (0.35 + 0.9 * F);
        if (p.y < ridge) { float gr = vn(float2((p.x - run * 0.8 * (1 + (ridge - p.y))) * 34, p.y * 60)); c = float3(0.010, 0.020, 0.019) * (0.6 + 0.9 * gr) * (0.6 + 0.6 * vn(float2(p.x * 3 - run, p.y * 7))) + float3(0.7, 0.20, 0.04) * glow * smoothstep(0.02, -0.05, p.y - G - 0.05) * (0.3 + gr); }
        q.y -= 0.022 * abs(sin(gait * 0.5)); float2 r = rot(q, 0.05 * sin(gait * 0.5) + 0.06);
        float2 b = r;
        // Feuerschweif nach rechts
        const float2 so[5] = { float2(0.10, -0.01), float2(0.02, -0.13), float2(-0.14, 0.10), float2(-0.10, -0.15), float2(0.06, 0.04) }; const float sl[5] = { 0.36, 0.05, 0.22, 0.10, 0.44 }, sz[5] = { 0.62, 0.36, 0.30, 0.24, 0.50 };
        for (int i = 0; i < 5; i++) { float2 s = q - so[i]; s.y -= s.x * sl[i]; float len = sz[i] * (0.7 + 0.8 * F + 0.5 * pulse(u, 0.2));
            float w = fbm(float2(s.x * 7 - t * 7, s.y * 16 + i * 9)); float fl = smoothstep(0.0, 0.42, w + 0.20 - s.x / len * 0.72 - abs(s.y) * (i == 0 || i == 4 ? max(5.2 - 4 * s.x, 3.0) : 8.5)) * smoothstep(-0.06, 0.03, s.x) * smoothstep(1.0, 0.8, s.x); c += fire(fl) * 1.15 + float3(0.7, 0.75, 0.75) * pow(fl, 3.0); }
        for (int i = 0; i < 7; i++) { float k = fract(h1(i + 3) + run * 0.16), x = 0.30 + k * 1.5, h = 0.05 * (1 - k) * (0.6 + h1(i + 9)) * (0.6 + F); c += fire(flame(float2((p.x - x) * 4, (p.y - G) * 1.0), t + i, h * 1.6) * smoothstep(0.035, 0.0, abs(p.x - x)) * (1 - k)); }
        float a = smoothstep(0.004, -0.003, horse(r, gait));
        float in = fbm(float2(b.x * 16 - t * 5, b.y * 16)); c = mix(c, mix(float3(0.22, 0.17, 0.15), float3(2.0, 1.60, 1.15), smoothstep(0.36, 0.60, in + 0.10 * F)), a); return c;
    }

    float jetD(float3 p) {
        float x = p.x, r = 0.15 * smoothstep(1.25, 0.2, x) * (0.72 + 0.28 * smoothstep(-1.1, 0.0, x)) + 0.004;
        float d = length(float2(p.y * 1.35, p.z * 0.85)) - r; d = max(d * 0.8, abs(x) - 1.2);
        d = min(d, (length((p - float3(0.42, 0.11, 0)) * float3(0.45, 1.3, 1.25)) - 0.105) * 0.7);
        float z = abs(p.z), sweep = x + z * 0.85; float wing = max(max(sweep - 0.32, -(x + z * 0.12) - 0.58), z - 0.78); d = min(d, max(wing * 0.7, abs(p.y + 0.02) - 0.014 * (1.2 - z)));
        float tail = max(max(x + z * 0.8 + 0.42, -x - 1.18 + z * 0.1), z - 0.46); d = min(d, max(tail * 0.7, abs(p.y) - 0.012));
        float3 f = p; f.z = z - 0.16 - (p.y - 0.1) * 0.38; float fin = max(max(x + p.y * 0.8 + 0.42, -x - 1.08), p.y - 0.46); d = min(d, max(max(fin * 0.7, abs(f.z) - 0.012), -p.y));
        return d;
    }
    float3 sc_jet(float2 p, constant U& u, T tex) {
        float t = u.time, F = follow(u), B = pulse(u, 0.5), tr = u.travel * 0.6 + t * 0.35; float hz = -0.08 + 0.03 * p.x;
        float y = p.y - hz; float3 c = mix(mix(float3(0.60, 0.74, 0.84), float3(0.33, 0.46, 0.68), smoothstep(0.0, 0.28, y)), float3(0.25, 0.33, 0.50), smoothstep(0.2, 1.0, y)); c = mix(c, float3(0.95, 0.55, 0.30), exp(-abs(y) * 13) * smoothstep(-0.6, 1.4, p.x) * 0.9);
        float ci = fbm(float2(p.x * 0.9 - tr * 0.15, y * 6 + p.x * 0.6)); c += float3(0.42, 0.45, 0.47) * smoothstep(0.45, 0.95, ci) * smoothstep(0.02, 0.3, y) * 0.28;
        if (y < 0) { float d = 0.28 / (-y + 0.015); float2 g = float2(p.x * d + tr * 2.2, d * 1.4); float n = fbm(g * 0.8), n2 = fbm(g * 0.8 + float2(0.12, 0.2)); float3 cl = mix(float3(0.40, 0.42, 0.47), float3(0.72, 0.70, 0.67), smoothstep(0.25, 0.75, n) + (n - n2) * 0.9); c = mix(cl, mix(c, float3(0.86, 0.66, 0.52), 0.6), exp(y * 7)); }
        float roll = 0.65 * sin(t * 0.31) + 0.25 * sin(t * 0.83) - 0.3, yaw = -0.92 + 0.12 * sin(t * 0.4); float2 q = p - float2(0.06 * sin(t * 0.7), 0.03 * sin(t * 1.1)); q = rot(q, -0.06);
        float3 ro = float3(q * 1.75, -4), rd = float3(0, 0, 1);
        auto turn = [&](float3 v) { v.xz = rot(v.xz, yaw); v.yz = rot(v.yz, roll - 0.45); return v; };
        float3 o = turn(ro), dir = turn(rd); float s = 2.4, d = 1; bool hit = false; if (length(q * float2(0.8, 1.2)) < 1.0) for (int i = 0; i < 70 && s < 6; i++) { d = jetD(o + dir * s); if (d < 0.003) { hit = true; break; } s += d * 0.9; }
        float2 eng = q - float2(-0.72 * cos(yaw), 0.0); float burn = exp(-pow(eng.y * 22, 2.0)) * smoothstep(0.05, -0.02, eng.x) * exp(eng.x * (7 - 4 * F)); c += float3(0.55, 0.65, 1.5) * burn * (0.7 + 1.5 * F) + float3(1.2, 0.8, 1.2) * exp(-length(eng) * 26) * (0.5 + F);
        if (hit) { float3 h = o + dir * s; float2 e = float2(0.004, 0); float3 n = normalize(float3(jetD(h + e.xyy) - d, jetD(h + e.yxy) - d, jetD(h + e.yyx) - d)); float3 l = turn(normalize(float3(0.5, 0.75, -0.45))); float df = max(0.0, dot(n, l)), rim = pow(1 - abs(dot(n, dir)), 3.0);
            c = float3(0.16, 0.175, 0.20) * (0.35 + 1.1 * df) + float3(0.5, 0.45, 0.5) * rim * 0.45 + 0.6 * pow(max(0.0, dot(reflect(dir, n), l)), 24.0); if (length((h - float3(0.44, 0.13, 0)) * float3(0.5, 1, 1.3)) < 0.115 && h.y > 0.09) c = float3(0.03, 0.035, 0.05) + pow(df, 8.0) * 0.6; }
        // Dampfscheibe
        float2 v = rot(q - float2(0.0, 0.0), -0.28 * sin(t * 0.31)); v.x += 0.55 * v.y * v.y; float vap = fbm(float2(v.x * 5 + t * 1.6, v.y * 4 - t * 0.5) + 3); float R_ = 0.40 + 0.12 * max(B, F * 0.7), el = length(float2(v.x * 1.75, v.y)) / R_ + 0.16 * (vap - 0.5); float disc = smoothstep(1.02, 0.80, el) * (0.55 + 0.45 * smoothstep(0.35, 0.95, el)); float trail = smoothstep(0.02, -0.1, q.x) * exp(-pow((q.y - 0.22 - 0.10 * sin(q.x * 5 + t)) * 7, 2.0)) * smoothstep(-0.75, -0.15, q.x);
        float a = saturate(disc * (0.72 + 0.28 * smoothstep(0.2, 0.6, vap)) * (0.55 + 0.6 * max(B, F)) + trail * smoothstep(0.42, 0.8, vap) * (0.35 + F)); return mix(c, float3(1.0, 0.96, 0.91) * (0.7 + 0.45 * vap), a);
    }

    float3 sc_schlucht(float2 p, constant U& u, T tex) {
        float F = follow(u), B = pulse(u, 0.25), z = u.travel * 9 + u.time * 5; float2 sway = float2(0.10 * sin(u.time * 0.5), 0.05 + 0.03 * sin(u.time * 0.7)); float2 q = rot(p - sway, 0.12 * sin(u.time * 0.33)); float3 c = float3(1.0, 1.0, 1.02); float hitd = 1e3;
        for (int k = 0; k < 7; k++) { float R = 0.55 + 0.26 * k; float2 a = abs(q); bool sd = a.x * 0.62 > a.y; float m = sd ? a.x * 0.62 : a.y; float d = R / max(m, 1e-4); float along = d * 1.3 + z * (0.8 + 0.1 * h1(k)); q += 0; float acr = (sd ? q.y : q.x) * d; float lane = floor(acr * (sd ? 4.0 : 2.6)) + k * 31 + (sd ? (q.x > 0 ? 100 : 200) : (q.y > 0 ? 300 : 400)); float len = 3 + 7 * h1(lane); float cell = floor(along / len + h1(lane + 5)); float r = h2(float2(lane, cell));
            if (r > 0.40 + 0.03 * k) { float fr = fract(acr * (sd ? 4.0 : 2.6)), fl = fract(along / len + h1(lane + 5)); if (fr > 0.62 + 0.38 * h1(lane + cell)) continue; float edge = smoothstep(0.0, 0.10, fr) * smoothstep(0, 0.05, fl); float col = h2(float2(cell, lane + 9)); float3 b = col > 0.84 ? float3(0.06, 0.17, 0.48) * (1 + 1.2 * B) : col > 0.70 ? float3(0.20, 0.46, 0.86) * (0.8 + 0.6 * F) : col > 0.62 ? float3(0.16, 0.19, 0.26) : mix(float3(0.46, 0.51, 0.62), float3(0.90, 0.92, 0.95), fract(col * 7)); b = mix(b, float3(0.62, 0.68, 0.80), 0.22 * vn(float2(along * 0.35, acr * 9))); b *= (sd ? 0.88 : q.y > 0 ? 0.80 : 1.02) * (0.55 + 0.45 * edge); b += 0.12 * (1 - edge); c = b; hitd = d; break; } }
        c = mix(float3(0.93, 0.94, 0.97), c, exp(-max(0.0, hitd - 0.6) * 0.20)); if (hitd > 900) c = float3(0.84, 0.85, 0.88); float l = length(q); c += float3(1.0) * exp(-l * 5) * (0.7 + 0.8 * F);
        float2 s = p - float2(0.06 + 0.10 * sin(u.time * 0.5), -0.31 + 0.02 * sin(u.time * 1.9)); c *= 1 - 0.40 * exp(-pow(length((p - float2(0.1, -0.84)) * float2(2.6, 6)), 2.0)); s = rot(s, 0.36 * cos(u.time * 0.5)) / 1.75; float w = 0.05 + 0.17 * smoothstep(0.13, -0.13, s.y); float ship = max(abs(s.x) - w, max(s.y - 0.13 + abs(s.x) * 0.45, -s.y - 0.13 + abs(s.x) * 0.25 + 0.03 * step(abs(s.x), 0.07)));
        for (int i = -1; i < 2; i += 2) { float2 e = s - float2(i * 0.12, -0.12); float bx = abs(e.x - i * e.y * -0.10); if (e.y < 0) c += float3(0.10, 0.30, 1.6) * exp(-bx * 60) * (0.8 + 1.8 * F) + float3(0.7, 0.85, 1.2) * exp(-bx * 240); }
        if (ship < 0) { float fac = abs(s.x) < 0.045 ? 0.9 : s.x > 0 ? 0.45 : 0.65; c = float3(0.11, 0.115, 0.135) * fac * (1 + 1.6 * smoothstep(-0.1, 0.13, s.y)); c *= 0.85 + 0.15 * step(0.1, fract(s.y * 18 + abs(s.x) * 8)); c += float3(0.3) * smoothstep(-0.006, 0.0, ship); for (int i = -1; i < 2; i += 2) c += float3(0.3, 0.7, 2.0) * exp(-length(s - float2(i * 0.12, -0.105)) * 45) * (1 + F); }
        return c;
    }

    float h3(float3 p) { return h2(p.xy + p.z * 17.13 + 0.5); }
    // Papiergasse: Wände aus versetzten Klötzen, daran Häuser mit Dach und Spitze, unten Dächer, dazwischen Brücken
    struct Gasse { float z0;
        float operator()(float3 p, thread float4& m) const {
            float sd = p.x > 0 ? 1 : -1, x = abs(p.x); float3 cs = float3(1, 3.5, 2.7); float2 g = floor(p.yz / cs.yz + float2(sd * 0.37, 0)); float2 l = p.yz - (g + 0.5 - float2(sd * 0.37, 0)) * cs.yz; float3 id = float3(g, sd); float k = h3(id), k2 = h3(id + 11);
            float fr = 3.3 + 1.1 * k; float2 e = cs.yz * 0.5 - abs(l); float d = fr - x; m = float4(0, k, k2, d < -0.03 ? (e.x < e.y ? 2 : 1) : 0); float lim = max(min(e.x, e.y), 0.0) + 0.07;
            if (k2 > 0.22) { float3 q = float3(x - (fr - 0.35), l.x + 0.1, l.y); float hw = 0.58 + 0.20 * h3(id + 5); float b = max(max(abs(q.x) - hw, abs(q.z) - hw - 0.12), abs(q.y) - 0.62); float a = max(abs(q.x), abs(q.z) - 0.12); float r = max((a - (hw + 0.44) + (q.y - 0.62) * 1.45) * 0.57, 0.62 - q.y), w = max((a - hw - 0.10 - (q.y + 0.62) * 0.95) * 0.72, q.y + 0.62); w = max(w, -q.y - 1.7); if (b < d) { d = b; m = float4(1, k, k2, 0); } if (r < d) { d = r; m = float4(2, k, k2, 0); } if (w < d) { d = w; m = float4(3, k, k2, 0); } }
            else { float3 q = float3(x - (fr - 0.55), l.x - 0.5, l.y); q.y += q.x * 0.35; float a = max(max(abs(q.x) - 0.75, abs(q.z) - 0.8), abs(q.y) - 0.03); if (a < d) { d = a * 0.9; m = float4(4, k, k2, 0); } }
            d = min(d, max(lim, 2.2 - x));
            // Dächer unten
            float2 gf = floor(p.xz / 1.7), lf = p.xz - (gf + 0.5) * 1.7; float kf = h2(gf + 3); float top = -6.6 + 1.6 * kf; float af = max(abs(lf.x), abs(lf.y)); float rf = max((af - 0.78 + (p.y - top) * 0.9) * 0.7, top - p.y), bf = max(af - 0.6, p.y - top); float f = min(min(rf, bf), p.y + 9.0); f = min(f, max(max(0.85 - af, 0.0) + 0.06, p.y + 4.2)); if (f < d) { d = f; m = float4(rf < bf ? 5 : 6, kf, h2(gf + 19), 0); }
            // Brücken
            float zb = floor(p.z / 15), kb = h1(zb + 3); float3 q = float3(p.x, p.y - (kb < 0.55 ? -2.6 + 2.2 * kb : 2.4 + 3.0 * (kb - 0.55)) + 0.045 * p.x * p.x, p.z - (zb + 0.5) * 15); float br = max(abs(q.y) - 0.16, abs(q.z) - 0.55); float po = max(max(abs(fract(q.x * 1.6) - 0.5) / 1.6 - 0.022, abs(abs(q.z) - 0.5) - 0.022), abs(q.y - 0.36) - 0.24); float ra = max(abs(q.y - 0.60) - 0.03, abs(abs(q.z) - 0.5) - 0.03); if (br < d) { d = br; m = float4(7, kb, 0, 0); } float rl = min(po * 0.8, ra); if (rl < d) { d = rl; m = float4(8, kb, 0, 0); }
            return min(d, 7.5 - abs(q.z) + 0.3); } };
    float3 papierFarbe(float k) { return k < 0.30 ? float3(0.56, 0.41, 0.68) : k < 0.52 ? float3(0.17, 0.53, 0.43) : k < 0.90 ? float3(0.98, 0.80, 0.60) : float3(0.92, 0.30, 0.18); }
    float dreieck(float2 p, float2 a, float2 b, float2 c) { float2 e0 = b - a, e1 = c - b, e2 = a - c; float s = sign(e0.x * e2.y - e0.y * e2.x); float3 v = s * float3((p.x - a.x) * e0.y - (p.y - a.y) * e0.x, (p.x - b.x) * e1.y - (p.y - b.y) * e1.x, (p.x - c.x) * e2.y - (p.y - c.y) * e2.x) / float3(length(e0), length(e1), length(e2)); return smoothstep(-0.002, 0.002, min(-v.x, min(-v.y, -v.z)) * -1 > 0 ? min(v.x, min(v.y, v.z)) : max(min(v.x, min(v.y, v.z)), min(-v.x, min(-v.y, -v.z)))); }
    float wellen(float2 g) { float v = 0; for (int j = 1; j >= -1; j--) { float ro = floor(g.y * 2) + j; float2 c = float2(floor(g.x - 0.5 * fmod(abs(ro), 2.0)) + 0.5 + 0.5 * fmod(abs(ro), 2.0), ro * 0.5); float r = length(g - c); if (r < 0.56 && g.y >= c.y - 0.05) v = step(0.45, fract(r * 3.6 + 0.1)); } return v; }
    float3 sc_papier(float2 p, constant U& u, T tex) {
        float z = u.travel * 4 + u.time * 1.6, F = follow(u), B = pulse(u, 0.3), t = u.time; float3 ro = float3(0.35 * sin(z * 0.08), 0.5 * sin(z * 0.05), z), ta = ro + float3(0.25 * sin(z * 0.06), 0.25, 6), rd = ray(rot(p, 0.07 * sin(t * 0.4)), ro, ta, 0.92);
        float gl = exp(-length((p - float2(0, 0.35)) * float2(2.7, 0.85)) * 1.5); float3 fog = mix(float3(0.93, 0.72, 0.52), float3(1.16, 1.06, 0.92), saturate(gl * 1.7)); float3 c = fog; Gasse f; f.z0 = z; float4 m; float s = 0.25 + 0.15 * h2(p * 311), d = 1; bool hit = false;
        for (int i = 0; i < 96 && s < 62; i++) { d = f(ro + rd * s, m); if (d < 0.0016 * s + 0.002) { hit = true; break; } s += d * 0.92; }
        if (hit) { float3 h = ro + rd * s; float4 mm; float2 e = float2(0.004 + 0.001 * s, 0); float3 n = float3(f(h + e.xyy, mm) - f(h - e.xyy, mm), f(h + e.yxy, mm) - f(h - e.yxy, mm), f(h + e.yyx, mm) - f(h - e.yyx, mm)); n = length(n) > 1e-6 ? normalize(n) : -rd; if (m.x < 0.5 && m.w > 1.5) n = float3(0, -sign(rd.y), 0); else if (m.x < 0.5 && m.w > 0.5) n = float3(0, 0, -sign(rd.z)); float ao = saturate(0.35 + 0.65 * f(h + n * 0.45, mm) / 0.45); int mt = int(m.x + 0.5); float3 b; float win = 0;
            if (mt == 0) b = papierFarbe(m.y * 1.0); else if (mt == 1) b = papierFarbe(fract(m.z * 7.3) * 0.6 + 0.36); else if (mt == 2) { float r = fract(m.z * 13.7); b = r < 0.42 ? float3(1.0, 0.90, 0.74) : r < 0.75 ? float3(0.90, 0.25, 0.14) : r < 0.88 ? float3(0.52, 0.34, 0.66) : float3(0.96, 0.70, 0.30); } else if (mt == 3) b = papierFarbe(fract(m.z * 5.1) * 0.7 + 0.28) * 0.92; else if (mt == 4) b = float3(1.0, 0.92, 0.78); else if (mt == 5) b = m.z < 0.45 ? float3(0.82, 0.27, 0.18) : m.z < 0.75 ? float3(0.50, 0.33, 0.62) : m.z < 0.88 ? float3(0.14, 0.44, 0.37) : float3(0.95, 0.84, 0.68); else if (mt == 6) b = papierFarbe(m.z * 0.9) * 0.8; else if (mt == 7) b = float3(0.56, 0.36, 0.70); else b = float3(0.82, 0.24, 0.14);
            if ((mt == 0 || mt == 1 || mt == 6) && abs(n.y) < 0.3) { float2 w = float2(abs(n.x) > abs(n.z) ? h.z : h.x, h.y) * (mt == 1 ? float2(2.1, 1.55) : float2(1.25, 0.95)); float2 wi = floor(w), wf = fract(w) - 0.5; float r = h2(wi + floor(m.y * 91)); if (r > (mt == 1 ? 0.12 : 0.52)) { float bw = mt == 1 ? 0.19 : 0.11; float a = max(abs(wf.x) - bw, max(-wf.y - 0.22, length(float2(wf.x, max(wf.y - 0.10, 0.0))) - bw)); win = step(a, 0.0); float lit = step(0.62 - 0.25 * F, fract(r * 7.7)); b = mix(b, lit > 0.5 ? float3(1.35, 1.08, 0.62) * (0.85 + 0.45 * F + 0.3 * B) : b * float3(0.38, 0.30, 0.32), win); b *= 1 - 0.30 * smoothstep(0.05, 0.0, abs(a - 0.02)) * (1 - win); } }
            float pn = fbm3(float2(h.z + h.x, h.y) * float2(3.1, 5.3)) * 0.6 + 0.4 * vn(float2(h.z - h.x, h.y) * 27); b *= 0.80 + 0.36 * pn; float3 L = normalize(float3(-h.x * 0.25, 0.75, 0.85)); float df = saturate(dot(n, L)), bo = saturate(-n.y); float li = 0.68 + 0.50 * df + 0.20 * saturate(-n.z) + 0.10 * bo; b *= mix(li, 1.0, win * 0.6) * mix(ao, 1.0, 0.45) * float3(1.04, 0.98, 0.93); b += float3(0.16, 0.08, 0.05) * (1 - ao) * 0.6;
            c = mix(fog, b, exp(-max(0.0, s - 2.0) * 0.041)); }
        c += float3(1.0, 0.82, 0.55) * gl * (0.05 + 0.18 * F);
        // Laternen schweben in der Mitte
        for (int i = 0; i < 9; i++) { float k = fract(h1(i) + u.travel * 0.045 + t * 0.018), dz = 34 * (1 - k) + 4; float2 o = float2((h1(i + 5) - 0.5) * 2.6, 1.2 + 6.5 * h1(i + 9) + 0.15 * sin(t + i)) * 0.92 / dz; float2 q = (p - o) * dz / 0.92 / 0.42; if (abs(q.x) > 1.5 || abs(q.y) > 1.9 || (hit && dz > s)) continue; float3 b = float3(-1); if (q.y > -0.6 && q.y < 0.5 && abs(q.x) < 0.62) { float2 wf = float2(fract(q.x * 2.2 + 0.5) - 0.5, q.y); b = abs(wf.x) < 0.24 && wf.y > -0.35 && wf.y < 0.32 ? float3(1.3, 1.0, 0.55) * (0.9 + 0.4 * F) : float3(0.88, 0.68, 0.44) * (q.x < 0 ? 1.05 : 0.85); } if (q.y >= 0.45 && abs(q.x) < 1.05 * (1 - (q.y - 0.45) / 0.75)) b = i % 3 ? float3(0.98, 0.86, 0.66) : float3(0.84, 0.30, 0.17); if (q.y <= -0.6 && abs(q.x) < 0.75 * (1 + (q.y + 0.6) / 0.9)) b = float3(0.80, 0.60, 0.40); if (b.x >= 0) c = mix(fog, b, exp(-dz * 0.045)); }
        // Windräder
        for (int i = 0; i < 5; i++) { float k = fract(h1(i + 40) + u.travel * 0.06 + t * 0.024), dz = 20 * (1 - k) + 1.6; float2 o = float2((i % 2 ? 1 : -1) * (1.55 + 0.4 * h1(i + 41)), (h1(i + 43) - 0.45) * 4.5) * 0.92 / dz, q = (p - o) * dz / 0.92 / 0.30; float r = length(q); if (r > 1) continue; float a = fract((atan2(q.y, q.x) + t * (1.5 + 3 * F) + i) / 1.5708); if (r < 1 - 0.75 * a) c = mix(fog, (a < 0.45 ? 1.05 : 0.8) * (i % 3 == 0 ? float3(0.98, 0.76, 0.36) : i % 3 == 1 ? float3(0.20, 0.62, 0.52) : float3(0.88, 0.30, 0.20)), exp(-dz * 0.04)); }
        // Bänder: vorne Muster, hinten einfarbig, sie drehen sich
        for (int i = 0; i < 12; i++) { float a = -3.32 + 3.62 * (i + 0.5) / 12 + 0.05 * sin(t * 0.7 + i * 2); float2 dir = float2(cos(a), sin(a) * 0.72), q = p - float2(0.03, -0.24); float r = dot(q, dir) / dot(dir, dir); if (r < 0.05 || r > 2.8) continue; float2 nr = normalize(float2(-dir.y, dir.x)); float wv = (0.05 + 0.03 * h1(i)) * r * sin(r * 2.7 - t * 1.7 - u.travel * 1.6 + i * 1.7) + 0.10 * r * r * (h1(i + 60) - 0.5); float d_ = dot(q, nr) - wv; float tw = cos(r * (1.7 + 0.7 * h1(i + 5)) - t * 0.9 - u.travel * 0.5 + i * 2.1); float wd = (0.008 + 0.066 * pow(r, 1.25)) * (0.16 + 0.84 * abs(tw)) * (0.65 + 0.6 * h1(i + 9)); if (abs(d_) > wd) continue; float v = d_ / wd; float un = pow(r, 0.55) * 9 - t * 1.6 - u.travel; float3 dk = float3(0.13, 0.27, 0.78), cy = float3(0.20, 0.76, 0.95), wh = float3(0.95, 0.97, 0.99); float3 b; if (tw < 0) b = i % 3 == 1 ? dk : i == 2 ? wh * 0.96 : cy; else { int k = i % 4; float2 g = float2(un, v * 1.6); b = k == 0 ? mix(dk, wh, wellen(g * float2(0.85, 0.75)) * 0.85) : k == 1 ? mix(cy, wh, step(0.5, fract(un * 1.3 + v * 0.45))) : k == 2 ? mix(cy, wh, step(0.5, fract(un * 1.6 + 0.5 * floor(v * 2.5 + 9))) * 0.9) : mix(dk, wh, wellen(g * float2(0.7, 0.62)) * 0.75); }
            b *= 0.80 + 0.26 * abs(tw) + 0.10 * v; b *= 0.93 + 0.10 * vn(p * 160); b = mix(b, float3(1.0, 0.90, 0.68), smoothstep(0.88, 0.92, abs(v))); c = mix(c, b * (1 + 0.25 * B), smoothstep(1.0, 1.0 - min(0.4, 0.004 / wd), abs(v))); }
        // Kranich aus gefalteten Flächen
        { float2 q = rot(p - float2(0.045, -0.235), 0.08 * sin(t * 0.6)); q.y -= 0.012 * sin(t * 2.2); float w = 0.05 * sin(t * 2.2); const float2 A = float2(0, 0.10), Bt = float2(-0.03, -0.09), Ri = float2(0.11, -0.01), M = float2(0.02, 0.0), N = float2(0.29, 0.27); float2 Lf = float2(-0.25, -0.02 + w), Rf = float2(0.17, -0.055 + w); float3 pa = float3(0.93, 0.80, 0.58) * (0.92 + 0.14 * vn(q * 120)); c = mix(c, pa * 0.86, dreieck(q, float2(0.035, 0.03), float2(0.075, 0.015), N)); c = mix(c, pa * 1.06, dreieck(q, float2(0.035, 0.05), float2(0.05, 0.025), N)); c = mix(c, pa * 0.98, dreieck(q, Lf, float2(-0.02, 0.045), float2(-0.02, -0.03))); c = mix(c, pa * 0.72, dreieck(q, Lf * 0.7, float2(-0.01, -0.01), Bt)); c = mix(c, pa * 0.70, dreieck(q, M, Ri, Bt)); c = mix(c, pa * 1.10, dreieck(q, A, M, Ri)); c = mix(c, pa * 0.88, dreieck(q, A, float2(-0.06, -0.01), M)); c = mix(c, pa * 1.0, dreieck(q, M, float2(-0.06, -0.01), Bt)); c = mix(c, pa * 0.94, dreieck(q, Ri, Rf, float2(0.05, -0.05))); }
        return c;
    }

    float caustic(float2 p, float t) { float s = 0; for (int i = 0; i < 3; i++) { p += 0.45 * float2(sin(p.y * 1.7 + t + i), cos(p.x * 1.6 - t * 0.8 + i * 2)); float2 g = fract(p) - 0.5; float n = vn(p * 1.5 + i * 5 + t * 0.2); s += pow(1 - abs(n * 2 - 1), 9.0); p = rot(p * 1.25, 0.9); } return s; }
    float3 sc_fische(float2 p, constant U& u, T tex) {
        float t = u.time, F = follow(u), B = pulse(u, 0.4); float3 c = float3(0.002, 0.018, 0.034) + float3(0.0, 0.03, 0.045) * exp(-length(p - float2(0.4, 0.6)) * 1.2);
        float2 a = p - float2(0.70, 0.46); float2 U_ = float2(0.55, 0.13), V_ = float2(-0.35, 0.21); float dt = U_.x * V_.y - U_.y * V_.x; float2 e = float2(a.x * V_.y - a.y * V_.x, U_.x * a.y - U_.y * a.x) / dt; float win = max(max(-e.x, e.x - 1), max(-e.y, e.y - 1)) * 0.25; c += float3(0.05, 0.45, 0.5) * exp(-length(max(float2(abs(e.x - 0.5), abs(e.y - 0.5)) - 0.5, 0.0)) * 3.2) * 0.45 * (0.7 + 0.6 * F);
        float down = 0.66 - p.y, ax = 0.80 - down * 0.70, bw = 0.33 + down * 0.02, x = (p.x - ax) / bw; float sh = 0.55 + 0.45 * vn(float2(x * 7 + 3, t * 0.4)) * vn(float2(x * 17, t * 0.7 + 4)) * 2; float beam = smoothstep(1.1, 0.75, abs(x)) * smoothstep(-0.05, 0.1, down) * exp(-down * 0.75); c += float3(0.05, 0.40, 0.45) * beam * sh * (0.50 + 0.6 * F);
        if (win < 0) { float cr = cracks(e * float2(11, 8) + 0.35 * float2(sin(t + e.y * 9), cos(t * 0.8 + e.x * 9))); c = mix(float3(0.13, 0.50, 0.54), float3(0.86, 0.94, 0.90), smoothstep(0.24, 0.04, cr)) * (0.85 + 0.4 * F); c = mix(c, float3(1.0, 0.72, 0.28), smoothstep(0.12, 0.02, cr) * smoothstep(0.35, 0.0, length(e - float2(0.8, 0.8)))); }
        { float2 e2 = float2((a.x - (a.y < 0.13 * a.x / 0.55 ? 0 : 0)), a.y); float lo = a.x > 0 ? a.y - a.x * 0.236 : a.y + a.x * 0.60; if (lo < 0 && lo > -0.055 && a.x > -0.35 && a.x < 0.55) c = float3(0.50, 0.68, 0.68) * (0.75 + 0.35 * vn(e2 * 30)) * (0.8 + 0.3 * F); }
        if (p.y < -0.56) { float d = 0.30 / (-p.y - 0.42); float2 g = float2(p.x * d * 2.2 + 1.3, d * 3.2); float lit = exp(-pow((p.x + 0.12) * 1.05, 2.0)) ; g *= 2.3; g += 0.30 * float2(vn(g * 1.3 + t * 0.25), vn(g * 1.3 - t * 0.2 + 7)) * 2; float cr = cracks(g + 0.12 * sin(t * 0.7 + g.yx * 2)); float ca = exp(-cr * 15) + 0.35 * exp(-cr * 4.5); float lt = exp(-pow((p.x + 0.12) * 1.15, 2.0)); c += (float3(0.02, 0.13, 0.15) * (0.5 + 0.9 * vn(g * 4)) + mix(float3(0.35, 0.85, 0.85), float3(1.0, 0.86, 0.62), vn(g * 0.8)) * ca * (0.45 + 0.6 * F)) * lt * smoothstep(-0.54, -0.64, p.y); }
        for (int i = 0; i < 34; i++) { float k = i, sp = 0.10 + 0.12 * h1(k), dir = h1(k + 50) > 0.5 ? 1 : -1; float ph = t * sp * dir + h1(k + 9) * 6.3 + 0.35 * u.travel * dir * sp; float dw = h1(k + 20) * 0.95 + 0.12; float2 ce = float2(0.72 - dw * 0.50, 0.50 - dw * 0.95) + float2(cos(ph) * (0.16 + 0.42 * h1(k + 30)), 0.10 * sin(ph * 1.7 + k)); ce += normalize(ce - float2(0.2, 0) + 0.001) * B * 0.05; float vx = -sin(ph) * dir; float2 q = rot(p - ce, -0.55 * cos(ph * 1.7 + k) ); float sz = 0.020 + 0.018 * h1(k + 40); if (abs(q.x) > sz * 3) continue; q.x *= vx > 0 ? 1 : -1; q.y += 0.12 * sz * sin(q.x / sz * 3 - t * 14); float squash = 0.35 + 0.65 * abs(vx); q.x /= squash; float body = length(q / float2(sz, sz * 0.42)) - 1, tail = max(abs(q.y) - (-(q.x + sz * 0.8)) * 0.65, max(-(q.x + sz * 1.75), q.x + sz * 0.8)) / sz; float m = smoothstep(0.15, -0.1, min(body, tail)); float li = 0.35 + 0.9 * smoothstep(1.3, 0.4, abs((ce.x - (0.70 - (0.72 - ce.y) * 0.72)) / 0.33)); c = mix(c, mix(mix(float3(0.85, 0.22, 0.03), float3(0.95, 0.52, 0.10), h1(k + 61)), h1(k + 60) > 0.8 ? float3(0.45, 0.65, 0.68) : float3(1.0, 0.78, 0.42), smoothstep(-0.25, 0.35, q.y / sz)) * li, m); }
        for (int i = 0; i < 14; i++) { float2 q = float2(h1(i) * 3 - 1.5, fract(h1(i + 5) + t * 0.012) * 2 - 1); c += float3(0.2, 0.5, 0.5) * exp(-length(p - q) * 300) * 0.6; } return c;
    }

    float3 sc_polarlicht(float2 p, constant U& u, T tex) {
        float t = u.time * 0.25, F = follow(u); float3 c = mix(float3(0.01, 0.03, 0.06), float3(0.005, 0.008, 0.03), p.y); float2 g = floor(p * 170); c += step(0.9975, h2(g)) * 0.7 * smoothstep(-0.2, 0.3, p.y) * (0.6 + 0.4 * sin(u.time * 3 + g.x));
        for (int i = 0; i < 26; i++) { float k = i / 26.0, y = 0.02 + k * 0.55 + 0.26 * (vn(float2(p.x * 0.8 + t * 0.6 + k * 0.6, k * 2 + t)) - 0.5) + 0.06 * sin(p.x * 3 + t * 3 + k * 4); float d = p.y - y; float ray = 0.35 + 0.9 * vn(float2(p.x * 16 + k * 3 + t * 2, k * 5)); float a = d > 0 ? exp(-d * 5.5) : exp(d * 60); float3 col = mix(float3(0.05, 1.0, 0.45), float3(0.55, 0.15, 1.0), saturate(d * 2.4 + k * 0.4)); c += col * a * ray * 0.045 * (0.55 + 1.5 * F + pulse(u, 0.4) * exp(-pow(p.x - sin(k * 6 + u.time), 2.0) * 3)); }
        for (int i = 0; i < 3; i++) { float h = -0.28 - 0.2 * i + 0.34 * fbm(float2(p.x * (0.9 + i * 0.5) + i * 7, 2)) - 0.1; if (p.y < h) c = mix(float3(0.02, 0.07, 0.08), float3(0.003, 0.008, 0.012), (i + 1) / 3.0) * (1 + 0.6 * F * (1 - i * 0.3)) + float3(0.10, 0.22, 0.2) * smoothstep(0.03, 0.0, h - p.y) * (0.3 - 0.08 * i); } return c;
    }

    float3 sc_duenen(float2 p, constant U& u, T tex) {
        float F = follow(u), z = u.travel * 0.5 + u.time * 0.06; float3 c = mix(float3(0.16, 0.02, 0.22), float3(0.01, 0.005, 0.05), smoothstep(-0.1, 1.0, p.y)); float sun = length(p - float2(0, 0.24)) - 0.34; float cut = step(0.35, fract(p.y * 11 - 0.1)) + step(0.3, p.y); c = mix(c, mix(float3(1.3, 0.25, 0.55), float3(1.4, 0.8, 0.3), smoothstep(0.0, 0.6, p.y)), smoothstep(0.004, -0.004, sun) * saturate(cut)); c += float3(0.8, 0.15, 0.5) * exp(-max(sun, 0.0) * 5) * (0.25 + 0.5 * F);
        for (int i = 0; i < 15; i++) { float k = (i + fract(z * 2)) / 15.0, d = k * k, id = floor(z * 2) - i; float y = 0.12 - 1.15 * d + (0.05 + 0.24 * d) * (vn(float2(p.x / (0.25 + d) * 0.6 + id * 3.7, id)) - 0.3) * (1 + 0.5 * F); float e = y - p.y; if (e > 0) { float3 body = mix(float3(0.18, 0.02, 0.24), float3(0.03, 0.01, 0.08), saturate(e * 5 / (0.3 + d))); float3 ln = mix(float3(1.4, 0.2, 0.8), float3(0.1, 0.9, 1.4), h1(id + 40)); c = mix(c, body, smoothstep(0.0, 0.05, k)); c += ln * (exp(-e * 260 / (0.3 + d)) * 1.1 + exp(-e * 30) * 0.22) * (0.35 + 1.1 * F + 0.8 * pulse(u, 0.25)) * smoothstep(0.0, 0.1, k); } } return c;
    }

    float3 sc_ozean(float2 p, constant U& u, T tex) {
        float F = follow(u), t = u.time; float3 c = mix(float3(0.0, 0.02, 0.05), float3(0.0, 0.004, 0.015), saturate(p.y + 0.4));
        for (int i = 0; i < 46; i++) { float k = i / 46.0, d = k * k * 0.94 + 0.03; float y = 0.34 - 1.5 * d; float w = 0.6 + 0.4 / d * 0.2; float x = p.x / d * 0.22; int b = clamp(int(abs(p.x) * 12), 0, 31); float a = (0.02 + 0.32 * d) * ((vn(float2(x * 1.2 + t * 0.25, k * 9 - t * 0.7)) - 0.4) * (0.7 + F) + 0.5 * u.bands[b] * u.strength * exp(-pow((k - 0.45) * 3, 2.0)) * vn(float2(x * 5, i))); y += a + 0.3 * d * rings(float2(x * 0.5, k * 2 - 1), u, 0.8, 0.12, 0.7, 1.2); float e = p.y - y; c = mix(c, float3(0.0, 0.012, 0.03), smoothstep(0.0, -0.012, e) * 0.85); float th = 0.0020 + 0.0035 * d; c += 1.7 * mix(float3(0.05, 0.4, 0.9), float3(0.4, 1.0, 0.95), saturate(a * 5)) * exp(-e * e / (th * th)) * (0.25 + 0.9 * k) * smoothstep(0, 0.08, k); } return c;
    }

    struct Terr { float z; float s; float b; float operator()(float2 id) const { float h = fbm3(id * 0.045 + float2(0, 2)) * 15 - 3; return max(0.4, floor(h * 1.2) / 1.2 * (0.92 + 0.12 * s)) + b * step(0.72, h2(id)) * 0.35; } };
    float3 sc_terrassen(float2 p, constant U& u, T tex) {
        float z = u.travel * 2 + u.time * 0.9; float3 ro = float3(12 * sin(z * 0.012), 25, z), rd = ray(p, ro, ro + float3(0, -13, 18), 1.7); float3 fog = float3(0.98, 0.82, 0.62), c = fog; float t; float3 n; float2 id; Terr f; f.z = z; f.s = follow(u); f.b = pulse(u, 0.3);
        if (columns(ro, rd, 12.5, 100, f, t, n, id)) { float3 h = ro + rd * t; float lv = f(id); float3 grass = mix(float3(0.10, 0.36, 0.16), float3(0.72, 0.74, 0.22), saturate(lv / 9)); grass = mix(grass, float3(0.95, 0.60, 0.16), step(0.80, vn(id * 0.12 + 7))); float3 col = lv < 0.5 ? float3(0.20, 0.55, 0.58) + 0.25 * vn(h.xz * 2 + u.time) : n.y > 0.5 ? grass * (0.85 + 0.3 * h2(id)) : float3(0.42, 0.25, 0.14) * (abs(n.x) > 0.5 ? 1.0 : 0.65); float2 e = abs(fract(h.xz) - 0.5); if (n.y > 0.5) { col *= 1 - 0.25 * smoothstep(0.42, 0.5, max(e.x, e.y)); float sh = max(f(id + float2(1, 0)), f(id + float2(1, -1))) - lv; col *= sh > 0.4 ? 0.62 : 1.08; } col += float3(1, 0.7, 0.2) * f.b * 0.25 * step(0.72, h2(id)); c = mix(fog, col, exp(-max(0.0, t - 18) * 0.014)); } return c;
    }

    """
}
