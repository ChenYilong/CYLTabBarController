// [EN] The method names are the iOS names on purpose (`cyl_imageWithColor` is `+cyl_imageWithColor:size:`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称，见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100")

package com.cyl.tabbar

import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Handler
import android.os.Looper
import android.view.View
import com.cyl.animateditem.cyl_styleConfiguration
import androidx.annotation.ColorInt
import kotlin.concurrent.thread

/**
 * [EN] The Android twins of the iOS `UIColor`, `UIImage` and `UIControl` extensions of CYLTabBarController (`UIColor(CYLTabBarControllerExtention)`,
 *      `UIImage(CYLTabBarControllerExtention)`, `UIControl(CYLTabBarControllerExtention)`, `UIView(CYLTabBarMetrics)`).
 * [CN] CYLTabBarController 在 iOS 上 `UIColor`、`UIImage`、`UIControl` 扩展的 Android 对应实现。
 */

// MARK: - Colors 颜色

/**
 * [EN] `UIColor +cyl_colorWithLightColor:darkColor:` and the semantic colors: a color with a light and a dark value, resolved against
 *      the current appearance of a context (the iOS dynamic color). Without a dark value both appearances use `light`.
 * [CN] `UIColor +cyl_colorWithLightColor:darkColor:` 与语义颜色：同时带浅色与深色值，按 context 当前外观解析（对应 iOS 动态颜色）。没有深色值时两种外观都用 `light`。
 */
class CYLDynamicColor(@param:ColorInt val light: Int, @param:ColorInt val dark: Int? = null) {
    /** [EN] The value for the appearance of `context`. [CN] `context` 当前外观下的颜色值。 */
    @ColorInt fun resolve(context: Context): Int = if (CYLUserInterface.isDark(context)) dark ?: light else light
    /** [EN] The value for an explicit appearance. [CN] 指定外观下的颜色值。 */
    @ColorInt fun resolve(isDark: Boolean): Int = if (isDark) dark ?: light else light
    /** [EN] The value for the appearance of `view` (its skin included). [CN] `view` 当前外观（含皮肤）下的颜色值。 */
    @ColorInt fun resolve(view: View): Int = resolve(CYLUserInterface.isDark(view))
}

/** [EN] The appearance of a context. [CN] context 的外观。 */
object CYLUserInterface {
    @JvmStatic fun isDark(context: Context): Boolean =
        context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
    /** [EN] The appearance of a view: the skin's `CYLTabBarUserInterfaceStyle` first, else the system. [CN] 视图的外观：先看皮肤的 `CYLTabBarUserInterfaceStyle`，否则看系统。 */
    @JvmStatic fun isDark(view: View): Boolean =
        view.cyl_styleConfiguration().uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
}

/**
 * [EN] `UIColor (CYLTabBarControllerExtention)`: the system colors by their `cyl_` names (iOS 13+ values, light and dark) and the helpers.
 * [CN] `UIColor (CYLTabBarControllerExtention)`：按 `cyl_` 命名的系统颜色（iOS 13+ 的浅色与深色值）及辅助方法。
 */
object CYLColors {
    private fun rgb(light: Long, dark: Long = light) = CYLDynamicColor(0xFF000000.toInt() or light.toInt(), 0xFF000000.toInt() or dark.toInt())
    private fun rgba(light: Long, lightAlpha: Int, dark: Long, darkAlpha: Int) =
        CYLDynamicColor((lightAlpha shl 24) or light.toInt(), (darkAlpha shl 24) or dark.toInt())
    private fun percent(value: Int) = (value * 255 + 50) / 100

    @JvmStatic fun cyl_colorWithLightColor(@ColorInt light: Int, @ColorInt dark: Int?) = CYLDynamicColor(light, dark)
    /** [EN] `+cyl_randomColor`: a random bright color. [CN] 随机的明亮颜色。 */
    @ColorInt @JvmStatic fun cyl_randomColor(random: java.util.Random = java.util.Random()): Int =
        android.graphics.Color.HSVToColor(floatArrayOf(random.nextInt(256) / 256f * 360f, random.nextInt(128) / 256f + 0.5f, random.nextInt(128) / 256f + 0.5f))

    @JvmStatic val cyl_systemRedColor = rgb(0xFF3B30, 0xFF453A)
    @JvmStatic val cyl_systemGreenColor = rgb(0x34C759, 0x30D158)
    @JvmStatic val cyl_systemBlueColor = rgb(0x007AFF, 0x0A84FF)
    @JvmStatic val cyl_systemOrangeColor = rgb(0xFF9500, 0xFF9F0A)
    @JvmStatic val cyl_systemYellowColor = rgb(0xFFCC00, 0xFFD60A)
    @JvmStatic val cyl_systemPinkColor = rgb(0xFF2D55, 0xFF375F)
    @JvmStatic val cyl_systemPurpleColor = rgb(0xAF52DE, 0xBF5AF2)
    @JvmStatic val cyl_systemTealColor = rgb(0x30B0C7, 0x40C8E0)
    @JvmStatic val cyl_systemIndigoColor = rgb(0x5856D6, 0x5E5CE6)
    @JvmStatic val cyl_systemGrayColor = rgb(0x8E8E93)
    @JvmStatic val cyl_systemGray2Color = rgb(0xAEAEB2, 0x636366)
    @JvmStatic val cyl_systemGray3Color = rgb(0xC7C7CC, 0x48484A)
    @JvmStatic val cyl_systemGray4Color = rgb(0xD1D1D6, 0x3A3A3C)
    @JvmStatic val cyl_systemGray5Color = rgb(0xE5E5EA, 0x2C2C2E)
    @JvmStatic val cyl_systemGray6Color = rgb(0xF2F2F7, 0x1C1C1E)
    @JvmStatic val cyl_labelColor = rgb(0x000000, 0xFFFFFF)
    @JvmStatic val cyl_secondaryLabelColor = rgba(0x3C3C43, percent(60), 0xEBEBF5, percent(60))
    @JvmStatic val cyl_tertiaryLabelColor = rgba(0x3C3C43, percent(30), 0xEBEBF5, percent(30))
    @JvmStatic val cyl_quaternaryLabelColor = rgba(0x3C3C43, percent(18), 0xEBEBF5, percent(16))
    @JvmStatic val cyl_linkColor = rgb(0x007AFF, 0x0984FF)
    @JvmStatic val cyl_placeholderTextColor = rgba(0x3C3C43, percent(30), 0xEBEBF5, percent(30))
    @JvmStatic val cyl_separatorColor = rgba(0x3C3C43, percent(29), 0x545458, percent(60))
    @JvmStatic val cyl_opaqueSeparatorColor = rgb(0xC6C6C8, 0x38383A)
    @JvmStatic val cyl_systemBackgroundColor = rgb(0xFFFFFF, 0x000000)
    @JvmStatic val cyl_secondarySystemBackgroundColor = rgb(0xF2F2F7, 0x1C1C1E)
    @JvmStatic val cyl_tertiarySystemBackgroundColor = rgb(0xFFFFFF, 0x2C2C2E)
    @JvmStatic val cyl_systemGroupedBackgroundColor = rgb(0xF2F2F7, 0x000000)
    @JvmStatic val cyl_secondarySystemGroupedBackgroundColor = rgb(0xFFFFFF, 0x1C1C1E)
    @JvmStatic val cyl_tertiarySystemGroupedBackgroundColor = rgb(0xF2F2F7, 0x2C2C2E)
    @JvmStatic val cyl_systemFillColor = rgba(0x787880, percent(20), 0x787880, percent(36))
    @JvmStatic val cyl_secondarySystemFillColor = rgba(0x787880, percent(16), 0x787880, percent(32))
    @JvmStatic val cyl_tertiarySystemFillColor = rgba(0x767680, percent(12), 0x767680, percent(24))
    @JvmStatic val cyl_quaternarySystemFillColor = rgba(0x747480, percent(8), 0x767680, percent(18))
    @JvmStatic val cyl_lightTextColor = rgba(0xFFFFFF, percent(60), 0xFFFFFF, percent(60))
    @JvmStatic val cyl_darkTextColor = rgb(0x000000)
}

// MARK: - Images 图片

/**
 * [EN] `CYLImageLoadOptions`: the options of [CYLImages.cyl_loadImageWithURL] (the same raw values as on iOS). Combine with `or`.
 * [CN] `CYLImageLoadOptions`：[CYLImages.cyl_loadImageWithURL] 的选项（原始值与 iOS 相同），用 `or` 组合。
 */
object CYLImageLoadOptions {
    /** [EN] Memory, then disk, then the network. [CN] 内存、磁盘、网络依次查找。 */
    const val Default = 0
    /** [EN] Downloads again and stores the new image. [CN] 忽略缓存重新下载并缓存。 */
    const val RefreshCached = 1 shl 0
    /** [EN] Only from the caches, never downloads. [CN] 只读缓存，不下载。 */
    const val FromCacheOnly = 1 shl 1
    /** [EN] Memory only, not on disk. [CN] 只缓存在内存。 */
    const val MemoryCacheOnly = 1 shl 2
    /** [EN] Not in memory (disk still applies). [CN] 不缓存在内存。 */
    const val AvoidMemoryCache = 1 shl 3
}

/** [EN] A drawable that shows `light` or `dark` by the appearance of `context` at every draw (the iOS dynamic `UIImage`). [CN] 每次绘制时按 context 外观显示 `light` 或 `dark` 的 Drawable（对应 iOS 动态 UIImage）。 */
class CYLDynamicDrawable(private val context: Context, val light: Drawable, val dark: Drawable) : Drawable() {
    /** [EN] The drawable of the resolved appearance. [CN] 当前外观对应的 Drawable。 */
    val resolved: Drawable get() = if (CYLUserInterface.isDark(context)) dark else light
    override fun draw(canvas: Canvas) { resolved.also { it.bounds = bounds }.draw(canvas) }
    override fun setAlpha(alpha: Int) { light.alpha = alpha; dark.alpha = alpha }
    override fun setColorFilter(colorFilter: ColorFilter?) { light.colorFilter = colorFilter; dark.colorFilter = colorFilter }
    @Deprecated("Deprecated in Java") override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
    override fun getIntrinsicWidth(): Int = resolved.intrinsicWidth
    override fun getIntrinsicHeight(): Int = resolved.intrinsicHeight
}

/**
 * [EN] `UIImage (CYLTabBarControllerExtention)`: color images, light and dark images, name lookup and URL loading.
 * [CN] `UIImage (CYLTabBarControllerExtention)`：纯色图片、深浅色图片、按名称取图与按 URL 加载。
 */
object CYLImages {
    /** [EN] `+cyl_darkImageNameSuffix`: the suffix of dark image names ("_dark" by default; null or empty restores it to none). [CN] 深色图片名后缀（默认「_dark」；设为 null 或空则不使用后缀）。 */
    @JvmStatic var cyl_darkImageNameSuffix: String? = "_dark"
        set(value) { field = value?.takeIf { it.isNotEmpty() } }

    /** [EN] `+cyl_imageWithColor:size:` (pixels): null for a null color or an empty size; as a tab icon it stays original under "automatic", as on iOS. [CN] 纯色图片（像素）；颜色为空或尺寸为 0 时返回 null；作为 Tab 图标时在 "automatic" 下与 iOS 一样保持原图。 */
    @JvmStatic fun cyl_imageWithColor(@ColorInt color: Int?, width: Int, height: Int): Bitmap? {
        if (color == null || width <= 0 || height <= 0) return null
        return cyl_imageWithColor(color, width, height, 0f)?.also { CYLIconSource.markOriginalBitmap(it) }
    }

    /** [EN] `+cyl_imageWithColor:size:cornerRadius:` (pixels). [CN] 带圆角的纯色图片（像素）。 */
    @JvmStatic fun cyl_imageWithColor(@ColorInt color: Int?, width: Int, height: Int, cornerRadius: Float): Bitmap? {
        if (width <= 0 || height <= 0) return null
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color ?: android.graphics.Color.TRANSPARENT }
        Canvas(bitmap).drawRoundRect(RectF(0f, 0f, width.toFloat(), height.toFloat()), cornerRadius, cornerRadius, paint)
        return bitmap
    }

    /** [EN] `+cyl_tabItemPlaceholderImage`: a clear 1 x 1 image. [CN] 1 x 1 的透明占位图。 */
    @JvmStatic fun cyl_tabItemPlaceholderImage(): Bitmap = cyl_imageWithColor(android.graphics.Color.TRANSPARENT, 1, 1, 0f)!!

    /** [EN] `+cyl_imageWithLightImage:darkImage:`: switches with the appearance; one of them alone is returned as it is. [CN] 随外观切换；只有一张时原样返回。 */
    @JvmStatic fun cyl_imageWithLightImage(context: Context, light: Drawable?, dark: Drawable?): Drawable? =
        if (light == null || dark == null) light ?: dark else CYLDynamicDrawable(context, light, dark)

    /** [EN] `+cyl_lightOrDarkModeImageWithLightImage:darkImage:` (the same). [CN] 同 `cyl_imageWithLightImage`。 */
    @JvmStatic fun cyl_lightOrDarkModeImageWithLightImage(context: Context, light: Drawable?, dark: Drawable?) = cyl_imageWithLightImage(context, light, dark)

    /** [EN] `+cyl_lightOrDarkModeImageWithOwner:lightImage:darkImage:`: the image of the owner view's appearance. [CN] 按 owner 视图的外观取图。 */
    @JvmStatic fun cyl_lightOrDarkModeImageWithOwner(owner: View?, light: Drawable?, dark: Drawable?, context: Context? = owner?.context): Drawable? {
        if (light == null || dark == null) return light ?: dark
        if (owner != null) return if (CYLUserInterface.isDark(owner)) dark else light
        val host = context ?: return light
        return if (CYLUserInterface.isDark(host)) dark else light
    }

    /** [EN] `+cyl_lightOrDarkModeImageWithOwner:lightImageName:darkImageName:`: tinted as a drawable object, as iOS loads these `.automatic`; without a dark name the light one may be an absolute path. [CN] 按名称取浅色与深色图片；与 iOS 按 `.automatic` 加载一致，按 drawable 对象着色；没有深色名称时浅色可为绝对路径。 */
    @JvmStatic fun cyl_lightOrDarkModeImageWithOwner(owner: View, lightImageName: String, darkImageName: String?): Drawable? {
        val context = owner.context
        if (darkImageName.isNullOrEmpty()) return lightImageName.takeIf { it.isNotEmpty() }?.let { automaticImageFollowingDarkMode(context, it) }
        return cyl_lightOrDarkModeImageWithOwner(owner, drawableNamed(context, lightImageName, asObject = true), drawableNamed(context, darkImageName, asObject = true))
    }

    /** [EN] `+cyl_imageWithImageInfo:darkImageInfo:`: image infos are names or drawables. [CN] 图片信息为名称或 Drawable。 */
    @JvmStatic fun cyl_imageWithImageInfo(context: Context, imageInfo: Any?, darkImageInfo: Any?): Drawable? {
        val image = imageInfo?.let { cyl_getImageFromImageInfo(context, it) }
        val dark = darkImageInfo?.let { cyl_getImageFromImageInfo(context, it) } ?: return image
        return cyl_imageWithLightImage(context, image, dark)
    }

    /** [EN] `+cyl_getImageFromImageInfo:`: a name (the dark one by the suffix in dark mode when it exists) or a drawable. [CN] 名称（深色模式下优先取带后缀的图片）或 Drawable。 */
    @JvmStatic fun cyl_getImageFromImageInfo(context: Context, imageInfo: Any): Drawable? = when (imageInfo) {
        is Drawable -> imageInfo
        is Bitmap -> BitmapDrawable(context.resources, imageInfo)
        is String -> {
            val suffix = cyl_darkImageNameSuffix
            val dark = if (suffix != null && CYLUserInterface.isDark(context)) drawableNamed(context, imageInfo + suffix) else null
            dark ?: drawableNamed(context, imageInfo)
        }
        else -> null
    }

    /** [EN] `+cyl_imageNamed:`: the placeholder for a null info. [CN] 信息为空时返回占位图。 */
    @JvmStatic fun cyl_imageNamed(context: Context, imageInfo: Any?): Drawable? =
        if (imageInfo == null) BitmapDrawable(context.resources, cyl_tabItemPlaceholderImage()) else cyl_getImageFromImageInfo(context, imageInfo)

    /** [EN] `+cyl_assetImageName:userInterfaceStyle:`: the image of an explicit appearance (`isDark` null: the current one). [CN] 指定外观的图片（`isDark` 为 null 时取当前外观）。 */
    @JvmStatic fun cyl_assetImageName(context: Context, name: String, isDark: Boolean?): Drawable? {
        val suffix = cyl_darkImageNameSuffix
        val dark = isDark ?: CYLUserInterface.isDark(context)
        return (if (dark && suffix != null) drawableNamed(context, name + suffix, asObject = true) else null) ?: drawableNamed(context, name, asObject = true)
    }

    /**
     * [EN] `+cyl_loadImageWithURL:options:completion:` (`+cyl_loadImageWithURL:completion:` with [CYLImageLoadOptions.Default]): loads off the
     *      main thread through `CYLImageCache`, then calls `completion` on the main thread (null for a null URL or a failed load).
     * [CN] 通过 `CYLImageCache` 在子线程加载，然后在主线程调用 `completion`（URL 为空或加载失败时为 null）。
     */
    @JvmStatic @JvmOverloads fun cyl_loadImageWithURL(context: Context, url: String?, options: Int = CYLImageLoadOptions.Default, completion: (Bitmap?) -> Unit) {
        val main = Handler(Looper.getMainLooper())
        if (url == null) { main.post { completion(null) }; return }
        val cache = CYLImageCache.sharedImageCache(context)
        thread(name = "CYLImageLoad") { val bitmap = cache.loadBitmap(url, options); main.post { completion(bitmap) } }
    }

    // [EN] A name or an absolute path, with its `_dark` variant in dark mode, not listed as a named image. [CN] 名称或绝对路径（深色模式下取带后缀的图片），不记为具名图片。
    private fun automaticImageFollowingDarkMode(context: Context, name: String): Drawable? {
        val suffix = cyl_darkImageNameSuffix?.takeIf { CYLUserInterface.isDark(context) }
        val file = java.io.File(name)
        if (!file.isAbsolute) return suffix?.let { drawableNamed(context, name + it, asObject = true) } ?: drawableNamed(context, name, asObject = true)
        val dark = suffix?.takeUnless { file.nameWithoutExtension.endsWith(it) }?.let {
            val extension = if (file.extension.isEmpty()) "" else "." + file.extension
            Drawable.createFromPath(java.io.File(file.parentFile, file.nameWithoutExtension + it + extension).path)
        }
        return dark ?: Drawable.createFromPath(name)
    }

    // [EN] `asObject`: not listed in `CYLIconSource`, so it is tinted as a drawable object; a "system:" name is listed either way. [CN] `asObject`：不记入 `CYLIconSource`，按 drawable 对象着色；"system:" 名称仍会记录。
    private fun drawableNamed(context: Context, name: String, asObject: Boolean = false): Drawable? {
        val id = context.resources.getIdentifier(name, "drawable", context.packageName).takeIf { it != 0 }
            ?: context.resources.getIdentifier(name, "mipmap", context.packageName).takeIf { it != 0 } ?: return null
        return androidx.core.content.res.ResourcesCompat.getDrawable(context.resources, id, context.theme).also { if (!asObject || name.startsWith("system:")) CYLIconSource.mark(it, name) }
    }
}

// MARK: - Controls 控件

/** [EN] `-[UIControl cyl_isPlusControl]` / `-[UIView cyl_isPlusButton]`: whether the view is a plus button. [CN] 是否为 PlusButton。 */
val View.cyl_isPlusButton: Boolean get() = this is CYLPlusButton
val View.cyl_isPlusControl: Boolean get() = this is CYLPlusButton
/** [EN] `-[UIView cyl_isTabButton]`: whether the view is a tab button. [CN] 是否为 Tab 按钮。 */
val View.cyl_isTabButton: Boolean get() = this is CYLTabBarItemButton

private val View.cyl_tabBar: CYLTabBar? get() = parent as? CYLTabBar

/** [EN] `-[UIControl cyl_isChildViewControllerPlusButton]`: the plus button that has its own page. [CN] 带有自己页面的 PlusButton。 */
val View.cyl_isChildViewControllerPlusButton: Boolean get() = this is CYLPlusButton && cyl_tabBar?.hasPlusChildViewController() == true

/**
 * [EN] `-[NSObject cyl_isPlusViewControllerAdded:]`: whether the plus child page of this controller's tab bar context is among `viewControllers`
 *      (false without a plus button page). iOS asks it of any object; Android asks the controller, which owns the context.
 * [CN] 此控制器 TabBar 上下文的 PlusButton 子页面是否在 `viewControllers` 中（没有 PlusButton 页面时为 false）。iOS 可向任意对象询问；Android 向持有该上下文的控制器询问。
 */
fun CYLTabBarController.cyl_isPlusViewControllerAdded(viewControllers: List<androidx.fragment.app.Fragment>?): Boolean {
    val plusPage = CYLPlusButton.plusChildViewControllerForTabBarContext(tabBar.context_) ?: return false
    return viewControllers.orEmpty().any { it === plusPage }
}

/** [EN] `-[UIControl cyl_isSelected]`: whether the bar shows the selection on this control. [CN] TabBar 是否在该控件上显示选中状态。 */
val View.cyl_isSelected: Boolean get() = cyl_tabBar?.cyl_selectedControl === this

/** [EN] `cyl_tabBarItemIdentifier`: of the tab or the plus button, null for other views. [CN] Tab 或 PlusButton 的标识，其他视图为 null。 */
val View.cyl_tabBarItemIdentifier: String? get() = when (this) {
    is CYLTabBarItemButton -> item.cyl_tabBarItemIdentifier
    is CYLPlusButton -> (this as CYLPlusButton).cyl_tabBarItemIdentifier
    else -> null
}

/** [EN] `cyl_tabBarItemDisplayName`: the title, else the identifier. [CN] 标题，没有则为标识。 */
val View.cyl_tabBarItemDisplayName: String? get() = when (this) {
    is CYLTabBarItemButton -> item.cyl_tabBarItemDisplayName
    is CYLPlusButton -> (this as CYLPlusButton).let { plus -> plus.cyl_title?.takeIf { it.isNotEmpty() } ?: plus.cyl_tabBarItemIdentifier }
    else -> null
}

/** [EN] `cyl_tabBarChildViewControllerIndex`: the index of the page the control opens; -1 (`NSNotFound`) for a plus button without a page, "More" and other views. [CN] 控件对应页面的下标；没有页面的 PlusButton、「更多」及其他视图为 -1（`NSNotFound`）。 */
val View.cyl_tabBarChildViewControllerIndex: Int get() = when (this) {
    is CYLTabBarItemButton -> index
    is CYLPlusButton -> if (cyl_isChildViewControllerPlusButton) cyl_tabBar?.plusButtonIndex() ?: -1 else -1
    else -> -1
}

/** [EN] `cyl_tabBarItemVisibleIndex`: the position among the laid-out slots, the plus button included; -1 for other views. [CN] 在布局槽位中的位置（含 PlusButton）；其他视图为 -1。 */
val View.cyl_tabBarItemVisibleIndex: Int get() {
    val bar = cyl_tabBar ?: return -1
    val plusIndex = bar.plusButtonIndex()
    if (this is CYLPlusButton) return plusIndex
    val position = bar.cyl_visibleControls().indexOf(this).takeIf { it >= 0 } ?: return -1
    return if (plusIndex in 0..position) position + 1 else position
}

/** [EN] `-[UIControl cyl_hideControl]`: hides the control and disables it. [CN] 隐藏控件并禁用交互。 */
fun View.cyl_hideControl() { visibility = View.INVISIBLE; isEnabled = false }

/**
 * [EN] `cyl_shouldNotSelect` and `cyl_userInteractionDisabled` (both deprecated on iOS): the lock of a plus button that keeps its tap
 *      away from the delegate, which is `!reportsTapsToDelegate` on Android. Other views have no lock.
 * [CN] `cyl_shouldNotSelect` 与 `cyl_userInteractionDisabled`（iOS 上均已废弃）：阻止 PlusButton 点击回调代理的开关，在 Android 上为 `!reportsTapsToDelegate`；其他视图没有锁定。
 */
var View.cyl_shouldNotSelect: Boolean
    get() = (this as? CYLPlusButton)?.reportsTapsToDelegate == false
    set(value) { (this as? CYLPlusButton)?.reportsTapsToDelegate = !value }
var View.cyl_userInteractionDisabled: Boolean
    get() = cyl_shouldNotSelect
    set(value) { cyl_shouldNotSelect = value }

// MARK: - View hierarchy 视图层级

/** [EN] `-[UIView cyl_allSubviews]`: the view and all its descendants, depth first. [CN] 本视图及其所有后代视图（深度优先）。 */
fun View.cyl_allSubviews(): List<View> = listOf(this) + ((this as? android.view.ViewGroup)?.let { group -> (0 until group.childCount).flatMap { group.getChildAt(it).cyl_allSubviews() } } ?: emptyList())

/** [EN] `-[UIView cyl_isTabLabel]` and `cyl_isButtonLabel`: a text view inside a tab button or the plus button. [CN] Tab 按钮或 PlusButton 内的文字视图。 */
val View.cyl_isTabLabel: Boolean get() = this is android.widget.TextView && (parent is CYLTabBarItemButton || parent is CYLPlusButton)
val View.cyl_isButtonLabel: Boolean get() = cyl_isTabLabel

/** [EN] `-[UIView cyl_isTabImageView]`: the icon of a tab button or the plus button. [CN] Tab 按钮或 PlusButton 的图标视图。 */
val View.cyl_isTabImageView: Boolean get() = this is android.widget.ImageView && (parent is CYLTabBarItemButton || parent is CYLPlusButton)

/** [EN] `-[UIView cyl_tabLabel]`: the first tab label inside this view, null when none. [CN] 本视图内第一个 Tab 标题，没有则为 null。 */
fun View.cyl_tabLabel(): android.widget.TextView? = cyl_allSubviews().firstOrNull { it.cyl_isTabLabel } as? android.widget.TextView

/** [EN] `-[UIView cyl_imageView]`: the first image view among the direct children. [CN] 直接子视图中的第一个图片视图。 */
fun View.cyl_imageView(): android.widget.ImageView? = (this as? android.view.ViewGroup)?.let { group -> (0 until group.childCount).map { group.getChildAt(it) }.firstOrNull { it is android.widget.ImageView } as? android.widget.ImageView }

/** [EN] `-[UIView cyl_imageViewInTabBarButton]` and `cyl_tabImageView`: the icon of the tab button this view is or contains. [CN] 本视图所是或所含的 Tab 按钮的图标。 */
fun View.cyl_tabImageView(): android.widget.ImageView? = cyl_allSubviews().firstOrNull { it.cyl_isTabImageView } as? android.widget.ImageView
fun View.cyl_imageViewInTabBarButton(): android.widget.ImageView? = cyl_tabImageView()

// MARK: - Finding the badge and background views 查找角标与背景视图

/**
 * [EN] `-[UIView cyl_isTabBadgeView]`: the badge view of a tab. iOS finds UIKit's own badge; Android has no system badge, the badge of a
 *      tab is the library's [CYLBadgeView].
 * [CN] 是否为 Tab 的角标视图。iOS 找的是 UIKit 自带的角标；Android 没有系统角标，Tab 的角标就是本库的 [CYLBadgeView]。
 */
val View.cyl_isTabBadgeView: Boolean get() = this is CYLBadgeView

/** [EN] `-[UIView cyl_tabBadgeView]`: the first badge view in this view's tree, null when none. [CN] 本视图树中第一个角标视图，没有则为 null。 */
fun View.cyl_tabBadgeView(): View? = cyl_allSubviews().firstOrNull { it.cyl_isTabBadgeView }

/**
 * [EN] `-[UIView cyl_isTabBackgroundView]`: the view behind the tabs of a [CYLTabBar] (`cyl_backgroundView`). A bar that never made it has none:
 *      asking does not add it.
 * [CN] 是否为 [CYLTabBar] 中 Tab 后面的背景视图（`cyl_backgroundView`）。从未创建它的 TabBar 没有背景视图：查询不会添加它。
 */
val View.cyl_isTabBackgroundView: Boolean get() = (parent as? CYLTabBar)?.cyl_createdBackgroundView === this

/** [EN] `-[UIView cyl_tabBackgroundView]`: the background view among the direct children, null when none. [CN] 直接子视图中的背景视图，没有则为 null。 */
fun View.cyl_tabBackgroundView(): View? = (this as? android.view.ViewGroup)?.let { group -> (0 until group.childCount).map { group.getChildAt(it) }.firstOrNull { it.cyl_isTabBackgroundView } }

/** [EN] `-[UIView cyl_tabShadowImageView]`: the line at the top of a [CYLTabBar] (`cyl_shadowImageView`). [CN] [CYLTabBar] 顶部的线条（`cyl_shadowImageView`）。 */
fun View.cyl_tabShadowImageView(): View? = (this as? CYLTabBar)?.cyl_shadowImageView

/** [EN] `-[UIView cyl_tabEffectView]`: the effect view behind the tabs of a [CYLTabBar] (`cyl_backgroundEffect`), null when none. [CN] [CYLTabBar] 中 Tab 后面的效果视图（`cyl_backgroundEffect`），没有则为 null。 */
fun View.cyl_tabEffectView(): View? = (this as? CYLTabBar)?.cyl_effectView

/** [EN] `-[UIView cyl_tabBadgeBackgroundView]` (deprecated): `cyl_tabBackgroundView`. [CN] 已废弃：即 `cyl_tabBackgroundView`。 */
@Suppress("kotlin:S1133")
@Deprecated("Use cyl_tabBackgroundView", ReplaceWith("cyl_tabBackgroundView()"))
fun View.cyl_tabBadgeBackgroundView(): View? = cyl_tabBackgroundView()

/** [EN] `-[UIView cyl_tabBadgeBackgroundSeparator]` (deprecated): `cyl_tabShadowImageView`. [CN] 已废弃：即 `cyl_tabShadowImageView`。 */
@Suppress("kotlin:S1133")
@Deprecated("Use cyl_tabShadowImageView", ReplaceWith("cyl_tabShadowImageView()"))
fun View.cyl_tabBadgeBackgroundSeparator(): View? = cyl_tabShadowImageView()

/**
 * [EN] `+[UIView cyl_tabBadgePointViewWithClolor:radius:]` (deprecated; the name keeps the iOS typo): a hidden round view of `color`, `radius` dp
 *      in radius (a fixed size, not constraints).
 * [CN] 已废弃（名称沿用 iOS 的拼写错误）：颜色为 `color`、半径为 `radius`（dp）的圆形视图，初始隐藏（固定尺寸，不使用约束）。
 */
@Suppress("kotlin:S1133")
@Deprecated("Use the badge of CYLBadgeProtocol", ReplaceWith("cylShowBadge()"))
fun cyl_tabBadgePointViewWithClolor(context: Context, @ColorInt color: Int, radius: Float): View {
    val size = (radius * 2 * context.resources.displayMetrics.density).toInt()
    return View(context).apply {
        layoutParams = android.view.ViewGroup.LayoutParams(size, size)
        background = android.graphics.drawable.GradientDrawable().apply { shape = android.graphics.drawable.GradientDrawable.OVAL; setColor(color) }
        visibility = View.INVISIBLE
    }
}

/**
 * [EN] `-[UIView cyl_takeSnapshotWithoutViews:]`: a bitmap of this view with `hideViews` hidden; each one is restored afterwards (a view hidden
 *      already stays hidden). Null for an empty view. [CN] 隐藏 `hideViews` 后的本视图位图；之后逐个恢复（原本就隐藏的保持隐藏）。视图为空时返回 null。
 */
fun View.cyl_takeSnapshotWithoutViews(hideViews: List<View>): Bitmap? {
    if (width <= 0 || height <= 0) return null
    val toRestore = hideViews.filter { it.visibility == View.VISIBLE }
    toRestore.forEach { it.visibility = View.INVISIBLE }
    try {
        return Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also { draw(Canvas(it)) }
    } finally { toRestore.forEach { it.visibility = View.VISIBLE } }
}

/** [EN] `-[UIView cyl_takeSnapshot]`: a bitmap of this view (iOS also hides the Liquid Glass platter, which Android does not have). [CN] 本视图的位图（iOS 还会隐藏液态玻璃托盘，Android 没有该视图）。 */
fun View.cyl_takeSnapshot(): Bitmap? = cyl_takeSnapshotWithoutViews(emptyList())

/** [EN] `+[NSObject cyl_topmostViewController]`: the deepest shown page of the activity (added, not hidden) (nested pages included), null without one. [CN] Activity 中最深层的可见页面（含嵌套页面），没有则为 null。 */
fun androidx.fragment.app.FragmentActivity.cyl_topmostViewController(): androidx.fragment.app.Fragment? {
    var top = supportFragmentManager.fragments.lastOrNull { it.isAdded && !it.isHidden } ?: return null
    while (true) top = top.childFragmentManager.fragments.lastOrNull { it.isAdded && !it.isHidden } ?: return top
}
