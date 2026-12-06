// swift-tools-version: 6.1
// [EN] The React Native component for apps that use Swift Package Manager (`npx react-native spm add`). Started from
//      `npx react-native spm scaffold` (React Native 0.88.0) and edited by hand: the tab bar comes from the published mirror.
//      The two relative paths are where React Native's autolinking links this folder (`build/generated/autolinking/libs/Cyltabbar`).
//      `Cyltabbar.podspec` stays: React Native's CLI registers an iOS library only when a podspec exists.
//      UNVERIFIED (2026-12-06, never built).
// [CN] 供使用 Swift Package Manager 的 React Native App（`npx react-native spm add`）。由 `spm scaffold`（0.88.0）生成后手工修改：
//      TabBar 取自已发布镜像。两个相对路径对应自动链接放置本目录的位置。保留 `Cyltabbar.podspec`：React Native CLI 只有找到 podspec
//      才会注册 iOS 库。未验证（2026-12-06，从未编译）。
import PackageDescription

let tabBar = "CYLTabBarController-Swift"
let flags: [CSetting] = [.headerSearchPath("ios"), .headerSearchPath("."), .unsafeFlags(["-include", "react-native-spm-prefix.h"])]

let package = Package(
    name: "Cyltabbar",
    platforms: [.iOS("15.1")],
    products: [.library(name: "Cyltabbar", targets: ["Cyltabbar"])],
    dependencies: [
        .package(name: "ReactNative", path: "../../../../xcframeworks"),
        .package(name: "React-GeneratedCode", path: "../../../ios"),
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6"),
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
            sources: [
                "ios/CyltabbarAnimationView.h",
                "ios/CyltabbarAnimationView.mm",
                "ios/CyltabbarView.h",
                "ios/CyltabbarView.mm",
            ],
            publicHeadersPath: "ios",
            cSettings: flags,
            cxxSettings: [
                .headerSearchPath("ios"), .headerSearchPath("."),
                // [EN] `@import` in Objective-C++ needs C++ modules. [CN] Objective-C++ 中的 `@import` 需要开启 C++ modules。
                .unsafeFlags(["-include", "react-native-spm-prefix.h", "-fmodules", "-fcxx-modules"]),
                .define("DEBUG", .when(configuration: .debug)),
                .define("NDEBUG", .when(configuration: .release)),
            ],
            linkerSettings: [.linkedFramework("UIKit"), .linkedFramework("Foundation"), .linkedFramework("CoreGraphics")]
        ),
    ],
    cxxLanguageStandard: .cxx20
)
