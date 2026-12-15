// swift-tools-version: 6.2
// Gemeinsames Paket LifeAI – Fragen an KI-Dienste (PACKAGES.md 8, D028, D035, D097).

import PackageDescription

let package = Package(
    name: "LifeAI",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeAI", targets: ["LifeAI"]),
    ],
    targets: [
        .target(
            name: "LifeAI",
            dependencies: []
        ),
        .testTarget(
            name: "LifeAITests",
            dependencies: ["LifeAI"]
        ),
    ]
)
