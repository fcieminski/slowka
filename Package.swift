// swift-tools-version: 6.2
import PackageDescription

#if os(Linux)
    let filesOfOtherSystem = ["Apple"]
#else
    let filesOfOtherSystem = ["Linux"]
#endif

let package = Package(
    name: "Slowka",
    platforms: [.macOS("26.0")],
    products: [.library(name: "SlowkaCore", targets: ["WordModel", "Lexicon", "Language", "Capture", "WordStore", "Sync"])],
    targets: [
        .systemLibrary(name: "SQLite3", providers: [.apt(["libsqlite3-dev"])]),
        .systemLibrary(name: "zlib", providers: [.apt(["zlib1g-dev"])]),
        .systemLibrary(name: "CMeCab", providers: [.apt(["libmecab-dev"])]),
        .target(name: "WordModel", dependencies: [.target(name: "SQLite3", condition: .when(platforms: [.linux]))]),
        .target(name: "Lexicon", dependencies: ["WordModel"], exclude: filesOfOtherSystem),
        .target(
            name: "DictionaryBuilder",
            dependencies: ["WordModel", "Lexicon", .target(name: "zlib", condition: .when(platforms: [.linux]))]),
        .executableTarget(name: "build-dictionaries", dependencies: ["DictionaryBuilder"]),
        .target(
            name: "Language",
            dependencies: ["WordModel", .target(name: "CMeCab", condition: .when(platforms: [.linux]))],
            exclude: filesOfOtherSystem),
        .target(name: "WordStore", dependencies: ["WordModel"]),
        .target(name: "Sync", dependencies: ["WordModel", "WordStore"]),
        .target(name: "Capture", dependencies: ["WordModel", "Lexicon", "Language"]),
        .target(name: "TestSupport", dependencies: ["Lexicon", "WordModel"], path: "Tests/TestSupport"),
        .testTarget(
            name: "LexiconTests", dependencies: ["Lexicon", "TestSupport"], exclude: filesOfOtherSystem,
            resources: [.copy("data")]),
        .testTarget(
            name: "DictionaryBuilderTests",
            dependencies: [
                "DictionaryBuilder", "Lexicon", "TestSupport", .target(name: "zlib", condition: .when(platforms: [.linux])),
            ]),
        .testTarget(name: "LanguageTests", dependencies: ["Language"], exclude: filesOfOtherSystem),
        .testTarget(name: "CaptureTests", dependencies: ["Capture", "TestSupport"], resources: [.copy("data")]),
        .testTarget(name: "WordStoreTests", dependencies: ["WordStore", "TestSupport"]),
        .testTarget(name: "SyncTests", dependencies: ["Sync", "WordStore", "TestSupport"]),
    ]
)

#if os(macOS)
    package.targets += [
        .target(name: "ImageText", dependencies: ["WordModel"]),
        .target(name: "CLame", linkerSettings: [.unsafeFlags(["-Llibraries/lame", "-lmp3lame"])]),
        .target(name: "Speech", dependencies: ["WordModel", "CLame"]),
        .target(name: "AnkiExport", dependencies: ["WordModel"]),
        .target(
            name: "SlowkaApp",
            dependencies: [
                "WordModel", "Lexicon", "DictionaryBuilder", "Language", "ImageText", "Speech", "AnkiExport", "WordStore", "Sync",
                "Capture",
            ],
            swiftSettings: [.defaultIsolation(MainActor.self)]),
        .executableTarget(name: "Slowka", dependencies: ["SlowkaApp"]),
        .executableTarget(
            name: "slowka-cli",
            dependencies: [
                "SlowkaApp", "WordModel", "Lexicon", "ImageText", "Speech", "AnkiExport", "WordStore", "Capture",
            ]),
        .testTarget(name: "ImageTextTests", dependencies: ["ImageText"]),
        .testTarget(name: "SpeechTests", dependencies: ["Speech", "TestSupport"]),
        .testTarget(name: "AnkiExportTests", dependencies: ["AnkiExport", "TestSupport"]),
        .testTarget(
            name: "SlowkaAppTests", dependencies: ["SlowkaApp", "DictionaryBuilder", "TestSupport"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ]
#endif
