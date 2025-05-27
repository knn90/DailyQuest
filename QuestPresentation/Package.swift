// swift-tools-version: 5.10
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "QuestPresentation",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "QuestPresentation",
            targets: ["QuestPresentation"]),
    ],
    dependencies: [
        .package(path: "../QuestServices"),
        .package(url: "https://github.com/knn90/AnimatedToastView.git", branch: "main"),
        .package(url: "https://github.com/knn90/AnimatedBorderView.git", branch: "main"),
        .package(url:"https://github.com/firebase/firebase-ios-sdk", from: "11.12.0"),
        .package(url:"https://github.com/google/GoogleSignIn-iOS.git", from: "8.0.0"),
        .package(url: "https://github.com/facebook/facebook-ios-sdk.git", from: "16.0.0")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "QuestPresentation",
            dependencies: [
                "QuestServices",
                "AnimatedToastView",
                "AnimatedBorderView",
                .product(name: "FirebaseAuth", package: "firebase-ios-sdk"),
                .product(name: "FirebaseCore", package: "firebase-ios-sdk"),
                .product(name: "GoogleSignIn", package: "GoogleSignIn-iOS"),
                .product(name: "FacebookLogin", package: "facebook-ios-sdk")
            ],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "QuestPresentationTests",
            dependencies: ["QuestPresentation"]),
    ]
)
