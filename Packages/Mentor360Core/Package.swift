// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Mentor360Core",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
        .tvOS(.v18)
    ],
    products: [
        .library(
            name: "Mentor360Core",
            targets: ["Mentor360Core"]
        )
    ],
    targets: [
        .target(
            name: "Mentor360Core",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .testTarget(
            name: "Mentor360CoreTests",
            dependencies: ["Mentor360Core"]
        )
    ]
)
