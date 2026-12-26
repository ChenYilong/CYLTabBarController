package com.cyl.tabbar

import android.graphics.drawable.Drawable
import java.util.WeakHashMap

/**
 * [EN] Remembers that a drawable was made from a name, a file path or a URL, because the "automatic" icon rendering mode depends on it, as on
 *      iOS: such an image stays original; a "system:" name (iOS SF Symbol) is a template; a drawable the app passes as an object is not listed
 *      here. A copy of a listed drawable has to be listed too (`copy`).
 * [CN] 记录 drawable 是由名称、文件路径或 URL 生成的，因为 "automatic" 图标渲染模式与 iOS 一样取决于来源：此类图片保持原图；"system:" 名称
 *      （iOS 的 SF Symbol）为模板；App 以对象传入的 drawable 不在记录中。记录中 drawable 的副本也要记录（`copy`）。
 */
internal object CYLIconSource {
    // [EN] true: a "system:" symbol. Keys are weak and compared by identity (`Drawable` does not override `equals`). [CN] true 表示 "system:" 符号。键为弱引用，按实例比较。
    private val symbols = WeakHashMap<Drawable, Boolean>()

    /** [EN] `drawable` was made from `name`. [CN] `drawable` 由 `name` 生成。 */
    @Synchronized fun mark(drawable: Drawable?, name: String) {
        if (drawable != null) symbols[drawable] = name.startsWith("system:")
    }

    /** [EN] `to` is a copy of `from`. [CN] `to` 是 `from` 的副本。 */
    @Synchronized fun copy(from: Drawable, to: Drawable) {
        symbols[from]?.let { symbols[to] = it }
    }

    /** [EN] null: passed as an object; else whether it is a "system:" symbol. [CN] null 表示以对象传入；否则表示是否为 "system:" 符号。 */
    @Synchronized fun isSymbol(drawable: Drawable): Boolean? = symbols[(drawable as? CYLThemeImage)?.cyl_rawImage ?: drawable]
}
