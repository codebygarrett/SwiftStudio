// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SwiftStudio",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "SwiftStudio", targets: ["SwiftStudio"]),
        .library(name: "SwiftStudioCore", targets: ["SwiftStudioCore"]),
    ],
    dependencies: [
        // MCP Framework - macro-driven, type-safe
        .package(url: "https://github.com/Cocoanetics/SwiftMCP.git", branch: "main"),

        // Xcode Project Manipulation
        .package(url: "https://github.com/tuist/xcodeproj.git", from: "8.0.0"),

        // Swift Syntax for Code Generation
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "602.0.0-latest"),
    ],
    targets: [
        // Main Executable
        .executableTarget(
            name: "SwiftStudio",
            dependencies: [
                "SwiftStudioCore",
                .product(name: "SwiftMCP", package: "SwiftMCP"),
            ]
        ),

        // Core Library with all tools
        .target(
            name: "SwiftStudioCore",
            dependencies: [
                .product(name: "SwiftMCP", package: "SwiftMCP"),
                .product(name: "XcodeProj", package: "xcodeproj"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ]
        ),

        // Tests
        .testTarget(
            name: "SwiftStudioTests",
            dependencies: ["SwiftStudioCore"]
        ),
    ]
)
