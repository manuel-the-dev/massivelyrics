import CryptoKit
import Foundation

/// Lädt das Hörmodell auf Wunsch von der Projektseite und prüft es, bevor es benutzt wird.
@MainActor final class ModelLoader: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static let shared = ModelLoader()
    enum Phase: Equatable { case missing, loading(Double), checking, ready, failed(String) }
    @Published private(set) var phase: Phase = SongListener.available ? .ready : .missing
    var onReady: () -> Void = {}
    nonisolated private static let source = URL(string: "https://github.com/manuel-the-dev/massivelyrics/releases/download/v1.0/Aligner.mlmodelc.zip")!
    nonisolated private static let sum = "eb213e63fef5e979c95f44d7d00571638c05eacc2d20fd0e7d6c065c98d6bd9e"
    private var session: URLSession?

    func start() {
        switch phase { case .missing, .failed: break; default: return }
        phase = .loading(0)
        let s = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil); session = s
        s.downloadTask(with: Self.source).resume()
    }
    static func check() {
        let m = shared; print("Anfang", m.phase); m.start()
        while true { RunLoop.main.run(until: Date().addingTimeInterval(0.5)); if m.phase == .ready { break }; if case .failed(let e) = m.phase { print(e); exit(1) } }
        print("bereit", SoundModel() != nil)
    }
    func cancel() { session?.invalidateAndCancel(); session = nil; phase = .missing }
    private func end(_ p: Phase) { session?.finishTasksAndInvalidate(); session = nil; phase = p; if p == .ready { onReady() } }

    nonisolated func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didWriteData: Int64, totalBytesWritten w: Int64, totalBytesExpectedToWrite all: Int64) {
        let f = all > 0 ? Double(w) / Double(all) : 0
        Task { @MainActor in if case .loading(let old) = self.phase, f - old > 0.004 { self.phase = .loading(f) } }
    }
    nonisolated func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo tmp: URL) {
        guard (downloadTask.response as? HTTPURLResponse)?.statusCode == 200 else { return finish(.failed("Die Datei ist gerade nicht erreichbar.")) }
        Task { @MainActor in self.phase = .checking }
        do { try Self.install(tmp); finish(.ready) } catch { finish(.failed("Die Datei kam beschädigt an. Bitte nochmals laden.")) }
    }
    nonisolated func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: Error?) {
        guard let e, (e as NSError).code != NSURLErrorCancelled else { return }
        finish(.failed("Keine Verbindung. Bitte nochmals versuchen."))
    }
    nonisolated private func finish(_ p: Phase) { Task { @MainActor in self.end(p) } }

    nonisolated static func install(_ zip: URL) throws {
        let f = try FileHandle(forReadingFrom: zip); defer { try? f.close() }
        var h = SHA256(); while let d = try f.read(upToCount: 4 << 20), !d.isEmpty { h.update(data: d) }
        guard h.finalize().map({ String(format: "%02x", $0) }).joined() == sum else { throw CocoaError(.fileReadCorruptFile) }
        let fm = FileManager.default, folder = SoundModel.url.deletingLastPathComponent(), work = folder.appendingPathComponent("neu")
        try? fm.removeItem(at: work); try fm.createDirectory(at: work, withIntermediateDirectories: true); defer { try? fm.removeItem(at: work) }
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/ditto"); p.arguments = ["-x", "-k", zip.path, work.path]
        try p.run(); p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }
        if !fm.fileExists(atPath: SoundModel.url.path) { try fm.moveItem(at: work.appendingPathComponent("Aligner.mlmodelc"), to: SoundModel.url) }
    }
}
