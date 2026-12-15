// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DashboardTVFeature",
    platforms: [
        .tvOS(.v18)
    ],
    products: [
        .library(
            name: "DashboardTVFeature",
            targets: ["DashboardTVFeature"]
        )
    ],
    dependencies: [
        .package(path: "../Mentor360Core")
    ],
    targets: [
        .target(
            name: "DashboardTVFeature",
            dependencies: [
                .product(name: "Mentor360Core", package: "Mentor360Core")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        )
    ]
)
