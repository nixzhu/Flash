// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "Flash",
    products: [
        .library(
            name: "Flash",
            targets: ["Flash"]
        ),
    ],
    targets: [
        .target(
            name: "Flash",
            swiftSettings: [
                .defaultIsolation(nil),
                .enableUpcomingFeature("ExistentialAny"),
                .enableUpcomingFeature("ImmutableWeakCaptures"),
                .enableUpcomingFeature("InferIsolatedConformances"),
                .enableUpcomingFeature("InternalImportsByDefault"),
                .enableUpcomingFeature("MemberImportVisibility"),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            ]
        ),
        .testTarget(
            name: "FlashTests",
            dependencies: ["Flash"]
        ),
    ]
)
