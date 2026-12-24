// swift-tools-version:6.1
// [EN] An Xcode project cannot name package traits: this local package asks for them. Resolves with Swift 6.3 (scripts/spm-trait-helpers-resolve.sh, 2026-12-10); built for the simulator on a Mac (Xcode 27.2, 2026-12-10, not launched); never built on CI.
// [CN] Xcode 工程无法指定 package trait：由这个本地包声明。可用 Swift 6.3 解析（scripts/spm-trait-helpers-resolve.sh，2026-12-10）；已在 Mac 上为模拟器构建（Xcode 27.2，2026-12-10，未启动）；从未在 CI 上构建。
// [EN] The library comes from the mirror, not from a local path: this example ships inside the pub.dev package
//      cyl_tab_bar_controller, where a path into this repository does not exist (docs/instructions/dependencies.md, rule 4).
// [CN] 库取自镜像而非本地路径：本示例随 pub.dev 包 cyl_tab_bar_controller 一起发布，包内不存在指向本仓库的路径
//      （docs/instructions/dependencies.md 规则 4）。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6", traits: [.defaults, "Rive", "SVGA"]),
        // [EN] The engine packages are named here too: the component asks for CYLTabBarController-Swift without traits, and Swift 6.3 (the failure also seen with Xcode 26.6 on CI)
        //      then leaves a trait's package out of the graph and stops with "exhausted attempts to resolve the dependencies graph"
        //      (scripts/spm-trait-helpers-resolve.sh).
        // [CN] 这里也直接声明引擎包：组件依赖 CYLTabBarController-Swift 时没有写 trait，Swift 6.3（CI 上的 Xcode 26.6 也出现同样的失败）会因此把 trait 的依赖包漏在依赖图之外，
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
