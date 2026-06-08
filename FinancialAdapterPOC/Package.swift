// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "FinancialAdapterPOC",
    platforms: [
        .macOS(.v26),
        .iOS(.v26),
    ],
    products: [
        .library(
            name: "FinancialAdapterLib",
            targets: ["FinancialAdapterLib"]
        ),
    ],
    targets: [
        // Library target — all models, tools, sessions, views (testable)
        .target(
            name: "FinancialAdapterLib",
            path: "Sources",
            exclude: ["App"],
            linkerSettings: [
                .linkedFramework("FoundationModels"),
            ]
        ),
        // Executable target — SwiftUI app entry point
        .executableTarget(
            name: "FinancialAdapterApp",
            dependencies: ["FinancialAdapterLib"],
            path: "Sources/App",
            linkerSettings: [
                .linkedFramework("FoundationModels"),
            ]
        ),
        // Test target
        .testTarget(
            name: "FinancialAdapterPOCTests",
            dependencies: ["FinancialAdapterLib"],
            path: "Tests"
        ),
    ]
)
