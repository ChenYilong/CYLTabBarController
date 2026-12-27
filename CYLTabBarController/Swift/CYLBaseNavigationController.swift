//
//  CYLBaseNavigationController.swift
//  CYLTabBarController
//
//  Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 03/06/19.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif
/**
 [EN] A navigation controller that hides the tab bar for a pushed page and shows it again at the root
      (`UINavigationController+CYLBaseNavigation.swift`). An `open` Swift class since docs/Swift-Migration.md step 113 (phase ②;
      an Objective-C shell from step 102 until then).
 [CN] 推入页面时隐藏 TabBar、回到根页面时重新显示的导航控制器（`UINavigationController+CYLBaseNavigation.swift`）。自第 113 步（第 ② 阶段）起为
      `open` 的 Swift 类（此前为第 102 步的 Objective-C 外壳）。
 */
@objc(CYLBaseNavigationController)
open class CYLBaseNavigationController: UINavigationController {

    // [EN] YES while this class itself has animations switched off for a stack change.
    // [CN] 本类自己为某次栈变化关闭动画期间为 YES。
    private static var cylHasDisabledAnimations = false

    open override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        cylBaseNavigationWillPush(viewController)
        cylChangeStack(showing: viewController, animated: animated) {
            super.pushViewController(viewController, animated: animated)
        }
    }

    open override func setViewControllers(_ viewControllers: [UIViewController], animated: Bool) {
        cylChangeStack(showing: viewControllers.last, animated: animated) {
            super.setViewControllers(viewControllers, animated: animated)
        }
        cylBaseNavigationToggleTabBarHidden()
    }

    private func cylChangeStack(showing page: UIViewController?, animated: Bool, _ change: () -> Void) {
        if animated, Self.cylHasDisabledAnimations {
            // [EN] An animated change of this class made from a callback of the change below turns animations on again, until that
            //      outer change returns, because UIKit starts this transition only after this call has returned. Measured only from
            //      `viewDidAppear`. From an earlier callback the outer page's sizing could then animate, and the growth of issue
            //      #906 could return (not measured).
            // [CN] 从下面那次变化的回调中发起的本类带动画变化会重新开启动画，直到外层变化返回，因为 UIKit 在本调用返回之后才开始这次转场。
            //      只实测过从 `viewDidAppear` 发起的情况。从更早的回调发起时，外层页面的尺寸设置可能因此带动画，issue #906 的放大可能
            //      再次出现（未实测）。
            UIView.setAnimationsEnabled(true)
            change()
        } else if UIView.areAnimationsEnabled, cylCanGrowOnScreen(page, animated: animated) {
            let previous = Self.cylHasDisabledAnimations
            Self.cylHasDisabledAnimations = true
            UIView.performWithoutAnimation(change)
            Self.cylHasDisabledAnimations = previous
        } else {
            change()
        }
    }

    // FIX: issue #906
    // [EN] From iOS 27, a page that hides the tab bar without animation can grow on screen from the top left corner: UIKit sizes it
    //      inside the animation that hides the bar. So a change runs with animations disabled when all of this is true: iOS 27 or
    //      later; `animated` is false; the page (pushed, or last of `setViewControllers`) already has `hidesBottomBarWhenPushed`;
    //      the tab bar is visible; the tab bar controller's view is in a window; animations are enabled at the call.
    //      For that one change, `UIView` animations started in `viewDidLoad`, `viewWillAppear`, `viewDidAppear`, the leaving
    //      page's disappear callbacks and the navigation delegate callbacks apply at once. A nested animated push of
    //      this class keeps its animation (measured: from `viewDidAppear`); a nested `setViewControllers` takes the same branch (not
    //      measured). An explicit `CABasicAnimation` and an animation already running on another view are kept.
    // [CN] 从 iOS 27 起，不带动画且隐藏 TabBar 的页面可能在屏幕上从左上角放大：UIKit 在隐藏 TabBar 的动画内设置其尺寸。因此当以下条件全部
    //      成立时，这次变化在禁用动画的状态下执行：iOS 27 及以上；`animated` 为 false；页面（被 push 的，或 `setViewControllers` 的最后一个）
    //      已设置 `hidesBottomBarWhenPushed`；TabBar 可见；TabBarController 的 view 在 window 中；调用时动画处于开启状态。
    //      仅这一次变化中，`viewDidLoad`、`viewWillAppear`、`viewDidAppear`、离开页面的消失回调、导航代理回调里启动的 `UIView`
    //      动画会立即生效。嵌套发起的本类带动画 push 保留动画（实测：从 `viewDidAppear` 中发起）；嵌套的 `setViewControllers` 走同一分支（未实测）。
    //      显式的 `CABasicAnimation` 与其他视图上已在运行的动画保留。
    private func cylCanGrowOnScreen(_ page: UIViewController?, animated: Bool) -> Bool {
        if #available(iOS 27.0, *), !animated, page?.hidesBottomBarWhenPushed == true,
           tabBarController?.tabBar.isHidden == false, tabBarController?.viewIfLoaded?.window != nil {
            return true
        }
        return false
    }

    open override func popToRootViewController(animated: Bool) -> [UIViewController]? {
        let viewControllers = super.popToRootViewController(animated: animated)
        cylBaseNavigationToggleTabBarHidden()
        return viewControllers
    }

    open override func popViewController(animated: Bool) -> UIViewController? {
        let viewController = super.popViewController(animated: animated)
        cylBaseNavigationToggleTabBarHidden()
        return viewController
    }

    open override func popToViewController(_ viewController: UIViewController, animated: Bool) -> [UIViewController]? {
        let viewControllers = super.popToViewController(viewController, animated: animated)
        cylBaseNavigationToggleTabBarHidden()
        return viewControllers
    }
}
