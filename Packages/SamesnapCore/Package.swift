// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SamesnapCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "SamesnapCore", targets: ["SamesnapCore"])],
    targets: [
        .target(name: "SamesnapCore"),
        .testTarget(name: "SamesnapCoreTests", dependencies: ["SamesnapCore"]),
    ]
)
