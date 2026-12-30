// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "InspectionApp",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "InspectionCore", targets: ["InspectionCore"]),
        .library(name: "InspectionUI", targets: ["InspectionUI"]),
    ],
    targets: [
        .target(name: "InspectionCore"),
        .target(name: "InspectionUI", dependencies: ["InspectionCore"]),
        .testTarget(name: "InspectionCoreTests", dependencies: ["InspectionCore"]),
    ]
)
