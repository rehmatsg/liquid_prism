// swift-tools-version: 6.0

import PackageDescription

let privateAPIOptOut = "LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS"
let privateAPISettings: [SwiftSetting] =
    Context.environment[privateAPIOptOut, default: ""].isEmpty ? [] : [.define(privateAPIOptOut)]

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
            ],
            swiftSettings: privateAPISettings
        ),
        .testTarget(
            name: "LiquidMenuTests",
            dependencies: ["liquid_prism"],
            path: "ios/liquid_prism/Tests/LiquidMenuTests",
            swiftSettings: privateAPISettings
        )
    ],
    swiftLanguageModes: [.v6]
)
