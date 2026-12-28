//
//  CYLBaseNavigationController.swift
//  CYLTabBarController
//
//  Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 03/06/19.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import QuartzCore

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

    open override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        cylBaseNavigationWillPush(viewController)
        // [EN] The layout steps below are for iOS 27+, where the page can grow (issue 906). Older systems push as before.
        // [CN] 下面的布局步骤只用于会出现放大问题的 iOS 27+（issue 906）。更早的系统按原样 push。
        guard #available(iOS 27.0, *) else {
            super.pushViewController(viewController, animated: animated)
            return
        }
        guard !animated else {
            super.pushViewController(viewController, animated: true)
            // FIX: iOS 27+ — force the final layout outside the push animation so the page does not grow from
            //      CGRect.zero (darjeelingsteve.com / FB19766298).
            // [CN] FIX：iOS 27+ 在 push 动画之外强制最终布局，避免页面从 CGRect.zero 放大（darjeelingsteve.com / FB19766298）。
            transitionCoordinator?.animate(alongsideTransition: { _ in
                UIView.performWithoutAnimation {
                    viewController.view.layoutIfNeeded()
                }
            }, completion: nil)
            return
        }
        // FIX: iOS 27+ — `hidesBottomBarWhenPushed` + `animated: false` first lays the page out at CGRect.zero or the
        //      tab-bar-inset size, then Core Animation interpolates to the final frame (a visible grow). Disable actions,
        //      pin the frame, strip in-flight animations, and repeat on the next run loop when UIKit's deferred pass runs.
        //      Apple Developer Forums (UIKit, Nov 2026); docs/FAQ.md.
        // [CN] FIX：iOS 27+ 在 `hidesBottomBarWhenPushed` 且 `animated: false` 时，页面会先按 CGRect.zero 或扣除 TabBar 的尺寸
        //      布局，再由 Core Animation 插值到最终 frame（可见的放大）。关闭隐式动画、钉死 frame、清掉进行中的动画，并在
        //      UIKit 延迟布局的下一轮 run loop 再做一次。
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        UIView.performWithoutAnimation {
            super.pushViewController(viewController, animated: false)
            Self.cylApplyFinalPushLayout(for: viewController, in: self)
        }
        CATransaction.commit()
        transitionCoordinator?.animate(alongsideTransition: { [weak self] _ in
            guard let self, self.topViewController === viewController else { return }
            Self.cylApplyFinalPushLayoutWithoutAnimation(for: viewController, in: self)
        }, completion: nil)
        DispatchQueue.main.async { [weak self, weak viewController] in
            guard let self, let viewController,
                  self.topViewController === viewController,
                  viewController.isViewLoaded,
                  viewController.view.superview != nil else { return }
            Self.cylApplyFinalPushLayoutWithoutAnimation(for: viewController, in: self)
        }
    }

    private static func cylApplyFinalPushLayoutWithoutAnimation(for viewController: UIViewController,
                                                                 in navigationController: UINavigationController) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        UIView.performWithoutAnimation {
            cylApplyFinalPushLayout(for: viewController, in: navigationController)
        }
        CATransaction.commit()
    }

    /// [EN] Pins the pushed page to its container, clears in-flight frame animations, and lays out the hierarchy.
    /// [CN] 将被 push 的页面钉在容器上，清掉进行中的 frame 动画，并布局整个层级。
    private static func cylApplyFinalPushLayout(for viewController: UIViewController,
                                                 in navigationController: UINavigationController) {
        guard let pushedView = viewController.view else { return }
        if let container = pushedView.superview {
            pushedView.frame = container.bounds
            cylRemoveFrameAnimations(in: container)
        }
        cylRemoveFrameAnimations(in: pushedView)
        pushedView.setNeedsLayout()
        pushedView.layoutIfNeeded()
        navigationController.view.setNeedsLayout()
        navigationController.view.layoutIfNeeded()
        // [EN] Only nudge when the tab bar is actually hidden for this push; otherwise the 0.5 pt frame toggle
        //      forces unnecessary safe-area churn across the whole tab hierarchy.
        // [CN] 仅在本次 push 真正隐藏 TabBar 时才轻推；否则 0.5 pt 的 frame 切换会在整个 Tab 层级上造成多余的安全区域抖动。
        guard viewController.hidesBottomBarWhenPushed,
              let tabBarControllerView = navigationController.tabBarController?.view else { return }
        // [EN] A 1 pt frame nudge forces UIKit to recompute safe-area geometry after the tab bar is hidden.
        // [CN] 1 pt 的 frame 轻推迫使 UIKit 在 TabBar 隐藏后重新计算安全区域几何。
        let frame = tabBarControllerView.frame
        tabBarControllerView.frame = frame.insetBy(dx: 0, dy: 0.5)
        tabBarControllerView.frame = frame
        tabBarControllerView.setNeedsLayout()
        tabBarControllerView.layoutIfNeeded()
        cylRemoveFrameAnimations(in: tabBarControllerView)
    }

    /// [EN] Removes only geometry animations so badge / spinner / tab-bar transitions keep running.
    /// [CN] 只移除几何动画，避免打断角标 / 转圈 / TabBar 转场等无关动画。
    private static func cylRemoveFrameAnimations(in view: UIView) {
        let keys = ["bounds", "position", "bounds.size", "bounds.origin", "frame"]
        func strip(_ layer: CALayer) {
            keys.forEach { layer.removeAnimation(forKey: $0) }
        }
        strip(view.layer)
        view.layer.sublayers?.forEach(strip)
        for subview in view.subviews {
            strip(subview.layer)
        }
    }

    open override func setViewControllers(_ viewControllers: [UIViewController], animated: Bool) {
        super.setViewControllers(viewControllers, animated: animated)
        cylBaseNavigationToggleTabBarHidden()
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
