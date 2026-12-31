import CoreAudio
import Foundation

/// Wie lange der Ton vom Mac bis zum Lautsprecher braucht. Bluetooth-Boxen melden oft 0,15 bis 0,3 s.
enum OutputDelay {
    struct Output: Equatable { var name: String; var delay: Double }

    static func current() -> Output {
        func get<T>(_ o: AudioObjectID, _ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope, _ v: T) -> T {
            var a = AudioObjectPropertyAddress(mSelector: s, mScope: scope, mElement: kAudioObjectPropertyElementMain)
            var v = v, n = UInt32(MemoryLayout<T>.size)
            _ = withUnsafeMutablePointer(to: &v) { AudioObjectGetPropertyData(o, &a, 0, nil, &n, $0) }
            return v
        }
        let global = kAudioObjectPropertyScopeGlobal, out = kAudioObjectPropertyScopeOutput
        let d = get(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice, global, AudioObjectID(0))
        guard d != 0 else { return Output(name: "", delay: 0) }
        let rate = max(8000, get(d, kAudioDevicePropertyNominalSampleRate, global, Double(48000)))
        let stream = get(d, kAudioDevicePropertyStreams, out, AudioObjectID(0))
        let frames = get(d, kAudioDevicePropertyLatency, out, UInt32(0)) + get(d, kAudioDevicePropertySafetyOffset, out, UInt32(0))
            + get(d, kAudioDevicePropertyBufferFrameSize, out, UInt32(0)) + (stream == 0 ? 0 : get(stream, kAudioStreamPropertyLatency, global, UInt32(0)))
        let name = get(d, kAudioObjectPropertyName, global, "" as CFString) as String
        return Output(name: name, delay: min(3, Double(frames) / rate))
    }
}
