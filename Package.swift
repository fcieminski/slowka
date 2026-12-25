// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Slowka",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "WordModel"),
        .target(name: "Lexicon", dependencies: ["WordModel"]),
        .target(name: "Language", dependencies: ["WordModel"]),
        .target(name: "ImageText", dependencies: ["WordModel"]),
        .target(name: "CLame", linkerSettings: [.unsafeFlags(["-Llibraries/lame", "-lmp3lame"])]),
        .target(name: "Speech", dependencies: ["WordModel", "CLame"]),
        .target(name: "AnkiExport", dependencies: ["WordModel"]),
        .target(name: "WordStore", dependencies: ["WordModel"]),
        .target(name: "Capture", dependencies: ["WordModel", "Lexicon", "Language"]),
        .target(
            name: "SlowkaApp",
            dependencies: ["WordModel", "Lexicon", "Language", "ImageText", "Speech", "AnkiExport", "WordStore", "Capture"],
            swiftSettings: [.defaultIsolation(MainActor.self)]),
        .executableTarget(name: "Slowka", dependencies: ["SlowkaApp"]),
        .executableTarget(
            name: "slowka-cli",
            dependencies: [
                "SlowkaApp", "WordModel", "Lexicon", "ImageText", "Speech", "AnkiExport", "WordStore", "Capture",
            ]),
        .target(name: "TestSupport", path: "Tests/TestSupport"),
        .testTarget(name: "LexiconTests", dependencies: ["Lexicon", "TestSupport"], resources: [.copy("data")]),
        .testTarget(name: "LanguageTests", dependencies: ["Language"]),
        .testTarget(name: "ImageTextTests", dependencies: ["ImageText"]),
        .testTarget(name: "SpeechTests", dependencies: ["Speech", "TestSupport"]),
        .testTarget(name: "AnkiExportTests", dependencies: ["AnkiExport", "TestSupport"]),
        .testTarget(name: "CaptureTests", dependencies: ["Capture", "TestSupport"], resources: [.copy("data")]),
        .testTarget(name: "WordStoreTests", dependencies: ["WordStore", "TestSupport"]),
        .testTarget(
            name: "SlowkaAppTests", dependencies: ["SlowkaApp", "TestSupport"], swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ]
)
