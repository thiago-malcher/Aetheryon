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
            name: "AetheryonRenderer",
            dependencies: ["AetheryonCore", "AetheryonWorld"],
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
        )
    ]
)
