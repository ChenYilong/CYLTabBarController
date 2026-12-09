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
        // [EN] The engine packages are named here too: the component asks for CYLTabBarController-Swift without traits, and Swift 6.3 (Xcode 26)
        //      then leaves a trait's package out of the graph and stops with "exhausted attempts to resolve the dependencies graph"
        //      (scripts/spm-trait-helpers-resolve.sh).
        // [CN] 这里也直接声明引擎包：组件依赖 CYLTabBarController-Swift 时没有写 trait，Swift 6.3（Xcode 26）会因此把 trait 的依赖包漏在依赖图之外，
        //      并报错 "exhausted attempts to resolve the dependencies graph"（scripts/spm-trait-helpers-resolve.sh）。
        .package(url: "https://github.com/rive-app/rive-ios.git", from: "6.29.0"),
        .package(url: "https://github.com/jfyGiveMeFive/SVGAPlayer-Lite.git", from: "1.0.8"),
    ],
    targets: [
        .target(name: "CYLTabBarTraits", dependencies: [
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
            .product(name: "RiveRuntime", package: "rive-ios"),
            .product(name: "SVGAPlayerLite", package: "SVGAPlayer-Lite"),
        ]),
    ]
)
