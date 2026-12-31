import AVFoundation
import CoreAudio
import AudioToolbox

/// Liest den fertigen Ton des Macs mit (Core Audio Tap, kein Mikrofon). Nichts davon wird gespeichert.
final class SystemTap {
    static let shared = SystemTap()
    /// Wer zuhört, bekommt 16-kHz-Stücke für links und rechts und die Rechnerzeit des ersten Werts. Ohne Zuhörer ist der Anschluss zu.
    private var users: [String: ([Float], [Float], Double) -> Void] = [:]
    private let lock = NSLock()
    /// Nur vom Hauptthread
    func add(_ name: String, _ f: @escaping ([Float], [Float], Double) -> Void) -> Bool { lock.lock(); users[name] = f; lock.unlock(); return start() }
    func remove(_ name: String) { lock.lock(); users[name] = nil; let empty = users.isEmpty; lock.unlock(); if empty { stop() } }
    /// Nach einem Wechsel des Lautsprechers neu verbinden
    func restart() { if running { stop(); _ = start() } }
    private var tap = AudioObjectID(kAudioObjectUnknown), device = AudioObjectID(kAudioObjectUnknown)
    private var proc: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "tap", qos: .userInitiated)
    private(set) var running = false
    private static let tick: Double = { var i = mach_timebase_info(); mach_timebase_info(&i); return Double(i.numer) / Double(i.denom) / 1e9 }()

    private func start() -> Bool {
        guard !running else { return true }
        let d = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        d.isPrivate = true; d.muteBehavior = .unmuted; d.name = "MassiveLyrics"
        guard AudioHardwareCreateProcessTap(d, &tap) == noErr else { return false }
        var a = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var f = AudioStreamBasicDescription(), n = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        guard AudioObjectGetPropertyData(tap, &a, 0, nil, &n, &f) == noErr, let input = AVAudioFormat(streamDescription: &f),
              let output = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 2, interleaved: false),
              let conv = AVAudioConverter(from: input, to: output) else { stop(); return false }
        let desc: [String: Any] = [
            kAudioAggregateDeviceNameKey: "MassiveLyrics Zuhören", kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true, kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: d.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]],
        ]
        guard AudioHardwareCreateAggregateDevice(desc as CFDictionary, &device) == noErr else { stop(); return false }
        let status = AudioDeviceCreateIOProcIDWithBlock(&proc, device, queue) { [weak self] _, list, time, _, _ in
            guard let buf = AVAudioPCMBuffer(pcmFormat: input, bufferListNoCopy: list, deallocator: nil), buf.frameLength > 0,
                  let out = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: AVAudioFrameCount(Double(buf.frameLength) * 16000 / input.sampleRate) + 64) else { return }
            var given = false
            conv.convert(to: out, error: nil) { _, s in
                if given { s.pointee = .noDataNow; return nil }
                given = true; s.pointee = .haveData; return buf
            }
            guard out.frameLength > 0, let p = out.floatChannelData else { return }
            guard let self else { return }
            self.lock.lock(); let all = Array(self.users.values); self.lock.unlock()
            let l = Array(UnsafeBufferPointer(start: p[0], count: Int(out.frameLength))), r = Array(UnsafeBufferPointer(start: p[1], count: Int(out.frameLength))), t = Double(time.pointee.mHostTime) * Self.tick
            for f in all { f(l, r, t) }
        }
        guard status == noErr, AudioDeviceStart(device, proc) == noErr else { stop(); return false }
        running = true
        return true
    }

    private func stop() {
        if device != kAudioObjectUnknown {
            if let proc { AudioDeviceStop(device, proc); AudioDeviceDestroyIOProcID(device, proc) }
            AudioHardwareDestroyAggregateDevice(device)
        }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
        proc = nil; device = AudioObjectID(kAudioObjectUnknown); tap = device; running = false
    }
}
