// swift-tools-version: 6.2
// Gemeinsames Paket LifeDesign – Grundgerüst aus Phase P8.
// Aufgaben und Schnittstellen: PACKAGES.md. Funktionen folgen ab P9/P11.

import PackageDescription

let package = Package(
    name: "LifeDesign",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeDesign", targets: ["LifeDesign"]),
    ],
    targets: [
        .target(
            name: "LifeDesign",
            dependencies: []
        ),
        .testTarget(
            name: "LifeDesignTests",
            dependencies: ["LifeDesign"]
        ),
    ]
)
