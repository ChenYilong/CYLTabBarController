// swift-tools-version:6.1
// [EN] The root demo: asks for the Rive trait (an Xcode project cannot name traits). PAG is off: its engine (package pag-ios) is not downloaded or built.
// [CN] 根示例：声明 Rive trait（Xcode 工程无法指定 trait）。PAG 已关闭：不下载也不编译其引擎（pag-ios 包）。
// [EN] The library is the local checkout, so it can be debugged from the example. The symlink gives the path package the
//      mirror's name (CYLTabBarController-Swift), so it replaces the mirror that other packages in this graph ask for.
// [CN] 库使用本地仓库源码，便于在示例中调试。软链接使本地包与镜像同名（CYLTabBarController-Swift），从而替代依赖图中其他包所要求的镜像。
import PackageDescription

let package = Package(
    name: "CYLDemoTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLDemoTraits", targets: ["CYLDemoTraits"])],
    dependencies: [
        .package(path: "../../Example-Swift/LocalPackages/CYLTabBarController-Swift", traits: [.defaults, "Rive"]),
    ],
    targets: [
        .target(name: "CYLDemoTraits", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")]),
    ]
)
