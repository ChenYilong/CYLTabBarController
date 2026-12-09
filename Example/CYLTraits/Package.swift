// swift-tools-version:6.1
// [EN] The root demo (published mirror, not the local sources): asks for the PAG and Rive traits. UNVERIFIED (written 2026-12-06, never built).
// [CN] 根示例（使用已发布镜像而非本地源码）：声明 PAG 与 Rive trait。未验证（2026-12-06 编写，从未编译）。
import PackageDescription

let package = Package(
    name: "CYLDemoTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLDemoTraits", targets: ["CYLDemoTraits"])],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6", traits: [.defaults, "PAG", "Rive"]),
    ],
    targets: [
        .target(name: "CYLDemoTraits", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")]),
    ]
)
