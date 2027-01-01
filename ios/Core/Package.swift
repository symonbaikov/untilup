// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Core",
    platforms: [.iOS("26.0"), .macOS(.v15)],
    products: [
        .library(name: "Core", targets: ["Core"]),
        .library(name: "Storage", targets: ["Storage"]),
        .library(name: "Medal", targets: ["Medal"]),
        .library(name: "Mascot", targets: ["Mascot"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", exact: "7.12.1"),
    ],
    targets: [
        // Pure Swift, Foundation only.
        .target(name: "Core"),
        // GRDB lives here, not in the app, so migrations are tested on the Mac.
        .target(
            name: "Storage",
            dependencies: ["Core", .product(name: "GRDB", package: "GRDB.swift")],
            resources: [
                .copy("Resources/schema-v1.sql"), .copy("Resources/schema-v2.sql"),
                .copy("Resources/schema-v3.sql"), .copy("Resources/schema-v4.sql"),
                .copy("Resources/schema-v5.sql"), .copy("Resources/schema-v6.sql"),
                .copy("Resources/schema-v7.sql"),
                .copy("Resources/schema-v8.sql"), .copy("Resources/schema-v9.sql"),
                .copy("Resources/schema-v10.sql"), .copy("Resources/schema-v11.sql"),
                .copy("Resources/schema-v12.sql"), .copy("Resources/schema-v13.sql"),
                .copy("Resources/schema-v14.sql"),
                .copy("Resources/schema-v15.sql"), .copy("Resources/schema-v16.sql"),
            ]
        ),
        // The metal medals: drawings turned into a relief, and the room that lights them.
        // Always optimised: counting a million points unoptimised would take seconds.
        .target(name: "Medal", dependencies: ["Core"], swiftSettings: [.unsafeFlags(["-O"])]),
        .executableTarget(name: "MedalShots", dependencies: ["Medal"]),
        // How the boar moves, and which story he plays. Drawn by the app.
        .target(name: "Mascot", swiftSettings: [.unsafeFlags(["-O"])]),
        .testTarget(name: "MascotTests", dependencies: ["Mascot"]),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
        .testTarget(name: "MedalTests", dependencies: ["Medal"]),
        .testTarget(
            name: "StorageTests",
            dependencies: ["Storage", .product(name: "GRDB", package: "GRDB.swift")]
        ),
    ]
)
