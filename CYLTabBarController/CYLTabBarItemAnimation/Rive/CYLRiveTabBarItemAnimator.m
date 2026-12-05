//
//  CYLRiveTabBarItemAnimator.m
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

// CYL-SWIFT-MIGRATION: objc-required — [EN] The composition root of the Rive subspec: its `+load` registers the animator before any tab is built, and Swift has no `+load`. The views are Swift (RiveSwift/). [CN] Rive 子库的组合根：其 `+load` 在创建任何 Tab 之前注册 animator，而 Swift 没有 `+load`。视图为 Swift（RiveSwift/）。

#import "CYLRiveTabBarItemAnimator.h"
// [EN] The registry of the `CYLTabBarItemAnimation` subspec. [CN] `CYLTabBarItemAnimation` 子库的注册表。
#if __has_include("../CYLTabBarItemAnimatorRegistry.h")
#import "../CYLTabBarItemAnimatorRegistry.h"
#else
#import "CYLTabBarItemAnimatorRegistry.h"
#endif
// [EN] Only with RiveRuntime (`CYL_RIVE_AVAILABLE`, the Rive subspec); without it this file is empty: no keys, no class.
//      A Swift package (Package.swift: no RiveRuntime, no RiveSwift/) compiles it that way.
// [CN] 仅在引入 RiveRuntime 时编译（`CYL_RIVE_AVAILABLE`，Rive 子库）；未引入时本文件为空：没有 key，也没有类。
//      Swift Package（Package.swift：没有 RiveRuntime 与 RiveSwift/）即按此编译。
#if CYL_RIVE_AVAILABLE
// [EN] The Swift views of this subspec (RiveSwift/), through the module's generated header (framework or static library).
// [CN] 本子库的 Swift 视图（RiveSwift/），通过模块生成的头文件引入（framework 或静态库）。
#if defined(SWIFT_PACKAGE)
// [EN] Swift Package Manager (trait `Rive`): the Swift modules this file uses through their Objective-C interface. [CN] Swift Package Manager（trait `Rive`）：本文件通过其 Objective-C 接口使用的 Swift 模块。
#pragma clang module import CYLAnimatedItemSwift
#pragma clang module import CYLTabBarControllerRiveSwift
#define CYL_RIVE_SWIFT_VIEWS_AVAILABLE 1
#elif __has_include(<CYLAnimatedItem/CYLAnimatedItem-Swift.h>)
#import <CYLAnimatedItem/CYLAnimatedItem-Swift.h>
#define CYL_RIVE_SWIFT_VIEWS_AVAILABLE 1
#elif __has_include("CYLAnimatedItem-Swift.h")
#import "CYLAnimatedItem-Swift.h"
#define CYL_RIVE_SWIFT_VIEWS_AVAILABLE 1
#elif __has_include(<CYLTabBarController/CYLTabBarController-Swift.h>)
#import <CYLTabBarController/CYLTabBarController-Swift.h>
#define CYL_RIVE_SWIFT_VIEWS_AVAILABLE 1
#elif __has_include("CYLTabBarController-Swift.h")
#import "CYLTabBarController-Swift.h"
#define CYL_RIVE_SWIFT_VIEWS_AVAILABLE 1
#endif



@implementation CYLRiveTabBarItemAnimator

/*!
 * [EN] The composition root of the Rive subspec: the only place that names its view classes, checked by the compiler.
 * [CN] Rive 子库的组合根：唯一指定其视图类的地方，由编译器检查。
 */
static Class<CYLTabBarItemAnimationViewProviding> CYLRiveTabBarItemAnimationViewProvider(void) {
#if defined(CYL_RIVE_SWIFT_VIEWS_AVAILABLE)
    // [EN] The legacy renderer is deprecated together with the legacy Rive API it wraps; this is its one intended use.
    // [CN] 旧版渲染器与其封装的旧版 Rive API 一起标记为废弃；这里是它唯一的预期用法。
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    CYLRiveTabBarItemAnimationView.legacyViewProvider = [CYLRiveLegacyTabBarItemAnimationView class];
#pragma clang diagnostic pop
    return [CYLRiveTabBarItemAnimationView class];
#else
    // [EN] Without the Swift views (e.g. a build without RiveSwift/), Rive tabs show their images.
    // [CN] 没有 Swift 视图时（例如构建中不含 RiveSwift/），Rive Tab 显示图片。
    return nil;
#endif
}

+ (CYLTabBarItemViewAnimator *)animator {
    static CYLTabBarItemViewAnimator *animator;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        animator = [[CYLTabBarItemViewAnimator alloc] initWithIdentifier:@"Rive"
                                                          fileExtensions:@[ @"riv" ]
                                                           attributeKeys:@{
            CYLTabBarAnimationURL : CYLTabBarRiveURL,
            CYLTabBarAnimationFilePath : CYLTabBarRiveFilePath,
            CYLTabBarAnimationSize : CYLTabBarRiveSize,
            CYLTabBarAnimationDarkURL : CYLTabBarRiveDarkURL,
            CYLTabBarAnimationDarkFilePath : CYLTabBarRiveDarkFilePath,
            CYLTabBarAnimationDarkColors : CYLTabBarRiveDarkColors,
        }
                                                            viewProvider:CYLRiveTabBarItemAnimationViewProvider()];
    });
    return animator;
}

/// [EN] Registers Rive's animator (this file only compiles with RiveRuntime). [CN] 注册 Rive 的 animator（本文件只在有 RiveRuntime 时编译）。
+ (void)load {
    [CYLTabBarItemAnimatorRegistry registerAnimator:self.animator];
}

@end

#endif
