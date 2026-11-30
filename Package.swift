// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WhySoSlow",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "WhySoSlowCore", targets: ["WhySoSlowCore"]),
        .executable(name: "whysoslow-probe", targets: ["whysoslow-probe"]),
    ],
    targets: [
        .target(name: "WhySoSlowCore", linkerSettings: [.linkedFramework("IOKit")]),
        .executableTarget(name: "whysoslow-probe", dependencies: ["WhySoSlowCore"]),
        .testTarget(name: "WhySoSlowCoreTests", dependencies: ["WhySoSlowCore"]),
    ]
)
