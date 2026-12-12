package com.cyl.animateditem

import android.content.res.Configuration
import android.view.View

/** [EN] Found by name, as every tag of this module: Flutter and React Native compile these sources into their own module. [CN] 与本模块其他 tag 一样按名称查找：Flutter 与 React Native 把这些源码编译进它们自己的模块。 */
private const val STYLE_TAG = "cyl_user_interface_style"

/**
 * [EN] Sets the interface style of one view and everything inside it: `Configuration.UI_MODE_NIGHT_YES` or `UI_MODE_NIGHT_NO` makes
 *      them draw their dark or light colors whatever the system theme; `UI_MODE_NIGHT_UNDEFINED` removes it, so they follow their
 *      resources again. Android has no per-view appearance, so the library keeps it on the view (iOS `overrideUserInterfaceStyle`).
 *      The views are not told: after a change, call `dispatchConfigurationChanged` on the children already shown.
 * [CN] 设置单个视图及其内部所有视图的界面样式：`Configuration.UI_MODE_NIGHT_YES` 或 `UI_MODE_NIGHT_NO` 使它们无论系统主题如何都按深色或浅色绘制；
 *      `UI_MODE_NIGHT_UNDEFINED` 移除该设置，重新跟随各自的资源。Android 没有单视图外观，因此由本库记录在视图上（对应 iOS 的
 *      `overrideUserInterfaceStyle`）。不会通知视图：修改后对已显示的子视图调用 `dispatchConfigurationChanged`。
 */
fun View.cyl_setUserInterfaceStyle(nightMode: Int) {
    cyl_setTag(STYLE_TAG, nightMode.takeIf { it == Configuration.UI_MODE_NIGHT_YES || it == Configuration.UI_MODE_NIGHT_NO })
}

/** [EN] The style set on this view itself, or `UI_MODE_NIGHT_UNDEFINED`. [CN] 本视图自身设置的样式，没有时为 `UI_MODE_NIGHT_UNDEFINED`。 */
val View.cyl_userInterfaceStyle: Int
    get() = cyl_getTag(STYLE_TAG) as? Int ?: Configuration.UI_MODE_NIGHT_UNDEFINED

/**
 * [EN] `base` with the night mode of the nearest style set on this view or a parent; `base` itself without one. Every colour,
 *      file and image that depends on night mode is chosen with this.
 * [CN] 按本视图或某个父视图上最近设置的样式调整 `base` 的夜间模式；没有设置时返回 `base` 本身。所有依赖夜间模式的颜色、文件与图片都据此选择。
 */
fun View.cyl_styleConfiguration(base: Configuration = resources.configuration): Configuration {
    // [EN] The tag key is found once, not for every parent: this runs for each cell a list binds while it scrolls, and the lookup by name
    //      was about 7 % of the main thread after a fling (CollectionViewClassifyMenu issue #9, sampled 2026-12-10).
    // [CN] tag 的 key 只查找一次，而不是每个父视图查找一次：列表滚动时每绑定一个 cell 都会执行这里，按名称查找曾占快速滑动之后主线程约 7 %
    //      （CollectionViewClassifyMenu issue #9，2026-12-10 采样）。
    val key = CYLAnimatedItemResources.id(context, STYLE_TAG)
    if (key == 0) return base
    var view: View? = this
    while (view != null) {
        val style = view.getTag(key) as? Int ?: Configuration.UI_MODE_NIGHT_UNDEFINED
        if (style != Configuration.UI_MODE_NIGHT_UNDEFINED) {
            if (base.uiMode and Configuration.UI_MODE_NIGHT_MASK == style) return base
            return Configuration(base).apply { uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or style }
        }
        view = view.parent as? View
    }
    return base
}
