// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FarwingCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "FarwingProtocol", targets: ["FarwingProtocol"]),
        .library(name: "FarwingNetwork", targets: ["FarwingNetwork"]),
        .library(name: "FarwingSessionCore", targets: ["FarwingSessionCore"])
    ],
    targets: [
        .target(name: "FarwingProtocol"),
        .target(name: "FarwingNetwork", dependencies: ["FarwingProtocol"]),
        .target(name: "FarwingSessionCore", dependencies: ["FarwingProtocol", "FarwingNetwork"]),
        .testTarget(name: "FarwingProtocolTests", dependencies: ["FarwingProtocol", "FarwingNetwork"]),
        .testTarget(name: "FarwingSessionCoreTests", dependencies: ["FarwingProtocol", "FarwingSessionCore"])
    ],
    swiftLanguageVersions: [.v5]
)
