package com.cyl.tabbar

import android.graphics.drawable.Drawable
import java.util.WeakHashMap

/**
 * [EN] Remembers that a drawable was made from a name, a file path or a URL, because the "automatic" icon rendering mode depends on it, as on
 *      iOS: such an image stays original; a "system:" name (iOS SF Symbol) is a template; a drawable the app passes as an object is not listed
 *      here. An icon set in place (`setTabBarItemIcon`, also URL icons) is never tinted, in any mode, as on iOS. A copy of a listed drawable has to be listed
 *      too (`copy`).
 * [CN] 记录 drawable 是由名称、文件路径或 URL 生成的，因为 "automatic" 图标渲染模式与 iOS 一样取决于来源：此类图片保持原图；"system:" 名称
 *      （iOS 的 SF Symbol）为模板；App 以对象传入的 drawable 不在记录中。原地设置的图标（`setTabBarItemIcon`，含网络图标）在任何模式下都不着色，与 iOS 相同。记录中
 *      drawable 的副本也要记录（`copy`）。
 */
internal object CYLIconSource {
    enum class Kind { NAMED, SYMBOL, SET_IN_PLACE }

    // [EN] Keys are weak and compared by identity (`Drawable` does not override `equals`). [CN] 键为弱引用，按实例比较。
    private val sources = WeakHashMap<Drawable, Kind>()

    /**
     * [EN] `drawable` was made from `name`. [CN] `drawable` 由 `name` 生成。
     */
    @Synchronized fun mark(drawable: Drawable?, name: String) {
        if (drawable != null) sources[drawable] = if (name.startsWith("system:")) Kind.SYMBOL else Kind.NAMED
    }

    /**
     * [EN] `drawable` was set with `setTabBarItemIcon`. [CN] `drawable` 由 `setTabBarItemIcon` 设置。
     */
    @Synchronized fun markSetInPlace(drawable: Drawable?) {
        if (drawable != null) sources[drawable] = Kind.SET_IN_PLACE
    }

    /**
     * [EN] `to` is a copy of `from`. [CN] `to` 是 `from` 的副本。
     */
    @Synchronized fun copy(from: Drawable, to: Drawable) {
        sources[from]?.let { sources[to] = it }
    }

    /**
     * [EN] null: passed as an object. A light / dark pair (`CYLDynamicDrawable`) without a record of its own takes its kind from its
     *      parts: with an object among them it follows the object rule, otherwise it is judged by the part shown now, as iOS keeps the
     *      rendering mode of each appearance.
     * [CN] null 表示以对象传入。没有自身记录的浅色 / 深色组合图片（`CYLDynamicDrawable`）由其两部分决定：其中有对象时按对象规则，否则按当前显示的
     *      那一张判定，与 iOS 按外观分别保留渲染方式一致。
     */
    @Synchronized fun kindOf(drawable: Drawable): Kind? {
        val image = (drawable as? CYLThemeImage)?.cyl_rawImage ?: drawable
        sources[image]?.let { return it }
        if (image !is CYLDynamicDrawable || kindOf(image.light) == null || kindOf(image.dark) == null) return null
        return kindOf(image.resolved)
    }
}
