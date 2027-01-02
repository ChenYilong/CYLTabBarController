// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100")

package com.cyl.tabbar

import android.view.View

/**
 * [EN] `CYLTabBarControllerDelegate` (and the `UITabBarControllerDelegate` methods it extends), every method optional.
 * [CN] `CYLTabBarControllerDelegate`（含其继承的 `UITabBarControllerDelegate` 方法），每个方法都可选。
 */
interface CYLTabBarControllerDelegate {

    // MARK: - UITabBarControllerDelegate

    /**
     * [EN] Return false to refuse the selection. [CN] 返回 false 拒绝选中。
     */
    fun tabBarController_shouldSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean = true

    fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController) { /* [EN] Optional. [CN] 可选。 */ }

    /**
     * [EN] `-tabBarController:animationControllerForTransitionFromViewController:toViewController:`: return a
     *      `CYLTabBarSlideTransitionAnimator` to slide between the pages; null: no transition.
     * [CN] 返回 `CYLTabBarSlideTransitionAnimator` 以滑动切换页面；null：无转场。
     */
    fun tabBarController_animationControllerForTransition(tabBarController: CYLTabBarController, fromViewController: CYLViewController, toViewController: CYLViewController): CYLTabBarSlideTransitionAnimator? = null

    /**
     * [EN] `-tabBarController:interactionControllerForAnimationController:`: a `CYLTabBarInteractiveTransition` while a pan drives the transition. [CN] 拖动驱动转场时返回 `CYLTabBarInteractiveTransition`。
     */
    fun tabBarController_interactionControllerForAnimationController(tabBarController: CYLTabBarController, animationController: CYLTabBarSlideTransitionAnimator): CYLTabBarInteractiveTransition? = null

    // MARK: - CYLTabBarControllerDelegate

    /**
     * [EN] Issue #19: whether selecting `viewController` needs the user to be logged in. [CN] 选中该页面是否需要登录（issue #19）。
     */
    fun tabBarController_requiresLoginToSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean =
        tabBarController.cyl_isLoginRequiredForViewController(viewController)

    /**
     * [EN] Issue #19: present the login UI, then call `completion(loggedIn)`. [CN] 展示登录界面，完成后调用 `completion(loggedIn)`（issue #19）。
     */
    fun tabBarController_presentLoginForViewController(tabBarController: CYLTabBarController, viewController: CYLViewController, completion: (Boolean) -> Unit) {
        completion(false)
    }

    /**
     * [EN] A tab button was tapped (after the selection). [CN] 点击了某个 Tab 按钮（选中之后）。
     */
    fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { /* [EN] Optional. [CN] 可选。 */ }

    /**
     * [EN] A gesture on a tab button (#535): tap, double tap, long press, swipe. [CN] Tab 按钮上的手势（#535）。
     */
    fun tabBarController_didRecognizeTabBarItemGesture(tabBarController: CYLTabBarController, gesture: CYLEnums.CYLTabBarItemGesture, control: View, viewController: CYLViewController?) { /* [EN] Optional. [CN] 可选。 */ }

    /**
     * [EN] A long press on a tab button, on the plus button when a rows block is set or `tabBarController_itemsForLongPressControl`
     *      returns a list (the control is the plus button) or, on a symmetric bar, on the library's "More" (the control is the "More"
     *      button). A delegate counts as listening for a long press on a tab and on "More". An app that builds its rows in this callback
     *      uses the rows block: on Android the delegate's rows are asked for before the callback on the plus button.
     * [CN] 长按了某个 Tab 按钮；设置了 rows block 或 `tabBarController_itemsForLongPressControl` 返回列表时长按 PlusButton（控件为 PlusButton）；
     *      或长按对称 TabBar 上库自带的「更多」（控件为「更多」按钮）。设置代理即表示在监听 Tab 与「更多」的长按。在本回调中构造各行的 App 请使用
     *      rows block：Android 上 PlusButton 先向代理询问各行，再调用本回调。
     */
    fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { /* [EN] Optional. [CN] 可选。 */ }
    /**
     * [EN] `-tabBarController:itemsForLongPressControl:`: the rows of the tab card a long press on `control` opens; null or empty for none
     *      (the default). Asked after `tabBarController_didLongPressControl` and the gesture callback (docs/Tab-Card.md). For the plus button
     *      alone it is asked first: null means no long press (no callback, the lift clicks); a list, also an empty one, fires the callbacks
     *      and takes the lift.
     * [CN] 长按 `control` 时打开的 Tab 卡片的各行；null 或空表示没有（默认）。在 `tabBarController_didLongPressControl` 与手势回调之后询问（docs/Tab-Card.md）。仅对 PlusButton 先询问：null 表示不算长按（没有回调，抬起即点击）；返回列表（空列表也算）则触发回调并接管抬起。
     */
    fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? = null

    /**
     * [EN] The user changed the order of the tabs, or it was reset: the identifiers in the new order (docs/More-Sheet.md).
     * [CN] 用户调整了 Tab 顺序或顺序被还原：新顺序下的标识（docs/More-Sheet.md）。
     */
    fun tabBarController_didReorderTabsWithIdentifiers(tabBarController: CYLTabBarController, identifiers: List<String>) { /* [EN] Optional. [CN] 可选。 */ }

    /**
     * [EN] Custom tab actions: whether the tab runs an action instead of being selected. [CN] 自定义 Tab 动作：是否执行动作而不是选中。
     */
    fun tabBarController_shouldPerformCustomActionForViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean =
        tabBarController.cyl_isCustomActionTabViewController(viewController)

    fun tabBarController_performCustomActionForViewController(tabBarController: CYLTabBarController, viewController: CYLViewController) { /* [EN] Optional. [CN] 可选。 */ }

    /**
     * [EN] Liquid Glass only on iOS; Android has no lens view: the answer is ignored. [CN] 仅 iOS 液态玻璃；Android 没有镜片视图，返回值被忽略。
     */
    fun tabBarController_shouldShowPlatterLiquidLensViewForControl(tabBarController: CYLTabBarController, control: View): Boolean = true

    /**
     * [EN] An asynchronous page arrived (`page`), or failed (nil) and the tab was removed (docs/Tab-Page-Registry.md). [CN] 异步页面到达（或失败，Tab 已移除）。
     */
    fun cyl_tabBarController_didLoadPage(tabBarController: CYLTabBarController, page: CYLViewController?, placeholder: CYLViewController, index: Int) { /* [EN] Optional. [CN] 可选。 */ }
}
