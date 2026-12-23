// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ietf-rfc-7578",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "IETF RFC 7578",
            targets: ["IETF RFC 7578"]
        ),
        .library(
            name: "IETF RFC 7578 Foundation Integration",
            targets: ["IETF RFC 7578 Foundation Integration"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2045", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-2046",
            branch: "main",
            traits: [.trait(name: "Coder")]
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2183", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 7578",
            dependencies: [
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045"),
                .product(name: "IETF RFC 2046", package: "ietf-rfc-2046"),
                .product(name: "IETF RFC 2183", package: "ietf-rfc-2183"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
            ]
        ),
        .target(
            name: "IETF RFC 7578 Foundation Integration",
            dependencies: [
                .target(name: "IETF RFC 7578"),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045"),
                .product(
                    name: "IETF RFC 2045 Foundation Integration",
                    package: "ietf-rfc-2045"
                ),
                .product(name: "IETF RFC 2183", package: "ietf-rfc-2183"),
                .product(
                    name: "IETF RFC 2183 Foundation Integration",
                    package: "ietf-rfc-2183"
                ),
            ]
        ),
        .testTarget(
            name: "IETF RFC 7578 Tests",
            dependencies: [
                .target(name: "IETF RFC 7578"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045"),
                .product(name: "IETF RFC 2046", package: "ietf-rfc-2046"),
                .product(name: "IETF RFC 2183", package: "ietf-rfc-2183"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
            ]
        ),
        .testTarget(
            name: "IETF RFC 7578 Foundation Integration Tests",
            dependencies: [
                .target(name: "IETF RFC 7578"),
                .target(name: "IETF RFC 7578 Foundation Integration"),
                .product(name: "IETF RFC 2045", package: "ietf-rfc-2045"),
                .product(name: "IETF RFC 2183", package: "ietf-rfc-2183"),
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
