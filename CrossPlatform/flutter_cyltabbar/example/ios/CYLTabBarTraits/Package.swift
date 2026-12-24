// swift-tools-version:6.1
// [EN] An Xcode project cannot name package traits: this local package asks for them. Resolves with Swift 6.3 (scripts/spm-trait-helpers-resolve.sh, 2026-12-10); UNVERIFIED beyond that: never built.
// [CN] Xcode 工程无法指定 package trait：由这个本地包声明。可用 Swift 6.3 解析（scripts/spm-trait-helpers-resolve.sh，2026-12-10）；除此之外未验证：从未编译。
// [EN] The library is the local checkout, so it can be debugged from the example. The symlink gives the path package the
//      mirror's name (CYLTabBarController-Swift), so it replaces the mirror that other packages in this graph ask for.
// [CN] 库使用本地仓库源码，便于在示例中调试。软链接使本地包与镜像同名（CYLTabBarController-Swift），从而替代依赖图中其他包所要求的镜像。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(path: "../../../../../Example-Swift/LocalPackages/CYLTabBarController-Swift", traits: [.defaults, "Rive"]),
        // [EN] The engine packages are named here too: the component asks for CYLTabBarController-Swift without traits, and Swift 6.3 (the failure also seen with Xcode 26.6 on CI)
        //      then leaves a trait's package out of the graph and stops with "exhausted attempts to resolve the dependencies graph"
        //      (scripts/spm-trait-helpers-resolve.sh).
        // [CN] 这里也直接声明引擎包：组件依赖 CYLTabBarController-Swift 时没有写 trait，Swift 6.3（CI 上的 Xcode 26.6 也出现同样的失败）会因此把 trait 的依赖包漏在依赖图之外，
        //      并报错 "exhausted attempts to resolve the dependencies graph"（scripts/spm-trait-helpers-resolve.sh）。
        .package(url: "https://github.com/rive-app/rive-ios.git", from: "6.29.0"),
    ],
    targets: [
        .target(name: "CYLTabBarTraits", dependencies: [
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
            .product(name: "RiveRuntime", package: "rive-ios"),
        ]),
    ]
)
