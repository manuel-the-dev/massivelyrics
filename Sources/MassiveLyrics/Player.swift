import AppKit

struct Track: Equatable {
    var title, artist, album: String
    var duration: Double
    var key: String { "\(artist.lowercased())|\(title.lowercased())|\(Int(duration.rounded()))" }
}

struct PlayerState {
    var source: String
    var track: Track
    var position: Double
    var playing: Bool
    var time: Double      // Rechnerzeit, zu der die Position galt
}

enum PlayerResult { case none, denied(String), state(PlayerState) }

/// Fragt Spotify und Apple Music über die macOS-Automation ab.
final class PlayerWatcher {
    var onResult: ((PlayerResult) -> Void)?
    private let queue = DispatchQueue(label: "player", qos: .userInitiated)
    private var timer: DispatchSourceTimer?
    private var last: String?
    private struct App { let name, bundle: String; let ms: Bool }
    private let apps = [App(name: "Spotify", bundle: "com.spotify.client", ms: true), App(name: "Music", bundle: "com.apple.Music", ms: false)]
    private var scripts: [String: NSAppleScript] = [:]

    func start() {
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: 0.5, leeway: .milliseconds(40))
        t.setEventHandler { [weak self] in self?.poll() }
        t.resume(); timer = t
        // Sofort reagieren, wenn der Player Play, Pause oder einen neuen Song meldet
        for n in ["com.spotify.client.PlaybackStateChanged", "com.apple.Music.playerInfo"] {
            DistributedNotificationCenter.default().addObserver(forName: .init(n), object: nil, queue: nil) { [weak self] _ in
                self?.queue.async { self?.poll() }
            }
        }
    }

    private func poll() {
        var paused: PlayerState?, denied: String?
        for app in apps.sorted(by: { a, _ in a.name == last }) {
            guard !NSRunningApplication.runningApplications(withBundleIdentifier: app.bundle).isEmpty else { continue }
            switch ask(app) {
            case .state(let s) where s.playing: last = app.name; send(.state(s)); return
            case .state(let s): paused = paused ?? s
            case .denied(let n): denied = n
            case .none: break
            }
        }
        if let paused { send(.state(paused)) } else if let denied { send(.denied(denied)) } else { send(.none) }
    }
    private func send(_ r: PlayerResult) { DispatchQueue.main.async { self.onResult?(r) } }

    enum Command { case toggle, next, previous, seek(Double) }
    func send(_ c: Command) {
        queue.async { [self] in
            guard let app = apps.first(where: { $0.name == last }) ?? apps.first(where: { !NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundle).isEmpty }) else { return }
            let s = switch c { case .toggle: "playpause"; case .next: "next track"; case .previous: "previous track"; case .seek(let t): "set player position to \(Int(t))" }
            var e: NSDictionary?; NSAppleScript(source: "tell application id \"\(app.bundle)\" to \(s)")?.executeAndReturnError(&e); poll()
        }
    }
    /// Cover des laufenden Songs
    func artwork(_ done: @escaping (NSImage?) -> Void) {
        queue.async { [self] in
            guard let app = apps.first(where: { $0.name == last }) else { return DispatchQueue.main.async { done(nil) } }
            var e: NSDictionary?
            let r = NSAppleScript(source: "tell application id \"\(app.bundle)\" to get \(app.ms ? "artwork url of current track" : "raw data of artwork 1 of current track")")?.executeAndReturnError(&e)
            if app.ms {
                guard let s = r?.stringValue, let u = URL(string: s), u.scheme == "https" else { return DispatchQueue.main.async { done(nil) } }
                URLSession.shared.dataTask(with: u) { d, _, _ in let i = d.flatMap(NSImage.init(data:)); DispatchQueue.main.async { done(i) } }.resume()
            } else { let i = r.flatMap { NSImage(data: $0.data) }; DispatchQueue.main.async { done(i) } }
        }
    }

    private func ask(_ app: App) -> PlayerResult {
        let script = scripts[app.name] ?? NSAppleScript(source: """
        tell application id "\(app.bundle)"
            if player state is stopped then return {}
            set t to current track
            return {(player state is playing), name of t, artist of t, album of t, duration of t, player position}
        end tell
        """)!
        scripts[app.name] = script
        var err: NSDictionary?
        let before = CACurrentMediaTime()
        let r = script.executeAndReturnError(&err)
        let after = CACurrentMediaTime()
        if let code = err?[NSAppleScript.errorNumber] as? Int { return code == -1743 ? .denied(app.name) : .none }
        guard r.numberOfItems >= 6 else { return .none }
        let str = { (i: Int) in r.atIndex(i)?.stringValue ?? "" }
        let num = { (i: Int) in r.atIndex(i)?.doubleValue ?? 0 }
        guard !str(2).isEmpty else { return .none }
        return .state(PlayerState(source: app.name == "Music" ? "Apple Music" : app.name,
                                  track: Track(title: str(2), artist: str(3), album: str(4), duration: num(5) / (app.ms ? 1000 : 1)),
                                  position: num(6), playing: r.atIndex(1)?.booleanValue ?? false, time: (before + after) / 2))
    }
}
