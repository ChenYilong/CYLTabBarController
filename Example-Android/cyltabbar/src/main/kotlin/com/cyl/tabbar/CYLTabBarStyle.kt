package com.cyl.tabbar

import com.cyl.animateditem.CYLGlassBackdrop
import com.cyl.animateditem.CYLGlassEffects
import com.cyl.animateditem.CYLGlassEdge
import android.content.res.Configuration
import com.cyl.animateditem.cyl_styleConfiguration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.drawable.ColorDrawable
import android.view.Choreographer
import android.view.MotionEvent
import android.view.View
import androidx.annotation.ColorInt
import kotlin.math.abs
import kotlin.math.roundToInt
import kotlin.math.sign

/**
 * [EN] The iOS FlatDesign names on Android. On iOS, `CYLFlatDesignTabBar` is the view that replaces the system
 *      `UITabBar`; on Android `CYLTabBar` already is that view, so the FlatDesign style (`CYLTabBarStyleType.FlatDesign`)
 *      is `CYLTabBar` drawn by `CYLFlatDesignTabBarStyle`, and its classes are the same classes under the iOS names.
 * [CN] iOS 扁平样式在 Android 上的名称。iOS 的 `CYLFlatDesignTabBar` 是替换系统 `UITabBar` 的视图；Android 的 `CYLTabBar` 本身就是这个视图，
 *      因此扁平样式（`CYLTabBarStyleType.FlatDesign`）就是由 `CYLFlatDesignTabBarStyle` 绘制的 `CYLTabBar`，其各个类即同一组类的 iOS 名称。
 */
typealias CYLFlatDesignTabBar = CYLTabBar
typealias CYLFlatDesignTabBarButton = CYLTabBarItemButton
typealias CYLFlatDesignTabBarItem = CYLTabBarItem

/**
 * [EN] How one tab bar style lays out and draws `CYLTabBar`: the bar's height, the frame of the items, what is drawn
 *      behind and above them, and touches of its own. The tab bar asks its `styleRenderer`, picked from the controller's
 *      `tabBarStyleType`, so each style lives in one place.
 * [CN] 一种 TabBar 样式如何布局与绘制 `CYLTabBar`：TabBar 的高度、Item 的区域、在 Item 后面与上面绘制的内容，以及自己的触摸。TabBar 询问根据
 *      控制器 `tabBarStyleType` 选出的 `styleRenderer`，因此每种样式都集中在一处。
 */
internal interface CYLTabBarStyleRenderer {
    /**
     * [EN] The pages extend under the bar, which floats over them. [CN] 页面延伸到 TabBar 下方，TabBar 浮在页面之上。
     */
    val drawsPagesUnderTabBar: Boolean get() = false
    /**
     * [EN] The default selected and unselected tint, when the app sets none. [CN] App 未设置时的默认选中与未选中颜色。
     */
    fun defaultTintColors(tabBar: CYLTabBar): Pair<Int, Int> = 0xFF007AFF.toInt() to 0xFF8E8E93.toInt()
    /**
     * [EN] The bar's height for items of `itemsHeight` above a bottom safe area of `safeBottom`. [CN] Item 高度为 `itemsHeight`、底部安全区为 `safeBottom` 时 TabBar 的高度。
     */
    fun barHeight(tabBar: CYLTabBar, itemsHeight: Int, safeBottom: Int): Int = itemsHeight + safeBottom
    /**
     * [EN] The frame of the items inside the bar. [CN] Item 在 TabBar 中的区域。
     */
    fun itemsFrame(tabBar: CYLTabBar, width: Int, height: Int, itemsHeight: Int, safeBottom: Int, out: Rect) {
        out.set(0, 0, width, itemsHeight)
    }
    /**
     * [EN] The space between two slots, in px (FlatDesign's `stackedItemSpacing`). [CN] 相邻 slot 之间的间距（像素，扁平样式的 `stackedItemSpacing`）。
     */
    fun itemSpacing(tabBar: CYLTabBar): Int = 0
    fun onAttach(tabBar: CYLTabBar) { /* [EN] Optional: a style may take over the bar's background. [CN] 可选：样式可以接管 TabBar 的背景。 */ }
    fun onDetach(tabBar: CYLTabBar) { /* [EN] Optional: a style may stop its animations. [CN] 可选：样式可以停止其动画。 */ }
    /**
     * [EN] Drawn behind the items. [CN] 绘制在 Item 后面。
     */
    fun drawBehindItems(tabBar: CYLTabBar, canvas: Canvas) { /* [EN] Optional: nothing by default. [CN] 可选：默认不绘制。 */ }
    /**
     * [EN] Drawn above the items. [CN] 绘制在 Item 上面。
     */
    fun drawAboveItems(tabBar: CYLTabBar, canvas: Canvas) { /* [EN] Optional: nothing by default. [CN] 可选：默认不绘制。 */ }
    /**
     * [EN] The selected tab changed. [CN] 选中的 Tab 已改变。
     */
    fun onSelectionChanged(tabBar: CYLTabBar, animated: Boolean) { /* [EN] Optional: only styles that follow the selection (the glass bubble). [CN] 可选：只有跟随选中的样式需要（玻璃气泡）。 */ }
    /**
     * [EN] The part of the bar in which a scrolling row shows, starting from the whole bar, and the radius of its ends. [CN] 滚动整行的可见区域（初始为整个 TabBar）及两端圆角半径。
     */
    fun visibleRow(tabBar: CYLTabBar, out: RectF) { /* [EN] Optional: the whole width. [CN] 可选：整个宽度。 */ }
    fun rowRadius(tabBar: CYLTabBar): Float = 0f
    fun onInterceptTouchEvent(tabBar: CYLTabBar, event: MotionEvent): Boolean = false
    fun onTouchEvent(tabBar: CYLTabBar, event: MotionEvent): Boolean = false
    /**
     * [EN] The bar's background color changed (`cyl_tabBarBackgroundColor`). [CN] TabBar 背景色已改变（`cyl_tabBarBackgroundColor`）。
     */
    fun applyBackgroundColor(tabBar: CYLTabBar, @ColorInt color: Int?) { /* [EN] Optional: each style uses the color its own way. [CN] 可选：每种样式按自己的方式使用该颜色。 */ }

    companion object {
        fun forStyle(style: CYLEnums.CYLTabBarStyleType): CYLTabBarStyleRenderer = when (style) {
            CYLEnums.CYLTabBarStyleType.FlatDesign -> CYLFlatDesignTabBarStyle()
            CYLEnums.CYLTabBarStyleType.LiquidGlass -> CYLLiquidGlassTabBarStyle()
            else -> CYLClassicTabBarStyle
        }
    }
}

/**
 * [EN] `stackedItemPositioning == .centered` of the bar's appearance: the frame of items `stackedItemWidth` wide (or an equal
 *      share), `stackedItemSpacing` apart, centered, and that spacing in px; null when the items fill the width (not
 *      centered, or they do not fit). Shared by the classic and FlatDesign styles, as `UITabBar` and `CYLFlatDesignTabBar`
 *      both follow it on iOS.
 * [CN] TabBar 外观的 `stackedItemPositioning == .centered`：宽 `stackedItemWidth`（或平分）、间距 `stackedItemSpacing`、整体居中的 Item 区域，
 *      以及该间距（像素）；铺满宽度时（未居中或放不下）为 null。经典与扁平样式共用，与 iOS 上 `UITabBar` 和 `CYLFlatDesignTabBar` 一致。
 */
internal fun CYLTabBar.centeredItemsFrame(width: Int, itemsHeight: Int, out: Rect): Int? {
    // [EN] A scrolling row takes the whole bar (W3). [CN] 滚动模式下整行使用整个 TabBar（W3）。
    if (cyl_scrollMode != CYLTabBarScrollMode.Fixed) return null
    val appearance = cyl_effectiveAppearance() ?: return null
    val count = cyl_slotCount()
    if (!appearance.stackedItemPositioningCentered || count == 0) return null
    val density = resources.displayMetrics.density
    val space = (appearance.stackedItemSpacing * density).coerceAtLeast(0f)
    val each = if (appearance.stackedItemWidth > 0f) appearance.stackedItemWidth * density else (width - (count - 1) * space) / count
    val total = (count * each + (count - 1) * space).roundToInt()
    if (each <= 0f || total > width) return null
    val left = (width - total) / 2
    out.set(left, 0, left + total, itemsHeight)
    return space.roundToInt()
}

/**
 * [EN] The bar's background image: the appearance's, else the bar's own; false when there is none. [CN] TabBar 的背景图片：外观中的，否则为 TabBar 自己的；没有时返回 false。
 */
internal fun CYLTabBar.drawBackgroundImage(canvas: Canvas): Boolean {
    val image = cyl_effectiveAppearance()?.backgroundImage ?: backgroundImage ?: return false
    image.setBounds(0, 0, width, height)
    image.draw(canvas)
    return true
}

/**
 * [EN] The bar's top-line image: the appearance's, else the bar's own; false when there is none. [CN] TabBar 顶部线条图片：外观中的，否则为 TabBar 自己的；没有时返回 false。
 */
internal fun CYLTabBar.drawShadowImage(canvas: Canvas): Boolean {
    val image = cyl_effectiveAppearance()?.shadowImage ?: shadowImage ?: return false
    image.setBounds(0, 0, width, image.intrinsicHeight.takeIf { it > 0 } ?: 1)
    image.draw(canvas)
    return true
}

/**
 * [EN] Whether the app runs in Dark Mode. [CN] App 是否处于深色模式。
 */
internal fun View.isInDarkMode(): Boolean =
    (cyl_styleConfiguration().uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES

/**
 * [EN] The classic tab bar (`Default` / `System`): an opaque bar below the pages with a hairline on top, as `UITabBar`
 *      before Liquid Glass.
 * [CN] 经典 TabBar（`Default` / `System`）：页面下方的不透明 TabBar，顶部有一条细线，与液态玻璃之前的 `UITabBar` 相同。
 */
internal object CYLClassicTabBarStyle : CYLTabBarStyleRenderer {
    override fun onAttach(tabBar: CYLTabBar) {
        applyBackgroundColor(tabBar, tabBar.tabBarController?.cyl_tabBarBackgroundColor)
        tabBar.cyl_setShadowVisible(true)
    }

    /**
     * [EN] An unset background follows dark mode (owner decision D3, 2026-11-27): `#F9F9F9` light, `#1C1C1E` dark (the FlatDesign dark fill); re-resolved on a live
     *      light / dark switch (`CYLTabBar.onConfigurationChanged`). A set `cyl_tabBarBackgroundColor` is used as it is.
     * [CN] 未设置的背景跟随深色模式（负责人决定 D3，2026-11-27）：浅色 `#F9F9F9`，深色 `#1C1C1E`（扁平样式的深色填充）；运行中切换浅色 / 深色时重新解析
     *      （`CYLTabBar.onConfigurationChanged`）。设置了 `cyl_tabBarBackgroundColor` 时按原样使用。
     */
    override fun applyBackgroundColor(tabBar: CYLTabBar, color: Int?) {
        tabBar.background = ColorDrawable(color ?: if (tabBar.isInDarkMode()) DARK_DEFAULT_BACKGROUND else LIGHT_DEFAULT_BACKGROUND)
    }

    /** [EN] The unset backgrounds. [CN] 未设置时的背景。 */
    const val LIGHT_DEFAULT_BACKGROUND: Int = 0xFFF9F9F9.toInt()
    const val DARK_DEFAULT_BACKGROUND: Int = 0xFF1C1C1E.toInt()

    override fun itemSpacing(tabBar: CYLTabBar): Int = tabBar.cyl_itemSpacing

    override fun itemsFrame(tabBar: CYLTabBar, width: Int, height: Int, itemsHeight: Int, safeBottom: Int, out: Rect) {
        tabBar.cyl_itemSpacing = tabBar.centeredItemsFrame(width, itemsHeight, out) ?: run { out.set(0, 0, width, itemsHeight); 0 }
    }

    /**
     * [EN] `backgroundImage` / `shadowImage` of the appearance (or the bar), over the background color and the hairline. [CN] 外观（或 TabBar）的 `backgroundImage` / `shadowImage`，绘制在背景色与细线之上。
     */
    override fun drawBehindItems(tabBar: CYLTabBar, canvas: Canvas) {
        tabBar.drawBackgroundImage(canvas)
        tabBar.drawShadowImage(canvas)
    }
}

/**
 * [EN] FlatDesign, translated from iOS `CYLFlatDesignTabBar`: a blur of the pages behind the bar (`UIBlurEffectStyleProminent`)
 *      under `barTintColor`, or `backgroundImage` instead of the blur; `shadowImage` (or the appearance's shadow color) as
 *      the top line; `standardAppearance` of the selected item, else of the bar; buttons equally wide, or centered with
 *      `CYLTabBarAppearance.stackedItemWidth` / `stackedItemSpacing`; the title 2 dp above the bottom and the icon centered
 *      above it (`layoutCentered` centers a lone icon or title); tint blue when selected, gray otherwise.
 * [CN] 扁平样式，由 iOS 的 `CYLFlatDesignTabBar` 翻译而来：TabBar 后面页面的模糊（`UIBlurEffectStyleProminent`）上叠加 `barTintColor`，
 *      或以 `backgroundImage` 代替模糊；顶部线条为 `shadowImage`（或 appearance 的阴影色）；外观取选中 item 的 `standardAppearance`，
 *      否则取 TabBar 的；按钮等宽，或按 `CYLTabBarAppearance.stackedItemWidth` / `stackedItemSpacing` 居中；标题位于底部上方 2 dp，图标
 *      在其上方居中（`layoutCentered` 使只有图标或只有标题时居中）；选中为蓝色，否则为灰色。
 */
internal class CYLFlatDesignTabBarStyle : CYLTabBarStyleRenderer {
    private val backdrop = CYLGlassBackdrop()
    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val rect = RectF()

    override val drawsPagesUnderTabBar: Boolean get() = true

    override fun onAttach(tabBar: CYLTabBar) {
        tabBar.background = null
        tabBar.setWillNotDraw(false)
        tabBar.cyl_setShadowVisible(false)
    }

    override fun applyBackgroundColor(tabBar: CYLTabBar, color: Int?) {
        tabBar.barTintColor = color ?: Color.TRANSPARENT
    }

    override fun itemSpacing(tabBar: CYLTabBar): Int = tabBar.cyl_itemSpacing

    override fun itemsFrame(tabBar: CYLTabBar, width: Int, height: Int, itemsHeight: Int, safeBottom: Int, out: Rect) {
        tabBar.cyl_itemSpacing = tabBar.centeredItemsFrame(width, itemsHeight, out) ?: run { out.set(0, 0, width, itemsHeight); 0 }
    }

    override fun drawBehindItems(tabBar: CYLTabBar, canvas: Canvas) {
        val appearance = tabBar.cyl_effectiveAppearance()
        rect.set(0f, 0f, tabBar.width.toFloat(), tabBar.height.toFloat())
        if (appearance?.backgroundColor != null || !tabBar.drawBackgroundImage(canvas)) {
            // [EN] `UIBlurEffectStyleProminent`: a strong blur under a near-opaque system background. [CN] `UIBlurEffectStyleProminent`：强模糊，上面是接近不透明的系统背景色。
            val pages = tabBar.tabBarController?.pagesContainer
            val dark = tabBar.isInDarkMode()
            backdrop.viewsBehindOf = tabBar.tabBarController?.cyl_backdropHost
            val blurred = pages != null && backdrop.draw(canvas, pages, tabBar.x - pages.x, tabBar.y - pages.y, rect, 0f,
                CYLGlassEffects(saturation = 1.8f, blurRadius = 30f * tabBar.resources.displayMetrics.density))
            fillPaint.color = when {
                blurred -> if (dark) 0xB31C1C1E.toInt() else 0xBFF9F9F9.toInt()
                else -> if (dark) 0xF21C1C1E.toInt() else 0xF2F9F9F9.toInt()
            }
            canvas.drawRect(rect, fillPaint)
            fillPaint.color = appearance?.backgroundColor ?: tabBar.barTintColor
            if (Color.alpha(fillPaint.color) > 0) canvas.drawRect(rect, fillPaint)
        }
        val density = tabBar.resources.displayMetrics.density
        if (!tabBar.drawShadowImage(canvas)) {
            val shadowColor = appearance?.shadowColor ?: return
            fillPaint.color = shadowColor
            canvas.drawRect(0f, 0f, tabBar.width.toFloat(), maxOf(1f, 0.5f * density), fillPaint)
        }
    }
}

/**
 * [EN] Liquid Glass. iOS draws it in the system (`UITabBar` on iOS 26), so there is no iOS code to translate: this is
 *      Kyant's `LiquidBottomTabs` (AndroidLiquidGlass) on views. A capsule 64 dp tall floats over the pages, 16 dp from
 *      the sides, above the navigation bar; its glass is the pages under it with vibrancy, an 8 dp blur and a 24 dp lens,
 *      tinted `#FAFAFA` / `#121212` at 40 %. A selection bubble one tab wide sits behind the selected tab (10 % black or
 *      white); pressing it grows it (×78/56) into a lens with chromatic dispersion, a rim highlight and a shadow, it can be
 *      dragged to another tab, and it follows taps with a spring. Selected tabs use the accent `#0088FF` / `#0091FF`.
 *      Android 13+ draws the lens, Android 12 the blur only, older versions a translucent capsule.
 * [CN] 液态玻璃。iOS 由系统绘制（iOS 26 的 `UITabBar`），没有可翻译的 iOS 代码：这是 Kyant 的 `LiquidBottomTabs`（AndroidLiquidGlass）的
 *      View 版本。一个 64 dp 高的胶囊浮在页面之上，距两侧 16 dp，位于导航栏上方；其玻璃是下方页面加上鲜艳度、8 dp 模糊与 24 dp 透镜，
 *      着色为 40 % 的 `#FAFAFA` / `#121212`。一个与 Tab 等宽的选中气泡位于选中 Tab 后面（10 % 黑色或白色）；按下时放大（×78/56）为带色散的
 *      透镜，并有边缘高光与阴影，可拖到其他 Tab，点击时按弹簧动画跟随。选中 Tab 使用强调色 `#0088FF` / `#0091FF`。Android 13+ 绘制透镜，
 *      Android 12 只有模糊，更早的版本为半透明胶囊。
 */
internal class CYLLiquidGlassTabBarStyle : CYLTabBarStyleRenderer {
    private val panelBackdrop = CYLGlassBackdrop()
    private val bubbleBackdrop = CYLGlassBackdrop()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val shadowPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val panel = RectF()
    private val panelShape = RectF()
    private val bubble = RectF()
    private var tint: Int? = null
    private var host: CYLTabBar? = null

    /**
     * [EN] The bubble's position, in slots. [CN] 气泡的位置（以 slot 为单位）。
     */
    private val position = CYLSpring(0f, 1f, 1000f, 0.001f)
    private val pressProgress = CYLSpring(0f, 1f, 1000f, 0.001f)
    private val scaleX = CYLSpring(1f, 0.6f, 250f, 0.001f)
    private val scaleY = CYLSpring(1f, 0.7f, 250f, 0.001f)
    /**
     * [EN] The drag offset that nudges the panel (up to 4 dp), back to 0 with a spring. [CN] 拖动产生的面板偏移（最多 4 dp），用弹簧回到 0。
     */
    private val panelDrag = CYLSpring(0f, 0.5f, 300f, 0.5f)
    private var positioned = false
    private var frameTime = 0L
    private val frameCallback = Choreographer.FrameCallback { now -> onFrame(now) }

    private var downX = 0f
    private var lastX = 0f
    private var pressedOnBubble = false
    private var dragging = false

    override val drawsPagesUnderTabBar: Boolean get() = true

    override fun defaultTintColors(tabBar: CYLTabBar): Pair<Int, Int> =
        if (tabBar.isInDarkMode()) 0xFF0091FF.toInt() to 0xFFEBEBF5.toInt() else 0xFF0088FF.toInt() to 0xFF1C1C1E.toInt()

    override fun barHeight(tabBar: CYLTabBar, itemsHeight: Int, safeBottom: Int): Int {
        val density = tabBar.resources.displayMetrics.density
        return (PANEL_HEIGHT * density).toInt() + bottomGap(safeBottom, density)
    }

    private fun bottomGap(safeBottom: Int, density: Float): Int = maxOf(safeBottom, (BOTTOM_MARGIN * density).toInt())

    override fun itemsFrame(tabBar: CYLTabBar, width: Int, height: Int, itemsHeight: Int, safeBottom: Int, out: Rect) {
        val density = tabBar.resources.displayMetrics.density
        val side = (SIDE_MARGIN * density).toInt()
        val padding = (PANEL_PADDING * density).toInt()
        val bottom = height - bottomGap(safeBottom, density)
        val top = bottom - (PANEL_HEIGHT * density).toInt()
        panel.set(side.toFloat(), top.toFloat(), (width - side).toFloat(), bottom.toFloat())
        out.set(side + padding, top + padding, width - side - padding, bottom - padding)
    }

    override fun visibleRow(tabBar: CYLTabBar, out: RectF) { if (!panel.isEmpty) out.set(panel) }
    override fun rowRadius(tabBar: CYLTabBar): Float = panel.height() / 2f

    private val slotRect = FloatArray(2)

    override fun onAttach(tabBar: CYLTabBar) {
        host = tabBar
        tabBar.background = null
        tabBar.setWillNotDraw(false)
        tabBar.cyl_setShadowVisible(false)
        tint = tabBar.tabBarController?.cyl_tabBarBackgroundColor
        positioned = false
    }

    override fun onDetach(tabBar: CYLTabBar) {
        Choreographer.getInstance().removeFrameCallback(frameCallback)
        host = null
    }

    override fun applyBackgroundColor(tabBar: CYLTabBar, color: Int?) {
        tint = color
        tabBar.invalidate()
    }

    override fun onSelectionChanged(tabBar: CYLTabBar, animated: Boolean) {
        val slot = tabBar.cyl_selectedSlot()
        if (slot < 0) return
        if (!positioned || !animated || !tabBar.isAttachedToWindow) {
            position.snap(slot.toFloat())
            positioned = true
            tabBar.invalidate()
            return
        }
        position.target = slot.toFloat()
        animate()
    }

    private fun animate() {
        frameTime = 0L
        Choreographer.getInstance().removeFrameCallback(frameCallback)
        Choreographer.getInstance().postFrameCallback(frameCallback)
    }

    private fun onFrame(now: Long) {
        val tabBar = host ?: return
        val seconds = if (frameTime == 0L) 1f / 60f else (now - frameTime) / 1_000_000_000f
        frameTime = now
        var moving = position.step(seconds)
        moving = pressProgress.step(seconds) || moving
        moving = scaleX.step(seconds) || moving
        moving = scaleY.step(seconds) || moving
        moving = panelDrag.step(seconds) || moving
        tabBar.invalidate()
        if (moving) Choreographer.getInstance().postFrameCallback(frameCallback)
    }

    private fun slotWidth(tabBar: CYLTabBar): Float {
        val frame = tabBar.cyl_itemsFrame
        val count = tabBar.cyl_slotCount()
        return if (count == 0) 0f else frame.width() / count.toFloat()
    }

    /**
     * [EN] `LiquidBottomTabs`' panel offset: 4 dp at most, eased. [CN] `LiquidBottomTabs` 的面板偏移：最多 4 dp，带缓动。
     */
    private fun panelOffset(tabBar: CYLTabBar): Float {
        val width = tabBar.width.toFloat().takeIf { it > 0f } ?: return 0f
        val fraction = (panelDrag.value / width).coerceIn(-1f, 1f)
        val eased = 1f - (1f - abs(fraction)) * (1f - abs(fraction))
        return 4f * tabBar.resources.displayMetrics.density * fraction.sign * eased
    }

    override fun drawBehindItems(tabBar: CYLTabBar, canvas: Canvas) {
        if (!positioned) onSelectionChanged(tabBar, animated = false)
        val density = tabBar.resources.displayMetrics.density
        val dark = tabBar.isInDarkMode()
        val offset = panelOffset(tabBar)
        val pages = tabBar.tabBarController?.pagesContainer
        val press = pressProgress.value

        // [EN] The panel: vibrancy, an 8 dp blur and a 24 dp lens, grown by 16 dp while the bubble is pressed. [CN] 面板：鲜艳度、8 dp 模糊与 24 dp 透镜，按下气泡时放大 16 dp。
        val grow = 1f + 16f * density / panel.width().coerceAtLeast(1f) * press
        val shape = panelShape.apply {
            set(panel)
            offset(offset, 0f)
            inset(-width() * (grow - 1f) / 2f, -height() * (grow - 1f) / 2f)
        }
        val radius = shape.height() / 2f
        // [EN] Backdrop's default `Shadow` (24 dp, 4 dp down, 10 % black), drawn outside the dock only, as Backdrop does: a filled
        //      shape under the glass would show through as a white board wherever the glass is clear or not drawn.
        // [CN] Backdrop 默认的 `Shadow`（24 dp、向下 4 dp、10 % 黑色），与 Backdrop 一样只绘制在胶囊外部：若在玻璃下方绘制填充形状，玻璃透明或未绘制的地方会露出白板。
        drawShadowOutside(canvas, shape, radius, density, dark)
        panelBackdrop.viewsBehindOf = tabBar.tabBarController?.cyl_backdropHost
        bubbleBackdrop.viewsBehindOf = panelBackdrop.viewsBehindOf
        val glass = pages != null && panelBackdrop.draw(canvas, pages, tabBar.x - pages.x + shape.left, tabBar.y - pages.y + shape.top, shape, radius,
            CYLGlassEffects(blurRadius = 8f * density, refractionHeight = 24f * density, refractionAmount = 24f * density))
        // [EN] The surface tint: `cyl_liquidGlassSurfaceColor` (or the app's `cyl_tabBarBackgroundColor`, often opaque white)
        //      at `cyl_liquidGlassSurfaceOpacity` (default 0.4, `LiquidBottomTabs`' container), so the blurred page shows through.
        // [CN] 表面着色：`cyl_liquidGlassSurfaceColor`（或 App 的 `cyl_tabBarBackgroundColor`，常为不透明白色），不透明度为
        //      `cyl_liquidGlassSurfaceOpacity`（默认 0.4，即 `LiquidBottomTabs` 的容器），模糊后的页面因此可见。
        val base = tabBar.cyl_liquidGlassSurfaceColor ?: tint ?: if (dark) 0xFF121212.toInt() else 0xFFFAFAFA.toInt()
        val opacity = (tabBar.cyl_liquidGlassSurfaceOpacity * 255).roundToInt()
        paint.color = if (glass) androidx.core.graphics.ColorUtils.setAlphaComponent(base, opacity)
                      else androidx.core.graphics.ColorUtils.setAlphaComponent(base, maxOf(opacity, 0xE6))
        val surface = paint.color
        canvas.drawRoundRect(shape, radius, radius, paint)

        // [EN] The bubble behind the selected tab. [CN] 选中 Tab 后面的气泡。
        // [EN] M4: with slots of their own widths the bubble takes the place and width of its slot. [CN] M4：slot 宽度各异时气泡取所在 slot 的位置与宽度。
        val real = tabBar.cyl_slotFrame(position.value, slotRect)
        val width = if (real) slotRect[1] else slotWidth(tabBar)
        if (width <= 0f || tabBar.cyl_selectedSlot() < 0) return
        val frame = tabBar.cyl_itemsFrame
        val bubbleHeight = BUBBLE_HEIGHT * density
        // [EN] Counted from the right in a right-to-left layout, where the first tab is on the right. [CN] 从右到左布局中从右侧计算，第一个 Tab 在最右侧。
        val slotCenter = (position.value + 0.5f) * width
        val centerX = (if (real) slotRect[0] else if (tabBar.cyl_isRightToLeftLayout) frame.right - slotCenter else frame.left + slotCenter) + offset
        val centerY = panel.centerY()
        val velocity = position.velocity / 10f
        val sx = scaleX.value / (1f - (velocity * 0.75f).coerceIn(-0.2f, 0.2f))
        val sy = scaleY.value * (1f - (velocity * 0.25f).coerceIn(-0.2f, 0.2f))
        bubble.set(centerX - width / 2f * sx, centerY - bubbleHeight / 2f * sy, centerX + width / 2f * sx, centerY + bubbleHeight / 2f * sy)
        val bubbleRadius = bubble.height() / 2f
        // [EN] M3: a bubble that scrolls with its tab is cut by the capsule. [CN] M3：随 Tab 滚动的气泡由胶囊裁切。
        val scrolls = tabBar.cyl_rowScrolls
        if (scrolls) {
            canvas.save()
            shadowPath.rewind()
            shadowPath.addRoundRect(shape, radius, radius, android.graphics.Path.Direction.CW)
            canvas.clipPath(shadowPath)
        }
        if (press > 0.01f && pages != null) {
            // [EN] The pressed bubble magnifies the dock, not the bare page: the dock's own surface (its blur and vibrancy, then its
            //      tint) through the bubble's lens and dispersion, so it never shows the page's color where the dock does not.
            // [CN] 按下的气泡放大的是胶囊，而不是页面本身：胶囊自己的表面（其模糊与鲜艳度，再加上其着色）经过气泡的透镜与色散，因此不会显示胶囊上看不到的页面颜色。
            bubbleBackdrop.draw(canvas, pages, tabBar.x - pages.x + bubble.left, tabBar.y - pages.y + bubble.top, bubble, bubbleRadius,
                CYLGlassEffects(blurRadius = 8f * density, refractionHeight = 10f * density * press, refractionAmount = 14f * density * press, chromaticAberration = true))
            paint.color = surface
            canvas.drawRoundRect(bubble, bubbleRadius, bubbleRadius, paint)
        }
        paint.color = if (dark) Color.WHITE else Color.BLACK
        paint.alpha = ((0.1f * (1f - press) + 0.03f * press) * 255).toInt()
        canvas.drawRoundRect(bubble, bubbleRadius, bubbleRadius, paint)
        if (scrolls) canvas.restore()
    }

    private val shadowPath = android.graphics.Path()

    /**
     * [EN] The dock's shadow with the dock itself cut out. [CN] 挖掉胶囊本身的胶囊阴影。
     */
    private fun drawShadowOutside(canvas: Canvas, shape: RectF, radius: Float, density: Float, dark: Boolean) {
        shadowPath.rewind()
        shadowPath.addRoundRect(shape, radius, radius, android.graphics.Path.Direction.CW)
        canvas.save()
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) canvas.clipOutPath(shadowPath)
        else @Suppress("DEPRECATION") canvas.clipPath(shadowPath, android.graphics.Region.Op.DIFFERENCE)
        shadowPaint.color = Color.BLACK
        shadowPaint.setShadowLayer(12f * density, 0f, 4f * density, if (dark) 0x40000000 else 0x1A000000)
        canvas.drawRoundRect(shape, radius, radius, shadowPaint)
        canvas.restore()
    }

    override fun drawAboveItems(tabBar: CYLTabBar, canvas: Canvas) {
        // [EN] The shared glass edge (the same sheen and rim as tags and boards) on the dock and, while pressed, the bubble's rim. [CN] 共用的玻璃边缘（与标签、看板相同的高光与细边）：胶囊上绘制，按下时气泡绘制细边。
        val density = tabBar.resources.displayMetrics.density
        val dark = tabBar.isInDarkMode()
        if (!panelShape.isEmpty) {
            CYLGlassEdge.drawSheen(canvas, panelShape, panelShape.height() / 2f, dark)
            CYLGlassEdge.drawRim(canvas, panelShape, panelShape.height() / 2f, density, dark)
        }
        val press = pressProgress.value
        if (press > 0.01f && !bubble.isEmpty) CYLGlassEdge.drawRim(canvas, bubble, bubble.height() / 2f, density, dark, press)
    }

    // MARK: - Pressing and dragging the bubble (DampedDragAnimation) 按下与拖动气泡

    override fun onInterceptTouchEvent(tabBar: CYLTabBar, event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                downX = event.x
                lastX = event.x
                dragging = false
                pressedOnBubble = bubble.contains(event.x, event.y)
                if (pressedOnBubble) press(true)
            }
            // [EN] With a card open the button keeps the touch: a drift before the lift does not drag the bubble.
            // [CN] 卡片打开时按钮保留触摸：抬起前的偏移不会拖动气泡。
            MotionEvent.ACTION_MOVE -> if (pressedOnBubble && tabBar.tabBarController?.cyl_isTabCardShowing != true && abs(event.x - downX) > tabBar.cyl_touchSlop) {
                dragging = true
                lastX = event.x
                tabBar.parent?.requestDisallowInterceptTouchEvent(true)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (pressedOnBubble && !dragging) press(false)
        }
        return dragging
    }

    override fun onTouchEvent(tabBar: CYLTabBar, event: MotionEvent): Boolean {
        if (!pressedOnBubble) return false
        when (event.actionMasked) {
            MotionEvent.ACTION_MOVE -> {
                val dx = event.x - lastX
                lastX = event.x
                val width = slotWidth(tabBar).takeIf { it > 0f } ?: return true
                val rtl = tabBar.cyl_isRightToLeftLayout
                val last = (tabBar.cyl_slotCount() - 1).toFloat()
                position.target = if (tabBar.cyl_slotFrame(position.target, slotRect)) tabBar.cyl_slotPositionAt(slotRect[0] + dx)
                                  else (position.target + dx / width * (if (rtl) -1f else 1f)).coerceIn(0f, last)
                position.snap(position.target)
                panelDrag.snap(panelDrag.value + dx)
                panelDrag.target = panelDrag.value
                tabBar.invalidate()
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                val slot = tabBar.cyl_nearestTabSlot(position.target)
                position.target = slot.toFloat()
                panelDrag.target = 0f
                press(false)
                if (event.actionMasked == MotionEvent.ACTION_UP) tabBar.cyl_selectSlot(slot)
                // [EN] Back to the tab that is selected: the dropped one may have refused, or "More" opened its sheet. [CN] 回到实际选中的 Tab：放下处的 Tab 可能拒绝了选中，或「更多」打开了面板。
                onSelectionChanged(tabBar, animated = true)
                pressedOnBubble = false
                dragging = false
            }
        }
        return true
    }

    private fun press(pressed: Boolean) {
        pressProgress.target = if (pressed) 1f else 0f
        val scale = if (pressed) PRESSED_SCALE else 1f
        scaleX.target = scale
        scaleY.target = scale
        animate()
    }

    companion object {
        const val PANEL_HEIGHT = 64f
        const val PANEL_PADDING = 4f
        const val BUBBLE_HEIGHT = 56f
        const val SIDE_MARGIN = 16f
        const val BOTTOM_MARGIN = 12f
        const val PRESSED_SCALE = 78f / 56f
    }
}
