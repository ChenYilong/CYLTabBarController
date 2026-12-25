// swift-tools-version:6.1
// [EN] The root demo: asks for the PAG and Rive traits (an Xcode project cannot name traits).
// [CN] 根示例：声明 PAG 与 Rive trait（Xcode 工程无法指定 trait）。
// [EN] The library is the local checkout, so it can be debugged from the example. The symlink gives the path package the
//      mirror's name (CYLTabBarController-Swift), so it replaces the mirror that other packages in this graph ask for.
// [CN] 库使用本地仓库源码，便于在示例中调试。软链接使本地包与镜像同名（CYLTabBarController-Swift），从而替代依赖图中其他包所要求的镜像。
import PackageDescription

let package = Package(
    name: "CYLDemoTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLDemoTraits", targets: ["CYLDemoTraits"])],
    dependencies: [
        .package(path: "../../Example-Swift/LocalPackages/CYLTabBarController-Swift", traits: [.defaults, "PAG", "Rive"]),
        // [EN] Listed here too: the project also lists the library's folder, which makes it a root package, and Swift
        //      Package Manager does not fetch a root package's trait-gated packages for another package's traits.
        // [CN] 这里也列出：工程同时列出了库的文件夹，使它成为根包，而 Swift Package Manager 不会因为另一个包的 trait
        //      去下载根包中按 trait 引入的依赖包。
        .package(url: "https://github.com/libpag/pag-ios.git", from: "4.5.106"),
        .package(url: "https://github.com/rive-app/rive-ios.git", from: "6.29.0"),
    ],
    targets: [
        .target(name: "CYLDemoTraits", dependencies: [
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
            .product(name: "libpag", package: "pag-ios"),
            .product(name: "RiveRuntime", package: "rive-ios"),
        ]),
    ]
)
