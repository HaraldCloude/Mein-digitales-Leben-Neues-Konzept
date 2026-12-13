// swift-tools-version: 6.2
// Gemeinsames Paket LifeTime – Grundgerüst aus Phase P8.
// Aufgaben und Schnittstellen: PACKAGES.md. Funktionen folgen ab P9/P11.

import PackageDescription

let package = Package(
    name: "LifeTime",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeTime", targets: ["LifeTime"]),
    ],
    targets: [
        .target(
            name: "LifeTime",
            dependencies: []
        ),
        .testTarget(
            name: "LifeTimeTests",
            dependencies: ["LifeTime"]
        ),
    ]
)
