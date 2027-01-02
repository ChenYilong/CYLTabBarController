// swift-tools-version: 6.1
// [EN] The React Native component for apps that use Swift Package Manager (`npx react-native spm add`). Started from
//      `npx react-native spm scaffold` (React Native 0.88.0) and edited by hand. In a checkout that pins the library locally (`example/ios/CYLTabBarTraits`),
//      the tab bar comes from the local path; the npm package has no `example/` and uses the published mirror.
//      The two relative paths are where React Native's autolinking links this folder (`build/generated/autolinking/libs/Cyltabbar`).
//      `Cyltabbar.podspec` stays: React Native's CLI registers an iOS library only when a podspec exists.
//      Built by CI: "React Native example iOS (Firebase SDK)" built and ran the demo on macos-26 (run 53254661436, head 3c0378870, 2027-01-02).
// [CN] 供使用 Swift Package Manager 的 React Native App（`npx react-native spm add`）。由 `spm scaffold`（0.88.0）生成后手工修改。
//      在固定本地库的检出中（`example/ios/CYLTabBarTraits`），TabBar 取自本地路径；npm 包不含 `example/`，使用已发布镜像。
//      两个相对路径对应自动链接放置本目录的位置。保留 `Cyltabbar.podspec`：React Native CLI 只有找到 podspec 才会注册 iOS 库。
//      CI 已编译：“React Native example iOS (Firebase SDK)” 在 macos-26 上编译并运行了演示（运行 53254661436，head 3c0378870，2027-01-02）。
import Foundation
import PackageDescription

let tabBar = "CYLTabBarController-Swift"
// [EN] In this repository's checkout the example's `CYLTabBarTraits` links the library by the local path `Example-Swift/LocalPackages/CYLTabBarController-Swift`.
//      The same local path is used here, so the graph has one `cyltabbarcontroller-swift` (no "Conflicting identity"). The npm package does not ship
//      `example/`, so an app that installs it still gets the mirror below.
// [CN] 在本仓库的检出中，示例的 `CYLTabBarTraits` 以本地路径 `Example-Swift/LocalPackages/CYLTabBarController-Swift` 引用库。这里使用同一本地路径，
//      依赖图中只有一个 `cyltabbarcontroller-swift`（不再出现 “Conflicting identity”）。npm 包不含 `example/`，所以安装它的 App 仍使用下面的镜像。
let packageFolder = URL(fileURLWithPath: Context.packageDirectory).resolvingSymlinksInPath()
let localLibraryFolder = packageFolder.appendingPathComponent("../../Example-Swift/LocalPackages/\(tabBar)").standardized
let examplePinsLocalLibrary = FileManager.default.fileExists(atPath: packageFolder.appendingPathComponent("example/ios/CYLTabBarTraits/Package.swift").path)
    && FileManager.default.fileExists(atPath: localLibraryFolder.appendingPathComponent("Package.swift").path)
let tabBarDependency: Package.Dependency = examplePinsLocalLibrary
    ? .package(path: localLibraryFolder.path)
    : .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6")
let flags: [CSetting] = [.headerSearchPath("ios"), .headerSearchPath("."), .unsafeFlags(["-include", "react-native-spm-prefix.h"])]

let package = Package(
    name: "Cyltabbar",
    platforms: [.iOS("15.1")],
    products: [.library(name: "Cyltabbar", targets: ["Cyltabbar"])],
    dependencies: [
        .package(name: "ReactNative", path: "../../../../xcframeworks"),
        .package(name: "React-GeneratedCode", path: "../../../ios"),
        tabBarDependency,
    ],
    targets: [
        .target(
            name: "Cyltabbar",
            dependencies: [
                .product(name: "ReactHeaders", package: "ReactNative"),
                .product(name: "ReactNativeHeaders", package: "ReactNative"),
                .product(name: "ReactNativeDependenciesHeaders", package: "ReactNative"),
                .product(name: "ReactAppHeaders", package: "React-GeneratedCode"),
                .product(name: "CYLTabBarController", package: tabBar),
                .product(name: "CYLAnimatedItem", package: tabBar),
                .product(name: "CYLBadge", package: tabBar),
                .product(name: "CYLUtilsKit", package: tabBar),
            ],
            path: ".",
            // [EN] The target is the whole folder, so everything but the sources is excluded: otherwise SwiftPM takes the localized files of
            //      `node_modules` and the examples as resources ("multiple resources named ...").
            // [CN] 本 target 的目录是整个文件夹，所以排除四个源文件以外的一切：否则 SwiftPM 会把 `node_modules` 与示例中的本地化文件当作资源（“multiple resources named …”）。
            exclude: ["node_modules", "example", "example-pag", "example-rive", "android", "src", ".yarn", "LICENSE", "README.md", "babel.config.mjs",
                      "package.json", "tsconfig.json", "tsconfig.build.json", "turbo.json", "react-native.config.js", "Cyltabbar.podspec", "yarn.lock"],
            sources: [
                "ios/CyltabbarAnimationView.h",
                "ios/CyltabbarAnimationView.mm",
                "ios/CyltabbarView.h",
                "ios/CyltabbarView.mm",
                "ios/CyltabbarSwiftBridge.h",
                "ios/CyltabbarSwiftBridge.m",
            ],
            publicHeadersPath: "ios",
            cSettings: flags,
            cxxSettings: [
                .headerSearchPath("ios"), .headerSearchPath("."),
                // [EN] No C++ modules: `@import` of the Swift modules is only in CyltabbarSwiftBridge.m. [CN] 不开启 C++ modules：Swift 模块的 `@import` 只在 CyltabbarSwiftBridge.m 中。
                .unsafeFlags(["-include", "react-native-spm-prefix.h"]),
                .define("DEBUG", .when(configuration: .debug)),
                .define("NDEBUG", .when(configuration: .release)),
            ],
            linkerSettings: [.linkedFramework("UIKit"), .linkedFramework("Foundation"), .linkedFramework("CoreGraphics")]
        ),
    ],
    cxxLanguageStandard: .cxx20
)
