// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Campanadas",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        .library(name: "CampanadasCore", targets: ["CampanadasCore"]),
        .library(name: "CampanadasUI", targets: ["CampanadasUI"]),
        .executable(name: "Campanadas", targets: ["Campanadas"]),
        .executable(name: "CampanadasCoreCheck", targets: ["CampanadasCoreCheck"]),
    ],
    dependencies: [
        .package(url: "https://github.com/googleads/swift-package-manager-google-mobile-ads.git", exact: "13.13.0"),
        .package(url: "https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git", exact: "3.1.0"),
    ],
    targets: [
        .target(name: "CampanadasCore", resources: [.process("Resources")]),
        .target(
            name: "CampanadasUI",
            dependencies: [
                "CampanadasCore",
                .product(name: "GoogleMobileAds", package: "swift-package-manager-google-mobile-ads", condition: .when(platforms: [.iOS])),
                .product(name: "GoogleUserMessagingPlatform", package: "swift-package-manager-google-user-messaging-platform", condition: .when(platforms: [.iOS])),
            ],
            resources: [.process("Resources")]
        ),
        .executableTarget(
            name: "Campanadas",
            dependencies: ["CampanadasUI"]
        ),
        .executableTarget(
            name: "CampanadasCoreCheck",
            dependencies: ["CampanadasCore", "CampanadasUI"]
        ),
        .testTarget(
            name: "CampanadasCoreTests",
            dependencies: ["CampanadasCore"],
            path: "tests/CampanadasCoreTests"
        ),
        .testTarget(
            name: "CampanadasUITests",
            dependencies: ["CampanadasUI"],
            path: "tests/CampanadasUITests"
        ),
    ]
)
