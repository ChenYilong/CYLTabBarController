// swift-tools-version:6.1
// [EN] An Xcode project cannot name package traits: this local package asks for them. UNVERIFIED (written 2026-12-06, never built).
// [CN] Xcode 工程无法指定 package trait：由这个本地包声明。未验证（2026-12-06 编写，从未编译）。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6", traits: [.defaults, "Rive", "SVGA"]),
    ],
    targets: [
        .target(name: "CYLTabBarTraits", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")]),
    ]
)
