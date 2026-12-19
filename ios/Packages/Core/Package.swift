// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Core",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "Core", targets: ["Core"]),
        .library(name: "CoreTestSupport", targets: ["CoreTestSupport"]),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "CoreTestSupport", dependencies: ["Core"], path: "Tests/CoreTestSupport"),
        .testTarget(name: "CoreTests", dependencies: ["Core", "CoreTestSupport"]),
    ],
    swiftLanguageModes: [.v6]
)
