// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AuthenticatorBlue",
    platforms: [
        .iOS("26.0")
    ],
    products: [
        .library(
            name: "AuthenticatorBlueCore",
            targets: ["AuthenticatorBlueCore"]
        )
    ],
    targets: [
        .target(
            name: "AuthenticatorBlueCore",
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "AuthenticatorBlueCoreTests",
            dependencies: ["AuthenticatorBlueCore"],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency")
            ]
        )
    ]
)
