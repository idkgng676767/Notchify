// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Notchify",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/migueldeicaza/SwiftTerm.git", from: "1.99.6"),
    ],
    targets: [
        .executableTarget(
            name: "Notchify",
            dependencies: [
                .product(name: "SwiftTerm", package: "SwiftTerm"),
            ],
            path: "Sources/Notchify"
        ),
    ]
)
