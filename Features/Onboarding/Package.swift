// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Onboarding",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "Onboarding", targets: ["Onboarding"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../../Packages/Core"),
    ],
    targets: [
        .target(name: "Onboarding", dependencies: ["Core"]),
        .testTarget(name: "OnboardingTests", dependencies: ["Onboarding", "Core"]),
    ],
    swiftLanguageModes: [.v6]
)
