// swift-tools-version:6.1
// The swift-tools-version declares the minimum version of Swift required to build this package. 6.1 is needed for package traits
// (docs/Swift-Package-On-Demand-Engines.md): the trait `Lottie` is on by default; `traits: []` drops lottie-spm from the download and the build.

import PackageDescription

// SPM mirrors the CocoaPods `CYLFlatDesignTabBar` subspec: Core + FlatDesign + LottieSwift.
// SPM cannot share one set of sources between several products, so there is no Core-only variant.
let package = Package(
    name: "CYLTabBarController",
    // The resource bundle (localized strings, see `CYLResourceBundle()`) is `CYLTabBarController/Resources/CYLTabBarController.bundle`.
    defaultLocalization: "en",
    platforms: [
        // lottie-ios 4.x requires iOS 13.
        .iOS(.v15),
    ],
    products: [
        .library(name: "CYLTabBarController", targets: ["CYLTabBarController", "CYLTabBarControllerEngine"]),
        // [EN] The animated item component on its own (CocoaPods `CYLAnimatedItem` pod, docs/Animated-Item.md): the view, its
        //      placeholder bundle and the animation engine, without the tab bar.
        // [CN] 单独的动效条目组件（CocoaPods `CYLAnimatedItem` pod，docs/Animated-Item.md）：视图、占位图资源包与动画引擎，不含 TabBar。
        .library(name: "CYLAnimatedItem", targets: ["CYLAnimatedItem", "CYLAnimatedItemViews", "CYLAnimatedItemEngines"]),
        // [EN] The two layers below the component (docs/Animated-Item-Badge.md, step 9): CYLUtilsKit (macros' Swift side, themes, localization, the
        //      library bundle; the only target that depends on the lifecycle library, D8) and CYLBadge on top of it. Each layer's Objective-C
        //      declarations are a C target of their own (CYLUtilsObjC, CYLBadgeObjC), so none of them reaches the tab bar.
        // [CN] 组件之下的两层（docs/Animated-Item-Badge.md，第 9 步）：CYLUtilsKit（主题、本地化、库资源包；唯一依赖生命周期库的 target，D8）与其上的 CYLBadge。
        //      每一层的 Objective-C 声明是各自独立的 C target（CYLUtilsObjC、CYLBadgeObjC），都不依赖 TabBar。
        .library(name: "CYLUtilsKit", targets: ["CYLUtilsKit"]),
        .library(name: "CYLBadge", targets: ["CYLBadge"]),
        // [EN] The glass tab bar for iOS 15 to 25 (docs/Liquid-Glass-Robustness.md, "Fluid style parity"). Add this product and enable the trait
        //      `LegacyGlass`; without the trait it has no code. No other product depends on it.
        // [CN] iOS 15 至 25 的玻璃 TabBar（docs/Liquid-Glass-Robustness.md，"Fluid style parity"）。需添加本产品并开启 trait `LegacyGlass`；
        //      未开启时没有任何代码。其他产品都不依赖它。
        .library(name: "CYLTabBarControllerLegacyGlass", targets: ["CYLTabBarControllerLegacyGlass"]),
    ],
    // [EN] `Lottie` (on by default): the Lottie 4 player and its package lottie-spm. A consumer that wants no Lottie writes `traits: []`; the tab bar then
    //      shows static images and the other engines' animators stay inactive, as with the CocoaPods core without an animation subspec.
    // [CN] `Lottie`（默认开启）：Lottie 4 播放器及其依赖包 lottie-spm。不要 Lottie 的使用方写 `traits: []`；TabBar 此时显示静态图片，
    //      与 CocoaPods 不带动画子库的 Core 相同。
    traits: [
        .default(enabledTraits: ["Lottie"]),
        .trait(name: "Lottie", description: "The Lottie 4 animation player (package lottie-spm)."),
        // [EN] `Rive` (off by default): the Rive player and its package rive-ios (RiveRuntime, a binary XCFramework downloaded only with this trait).
        // [CN] `Rive`（默认关闭）：Rive 播放器及其依赖包 rive-ios（RiveRuntime，二进制 XCFramework，只有开启此 trait 才会下载）。
        .trait(name: "Rive", description: "The Rive animation player (package rive-ios)."),
        // [EN] `PAG` and `SVGA` (off by default, owner 2026-12-04): the PAG player (package pag-ios, a 63 MB binary download) and the
        //      SVGA player (package SVGAPlayer-Lite, which brings ZipArchive 2.4.3 and a static ProtobufObjC.xcframework; its LICENSE
        //      and NOTICE ask for attribution).
        // [CN] `PAG` 与 `SVGA`（默认关闭，所有者 2026-12-04）：PAG 播放器（pag-ios 包，二进制下载约 63 MB）与 SVGA 播放器（SVGAPlayer-Lite 包，
        //      带来 ZipArchive 2.4.3 与静态的 ProtobufObjC.xcframework；其 LICENSE 与 NOTICE 要求署名）。
        .trait(name: "PAG", description: "The PAG animation player (package pag-ios)."),
        .trait(name: "SVGA", description: "The SVGA animation player (package SVGAPlayer-Lite)."),
        // [EN] `LegacyGlass` (off by default): the source of the product `CYLTabBarControllerLegacyGlass`. No package dependency.
        // [CN] `LegacyGlass`（默认关闭）：产品 `CYLTabBarControllerLegacyGlass` 的代码。不引入任何依赖包。
        .trait(name: "LegacyGlass", description: "The glass tab bar for iOS 15 to 25 (product CYLTabBarControllerLegacyGlass)."),
    ],
    dependencies: [
        // Same requirement as the podspec's `LottieSwift` subspec: 'lottie-ios', '>= 4.5.1' (`removeValueProvider(for:)`).
        // lottie-spm is Airbnb's official SPM distribution of lottie-ios.
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.5.1"),
        // Same requirement as the podspec's `Rive` subspec: 'RiveRuntime', '~> 6.29'.
        .package(url: "https://github.com/rive-app/rive-ios.git", from: "6.29.0"),
        // [EN] The `PAG` and `SVGA` subspecs of CYLAnimatedItem ('libpag', '>= 4.0'; 'SVGAPlayerLite', '~> 1.0', '>= 1.0.8').
        // [CN] 对应 CYLAnimatedItem 的 `PAG` 与 `SVGA` 子库。
        .package(url: "https://github.com/libpag/pag-ios.git", from: "4.5.106"),
        .package(url: "https://github.com/jfyGiveMeFive/SVGAPlayer-Lite.git", from: "1.0.8"),
        // [EN] Lifecycle and dealloc blocks (docs/Lifecycle-Library.md), from the thin source mirror (120 KB cold, 39.6 MB from the main repository; same files as tag 1.4.0). One URL per graph: never also CYLDeallocBlockExecutor.git (duplicate targets). CocoaPods, Carthage and JitPack keep the main repository.
        // [CN] 生命周期与 dealloc block（docs/Lifecycle-Library.md），来自精简源码镜像（冷启动 120 KB，主仓库 39.6 MB；文件与 1.4.0 tag 相同）。依赖图中只能有一个 URL：不要同时使用 CYLDeallocBlockExecutor.git（目标重复）。CocoaPods、Carthage、JitPack 仍用主仓库。
        .package(url: "https://github.com/ChenYilong/CYLDeallocBlockExecutor-Swift.git", from: "1.4.0"),
    ],
    targets: [
        // [EN] CYLAnimatedItem, Swift half: the animation URL options and the engine's Swift protocols, plus the component's
        //      resource bundle. SwiftPM cannot mix Swift and Objective-C in one target, so the component is two targets.
        // [CN] CYLAnimatedItem 的 Swift 部分：动画 URL 选项与引擎的 Swift 协议，以及组件的资源包。SwiftPM 不能在一个 target 中混用 Swift 与
        //      Objective-C，因此组件分为两个 target。
        .target(
            name: "CYLAnimatedItemSwift",
            path: "CYLTabBarController",
            sources: ["CYLUtils/Swift/CYLAnimationURLOptions.swift", "CYLUtils/Swift/CYLAnimationKeyLookup.swift", "CYLTabBarItemAnimation/Swift"],
            resources: [.copy("CYLAnimatedItem/Resources/CYLAnimatedItem.bundle")]
        ),
        // [EN] CYLAnimatedItem, Objective-C half: CYLAnimatedItemView, the animation keys and the engine (the CocoaPods
        //      `CYLAnimatedItem/Core` and `CYLAnimatedItem/Engine` subspecs). It never depends on the tab bar.
        // [CN] CYLAnimatedItem 的 Objective-C 部分：CYLAnimatedItemView、动画 key 与引擎（CocoaPods 的 `CYLAnimatedItem/Core` 与
        //      `CYLAnimatedItem/Engine` 子库）。它从不依赖 TabBar。
        // [EN] The Objective-C declarations of the two lower layers (headers only). [CN] 下面两层的 Objective-C 声明（只有头文件）。
        .target(name: "CYLUtilsObjC", path: "CYLTabBarController/Package/Utils", publicHeadersPath: "include"),
        .target(name: "CYLBadgeObjC", dependencies: ["CYLUtilsObjC"], path: "CYLTabBarController/Package/Badge", publicHeadersPath: "include"),
        .target(
            name: "CYLAnimatedItem",
            dependencies: ["CYLAnimatedItemSwift", "CYLUtilsObjC"],
            path: "CYLTabBarController",
            // [EN] The module map is read from `publicHeadersPath`; as a source file it only warns "no rule to process file". [CN] module map 从 `publicHeadersPath` 读取；作为源文件只会产生 "no rule to process file" 警告。
            exclude: ["CYLAnimatedItem/Resources", "CYLAnimatedItem/Swift", "CYLAnimatedItem/include/module.modulemap"],
            sources: [
                "CYLAnimatedItem",
                "CYLUtils/CYLAnimationKeys.m",
                "CYLTabBarItemAnimation/CYLTabBarItemAnimationPlayer.m",
                "CYLTabBarItemAnimation/CYLTabBarItemAnimatorRegistry.m",
                "CYLTabBarItemAnimation/CYLTabBarItemAnimationFactory.m",
                "CYLTabBarItemAnimation/CYLTabBarItemAnimationTint.m",
                "CYLTabBarItemAnimation/CYLTabBarItemAnimationColorCount.m",
                "CYLTabBarItemAnimation/CYLTabBarItemViewAnimator.m",
            ],
            publicHeadersPath: "CYLAnimatedItem/include",
            cSettings: [
                .headerSearchPath("CYLAnimatedItem"),
                .headerSearchPath("CYLUtils"),
                .headerSearchPath("CYLTabBarItemAnimation"),
            ]
        ),
        // [EN] CYLAnimatedItem, Swift views: CYLAnimatedItemView and CYLAnimatedItemStackView (Swift since step 60), above the
        //      Objective-C half (the engine), which they re-export; SwiftPM users `import CYLAnimatedItemViews` (CocoaPods and
        //      the Xcode framework compile them into `CYLAnimatedItem`).
        // [CN] CYLAnimatedItem 的 Swift 视图：CYLAnimatedItemView 与 CYLAnimatedItemStackView（自第 60 步起为 Swift），位于 Objective-C 部分（引擎）
        //      之上并重新导出它；SwiftPM 用户需 `import CYLAnimatedItemViews`（CocoaPods 与 Xcode framework 把它们编进 `CYLAnimatedItem`）。
        // [EN] CYLUtilsKit, Swift half of the bottom layer: its Objective-C declarations (the theme typedefs, `CYLLocalizedString`) come through the
        //      C target `CYLUtilsObjC`. It owns the library's resource bundle, so `Bundle.module` in its localization code is that bundle,
        //      and the lifecycle library (re-exported).
        // [CN] CYLUtilsKit，最底层的 Swift 部分：其 Objective-C 声明（主题 typedef、`CYLLocalizedString`）来自 C 目标 `CYLUtilsObjC`。它拥有库的资源包，
        //      因此其本地化代码中的 `Bundle.module` 就是该资源包，并重新导出生命周期库。
        .target(
            name: "CYLUtilsKit",
            dependencies: [
                "CYLUtilsObjC",
                .product(name: "CYLDeallocBlockExecutor", package: "CYLDeallocBlockExecutor-Swift"),
            ],
            path: "CYLTabBarController",
            exclude: ["CYLUtils/Swift/CYLAnimationURLOptions.swift", "CYLUtils/Swift/CYLAnimationKeyLookup.swift"],
            sources: ["CYLUtils/Swift"],
            resources: [.copy("Resources/CYLTabBarController.bundle")]
        ),
        // [EN] CYLBadge: the badge on top of CYLUtilsKit; it sees no tab bar and no animated item.
        // [CN] CYLBadge：位于 CYLUtilsKit 之上的角标；看不到 TabBar，也看不到动效 item。
        .target(
            name: "CYLBadge",
            dependencies: ["CYLUtilsKit", "CYLBadgeObjC"],
            path: "CYLTabBarController",
            sources: ["CYLBadgeView/Swift"],
            resources: [.copy("CYLBadgeView/Resources/CYLBadge.bundle")]
        ),
        .target(
            name: "CYLAnimatedItemViews",
            dependencies: ["CYLAnimatedItem", "CYLBadge", "CYLUtilsKit",
                .product(name: "libpag", package: "pag-ios", condition: .when(traits: ["PAG"])),
                .product(name: "SVGAPlayerLite", package: "SVGAPlayer-Lite", condition: .when(traits: ["SVGA"])),
            ],
            path: "CYLTabBarController",
            // [EN] The views, plus the GIF view (the GIF animator, its Objective-C composition root, is in CYLTabBarControllerEngine).
            // [CN] 视图，以及 GIF 视图（GIF animator 这个 Objective-C 组合根位于 CYLTabBarControllerEngine）。
            sources: ["CYLAnimatedItem/Swift", "CYLTabBarItemAnimation/GIF/CYLGIFTabBarItemAnimationView.swift",
                "CYLTabBarItemAnimation/PAG/CYLPAGTabBarItemAnimation.swift", "CYLTabBarItemAnimation/SVGA/CYLSVGATabBarItemAnimationView.swift"],
            // [EN] SwiftPM always builds the engine (the CYLAnimatedItem target). [CN] SwiftPM 总是编译引擎（CYLAnimatedItem target）。
            swiftSettings: [.define("CYL_ANIMATION_ENGINE_AVAILABLE")]
        ),
        // Swift bridge that exposes Lottie 4.x to the Objective-C sources (`CYLCompatibleLOTAnimationView`), and the
        // Lottie 4.x player (`CYLLottieSwiftTabBarItemAnimationPlayer`, a subclass of the engine's base player).
        // SPM cannot mix Swift and Objective-C in one target, so it lives in its own target.
        .target(
            name: "CYLTabBarControllerLottieSwift",
            dependencies: [
                "CYLAnimatedItem",
                "CYLBadge",
                "CYLUtilsKit",
                .product(name: "Lottie", package: "lottie-spm", condition: .when(traits: ["Lottie"])),
            ],
            path: "CYLTabBarController/LottieSwift",
            // [EN] The two Swift files compile only with the trait (Swift Package Manager) or always (CocoaPods, Carthage). [CN] 这两个 Swift 文件只在开启 trait 时编译（Swift Package Manager），CocoaPods 与 Carthage 总是编译。
            swiftSettings: [.define("CYL_LOTTIE", .when(traits: ["Lottie"]))]
        ),
        // [EN] The Rive player's Swift views (the CocoaPods `Rive` subspec); the files compile only with RiveRuntime (`canImport`), so without the trait the target is empty.
        // [CN] Rive 播放器的 Swift 视图（CocoaPods 的 `Rive` 子库）；文件仅在有 RiveRuntime 时编译（`canImport`），不开启 trait 时本 target 为空。
        .target(
            name: "CYLTabBarControllerRiveSwift",
            dependencies: [
                "CYLAnimatedItem",
                "CYLAnimatedItemSwift",
                "CYLAnimatedItemViews",
                "CYLBadge",
                "CYLUtilsKit",
                .product(name: "RiveRuntime", package: "rive-ios", condition: .when(traits: ["Rive"])),
            ],
            path: "CYLTabBarController/RiveSwift",
            swiftSettings: [.define("CYL_RIVE", .when(traits: ["Rive"]))]
        ),
        // [EN] The glass tab bar for iOS 15 to 25; the files compile only with the trait `LegacyGlass`, so without it the target is empty.
        // [CN] iOS 15 至 25 的玻璃 TabBar；文件仅在开启 trait `LegacyGlass` 时编译，未开启时本 target 为空。
        .target(
            name: "CYLTabBarControllerLegacyGlass",
            dependencies: ["CYLTabBarController", "CYLTabBarControllerObjC", "CYLAnimatedItem", "CYLAnimatedItemViews", "CYLBadge", "CYLUtilsKit"],
            path: "CYLTabBarController/LegacyGlass",
            swiftSettings: [.define("CYL_LEGACY_GLASS", .when(traits: ["LegacyGlass"]))]
        ),
        // [EN] Swift migration (docs/Swift-Migration.md): SwiftPM cannot mix Swift and Objective-C in one target, so the
        //      translated files (the `Swift/` folders) are a lower target the Objective-C target depends on.
        // [CN] Swift 迁移（docs/Swift-Migration.md）：SwiftPM 不能在一个 target 中混用 Swift 与 Objective-C，因此已翻译的文件
        //      （各 `Swift/` 目录）组成一个更底层的 target，由 Objective-C target 依赖。
        // [EN] Phase 3 of the class switch (docs/Swift-Migration.md): CYLTabBarController is Swift, so there is one Swift target that holds it,
        //      above a small C target with the Objective-C declarations Swift imports (typedefs, option sets, constants, C globals), and
        //      below the C target with the animation engine, which calls Swift `@_cdecl` functions.
        // [CN] 类切换的第 3 阶段（docs/Swift-Migration.md）：CYLTabBarController 是 Swift 类，因此只有一个 Swift 目标承载它，其下是一个很小的 C
        //      目标（提供 Swift 导入的 Objective-C 声明：typedef、选项集、常量、C 全局变量），其上是动画引擎的 C 目标（它调用 Swift 的 `@_cdecl` 函数）。
        .target(
            name: "CYLTabBarControllerObjC",
            dependencies: ["CYLAnimatedItem", "CYLAnimatedItemSwift", "CYLUtilsObjC", "CYLBadgeObjC"],
            path: "CYLTabBarController",
            sources: ["CYLTabBarControllerGlobals.m", "NSObject+CYLTabBarControllerExtention.m"],
            publicHeadersPath: "Package/ObjC/include",
            cSettings: [
                .define("CYL_OBJC_BASE_TARGET"),
                .headerSearchPath("."),
                .headerSearchPath("CYLBadgeView"),
                .headerSearchPath("CYLUtils"),
                .headerSearchPath("CYLTabBarItemAnimation"),
                .headerSearchPath("CYLAnimatedItem"),
                .headerSearchPath("CYLUtils/CYLComponents/CYLTheme"),
                .headerSearchPath("CYLFlatDesignTabBar/CYLFlatDesignTabBar-ObjectiveC/CYLFlatDesignTabBar"),
                .headerSearchPath("CYLFlatDesignTabBar/CYLFlatDesignTabBar-ObjectiveC/CYLFlatDesignTabBarPrivate"),
            ]
        ),
        .target(
            name: "CYLTabBarController",
            dependencies: [
                "CYLTabBarControllerObjC",
                "CYLAnimatedItem",
                "CYLAnimatedItemSwift",
                "CYLAnimatedItemViews",
                "CYLBadge",
                "CYLUtilsKit",
                "CYLTabBarControllerLottieSwift",
                .product(name: "Lottie", package: "lottie-spm", condition: .when(traits: ["Lottie"])),
            ],
            path: "CYLTabBarController",
            exclude: ["Package", "LegacyGlass"],
            // [EN] The CYLUtils and CYLBadgeView Swift folders are the CYLUtilsKit and CYLBadge targets now; the resource bundle went with CYLUtilsKit; the lifecycle
            //      library comes through it (D8). [CN] CYLUtils 与 CYLBadgeView 的 Swift 目录现在是 CYLUtilsKit 与 CYLBadge 两个 target；资源包随 CYLUtilsKit 走；生命周期库经由它得到（D8）。
            sources: ["Swift", "CYLFlatDesignTabBar/CYLFlatDesignTabBar-ObjectiveC/Swift"],
            // [EN] SwiftPM always builds the engine: Core's engine-only Swift code (`#if CYL_ANIMATION_ENGINE_AVAILABLE`) is in.
            // [CN] SwiftPM 总是编译引擎：Core 中只在有引擎时编译的 Swift 代码（`#if CYL_ANIMATION_ENGINE_AVAILABLE`）参与编译。
            swiftSettings: [.define("CYL_ANIMATION_ENGINE_AVAILABLE")]
        ),
        // [EN] Row 13 of docs/Swift-Package-Slimming.md (checked 2026-12-06 with scripts/ci-spm-item-only.sh, released in 1.100.4): the animators of the libraries (GIF, Lottie, PAG, Rive, SVGA) and
        //      their `+load` registration, without the tab bar. They were in `CYLTabBarControllerEngine`; now a consumer of the product `CYLAnimatedItem` alone gets
        //      them too. Their imports of the tab bar's generated header are `__has_include` fallbacks, so none of them needs Core. Trait conditions as before.
        // [CN] docs/Swift-Package-Slimming.md 第 13 行（2026-12-06 用 scripts/ci-spm-item-only.sh 检查通过，随 1.100.4 发布）：各动画库的 animator（GIF、Lottie、PAG、Rive、SVGA）及其 `+load` 注册，
        //      不含 TabBar。原先在 `CYLTabBarControllerEngine` 中；现在只依赖产品 `CYLAnimatedItem` 的使用方也能得到它们。它们对 TabBar 生成头文件的导入
        //      都是 `__has_include` 回退，所以都不需要 Core。trait 条件不变。
        .target(
            name: "CYLAnimatedItemEngines",
            dependencies: ["CYLAnimatedItem", "CYLAnimatedItemSwift", "CYLBadge", "CYLUtilsKit", "CYLTabBarControllerLottieSwift",
                .target(name: "CYLTabBarControllerRiveSwift", condition: .when(traits: ["Rive"])),
                .product(name: "RiveRuntime", package: "rive-ios", condition: .when(traits: ["Rive"])),
                "CYLAnimatedItemViews",
                .product(name: "libpag", package: "pag-ios", condition: .when(traits: ["PAG"])),
                .product(name: "SVGAPlayerLite", package: "SVGAPlayer-Lite", condition: .when(traits: ["SVGA"])),
            ],
            path: "CYLTabBarController",
            sources: [
                "CYLTabBarItemAnimation/GIF/CYLGIFTabBarItemAnimator.m",
                "CYLTabBarItemAnimation/Lottie/CYLLottieTabBarItemAnimator.m",
                "CYLTabBarItemAnimation/PAG/CYLPAGTabBarItemAnimator.m",
                "CYLTabBarItemAnimation/Rive/CYLRiveTabBarItemAnimator.m",
                "CYLTabBarItemAnimation/SVGA/CYLSVGATabBarItemAnimator.m",
            ],
            publicHeadersPath: "Package/AnimatedItemEngines/include",
            cSettings: [
                .headerSearchPath("."),
                .headerSearchPath("CYLUtils"),
                .headerSearchPath("CYLTabBarItemAnimation"),
                .headerSearchPath("CYLAnimatedItem"),
                .headerSearchPath("CYLTabBarItemAnimation/GIF"),
                .headerSearchPath("CYLTabBarItemAnimation/Lottie"),
                .headerSearchPath("CYLTabBarItemAnimation/PAG"),
                .headerSearchPath("CYLTabBarItemAnimation/Rive"),
                .headerSearchPath("CYLTabBarItemAnimation/SVGA"),
            ]
        ),
        .target(
            name: "CYLTabBarControllerEngine",
            dependencies: ["CYLAnimatedItemEngines", "CYLTabBarController", "CYLTabBarControllerObjC", "CYLAnimatedItem", "CYLAnimatedItemSwift", "CYLBadge", "CYLUtilsKit", "CYLTabBarControllerLottieSwift",
                .target(name: "CYLTabBarControllerRiveSwift", condition: .when(traits: ["Rive"])),
                .product(name: "RiveRuntime", package: "rive-ios", condition: .when(traits: ["Rive"])),
                "CYLAnimatedItemViews",
                .product(name: "libpag", package: "pag-ios", condition: .when(traits: ["PAG"])),
                .product(name: "SVGAPlayerLite", package: "SVGAPlayer-Lite", condition: .when(traits: ["SVGA"])),
            ],
            path: "CYLTabBarController",
            sources: [
                "CYLTabBarItemAnimation/CYLTabBarItemAnimationEngine.m",
            ],
            publicHeadersPath: "Package/Engine/include",
            cSettings: [
                .headerSearchPath("."),
                .headerSearchPath("CYLUtils"),
                // [EN] The Core interface header imports `CYLBadgeSwiftInterface.h` from here (docs/Animated-Item-Badge.md, step 3). [CN] Core 的接口头文件从这里导入 `CYLBadgeSwiftInterface.h`（docs/Animated-Item-Badge.md，第 3 步）。
                .headerSearchPath("CYLBadgeView"),
                .headerSearchPath("CYLTabBarItemAnimation"),
                .headerSearchPath("CYLAnimatedItem"),
                .headerSearchPath("CYLTabBarItemAnimation/GIF"),
                .headerSearchPath("CYLTabBarItemAnimation/Lottie"),
                .headerSearchPath("CYLTabBarItemAnimation/PAG"),
                .headerSearchPath("CYLTabBarItemAnimation/Rive"),
                .headerSearchPath("CYLTabBarItemAnimation/SVGA"),
            ],
            linkerSettings: [
                .linkedFramework("AudioToolbox"),
            ]
        ),
    ],
    swiftLanguageModes: [.v5]
)
