// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CornerTime",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "CornerTime", targets: ["CornerTime"])],
    targets: [
        .target(name: "CornerTimeCore"),
        .executableTarget(name: "CornerTime", dependencies: ["CornerTimeCore"]),
        .testTarget(name: "CornerTimeCoreTests", dependencies: ["CornerTimeCore"])
    ]
)
