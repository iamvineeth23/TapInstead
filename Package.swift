// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "TapInstead",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "TapInsteadLib",
            targets: ["TapInsteadLib"]
        )
    ],
    targets: [
        .target(name: "TapInsteadLib"),
        .testTarget(
            name: "TapInsteadTests",
            dependencies: ["TapInsteadLib"]
        )
    ]
)
