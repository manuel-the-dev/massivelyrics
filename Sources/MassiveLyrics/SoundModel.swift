import CoreML
import Foundation

/// Lokales Sprachmodell: Ton → Wahrscheinlichkeit jedes Buchstabens, alle 20 ms.
final class SoundModel {
    static let samples = 320_000, rate = 16000.0
    static let url = LyricsService.folder.deletingLastPathComponent().appendingPathComponent("Modell/Aligner.mlmodelc")
    static let vocabulary: [Character: Int] = Dictionary(uniqueKeysWithValues: Array("-aienoutsrmkldghybpwcvjzf'qx").enumerated().map { ($1, $0) })
    private let model: MLModel

    init?() {
        let c = MLModelConfiguration(); c.computeUnits = .cpuAndGPU
        guard let m = try? MLModel(contentsOf: Self.url, configuration: c) else { return nil }
        model = m
    }

    /// Liefert Logarithmen und Sekunden pro Bild; kürzere Stücke werden mit Stille aufgefüllt.
    func run(_ audio: ArraySlice<Float>) -> (emission: [Float], classes: Int, frame: Double)? {
        guard let x = try? MLMultiArray(shape: [1, NSNumber(value: Self.samples)], dataType: .float32) else { return nil }
        let p = x.dataPointer.assumingMemoryBound(to: Float.self)
        for (n, v) in audio.prefix(Self.samples).enumerated() { p[n] = v }
        for n in min(audio.count, Self.samples)..<Self.samples { p[n] = 0 }
        guard let input = try? MLDictionaryFeatureProvider(dictionary: ["audio": x]),
              let y = try? model.prediction(from: input).featureValue(for: "emission")?.multiArrayValue else { return nil }
        let T = y.shape[1].intValue, C = y.shape[2].intValue, st = y.strides[1].intValue, sc = y.strides[2].intValue
        var out = [Float](repeating: 0, count: T * C)
        y.withUnsafeBytes { raw in
            if y.dataType == .float16 { let q = raw.bindMemory(to: Float16.self); for t in 0..<T { for c in 0..<C { out[t * C + c] = Float(q[t * st + c * sc]) } } }
            else { let q = raw.bindMemory(to: Float.self); for t in 0..<T { for c in 0..<C { out[t * C + c] = q[t * st + c * sc] } } }
        }
        let frame = Double(Self.samples) / Self.rate / Double(T)
        let used = min(T, Int(Double(min(audio.count, Self.samples)) / Self.rate / frame))
        return (Array(out.prefix(used * C)), C, frame)
    }
}
