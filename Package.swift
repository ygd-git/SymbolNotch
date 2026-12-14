// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SymbolNotch",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "SymbolNotchCore", targets: ["SymbolNotchCore"]),
        .executable(name: "SymbolNotch", targets: ["SymbolNotchApp"])
    ],
    targets: [
        .target(
            name: "SymbolNotchCore",
            path: "Sources/SymbolNotchCore"
        ),
        .executableTarget(
            name: "SymbolNotchApp",
            dependencies: ["SymbolNotchCore"],
            path: "Sources/SymbolNotchApp"
        ),
        .testTarget(
            name: "SymbolNotchCoreTests",
            dependencies: ["SymbolNotchCore"],
            path: "Tests/SymbolNotchCoreTests"
        )
    ]
)
