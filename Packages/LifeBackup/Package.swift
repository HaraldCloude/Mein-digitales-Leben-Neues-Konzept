// swift-tools-version: 6.2
// Gemeinsames Paket LifeBackup – Grundgerüst aus Phase P8.
// Aufgaben und Schnittstellen: PACKAGES.md. Funktionen folgen ab P9/P11.

import PackageDescription

let package = Package(
    name: "LifeBackup",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeBackup", targets: ["LifeBackup"]),
    ],
    dependencies: [
        .package(path: "../LifeTime"),
    ],
    targets: [
        .target(
            name: "LifeBackup",
            dependencies: [
                .product(name: "LifeTime", package: "LifeTime"),
            ]
        ),
        .testTarget(
            name: "LifeBackupTests",
            dependencies: ["LifeBackup", .product(name: "LifeTime", package: "LifeTime")]
        ),
    ]
)
