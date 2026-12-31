// swift-tools-version:6.0
import PackageDescription
let package = Package(
    name: "Wortlicht",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "LyricsCore"),
        .executableTarget(name: "Wortlicht", dependencies: ["LyricsCore"]),
        .testTarget(name: "LyricsCoreTests", dependencies: ["LyricsCore"]),
    ],
    swiftLanguageModes: [.v5]
)
