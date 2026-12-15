// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PartnersFeature",
    platforms: [
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "PartnersFeature",
            targets: ["PartnersFeature"]
        )
    ],
    dependencies: [
        .package(path: "../Mentor360Core")
    ],
    targets: [
        .target(
            name: "PartnersFeature",
            dependencies: [
                .product(name: "Mentor360Core", package: "Mentor360Core")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        )
    ]
)
