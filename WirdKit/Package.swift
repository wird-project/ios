// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "WirdKit",
    platforms: [.iOS("27.0"), .macOS("15.0")],
    products: [
        .library(name: "WirdDomain", targets: ["WirdDomain"]),
        .library(name: "WirdData", targets: ["WirdData"]),
        .library(name: "WirdStore", targets: ["WirdStore"]),
        .library(name: "WirdUI", targets: ["WirdUI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", from: "7.0.0"),
        .package(url: "https://github.com/batoulapps/adhan-swift", from: "1.4.0"),
    ],
    targets: [
        .target(
            name: "WirdDomain",
            dependencies: [.product(name: "Adhan", package: "adhan-swift")]
        ),
        .target(
            name: "WirdData",
            dependencies: [
                "WirdDomain",
                .product(name: "GRDB", package: "GRDB.swift"),
            ]
        ),
        .target(
            name: "WirdStore",
            dependencies: ["WirdDomain"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .target(name: "WirdUI", dependencies: ["WirdDomain"]),
        .testTarget(name: "WirdDomainTests", dependencies: ["WirdDomain"]),
        .testTarget(name: "WirdDataTests", dependencies: ["WirdData"]),
        .testTarget(
            name: "WirdStoreTests",
            dependencies: ["WirdStore"],
            resources: [.copy("Fixtures")],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ],
    swiftLanguageModes: [.v6]
)
