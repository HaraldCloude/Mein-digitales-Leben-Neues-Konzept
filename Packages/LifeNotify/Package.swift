// swift-tools-version: 6.2
// Gemeinsames Paket LifeNotify – Grundgerüst aus Phase P8.
// Aufgaben und Schnittstellen: PACKAGES.md. Funktionen folgen ab P9/P11.

import PackageDescription

let package = Package(
    name: "LifeNotify",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeNotify", targets: ["LifeNotify"]),
    ],
    dependencies: [
        .package(path: "../LifeTime"),
    ],
    targets: [
        .target(
            name: "LifeNotify",
            dependencies: [
                .product(name: "LifeTime", package: "LifeTime"),
            ]
        ),
        .testTarget(
            name: "LifeNotifyTests",
            dependencies: ["LifeNotify", .product(name: "LifeTime", package: "LifeTime")]
        ),
    ]
)
