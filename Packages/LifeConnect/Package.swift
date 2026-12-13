// swift-tools-version: 6.2
// Gemeinsames Paket LifeConnect – Grundgerüst aus Phase P8.
// Aufgaben und Schnittstellen: PACKAGES.md. Ab P9: Wetteranbieter mit Bright Sky. Weitere Funktionen ab P11.

import PackageDescription

let package = Package(
    name: "LifeConnect",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "LifeConnect", targets: ["LifeConnect"]),
    ],
    dependencies: [
        .package(path: "../LifeTime"),
    ],
    targets: [
        .target(
            name: "LifeConnect",
            dependencies: [
                .product(name: "LifeTime", package: "LifeTime"),
            ]
        ),
        .testTarget(
            name: "LifeConnectTests",
            dependencies: ["LifeConnect"],
            resources: [.copy("Beispieldaten")]
        ),
    ]
)
