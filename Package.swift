// swift-tools-version: 5.9
// M3EKit: Material 3 Expressive for native SwiftUI apps.
// Sources are under Sources/M3EKit. react-native-m3ekit copies them via scripts/sync-swift.mjs.
import PackageDescription

let package = Package(
  name: "M3EKit",
  platforms: [
    .iOS("16.4"),
    .macOS("13.3"),
    .visionOS(.v1),
  ],
  products: [
    .library(name: "M3EKit", targets: ["M3EKit"]),
  ],
  targets: [
    .target(name: "M3EKit", path: "Sources/M3EKit"),
    .testTarget(name: "M3EKitTests", dependencies: ["M3EKit"], path: "Tests/M3EKitTests"),
  ]
)
