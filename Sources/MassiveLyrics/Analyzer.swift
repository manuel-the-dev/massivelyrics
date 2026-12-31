import Accelerate
import Foundation

/// Was die Musik gerade tut. Alle Werte 0…1, an die Lautstärke des Songs angepasst.
struct Sound {
    var level: Float = 0, bass: Float = 0, mid: Float = 0, high: Float = 0
    var bands = [Float](repeating: 0, count: 32)
    var follow: Float = 0       // frei wählbarer Klangbereich
}
struct Hit { var time: Double; var power: Float; var a: Float; var b: Float }

/// Klangbereiche einer Szene: worauf sie stufenlos folgt und welcher Bereich Schläge auslöst.
struct Ranges: Codable, Equatable { var followLow = 30.0, followHigh = 160.0, hitLow = 30.0, hitHigh = 160.0, strength = 1.0 }

final class Analyzer {
    private let n = 1024, rate = 16000.0
    private let fft: vDSP.FFT<DSPSplitComplex>
    private let window: [Float]
    private var ring: [Float] = [], history: [(Double, Sound)] = [], gain: Float = 0.02
    private var fluxMean: Float = 0, lastHit = 0.0, lastEnergy: Float = 0, smooth = Sound()
    private(set) var hits: [Hit] = []
    private let lock = NSLock()
    var ranges = Ranges()
    private var seed: UInt64 = 88172645463325252

    init() {
        fft = vDSP.FFT(log2n: 10, radix: .radix2, ofType: DSPSplitComplex.self)!
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: 1024, isHalfWindow: false)
    }

    private func random() -> Float { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return Float(seed % 10000) / 10000 }

    /// time: Rechnerzeit des ersten Werts
    func feed(_ x: [Float], _ time: Double) {
        ring += x
        if ring.count > n * 3 { ring.removeFirst(ring.count - n * 3) }
        guard ring.count >= n else { return }
        let now = time + Double(x.count) / rate - 0.012
        let frame = vDSP.multiply(Array(ring.suffix(n)), window)
        var re = [Float](repeating: 0, count: n / 2), im = re, mag = re
        re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in
            var z = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
            frame.withUnsafeBytes { vDSP_ctoz($0.bindMemory(to: DSPComplex.self).baseAddress!, 2, &z, 1, vDSP_Length(n / 2)) }
            fft.forward(input: z, output: &z)
            vDSP_zvabs(&z, 1, &mag, 1, vDSP_Length(n / 2))
        } }
        func energy(_ lo: Double, _ hi: Double) -> Float {
            let a = max(1, Int(lo / rate * Double(n))), b = min(n / 2 - 1, max(a, Int(hi / rate * Double(n))))
            var s: Float = 0; for k in a...b { s += mag[k] * mag[k] }
            return sqrt(s) / Float(n)
        }
        let total = energy(30, 8000)
        gain = max(0.004, total > gain ? gain + (total - gain) * 0.08 : gain * 0.9994)
        let r = ranges, f = { (v: Float, k: Float) in min(1, v / (self.gain * k)) }
        var s = Sound(level: f(total, 1.1), bass: f(energy(30, 150), 0.95), mid: f(energy(300, 2000), 0.55), high: f(energy(3000, 8000), 0.2))
        s.follow = f(energy(r.followLow, r.followHigh), r.followHigh < 400 ? 0.95 : r.followLow > 2500 ? 0.2 : 0.7)
        for k in 0..<32 { let lo = 40 * pow(180, Double(k) / 32); s.bands[k] = f(energy(lo, lo * 1.18), 0.45 / (1 + Float(k) * 0.12)) }
        // Schnell rauf, langsam runter
        let up: Float = 0.75, down: Float = 0.10
        func glide(_ o: Float, _ v: Float) -> Float { o + (v - o) * (v > o ? up : down) }
        smooth.level = glide(smooth.level, s.level); smooth.bass = glide(smooth.bass, s.bass); smooth.mid = glide(smooth.mid, s.mid)
        smooth.high = glide(smooth.high, s.high); smooth.follow = glide(smooth.follow, s.follow)
        for k in 0..<32 { smooth.bands[k] = glide(smooth.bands[k], s.bands[k]) }
        // Schlag: plötzlicher Anstieg im gewählten Bereich
        let e = energy(r.hitLow, r.hitHigh) / gain, flux = max(0, e - lastEnergy)
        lastEnergy = max(e, lastEnergy * 0.86)
        lock.lock()
        if flux > max(0.13, fluxMean * 2.6), now - lastHit > 0.16, total > 0.0006 {
            lastHit = now
            hits.append(Hit(time: now, power: min(1, 0.45 + flux), a: random(), b: random()))
            if hits.count > 24 { hits.removeFirst(hits.count - 24) }
        }
        fluxMean += (flux - fluxMean) * 0.04
        history.append((now, smooth)); if history.count > 400 { history.removeFirst(100) }
        lock.unlock()
    }

    /// Zustand zu einem Zeitpunkt; ohne Ton klingt alles aus.
    func state(at t: Double) -> (Sound, [Hit]) {
        lock.lock(); defer { lock.unlock() }
        var s = Sound()
        if let h = history.last(where: { $0.0 <= t }) {
            s = h.1
            let k = Float(exp(-max(0, t - h.0 - 0.05) / 0.35))
            if k < 1 { s.level *= k; s.bass *= k; s.mid *= k; s.high *= k; s.follow *= k; s.bands = s.bands.map { $0 * k } }
        }
        return (s, hits.filter { $0.time <= t && t - $0.time < 8 }.suffix(8).reversed())
    }
}
