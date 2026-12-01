package com.cyl.tabbar

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.Configuration
import android.graphics.drawable.Drawable
import android.widget.ImageView
import com.cyl.animateditem.cyl_styleConfiguration

/**
 * [EN] A cover for [CYLTabBarItemButton.cyl_coverView] with a light and a dark image. It draws `darkImage` while the bar is dark:
 *      the skin's `CYLTabBarUserInterfaceStyle` first, else the system, as a dynamic `UIImage` does on iOS. Without `darkImage`
 *      it draws `image` in both. Decorative: a screen reader reads the tab.
 * [CN] 供 [CYLTabBarItemButton.cyl_coverView] 使用、带浅色与深色图片的封面。TabBar 为深色时绘制 `darkImage`：先看皮肤的
 *      `CYLTabBarUserInterfaceStyle`，否则看系统，与 iOS 的动态 `UIImage` 一致。没有 `darkImage` 时两种外观都绘制 `image`。装饰性视图：
 *      屏幕阅读器朗读 Tab。
 */
@SuppressLint("ViewConstructor", "AppCompatCustomView") // [EN] Made from code with its images. [CN] 只在代码中携带图片创建。
class CYLTabBarCoverImageView(context: Context, private val image: Drawable, private val darkImage: Drawable? = null) : ImageView(context) {

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        show(cyl_styleConfiguration())
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        show(cyl_styleConfiguration())
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        show(cyl_styleConfiguration(newConfig))
    }

    private fun show(styled: Configuration) {
        val night = (styled.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val wanted = darkImage?.takeIf { night } ?: image
        if (drawable !== wanted) setImageDrawable(wanted)
    }
}
