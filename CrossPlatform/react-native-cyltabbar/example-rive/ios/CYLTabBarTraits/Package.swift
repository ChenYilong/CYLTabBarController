// swift-tools-version:6.1
// [EN] Only asks for the engine traits (Xcode projects cannot name traits). The local-path graph resolves in scripts/spm-trait-helpers-resolve.sh (2026-12-24); not built with Xcode since it took the local path. Earlier, on the mirror: built for the simulator on a Mac (Xcode 27.2, 2026-12-12, not launched).
// [CN] 仅用于声明引擎 trait（Xcode 工程无法指定 trait）。本地路径的依赖图可由 scripts/spm-trait-helpers-resolve.sh 解析（2026-12-24）；改为本地路径后未用 Xcode 构建。此前用镜像时已在 Mac 上为模拟器构建（Xcode 27.2，2026-12-12，未启动）。
// [EN] The library is the local checkout, so it can be debugged from the example. The symlink gives the path package the
//      mirror's name (CYLTabBarController-Swift), so it replaces the mirror that other packages in this graph ask for.
// [CN] 库使用本地仓库源码，便于在示例中调试。软链接使本地包与镜像同名（CYLTabBarController-Swift），从而替代依赖图中其他包所要求的镜像。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.1")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(path: "../../../../../Example-Swift/LocalPackages/CYLTabBarController-Swift", traits: [.defaults, "Rive", "SVGA"]),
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
