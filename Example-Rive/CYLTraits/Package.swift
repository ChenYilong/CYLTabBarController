// swift-tools-version:6.1
// [EN] An Xcode project cannot name package traits: this local package asks for them. UNVERIFIED (written 2026-12-06, never built).
// [CN] Xcode 工程无法指定 package trait：由这个本地包声明。未验证（2026-12-06 编写，从未编译）。
import PackageDescription

let package = Package(
    name: "CYLDemoTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLDemoTraits", targets: ["CYLDemoTraits"])],
    dependencies: [
        .package(name: "CYLTabBarController", path: "../..", traits: [.defaults, "Rive", "PAG", "SVGA"]),
    ],
    targets: [
        .target(name: "CYLDemoTraits", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController")]),
    ]
)
