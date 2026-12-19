// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ChecklistItem",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "ChecklistItem", targets: ["ChecklistItem"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "ChecklistItem", dependencies: ["Core"]),
        .testTarget(name: "ChecklistItemTests", dependencies: ["ChecklistItem", "Core", .product(name: "CoreTestSupport", package: "Core")]),
    ],
    swiftLanguageModes: [.v6]
)
