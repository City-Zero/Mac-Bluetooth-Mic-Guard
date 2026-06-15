// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MacBluetoothMicGuard",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "MacBluetoothMicGuard",
            path: "Sources/MacBluetoothMicGuard"
        )
    ]
)
