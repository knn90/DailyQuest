// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Today",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "Today", targets: ["Today"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "Today", dependencies: ["Core"]),
        .testTarget(name: "TodayTests", dependencies: ["Today", "Core"]),
    ],
    swiftLanguageModes: [.v6]
)
