// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WSBleSDK",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "WSBleSDK",
            targets: ["WSBleSDK"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "WSBleSDK",
            path: "libs/ios/WSBleSDK.xcframework"
        ),
    ]
)
