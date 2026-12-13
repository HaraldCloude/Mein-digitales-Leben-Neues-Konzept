// swift-tools-version: 6.2
// Gemeinsames Paket LifeSettings – Grundgerüst aus Phase P8.
// Aufgaben und Schnittstellen: PACKAGES.md. Funktionen folgen ab P9/P11.

import PackageDescription

let package = Package(
    name: "LifeSettings",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeSettings", targets: ["LifeSettings"]),
    ],
    dependencies: [
        .package(path: "../LifeDesign"),
        .package(path: "../LifeBackup"),
        .package(path: "../LifeNotify"),
        .package(path: "../LifeConnect"),
        .package(path: "../LifeTime"),
    ],
    targets: [
        .target(
            name: "LifeSettings",
            dependencies: [
                .product(name: "LifeDesign", package: "LifeDesign"),
                .product(name: "LifeBackup", package: "LifeBackup"),
                .product(name: "LifeNotify", package: "LifeNotify"),
                .product(name: "LifeConnect", package: "LifeConnect"),
                .product(name: "LifeTime", package: "LifeTime"),
            ]
        ),
        .testTarget(
            name: "LifeSettingsTests",
            dependencies: ["LifeSettings"]
        ),
    ]
)
