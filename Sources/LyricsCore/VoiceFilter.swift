import Accelerate
import Foundation

/// Hebt den Gesang hervor: Die Stimme liegt in fast allen Mischungen in der Mitte, vieles andere links und rechts.
public enum VoiceFilter {
    static let n = 1024, hop = 256
    /// links und rechts, 16 kHz. power: wie streng alles ausserhalb der Mitte gedämpft wird
    public static func center(_ l: ArraySlice<Float>, _ r: ArraySlice<Float>, power: Float = 2) -> [Float] {
        let count = min(l.count, r.count)
        guard count > n, let dft = vDSP.FFT(log2n: 10, radix: .radix2, ofType: DSPSplitComplex.self) else { return zip(l, r).map { ($0 + $1) / 2 } }
        let win = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: n, isHalfWindow: false), h = n / 2
        var out = [Float](repeating: 0, count: count + n), norm = out
        let L = Array(l), R = Array(r)
        var lr = [Float](repeating: 0, count: h), li = lr, rr = lr, ri = lr, frame = [Float](repeating: 0, count: n)
        func forward(_ x: [Float], _ at: Int, _ re: inout [Float], _ im: inout [Float]) {
            for i in 0..<n { frame[i] = at + i < count ? x[at + i] * win[i] : 0 }
            re.withUnsafeMutableBufferPointer { a in im.withUnsafeMutableBufferPointer { b in
                var z = DSPSplitComplex(realp: a.baseAddress!, imagp: b.baseAddress!)
                frame.withUnsafeBytes { vDSP_ctoz($0.bindMemory(to: DSPComplex.self).baseAddress!, 2, &z, 1, vDSP_Length(h)) }
                dft.forward(input: z, output: &z)
            } }
        }
        var at = 0
        while at < count {
            forward(L, at, &lr, &li); forward(R, at, &rr, &ri)
            for k in 1..<h {
                let e = lr[k] * lr[k] + li[k] * li[k] + rr[k] * rr[k] + ri[k] * ri[k]
                let same = e > 1e-12 ? max(0, 2 * (lr[k] * rr[k] + li[k] * ri[k]) / e) : 0
                let m = pow(same, power) * 0.5
                lr[k] = (lr[k] + rr[k]) * m; li[k] = (li[k] + ri[k]) * m
            }
            lr[0] = 0; li[0] = 0
            lr.withUnsafeMutableBufferPointer { a in li.withUnsafeMutableBufferPointer { b in
                var z = DSPSplitComplex(realp: a.baseAddress!, imagp: b.baseAddress!)
                dft.inverse(input: z, output: &z)
                frame.withUnsafeMutableBytes { vDSP_ztoc(&z, 1, $0.bindMemory(to: DSPComplex.self).baseAddress!, 2, vDSP_Length(h)) }
            } }
            for i in 0..<n { out[at + i] += frame[i] * win[i] / Float(2 * n); norm[at + i] += win[i] * win[i] }
            at += hop
        }
        return (0..<count).map { norm[$0] > 1e-3 ? out[$0] / norm[$0] : 0 }
    }
}
