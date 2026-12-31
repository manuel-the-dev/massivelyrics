import AppKit

let args = CommandLine.arguments
if let i = args.firstIndex(of: "--snapshot") {
    Snapshot.run(Array(args[(i + 1)...]))
} else if let i = args.firstIndex(of: "--sheet") {
    Snapshot.sheets(Array(args[(i + 1)...]))
} else if let i = args.firstIndex(of: "--scenes") {
    Snapshot.scenes(Array(args[(i + 1)...]))
} else if let i = args.firstIndex(of: "--compose") {
    Snapshot.compose(args[i + 1])
} else if let i = args.firstIndex(of: "--frames") {
    Snapshot.frames(Array(args[(i + 1)...]))
} else if args.contains("--tempo") {
    Snapshot.speed()
} else if let i = args.firstIndex(of: "--align-test"), i + 1 < args.count {
    AlignTest.run(args[i + 1])
} else if args.contains("--modell-laden") {      // Prüfmodus: lädt das Hörmodell ohne Fenster
    MainActor.assumeIsolated { ModelLoader.check() }
} else if let i = args.firstIndex(of: "--story"), i + 1 < args.count {
    Snapshot.story(args[i + 1])
} else if let i = args.firstIndex(of: "--symbols"), i + 1 < args.count {
    Snapshot.symbols(args[i + 1])
} else if let i = args.firstIndex(of: "--listen-test"), i + 1 < args.count {
    AlignTest.live(args[i + 1])
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
