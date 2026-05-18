// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Today",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "Today", targets: ["Today"]),
    ],
    targets: [
        .target(name: "Today"),
        .testTarget(name: "TodayTests", dependencies: ["Today"]),
    ],
    swiftLanguageModes: [.v6]
)
