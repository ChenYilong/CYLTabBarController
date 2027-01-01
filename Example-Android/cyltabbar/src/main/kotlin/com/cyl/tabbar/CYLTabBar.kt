// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100")

package com.cyl.tabbar

import android.content.Context
import android.graphics.Canvas
import android.graphics.Rect
import android.graphics.Color
import android.graphics.PorterDuff
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.view.GestureDetector
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import androidx.annotation.ColorInt
import com.chenyilong.cyldeallocblockexecutor.LifecycleCenter
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * [EN] One tab's button (`UITabBarButton` / `CYLFlatDesignTabBarItem`): an icon above a title, with the per-tab
 *      colors and fonts, the badge host, and the gestures (tap, double tap, long press, swipe) reported to the tab bar.
 * [CN] 一个 Tab 的按钮（`UITabBarButton` / `CYLFlatDesignTabBarItem`）：图标在上、标题在下，带每个 Tab 的颜色与字体、角标宿主，以及上报给
 *      TabBar 的手势（点击、双击、长按、滑动）。
 */
@android.annotation.SuppressLint("ViewConstructor") // [EN] Made by the tab bar for an item, never inflated. [CN] 由 TabBar 为 item 创建，不从 XML 加载。
class CYLTabBarItemButton(context: Context, val item: CYLTabBarItem, val index: Int) : com.cyl.animateditem.CYLAnimatedItemView(context), CYLBadgeHosting {
    /** [EN] The button itself hosts its badge. [CN] 按钮自身承载其角标。 */
    override val cylBadgeAnchorView: ViewGroup get() = this
    override val cylBadgeIconView: View get() = iconView


    /**
     * [EN] The view of `setTabBarItemIconViewProvider`, laid out in place of the icon. [CN] `setTabBarItemIconViewProvider` 提供的视图，代替图标布局。
     */
    internal var cyl_customIconView: View? = null
    internal var cyl_iconViewProvider: CYLTabBarItemIconViewProvider? = null

    /**
     * [EN] Asks the icon view provider for the view of the current selection. [CN] 向图标视图 provider 请求当前选中状态的视图。
     */
    internal fun cyl_applyIconViewProvider() {
        cyl_customIconView?.let { removeView(it) }
        cyl_customIconView = cyl_iconViewProvider?.invoke(isSelected)?.also { custom -> (custom.parent as? ViewGroup)?.removeView(custom); addView(custom) }
        val animationShows = cyl_isTabBarItemAnimationReady() && !CYLTabBarItemAnimationFailure.isLoading(cyl_tabBarItemAnimationView)
        iconView.visibility = if (cyl_customIconView == null && !animationShows) View.VISIBLE else View.INVISIBLE
        requestLayout()
    }
    /**
     * [EN] The title, the animated item component's `titleView`. [CN] 标题，即动效组件的 `titleView`。
     */
    val titleLabel: TextView get() = titleView

    /**
     * [EN] `-[UIControl cyl_coverVisiableTabImageViewOrTabButton:YES ...]`: a view covering the whole tab button (icon,
     *      animation, custom icon view and title) in both states, centered on it at its own size, or null to show them
     *      again. The badge is cleared while the button is covered and resumed after, as on iOS.
     * [CN] 覆盖整个 Tab 按钮（图标、动画、自定义图标视图与标题）的视图，两种状态相同，以其自身尺寸居中于按钮；null 表示重新显示。覆盖期间清除角标，
     *      取消后恢复，与 iOS 相同。
     */
    var cyl_coverView: View? = null
        set(value) {
            if (field === value) return
            field?.let { removeView(it) }
            field = value
            // [EN] Drawn above the icon, the animation view added later and the title. [CN] 绘制在图标、之后添加的动画视图与标题之上。
            value?.let { cover -> (cover.parent as? ViewGroup)?.removeView(cover); cover.translationZ = 1000f; addView(cover) }
            cyl_applyHiddenParts()
            if (value != null) cylClearBadge() else cylResumeBadge()
            requestLayout()
        }

    /**
     * [EN] Hides what a cover or a replacement view takes the place of, shows it again when none is left: the icon, the animation and
     *      the custom icon view for a replaced image view, those and the title for a cover or a replaced button
     *      (`cyl_replaceTabImageViewWithNewView`, `cyl_coverTabImageViewOrTabButton`).
     * [CN] 隐藏封面或替换视图所取代的内容，没有时重新显示：替换图片视图时是图标、动画与自定义图标视图，封面或替换整个按钮时再加上标题
     *      （`cyl_replaceTabImageViewWithNewView`、`cyl_coverTabImageViewOrTabButton`）。
     */
    internal fun cyl_applyHiddenParts() {
        val replacement = cyl_tabButtonReplacement()
        val covered = cyl_coverView != null || replacement?.isCover == true
        val iconHidden = covered || replacement != null
        val titleHidden = covered || replacement?.isTabButton == true
        iconView.alpha = if (iconHidden) 0f else 1f
        cyl_customIconView?.alpha = if (iconHidden) 0f else 1f
        cyl_tabBarItemAnimationView?.alpha = if (iconHidden) 0f else 1f
        titleLabel.alpha = if (titleHidden) 0f else 1f
    }
    /**
     * [EN] The view iOS puts the badge on: the tab's image view. Liquid Glass (UIKit's floating tab bar) draws it 22 pt
     *      square; the other styles at the image's size, within the icon box. Centered on the icon.
     * [CN] iOS 放置角标的视图：Tab 的图片视图。液态玻璃（UIKit 的悬浮 TabBar）中为 22 pt 的正方形；其他样式中为图片尺寸（不超过图标区域）。居中于图标。
     */
    internal fun cyl_badgeAnchorRect(): android.graphics.Rect {
        cyl_titleOnlyBadgeRect()?.let { return it }
        val density = resources.displayMetrics.density
        val liquidGlass = (parent as? CYLTabBar)?.styleRenderer is CYLLiquidGlassTabBarStyle
        val drawable = iconView.drawable
        val anchorWidth = when {
            liquidGlass -> (CYL_LIQUID_GLASS_TAB_IMAGE_DP * density).toInt()
            drawable != null && drawable.intrinsicWidth > 0 -> drawable.intrinsicWidth
            else -> iconView.width
        }.coerceAtMost(iconView.width.takeIf { it > 0 } ?: Int.MAX_VALUE)
        val anchorHeight = when {
            liquidGlass -> (CYL_LIQUID_GLASS_TAB_IMAGE_DP * density).toInt()
            drawable != null && drawable.intrinsicHeight > 0 -> drawable.intrinsicHeight
            else -> iconView.height
        }.coerceAtMost(iconView.height.takeIf { it > 0 } ?: Int.MAX_VALUE)
        val centerX = (iconView.left + iconView.right) / 2
        val centerY = (iconView.top + iconView.bottom) / 2
        return android.graphics.Rect(centerX - anchorWidth / 2, centerY - anchorHeight / 2, centerX + anchorWidth / 2, centerY + anchorHeight / 2)
    }

    /** [EN] The title's visible text, for a tab with no icon of any kind; else null. [CN] 没有任何图标的 Tab 返回标题可见文字区域，否则为 null。 */
    private fun cyl_titleOnlyBadgeRect(): android.graphics.Rect? {
        if (iconView.drawable != null || cyl_tabBarItemAnimationView != null || cyl_customIconView != null) return null
        val text = titleLabel.layout ?: return null
        if (titleLabel.text.isNullOrEmpty() || titleLabel.visibility != View.VISIBLE || text.lineCount == 0) return null
        val origin = titleLabel.left + titleLabel.totalPaddingLeft - titleLabel.scrollX
        val left = maxOf(titleLabel.left, origin + kotlin.math.floor(text.getLineLeft(0)).toInt())
        val right = minOf(titleLabel.right, origin + kotlin.math.ceil(text.getLineRight(0)).toInt())
        return android.graphics.Rect(left, titleLabel.top, right, titleLabel.bottom)
    }

    internal var onTap: (() -> Unit)? = null
    internal var onDoubleTap: (() -> Unit)? = null
    internal var onLongPress: (() -> Unit)? = null
    internal var onSwipe: ((Boolean) -> Unit)? = null
    internal var doubleTapInterval = 0.3
    internal var longPressDuration = 0.5
    private var downTime = 0L
    private var lastTapTime = 0L
    private var downX = 0f
    private var longPressed = false
    /**
     * [EN] Whether the long press of this button is the library's now (null: always): a listener, a supplier or a card that is showing for a
     *      tab, and for "More" also a symmetric bar. When it says no, the hold works as it did in the previous release: nothing fires, the
     *      lift is not a tap, and a slide of more than 48 dp still switches the tab by its swipe.
     * [CN] 此刻该按钮的长按是否由库处理（null：总是）：对 Tab 来说是有监听者、提供者或正在显示的卡片，对「更多」还要 TabBar 对称。回答否时，按住的表现与
     *      上一个版本相同：不触发任何东西，抬起不是点击，滑动超过 48 dp 仍按滑动切换 Tab。
     */
    internal var longPressApplies: (() -> Boolean)? = null
    private var longPressTookOver = false

    /**
     * [EN] Whether a long press takes the lift from the swipe, asked before and after the callbacks. Null: always. [CN] 长按是否使抬起不再算作滑动，在回调前后各询问一次。null：总是。
     */
    internal var longPressSwallows: (() -> Boolean)? = null
    private val longPressRunnable = Runnable {
        longPressed = true
        if (longPressApplies?.invoke() == false) return@Runnable
        runLongPress()
    }

    init {
        // [EN] The tab bar plays the icons itself (apply, cyl_tabBarItemAnimationPlayer): the component must not also restart
        //      the animation on every selection (double play). [CN] TabBar 自己播放图标：组件不能在每次选中时再重新播放（重复播放）。
        drivesAnimationPlayback = false
        // [EN] The component adds the icon and the title; the tab keeps its own look (10 sp titles, icons not scaled up)
        //      and layout. [CN] 组件已添加图标与标题；Tab 保留自己的外观（10 sp 标题、图标不放大）与布局。
        iconView.scaleType = ImageView.ScaleType.CENTER_INSIDE
        iconView.layoutParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT, Gravity.CENTER_HORIZONTAL)
        titleLabel.layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT, Gravity.BOTTOM)
        titleLabel.ellipsize = null
        titleLabel.textSize = 10f
        // [EN] A disabled tab is not dimmed, as before. [CN] 不可用的 Tab 不变暗，与之前一致。
        disabledAlpha = 1f
        // [EN] A rebuilt button takes its tab's state. [CN] 重建的按钮沿用其 Tab 的状态。
        isEnabled = item.isEnabled
        isClickable = true
        isFocusable = true
        contentDescription = item.accessibilityLabel ?: item.title
        item.cyl_visiableTabButton = this
        // [EN] For a held Enter or D-pad centre key and an accessibility service; `onTouchEvent` runs its own hold and never calls the
        //      framework's, so a touch does not run this too. [CN] 供按住 Enter 或方向键中键与无障碍服务使用；`onTouchEvent` 自行计时且从不调用框架的长按，因此触摸不会再次执行它。
        setOnLongClickListener {
            removeCallbacks(longPressRunnable)
            val applies = longPressApplies?.invoke() != false
            if (applies) {
                runLongPress()
                // [EN] The library plays its own haptics when they are on: the framework's, which follows this `true`, is off for this click only
                //      (`performLongClick` restores it). The app's callbacks ran before and can still play one. [CN] 触感反馈开启时由库自己播放：
                //      紧随此 `true` 的框架触感仅在本次长按中关闭（`performLongClick` 会恢复）。App 的回调在此之前已执行，仍可播放触感。
                isHapticFeedbackEnabled = false
            }
            applies
        }
        isLongClickable = false
    }

    override fun performLongClick(): Boolean {
        val haptics = isHapticFeedbackEnabled
        try {
            return super.performLongClick()
        } finally {
            isHapticFeedbackEnabled = haptics
        }
    }

    /**
     * [EN] A button is long clickable while its long press is the library's. [CN] 长按由库处理时按钮可长按。
     */
    internal fun cyl_syncLongClickable() {
        isLongClickable = onLongPress != null && longPressApplies?.invoke() != false
    }

    private fun runLongPress() {
        val before = longPressSwallows?.invoke() ?: true
        onLongPress?.invoke()
        longPressTookOver = before || longPressSwallows?.invoke() ?: true
        // [EN] A card that opened takes over: the tab looks pressed no longer, and no view above the bar takes the touch away. [CN] 打开的卡片接管：Tab 不再呈按下外观，TabBar 之上的视图也不会抢走触摸。
        val bar = parent as? CYLTabBar ?: return
        val controller = bar.tabBarController ?: return
        if (!controller.cyl_isTabCardShowing) return
        isPressed = false
        controller.cyl_tabButtonTouchUp(this)
        bar.parent?.requestDisallowInterceptTouchEvent(true)
    }

    /**
     * [EN] The tab's icon follows `apply(selected, tabBar)` (images, tint, the placeholder), not the component's
     *      `image` / `selectedImage`. [CN] Tab 的图标由 `apply(selected, tabBar)` 设置（图片、着色、占位图），而不是组件的 `image` / `selectedImage`。
     */
    override fun updateIcon() { /* [EN] See apply. [CN] 见 apply。 */ }

    /**
     * [EN] The tab tints its own icon (`apply`), so the component's static rendering mode stays off.
     * [CN] Tab 自行为图标着色（`apply`），所以组件的静态渲染方式关闭。
     */
    override val tintsStaticImageAutomatically: Boolean get() = false

    /**
     * [EN] The tab bar makes the tab's animation view (`cyl_addTabBarItemAnimationWithURL`) and hands it to the component:
     *      `animationView` is `cyl_tabBarItemAnimationView` (docs/Animated-Item.md, task 4). Called with null when the
     *      animation is removed.
     * [CN] TabBar 创建 Tab 的动画视图（`cyl_addTabBarItemAnimationWithURL`）并交给组件：`animationView` 即
     *      `cyl_tabBarItemAnimationView`（docs/Animated-Item.md，任务 4）。移除动画时传 null。
     */
    internal fun cyl_setTabBarItemAnimationView(view: View?, url: String? = null) {
        animationView = view
        // [EN] Owner decision (2026-11-27, as iOS `465f857f`): a tab URL with no `tint` and no `renderingMode` uses the component's `automatic`: a ONE-colour
        //      Lottie JSON / GIF follows the tab's title color, every other file keeps its colors. (It was `alwaysOriginal` before.)
        // [CN] 负责人决定（2026-11-27，与 iOS `465f857f` 一致）：没有 `tint` 也没有 `renderingMode` 的 Tab URL 使用组件的 `automatic`：「单色」Lottie JSON / GIF
        //      跟随 Tab 的标题颜色，其他文件保持自身颜色。（之前为 `alwaysOriginal`。）
        if (url != null) animationRenderingMode = null
        refreshAnimationTint()
    }

    /**
     * [EN] The tab's own title colors are its icon colors (`cyl_passTitleColorsToAnimation`), so no built-in colors fill in. [CN] Tab 自己的标题颜色就是它的图标颜色
     *      （`cyl_passTitleColorsToAnimation`），因此不使用内置颜色。
     */
    override val usesBuiltInColors: Boolean get() = false

    /**
     * [EN] The animation's load and failure go to the tab bar's handlers (the static image, else the placeholder), which
     *      also remove the view from the tab bar's state; the component's own handling would leave that state behind.
     * [CN] 动画的加载与失败交给 TabBar 的处理（静态图片，没有时为占位图），它也会从 TabBar 的状态中移除该视图；组件自身的处理会遗留该状态。
     */
    override fun cyl_animationViewDidLoad(animationView: View) {
        CYLTabBarItemAnimationFailure.loadedFallbackHandler?.invoke(this)
    }

    override fun cyl_animationViewDidFail(animationView: View) {
        CYLTabBarItemAnimationFailure.missingResource(animationView)?.let { (resource, reason) -> resourceMissing(resource, reason) }
        CYLTabBarItemAnimationFailure.fallbackHandler?.invoke(this)
    }

    /**
     * [EN] The tab's label: its accessibility label, else its title. [CN] Tab 的朗读文本：无障碍标签，否则为标题。
     */
    override fun accessibilityText(): CharSequence = item.accessibilityLabel ?: titleLabel.text ?: ""

    /**
     * [EN] Measured as a frame: every child at its own layout params (the tab lays them out in `onLayout`).
     * [CN] 按帧布局测量：每个子视图按自己的布局参数测量（Tab 在 `onLayout` 中布局）。
     */
    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        var maxWidth = 0
        var maxHeight = 0
        for (index in 0 until childCount) {
            val child = getChildAt(index)
            if (child.visibility == View.GONE) continue
            measureChildWithMargins(child, widthMeasureSpec, 0, heightMeasureSpec, 0)
            maxWidth = maxOf(maxWidth, child.measuredWidth)
            maxHeight = maxOf(maxHeight, child.measuredHeight)
        }
        setMeasuredDimension(
            resolveSize(maxOf(maxWidth + paddingLeft + paddingRight, suggestedMinimumWidth), widthMeasureSpec),
            resolveSize(maxOf(maxHeight + paddingTop + paddingBottom, suggestedMinimumHeight), heightMeasureSpec),
        )
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        val density = resources.displayMetrics.density
        val tabBar = parent as? CYLTabBar
        val hasTitle = titleLabel.text.isNotEmpty()
        titleLabel.measure(MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY), MeasureSpec.UNSPECIFIED)
        // [EN] `automaticallyAdjustsImageOnlyTabs` (default true): a tab without a title centers its icon; false keeps the title's room. [CN] 没有标题的 Tab 默认图标居中；false 时保留标题的空间。
        val keepsTitleRoom = tabBar?.tabBarController?.automaticallyAdjustsImageOnlyTabs == false
        val titleHeight = if (hasTitle || keepsTitleRoom) titleLabel.measuredHeight else 0
        val insets = item.cyl_imageInsets
        val controller = tabBar?.tabBarController
        val controllerInsets = controller?.imageInsets
        val placeholderHeight = if (controllerInsets != null) CYLConstants.CYLTabBarItemImagePlaceholderWidth - controllerInsets.top - controllerInsets.bottom else CYLConstants.CYLTabBarItemImagePlaceholderWidth
        var iconSize = ((item.cyl_iconSize?.height ?: placeholderHeight) * density).toInt()
        if (controller?.adjustTabBarItemImageViewSizeDependOnSuperView != false) iconSize = iconSize.coerceAtMost(height - titleHeight)
        val offset = item.cyl_imagePositionAdjustment
        val contentHeight = iconSize + titleHeight
        val flat = tabBar?.styleRenderer is CYLFlatDesignTabBarStyle
        val flatTitleTop = flatTitleTop(density)
        if (flat && hasTitle) iconSize = iconSize.coerceAtMost(flatTitleTop)
        val iconTop = if (flat) flatIconTop(iconSize, flatTitleTop, hasTitle, density)
                      else ((height - contentHeight) / 2f + insets.top * density + offset.vertical * density + (tabBar?.tabImageViewDefaultOffset ?: 0f) * density).toInt()
        val iconLeft = ((width - iconSize) / 2f + insets.left * density + offset.horizontal * density).toInt()
        iconView.layout(iconLeft, iconTop, iconLeft + iconSize, iconTop + iconSize)
        cyl_customIconView?.let { custom ->
            custom.measure(MeasureSpec.makeMeasureSpec(iconSize, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(iconSize, MeasureSpec.EXACTLY))
            custom.layout(iconLeft, iconTop, iconLeft + iconSize, iconTop + iconSize)
        }
        cyl_coverView?.let { cover ->
            cover.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
            val coverCenterX = width / 2
            val coverCenterY = height / 2
            cover.layout(coverCenterX - cover.measuredWidth / 2, coverCenterY - cover.measuredHeight / 2, coverCenterX + cover.measuredWidth / 2, coverCenterY + cover.measuredHeight / 2)
        }
        cyl_tabButtonReplacement()?.let { replacement ->
            // [EN] A view of `cyl_replaceTab...` / `cyl_coverTab...`: centered on the icon (on the button for isTabButton), moved by its offset (translation). [CN] `cyl_replaceTab...` / `cyl_coverTab...` 的视图：居中于图标（isTabButton 时为按钮），再按偏移（translation）移动。
            val view = replacement.view
            view.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
            val centerX = if (replacement.isTabButton) width / 2 else iconLeft + iconSize / 2
            val centerY = if (replacement.isTabButton) height / 2 else iconTop + iconSize / 2
            view.layout(centerX - view.measuredWidth / 2, centerY - view.measuredHeight / 2, centerX + view.measuredWidth / 2, centerY + view.measuredHeight / 2)
        }
        cyl_tabBarItemAnimationView?.let { animation ->
            // [EN] The animation view sits where the icon is, at its own size. [CN] 动画视图位于图标处，使用自己的尺寸。
            val animationWidth = animation.layoutParams.width.takeIf { it > 0 } ?: iconSize
            val animationHeight = animation.layoutParams.height.takeIf { it > 0 } ?: iconSize
            animation.measure(MeasureSpec.makeMeasureSpec(animationWidth, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(animationHeight, MeasureSpec.EXACTLY))
            val centerX = iconLeft + iconSize / 2
            val centerY = iconTop + iconSize / 2
            animation.layout(centerX - animationWidth / 2, centerY - animationHeight / 2, centerX + animationWidth / 2, centerY + animationHeight / 2)
        }
        val titleOffset = item.cyl_titlePositionAdjustment
        val controllerOffset = tabBar?.tabBarController?.titlePositionAdjustment ?: CYLOffset.zero
        val titleTop = ((if (flat) flatTitleTop.toFloat() else (iconTop + iconSize).toFloat()) + (titleOffset.vertical + controllerOffset.vertical) * density).toInt()
        val titleLeft = ((titleOffset.horizontal + controllerOffset.horizontal) * density).toInt()
        titleLabel.layout(titleLeft, titleTop, titleLeft + width, titleTop + if (flat) titleLabel.measuredHeight else titleHeight)
        for (child in 0 until childCount) {
            val badge = getChildAt(child) as? CYLBadgeView ?: continue
            badge.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
            val state = cylBadgeState
            val anchor = cyl_badgeAnchorRect()
            val (badgeLeft, badgeTop) = cylBadgeOrigin(anchor.right, anchor.top, badge, state.centerOffset, density)
            badge.layout(badgeLeft, badgeTop, badgeLeft + badge.measuredWidth, badgeTop + badge.measuredHeight)
        }
        item.cyl_viewDidLayoutSubviewsBlock?.let { block -> tabBar?.let { block(it, item, index) } }
    }

    // [EN] Measured against the bar, not against this button: a row that moves under a still finger is no swipe. [CN] 相对 TabBar 而非本按钮测量：静止手指下移动的整行不算滑动。
    private fun cyl_barX(event: MotionEvent): Float = event.x - ((parent as? View)?.scrollX ?: 0)

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                (parent as? CYLTabBar)?.tabBarController?.cyl_tabButtonTouchDown(this)
                downTime = event.eventTime
                downX = cyl_barX(event)
                longPressed = false
                longPressTookOver = false
                postDelayed(longPressRunnable, (longPressDuration * 1000).toLong())
                isPressed = true
            }
            MotionEvent.ACTION_MOVE -> if (abs(cyl_barX(event) - downX) > 24 * resources.displayMetrics.density) removeCallbacks(longPressRunnable)
            MotionEvent.ACTION_UP -> {
                removeCallbacks(longPressRunnable)
                isPressed = false
                (parent as? CYLTabBar)?.tabBarController?.cyl_tabButtonTouchUp(this)
                val dx = cyl_barX(event) - downX
                // [EN] The lift after a long press the library took over is neither a swipe nor a tap, however far the finger went; after a hold it did not take over, a
                //      slide still swipes and a lift in place does nothing, as before. [CN] 库接管的长按之后，抬起既不是滑动也不是点击，无论手指移动多远；库没有接管的按住之后，滑动仍是滑动，原地抬起什么也不做，与之前相同。
                when {
                    longPressTookOver -> Unit // nothing
                    abs(dx) > 48 * resources.displayMetrics.density -> onSwipe?.invoke(dx < 0)
                    !longPressed -> {
                        val now = event.eventTime
                        if (now - lastTapTime <= doubleTapInterval * 1000) {
                            lastTapTime = 0
                            onDoubleTap?.invoke()
                        } else {
                            lastTapTime = now
                            performClick()
                        }
                    }
                }
            }
            MotionEvent.ACTION_CANCEL -> {
                removeCallbacks(longPressRunnable)
                isPressed = false
                (parent as? CYLTabBar)?.tabBarController?.cyl_tabButtonTouchUp(this)
            }
        }
        return true
    }

    override fun performClick(): Boolean {
        super.performClick()
        onTap?.invoke()
        return true
    }

    /**
     * [EN] FlatDesign (iOS `CYLFlatDesignTabBarButton`): the title 2 dp above the bottom, or centered for a lone title with
     *      `layoutCentered`.
     * [CN] 扁平样式（iOS `CYLFlatDesignTabBarButton`）：标题位于底部上方 2 dp；只有标题且 `layoutCentered` 时居中。
     */
    private fun flatTitleTop(density: Float): Int {
        val hasIcon = iconView.drawable != null || cyl_tabBarItemAnimationView != null || cyl_customIconView != null
        val titleHeight = titleLabel.measuredHeight
        return if (!hasIcon && item.layoutCentered) (height - titleHeight) / 2 else height - titleHeight - (2 * density).toInt()
    }

    /**
     * [EN] FlatDesign: the icon centered above the title, or centered for a lone icon with `layoutCentered`. [CN] 扁平样式：图标在标题上方居中；只有图标且 `layoutCentered` 时居中。
     */
    private fun flatIconTop(iconSize: Int, titleTop: Int, hasTitle: Boolean, density: Float): Int {
        val centerTop = if (!hasTitle && item.layoutCentered) (height - iconSize) / 2f else (titleTop - iconSize) / 2f
        return (centerTop + item.cyl_imageInsets.top * density + item.cyl_imagePositionAdjustment.vertical * density).toInt()
    }

    /**
     * [EN] Applies the item's title, images and colors for the current selection. [CN] 按当前选中状态应用标题、图片与颜色。
     */
    /**
     * [EN] A tab with only an animation file that cannot play (no library, an unreadable file) shows the animated item
     *      component's placeholder, sized for a tab icon, instead of an empty icon; with a static image, that image stays the fallback.
     * [CN] 只有动画文件且无法播放（没有动画库、文件无法读取）的 Tab 显示动效组件的占位图（适合 Tab 图标的尺寸），而不是空图标；有静态图片时仍以该图片兜底。
     */
    internal fun cyl_animationPlaceholder(): android.graphics.drawable.Drawable? {
        val animationShows = cyl_isTabBarItemAnimationReady() && !CYLTabBarItemAnimationFailure.isLoading(cyl_tabBarItemAnimationView)
        if (item.image != null || item.selectedImage != null || animationShows) return null
        if (CYLTabBarItemAnimationURLOfAttributes(item.attributes).isNullOrBlank()) return null
        return com.cyl.animateditem.CYLAnimatedItemView.defaultPlaceholderImage(context)?.mutate()?.also { ownIcons.add(it) }
    }

    // [EN] The images that are the tab's own (the ones apply() shows, and the placeholder). Anything else on the icon view (a tap
    //      animation frame, a theme `src`) is someone else's image and keeps the tint it always had. Weak: nothing is kept alive.
    // [CN] 属于本 Tab 自身的图片（apply() 显示的图片与占位图）。图标视图上的其他图片（点击动画帧、主题 `src`）不是本 Tab 的，沿用原有着色。弱引用。
    private val ownIcons: MutableSet<Drawable> = java.util.Collections.newSetFromMap(java.util.WeakHashMap<Drawable, Boolean>())
    private var tintedIcon: Drawable? = null

    // [EN] Frames and theme values set the image directly on the view, so the tint is checked before each draw.
    // [CN] 动画帧与主题值直接给视图设置图片，因此在每次绘制前检查着色。
    private val followShownIcon = ViewTreeObserver.OnPreDrawListener {
        val shown = iconView.drawable
        val tabBar = parent as? CYLTabBar
        // [EN] Only on a change of image: a new filter on every draw would redraw forever, and would undo a swipe blend.
        // [CN] 仅在图片变化时处理：每次绘制都设置新滤镜会无限重绘，并覆盖滑动渐变。
        if (shown !== tintedIcon && tabBar != null) {
            tintedIcon = shown
            applyIconTint(if (showsInPlaceIcon()) null else iconColor(isSelected, tabBar, showsOwnIcon()))
        }
        true
    }

    private fun showsOwnIcon(): Boolean = iconView.drawable.let { it == null || it in ownIcons }

    // [EN] An icon set with `setTabBarItemIcon` is never tinted, also when a tap frame or a theme `src` shows it. [CN] 用 `setTabBarItemIcon` 设置过的图标从不着色，作为点击动画帧或主题 `src` 显示时也一样。
    private fun showsInPlaceIcon(): Boolean = iconView.drawable?.let { it in item.cyl_setInPlaceIcons } == true

    // [EN] As an iOS template image: the tint through the icon's own alpha (source-in). [CN] 与 iOS 模板图片相同：按图标自身 alpha 合成着色（source-in）。
    private fun applyIconTint(color: Int?) {
        if (color != null) iconView.setColorFilter(color, PorterDuff.Mode.SRC_IN) else iconView.clearColorFilter()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        viewTreeObserver.addOnPreDrawListener(followShownIcon)
    }

    override fun onDetachedFromWindow() {
        viewTreeObserver.removeOnPreDrawListener(followShownIcon)
        super.onDetachedFromWindow()
    }

    /**
     * [EN] Debug builds: a tab whose animation type has no library in the app says which dependency to add (once per type).
     * [CN] debug 构建：动画类型的动画库不在 App 中的 Tab 提示需要加入的依赖（每种类型一次）。
     */
    private fun cyl_warnMissingAnimationEngine() {
        val url = CYLTabBarItemAnimationURLOfAttributes(item.attributes) ?: return
        com.cyl.animateditem.CYLAnimationEngines.warnMissingEngine(context, item.attributes, url)
    }

    private val tintCopies = java.util.WeakHashMap<Drawable, Drawable>()

    /**
     * [EN] This button's own copy of an image it tints. A color filter belongs to the `Drawable` object, so two tabs given one object
     *      would both show the last color (an iOS `UIImage` is tinted per image view). The copy is kept, so a state change reuses it.
     *      An image that cannot be copied (no constant state) or that plays (`Animatable`) is used as it is.
     * [CN] 本按钮要着色的图片的独立副本。颜色滤镜属于 `Drawable` 对象，两个 Tab 使用同一个对象时会都显示最后一次的颜色（iOS 的 `UIImage`
     *      按图片视图分别着色）。副本会保留，状态切换时复用。无法复制（没有 constant state）或会播放（`Animatable`）的图片直接使用。
     */
    private fun tintCopy(source: Drawable): Drawable = if (source is android.graphics.drawable.Animatable) source.mutate()
        else tintCopies.getOrPut(source) {
            if (source is CYLDynamicDrawable) CYLDynamicDrawable(context, tintCopy(source.light), tintCopy(source.dark))
            else source.constantState?.newDrawable(resources)?.mutate() ?: source
        }

    /**
     * [EN] Hands the tab's normal and selected title colors to the component (`hostIconColor` / `hostSelectedIconColor`), which resolves
     *      `tint` "title" and a fixed `tint` from them (`CYLTabBarItemAnimationTint.resolve`). Without a tab bar yet, the label's current
     *      color stands for the current state.
     * [CN] 把 Tab 的普通与选中标题颜色交给组件（`hostIconColor` / `hostSelectedIconColor`），由组件据此解析 `tint` 为 "title" 与固定 `tint`
     *      （`CYLTabBarItemAnimationTint.resolve`）。还没有 TabBar 时，以标题当前颜色代表当前状态。
     */
    internal fun cyl_passTitleColorsToAnimation(tabBar: CYLTabBar? = parent as? CYLTabBar) {
        if (tabBar != null) {
            hostIconColor = titleColor(false, tabBar)
            hostSelectedIconColor = titleColor(true, tabBar)
        } else if (isSelected) {
            hostSelectedIconColor = titleLabel.currentTextColor
        } else {
            hostIconColor = titleLabel.currentTextColor
        }
    }

    fun apply(selected: Boolean, tabBar: CYLTabBar) {
        val selectionChanged = isSelected != selected
        isSelected = selected
        if (selectionChanged && cyl_iconViewProvider != null) cyl_applyIconViewProvider()
        titleLabel.text = if (selected) item.cyl_selectedTitle ?: item.title ?: "" else item.title ?: ""
        val iconColor = iconColor(selected, tabBar)
        val icon = (if (selected) item.selectedImage ?: item.image else item.image)?.let { if (iconColor != null) tintCopy(it) else it.mutate() }
        icon?.let { ownIcons.add(it) }
        iconView.setImageDrawable(icon ?: cyl_animationPlaceholder())
        tintedIcon = iconView.drawable
        cyl_warnMissingAnimationEngine()
        val controller = tabBar.tabBarController
        titleLabel.setTextColor(titleColor(selected, tabBar))
        // [EN] The title colors go to the component as icon colors; it alone resolves the animation's tint (bug B12). [CN] 标题颜色作为图标颜色交给组件；动画着色只由组件解析（问题 B12）。
        cyl_passTitleColorsToAnimation(tabBar)
        val font = if (selected) item.cyl_selectedTitleFont ?: controller?.cyl_tabBarItemSelectedTitleFont ?: item.cyl_titleFont ?: controller?.cyl_tabBarItemTitleFont
                   else item.cyl_titleFont ?: controller?.cyl_tabBarItemTitleFont
        if (font != null) {
            titleLabel.textSize = font.size
            titleLabel.typeface = font.typeface ?: if (font.bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
        }
        applyIconTint(iconColor)
        val background = if (selected) item.cyl_selectedBackgroundColor else item.cyl_backgroundColor
        setBackgroundColor(background ?: Color.TRANSPARENT)
        contentDescription = item.accessibilityLabel ?: titleLabel.text
        requestLayout()
    }

    /**
     * [EN] The title color of the tab, selected or not. Liquid Glass, as on iOS 26: the system draws the unselected titles in
     *      its own color (the bar's `unselectedTintColor`), whatever title color the app sets; only the selected one is
     *      customized.
     * [CN] Tab 的标题颜色（选中或未选中）。液态玻璃与 iOS 26 相同：未选中的标题由系统以自己的颜色绘制（TabBar 的 `unselectedTintColor`），
     *      与 App 设置的标题颜色无关；只有选中的标题可以自定义。
     */
    @ColorInt
    internal fun titleColor(selected: Boolean, tabBar: CYLTabBar): Int {
        val controller = tabBar.tabBarController
        if (selected) {
            return item.cyl_selectedTitleColor ?: controller?.cyl_tabBarItemSelectedTitleColor ?: tabBar.selectedTintColor
        }
        if (tabBar.styleRenderer is CYLLiquidGlassTabBarStyle) {
            return tabBar.unselectedTintColor
        }
        return item.cyl_titleColor ?: controller?.cyl_tabBarItemTitleColor ?: tabBar.unselectedTintColor
    }

    /**
     * [EN] The icon's tint, or null to draw it as it is, by the iOS rule. An icon set with `setTabBarItemIcon` (also a URL icon) is never tinted. FIX: issue #787 — "original" never tints; "template" always tints, with
     *      the bar's tint colors when no icon color is set. "automatic" depends on where the image came from (`CYLIconSource`): an image named by a
     *      name, path or URL stays original, even with an icon color; a "system:" name is a template; a drawable the app passed as an object is a
     *      template on the Default and Liquid Glass styles and original in FlatDesign. The placeholder of an unplayable animation is a template in every style and mode, "original" too.
     *      An icon a theme gives (a drawable or a name, "system:" too) is never tinted, in any mode, as iOS sets theme icons.
     *      Images from `cyl_lightOrDarkModeImageWithOwner` (names), `cyl_assetImageName` and `imageForName` (a plain name) count as objects.
     *      A name given as the tab image with an icon color is therefore NOT tinted in "automatic": intended, iOS loads those names `alwaysOriginal`
     *      (`UIImage+CYLTabBarControllerExtention.swift`, `cylGetImage`; the host view too). Set "template" to tint it. The helpers above are different:
     *      iOS loads their names `.automatic`, so they are tinted as objects.
     *      All of this is for the tab's own image; while the icon view shows anything else (a tap animation frame, a theme `src`),
     *      only the rendering mode, the icon color and the FlatDesign unselected tint count (`own` false).
     * [CN] 按 iOS 规则返回图标的着色；null 表示按原图绘制。由 `setTabBarItemIcon` 设置的图标（含网络图标）从不着色。FIX: issue #787——"original" 从不着色；"template" 总是着色，没有图标颜色时使用 TabBar 的
     *      着色。"automatic" 取决于图片来源（`CYLIconSource`）：按名称、路径或 URL 给出的图片保持原图，即使设置了图标颜色；"system:" 名称为模板；
     *      App 以对象传入的 drawable 在 Default 与液态玻璃样式为模板，在扁平样式为原图。无法播放的动画的占位图在任何样式、任何模式下都是模板，"original" 也一样。
     *      主题给出的图标（drawable 或名称，含 "system:"）在任何模式下都不着色，与 iOS 设置主题图标的方式一致。
     *      `cyl_lightOrDarkModeImageWithOwner`（按名称）、`cyl_assetImageName` 与 `imageForName`（普通名称）得到的图片按对象处理。
     *      因此 "automatic" 下作为 Tab 图片给出的名称即使设置了图标颜色也不着色：这是有意为之，iOS 按 `alwaysOriginal` 加载这类名称（宿主视图同样）。需要着色时设为
     *      "template"。上述辅助方法不同：iOS 按 `.automatic` 加载其名称，因此按对象着色。
     *      以上仅针对本 Tab 自身的图片；图标视图显示其他内容（点击动画帧、主题 `src`）时，只看渲染模式、图标颜色与扁平样式的未选中着色（`own` 为 false）。
     */
    private fun iconColor(selected: Boolean, tabBar: CYLTabBar, own: Boolean = true): Int? {
        val controller = tabBar.tabBarController
        val color = if (selected) item.cyl_selectedIconColor ?: controller?.cyl_tabBarItemSelectedImageColor else item.cyl_iconColor ?: controller?.cyl_tabBarItemImageColor
        val templateColor = color ?: if (selected) tabBar.selectedTintColor else tabBar.unselectedTintColor
        // [EN] Not the tab's own image on screen: the rule from before the image sources were told apart.
        // [CN] 屏幕上不是本 Tab 自身的图片：沿用区分图片来源之前的规则。
        if (!own) return when (item.cyl_iconRenderingMode) {
            CYLTabBarConfiguration.ICON_RENDERING_ORIGINAL -> null
            CYLTabBarConfiguration.ICON_RENDERING_TEMPLATE -> templateColor
            else -> color ?: if (!selected && tabBar.styleRenderer is CYLFlatDesignTabBarStyle) tabBar.unselectedTintColor else null
        }
        // [EN] The placeholder of an unplayable animation, before the mode: iOS returns it `alwaysTemplate`, whatever the item's mode.
        // [CN] 无法播放的动画的占位图，在渲染模式之前判断：iOS 无论条目的模式如何都以 `alwaysTemplate` 返回它。
        // [EN] Unlike `cyl_animationPlaceholder`, no `animationShows` check: `iconView` is INVISIBLE while the animation shows, so nothing changes on screen.
        // [CN] 与 `cyl_animationPlaceholder` 不同，这里不判断 `animationShows`：动画显示时 `iconView` 为 INVISIBLE，屏幕上没有变化。
        if (item.image == null && item.selectedImage == null && !CYLTabBarItemAnimationURLOfAttributes(item.attributes).isNullOrBlank()) return templateColor
        val image = if (selected) item.selectedImage ?: item.image else item.image
        val kind = image?.let { CYLIconSource.kindOf(it) }
        if (image != null && (image in item.cyl_setInPlaceIcons || item.cyl_themeIcons.any { it === image })) return null
        return when (item.cyl_iconRenderingMode) {
            CYLTabBarConfiguration.ICON_RENDERING_ORIGINAL -> null
            CYLTabBarConfiguration.ICON_RENDERING_TEMPLATE -> templateColor
            else -> {
                val template = image == null || kind == CYLIconSource.Kind.SYMBOL || (kind == null && tabBar.styleRenderer !is CYLFlatDesignTabBarStyle)
                if (template) templateColor else null
            }
        }
    }

    /**
     * [EN] QMUI `setSelectFraction`: while the pages are swiped, the title (and a tinted icon) blends from the normal color
     *      (0) to the selected one (1).
     * [CN] QMUI 的 `setSelectFraction`：滑动翻页时，标题（以及着色的图标）从普通颜色（0）渐变到选中颜色（1）。
     */
    internal fun cyl_setSelectionFraction(fraction: Float, tabBar: CYLTabBar) {
        titleLabel.setTextColor(CYLTabBarIndicator.blend(titleColor(false, tabBar), titleColor(true, tabBar), fraction))
        if (showsInPlaceIcon()) return
        val own = showsOwnIcon()
        val normal = iconColor(false, tabBar, own)
        val selected = iconColor(true, tabBar, own)
        if (normal != null && selected != null) iconView.setColorFilter(CYLTabBarIndicator.blend(normal, selected, fraction), PorterDuff.Mode.SRC_IN)
    }

    /**
     * [EN] The width of the content (the title, or the icon without a title), in px. [CN] 内容宽度（标题，没有标题时为图标），像素。
     */
    internal fun cyl_contentWidth(): Int {
        val title = titleLabel.text
        if (title.isNotEmpty()) return kotlin.math.ceil(titleLabel.paint.measureText(title.toString())).toInt() + titleLabel.paddingLeft + titleLabel.paddingRight
        return if (iconView.width > 0) iconView.width else ((item.cyl_iconSize?.width ?: CYLConstants.CYLTabBarItemImagePlaceholderWidth) * resources.displayMetrics.density).toInt()
    }

    /**
     * [EN] W1 of docs/Tab-Bar-Scroll.md, in px: the wider of the title (one line; the normal and the selected one, with either font)
     *      and the icon, custom view or animation. Badges do not count. Read from the item and its configuration, not from what is
     *      on screen now, so it does not change with the selection (W5).
     * [CN] docs/Tab-Bar-Scroll.md 的 W1（像素）：标题（单行；普通与选中标题、两种字体中最宽者）与图标、自定义视图或动画中较宽者。不计角标。
     *      取自 item 与其配置而非当前屏幕内容，因此不随选中状态变化（W5）。
     */
    internal fun cyl_slotContentWidth(tabBar: CYLTabBar): Int {
        val controller = tabBar.tabBarController
        val density = resources.displayMetrics.density
        var width = 0f
        val normal = item.cyl_titleFont ?: controller?.cyl_tabBarItemTitleFont
        val selected = item.cyl_selectedTitleFont ?: controller?.cyl_tabBarItemSelectedTitleFont
        val paints = mutableListOf(titleLabel.paint as Paint)
        fun paint(size: Float, typeface: Typeface) = Paint(titleLabel.paint).also {
            it.textSize = android.util.TypedValue.applyDimension(android.util.TypedValue.COMPLEX_UNIT_SP, size, resources.displayMetrics)
            it.typeface = typeface
        }
        for (font in listOfNotNull(normal, selected)) paints += paint(font.size, font.typeface ?: if (font.bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT)
        // [EN] Without a normal font the unselected title has the default look, also while the selected one shows. [CN] 没有普通字体时未选中标题为默认外观，选中时同样计入。
        if (normal == null) paints += paint(10f, Typeface.DEFAULT)
        var titles = emptyList<CharSequence>()
        if (titleLabel.visibility == View.VISIBLE) {
            titles = listOfNotNull(item.title, item.cyl_selectedTitle, titleLabel.text).filter { it.isNotEmpty() }
            for (title in titles) for (each in paints) width = maxOf(width, each.measureText(title.toString()) + titleLabel.paddingLeft + titleLabel.paddingRight)
        }
        val animated = cyl_tabBarItemAnimationView != null
        if (animated || cyl_customIconView != null || iconView.drawable != null || item.image != null || item.selectedImage != null) {
            val insets = controller?.imageInsets
            val placeholder = CYLConstants.CYLTabBarItemImagePlaceholderWidth - (insets?.top ?: 0f) - (insets?.bottom ?: 0f)
            var icon = (item.cyl_iconSize?.height ?: placeholder) * density
            // [EN] No more than is drawn: the item's height less the smallest title, which does not change with the selection (W5).
            // [CN] 不超过实际绘制尺寸：项高度减去最小标题高度（不随选中变化，W5）。
            if (controller?.adjustTabBarItemImageViewSizeDependOnSuperView != false) {
                val itemHeight = tabBar.cyl_itemsFrame.height() - (tabBar.cyl_itemEdgeInsets.top + tabBar.cyl_itemEdgeInsets.bottom) * density
                val titleHeight = if (titles.isEmpty()) 0 else paints.minOf { it.fontMetricsInt.run { bottom - top } }
                if (itemHeight > titleHeight) icon = minOf(icon, itemHeight - titleHeight)
            }
            width = maxOf(width, icon)
        }
        // [EN] The app's own views are drawn at their own size: a cover view and a replacement view. [CN] App 自己的视图按自身尺寸绘制：覆盖视图与替换视图。
        for (view in listOfNotNull(cyl_coverView, cyl_tabButtonReplacement()?.view)) {
            if (view.visibility == View.GONE) continue
            view.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
            width = maxOf(width, view.measuredWidth.toFloat())
        }
        if (animated) width = maxOf(width, (item.cyl_tabBarItemAnimationSizeValue?.width ?: 0f) * density)
        return kotlin.math.ceil(width).toInt()
    }
}

/**
 * [EN] `CYLTabBar`: lays the tab buttons out in a row, with the plus button at its slot (`plusButtonIndex`), drawn on
 *      top, centered on its slot and raised by `multiplierOfTabBarHeight`; the background and shadow line come from the
 *      controller's `cyl_tabBarBackgroundColor` / `cyl_tabBarShadowColor` or a theme.
 * [CN] `CYLTabBar`：把 Tab 按钮排成一行，PlusButton 在其 slot（`plusButtonIndex`），绘制在最上层、在 slot 上居中并按
 *      `multiplierOfTabBarHeight` 上移；背景与阴影线来自控制器的 `cyl_tabBarBackgroundColor` / `cyl_tabBarShadowColor` 或主题。
 */
class CYLTabBar(context: Context) : ViewGroup(context) {

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        com.cyl.animateditem.cyl_noteWindowBackground(this)
        // [EN] A badge shown or cleared on a tab under "More" moves its dot: one listener on the badge events, while the bar is attached.
        // [CN] 「更多」下的 Tab 显示或清除角标时，其圆点随之变化：在 TabBar 附加期间监听角标事件。
        moreBadgeEvents.forEach { name -> LifecycleCenter.addCustomCallback<Any>(name, key = moreBadgeEventKey + name) { _, _, _ -> cyl_syncMoreBadge() } }
        cyl_syncMoreBadge()
    }

    /**
     * [EN] `tabBarController`: the owner. [CN] 所属控制器。
     */
    internal var tabBarController: CYLTabBarController? = null
    fun tabBarController(): CYLTabBarController? = tabBarController

    /**
     * [EN] `context` (the plus button context). [CN] context（PlusButton 的 context）。
     */
    var context_: String? = null
    /**
     * [EN] `tabImageViewDefaultOffset`: moves every icon, in dp. [CN] 所有图标的默认偏移（dp）。
     */
    var tabImageViewDefaultOffset: Float = 0f
    /**
     * [EN] `cyl_itemEdgeInsets`: insets of every tab button. [CN] 每个 Tab 按钮的边距。
     */
    var cyl_itemEdgeInsets: CYLEdgeInsets = CYLEdgeInsets.zero
    /**
     * [EN] `didLayoutSubViewsBlock`. [CN] 布局完成回调。
     */
    var didLayoutSubViewsBlock: CYLTabBarDidLayoutSubViewsBlock? = null
    var syncsClassicStylesToAppearance = true
    /**
     * [EN] `plusButton`: the plus button of this bar, or null. [CN] 本 TabBar 的 PlusButton，没有则为 null。
     */
    var plusButton: CYLPlusButton? = null
        internal set
    /**
     * [EN] `plusButtonActive`: whether the plus button's own page is selected. [CN] PlusButton 的页面是否被选中。
     */
    var plusButtonActive: Boolean = false
        internal set
    /**
     * [EN] `tabBarButtonArray` (`cyl_subTabBarButtons`): one button per tab, in order. [CN] 每个 Tab 一个按钮，按顺序。
     */
    val tabBarButtonArray: List<CYLTabBarItemButton> get() = buttons.toList()
    /**
     * [EN] `-cyl_hasPlusChildViewController`: whether the plus button has its own page (the same as [hasPlusChildViewController]).
     * [CN] PlusButton 是否有自己的页面（与 [hasPlusChildViewController] 相同）。
     */
    fun cyl_hasPlusChildViewController(): Boolean = hasPlusChildViewController()
    /**
     * [EN] `-cyl_visibleControls`: the controls laid out in the bar, in order: the visible tabs, then "More". The plus button is
     *      not in it (see [plusButton]). [CN] TabBar 中布局的控件（按顺序）：可见的 Tab，然后是「更多」。不含 PlusButton（见 [plusButton]）。
     */
    fun cyl_visibleControls(): List<View> = slotButtons
    /**
     * [EN] `cyl_selectedControl`: the control that shows the selection now: the plus button while its page is selected, "More"
     *      while a tab under it is selected, otherwise the selected tab's button; null without a controller.
     * [CN] 当前显示选中状态的控件：PlusButton 页面被选中时为 PlusButton，「更多」下的 Tab 被选中时为「更多」，否则为选中 Tab 的按钮；没有控制器时为 null。
     */
    val cyl_selectedControl: View?
        get() {
            val controller = tabBarController ?: return null
            if (plusButtonActive) return plusButton
            val more = cyl_moreButton
            if (more != null && (controller.cyl_isMoreSelected || controller.selectedIndex >= cyl_visibleTabCount)) return more
            return buttons.getOrNull(controller.selectedIndex)
        }
    /**
     * [EN] `-cyl_selectedIndex`: the index of [cyl_selectedControl] in [cyl_visibleControls], 0 when none is selected.
     * [CN] [cyl_selectedControl] 在 [cyl_visibleControls] 中的下标，没有选中项时为 0。
     */
    fun cyl_selectedIndex(): Int = cyl_visibleControls().indexOf(cyl_selectedControl).coerceAtLeast(0)
    /**
     * [EN] `-[UIView cyl_tabbarItemsCount]`, `cyl_plusButtonIndex`, `cyl_plusButtonWidth`, `cyl_tabBarItemWidth`: the values of this bar
     *      (the iOS globals hold the latest bar's). Widths are in dp. [CN] 本 TabBar 自己的值（iOS 全局变量保存最近一个 TabBar 的值），宽度单位 dp。
     */
    val cyl_tabbarItemsCount: Int get() = slotButtons.size
    val cyl_plusButtonIndex: Int get() = plusButtonIndex()
    val cyl_plusButtonWidth: Float get() = plusButton?.let { it.width / resources.displayMetrics.density } ?: 0f
    val cyl_tabBarItemWidth: Float get() = tabBarItemWidth
    /**
     * [EN] `tabBarItemWidth`: the width of one tab, in dp. In the scrollable mode the slots differ: the mean width of the laid out
     *      slots, the plus button's included.
     * [CN] 一个 Tab 的宽度（dp）。滚动模式下各 slot 宽度不同：为已布局 slot（含 PlusButton）的平均宽度。
     */
    val tabBarItemWidth: Float get() = if (slotCount() == 0) 0f
        else if (cyl_scrollMode != CYLTabBarScrollMode.Fixed && slotWidths.isNotEmpty()) slotWidths.average().toFloat() / resources.displayMetrics.density
        else width / slotCount().toFloat() / resources.displayMetrics.density
    /**
     * [EN] The selected tint; by default the style's (blue, or the Liquid Glass accent). [CN] 选中颜色；默认使用样式的颜色（蓝色，或液态玻璃的强调色）。
     */
    @get:ColorInt @setparam:ColorInt
    var selectedTintColor: Int
        get() = customSelectedTintColor ?: styleRenderer.defaultTintColors(this).first
        set(value) { customSelectedTintColor = value; refreshSelection() }
    /**
     * [EN] The unselected tint; by default the style's (gray, or the Liquid Glass label color). [CN] 未选中颜色；默认使用样式的颜色（灰色，或液态玻璃的文字颜色）。
     */
    @get:ColorInt @setparam:ColorInt
    var unselectedTintColor: Int
        get() = customUnselectedTintColor ?: styleRenderer.defaultTintColors(this).second
        set(value) { customUnselectedTintColor = value; refreshSelection() }
    private var customSelectedTintColor: Int? = null
    private var customUnselectedTintColor: Int? = null

    // MARK: - Styles (classic, FlatDesign, Liquid Glass) 样式（经典、扁平、液态玻璃）

    /**
     * [EN] Draws and lays out the bar in the controller's `tabBarStyleType` (see `CYLTabBarStyle.kt`). [CN] 按控制器的 `tabBarStyleType` 绘制与布局 TabBar（见 `CYLTabBarStyle.kt`）。
     */
    internal var styleRenderer: CYLTabBarStyleRenderer = CYLClassicTabBarStyle
        set(value) {
            if (field === value) return
            field.onDetach(this)
            field = value
            value.onAttach(this)
            refreshSelection()
            requestLayout()
            invalidate()
        }
    /**
     * [EN] The frame of the items inside the bar, from the style. [CN] Item 在 TabBar 中的区域，由样式给出。
     */
    internal val cyl_itemsFrame = Rect()
    /**
     * [EN] The space between slots that the style chose in its last `itemsFrame` (centered items). [CN] 样式在最近一次 `itemsFrame` 中确定的 slot 间距（居中的 Item）。
     */
    internal var cyl_itemSpacing: Int = 0
    internal val cyl_touchSlop: Int get() = touchSlop

    // MARK: - CYLFlatDesignTabBar (FlatDesign style) 扁平样式

    /**
     * [EN] `CYLFlatDesignTabBar.tintColor`: the selected tint (`selectedTintColor`). [CN] 选中颜色（`selectedTintColor`）。
     */
    @get:ColorInt @setparam:ColorInt
    var tintColor: Int
        get() = selectedTintColor
        set(value) { selectedTintColor = value }
    /**
     * [EN] `barTintColor`: a color over the FlatDesign blur (default clear). [CN] 叠加在扁平样式模糊之上的颜色（默认透明）。
     */
    @get:ColorInt @setparam:ColorInt
    var barTintColor: Int = Color.TRANSPARENT
        set(value) { field = value; invalidate() }
    /**
     * [EN] `backgroundImage`: replaces the FlatDesign blur. [CN] 代替扁平样式的模糊。
     */
    var backgroundImage: android.graphics.drawable.Drawable? = null
        set(value) { field = value; invalidate() }
    /**
     * [EN] `shadowImage`: the FlatDesign top line (none by default). [CN] 扁平样式顶部的线条（默认没有）。
     */
    var shadowImage: android.graphics.drawable.Drawable? = null
        set(value) { field = value; invalidate() }
    /**
     * [EN] `standardAppearance`: the FlatDesign appearance; the selected item's own one wins. [CN] 扁平样式的外观；选中 item 自身的优先。
     */
    var standardAppearance: CYLTabBarAppearance? = null
        set(value) { field = value; refreshSelection(); requestLayout(); invalidate() }
    /**
     * [EN] `useLayoutSafeAreaInsets` / `respectsVerticalStatusBarSafeArea`: kept for the iOS API. On Android the controller's
     *      root view already keeps the items clear of the system bars and the display cutout.
     * [CN] 为与 iOS API 一致而保留。在 Android 上，控制器的根视图已让各 Item 避开系统栏与屏幕挖孔。
     */
    var useLayoutSafeAreaInsets: Boolean = true

    // MARK: - Liquid Glass surface (Android only) 液态玻璃表面（仅 Android）

    /**
     * [EN] Android only: how opaque the Liquid Glass dock's surface tint is, from 0 (clear glass, the blurred page shows
     *      fully) to 1 (a solid board). Default 0.4, the container opacity of Kyant's `LiquidBottomTabs`: a balance between
     *      the blur and a readable bar. Takes effect at once.
     * [CN] 仅 Android：液态玻璃胶囊表面着色的不透明度，0 为透明玻璃（模糊后的页面完全可见），1 为实心板。默认 0.4，即 Kyant `LiquidBottomTabs`
     *      的容器不透明度：在模糊与清晰可读的 TabBar 之间取得平衡。立即生效。
     */
    var cyl_liquidGlassSurfaceOpacity: Float = 0.4f
        set(value) { field = value.coerceIn(0f, 1f); invalidate() }
    /**
     * [EN] Android only: the color of the Liquid Glass surface tint (its alpha is ignored: `cyl_liquidGlassSurfaceOpacity`
     *      sets it); null uses `cyl_tabBarBackgroundColor`, else `#FAFAFA` (light) / `#121212` (dark).
     * [CN] 仅 Android：液态玻璃表面着色的颜色（忽略其透明度，由 `cyl_liquidGlassSurfaceOpacity` 决定）；null 时使用 `cyl_tabBarBackgroundColor`，
     *      否则为 `#FAFAFA`（浅色）/ `#121212`（深色）。
     */
    @ColorInt var cyl_liquidGlassSurfaceColor: Int? = null
        set(value) { field = value; invalidate() }
    var respectsVerticalStatusBarSafeArea: Boolean = false

    /**
     * [EN] The appearance drawn now: the selected item's, else the bar's. [CN] 当前绘制所用的外观：选中 item 的，否则为 TabBar 的。
     */
    internal fun cyl_effectiveAppearance(): CYLTabBarAppearance? {
        val selected = tabBarController?.selectedIndex ?: -1
        return buttons.getOrNull(selected)?.item?.standardAppearance ?: standardAppearance
    }

    internal fun cyl_setShadowVisible(visible: Boolean) {
        shadow.visibility = if (visible) View.VISIBLE else View.GONE
    }

    internal fun cyl_slotCount(): Int = slotCount()

    /**
     * [EN] The slot of the selected tab (the plus button's when it is active), or -1. [CN] 选中 Tab 的 slot（PlusButton 激活时为其 slot），没有则为 -1。
     */
    internal fun cyl_selectedSlot(): Int {
        val plusIndex = plusButtonIndex()
        if (plusButtonActive && plusIndex >= 0) return plusIndex
        val controller = tabBarController ?: return -1
        val index = controller.selectedIndex
        // [EN] The list of "More", or a tab under it, selects the "More" slot. [CN] 「更多」的列表或其下的 Tab 选中「更多」的 slot。
        val barIndex = when {
            cyl_moreButton != null && (controller.cyl_isMoreSelected || index >= cyl_visibleTabCount) -> cyl_visibleTabCount
            index < 0 || index >= buttons.size -> return -1
            else -> index
        }
        return if (plusIndex in 0..barIndex) barIndex + 1 else barIndex
    }

    /**
     * [EN] The tab slot nearest to `position`, skipping a plus button without a page. [CN] 离 `position` 最近的 Tab slot，跳过没有页面的 PlusButton。
     */
    internal fun cyl_nearestTabSlot(position: Float): Int {
        val plusIndex = plusButtonIndex()
        // [EN] P2, P4: the plus button takes the lens when a swipe could stop there, or while its page shows. [CN] P2、P4：滑动可停靠或其页面正在显示时，PlusButton 才接收透镜。
        val plusSelectable = plusButtonActive || (plusButton?.isEnabled == true && tabBarController?.cyl_plusButtonHasSelectablePage() == true)
        val selectable = (0 until slotCount()).filter { it != plusIndex || plusSelectable }
        return selectable.minByOrNull { abs(it - position) } ?: 0
    }

    /**
     * [EN] Selects the tab at `slot`, as a tap on it does. [CN] 选中 `slot` 处的 Tab，与点击它相同。
     */
    internal fun cyl_selectSlot(slot: Int) {
        val plusIndex = plusButtonIndex()
        if (slot == plusIndex) { plusButton?.performClick(); return }
        if (tabBarController?.cyl_closesOnly() == true) return
        val index = if (plusIndex in 0 until slot) slot - 1 else slot
        val button = slotButtons.getOrNull(index) ?: return
        val controller = tabBarController ?: return
        if (button === cyl_moreButton) { controller.cyl_moreButtonTapped(button); return }
        if (index == controller.selectedIndex && !plusButtonActive && !controller.cyl_isMoreSelected) { refreshSelection(); return }
        controller.cyl_tabButtonTapped(button)
    }
    @ColorInt var cyl_shadowColor: Int? = 0x33000000
    private val buttons = ArrayList<CYLTabBarItemButton>()

    // MARK: - More (as UIKit's moreNavigationController) 更多（对应 UIKit 的 moreNavigationController）

    /**
     * [EN] The "More" button, shown in place of the tabs that do not fit. Without a plus button, or with
     *      `keepsTabBarItemsSymmetric()` false, it takes over past the fourth tab when there are more than five (as UIKit does on iOS).
     *      With a plus button that keeps the bar symmetric (the default) and no plus page, six or more tabs show three tabs and
     *      "More", and five tabs fold too; the tabs that do not split evenly fold into "More", never a single tab, so the two sides of
     *      the bar show the same number of items. Null
     *      when every tab shows. `tabBarButtonArray` still holds a button for
     *      every tab. It shows a dot while a tab under it has a badge.
     *      With `cyl_showsAllTabs` only an odd count folds; in the scrollable mode every tab is in the row and there is no "More". On a symmetric bar a tap opens the More sheet; on any
     *      other bar its page is `CYLTabBarController.cyl_moreViewController`.
     * [CN] 「更多」按钮，代替放不下的 Tab 显示。没有 PlusButton，或 `keepsTabBarItemsSymmetric()` 返回 false 时，超过 5 个 Tab 时代替第四个之后的 Tab
     *      （与 iOS 上的 UIKit 一致）。有保持 TabBar 对称的 PlusButton（默认）且没有 PlusButton 页面时，6 个及以上的 Tab 显示三个 Tab 与「更多」，
     *      5 个 Tab 同样折叠；不能平分的 Tab 折叠进「更多」，不会只折叠一个 Tab，使 TabBar 两侧显示的项数相同。所有 Tab 都显示时为 null。
     *      有 `cyl_showsAllTabs` 时只有奇数个会折叠；滚动模式下所有 Tab 都在整行中，没有「更多」。对称栏上点击弹出「更多」面板；其他栏上其页面为 `CYLTabBarController.cyl_moreViewController`。`tabBarButtonArray`
     *      仍包含每个 Tab 的按钮。其下的 Tab 有角标时显示一个圆点。
     */
    var cyl_moreButton: CYLTabBarItemButton? = null
        private set
    /**
     * [EN] Whether the bar has a plus button that keeps it symmetric (the plus button's own answer). Only then a long press on "More" can
     *      mean anything and a host's list of "More" is held selected while it is open; without a plus button, or with false, "More" is the previous
     *      release's, unchanged.
     * [CN] TabBar 是否有保持其对称的 PlusButton（PlusButton 自己的答案）。只有这时长按「更多」才可能有意义，宿主中「更多」的列表打开期间才保持选中；
     *      没有 PlusButton 或返回 false 时，「更多」是上一个版本的，保持不变。
     */
    internal fun cyl_keepsItemsSymmetric(): Boolean = cyl_moreButton != null && plusButton?.cyl_keepsTabBarItemsSymmetric() == true

    /**
     * [EN] The colors of the tab card (docs/Tab-Card.md, "Colors"): fixed system roles, the light or the dark values by the app's mode: fill,
     *      primary text (also the check mark and the create icon), row icon, border, pressed row, and the page's background color of the veil.
     *      Only the dot follows the app: its tint color (`selectedTintColor` when the app set one, else the theme's `colorPrimary`, else
     *      `#007AFF`), never the skin or the style. Skins do not change the card. The hex values are proposals marked [I] (inferred) in
     *      docs/Tab-Card.md, to confirm on a device: icon `#616161` / `#A9A9AA`, border `#C6C6C8` / `#38383A`, fill `#FFFFFF` / `#1C1C1E`,
     *      text `#000000` / `#FFFFFF`. The veil's 76 % is an estimate ([E]), and the pressed row `rgba(120,120,128,0.20)` /
     *      `0.36` was resolved from UIKit.
     * [CN] Tab 卡片的颜色（docs/Tab-Card.md，「Colors」）：固定的系统角色，按应用的模式取浅色或深色值：填充、主要文字（也用于对勾与 create 图标）、行图标、边框、按下的行，
     *      以及蒙层所用的页面背景色。只有圆点跟随应用：它的着色（App 设置过 `selectedTintColor` 就用它，否则用主题的 `colorPrimary`，再否则 `#007AFF`），
     *      绝不跟随皮肤或样式。皮肤不会改变卡片。十六进制值是 docs/Tab-Card.md 中标记为 [I]（推断）的建议值，有待在设备上确认：图标 `#616161` / `#A9A9AA`，
     *      边框 `#C6C6C8` / `#38383A`，填充 `#FFFFFF` / `#1C1C1E`，文字 `#000000` / `#FFFFFF`。蒙层的 76 % 由图片估计（[E]），按下的行
     *      `rgba(120,120,128,0.20)` / `0.36` 取自 UIKit。
     */
    internal fun cyl_cardColors(): CYLTabCardColors {
        // [EN] The app's mode: a skin does not change the card. [CN] 取应用的模式：皮肤不改变卡片。
        val dark = CYLUserInterface.isDark(context)
        return CYLTabCardColors(
            surface = if (dark) 0xFF1C1C1E.toInt() else Color.WHITE,
            text = if (dark) Color.WHITE else Color.BLACK,
            accent = customSelectedTintColor ?: themeTint() ?: 0xFF007AFF.toInt(),
            page = if (dark) Color.BLACK else Color.WHITE,
            border = if (dark) 0xFF38383A.toInt() else 0xFFC6C6C8.toInt(),
            icon = if (dark) 0xFFA9A9AA.toInt() else 0xFF616161.toInt(),
            pressed = if (dark) 0x5C787880 else 0x33787880,
        )
    }

    /**
     * [EN] The theme's primary color (`colorPrimary` of AppCompat, else of the framework), or null when the theme has none. [CN] 主题的主色（AppCompat 的 `colorPrimary`，否则为框架的），主题没有时为 null。
     */
    private fun themeTint(): Int? {
        val value = android.util.TypedValue()
        for (attribute in intArrayOf(androidx.appcompat.R.attr.colorPrimary, android.R.attr.colorPrimary)) {
            if (context.theme.resolveAttribute(attribute, value, true) && value.type >= android.util.TypedValue.TYPE_FIRST_COLOR_INT && value.type <= android.util.TypedValue.TYPE_LAST_COLOR_INT) return value.data
        }
        return null
    }

    /**
     * [EN] How many tabs the bar shows before "More" (all of them without "More"). [CN] TabBar 在「更多」之前显示的 Tab 数（没有「更多」时为全部）。
     */
    var cyl_visibleTabCount: Int = 0
        private set
    /**
     * [EN] The buttons laid out in the bar: the visible tabs, then "More". [CN] TabBar 中布局的按钮：可见的 Tab，然后是「更多」。
     */
    private val slotButtons: List<CYLTabBarItemButton> get() = cyl_moreButton?.let { more -> buttons.take(cyl_visibleTabCount) + more } ?: buttons

    // [EN] The buttons a plus title may be aligned to: on a symmetric bar those on the bar, never a tab folded under "More", which is not laid
    //      out; else every tab's, as in the previous release. [CN] PlusButton 标题可对齐的按钮：对称栏上为栏中的按钮，绝不是折叠在「更多」下、未布局的 Tab；否则为所有 Tab 的按钮，与上一个版本相同。
    private fun cyl_titledButtons(): List<CYLTabBarItemButton> = if (cyl_keepsItemsSymmetric()) slotButtons else buttons

    /**
     * [EN] The bar button that stands for tab `index`: its own button, or "More" for a tab under it. [CN] 代表第 `index` 个 Tab 的 TabBar 按钮：其自身按钮，或其所在的「更多」。
     */
    private fun barButtonOfTab(index: Int): CYLTabBarItemButton? =
        if (cyl_moreButton != null && index >= cyl_visibleTabCount) cyl_moreButton else buttons.getOrNull(index)

    /**
     * [EN] The layout of the bar (`CYLPlusButtonLayout`): the tabs it shows, the tabs under "More" and the plus button's index, from the
     *      number of tabs, whether the plus button has a page, whether the fold is lifted (`cyl_showsAllTabs`, a scroll mode) and the
     *      plus button's `keepsTabBarItemsSymmetric()`. Every reader of the plus index and of the fold goes through here.
     * [CN] TabBar 的布局（`CYLPlusButtonLayout`）：显示的 Tab、「更多」下的 Tab 以及 PlusButton 的下标，由 Tab 数、PlusButton 是否有页面、
     *      折叠是否被取消（`cyl_showsAllTabs`、滚动模式）与 PlusButton 的 `keepsTabBarItemsSymmetric()` 得出。所有读取 PlusButton 下标与折叠的地方都经过这里。
     */
    internal fun cyl_layout(): CYLPlusButtonLayout.Result {
        val plus = plusButton
        val rule = cyl_foldRule(plus?.cyl_keepsTabBarItemsSymmetric() ?: true)
        val symmetric = rule.symmetric
        val requested = if (plus != null && !symmetric) CYLPlusButton.requestedPlusIndex(context_) else CYLPlusButton.INDEX_NOT_SET
        val result = CYLPlusButtonLayout.layout(buttons.size, plus != null, plus != null && hasPlusChildViewController(), rule.liftsTheFold, symmetric, requested)
        if (plus != null && !symmetric) CYLPlusButton.warnIfPlusIndexIsMissing(context_, requested, result.slotCount)
        return result
    }

    /**
     * [EN] Whether the limit on the tabs is lifted and whether the symmetric layout is used. Both are decided here and nowhere else
     *      (docs/Tab-Bar-Scroll.md, F1: a scroll mode lifts the limit and does not use the symmetric layout, so there is no "More"
     *      and the plus button stays at its own index).
     * [CN] 是否取消 Tab 数量限制、是否使用对称布局。两者只在此处决定（docs/Tab-Bar-Scroll.md 的 F1：滚动模式取消限制且不使用对称布局，因此没有「更多」，
     *      PlusButton 位于其自身下标）。
     */
    internal class CYLFoldRule(val liftsTheFold: Boolean, val symmetric: Boolean)

    internal fun cyl_foldRule(keepsSymmetric: Boolean): CYLFoldRule {
        val scrolls = cyl_scrollMode != CYLTabBarScrollMode.Fixed
        return CYLFoldRule(scrolls || tabBarController?.cyl_showsAllTabs == true, keepsSymmetric && !scrolls)
    }

    /**
     * [EN] Shows "More" when the layout folds tabs (see [cyl_layout]) and hides the tabs under it; without it, every tab shows again. Keeps
     *      the buttons (and their badges). When "More" goes away or its tabs change, its list goes away or reloads.
     * [CN] 布局折叠了 Tab（见 [cyl_layout]）时显示「更多」并隐藏其下的 Tab；不需要时所有 Tab 重新显示。按钮（及其角标）保持不变。
     *      「更多」消失或其下的 Tab 变化时，其列表随之关闭或重新加载。
     */
    internal fun cyl_updateMoreButton() {
        val controller = tabBarController ?: return
        val visible = cyl_layout().visibleTabs
        cyl_visibleTabCount = visible
        buttons.forEachIndexed { index, button -> button.visibility = if (index < visible) View.VISIBLE else View.GONE }
        if (visible < buttons.size) {
            if (cyl_moreButton == null) {
                val item = CYLTabBarItem(mapOf(CYLConstants.CYLTabBarItemTitle to CYLLocalization.string(context, R.string.cyl_more))).apply {
                    image = androidx.core.content.ContextCompat.getDrawable(context, R.drawable.cyl_tab_more)
                    // [EN] The library's own glyph is monochrome: a template icon, so it takes the bar's selected / unselected tint like the
                    //      icons of the tabs (with no mode it stayed black in both states). [CN] 库自带的图标是单色的：作为模板图标，与各 Tab 的图标一样
                    //      使用 TabBar 的选中 / 未选中着色（没有渲染方式时两种状态都是黑色）。
                    cyl_iconRenderingMode = CYLTabBarConfiguration.ICON_RENDERING_TEMPLATE
                }
                val more = CYLTabBarItemButton(context, item, -1)
                more.onTap = { controller.cyl_moreButtonTapped(more) }
                // [EN] A long press on the "More" of a symmetric bar opens the card of the folded tabs; on any other bar the hold does nothing, as in the previous release.
                // [CN] 对称 TabBar 上长按「更多」打开折叠 Tab 的卡片；其他 TabBar 上按住什么也不做，与上一个版本相同。
                more.onLongPress = { controller.cyl_moreButtonLongPressed(more) }
                more.longPressApplies = { cyl_keepsItemsSymmetric() }
                more.longPressDuration = controller.cyl_moreLongPressDuration()
                addView(more)
                cyl_moreButton = more
            }
        } else {
            cyl_moreButton?.let { removeView(it) }
            cyl_moreButton = null
        }
        // [EN] The list of "More" must not outlive its button, and lists the tabs under it now. [CN] 「更多」的列表不能比其按钮存活更久，并列出其下当前的 Tab。
        controller.cyl_moreDidChange(cyl_moreButton != null)
        cyl_syncLongClickable()
        refreshSelection()
        requestLayout()
        updateGlobals()
    }

    private fun cyl_syncLongClickable() {
        buttons.forEach { it.cyl_syncLongClickable() }
        cyl_moreButton?.cyl_syncLongClickable()
    }

    /**
     * [EN] The dot on "More": shown while a tab under it shows a badge, cleared otherwise. A paused badge (`cyl_hidesBadgeOfSelectedTab`
     *      on the selected tab) is hidden, so it does not count; the dot follows the next selection change (`refreshSelection`).
     * [CN] 「更多」上的圆点：其下有 Tab 显示角标时显示，否则清除。暂停的角标（`cyl_hidesBadgeOfSelectedTab` 作用于选中的 Tab）是隐藏的，
     *      因此不计入；圆点在下一次选中变化（`refreshSelection`）时跟随。
     */
    internal fun cyl_syncMoreBadge() {
        val more = cyl_moreButton ?: return
        // [EN] Only the "More" of a bar that keeps symmetric: without a plus button, or with false, it is the previous release's, unchanged. [CN] 只处理保持对称的 TabBar 的「更多」：没有 PlusButton 或返回 false 时，它是上一个版本的，保持不变。
        if (plusButton?.cyl_keepsTabBarItemsSymmetric() != true) return
        val folded = buttons.drop(cyl_visibleTabCount).any { it.cylIsShowBadge() }
        if (folded == more.cylIsShowBadge()) return
        if (folded) more.cylShowBadge() else more.cylClearBadge()
    }

    private val moreBadgeEventKey = "cyl.tabbar.more.${System.identityHashCode(this)}."
    private val moreBadgeEvents = listOf(BadgeEvents.didShow, BadgeEvents.didClear)

    /**
     * [EN] Installs the plus button's long press while the controller has a rows block or a delegate (`cyl_plusLongPressWired`) and takes
     *      it away otherwise, so without either the plus button's touch handling is the base's. Only the library's own [PlusLongPress] is ever
     *      replaced or removed, the one of this bar or of another bar that shared the plus button: the touch listener of the app stays,
     *      and runs first when the long press is installed over it. Called when the supplier or the delegate changes and after a reload;
     *      a plus button that is not in this bar is left alone.
     * [CN] 控制器有 rows block 或代理（`cyl_plusLongPressWired`）时安装 PlusButton 的长按，否则移除，因此两者都没有时 PlusButton 的触摸处理与基线相同。
     *      只有库自己的 [PlusLongPress]（本 TabBar 的，或共用该 PlusButton 的另一个 TabBar 留下的）会被替换或移除：App 自己的触摸监听器保留，
     *      并且在长按装在它之上时先执行。提供者或代理变化时、重新加载之后调用；不在本 TabBar 中的 PlusButton 不处理。
     */
    @android.annotation.SuppressLint("ClickableViewAccessibility")
    internal fun cyl_syncPlusLongPress() {
        cyl_syncLongClickable()
        val plus = plusButton ?: return
        if (plus.parent !== this) return
        val controller = tabBarController
        val current = plus.cyl_touchListener()
        val ours = current as? PlusLongPress
        if (controller != null && controller.cyl_plusLongPressWired()) {
            if (ours != null && ours.controller === controller) return
            // [EN] Another bar's long press is replaced, not wrapped: what is under it stays. [CN] 替换而非包裹另一个 TabBar 的长按：其下的监听器保留。
            plus.setOnTouchListener(PlusLongPress(plus, controller, if (ours != null) ours.next else current))
        } else if (ours != null && !(ours.touching && ours.controller === controller)) {
            plus.setOnTouchListener(ours.next)
        }
    }

    /**
     * [EN] The long press of the plus button (docs/Tab-Card.md): installed only while a rows block or a delegate is set (`cyl_plusLongPressWired`), it fires after
     *      `cyl_tabBarItemLongPressDuration` unless the finger moved past the touch slop or lifted. The lift that follows is swallowed when
     *      the controller says so (a rows block, or a list of rows from the delegate); otherwise the plus button is clicked as before. `next` is the
     *      touch listener of the app that was there first.
     * [CN] PlusButton 的长按（docs/Tab-Card.md）：只有设置了 rows block 或代理时（`cyl_plusLongPressWired`）才安装，在 `cyl_tabBarItemLongPressDuration` 之后触发，
     *      除非手指移动超过触摸容差或已抬起。随后的抬起在控制器要求时被吞掉（设置了 rows block，或代理返回了各行列表）；否则照旧点击 PlusButton。`next` 是原先就在
     *      那里的 App 的触摸监听器。
     */
    internal class PlusLongPress(
        private val plus: CYLPlusButton,
        val controller: CYLTabBarController,
        val next: View.OnTouchListener? = null,
    ) : View.OnTouchListener {
        private var downX = 0f
        private var downY = 0f
        private var fired = false
        private var swallow = false

        /**
         * [EN] A finger is on the button: this listener stays until it is gone. [CN] 手指正在按钮上：此监听器保留到手指离开。
         */
        var touching = false
            private set
        private val runnable = Runnable {
            fired = true
            swallow = controller.cyl_plusButtonLongPressed(plus)
        }

        @android.annotation.SuppressLint("ClickableViewAccessibility")
        override fun onTouch(view: View, event: MotionEvent): Boolean {
            val handledByTheApp = next?.onTouch(view, event) == true
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    touching = true
                    fired = false
                    swallow = false
                    downX = event.x
                    downY = event.y
                    if (controller.cyl_plusLongPressWired()) view.postDelayed(runnable, (controller.cyl_tabBarItemLongPressDuration * 1000).toLong())
                }
                MotionEvent.ACTION_MOVE -> {
                    val slop = android.view.ViewConfiguration.get(view.context).scaledTouchSlop
                    if (abs(event.x - downX) > slop || abs(event.y - downY) > slop) view.removeCallbacks(runnable)
                }
                MotionEvent.ACTION_UP -> {
                    view.removeCallbacks(runnable)
                    finished()
                    if (fired && swallow) {
                        view.isPressed = false
                        return true
                    }
                }
                MotionEvent.ACTION_CANCEL -> {
                    view.removeCallbacks(runnable)
                    finished()
                }
            }
            return handledByTheApp
        }

        // [EN] The touch is over: a listener whose supplier went away during it is removed now. [CN] 触摸结束：期间提供者已消失的监听器现在移除。
        private fun finished() {
            touching = false
            controller.tabBar.cyl_syncPlusLongPress()
        }
    }

    /**
     * [EN] Whether the card of a long press on "More" is open: "More" looks selected while it is. [CN] 长按「更多」的卡片是否打开：打开期间「更多」显示为选中。
     */
    internal var cyl_moreCardOpen: Boolean = false
        set(value) {
            if (field == value) return
            field = value
            refreshSelection()
        }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        moreBadgeEvents.forEach { name -> LifecycleCenter.cancelCallback(key = moreBadgeEventKey + name) }
        // [EN] A bar that leaves the window takes its card with it, at once. [CN] 离开窗口的 TabBar 会立即带走它的卡片。
        tabBarController?.cyl_dismissTabCard(animated = false)
        // [EN] And the sheet of "More", which hangs in the activity's window and would otherwise stay over the app.
        // [CN] 「更多」面板挂在 Activity 的窗口上，否则会留在 App 之上，因此一并带走。
        tabBarController?.cyl_discardMoreSheet()
    }

    private val shadow = View(context)

    // MARK: - Indicator and scroll mode (Android only, adapted from QMUITabSegment) 指示器与滚动模式（仅 Android，改编自 QMUITabSegment）

    /**
     * [EN] Android only: the selection indicator (`CYLTabBarIndicator`), or null (default, as on iOS). [CN] 仅 Android：选中指示条（`CYLTabBarIndicator`），默认 null（与 iOS 一致）。
     */
    var cyl_indicator: CYLTabBarIndicator? = null
        set(value) { field = value; indicatorIndex = -1; layoutIndicator(animated = false); invalidate() }
    /**
     * [EN] Android only: the duration of the indicator's move to a newly selected tab, in seconds (default 0.2). [CN] 仅 Android：指示条移动到新选中 Tab 的时长（秒，默认 0.2）。
     */
    var cyl_indicatorAnimationDuration: Double = 0.2
    /**
     * [EN] Android only: `Fixed` (default) or `Scrollable` (`CYLTabBarScrollMode`). [CN] 仅 Android：`Fixed`（默认）或 `Scrollable`（`CYLTabBarScrollMode`）。
     */
    var cyl_scrollMode: CYLTabBarScrollMode = CYLTabBarScrollMode.Fixed
        set(value) {
            if (field == value) return
            cyl_stopScrolling()
            field = value
            scrollTo(0, 0)
            cyl_updateMoreButton()
            requestLayout()
            tabBarController?.cyl_refreshTabOrder()
        }
    /**
     * [EN] Android only: the room added to each tab's content in the scrollable mode, in dp (default 24). [CN] 仅 Android：滚动模式下每个 Tab 内容之外的空间（dp，默认 24）。
     */
    var cyl_itemSpaceInScrollMode: Float = 24f
        set(value) { field = value; requestLayout() }
    /**
     * [EN] Android only (QMUI's space weight): the width weight of each tab in the fixed mode, in tab order, e.g.
     *      `listOf(1f, 2f, 1f)` makes the second tab twice as wide. A missing, zero or invalid weight counts as 1; the plus
     *      button keeps an equal share. Null (default): equal tabs, as on iOS.
     * [CN] 仅 Android（QMUI 的按权重分配宽度）：固定模式下每个 Tab 的宽度权重，按 Tab 顺序，例如 `listOf(1f, 2f, 1f)` 让第二个 Tab 宽一倍。缺少、为 0 或
     *      无效的权重按 1 计；PlusButton 保持等分宽度。null（默认）：等宽，与 iOS 一致。
     */
    var cyl_itemWidthWeights: List<Float>? = null
        set(value) { field = value; requestLayout() }
    private var slotWidths = IntArray(0)

    /**
     * [EN] The system navigation bar's height (px), as iOS's bottom safe area: the bar grows by it, its background reaches
     *      the screen's bottom edge, and the items stay in the top `tabBarHeight`. Set by the controller from the window
     *      insets (edge-to-edge, forced from Android 15); 0 when the window is not edge-to-edge.
     * [CN] 系统导航栏的高度（px），对应 iOS 的底部安全区：TabBar 增高该值，背景延伸到屏幕底边，各 Item 仍位于顶部的 `tabBarHeight` 内。
     *      由控制器根据窗口 insets 设置（edge-to-edge，Android 15 起强制）；窗口不是 edge-to-edge 时为 0。
     */
    internal var cyl_safeAreaBottom: Int = 0
        set(value) {
            if (field == value) return
            field = value
            requestLayout()
        }

    /**
     * [EN] The height of the items' area: the bar without the bottom safe area. [CN] Item 区域的高度：不含底部安全区的 TabBar 高度。
     */
    private val itemsHeight: Int get() = cyl_itemsFrame.height().takeIf { it > 0 } ?: (height - cyl_safeAreaBottom)
    private var contentWidth = 0
    private var indicatorIndex = -1
    private var indicatorAnimator: android.animation.ValueAnimator? = null
    private val scroller = android.widget.OverScroller(context)
    private var velocityTracker: android.view.VelocityTracker? = null
    private val touchSlop = android.view.ViewConfiguration.get(context).scaledTouchSlop
    private var dragStartX = 0f
    private var lastDragX = 0f
    private var dragging = false
    private val rowWidth: Int get() = cyl_itemsFrame.width().takeIf { it > 0 } ?: width
    // [EN] How much wider the row is than the bar; only the scrollable mode scrolls. [CN] 整行比 TabBar 宽出的部分；只有滚动模式会滚动。
    private val overflow: Int get() = if (cyl_scrollMode == CYLTabBarScrollMode.Fixed) 0 else maxOf(0, contentWidth - rowWidth)
    // [EN] The row starts at its start: right to left the tabs beyond the edge are on the left. [CN] 整行从起始端开始：从右到左时超出部分在左侧。
    private val minScrollX: Int get() = if (cyl_isRightToLeftLayout) -overflow else 0
    private val maxScrollX: Int get() = if (cyl_isRightToLeftLayout) 0 else overflow

    /**
     * [EN] The row is wider than the bar and scrolls. [CN] 整行比 TabBar 宽并可滚动。
     */
    internal val cyl_rowScrolls: Boolean get() = overflow > 0

    /**
     * [EN] A finger or a fling is moving the row. [CN] 手指或惯性正在移动整行。
     */
    internal val cyl_isScrolling: Boolean get() = dragging || scrollRunning

    /**
     * [EN] Told on every move of the row, with `settled` true once it stands still. [CN] 整行每次移动时通知；静止后 `settled` 为 true。
     */
    internal var cyl_scrollListener: ((settled: Boolean) -> Unit)? = null

    private var scrollRunning = false
    private var flinging = false
    private var routedStartX = 0f
    private var routedDragging = false
    private var outsideRow = false
    private var shownSelection: Any? = null
    private var placement: List<Any?>? = null
    private var pendingReveal = false
    private var pendingJump = false
    // [EN] The running scroll is the move to a selection (S1); a finger on the plus button holds that move. [CN] 正在进行的是移向选中项的滚动（S1）；按在 PlusButton 上的手指使其暂停。
    private var revealing = false
    private var heldForPlus = false
    private var titleAlignedPlusLabel: TextView? = null

    // MARK: - UITabBar (CYLBarBackground) 背景

    /**
     * [EN] `cyl_shadowImageView`: the shadow line at the top of the bar (`cyl_tabBarShadowColor`). [CN] TabBar 顶部的阴影线。
     */
    val cyl_shadowImageView: View get() = shadow
    /**
     * [EN] `cyl_backgroundView`: a full-size view behind the tabs, for a background color, image or drawable. [CN] Tab 后面的全尺寸视图，用于背景颜色、图片或 drawable。
     */
    val cyl_backgroundView: View get() = backgroundViewLazy.value
    private val backgroundViewLazy = lazy { View(context).also { addView(it, 0) } }
    /**
     * [EN] [cyl_backgroundView] if it was made already, else null: the finder `cyl_tabBackgroundView` must not add a view to the bar. [CN] 已创建的 [cyl_backgroundView]，否则为 null：查找方法 `cyl_tabBackgroundView` 不能向 TabBar 添加视图。
     */
    internal val cyl_createdBackgroundView: View? get() = if (backgroundViewLazy.isInitialized()) backgroundViewLazy.value else null
    private var effectView: View? = null
    /**
     * [EN] `cyl_effectViews`: the effect views behind the tabs (the blur of `cyl_backgroundEffect`). [CN] Tab 后面的效果视图（`cyl_backgroundEffect` 的模糊）。
     */
    val cyl_effectViews: List<View> get() = listOfNotNull(effectView)
    /**
     * [EN] `cyl_effectView`: the first effect view, or null. [CN] 第一个效果视图，没有时为 null。
     */
    val cyl_effectView: View? get() = effectView
    /**
     * [EN] `cyl_backgroundEffect`: an effect drawn behind the tabs: a `RenderEffect` (Android 12+, e.g. a blur of
     *      `cyl_backgroundView`'s drawable), applied to an effect view; null removes it. A `CYLThemeEffect` follows the theme.
     * [CN] 绘制在 Tab 后面的效果：`RenderEffect`（Android 12+，例如对 `cyl_backgroundView` drawable 的模糊），应用到效果视图；null 移除。
     *      `CYLThemeEffect` 会跟随主题。
     */
    var cyl_backgroundEffect: Any? = null
        set(value) {
            field = value
            if (value == null) {
                effectView?.let { removeView(it) }
                effectView = null
                return
            }
            val view = effectView ?: View(context).also { effectView = it; addView(it, if (indexOfChild(cyl_backgroundView) >= 0) 1 else 0) }
            view.background = cyl_backgroundView.background?.constantState?.newDrawable()?.mutate() ?: background?.constantState?.newDrawable()?.mutate()
            val effect = (value as? CYLThemeEffect)?.cyl_rawEffect ?: value
            if (value is CYLThemeEffect) view.cyl_setThemeEffect(value)
            else if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) view.setRenderEffect(effect as? android.graphics.RenderEffect)
            applyEffectForeground()
        }
    /**
     * [EN] `cyl_effectForegroundColor`: a color laid over the effect view (a tint of the blur). [CN] 叠加在效果视图上的颜色（模糊的着色）。
     */
    @ColorInt var cyl_effectForegroundColor: Int? = null
        set(value) { field = value; applyEffectForeground() }

    private fun applyEffectForeground() {
        val view = effectView ?: return
        view.foreground = cyl_effectForegroundColor?.let { android.graphics.drawable.ColorDrawable(it) }
    }

    init {
        setBackgroundColor(0xFFF9F9F9.toInt())
        addView(shadow)
        isClickable = true
        // [EN] The plus button rises above the bar and must not be cut (iOS: the tab bar does not clip); the root view
        //      (`CYLTabBarControllerView`) does not clip either and sends touches on the raised part to it (#91).
        // [CN] PlusButton 凸出 TabBar 上方，不能被裁剪（iOS：TabBar 不裁剪子视图）；根视图（`CYLTabBarControllerView`）同样不裁剪，
        //      并把凸起部分上的触摸交给 PlusButton（#91）。
        clipChildren = false
        clipToPadding = false
    }

    /**
     * [EN] `-hasPlusButton`. [CN] 是否有 PlusButton。
     */
    fun hasPlusButton(): Boolean = plusButton != null

    /**
     * [EN] `-hasPlusChildViewController`. [CN] PlusButton 是否有子页面。
     */
    fun hasPlusChildViewController(): Boolean = CYLPlusButton.hasPlusChildViewControllerForTabBarContext(context_)

    /**
     * [EN] `-plusButtonIndex`: the slot of the plus button among the tabs, or -1: the number of items on its left, "More" counted. An output of
     *      [cyl_layout], never computed from all tabs. [CN] PlusButton 在 Tab 中的 slot 下标，没有则为 -1：其左侧的项数（含「更多」）。
     *      是 [cyl_layout] 的输出，从不由全部 Tab 计算。
     */
    fun plusButtonIndex(): Int = if (plusButton == null) -1 else cyl_layout().plusIndex

    /**
     * [EN] `-isPlusButtonLayoutCentered`. [CN] PlusButton 是否居中布局。
     */
    fun isPlusButtonLayoutCentered(): Boolean = plusButton?.isLayoutCentered() ?: false

    private fun slotCount(): Int = slotButtons.size + (if (plusButton != null) 1 else 0)

    /**
     * [EN] P3 of docs/Tab-Bar-Scroll.md: the stops of a swipe in the bar's order, the tabs under "More" in its place; "More" is
     *      no stop. `tabs` is the number of tabs.
     * [CN] docs/Tab-Bar-Scroll.md 的 P3：按 TabBar 顺序排列的滑动停靠点，「更多」下的 Tab 位于其位置；「更多」本身不是停靠点。`tabs` 为 Tab 数。
     */
    internal fun cyl_swipeOrder(tabs: Int): List<Int> {
        val plusIndex = plusButtonIndex()
        val onBar = slotButtons
        var button = 0
        val order = mutableListOf<Int>()
        for (slot in 0 until slotCount()) {
            if (slot == plusIndex) {
                order += CYLTabBarScrollLayout.PLUS_STOP
                continue
            }
            val next = onBar.getOrNull(button++) ?: continue
            if (next === cyl_moreButton) order += cyl_visibleTabCount until tabs else order += next.index
        }
        return order
    }

    // MARK: - A tab bar used on its own (CYLFlatDesignTabBar) 单独使用的 TabBar

    /**
     * [EN] `CYLFlatDesignTabBar.delegate`: told about taps while the bar is used on its own (`items`). [CN] 单独使用（`items`）时接收点击的代理。
     */
    var delegate: CYLFlatDesignTabBarDelegate? = null

    /**
     * [EN] `CYLFlatDesignTabBar.items`: the items of a bar used on its own, without a `CYLTabBarController` (the chrome of a
     *      page, such as the back, forward and new page buttons of a browser). The bar is drawn in the FlatDesign style. A tap
     *      on an enabled item runs its `cyl_tapBlock`, or, without one, selects it and tells `delegate`. A disabled item
     *      (`CYLTabBarItem.isEnabled`) ignores taps. Ignored while a controller owns the bar: the controller's tabs are its items.
     * [CN] 单独使用（不带 `CYLTabBarController`）的 TabBar 的 item，例如浏览器页面的后退、前进、新建页面按钮。以扁平样式绘制。点击可用的
     *      item：有 `cyl_tapBlock` 时执行它；没有时选中该 item 并通知 `delegate`。不可用的 item（`CYLTabBarItem.isEnabled`）忽略点击。
     *      由控制器持有时忽略：此时控制器的 Tab 即是它的 item。
     */
    var items: List<CYLTabBarItem> = emptyList()
        set(value) {
            if (tabBarController != null) return
            field = value
            cyl_reloadStandaloneButtons()
        }

    /**
     * [EN] `CYLFlatDesignTabBar.selectedItem`: the item the user tapped last that has no `cyl_tapBlock`, of a bar used on its own; null: none. [CN] 单独使用的 TabBar 中，用户最近点击的没有 `cyl_tapBlock` 的 item；null 表示没有。
     */
    var selectedItem: CYLTabBarItem? = null
        private set

    private fun cyl_reloadStandaloneButtons() {
        for (button in buttons) removeView(button)
        buttons.clear()
        if (styleRenderer !is CYLFlatDesignTabBarStyle) styleRenderer = CYLFlatDesignTabBarStyle()
        items.forEachIndexed { index, item ->
            val button = CYLTabBarItemButton(context, item, index)
            button.onTap = { cyl_standaloneTapped(button) }
            addView(button)
            buttons.add(button)
        }
        if (selectedItem !in items) selectedItem = null
        refreshSelection()
        requestLayout()
    }

    private fun cyl_standaloneTapped(button: CYLTabBarItemButton) {
        val item = button.item
        if (!item.isEnabled) return
        val tapBlock = item.cyl_tapBlock
        if (tapBlock != null) {
            tapBlock(item)
            return
        }
        selectedItem = item
        refreshSelection()
        delegate?.tabBar_didSelectItem(this, item)
    }

    /**
     * [EN] While the controller rebuilds tabs that moved: the old place of each new button, or -1.
     * [CN] 控制器重建移动过的 Tab 时：每个新按钮对应的旧位置，-1 表示没有。
     */
    internal var cyl_previousPlaces: IntArray? = null

    /**
     * [EN] `-cyl_reloadTabButtons`: builds the buttons again from the controller's items. [CN] 根据控制器的 item 重新创建按钮。
     */
    @android.annotation.SuppressLint("ClickableViewAccessibility")
    fun cyl_reloadTabButtons() {
        val controller = tabBarController ?: return
        // [EN] A cover belongs to its tab, not to one button view: it moves to the rebuilt button, as iOS puts it back. [CN] 封面属于 Tab 而非某个按钮视图：随重建移到新按钮上，与 iOS 放回封面一致。
        val covers = buttons.map { button -> button.cyl_coverView.also { button.cyl_coverView = null } }
        val replacements = buttons.map { button -> button.cyl_tabButtonReplacement()?.also { button.cyl_detachTabButtonReplacement() } }
        val plusReplacement = plusButton?.cyl_tabButtonReplacement()?.also { plusButton?.cyl_detachTabButtonReplacement() }
        val oldButtons = buttons.toList()
        val oldPlus = plusButton
        for (button in buttons) removeView(button)
        buttons.clear()
        plusButton?.let { removeView(it) }
        plusButton = null
        controller.tabBarItems.forEachIndexed { index, item ->
            val button = CYLTabBarItemButton(context, item, index)
            button.doubleTapInterval = controller.cyl_tabBarItemDoubleTapInterval
            button.longPressDuration = controller.cyl_tabBarItemLongPressDuration
            button.onTap = { if (!controller.cyl_closesOnly()) controller.cyl_tabButtonTapped(button) }
            button.onDoubleTap = { controller.cyl_tabButtonDoubleTapped(button) }
            button.onLongPress = { controller.cyl_tabButtonLongPressed(button) }
            button.longPressApplies = { controller.cyl_hasLongPressListener() || controller.cyl_card.isShowing }
            // [EN] Only rows or a card take the lift: callbacks alone leave the slide after a hold a swipe, as in the previous release.
            // [CN] 只有各行或卡片会接管抬起：仅有回调时，按住后的滑动仍是滑动，与上一个版本相同。
            button.longPressSwallows = { controller.cyl_itemsForLongPressControlBlock != null || controller.cyl_card.isShowing }
            button.onSwipe = { toLeft -> if (!controller.cyl_closesOnly()) controller.cyl_tabButtonSwiped(button, toLeft) }
            addView(button)
            buttons.add(button)
        }
        val plus = CYLPlusButton.plusButtonForTabBarContext(context_, context)
        if (plus != null) {
            (plus.parent as? ViewGroup)?.removeView(plus)
            plus.setOnClickListener { if (tabBarController?.cyl_closesOnly() != true) plus.plusChildViewControllerButtonClicked() }
            addView(plus)
            plusButton = plus
            cyl_syncPlusLongPress()
        }
        cyl_moreButton?.let { removeView(it) }
        cyl_moreButton = null
        cyl_updateMoreButton()
        // [EN] A moved tab keeps its item: what the app put on its button follows it. New items: by position.
        // [CN] 移动的 Tab 保留其 item：App 放在按钮上的内容随之移动。新的 item 按位置对应。
        buttons.forEachIndexed { index, button ->
            val old = cyl_previousPlaces?.getOrNull(index) ?: oldButtons.indexOfFirst { it.item === button.item }.takeIf { it >= 0 } ?: index
            covers.getOrNull(old)?.let { button.cyl_coverView = it }
            replacements.getOrNull(old)?.let { button.cyl_attachTabButtonReplacement(it) }
        }
        if (plusReplacement != null) plusButton?.cyl_attachTabButtonReplacement(plusReplacement)
        cyl_carryBadgesOver(oldButtons, oldPlus)
        // [EN] "More" is a new button and the carried badges are on new buttons now: its dot is worked out again. [CN] 「更多」是新按钮，转移过来的角标也在新按钮上：重新计算其圆点。
        cyl_syncMoreBadge()
        // [EN] The list of "More" shows the badges of the new buttons: it reloads once more, now that they carry the badges (the reload in `cyl_updateMoreButton` ran on buttons without them).
        // [CN] 「更多」的列表显示新按钮上的角标：角标转移完成后再重新加载一次（`cyl_updateMoreButton` 中的重新加载发生在按钮还没有角标时）。
        tabBarController?.cyl_moreDidChange(cyl_moreButton != null)
    }

    /**
     * [EN] A rebuilt tab keeps its badge (a skin, an update of one tab and a reload make new buttons): the badge moves to the new button of the same tab, found by
     *      its `CYLTabBarItemIdentifier`, else by its index while the tabs are as many as before. The plus button, if it is a new view, takes its badge over too.
     *      iOS updates the items in place, so a badge never goes anywhere (#601).
     * [CN] 重建的 Tab 保留其角标（换肤、更新单个 Tab 与重新加载都会创建新的按钮）：角标移到同一 Tab 的新按钮上，先按 `CYLTabBarItemIdentifier` 查找，否则在
     *      Tab 数量与之前相同时按下标。PlusButton 若是新视图也接手其角标。iOS 原地更新 item，角标不会丢失（#601）。
     */
    private fun cyl_carryBadgesOver(oldButtons: List<CYLTabBarItemButton>, oldPlus: View?) {
        val byIdentifier = oldButtons.filter { it.item.cyl_tabBarItemIdentifier != null }.associateBy { it.item.cyl_tabBarItemIdentifier }
        buttons.forEachIndexed { index, button ->
            val identifier = button.item.cyl_tabBarItemIdentifier
            val places = cyl_previousPlaces
            val old = (if (identifier != null) byIdentifier[identifier] else null)
                ?: (if (places != null) oldButtons.getOrNull(places.getOrNull(index) ?: -1) else oldButtons.takeIf { it.size == buttons.size }?.getOrNull(index))
                ?: return@forEachIndexed
            if (old === button) return@forEachIndexed
            CYLConfigurationBadges.carryAppliedKeys(old, button)
            // [EN] Before the badge moves: setting the attributes of a button without a `badgeValue` clears the badge it shows. [CN] 在移动角标之前：给没有 `badgeValue` 的按钮设置属性会清除其角标。
            old.badgeAttributes?.let { button.badgeAttributes = it }
            val value = old.badgeValue
            if (value != null) {
                button.badgeValue = value
            } else {
                old.cylMoveBadgeTo(button)
                if (old.isShowingBadge) old.badgeAnchorView.cylMoveBadgeTo(button.badgeAnchorView)
            }
        }
        val plus = plusButton
        if (oldPlus != null && plus != null && plus !== oldPlus) {
            CYLConfigurationBadges.carryAppliedKeys(oldPlus, plus)
            oldPlus.cylMoveBadgeTo(plus)
        }
    }

    /**
     * [EN] Dark Mode changed: every tab's animation swaps to the current style (#442). [CN] 深色模式变化：每个 Tab 的动画切换为当前风格（#442）。
     */
    override fun onConfigurationChanged(newConfig: android.content.res.Configuration?) {
        super.onConfigurationChanged(newConfig)
        cyl_reloadAnimationsForStyle()
        // [EN] A manager that follows Dark Mode (`identifierForTrait`, e.g. a dark skin of a configuration) switches now, as iOS does. [CN] 跟随深色模式的管理器（`identifierForTrait`，例如配置中的深色皮肤）立即切换，与 iOS 一致。
        newConfig?.let { configuration -> tabBarController?.cyl_themeManager?.takeIf { it.identifierForTrait != null }?.updateThemeForTraitCollection(configuration) }
        // [EN] A live light / dark switch (the app handles `uiMode` itself, as a Flutter or React Native host does): the style's mode-dependent colors are
        //      resolved again (the bar background, the default tints that every tab's title and icon color follow) and the bar is repainted. Without it the bar kept the
        //      old mode's background under the new mode's icon colors (near-white icons on a light bar).
        // [CN] 运行中切换浅色 / 深色（App 自己处理 `uiMode`，如 Flutter 或 React Native 宿主）：重新解析样式随模式变化的颜色（TabBar 背景、各 Tab 标题与图标颜色所用的
        //      默认着色），并重绘 TabBar。否则 TabBar 会在新模式的图标颜色下保留旧模式的背景（浅色 TabBar 上近乎白色的图标）。
        cyl_repaintForStyle()
    }

    private fun cyl_reloadAnimationsForStyle() {
        for (button in buttons) button.cyl_reloadTabBarItemAnimationViewForCurrentStyle()
        plusButton?.cyl_reloadTabBarItemAnimationViewForCurrentStyle()
    }

    private fun cyl_repaintForStyle() {
        tabBarController?.let { controller ->
            styleRenderer.applyBackgroundColor(this, controller.cyl_tabBarBackgroundColor)
            refreshSelection()
        }
        invalidate()
    }

    /**
     * [EN] A skin changed the bar's interface style: its views resolve their colors again, as after a light / dark switch. It does
     *      not run `onConfigurationChanged`, which also lets the system theme choose the skin and would undo the app's choice.
     * [CN] 皮肤改变了 TabBar 的界面样式：各视图像切换浅色 / 深色后一样重新解析颜色。不调用 `onConfigurationChanged`，因为它还会按系统主题选择皮肤，
     *      从而撤销应用的选择。
     */
    internal fun cyl_refreshForStyle() {
        cyl_reloadAnimationsForStyle()
        for (index in 0 until childCount) getChildAt(index).dispatchConfigurationChanged(resources.configuration)
        cyl_repaintForStyle()
    }

    /**
     * [EN] The iOS globals `CYLTabbarItemsCount`, `CYLPlusButtonIndex`, `CYLPlusButtonWidth`, `CYLTabBarItemWidth`, `CYLTabBarHeight`: the latest tab bar's values. [CN] iOS 的全局变量：最近布局的 TabBar 的值。
     */
    private var postedItemWidth = -1f
    private fun updateGlobals() {
        CYLTabbarItemsCount = slotButtons.size
        CYLPlusButtonIndex = plusButtonIndex()
        CYLPlusButtonWidth = plusButton?.let { it.width / resources.displayMetrics.density } ?: 0f
        CYLTabBarItemWidth = tabBarItemWidth
        if (postedItemWidth != tabBarItemWidth) {
            postedItemWidth = tabBarItemWidth
            CYLNotificationCenter.post(CYLConstants.CYLTabBarItemWidthDidChangeNotification, this)
        }
        CYLTabBarHeight = height / resources.displayMetrics.density
    }

    internal fun refreshSelection() {
        val controller = tabBarController ?: run {
            // [EN] A bar used on its own (`items`): the selected item is `selectedItem`. [CN] 单独使用的 TabBar（`items`）：选中的 item 是 `selectedItem`。
            buttons.forEach { button -> button.apply(button.item === selectedItem, this) }
            cyl_noteSelection()
            invalidate()
            return
        }
        val moreSelected = controller.cyl_isMoreSelected
        buttons.forEachIndexed { index, button -> button.apply(index == controller.selectedIndex && !plusButtonActive && !moreSelected, this) }
        // [EN] "More" is selected while its list or a tab under it shows. [CN] 显示其列表或其下的 Tab 时，「更多」为选中状态。
        cyl_moreButton?.apply(cyl_moreCardOpen || (!plusButtonActive && (moreSelected || controller.selectedIndex >= cyl_visibleTabCount)), this)
        plusButton?.let { refreshPlusButtonTitle(it, controller) }
        cyl_syncMoreBadge()
        shadow.setBackgroundColor(cyl_shadowColor ?: Color.TRANSPARENT)
        layoutIndicator(animated = true)
        cyl_noteSelection()
        styleRenderer.onSelectionChanged(this, animated = true)
        invalidate()
    }

    /**
     * [EN] The plus button's selection and title colors, after a selection change. [CN] 选中状态变化后，PlusButton 的选中状态与标题颜色。
     */
    private fun refreshPlusButtonTitle(plus: CYLPlusButton, controller: CYLTabBarController) {
        plus.isSelected = plusButtonActive
        if (plus.cyl_alignsTitleWithTabBarItemTitles()) {
            alignPlusButtonTitle(plus, controller)
        } else {
            plus.titleLabel.setTextColor(if (plusButtonActive) selectedPlusTitleColor(plus, controller) else unselectedTintColor)
        }
    }

    /**
     * [EN] The title color of a selected plus button: its own, else the selected tab title color, else the tint.
     * [CN] 选中的 PlusButton 的标题颜色：自己的颜色，否则为选中 Tab 标题颜色，否则为着色。
     */
    private fun selectedPlusTitleColor(plus: CYLPlusButton, controller: CYLTabBarController): Int =
        plus.cyl_selectedTitleColor ?: controller.cyl_tabBarItemSelectedTitleColor ?: selectedTintColor

    /**
     * [EN] The tab titles' colors and font for an aligned plus button title; while the plus button is selected, its own
     *      selected color wins over the tab's.
     * [CN] 对齐的 PlusButton 标题使用 Tab 标题的颜色与字体；PlusButton 选中时，它自己的选中颜色优先于 Tab 的颜色。
     */
    private fun alignPlusButtonTitle(plus: CYLPlusButton, controller: CYLTabBarController) {
        // [EN] Liquid Glass: unselected in the system color, as the tab titles. [CN] 液态玻璃：未选中时与 Tab 标题一样使用系统颜色。
        val normalColor = if (styleRenderer is CYLLiquidGlassTabBarStyle) unselectedTintColor
                          else controller.cyl_tabBarItemTitleColor ?: unselectedTintColor
        // [EN] The color is set even when no tab shows a title to take the font from. [CN] 即使没有显示标题的 Tab 可提供字体，也设置颜色。
        plus.titleLabel.setTextColor(if (plusButtonActive) selectedPlusTitleColor(plus, controller) else normalColor)
        val reference = cyl_titledButtons().firstOrNull { it.titleLabel.text.isNotEmpty() && it.titleLabel.visibility == View.VISIBLE } ?: return
        plus.titleLabel.typeface = reference.titleLabel.typeface
        plus.titleLabel.setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX, reference.titleLabel.textSize)
    }

    private fun indicatorTarget(): Int = when {
        plusButtonActive -> -1
        tabBarController?.cyl_isMoreSelected == true -> cyl_visibleTabCount
        else -> tabBarController?.selectedIndex ?: -1
    }

    /**
     * [EN] `layoutIndicator`: puts the indicator on the selected tab, moving it there when `animated`. [CN] 把指示条放到选中 Tab 上，`animated` 时移动过去。
     */
    private fun layoutIndicator(animated: Boolean) {
        val indicator = cyl_indicator ?: return
        val target = indicatorTarget()
        val targetButton = barButtonOfTab(target)
        if (targetButton == null || targetButton.width == 0) {
            if (target < 0) indicator.hide()
            indicatorIndex = if (targetButton == null) -1 else indicatorIndex
            invalidate()
            return
        }
        val previous = barButtonOfTab(indicatorIndex)
        indicatorAnimator?.cancel()
        if (animated && previous != null && previous !== targetButton && cyl_indicatorAnimationDuration > 0) {
            indicatorAnimator = android.animation.ValueAnimator.ofFloat(0f, 1f).apply {
                duration = (cyl_indicatorAnimationDuration * 1000).toLong()
                addUpdateListener { layoutIndicatorInTransition(previous, targetButton, it.animatedValue as Float) }
                addListener(object : android.animation.AnimatorListenerAdapter() {
                    override fun onAnimationEnd(animation: android.animation.Animator) { if (indicatorAnimator === animation) indicatorAnimator = null }
                })
                start()
            }
        } else {
            layoutIndicatorInTransition(targetButton, targetButton, 1f)
        }
        indicatorIndex = target
    }

    private fun indicatorLeft(button: CYLTabBarItemButton, follows: Boolean): Int =
        if (follows) button.left + (button.width - minOf(button.width, button.cyl_contentWidth())) / 2 else button.left

    private fun indicatorWidth(button: CYLTabBarItemButton, follows: Boolean): Int = if (follows) minOf(button.width, button.cyl_contentWidth()) else button.width

    /**
     * [EN] `layoutIndicatorInTransition`: between two tabs, position, width and color blended by `fraction`. [CN] 在两个 Tab 之间，按 `fraction` 渐变位置、宽度与颜色。
     */
    private fun layoutIndicatorInTransition(from: CYLTabBarItemButton, to: CYLTabBarItemButton, fraction: Float) {
        val indicator = cyl_indicator ?: return
        val follows = indicator.widthFollowsContent
        val left = indicatorLeft(from, follows) + ((indicatorLeft(to, follows) - indicatorLeft(from, follows)) * fraction).toInt()
        val width = indicatorWidth(from, follows) + ((indicatorWidth(to, follows) - indicatorWidth(from, follows)) * fraction).toInt()
        indicator.update(left, width, CYLTabBarIndicator.blend(from.titleColor(true, this), to.titleColor(true, this), fraction))
        invalidate()
    }

    /**
     * [EN] Android only, QMUI `updateIndicatorPosition`: for a pager of the app, places the indicator (and blends the two
     *      titles) between tab `index` and its neighbor: `offsetPercent` in (0, 1] moves towards `index + 1`, in [-1, 0)
     *      towards `index - 1`; 0 puts it back on `index`. `CYLTabBarController.cyl_swipesBetweenPages` calls it itself.
     * [CN] 仅 Android，QMUI 的 `updateIndicatorPosition`：供 App 自己的翻页控件使用，把指示条放在第 `index` 个 Tab 与相邻 Tab 之间（并渐变两个标题）：
     *      `offsetPercent` 在 (0, 1] 时移向 `index + 1`，在 [-1, 0) 时移向 `index - 1`；0 时回到 `index`。
     *      `CYLTabBarController.cyl_swipesBetweenPages` 会自行调用。
     */
    fun cyl_updateIndicatorPosition(index: Int, offsetPercent: Float) =
        cyl_blendIndicator(index, if (offsetPercent < 0) index - 1 else index + 1, offsetPercent)

    /**
     * [EN] As `cyl_updateIndicatorPosition`, towards tab `target`, which a swipe over a disabled tab brings in. [CN] 同 `cyl_updateIndicatorPosition`，目标为第 `target` 个 Tab（越过禁用 Tab 的滑动带入的 Tab）。
     */
    internal fun cyl_blendIndicator(index: Int, target: Int, offsetPercent: Float) {
        // [EN] The plus button is a stop of a swipe but has no tab look: only the tab on the other side blends.
        // [CN] PlusButton 是滑动的停靠点但没有 Tab 外观：只有另一侧的 Tab 渐变。
        val from = if (index == CYLTabBarScrollLayout.PLUS_STOP) null else barButtonOfTab(index) ?: return
        indicatorAnimator?.cancel()
        if (offsetPercent == 0f) {
            refreshSelection()
            return
        }
        val to = if (target == CYLTabBarScrollLayout.PLUS_STOP) null else barButtonOfTab(target) ?: return
        val fraction = kotlin.math.abs(offsetPercent).coerceAtMost(1f)
        from?.cyl_setSelectionFraction(1 - fraction, this)
        to?.cyl_setSelectionFraction(fraction, this)
        if (from != null && to != null) layoutIndicatorInTransition(from, to, fraction)
    }

    // MARK: - Scrolling (docs/Tab-Bar-Scroll.md) 滚动

    // [EN] The slot that shows the selection, or -1. [CN] 显示选中状态的 slot，没有时为 -1。
    private fun cyl_shownSlot(): Int {
        if (tabBarController != null) return cyl_selectedSlot()
        return buttons.indexOfFirst { it.item === selectedItem }
    }

    /**
     * [EN] S1: only another selection (a tab, "More", the plus button's page) moves the row; a badge, a colour or a theme does
     *      not (S2).
     * [CN] S1：只有选中项改变（Tab、「更多」、PlusButton 页面）才移动整行；角标、颜色或主题不会（S2）。
     */
    private fun cyl_noteSelection() {
        val controller = tabBarController
        val key: Any? = when {
            controller == null -> selectedItem
            plusButtonActive -> plusButton?.let { PLUS_KEY }
            cyl_moreButton != null && (controller.cyl_isMoreSelected || controller.selectedIndex >= cyl_visibleTabCount) -> MORE_KEY
            else -> controller.viewControllers.getOrNull(controller.selectedIndex)
        }
        if (key == shownSelection) return
        shownSelection = key
        pendingReveal = true
        // [EN] With a layout pending the slots are not where they will be: the layout moves the row. [CN] 尚有待处理的布局时 slot 位置未定：由布局来移动。
        if (!isLayoutRequested && placement != null) cyl_reveal()
    }

    // [EN] S5: the row does not move under an open card or sheet or while the bar is hidden. [CN] S5：卡片或面板打开或 TabBar 隐藏时整行不移动。
    private val mayScroll: Boolean
        get() {
            val controller = tabBarController ?: return true
            return !controller.cyl_isOverlayShowing && !controller.cyl_isTabBarHiddenByScroll &&
                !controller.cyl_isHidingTabBar && visibility == View.VISIBLE
        }

    // [EN] Puts the selected slot in the middle, as far as the ends allow; a selection that could not move waits. [CN] 把选中 slot 移到中间（以两端为限）；暂时不能移动时保留请求。
    private fun cyl_reveal() {
        // [EN] A request made during a drag or a held plus button waits for its end. [CN] 拖动或按住 PlusButton 期间的请求在其结束后处理。
        if (!mayScroll || dragging || heldForPlus) return
        val animated = !pendingJump
        pendingReveal = false
        pendingJump = false
        val slot = cyl_shownSlot()
        if (!cyl_rowScrolls || slot < 0 || slot >= slotWidths.size) return
        val from = CYLTabBarScrollLayout.offset(DoubleArray(slotWidths.size) { slotWidths[it].toDouble() }, rowWidth.toDouble(), slot)
        cyl_scrollRowTo(if (cyl_isRightToLeftLayout) -from.roundToInt() else from.roundToInt(), animated)
        revealing = animated && scrollRunning
    }

    // [EN] S4: the plus button does not move away under the finger; the move goes on when the finger lifts, unless it dragged. [CN] S4：PlusButton 不从手指下移走；手指抬起后继续移动，拖动过则取消。
    private fun cyl_holdForPlus(event: MotionEvent) {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> if (revealing) {
                heldForPlus = true
                pendingReveal = true
                revealing = false
                scroller.forceFinished(true)
                if (scrollRunning) cyl_scrollEnded()
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (heldForPlus) {
                heldForPlus = false
                // [EN] After the plus button has had its event. [CN] 在 PlusButton 处理完事件之后。
                post { if (pendingReveal) cyl_reveal() }
            }
        }
    }

    private fun cyl_scrollRowTo(x: Int, animated: Boolean) {
        val target = x.coerceIn(minScrollX, maxScrollX)
        scroller.forceFinished(true)
        flinging = false
        revealing = false
        if (target == scrollX) {
            cyl_scrollEnded()
            return
        }
        if (animated) {
            scroller.startScroll(scrollX, 0, target - scrollX, 0, SCROLL_TO_SELECTION_MILLIS)
            startScrollStep()
        } else {
            scrollTo(target, 0)
            cyl_scrollEnded()
        }
    }

    /**
     * [EN] A card opened or the bar is hidden: a moving row stops where it is. [CN] 卡片打开或 TabBar 隐藏：移动中的整行就地停下。
     */
    internal fun cyl_stopScrolling() {
        val moving = scrollRunning || dragging
        // [EN] An interrupted move to the selection is made again when the row may move. [CN] 被打断的移向选中项操作在允许移动时重新执行。
        if (revealing) pendingReveal = true
        revealing = false
        heldForPlus = false
        scroller.forceFinished(true)
        flinging = false
        dragging = false
        routedDragging = false
        if (moving) cyl_scrollEnded()
    }

    /**
     * [EN] What kept the row still is gone: a selection made meanwhile is brought into view. [CN] 阻止移动的原因已消失：把期间选中的项移入视野。
     */
    internal fun cyl_resumeScrolling() {
        if (pendingReveal && cyl_rowScrolls) requestLayout()
    }

    private fun cyl_scrollEnded() {
        scrollRunning = false
        revealing = false
        if (!dragging) cyl_scrollListener?.invoke(true)
    }

    /**
     * [EN] Drives the scroller once per frame (not from `computeScroll`, so it also runs without a draw pass). [CN] 每帧推进 scroller（不依赖 `computeScroll`，没有绘制时也能运行）。
     */
    private val scrollStep = Runnable { stepScroll() }

    private fun stepScroll() {
        if (!scroller.computeScrollOffset()) {
            flinging = false
            if (scrollRunning) cyl_scrollEnded()
            return
        }
        scrollTo(scroller.currX.coerceIn(minScrollX, maxScrollX), 0)
        postOnAnimation(scrollStep)
    }

    private fun startScrollStep() {
        scrollRunning = true
        removeCallbacks(scrollStep)
        postOnAnimation(scrollStep)
    }

    override fun onScrollChanged(l: Int, t: Int, oldl: Int, oldt: Int) {
        super.onScrollChanged(l, t, oldl, oldt)
        layoutFixedChildren()
        cyl_scrollListener?.invoke(false)
    }

    private fun cyl_track(event: MotionEvent) {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) velocityTracker?.clear()
        (velocityTracker ?: android.view.VelocityTracker.obtain().also { velocityTracker = it }).addMovement(event)
    }

    // [EN] The finger has passed the touch slop: it drags the row from here. [CN] 手指已超过 touch slop：从此处开始拖动整行。
    private fun cyl_startDrag(x: Float) {
        scroller.forceFinished(true)
        flinging = false
        scrollRunning = false
        revealing = false
        // [EN] The user's drag replaces the held move. [CN] 用户的拖动取代暂停的移动。
        if (heldForPlus) {
            heldForPlus = false
            pendingReveal = false
            pendingJump = false
        }
        dragging = true
        lastDragX = x
        parent?.requestDisallowInterceptTouchEvent(true)
    }

    private fun cyl_dragTo(x: Float) {
        val moved = (lastDragX - x).roundToInt()
        if (moved == 0) return
        lastDragX -= moved
        scrollTo((scrollX + moved).coerceIn(minScrollX, maxScrollX), 0)
    }

    // [EN] When the first of two fingers lifts, the other becomes the one read: the row goes on from it without a jump. [CN] 两指中第一指抬起后改读另一指：整行从其位置继续，不跳动。
    private fun cyl_followRemainingFinger(event: MotionEvent) {
        if (event.actionIndex != 0 || event.pointerCount < 2) return
        dragStartX = event.getX(1)
        lastDragX = event.getX(1)
        routedStartX = event.getX(1)
    }

    // [EN] S3: the row goes on after a fast release and stops at the ends. [CN] S3：快速松手后整行继续滑动，并在两端停下。
    private fun cyl_endDrag(fling: Boolean) {
        val tracker = velocityTracker
        velocityTracker = null
        val wasDragging = dragging
        dragging = false
        if (wasDragging && fling && tracker != null) {
            val configuration = android.view.ViewConfiguration.get(context)
            val limit = configuration.scaledMaximumFlingVelocity.toFloat()
            tracker.computeCurrentVelocity(1000, limit)
            val velocity = tracker.xVelocity
            if (abs(velocity) >= configuration.scaledMinimumFlingVelocity) {
                scroller.fling(scrollX, 0, -velocity.toInt(), 0, minScrollX, maxScrollX, 0, 0)
                flinging = true
                startScrollStep()
            }
        }
        tracker?.recycle()
        if (wasDragging && !scrollRunning) cyl_scrollEnded()
        // [EN] A new width or order, or a selection, that came during the drag. [CN] 拖动期间发生的宽度或顺序变化或选中变化。
        if (wasDragging && (pendingJump || (pendingReveal && !flinging))) cyl_reveal()
    }

    override fun onInterceptTouchEvent(event: MotionEvent): Boolean {
        // [EN] S3: the glass lens is dragged only while the row does not scroll. [CN] S3：只有整行不滚动时才拖动玻璃透镜。
        if (!cyl_rowScrolls && styleRenderer.onInterceptTouchEvent(this, event)) return true
        // [EN] Under an open card nothing moves: a drift of the finger that opened it does not scroll the bar. [CN] 卡片打开时下面的内容不移动：打开卡片的手指偏移不会滚动 TabBar。
        if (tabBarController?.cyl_isTabCardShowing == true) { dragging = false; return false }
        if (!cyl_rowScrolls) return false
        cyl_track(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                dragStartX = event.x
                lastDragX = event.x
                // [EN] S4: stopping a fling does only that. A tap during the move to a selection is a tap, so it goes on. [CN] S4：按停惯性滑动只做这一件事。移向选中项期间的点击仍是点击。
                dragging = flinging && !scroller.isFinished
                if (dragging) cyl_startDrag(event.x)
            }
            MotionEvent.ACTION_MOVE -> if (!dragging && mayScroll && abs(event.x - dragStartX) > touchSlop) cyl_startDrag(event.x)
            MotionEvent.ACTION_POINTER_UP -> cyl_followRemainingFinger(event)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> cyl_endDrag(false)
        }
        return dragging
    }

    @android.annotation.SuppressLint("ClickableViewAccessibility") // [EN] Dragging scrolls; taps go to the tab buttons. [CN] 拖动用于滚动；点击交给 Tab 按钮。
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (!cyl_rowScrolls && styleRenderer.onTouchEvent(this, event)) return true
        if (!cyl_rowScrolls) return super.onTouchEvent(event)
        cyl_track(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> { dragStartX = event.x; lastDragX = event.x }
            MotionEvent.ACTION_MOVE -> {
                if (!dragging && mayScroll && abs(event.x - dragStartX) > touchSlop) cyl_startDrag(event.x)
                if (dragging) cyl_dragTo(event.x)
            }
            MotionEvent.ACTION_POINTER_UP -> cyl_followRemainingFinger(event)
            MotionEvent.ACTION_UP -> cyl_endDrag(true)
            MotionEvent.ACTION_CANCEL -> cyl_endDrag(false)
        }
        return true
    }

    // MARK: - Reaching hidden tabs (S7) 访问隐藏的 Tab

    override fun computeHorizontalScrollRange(): Int = if (cyl_rowScrolls) width + overflow else super.computeHorizontalScrollRange()
    override fun computeHorizontalScrollExtent(): Int = if (cyl_rowScrolls) width else super.computeHorizontalScrollExtent()
    override fun computeHorizontalScrollOffset(): Int = if (cyl_rowScrolls) scrollX - minScrollX else super.computeHorizontalScrollOffset()

    override fun canScrollHorizontally(direction: Int): Boolean =
        cyl_rowScrolls && if (direction < 0) scrollX > minScrollX else scrollX < maxScrollX

    override fun onInitializeAccessibilityNodeInfo(info: android.view.accessibility.AccessibilityNodeInfo) {
        super.onInitializeAccessibilityNodeInfo(info)
        if (!cyl_rowScrolls || !mayScroll) return
        info.isScrollable = true
        val rtl = cyl_isRightToLeftLayout
        if (canScrollHorizontally(if (rtl) -1 else 1)) info.addAction(android.view.accessibility.AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD)
        if (canScrollHorizontally(if (rtl) 1 else -1)) info.addAction(android.view.accessibility.AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD)
    }

    override fun performAccessibilityAction(action: Int, arguments: android.os.Bundle?): Boolean {
        val step = when (action) {
            android.view.accessibility.AccessibilityNodeInfo.ACTION_SCROLL_FORWARD -> 1
            android.view.accessibility.AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD -> -1
            else -> 0
        }
        if (step == 0 || !cyl_rowScrolls || !mayScroll) return super.performAccessibilityAction(action, arguments)
        val direction = if (cyl_isRightToLeftLayout) -step else step
        if (!canScrollHorizontally(direction)) return false
        cyl_scrollRowTo(scrollX + direction * rowWidth, animated = true)
        return true
    }

    // [EN] Scrolls just far enough to show `left` to `right`, in the row's own coordinates. [CN] 滚动到恰好显示整行坐标中的 `left` 到 `right`。
    private fun cyl_showSpan(left: Int, right: Int, immediate: Boolean): Boolean {
        if (!cyl_rowScrolls || !mayScroll) return false
        val start = scrollX + cyl_itemsFrame.left
        val end = scrollX + cyl_itemsFrame.left + rowWidth
        val target = when {
            left < start -> scrollX - (start - left)
            right > end -> scrollX + (right - end)
            else -> return false
        }
        cyl_scrollRowTo(target, !immediate)
        return true
    }

    override fun requestChildRectangleOnScreen(child: View, rectangle: Rect, immediate: Boolean): Boolean =
        cyl_showSpan(child.left + rectangle.left, child.left + rectangle.right, immediate)

    override fun requestChildFocus(child: View, focused: View?) {
        super.requestChildFocus(child, focused)
        cyl_showSpan(child.left, child.right, immediate = false)
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val width = MeasureSpec.getSize(widthMeasureSpec)
        val tabBarHeight = ((tabBarController?.tabBarHeight ?: CYLConstants.CYLDefaultTabBarHeight) * resources.displayMetrics.density).toInt()
        val barHeight = styleRenderer.barHeight(this, tabBarHeight, cyl_safeAreaBottom)
        styleRenderer.itemsFrame(this, width, barHeight, tabBarHeight, cyl_safeAreaBottom, cyl_itemsFrame)
        val height = cyl_itemsFrame.height()
        plusButton?.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
        cyl_setSlotWidths(computeSlotWidths(cyl_itemsFrame.width()))
        val plusIndex = plusButtonIndex()
        var slot = 0
        for ((index, button) in slotButtons.withIndex()) {
            if (index == plusIndex) slot++
            button.measure(MeasureSpec.makeMeasureSpec(slotWidths.getOrElse(slot) { 0 }, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY))
            slot++
        }
        setMeasuredDimension(width, barHeight)
    }

    /**
     * [EN] The width of each slot: equal slots in the fixed mode (and in the scrollable mode when the content fits), each
     *      tab's content plus `cyl_itemSpaceInScrollMode` otherwise (QMUI `MODE_SCROLLABLE`).
     * [CN] 每个 slot 的宽度：固定模式下等宽（滚动模式下内容放得下时也等宽），否则为每个 Tab 的内容加 `cyl_itemSpaceInScrollMode`（QMUI 的 `MODE_SCROLLABLE`）。
     */
    private fun computeSlotWidths(width: Int): IntArray {
        val widths = computeUnmirroredSlotWidths(width)
        if (!cyl_mirrorsSlots()) return widths
        // [EN] Integer division leaves a few pixels at the right edge: they go to the plus button's slot, so both sides keep the same width
        //      and the plus button's center is the bar's. The scrollable mode is never mirrored (docs/Tab-Bar-Scroll.md, F1).
        // [CN] 整数除法会在右边缘留下几个像素：把它们给 PlusButton 的 slot，使两侧宽度相同，PlusButton 的中心就是 TabBar 的中心。滚动模式从不镜像
        //      （docs/Tab-Bar-Scroll.md 的 F1）。
        val leftover = width - styleRenderer.itemSpacing(this) * maxOf(widths.size - 1, 0) - widths.sum()
        if (leftover > 0) widths[plusButtonIndex()] += leftover
        return widths
    }

    /**
     * [EN] Whether the slots are mirrored around the plus button: it keeps the bar symmetric and sits in the middle of an even number of
     *      items (rules 2 and 3 of docs/PlusButton-Symmetry.md; with one tab or none there is nothing to mirror).
     * [CN] 各 slot 是否以 PlusButton 为中心镜像：它保持 TabBar 对称，且位于偶数个项的中间（docs/PlusButton-Symmetry.md 的规则 2 与 3；只有一个 Tab 或没有时无需镜像）。
     */
    private fun cyl_mirrorsSlots(): Boolean {
        val plus = plusButton ?: return false
        if (!cyl_foldRule(plus.cyl_keepsTabBarItemsSymmetric()).symmetric) return false
        val layout = cyl_layout()
        return layout.slotCount % 2 == 0 && layout.plusIndex * 2 == layout.slotCount
    }

    private fun computeUnmirroredSlotWidths(width: Int): IntArray {
        val slots = slotCount()
        val spacing = styleRenderer.itemSpacing(this)
        val equal = IntArray(slots) { (width - spacing * maxOf(slots - 1, 0)) / maxOf(slots, 1) }
        cyl_weightedSlotWidths(slots, equal)?.let { return it }
        if (cyl_scrollMode == CYLTabBarScrollMode.Fixed || slots == 0) return equal
        return cyl_scrollableSlotWidths(width, slots)
    }

    private fun cyl_setSlotWidths(widths: IntArray) {
        slotWidths = widths
        contentWidth = widths.sum() + styleRenderer.itemSpacing(this) * maxOf(widths.size - 1, 0)
    }

    /**
     * [EN] W1 to W4: a tab needs its content, its insets and the space; the plus button its own width, at least half an equal
     *      share. Around a symmetric plus button a tab and its mirror tab take the larger need, while the row still fits so.
     * [CN] W1 至 W4：Tab 需要内容、边距与间距；PlusButton 需要自身宽度，且至少为均分值的一半。以对称 PlusButton 为中心时，Tab 与其镜像 Tab 取
     *      较大的需求（仅当这样整行仍放得下）。
     */
    private fun cyl_scrollableSlotWidths(width: Int, slots: Int): IntArray {
        val density = resources.displayMetrics.density
        val space = (cyl_itemSpaceInScrollMode * density).toInt()
        val plusIndex = plusButtonIndex()
        val inset = (cyl_itemEdgeInsets.left * density).toInt() + (cyl_itemEdgeInsets.right * density).toInt()
        var button = 0
        val need = DoubleArray(slots) { slot ->
            if (slot == plusIndex) maxOf(plusButton?.measuredWidth ?: 0, width / slots / 2).toDouble()
            else (slotButtons[button++].cyl_slotContentWidth(this) + inset + space).toDouble()
        }
        val widths = CYLTabBarScrollLayout.widths((width - styleRenderer.itemSpacing(this) * (slots - 1)).toDouble(), need)
        // [EN] Whole pixels, rounded down, so equal shares stay equal and the row never gets wider than the bar. [CN] 向下取整到整像素：均分的 slot 保持相等，整行不会超出 TabBar。
        return IntArray(slots) { (widths[it] + 1e-6).toInt() }
    }

    /**
     * [EN] `cyl_itemWidthWeights` in the fixed mode (QMUI's space weight): the plus button keeps an equal share, the tabs
     *      share the rest by weight (a missing, zero or invalid weight counts as 1). Null without weights.
     * [CN] 固定模式下的 `cyl_itemWidthWeights`（QMUI 的按权重分配宽度）：PlusButton 保持等分宽度，其余宽度按权重分给各 Tab（缺少、为 0 或无效的权重按 1 计）。
     *      没有权重时为 null。
     */
    private fun cyl_weightedSlotWidths(slots: Int, equal: IntArray): IntArray? {
        val weights = cyl_itemWidthWeights ?: return null
        if (cyl_scrollMode != CYLTabBarScrollMode.Fixed || slotButtons.isEmpty()) return null
        val plusIndex = plusButtonIndex()
        val share = equal.firstOrNull() ?: 0
        val available = equal.sum() - (if (plusIndex >= 0) share else 0)
        val ownWeights = slotButtons.indices.map { index -> weights.getOrNull(index)?.takeIf { it.isFinite() && it > 0f } ?: 1f }
        // [EN] Mirrored around the plus button: tab `i` and tab `n - 1 - i` take the larger of their two weights, before the shares are solved.
        // [CN] 以 PlusButton 为中心镜像：第 `i` 个与第 `n - 1 - i` 个 Tab 在分配宽度之前取两者中较大的权重。
        val tabWeights = if (cyl_mirrorsSlots()) ownWeights.indices.map { maxOf(ownWeights[it], ownWeights[ownWeights.size - 1 - it]) } else ownWeights
        val total = tabWeights.sum()
        var button = 0
        return IntArray(slots) { slot -> if (slot == plusIndex) share else (available * tabWeights[button++] / total).toInt() }
    }

    private fun slotLeft(slot: Int): Int { var left = cyl_itemsFrame.left + slot * styleRenderer.itemSpacing(this); for (index in 0 until slot) left += slotWidths.getOrElse(index) { 0 }; return left }

    /**
     * [EN] Right to left: the language chosen with [CYLLocalization.language] when there is one, else the resolved layout
     *      direction. The language decides on its own because Android resolves a view's direction to left to right in an
     *      app without `android:supportsRtl="true"` (the Flutter template, for one).
     * [CN] 是否从右到左：设置了 [CYLLocalization.language] 时由该语言决定，否则使用解析后的布局方向。由语言单独决定，是因为 App 未声明
     *      `android:supportsRtl="true"` 时（例如 Flutter 模板），Android 会把视图方向解析为从左到右。
     */
    val cyl_isRightToLeftLayout: Boolean
        get() = CYLLocalization.language?.let(CYLLocalization::isRightToLeft) ?: (layoutDirection == View.LAYOUT_DIRECTION_RTL)

    /**
     * [EN] Where a slot starts on screen: mirrored in a right-to-left layout (e.g. Arabic), so the first tab is on the
     *      right, as iOS (`-changeXForChildView:…`).
     * [CN] 槽位在屏幕上的起点：从右到左布局（如阿拉伯语）下镜像，使第一个 Tab 位于最右侧，与 iOS 相同（`-changeXForChildView:…`）。
     */
    private fun slotStart(slot: Int): Int {
        val left = slotLeft(slot)
        if (!cyl_isRightToLeftLayout) return left
        return cyl_itemsFrame.left + cyl_itemsFrame.right - left - slotWidths.getOrElse(slot) { 0 }
    }

    /**
     * [EN] M4: the centre (in the bar as seen, not scrolled) and the width of the slot at `position`, which may lie between two
     *      slots. False in the plain fixed mode, where the slots are equal and the style computes them itself.
     * [CN] M4：`position`（可介于两个 slot 之间）处 slot 的中心（TabBar 可见坐标）与宽度。普通固定模式返回 false：slot 等宽，由样式自行计算。
     */
    internal fun cyl_slotFrame(position: Float, out: FloatArray): Boolean {
        val count = slotWidths.size
        if (count == 0 || count != slotCount() || (cyl_scrollMode == CYLTabBarScrollMode.Fixed && cyl_itemWidthWeights == null)) return false
        val first = kotlin.math.floor(position).toInt().coerceIn(0, count - 1)
        val second = minOf(first + 1, count - 1)
        val part = (position - first).coerceIn(0f, 1f)
        val from = slotCenter(first)
        out[0] = from + (slotCenter(second) - from) * part
        out[1] = slotWidths[first] + (slotWidths[second] - slotWidths[first]) * part
        return true
    }

    private fun slotCenter(slot: Int): Float = slotStart(slot) + slotWidths[slot] / 2f - scrollX

    /**
     * [EN] The position, in slots, whose centre is at `x` in the bar as seen. [CN] 中心位于可见坐标 `x` 处的位置（以 slot 为单位）。
     */
    internal fun cyl_slotPositionAt(x: Float): Float {
        val count = slotWidths.size
        for (slot in 0 until count - 1) {
            val from = slotCenter(slot)
            val to = slotCenter(slot + 1)
            if (x >= minOf(from, to) && x <= maxOf(from, to)) return slot + (x - from) / (to - from)
        }
        return if (count == 0 || abs(x - slotCenter(0)) <= abs(x - slotCenter(count - 1))) 0f else count - 1f
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val density = resources.displayMetrics.density
        styleRenderer.itemsFrame(this, width, height, ((tabBarController?.tabBarHeight ?: CYLConstants.CYLDefaultTabBarHeight) * density).toInt(), cyl_safeAreaBottom, cyl_itemsFrame)
        if (slotWidths.size != slotCount()) cyl_setSlotWidths(computeSlotWidths(cyl_itemsFrame.width()))
        val plusIndex = plusButtonIndex()
        // [EN] Mirrored slots take the larger side inset on both sides, so every tab sits in its slot as its mirror tab does. The plus button is
        //      placed on its slot's center and does not read the item insets.
        // [CN] 镜像的 slot 两侧都取较大的边距，使每个 Tab 在其 slot 中的位置与其镜像 Tab 一致。PlusButton 位于其 slot 的中心，不读取 Item 边距。
        val mirrored = cyl_mirrorsSlots()
        val insetLeft = if (mirrored) maxOf(cyl_itemEdgeInsets.left, cyl_itemEdgeInsets.right) else cyl_itemEdgeInsets.left
        val insetRight = if (mirrored) maxOf(cyl_itemEdgeInsets.left, cyl_itemEdgeInsets.right) else cyl_itemEdgeInsets.right
        var slot = 0
        for ((index, button) in slotButtons.withIndex()) {
            if (index == plusIndex) slot++
            val slotStart = slotStart(slot)
            val left = slotStart + (insetLeft * density).toInt()
            val itemsTop = cyl_itemsFrame.top
            button.layout(left, itemsTop + (cyl_itemEdgeInsets.top * density).toInt(), slotStart + slotWidths.getOrElse(slot) { 0 } - (insetRight * density).toInt(), itemsTop + itemsHeight - (cyl_itemEdgeInsets.bottom * density).toInt())
            slot++
        }
        plusButton?.let { plus -> val plusWidth = slotWidths.getOrElse(plusIndex) { 0 }; layoutPlusButton(plus, slotStart(plusIndex) + plusWidth / 2, plusWidth, density) }
        if (scrollX < minScrollX || scrollX > maxScrollX) {
            scroller.forceFinished(true)
            scrollTo(scrollX.coerceIn(minScrollX, maxScrollX), 0)
        }
        // [EN] A row that stopped overflowing during a drag or a scroll: it ends here. [CN] 拖动或滚动期间整行不再超出：在此结束。
        if (!cyl_rowScrolls && cyl_isScrolling) cyl_stopScrolling()
        layoutFixedChildren()
        cyl_placeRow()
        if (changed || indicatorAnimator == null) layoutIndicator(animated = false)
        for (child in 0 until childCount) {
            // [EN] Badges of the plus button (or any direct child) follow their host after a layout. [CN] PlusButton（或任何直接子视图）的角标在布局后跟随宿主。
            val badge = getChildAt(child) as? CYLBadgeView ?: continue
            badge.host?.cylRefreshBadge()
        }
        updateGlobals()
        didLayoutSubViewsBlock?.invoke(this)
    }

    /**
     * [EN] S1: after the first layout, a new width, a new order, other tabs or a changed direction the selected slot is put in the
     *      middle without animation; a selection that changed moves there.
     * [CN] S1：首次布局、宽度改变、顺序改变、Tab 改变或方向改变后，无动画地把选中 slot 放到中间；选中项改变时移动过去。
     */
    private fun cyl_placeRow() {
        val tabs: List<Any> = tabBarController?.viewControllers ?: items
        val current = listOf(width, cyl_itemsFrame.width(), cyl_isRightToLeftLayout, cyl_scrollMode, plusButtonIndex(), ArrayList(tabs))
        if (current != placement) {
            placement = current
            pendingReveal = true
            pendingJump = true
        }
        if (pendingReveal) cyl_reveal()
    }

    /**
     * [EN] The plus button centered on `centerX`, its centerY from the multiplier and offset, grown down to the tab titles' line when the title is aligned. [CN] PlusButton 以 `centerX` 居中，centerY 来自倍数与偏移；标题对齐时向下延伸到 Tab 标题所在的线。
     */
    /**
     * [EN] The shadow line, background and effect views stay in place while the tabs scroll. [CN] 阴影线、背景与效果视图在 Tab 滚动时保持不动。
     */
    private fun layoutFixedChildren() {
        val density = resources.displayMetrics.density
        shadow.layout(scrollX, 0, scrollX + width, maxOf(1, (0.5f * density).toInt()))
        for (background in listOfNotNull(if (childCount > 0 && getChildAt(0) !is CYLTabBarItemButton && getChildAt(0) !== shadow) getChildAt(0) else null, effectView)) {
            background.measure(MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY))
            background.layout(scrollX, 0, scrollX + width, height)
        }
    }

    private fun layoutPlusButton(plus: CYLPlusButton, centerX: Int, slotWidth: Int, density: Float) {
        val tabBarHeight = itemsHeight / density
        val appliesOffset = plus.cyl_showsTitleInTabBarItem() || plus.cyl_appliesCenterYOffsetWithoutTitle || plus.provider != null
        val offset = if (appliesOffset) plus.constantOfPlusButtonCenterYOffsetForTabBarHeight(tabBarHeight) else 0f
        val centerY = cyl_itemsFrame.top + (itemsHeight * plus.multiplierOfTabBarHeight(tabBarHeight) + offset * density).toInt()
        val w = if (plus.measuredWidth > 0) plus.measuredWidth else slotWidth
        var h = if (plus.measuredHeight > 0) plus.measuredHeight else itemsHeight
        var top = centerY - h / 2
        if (plus.cyl_alignsTitleWithTabBarItemTitles() && plus.cyl_showsTitleInTabBarItem()) {
            // [EN] As iOS (`-[CYLPlusButton cyl_alignedCenterForCenter:]`): the plus title's center on the tab titles' line and
            //      the image right above its title, so the image is placed by the titles, not by the height methods, and sits
            //      where it does on iOS. Before, the button kept its top and grew down to that line, which left the image
            //      higher than on iOS.
            // [CN] 与 iOS 相同（`-[CYLPlusButton cyl_alignedCenterForCenter:]`）：PlusButton 标题中心线与 Tab 标题对齐，图片紧贴在其标题上方，
            //      因此图片按标题定位，而不是按高度方法，与 iOS 位置相同。此前按钮保持顶部不动并向下延伸到该线，图片比 iOS 高。
            val reference = cyl_titledButtons().firstOrNull { it.titleLabel.text.isNotEmpty() && it.titleLabel.visibility == View.VISIBLE }
            if (reference != null) {
                val titleCenter = reference.top + (reference.titleLabel.top + reference.titleLabel.bottom) / 2
                val titleHeight = plus.titleLabel.measuredHeight.takeIf { it > 0 } ?: reference.titleLabel.height
                val imageHeight = plus.imageView.drawable?.intrinsicHeight?.takeIf { it > 0 }
                if (imageHeight != null) {
                    h = imageHeight + titleHeight
                    top = titleCenter + titleHeight / 2 - h
                } else {
                    h = maxOf(h, titleCenter + titleHeight / 2 - top)
                }
            }
        }
        plus.layout(centerX - w / 2, top, centerX + w / 2, top + h)
        plus.bringToFront()
    }

    private val touchableAreaPaint = Paint(Paint.ANTI_ALIAS_FLAG)

    /**
     * [EN] True while the plus button is drawn on its own, after everything else. [CN] 单独绘制 PlusButton（在其他内容之后）时为 true。
     */
    private var drawingPlusButtonLast = false

    /**
     * [EN] The plus button is skipped in the children's pass and drawn last by `dispatchDraw`. [CN] PlusButton 在子视图的绘制中跳过，由 `dispatchDraw` 最后绘制。
     */
    override fun drawChild(canvas: Canvas, child: View, drawingTime: Long): Boolean {
        if (child === plusButton && !drawingPlusButtonLast) return false
        if (!cyl_rowScrolls || (child !== plusButton && child !is CYLTabBarItemButton && child !is CYLBadgeView)) return super.drawChild(canvas, child, drawingTime)
        canvas.save()
        cyl_clipToRow(canvas, sidesOnly = child === plusButton)
        val more = super.drawChild(canvas, child, drawingTime)
        canvas.restore()
        return more
    }

    private val rowRect = android.graphics.RectF()
    private val rowPath = android.graphics.Path()

    // [EN] The visible row in the bar as seen: the whole width, or the Liquid Glass capsule. [CN] TabBar 可见坐标中的可见区域：整个宽度，或液态玻璃胶囊。
    private fun cyl_visibleRow(): android.graphics.RectF {
        rowRect.set(0f, 0f, width.toFloat(), height.toFloat())
        styleRenderer.visibleRow(this, rowRect)
        return rowRect
    }

    /**
     * [EN] M3: cuts at the two ends of the row, on Liquid Glass inside the capsule. Nothing is cut above the bar, so a raised plus
     *      button and badges stay whole; the plus button is cut at the sides only.
     * [CN] M3：在整行两端裁切，液态玻璃下在胶囊内裁切。TabBar 上方不裁切，凸起的 PlusButton 与角标保持完整；PlusButton 只在两侧裁切。
     */
    private fun cyl_clipToRow(canvas: Canvas, sidesOnly: Boolean) {
        val row = cyl_visibleRow()
        row.offset(scrollX.toFloat(), 0f)
        val far = height * 4f + 1000f
        val radius = styleRenderer.rowRadius(this)
        if (sidesOnly && radius <= 0f) {
            canvas.clipRect(row.left, -far, row.right, far)
            return
        }
        rowPath.rewind()
        if (sidesOnly) {
            // [EN] Only the two lower corners of the capsule are cut off the plus button. [CN] PlusButton 只被裁掉胶囊的两个下角。
            val direction = android.graphics.Path.Direction.CW
            rowPath.addRoundRect(row, radius, radius, direction)
            rowPath.addRect(row.left, -far, row.right, row.centerY(), direction)
            rowPath.addRect(row.left + radius, -far, row.right - radius, far, direction)
        } else if (radius > 0f) {
            rowPath.addRoundRect(row, radius, radius, android.graphics.Path.Direction.CW)
            rowPath.addRect(row.left, -far, row.right, row.top, android.graphics.Path.Direction.CW)
        } else {
            rowPath.addRect(row.left, -far, row.right, far, android.graphics.Path.Direction.CW)
        }
        canvas.clipPath(rowPath)
    }

    /**
     * [EN] M3: whether `x`, in the bar as seen, is on the visible row; what is cut off takes no touch. [CN] M3：可见坐标 `x` 是否在可见区域内；被裁掉的部分不接收触摸。
     */
    internal fun cyl_inVisibleRow(x: Float): Boolean {
        if (!cyl_rowScrolls) return true
        val row = cyl_visibleRow()
        return x >= row.left && x < row.right
    }

    /**
     * [EN] The ends of the visible row, in the bar as seen. [CN] 可见区域的左右两端（可见坐标）。
     */
    internal fun cyl_visibleRowEnds(): Pair<Int, Int> = cyl_visibleRow().let { it.left.toInt() to it.right.toInt() }

    // [EN] Whether a scrolling row shows nothing of `view`. [CN] 滚动整行是否已完全看不到 `view`。
    private fun cyl_isCutOff(view: View): Boolean {
        if (!cyl_rowScrolls) return false
        val (left, right) = cyl_visibleRowEnds()
        return view.right - scrollX <= left || view.left - scrollX >= right
    }

    /**
     * [EN] The plus button is always on top, as on iOS: drawn after the tabs, the style's layers above them (the Liquid
     *      Glass dock's rim and bubble highlight) and the indicator, so nothing the bar draws cuts it where it rises past
     *      the bar. Neither the bar nor the root view clips it, and the root view sends touches on its raised part to it
     *      (`CYLTabBarControllerView.dispatchTouchEvent`, #91).
     * [CN] PlusButton 始终在最上层，与 iOS 相同：在 Tab、样式在 Tab 之上绘制的内容（液态玻璃胶囊的边缘与气泡高光）以及指示条之后绘制，
     *      因此凸出 TabBar 的部分不会被 TabBar 绘制的任何内容切割。TabBar 与根视图都不裁剪它，根视图把凸起部分上的触摸交给它
     *      （`CYLTabBarControllerView.dispatchTouchEvent`，#91）。
     */
    override fun dispatchDraw(canvas: Canvas) {
        // [EN] M1: the canvas comes shifted by the scroll; the surface of the bar is drawn where the bar is. [CN] M1：画布已按滚动量平移；TabBar 表面绘制在 TabBar 自身位置。
        canvas.save()
        canvas.translate(scrollX.toFloat(), 0f)
        styleRenderer.drawBehindItems(this, canvas)
        canvas.restore()
        super.dispatchDraw(canvas)
        canvas.save()
        canvas.translate(scrollX.toFloat(), 0f)
        styleRenderer.drawAboveItems(this, canvas)
        canvas.restore()
        cyl_indicator?.let { indicator ->
            canvas.save()
            if (cyl_rowScrolls) cyl_clipToRow(canvas, sidesOnly = false)
            indicator.draw(canvas, cyl_itemsFrame.top + paddingTop, cyl_itemsFrame.top + itemsHeight - paddingBottom, resources.displayMetrics.density)
            canvas.restore()
        }
        val plus = plusButton ?: return
        if (plus.visibility == View.VISIBLE || plus.animation != null) {
            drawingPlusButtonLast = true
            drawChild(canvas, plus, drawingTime)
            drawingPlusButtonLast = false
        }
        if (plus.showsTouchableArea) {
            // [EN] `showsTouchableArea` (#91): the touchable rect, for debugging. [CN] `showsTouchableArea`（#91）：绘制可点击区域，用于调试。
            touchableAreaPaint.color = plus.touchableAreaColor
            canvas.drawRect(plus.touchableRect(), touchableAreaPaint)
        }
    }

    /**
     * [EN] Whether a touch (in this bar's coordinates) falls in the plus button's touchable rect, inside or outside the bar (#91). [CN] 触摸（本 TabBar 坐标）是否落在 PlusButton 的可点击矩形内，无论在 TabBar 内外（#91）。
     */
    fun cyl_plusButtonTouchable(x: Float, y: Float): Boolean = cyl_inVisibleRow(x) && plusButton?.touchableRect()?.contains((x + scrollX).toInt(), y.toInt()) ?: false

    /**
     * [EN] Sends a touch (in this bar's coordinates) to the plus button. [CN] 把触摸（本 TabBar 坐标）交给 PlusButton。
     */
    fun cyl_dispatchTouchToPlusButton(event: MotionEvent): Boolean {
        val plus = plusButton ?: return false
        cyl_holdForPlus(event)
        if (cyl_routedDrag(event, plus)) return true
        val forwarded = MotionEvent.obtain(event).apply { offsetLocation(scrollX - plus.left.toFloat(), -plus.top.toFloat()) }
        // [EN] M3: a button the row has moved out of sight under a resting finger is not tapped. A drag still goes on. [CN] M3：手指按住期间整行把按钮移出可见范围时，不触发点击；拖动照常进行。
        if (event.actionMasked == MotionEvent.ACTION_UP && cyl_isCutOff(plus)) forwarded.action = MotionEvent.ACTION_CANCEL
        val handled = plus.dispatchTouchEvent(forwarded)
        forwarded.recycle()
        return handled
    }

    /**
     * [EN] S3 on the raised part of the plus button, whose touches are handed to it: a sideways drag cancels the press and scrolls
     *      the row. True: the event was used for that.
     * [CN] PlusButton 凸起部分（触摸被转交给它）上的 S3：横向拖动取消按压并滚动整行。返回 true 表示事件已用于此。
     */
    private fun cyl_routedDrag(event: MotionEvent, plus: CYLPlusButton): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            routedDragging = false
            if (!cyl_rowScrolls) return false
            routedStartX = event.x
            cyl_track(event)
            if (flinging && !scroller.isFinished) {
                routedDragging = true
                cyl_startDrag(event.x)
            }
            return routedDragging
        }
        if (!routedDragging && (!cyl_rowScrolls || !mayScroll)) return false
        cyl_track(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_MOVE -> {
                if (!routedDragging) {
                    if (abs(event.x - routedStartX) <= touchSlop) return false
                    val cancel = MotionEvent.obtain(event).apply { action = MotionEvent.ACTION_CANCEL }
                    plus.dispatchTouchEvent(cancel)
                    cancel.recycle()
                    routedDragging = true
                    cyl_startDrag(event.x)
                }
                cyl_dragTo(event.x)
            }
            MotionEvent.ACTION_POINTER_UP -> cyl_followRemainingFinger(event)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (!routedDragging) return false
                routedDragging = false
                cyl_endDrag(event.actionMasked == MotionEvent.ACTION_UP)
            }
        }
        return routedDragging || event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN && cyl_plusButtonTouchable(event.x, event.y) && plusButton?.let { !Rect(it.left, it.top, it.right, it.bottom).contains((event.x + scrollX).toInt(), event.y.toInt()) } == true) {
            plusRoutedTouch = true
        }
        if (plusRoutedTouch) {
            val handled = cyl_dispatchTouchToPlusButton(event)
            if (event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL) plusRoutedTouch = false
            return handled
        }
        // [EN] M3: a touch on the part that is cut off reaches no tab. [CN] M3：落在被裁掉部分的触摸不会到达任何 Tab。
        if (event.actionMasked == MotionEvent.ACTION_DOWN) outsideRow = !cyl_inVisibleRow(event.x)
        if (outsideRow) return true
        if (event.actionMasked != MotionEvent.ACTION_DOWN || cyl_plusButtonTouchable(event.x, event.y)) cyl_holdForPlus(event)
        return super.dispatchTouchEvent(event)
    }

    private var plusRoutedTouch = false

    /**
     * [EN] `-cyl_tabBarButtonWithTabIndex:`. [CN] 第 `index` 个 Tab 的按钮。
     */
    fun cyl_tabBarButtonWithTabIndex(index: Int): CYLTabBarItemButton? = buttons.getOrNull(index)

    companion object {
        private const val SCROLL_TO_SELECTION_MILLIS = 250
        // [EN] The selection keys that are no page. [CN] 不是页面的选中标识。
        private val PLUS_KEY = Any()
        private val MORE_KEY = Any()

        /**
         * [EN] The iOS globals (`CYLTabBarController.h`), updated by the latest tab bar layout. [CN] iOS 的全局变量，由最近一次 TabBar 布局更新。
         */
        @JvmStatic var CYLTabbarItemsCount: Int = 0
        @JvmStatic var CYLPlusButtonIndex: Int = -1
        @JvmStatic var CYLPlusButtonWidth: Float = 0f
        /** [EN] `CYLPlusButtonCurrentWidth()`: the latest plus button width in dp, 0 without one (the value of `CYLPlusButtonWidth`). [CN] 最近的加号按钮宽度（dp），没有时为 0（即 `CYLPlusButtonWidth` 的值）。 */
        @JvmStatic fun CYLPlusButtonCurrentWidth(): Float = CYLPlusButtonWidth
        @JvmStatic var CYLTabBarItemWidth: Float = 0f
        @JvmStatic var CYLTabBarHeight: Float = CYLConstants.CYLTabBarHeight
    }
}

/**
 * [EN] The size of a tab's image view in UIKit's Liquid Glass tab bar, where iOS anchors its badge. [CN] UIKit 液态玻璃 TabBar 中 Tab 图片视图的尺寸，iOS 角标锚定于此。
 */
internal const val CYL_LIQUID_GLASS_TAB_IMAGE_DP = 22f
