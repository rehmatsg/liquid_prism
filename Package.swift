// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "liquid_prism",
    platforms: [
        .iOS("15.0")
    ],
    targets: [
        .target(
            name: "liquid_prism",
            path: "ios/liquid_prism/Sources/liquid_prism",
            exclude: [
                "ColorPickerChannel.swift",
                "LiquidPrismPlugin.swift",
                "LiquidPrismViewController.swift",
                "WireModels.swift"
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        ),
        .testTarget(
            name: "LiquidMenuTests",
            dependencies: ["liquid_prism"],
            path: "ios/liquid_prism/Tests/LiquidMenuTests"
        )
    ],
    swiftLanguageModes: [.v6]
)
