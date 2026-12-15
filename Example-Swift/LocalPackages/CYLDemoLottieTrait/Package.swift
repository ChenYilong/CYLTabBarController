// swift-tools-version:6.1
// [EN] Why this package exists: CollectionViewClassifyMenu asks for CYLTabBarController-Swift with `traits: []`. When the
//      demo links the local checkout instead (LocalPackages/CYLTabBarController-Swift, a path dependency), that request
//      turns the `Lottie` trait off for the whole graph, and the Xcode project's own reference names no traits (choosing
//      traits from Xcode is not tested, docs/Swift-Package-On-Demand-Engines.md). This
//      package names `Lottie` explicitly, so the Lottie tab animations stay on (measured: `-DCYL_LOTTIE` back in the build log).
// [CN] 为什么需要本包：CollectionViewClassifyMenu 以 `traits: []` 依赖 CYLTabBarController-Swift。Demo 改为链接本地仓库
//      （LocalPackages/CYLTabBarController-Swift，路径依赖）后，这个请求会关闭整个依赖图的 `Lottie` trait，而 Xcode 工程自身的
//      包引用未指定 trait（从 Xcode 选择 trait 未测试，见 docs/Swift-Package-On-Demand-Engines.md）。本包显式开启 `Lottie`，Lottie 标签动画因此保持开启（实测：构建日志中重新出现 `-DCYL_LOTTIE`）。
import PackageDescription

let package = Package(
    name: "CYLDemoLottieTrait",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "CYLDemoLottieTrait", targets: ["CYLDemoLottieTrait"])
    ],
    dependencies: [
        .package(path: "../CYLTabBarController-Swift", traits: ["Lottie"])
    ],
    targets: [
        .target(
            name: "CYLDemoLottieTrait",
            dependencies: [
                .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")
            ]
        )
    ]
)
