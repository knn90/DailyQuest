// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Today",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "Today", targets: ["Today"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "Today", dependencies: ["Core"]),
        .testTarget(name: "TodayTests", dependencies: ["Today", "Core", .product(name: "CoreTestSupport", package: "Core")]),
    ],
    swiftLanguageModes: [.v6]
)
