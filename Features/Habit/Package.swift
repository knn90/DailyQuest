// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Habit",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "Habit", targets: ["Habit"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "Habit", dependencies: ["Core"]),
        .testTarget(name: "HabitTests", dependencies: ["Habit", "Core"]),
    ],
    swiftLanguageModes: [.v6]
)
