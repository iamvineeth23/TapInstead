// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "MagicTap",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "MouseToucherLib",
            targets: ["MouseToucherLib"]
        )
    ],
    targets: [
        .target(name: "MouseToucherLib"),
        .testTarget(
            name: "MouseToucherTests",
            dependencies: ["MouseToucherLib"]
        )
    ]
)
