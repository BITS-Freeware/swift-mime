// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MIME",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
    ],
    products: [
        .library(name: "MIME", targets: ["MIME"]),
    ],
    targets: [
        .target(
            name: "MIME",
            path: "Sources/MIME"
        ),
        .testTarget(
            name: "MIMETests",
            dependencies: ["MIME"],
            path: "Tests",
            resources: [
                .copy("Fixtures"),
            ]
        ),
        .executableTarget(
            name: "Benchmark",
            dependencies: ["MIME"],
            path: "Sources/Benchmark"
        ),
    ]
)
