// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VConv",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "VConvCore"),
        .executableTarget(name: "VConv", dependencies: ["VConvCore"]),
        .testTarget(name: "VConvCoreTests", dependencies: ["VConvCore"]),
    ]
)
