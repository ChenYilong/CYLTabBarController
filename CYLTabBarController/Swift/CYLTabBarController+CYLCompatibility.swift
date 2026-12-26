//
//  CYLTabBarController+CYLCompatibility.swift
//  CYLTabBarController
//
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
 * [EN] The deprecated Lottie names kept for compatibility (they forward to the neutral animation API), the layout block
 *      setter and `-rootWindow`. The members Swift never had are obsoleted for Swift: Objective-C only. Translated from
 *      Objective-C (docs/Swift-Migration.md, step 104).
 * [CN] 为兼容保留的已废弃 Lottie 名称（转发给通用动画 API）、布局 block 的设置方法与 `-rootWindow`。Swift 中原本没有的成员对 Swift
 *      标记为 obsoleted：仅供 Objective-C 使用。已从 Objective-C 翻译（docs/Swift-Migration.md，第 104 步）。
 */
extension CYLTabBarController {

    /**
     [EN] Deprecated: use `tabBarItemAnimationURLs`. [CN] 已废弃：请使用 `tabBarItemAnimationURLs`。
     */
    @available(swift, obsoleted: 1.0, renamed: "tabBarItemAnimationURLs")
    @available(*, deprecated, message: "Use tabBarItemAnimationURLs")
    @objc public var lottieURLs: NSMutableArray {
        tabBarItemAnimationURLs
    }

    /**
     [EN] Deprecated: use `tabBarItemAnimationSizes`. [CN] 已废弃：请使用 `tabBarItemAnimationSizes`。
     */
    @available(swift, obsoleted: 1.0, renamed: "tabBarItemAnimationSizes")
    @available(*, deprecated, message: "Use tabBarItemAnimationSizes")
    @objc public var lottieSizes: NSMutableArray {
        tabBarItemAnimationSizes
    }

    /**
     [EN] Sets the block invoked in `-viewDidLayoutSubviews`. Objective-C only: Swift sets `viewDidLayoutSubviewsBlock`.
     [CN] 设置在 `-viewDidLayoutSubviews` 中回调的 block。仅供 Objective-C 使用：Swift 直接设置 `viewDidLayoutSubviewsBlock`。
     */
    @available(swift, obsoleted: 1.0, message: "Set viewDidLayoutSubviewsBlock")
    @objc(setViewDidLayoutSubViewsBlock:)
    public func setViewDidLayoutSubViewsBlock(_ block: CYLViewDidLayoutSubViewsBlock?) {
        viewDidLayoutSubviewsBlock = block
    }

    @objc(lottieViewAdded)
    open var lottieViewAdded: Bool {
        @objc(isLottieViewAdded) get { cylIsLottieViewAdded() }
    }

    func cylIsLottieViewAdded() -> Bool {
        isTabBarItemAnimationViewAdded
    }

    // [EN] nil before the app has a window (at launch), as the Objective-C method returned; a non-optional result crashed
    //      the Objective-C example at launch (step 104, fixed in step 109). [CN] App 还没有窗口时（启动时）为 nil，与原 Objective-C 方法相同；
    //      非可选的返回值曾使 Objective-C 示例启动即崩溃（第 104 步引入，第 109 步修复）。
    @objc(rootWindow)
    open func rootWindow() -> UIWindow! {
        cylGetRootWindow()
    }
}
