// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SlowkaServer",
    platforms: [.macOS("26.0")],
    dependencies: [
        .package(name: "Slowka", path: ".."),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.30.0"),
        .package(url: "https://github.com/apple/swift-crypto.git", from: "5.4.0"),
        .package(url: "https://github.com/apple/swift-log.git", from: "1.18.0"),
        .package(url: "https://github.com/apple/swift-nio.git", from: "2.106.0"),
    ],
    targets: [
        .target(
            name: "SlowkaServer",
            dependencies: [
                .product(name: "SlowkaCore", package: "Slowka"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HummingbirdCore", package: "hummingbird"),
                .product(name: "Crypto", package: "swift-crypto"),
                .product(name: "CryptoExtras", package: "swift-crypto"),
                .product(name: "Logging", package: "swift-log"),
                .product(name: "NIOCore", package: "swift-nio"),
            ],
            resources: [.copy("Public")]),
        .executableTarget(
            name: "slowka-server", dependencies: ["SlowkaServer", .product(name: "SlowkaCore", package: "Slowka")]),
        .testTarget(
            name: "SlowkaServerTests",
            dependencies: ["SlowkaServer", "slowka-server", .product(name: "HummingbirdTesting", package: "hummingbird")]),
    ]
)
