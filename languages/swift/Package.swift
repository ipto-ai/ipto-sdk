// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IptoNetwork",
    platforms: [.macOS(.v12)],
    products: [.library(name: "IptoNetwork", targets: ["IptoNetwork"])],
    targets: [
        .target(name: "IptoNetwork"),
        .testTarget(name: "IptoNetworkTests", dependencies: ["IptoNetwork"])
    ]
)
