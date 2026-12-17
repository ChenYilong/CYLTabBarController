//
//  CYLAnimatedItemMacros.h
//  CYLAnimatedItem
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] The CYLAnimatedItem pod's own macros. It depends on the bottom pod CYLUtils only (never on CYLTabBarController) and
//       imports its `CYLUtilsMacros.h` for the shared macros.
//  [CN] CYLAnimatedItem pod 自己的宏。它只依赖最底层的 CYLUtils pod（从不依赖 CYLTabBarController），并导入其 `CYLUtilsMacros.h` 以获得共用的宏。
//


// CYL-SWIFT-MIGRATION: objc-required — [EN] C macros (the engine switches `CYL_*_AVAILABLE`, `@try` wrappers) and the prototype of the C function `CYLAnimatedItemResourceBundle()`, now defined in Swift (Swift/CYLAnimatedItemResources.swift): Swift cannot export macros or C prototypes. [CN] C 宏（引擎开关 `CYL_*_AVAILABLE`、`@try` 包装）与 C 函数 `CYLAnimatedItemResourceBundle()` 的原型（定义已改为 Swift）：Swift 无法导出宏或 C 原型。
#ifndef CYLAnimatedItemMacros_h
#define CYLAnimatedItemMacros_h

#import <UIKit/UIKit.h>

/*!
 * [EN] 1 when the animation engine (the `CYLAnimatedItem/Engine` subspec, or a build that compiles it in) is part of the
 *      build, 0 otherwise: without it the component shows static images only.
 * [CN] 动画引擎（`CYLAnimatedItem/Engine` 子库，或把它编译进来的构建）参与构建时为 1，否则为 0：没有引擎时组件只显示静态图片。
 */
#if __has_include(<CYLAnimatedItem/CYLTabBarItemAnimationFactory.h>) || __has_include(<CYLTabBarController/CYLTabBarItemAnimationFactory.h>) || __has_include("CYLTabBarItemAnimationFactory.h")
#define CYL_ANIMATION_ENGINE_AVAILABLE 1
#else
#define CYL_ANIMATION_ENGINE_AVAILABLE 0
#endif

/*!
 * [EN] 1 when Lottie (lottie-ios 4.x) is part of the build.
 * [CN] Lottie（lottie-ios 4.x）参与构建时为 1。
 */
// [EN] Lottie 4: its generated header, or the LottieSwift subspec saying so (CocoaPods static libraries have no header to find).
// [CN] Lottie 4：找到其生成头文件，或由 LottieSwift 子库声明（CocoaPods 静态库下没有可找到的头文件）。
#if defined(CYL_LOTTIE_SUBSPEC) || __has_include(<Lottie/Lottie-Swift.h>)
#define CYL_LOTTIE_SWIFT_AVAILABLE 1
#else
#define CYL_LOTTIE_SWIFT_AVAILABLE 0
#endif
// [EN] Same as the Swift switch: the animator builds a view with lottie-ios 4.x only, and 4.x ships no Objective-C header. An
//      installed lottie-ios 2.x is not supported: it counts as absent, so the Lottie keys warn.
// [CN] 与 Swift 开关相同：animator 只用 lottie-ios 4.x 创建视图，而 4.x 不提供 Objective-C 头文件。已安装的 lottie-ios 2.x 不受支持：
//      视为不存在，Lottie key 会给出警告。
#define CYL_LOTTIE_AVAILABLE CYL_LOTTIE_SWIFT_AVAILABLE

/*!
 * [EN] One switch per animation type, all here in the component's core so that any file can ask (an undefined macro would
 *      silently count as 0 in `#if`). Each is 1 only when that type's engine subspec (`CYLAnimatedItem/GIF`, `PAG`,
 *      `PAGEnterprise`, `Rive`, `SVGA`) is in the build, which brings its animator header, and its library is there.
 *      The header is looked up through the header search paths only, never by a relative path, so a file on disk that
 *      the build does not compile does not count. `CYL_LOTTIE_AVAILABLE` (above) asks for the Lottie library only (lottie-ios 4.x; 2.x does not count): the
 *      Lottie animator header is private, and the released Lottie keys depend on it.
 * [CN] 每种动画类型一个开关，统一放在组件核心中，任何文件都能检查（未定义的宏在 `#if` 中会被静默当作 0）。只有该类型的引擎子库
 *      （`CYLAnimatedItem/GIF`、`PAG`、`PAGEnterprise`、`Rive`、`SVGA`，会带入其 animator 头文件）参与构建且其动画库存在时才为 1。
 *      头文件只通过头文件搜索路径查找，不使用相对路径，因此磁盘上存在但未参与编译的文件不算。`CYL_LOTTIE_AVAILABLE`（见上）只检查
 *      Lottie 库（lottie-ios 4.x，2.x 不算）：Lottie 的 animator 头文件是私有的，且已发布的 Lottie key 依赖它。
 */
#if (__has_include(<CYLAnimatedItem/CYLGIFTabBarItemAnimator.h>) || __has_include(<CYLTabBarController/CYLGIFTabBarItemAnimator.h>) || __has_include("CYLGIFTabBarItemAnimator.h")) && __has_include(<ImageIO/ImageIO.h>)
#define CYL_GIF_AVAILABLE 1
#else
#define CYL_GIF_AVAILABLE 0
#endif

#if (__has_include(<CYLAnimatedItem/CYLPAGTabBarItemAnimator.h>) || __has_include(<CYLTabBarController/CYLPAGTabBarItemAnimator.h>) || __has_include("CYLPAGTabBarItemAnimator.h")) && __has_include(<libpag/PAGView.h>)
#define CYL_PAG_AVAILABLE 1
#else
#define CYL_PAG_AVAILABLE 0
#endif

#if (__has_include(<CYLAnimatedItem/CYLRiveTabBarItemAnimator.h>) || __has_include(<CYLTabBarController/CYLRiveTabBarItemAnimator.h>) || __has_include("CYLRiveTabBarItemAnimator.h")) && __has_include(<RiveRuntime/RiveRuntime.h>)
#define CYL_RIVE_AVAILABLE 1
#else
#define CYL_RIVE_AVAILABLE 0
#endif

#if (__has_include(<CYLAnimatedItem/CYLSVGATabBarItemAnimator.h>) || __has_include(<CYLTabBarController/CYLSVGATabBarItemAnimator.h>) || __has_include("CYLSVGATabBarItemAnimator.h")) && (__has_include(<SVGAPlayerLite/SVGA.h>) || __has_include(<SVGAPlayerLite.h>) || __has_include(<SVGAPlayerLite/SVGAPlayerLite.h>) || __has_include(<SVGAPlayer/SVGA.h>) || __has_include("SVGA.h"))
#define CYL_SVGA_AVAILABLE 1
#else
#define CYL_SVGA_AVAILABLE 0
#endif

/*!
 * [EN] Marks the released Lottie keys: a compile warning when Lottie is not part of the build.
 * [CN] 标记已发布的 Lottie key：没有 Lottie 时给出编译警告。
 */
#if CYL_LOTTIE_AVAILABLE
#define CYL_LOTTIE_REQUIRED
#else
#define CYL_LOTTIE_REQUIRED __attribute__((deprecated("Lottie is not part of this build, so this is ignored and the tab shows its image. Add pod 'CYLTabBarController/Lottie' (or LottieSwift), or wrap the code in #if canImport(Lottie) / #if CYL_LOTTIE_AVAILABLE.")))
#endif

/*!
 * [EN] Marks the keys of one animation type: nothing when that type's engine is in the build; otherwise a compile warning
 *      (the code still compiles and the item shows its static image, or the placeholder).
 * [CN] 标记某种动画类型的 key：该类型的引擎参与构建时无影响；否则给出编译警告（代码仍能编译，条目显示静态图片或占位图）。
 */
#if CYL_GIF_AVAILABLE
#define CYL_GIF_REQUIRED
#else
#define CYL_GIF_REQUIRED __attribute__((deprecated("GIF is not part of this build, so this key is ignored and the item shows its static image (or the placeholder). Add pod 'CYLAnimatedItem/GIF' (with CYLTabBarController: pod 'CYLTabBarController/GIF'), or wrap the code in #if CYL_GIF_AVAILABLE.")))
#endif
#if CYL_PAG_AVAILABLE
#define CYL_PAG_REQUIRED
#else
#define CYL_PAG_REQUIRED __attribute__((deprecated("PAG is not part of this build, so this key is ignored and the item shows its static image (or the placeholder). Add pod 'CYLAnimatedItem/PAG' (with CYLTabBarController: pod 'CYLTabBarController/PAG'), or wrap the code in #if CYL_PAG_AVAILABLE.")))
#endif
#if CYL_RIVE_AVAILABLE
#define CYL_RIVE_REQUIRED
#else
#define CYL_RIVE_REQUIRED __attribute__((deprecated("Rive is not part of this build, so this key is ignored and the item shows its static image (or the placeholder). Add pod 'CYLAnimatedItem/Rive' (with CYLTabBarController: pod 'CYLTabBarController/Rive'), or wrap the code in #if CYL_RIVE_AVAILABLE.")))
#endif
#if CYL_SVGA_AVAILABLE
#define CYL_SVGA_REQUIRED
#else
#define CYL_SVGA_REQUIRED __attribute__((deprecated("SVGA is not part of this build, so this key is ignored and the item shows its static image (or the placeholder). Add pod 'CYLAnimatedItem/SVGA' (with CYLTabBarController: pod 'CYLTabBarController/SVGA'), or wrap the code in #if CYL_SVGA_AVAILABLE.")))
#endif

/*!
 * [EN] `CYL_SUPPRESS_ARC_PERFORM_SELECTOR_LEAKS` has one definition, in the bottom pod's `CYLUtilsMacros.h`, imported here (D7).
 * [CN] `CYL_SUPPRESS_ARC_PERFORM_SELECTOR_LEAKS` 只有一个定义，位于最底层 pod 的 `CYLUtilsMacros.h`，在此导入（D7）。
 */
#if __has_include(<CYLUtilsKit/CYLUtilsMacros.h>)
#import <CYLUtilsKit/CYLUtilsMacros.h>
#elif __has_include(<CYLUtils/CYLUtilsMacros.h>)
#import <CYLUtils/CYLUtilsMacros.h>
#elif __has_include("CYLUtilsMacros.h")
#import "CYLUtilsMacros.h"
#else
#import "../CYLUtils/CYLUtilsMacros.h"
#endif

NS_ASSUME_NONNULL_BEGIN

/*
 * [EN] Swift exports this function as `noexcept` in C++ (`SWIFT_NOEXCEPT` in CYLAnimatedItem-Swift.h): the prototype must match, or an Objective-C++ file (React Native's .mm) fails with "exception specification in declaration does not match previous declaration".
 * [CN] Swift 在 C++ 中把此函数导出为 `noexcept`（CYLAnimatedItem-Swift.h 的 `SWIFT_NOEXCEPT`）：原型必须一致，否则 Objective-C++ 文件（React Native 的 .mm）报 "exception specification in declaration does not match previous declaration"。
 */
#if defined(__cplusplus) && __cplusplus >= 201103L
#define CYL_ANIMATEDITEM_NOEXCEPT noexcept
#else
#define CYL_ANIMATEDITEM_NOEXCEPT
#endif

/*!
 * [EN] The component's resource bundle, `CYLAnimatedItem.bundle` (the placeholder, its LICENSE and POLICY.md), or nil.
 * [CN] 组件的资源包 `CYLAnimatedItem.bundle`（占位图及其 LICENSE 与 POLICY.md），找不到时为 nil。
 */
FOUNDATION_EXPORT NSBundle *_Nullable CYLAnimatedItemResourceBundle(void) CYL_ANIMATEDITEM_NOEXCEPT;

NS_ASSUME_NONNULL_END

#endif /* CYLAnimatedItemMacros_h */