// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Reminders",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "Reminders", targets: ["Reminders"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "Reminders", dependencies: ["Core"]),
        .testTarget(name: "RemindersTests", dependencies: ["Reminders", "Core", .product(name: "CoreTestSupport", package: "Core")]),
    ],
    swiftLanguageModes: [.v6]
)
