// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "HabitDetail",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "HabitDetail", targets: ["HabitDetail"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "HabitDetail", dependencies: ["Core"]),
        .testTarget(name: "HabitDetailTests", dependencies: ["HabitDetail", "Core"]),
    ],
    swiftLanguageModes: [.v6]
)
