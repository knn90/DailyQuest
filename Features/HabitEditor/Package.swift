// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "HabitEditor",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "HabitEditor", targets: ["HabitEditor"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "HabitEditor", dependencies: ["Core"]),
        .testTarget(name: "HabitEditorTests", dependencies: ["HabitEditor", "Core"]),
    ],
    swiftLanguageModes: [.v6]
)
