// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LeaveAtViaKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "LeaveAtViaKit", targets: ["LeaveAtViaKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-protobuf", from: "1.28.0"),
    ],
    targets: [
        .target(
            name: "LeaveAtViaKit",
            dependencies: [
                .product(name: "SwiftProtobuf", package: "swift-protobuf"),
            ],
            resources: [
                .copy("Transit/Resources/agencies.json"),
                .copy("Transit/Resources/gtfs-realtime.pb.swift"),
            ]
        ),
        .testTarget(
            name: "LeaveAtViaKitTests",
            dependencies: ["LeaveAtViaKit"],
            resources: [
                .copy("Fixtures"),
            ]
        ),
    ]
)
