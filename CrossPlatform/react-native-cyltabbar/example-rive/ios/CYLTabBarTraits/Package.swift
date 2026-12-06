// swift-tools-version:6.1
// [EN] Only asks for the engine traits (Xcode projects cannot name traits). UNVERIFIED (2026-12-06, never built).
// [CN] 仅用于声明引擎 trait（Xcode 工程无法指定 trait）。未验证（2026-12-06，从未编译）。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.1")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6", traits: [.defaults, "Rive", "SVGA"]),
    ],
    targets: [
        .target(name: "CYLTabBarTraits", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")]),
    ]
)
