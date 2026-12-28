// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BE7000CafeMac",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "BE7000CafeMac", targets: ["BE7000CafeMac"])
    ],
    targets: [
        .executableTarget(
            name: "BE7000CafeMac",
            path: "Sources"
        )
    ]
)
