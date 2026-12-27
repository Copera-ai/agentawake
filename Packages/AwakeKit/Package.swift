// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "AwakeKit",
    platforms: [.macOS(.v26)],
    products: [.library(name: "AwakeKit", targets: ["AwakeKit"])],
    targets: [
        .target(name: "AwakeKit", swiftSettings: [.enableUpcomingFeature("ExistentialAny")]),
        .testTarget(name: "AwakeKitTests", dependencies: ["AwakeKit"], swiftSettings: [.enableUpcomingFeature("ExistentialAny")]),
    ],
    swiftLanguageModes: [.v6]
)
