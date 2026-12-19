// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MacCleanLock",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "MacCleanLockCore",
            targets: ["MacCleanLockCore"]
        ),
        .executable(
            name: "MacCleanLock",
            targets: ["MacCleanLock"]
        )
    ],
    targets: [
        .target(
            name: "MacCleanLockCore",
            path: "Sources/MacCleanLockCore"
        ),
        .executableTarget(
            name: "MacCleanLock",
            dependencies: ["MacCleanLockCore"],
            path: "Sources/MacCleanLock",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "MacCleanLockCoreTests",
            dependencies: ["MacCleanLockCore"],
            path: "Tests/MacCleanLockCoreTests"
        )
    ],
    swiftLanguageModes: [.v5]
)
