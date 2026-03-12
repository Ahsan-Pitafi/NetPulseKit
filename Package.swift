// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "NetPulseKit",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "NetPulseKit",
            targets: ["NetPulseKit"]
        )
    ],
    targets: [
        .target(
            name: "NetPulseKit"
        ),
        .testTarget(
            name: "NetPulseKitTests",
            dependencies: ["NetPulseKit"]
        )
    ]
)
