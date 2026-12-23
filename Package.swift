// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Aetheryon",
    defaultLocalization: "pt-BR",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "AetheryonCore",
            targets: ["AetheryonCore"]
        ),
        .library(
            name: "AetheryonWorld",
            targets: ["AetheryonWorld"]
        ),
        .library(
            name: "AetheryonAnimation",
            targets: ["AetheryonAnimation"]
        ),
        .library(
            name: "AetheryonRenderer",
            targets: ["AetheryonRenderer"]
        )
    ],
    targets: [
        .target(
            name: "AetheryonCore",
            path: "Engine/Core"
        ),
        .target(
            name: "AetheryonWorld",
            dependencies: ["AetheryonCore"],
            path: "Engine/World"
        ),
        .target(
            name: "AetheryonAnimation",
            dependencies: ["AetheryonCore"],
            path: "Engine/Animation",
            exclude: ["README.md"]
        ),
        .target(
            name: "AetheryonRenderer",
            dependencies: ["AetheryonCore", "AetheryonWorld", "AetheryonAnimation"],
            path: "Engine/Renderer"
        ),
        .testTarget(
            name: "AetheryonCoreTests",
            dependencies: ["AetheryonCore"],
            path: "Tests/AetheryonCoreTests"
        ),
        .testTarget(
            name: "AetheryonWorldTests",
            dependencies: ["AetheryonCore", "AetheryonWorld"],
            path: "Tests/AetheryonWorldTests"
        ),
        .testTarget(
            name: "AetheryonAnimationTests",
            dependencies: ["AetheryonCore", "AetheryonAnimation"],
            path: "Tests/AetheryonAnimationTests"
        )
    ]
)
