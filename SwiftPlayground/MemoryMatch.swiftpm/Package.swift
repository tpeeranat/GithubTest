// swift-tools-version: 5.8

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "MemoryMatch",
    platforms: [
        .iOS("16.0")
    ],
    products: [
        .iOSApplication(
            name: "MemoryMatch",
            targets: ["AppModule"],
            bundleIdentifier: "com.example.memorymatch",
            displayVersion: "1.0",
            bundleVersion: "1",
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ]
)
