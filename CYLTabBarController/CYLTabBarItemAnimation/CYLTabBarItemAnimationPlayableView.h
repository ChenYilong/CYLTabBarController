//
//  CYLTabBarItemAnimationPlayableView.h
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/*!
 * FIX: issue #415
 * [EN] `CYLTabBarItemAnimationPlayableView` (a view that plays itself: `-cyl_playAnimationView`, `-cyl_showAnimationViewLastFrame`,
 *      `-cyl_stopAnimationView`, optional `-cyl_applyAnimationViewColors:`) and `CYLTabBarItemAnimationViewProviding` (its factory,
 *      `+cyl_animationViewWithFileURL:options:contentMode:`) are declared in Swift (`Swift/CYLTabBarItemAnimationPlayableView.swift`),
 *      with the same selectors and Swift names; Objective-C gets them from the generated Swift interface imported below. In
 *      Swift, the Rive views adopting Objective-C protocols made the generated header import the umbrella header, which broke a
 *      CocoaPods build with the Rive subspec.
 * [CN] `CYLTabBarItemAnimationPlayableView`（自己会播放的视图）与 `CYLTabBarItemAnimationViewProviding`（其工厂）在 Swift 中声明
 *      （`Swift/CYLTabBarItemAnimationPlayableView.swift`），selector 与 Swift 名称不变；Objective-C 通过下方导入的 Swift 生成接口获得声明。
 *      此前 Swift 中的 Rive 视图遵守 Objective-C 协议，使生成的头文件导入总头文件，导致引入 Rive 子库的 CocoaPods 构建失败。
 */
@protocol CYLTabBarItemAnimationPlayableView, CYLTabBarItemAnimationViewProviding;

NS_ASSUME_NONNULL_END

// [EN] The Swift protocols, from the module that compiles them: the CYLAnimatedItem pod, Swift Package Manager's Swift target,
//      or the framework target of CYLTabBarController.xcodeproj. Never CYLTabBarController's CocoaPods module.
// [CN] Swift 协议，来自编译它们的模块：CYLAnimatedItem pod、Swift Package Manager 的 Swift target，或 CYLTabBarController.xcodeproj
//      的 framework target。不来自 CYLTabBarController 的 CocoaPods 模块。
#ifndef __swift__
// FIX: React Native example (static-library pods) — "Import of module 'CYLAnimatedItem' appears within same top-level module".
// [EN] While the clang module `CYLAnimatedItem` itself is built, its `-Swift.h` does not exist yet; the last branch below then found the
//      tab bar's `CYLTabBarController-Swift.h`, whose chain reaches `@import CYLAnimatedItem` (a cycle). That branch is for a framework
//      that holds both, and never applies to the module being built here.
// [CN] 构建 clang 模块 `CYLAnimatedItem` 本身时，它的 `-Swift.h` 还不存在；下面最后一个分支便找到 TabBar 的 `CYLTabBarController-Swift.h`，
//      其导入链会到达 `@import CYLAnimatedItem`（循环）。该分支只用于同时包含两者的 framework，不适用于这里正在构建的模块。
#if defined(__building_module)
#if __building_module(CYLAnimatedItem)
#define CYL_BUILDING_ANIMATED_ITEM_MODULE 1
#endif
#endif
// [EN] Objective-C++ without Clang modules: the generated header's `@import SVGAPlayerLite` is skipped, so its SVGA view would have no
//      superclass. [CN] 不开启 Clang modules 的 Objective-C++：生成头文件中的 `@import SVGAPlayerLite` 被跳过，SVGA 视图会缺少父类。
#if !__has_feature(modules) && __has_include(<SVGAPlayerLite/SVGAPlayer.h>)
#import <SVGAPlayerLite/SVGAPlayer.h>
#endif
#if __has_include(<CYLAnimatedItem/CYLAnimatedItem-Swift.h>)
#import <CYLAnimatedItem/CYLAnimatedItem-Swift.h>
#elif __has_include("CYLAnimatedItem-Swift.h")
#import "CYLAnimatedItem-Swift.h"
#elif defined(SWIFT_PACKAGE)
// [EN] Swift Package Manager: the protocols are in the component's own Swift target, never in the tab bar's.
// [CN] Swift Package Manager：协议位于组件自己的 Swift target 中，不在 TabBar 的 target 中。
@import CYLAnimatedItemSwift;
#elif !defined(CYL_BUILDING_ANIMATED_ITEM_MODULE) && (__has_include(<CYLTabBarController/CYLTabBarController-Swift.h>) || __has_include("CYLTabBarController-Swift.h"))
// [EN] A framework with the component and the tab bar in one module: the Swift header declares a subclass of
//      CYLAnimatedItemView (CYLFlatDesignTabBarButton), so the component's interface comes first.
// [CN] 组件与 TabBar 在同一模块的 framework：Swift 头文件声明了 CYLAnimatedItemView 的子类（CYLFlatDesignTabBarButton），因此先导入组件的接口。
#if __has_include(<CYLTabBarController/CYLAnimatedItemView.h>)
#import <CYLTabBarController/CYLAnimatedItemView.h>
#elif __has_include("CYLAnimatedItemView.h")
#import "CYLAnimatedItemView.h"
#endif
#if __has_include(<CYLTabBarController/CYLTabBarController-Swift.h>)
#import <CYLTabBarController/CYLTabBarController-Swift.h>
#else
#import "CYLTabBarController-Swift.h"
#endif
#endif
#endif
