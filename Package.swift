// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SkyWarsCore",
    platforms: [
        .iOS(.v18),
        .macOS(.v14)
    ],
    products: [
        .library(name: "SkyWarsCore", targets: ["SkyWarsCore"])
    ],
    targets: [
        .target(
            name: "SkyWarsCore",
            path: "Sources/SkyWarsCore"
        ),
        .testTarget(
            name: "SkyWarsCoreTests",
            dependencies: ["SkyWarsCore"],
            path: "Tests/SkyWarsCoreTests"
        )
    ]
)
