// [EN] The method name is the iOS name on purpose (`tabBar_didSelectItem` is `-tabBar:didSelectItem:`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`tabBar_didSelectItem` 即 `-tabBar:didSelectItem:`），见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100")

package com.cyl.tabbar

/**
 * [EN] `CYLFlatDesignTabBarDelegate`: the delegate of a `CYLTabBar` that is used on its own, without a `CYLTabBarController`
 *      (`CYLTabBar.items`). Told about user taps; a tab bar owned by a controller reports to the controller's delegate instead.
 * [CN] `CYLFlatDesignTabBarDelegate`：单独使用（不带 `CYLTabBarController`，见 `CYLTabBar.items`）的 `CYLTabBar` 的代理，接收用户点击；
 *      由控制器持有的 TabBar 改为向控制器的代理上报。
 */
interface CYLFlatDesignTabBarDelegate {
    /**
     * [EN] `-tabBar:didSelectItem:`: the user tapped an enabled item that has no `cyl_tapBlock`; the item is selected. Not called for
     *      an item with a `cyl_tapBlock` (it acts instead), nor for a disabled item. Optional.
     * [CN] 用户点击了没有 `cyl_tapBlock` 的可用 item，该 item 被选中。有 `cyl_tapBlock` 的 item 改为执行该回调，不调用本方法；
     *      不可用的 item 也不调用。可选。
     */
    fun tabBar_didSelectItem(tabBar: CYLTabBar, item: CYLTabBarItem) { /* [EN] Optional. [CN] 可选。 */ }
}
