// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "iso-18004",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "ISO 18004", targets: ["ISO 18004"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/iso-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9923", branch: "main"),
    ],
    targets: [
        .target(
            name: "ISO 18004",
            dependencies: [
                .product(name: "ISO", package: "iso-publications"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
            ]
        ),
        .testTarget(
            name: "ISO 18004 Tests",
            dependencies: [
                .target(name: "ISO 18004"),
                .product(name: "IETF RFC 9923", package: "ietf-rfc-9923"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
