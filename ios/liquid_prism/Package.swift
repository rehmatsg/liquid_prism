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
    products: [
        .library(name: "liquid-prism", targets: ["liquid_prism"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "liquid_prism",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ],
            swiftSettings: privateAPISettings
        )
    ],
    swiftLanguageModes: [.v6]
)
