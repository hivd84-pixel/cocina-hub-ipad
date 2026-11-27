// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "KitchenHub",
    platforms: [
        .macOS(.v13),
        .iOS(.v15)
    ],
    products: [
        .executable(name: "KitchenHub", targets: ["KitchenHub"])
    ],
    targets: [
        .executableTarget(
            name: "KitchenHub",
            path: "Sources/KitchenHub"
        )
    ]
)
