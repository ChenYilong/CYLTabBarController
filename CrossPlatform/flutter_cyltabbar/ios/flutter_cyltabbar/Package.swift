// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "flutter_cyltabbar",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "flutter-cyltabbar", targets: ["flutter_cyltabbar"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        // [EN] The SwiftPM source mirror of CYLTabBarController. A path to this repository cannot work: Flutter links the plugin through a
        //      symlink (`.symlinks/plugins/...`), so `../../../..` resolves to the app's `ios/Flutter` folder. While developing the library,
        //      use the CocoaPods path in `example/ios/Podfile`.
        // [CN] CYLTabBarController 的 SwiftPM 源码镜像。指向本仓库的路径行不通：Flutter 通过符号链接（`.symlinks/plugins/...`）引用插件，
        //      `../../../..` 会落到应用的 `ios/Flutter` 目录。开发库时请用 `example/ios/Podfile` 里的 CocoaPods 路径。
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.4"),
    ],
    targets: [
        .target(
            name: "flutter_cyltabbar",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
                .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift"),
            ],
            cSettings: [
                .headerSearchPath("include/flutter_cyltabbar")
            ]
        )
    ]
)
