// swift-tools-version: 6.0
//
// Films real GlassKit controls for the GlassKit promo. Needs the GlassKit
// checkout at ~/Documents/dev/Swift/GlassKit (next to this repository's folder).

import PackageDescription

let package = Package(
    name: "Stage",
    platforms: [.macOS("26.0")],
    dependencies: [.package(path: "../../../../Swift/GlassKit")],
    targets: [
        .executableTarget(
            name: "Stage", dependencies: ["GlassKit"], swiftSettings: [.swiftLanguageMode(.v5)])
    ]
)
