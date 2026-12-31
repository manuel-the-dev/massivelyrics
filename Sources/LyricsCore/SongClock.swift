import Foundation

/// Rechnet die Songposition zwischen den seltenen Meldungen des Players weiter.
public struct SongClock {
    public private(set) var playing = false
    private var anchorSong = 0.0, anchorTime = 0.0
    private var correction = 0.0
    public init() {}

    public func position(at now: Double) -> Double {
        guard playing else { return anchorSong }
        let dt = max(0, now - anchorTime)
        return anchorSong + dt + correction * (1 - exp(-dt / 0.25))
    }

    /// Kleine Abweichungen werden weich nachgezogen, grosse (Vorspulen) sofort übernommen.
    public mutating func report(position p: Double, playing isPlaying: Bool, at now: Double, reset: Bool = false) {
        let predicted = position(at: now)
        let error = p - predicted
        if reset || !isPlaying || !playing || abs(error) > 0.3 {
            anchorSong = p; correction = 0
        } else {
            anchorSong = predicted; correction = error * 0.6
        }
        anchorTime = now
        playing = isPlaying
    }
}
