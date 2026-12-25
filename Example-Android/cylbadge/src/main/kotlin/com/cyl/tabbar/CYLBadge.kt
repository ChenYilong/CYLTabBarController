// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100")

package com.cyl.tabbar

import com.cyl.animateditem.CYLOffset
import com.cyl.animateditem.CYLSize
import android.animation.ObjectAnimator
import com.chenyilong.cyldeallocblockexecutor.LifecycleRegistry
import android.animation.PropertyValuesHolder
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.text.TextPaint
import android.text.style.CharacterStyle
import android.view.View
import android.view.ViewGroup
import android.view.animation.OvershootInterpolator
import android.widget.FrameLayout
import androidx.annotation.ColorInt

/**
 * [EN] The badge's resources are found by name, as CYLAnimatedItemResources does: the React Native and Flutter wrappers compile these
 *      sources into their own namespace, where `com.cyl.badge.R` and `com.cyl.badge.BuildConfig` do not exist, while every build merges
 *      the resources into the app. Ids are cached for the process.
 * [CN] 与 CYLAnimatedItemResources 相同，角标按名字查找资源：React Native 与 Flutter 封装把这些源码编译进自己的命名空间，那里没有
 *      `com.cyl.badge.R` 与 `com.cyl.badge.BuildConfig`，而所有构建都会把资源合并进 App。id 在进程内缓存。
 */
private val badgeResourceIds = java.util.concurrent.ConcurrentHashMap<String, Int>()

private fun badgeResourceId(context: Context, name: String, type: String): Int =
    badgeResourceIds.getOrPut("$type/$name") { context.resources.getIdentifier(name, type, context.packageName) }

/**
 * [EN] The library text `name` in [CYLLocalization.language], else `english` (formatted with `arguments`) when the app has no such resource:
 *      resource shrinking once removed them and `getString(0)` crashed the app (res/raw/cyl_badge_keep.xml now keeps them).
 * [CN] [CYLLocalization.language] 中名为 `name` 的库文字；App 中没有该资源时为 `english`（用 `arguments` 格式化）：资源压缩曾删除它们，
 *      `getString(0)` 使 App 崩溃（现在 res/raw/cyl_badge_keep.xml 保留它们）。
 */
private fun badgeString(context: Context, name: String, english: String, vararg arguments: Any): String {
    val id = badgeResourceId(context, name, "string")
    return if (id != 0) CYLLocalization.string(context, id, *arguments) else english.format(*arguments)
}

/**
 * [EN] The badge debugging build option (docs/Badge-Debugging.md), a generated bool resource; false when it is absent.
 * [CN] 角标调试编译选项（docs/Badge-Debugging.md），是一个生成的 bool 资源；不存在时为 false。
 */
private fun badgeAnimationDisabled(context: Context): Boolean {
    val id = badgeResourceId(context, "cyl_badge_animation_disabled", "bool")
    return id != 0 && context.resources.getBoolean(id)
}

/**
 * [EN] `CYLBadgeView`: the badge drawn over a view: a red dot, a number (capped at `cylBadgeMaximumBadgeNumber`, "99+")
 *      or a text ("new"), with a border, a corner radius and an animation (`CYLBadgeAnimationType`).
 * [CN] `CYLBadgeView`：绘制在视图上的角标：红点、数字（超过 `cylBadgeMaximumBadgeNumber` 显示 "99+"）或文字（"new"），带边框、
 *      圆角与动画（`CYLBadgeAnimationType`）。
 */
class CYLBadgeView(context: Context) : View(context), CYLBadgeTextDisplaying {

    /**
     * [EN] The view the badge belongs to. [CN] 角标所属的视图。
     */
    var host: View? = null
        internal set
    override var text: String? = null
        set(value) {
            field = value
            requestLayout(); invalidate()
        }
    /**
     * [EN] `CYLBadgeTextDisplaying.font`: `badgeFont`. [CN] 即 `badgeFont`。
     */
    override var font: CYLFont
        get() = badgeFont
        set(value) { badgeFont = value; requestLayout() }
    /**
     * [EN] `CYLBadgeTextDisplaying.textColor`: `badgeTextColor`. [CN] 即 `badgeTextColor`。
     */
    override var textColor: Int
        get() = badgeTextColor
        set(value) { badgeTextColor = value; invalidate() }
    /**
     * [EN] `textAlignment` as a `Gravity` (start, center or end). [CN] 以 `Gravity` 表示的对齐方式。
     */
    override var textGravity: Int = android.view.Gravity.CENTER
        set(value) { field = value; invalidate() }
    @ColorInt var badgeBackgroundColor: Int = Color.RED
    @ColorInt var badgeTextColor: Int = Color.WHITE
    @ColorInt var badgeBorderColor: Int? = null
    var badgeBorderWidth: Float = 0f
    /**
     * [EN] The dot radius in dp (`cylBadgeRadius`). [CN] 红点半径（dp）。
     */
    var badgeRadius: Float = 4f
        set(value) { field = value; requestLayout(); invalidate() }
    var badgeCornerRadius: Float? = null
        set(value) { field = value; invalidate() }
    var badgeFont: CYLFont = CYLFont(9f, bold = true)
        set(value) { field = value; requestLayout(); invalidate() }
    var badgeMargin: Float = 8f
        set(value) { field = value; requestLayout(); invalidate() }
    /** [EN] A text badge's smallest size (dp); a dot ignores it. [CN] 文字角标的最小尺寸（dp）；红点忽略。 */
    var badgeMinimumSize: CYLSize = CYLSize.zero
        set(value) { field = value; requestLayout(); invalidate() }
    /** [EN] The space around the text (dp); once set it replaces `badgeMargin`, and unequal sides move the text. null: unset. [CN] 文字四周的内边距（dp）；一旦设置即取代 `badgeMargin`，两侧不等时文字偏移。null：未设置。 */
    var badgeContentInsets: CYLEdgeInsets? = null
        set(value) { field = value; requestLayout(); invalidate() }
    /** [EN] Spans laid over the font and text color, for drawing and sizing. [CN] 叠加在字体与文字颜色之上的 span，用于绘制与量尺寸。 */
    var badgeTextAttributes: List<CharacterStyle>? = null
        set(value) { field = value; requestLayout(); invalidate() }
    private var refreshing = false

    /**
     * [EN] A badge in its host's parent overlay is not laid out by that parent: when its text or font changes, it measures
     *      itself again and goes back to the host's corner, so it always fits its text ("3", "99+", "new").
     * [CN] 位于宿主父视图 overlay 中的角标不由该父视图布局：文字或字体变化时自己重新测量并回到宿主角落，因此始终适配文字（"3"、"99+"、"new"）。
     */
    override fun requestLayout() {
        super.requestLayout()
        val host = host ?: return
        if (refreshing || host.cylBadgeState.overlayHost == null) return
        refreshing = true
        try { host.cylRefreshBadge() } finally { refreshing = false }
    }
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val textPaint = TextPaint()

    // [EN] The reused paint takes the complete style each time, so nothing stays from removed text attributes. [CN] 复用的画笔每次写入完整样式，取消的文字属性不会残留。
    private fun styledTextPaint(): TextPaint = textPaint.apply {
        reset()
        isAntiAlias = true
        textAlign = Paint.Align.CENTER
        textSize = android.util.TypedValue.applyDimension(android.util.TypedValue.COMPLEX_UNIT_SP, badgeFont.size, resources.displayMetrics)
        typeface = badgeFont.typeface ?: if (badgeFont.bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
        color = badgeTextColor
        badgeTextAttributes?.forEach { it.updateDrawState(this) }
    }

    // [EN] A negative or non-finite length counts as 0. [CN] 负数或非有限长度按 0 处理。
    private fun px(dp: Float): Float = if (dp.isFinite()) maxOf(0f, dp) * density else 0f
    private val density get() = resources.displayMetrics.density

    /**
     * [EN] A dot when the text is empty. [CN] 文字为空时为红点。
     */
    val isDot: Boolean get() = text.isNullOrEmpty()

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        if (isDot) {
            val size = (badgeRadius * 2 * density).toInt()
            setMeasuredDimension(size, size)
            return
        }
        val paint = styledTextPaint()
        // [EN] As iOS (`-cyl_adjustLabelWidth:` and `-cyl_addMargin`): the text's size plus `badgeMargin` once in each
        //      direction, never narrower than tall. [CN] 与 iOS 相同（`-cyl_adjustLabelWidth:` 与 `-cyl_addMargin`）：文字尺寸在两个方向各加一次
        //      `badgeMargin`，宽度不小于高度。
        //      Content insets, once set, take the margin's place; the minimum size is a floor. [CN] 一旦设置内边距即取代边距；最小尺寸为下限。
        val insets = badgeContentInsets
        val horizontalSpace = if (insets == null) badgeMargin * density else px(insets.left) + px(insets.right)
        val verticalSpace = if (insets == null) badgeMargin * density else px(insets.top) + px(insets.bottom)
        val height = maxOf((kotlin.math.ceil(paint.fontSpacing) + verticalSpace).toInt(), px(badgeMinimumSize.height).toInt())
        val textWidth = (kotlin.math.ceil(paint.measureText(text)) + horizontalSpace).toInt()
        setMeasuredDimension(maxOf(height, textWidth, px(badgeMinimumSize.width).toInt()), height)
    }

    private val rect = RectF()

    override fun onDraw(canvas: Canvas) {
        rect.set(0f, 0f, width.toFloat(), height.toFloat())
        val radius = badgeCornerRadius?.let { it * density } ?: (height / 2f)
        paint.style = Paint.Style.FILL
        paint.color = badgeBackgroundColor
        canvas.drawRoundRect(rect, radius, radius, paint)
        val borderColor = badgeBorderColor
        if (borderColor != null && badgeBorderWidth > 0) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = badgeBorderWidth * density
            paint.color = borderColor
            rect.inset(paint.strokeWidth / 2, paint.strokeWidth / 2)
            canvas.drawRoundRect(rect, radius, radius, paint)
        }
        if (!isDot) {
            val (x, y) = textOrigin()
            canvas.drawText(text ?: "", x, y, textPaint)
        }
    }

    /** [EN] The text's centre x and baseline y in px; it also styles the paint. [CN] 文字中心的 x 与基线 y（px）；同时设置画笔样式。 */
    internal fun textOrigin(): Pair<Float, Float> {
        val paint = styledTextPaint()
        val insets = badgeContentInsets
        val left = if (insets == null) badgeMargin * density / 2 else px(insets.left)
        val right = if (insets == null) badgeMargin * density / 2 else px(insets.right)
        val top = if (insets == null) 0f else px(insets.top)
        val bottom = if (insets == null) 0f else px(insets.bottom)
        val half = paint.measureText(text ?: "") / 2
        val x = when (textGravity and android.view.Gravity.HORIZONTAL_GRAVITY_MASK) {
            android.view.Gravity.START, android.view.Gravity.LEFT -> left + half
            android.view.Gravity.END, android.view.Gravity.RIGHT -> width - right - half
            else -> width / 2f + if (insets == null) 0f else (left - right) / 2
        }
        val y = height / 2f - (paint.descent() + paint.ascent()) / 2 + (top - bottom) / 2 + paint.baselineShift
        return x to y
    }

    private var running: android.animation.Animator? = null

    /**
     * [EN] Stops the running animation and resets the transform. [CN] 停止正在播放的动画并重置变换。
     */
    fun stopAnimation() {
        running?.cancel()
        running = null
        scaleX = 1f; scaleY = 1f; translationX = 0f; translationY = 0f; alpha = 1f; rotationX = 0f; rotation = 0f; rotationY = 0f
    }

    /**
     * [EN] Plays `type` (the iOS `CYLBadgeAnimationType`): scale, shake, bounce and breathe repeat until the badge is cleared
     *      or another animation plays; left-right, right-left, fade-in, rolling and scale play once. None: nothing.
     * [CN] 播放 `type`（iOS 的 `CYLBadgeAnimationType`）：缩放、摇晃、弹跳与呼吸一直重复到角标清除或播放其他动画；左右、右左、淡入、滚动与缩放只播放一次。
     */
    fun play(type: CYLEnums.CYLBadgeAnimationType) {
        stopAnimation()
        // [EN] Badge debugging build option (docs/Badge-Debugging.md): `-PcylBadgeAnimationDisabled=true` turns badge
        //      animations off, so a screenshot shows the badge at its laid-out place. Never ship a release with it.
        // [CN] 角标调试编译选项（docs/Badge-Debugging.md）：`-PcylBadgeAnimationDisabled=true` 关闭角标动画，截图中的角标就在布局位置。不要在发布版本中开启。
        if (badgeAnimationDisabled(context)) return
        val forever = ObjectAnimator.INFINITE
        val animator: android.animation.Animator = when (type) {
            CYLEnums.CYLBadgeAnimationType.None -> return
            CYLEnums.CYLBadgeAnimationType.Scale -> ObjectAnimator.ofPropertyValuesHolder(this, PropertyValuesHolder.ofFloat(SCALE_X, 1.4f, 0.6f), PropertyValuesHolder.ofFloat(SCALE_Y, 1.4f, 0.6f)).setDuration(1000).apply { repeatCount = forever; repeatMode = ObjectAnimator.REVERSE }
            CYLEnums.CYLBadgeAnimationType.Shake -> ObjectAnimator.ofFloat(this, TRANSLATION_X, 0f, -6f * density, 6f * density, -4f * density, 4f * density, 0f).setDuration(1000).apply { repeatCount = forever }
            CYLEnums.CYLBadgeAnimationType.Bounce -> ObjectAnimator.ofFloat(this, TRANSLATION_Y, 0f, -8f * density, 0f, -4f * density, 0f).setDuration(1000).apply { repeatCount = forever }
            CYLEnums.CYLBadgeAnimationType.Breathe -> ObjectAnimator.ofFloat(this, ALPHA, 1f, 0.1f, 1f).setDuration(1200).apply { repeatCount = forever }
            CYLEnums.CYLBadgeAnimationType.LeftRightOnce -> ObjectAnimator.ofFloat(this, TRANSLATION_X, -10f * density, 0f).setDuration(400)
            CYLEnums.CYLBadgeAnimationType.RightLeftOnce -> ObjectAnimator.ofFloat(this, TRANSLATION_X, 10f * density, 0f).setDuration(400)
            CYLEnums.CYLBadgeAnimationType.FadeInOnce -> ObjectAnimator.ofFloat(this, ALPHA, 0f, 1f).setDuration(400)
            CYLEnums.CYLBadgeAnimationType.RollingOnce -> ObjectAnimator.ofFloat(this, ROTATION_X, 90f, 0f).setDuration(400)
            CYLEnums.CYLBadgeAnimationType.ScaleOnce -> ObjectAnimator.ofPropertyValuesHolder(this, PropertyValuesHolder.ofFloat(SCALE_X, 0f, 1f), PropertyValuesHolder.ofFloat(SCALE_Y, 0f, 1f)).setDuration(300).apply { interpolator = OvershootInterpolator() }
        }
        runAndReport(animator, type)
    }

    /**
     * [EN] Starts [animator] and reports its moments on the badge's host view through CYLDeallocBlockExecutor: `cyl.badge.animationDidStart`
     *      now, `cyl.badge.animationDidStop` when it ends (`finished` true) or is cancelled (`finished` false). [CN] 启动 [animator]，并通过
     *      CYLDeallocBlockExecutor 在角标的宿主视图上报告时机：现在发出 `cyl.badge.animationDidStart`，结束（`finished` 为 true）或取消（为 false）时发出
     *      `cyl.badge.animationDidStop`。
     */
    private fun runAndReport(animator: android.animation.Animator, type: CYLEnums.CYLBadgeAnimationType?) {
        running = animator
        var cancelled = false
        animator.addListener(object : android.animation.AnimatorListenerAdapter() {
            override fun onAnimationCancel(a: android.animation.Animator) { cancelled = true }
            override fun onAnimationEnd(a: android.animation.Animator) {
                host?.cylPostBadgeEvent(BadgeEvents.animationDidStop, mapOf("finished" to !cancelled))
            }
        })
        animator.start()
        host?.cylPostBadgeEvent(BadgeEvents.animationDidStart, mapOf("animationType" to type?.name))
    }

    /**
     * [EN] Plays a custom `animator` on the badge (the iOS factory animations); `stopAnimation` stops it. [CN] 在角标上播放自定义 `animator`（iOS 的工厂动画）；`stopAnimation` 会停止它。
     */
    fun playAnimator(animator: android.animation.Animator) {
        stopAnimation()
        if (badgeAnimationDisabled(context)) return
        runAndReport(animator, null)
    }

    override fun onDetachedFromWindow() {
        stopAnimation()
        super.onDetachedFromWindow()
    }
}

/**
 * [EN] `UIView (CYLBadgeExtention)` / `CYLBadgeProtocol`: a badge on any view, through Kotlin extension properties and
 *      functions with the iOS names. The badge is added to the view's parent (`cylGetActualBadgeSuperView`) and placed at
 *      the view's top-right corner, moved by `cylBadgeCenterOffset`.
 * [CN] `UIView (CYLBadgeExtention)` / `CYLBadgeProtocol`：任何视图上的角标，通过与 iOS 同名的 Kotlin 扩展属性与函数实现。角标添加到视图的
 *      父视图（`cylGetActualBadgeSuperView`），位于视图右上角，可用 `cylBadgeCenterOffset` 移动。
 */
class CYLBadgeState internal constructor() {
    var badge: CYLBadgeView? = null
    /**
     * [EN] The parent whose overlay holds the badge of a view that cannot hold children. [CN] 不能包含子视图的视图，其角标所在 overlay 的父视图。
     */
    internal var overlayHost: ViewGroup? = null
    /**
     * [EN] true: in a right-to-left layout the badge of this view (drawn in the parent's overlay) sits on the top left corner, the trailing one,
     *      with `centerOffset.horizontal` mirrored. false (default): always top right. CYLAnimatedItemView sets it on its badge anchor.
     * [CN] true：从右到左的布局中，本视图的角标（画在父视图 overlay 中）位于左上角（后缘），`centerOffset.horizontal` 随之镜像。false（默认）：始终在右上角。
     *      CYLAnimatedItemView 在其角标锚点上开启。
     */
    var mirrorsInRightToLeft: Boolean = false
    internal var followsLayout = false
    var value: String? = null
    var paused = false
    var style = CYLEnums.CYLBadgeStyle.RedDot
    var animationType = CYLEnums.CYLBadgeAnimationType.None
    // [EN] A value set on the view wins over `CYLBadgeAppearance.globalAppearance` (#425); null follows it. [CN] 视图上设置的值优先于全局外观（#425）；null 跟随全局外观。
    private val global get() = CYLBadgeAppearance.globalAppearance
    internal var explicitMaximumBadgeNumber: Int? = null
    internal var explicitCenterOffset: CYLOffset? = null
    internal var explicitMargin: Float? = null
    internal var explicitRadius: Float? = null
    internal var explicitCornerRadius: Float? = null
    internal var explicitFont: CYLFont? = null
    internal var explicitBackgroundColor: Int? = null
    internal var explicitTextColor: Int? = null
    internal var explicitBorderColor: Int? = null
    internal var explicitBorderWidth: Float? = null
    internal var minimumSize: CYLSize = CYLSize.zero
    internal var contentInsets: CYLEdgeInsets? = null
    internal var textAttributes: List<CharacterStyle>? = null
    internal var accessibilityDescription: String? = null
    var maximumBadgeNumber: Int get() = explicitMaximumBadgeNumber ?: global.maximumBadgeNumber; set(value) { explicitMaximumBadgeNumber = value }
    var centerOffset: CYLOffset get() = explicitCenterOffset ?: global.centerOffset; set(value) { explicitCenterOffset = value }
    var margin: Float get() = explicitMargin ?: global.margin; set(value) { explicitMargin = value }
    var radius: Float get() = explicitRadius ?: global.radius; set(value) { explicitRadius = value }
    var cornerRadius: Float? get() = explicitCornerRadius ?: global.cornerRadius.takeIf { it > 0 }; set(value) { explicitCornerRadius = value }
    var font: CYLFont get() = explicitFont ?: global.font; set(value) { explicitFont = value }
    var backgroundColor: Int get() = explicitBackgroundColor ?: global.backgroundColor; set(value) { explicitBackgroundColor = value }
    var textColor: Int get() = explicitTextColor ?: global.textColor; set(value) { explicitTextColor = value }
    var borderColor: Int? get() = explicitBorderColor ?: global.borderColor; set(value) { explicitBorderColor = value }
    var borderWidth: Float get() = explicitBorderWidth ?: global.borderWidth; set(value) { explicitBorderWidth = value }
    var respectsReduceMotion = true
    var hostReplacedByIconView = false
    var keepShowingPlusButtonLabel = false
    var delayIfNeededForSeconds = 0.0
}

private val badgeStates = java.util.WeakHashMap<View, CYLBadgeState>()

/**
 * [EN] The badge state of a view (created on first use). [CN] 视图的角标状态（首次使用时创建）。
 */
val View.cylBadgeState: CYLBadgeState
    get() = synchronized(badgeStates) { badgeStates.getOrPut(this) { CYLBadgeState() } }

/**
 * [EN] `CYLBadgeAccessibilityDescription()`: what TalkBack says for a badge value, as iOS: "New content" for a dot, "N new
 *      messages" for a number ("99+" too; nothing for 0), the text itself otherwise. In [CYLLocalization.language].
 * [CN] TalkBack 朗读的角标描述，与 iOS 相同：红点为“有新内容”，数字（含“99+”；0 不朗读）为“N 条新消息”，其他为文字本身。
 *      使用 [CYLLocalization.language]。
 */
fun CYLBadgeAccessibilityDescription(context: Context, value: String?): String? = when {
    value == null -> null
    value.isEmpty() -> badgeString(context, "cyl_badge_new_content", "New content")
    Regex("^[0-9]+\\+?$").matches(value) ->
        if ((value.trimEnd('+').toLongOrNull() ?: 0L) > 0L) badgeString(context, "cyl_badge_new_messages", "%1\$s new messages", value) else null
    else -> value
}

/**
 * [EN] `cylBadge`: the badge view, or null before `cylShowBadge`. [CN] 角标视图；`cylShowBadge` 之前为 null。
 */
val View.cylBadge: CYLBadgeView? get() = cylBadgeState.badge

/**
 * [EN] `-cylIsShowBadge`. [CN] 角标是否显示。
 */
fun View.cylIsShowBadge(): Boolean = cylBadgeState.badge?.visibility == View.VISIBLE

/**
 * [EN] `-cylShowBadge`: a red dot. [CN] 显示红点。
 */
fun View.cylShowBadge() = cylShowBadgeValue("", cylBadgeState.animationType)

/**
 * [EN] `-cylShowBadgeValue:`: "" a dot, a number (capped), or a text. [CN] "" 为红点，数字（有上限）或文字。
 */
fun View.cylShowBadgeValue(value: String) = cylShowBadgeValue(value, cylBadgeState.animationType)

/**
 * [EN] `-cylShowBadgeValue:animationType:`. [CN] 显示角标并播放动画。
 */
fun View.cylShowBadgeValue(value: String, animationType: CYLEnums.CYLBadgeAnimationType) {
    val state = cylBadgeState
    state.value = value
    state.animationType = animationType
    val host = cylGetActualBadgeSuperView() ?: return
    val badge = state.badge ?: CYLBadgeView(context).also {
        state.badge = it
        it.host = this
    }
    cylAttachBadge(badge, host)
    val number = value.toIntOrNull()
    badge.text = when {
        value.isEmpty() -> null
        number != null && number > state.maximumBadgeNumber -> "${state.maximumBadgeNumber}+"
        number != null && number <= 0 -> null
        // [EN] "new" / "NEW" are tokens, shown in [CYLLocalization.language], as iOS `-cyl_showNewBadge:`.
        // [CN] "new" / "NEW" 是标记，使用 [CYLLocalization.language] 显示，与 iOS `-cyl_showNewBadge:` 相同。
        value == "new" -> badgeString(context, "cyl_badge_new_lowercase", "new")
        value == "NEW" -> badgeString(context, "cyl_badge_new_uppercase", "NEW")
        else -> value
    }
    if (number != null && number <= 0) {
        cylClearBadge()
        return
    }
    badge.badgeBackgroundColor = state.backgroundColor
    badge.badgeTextColor = state.textColor
    badge.badgeBorderColor = state.borderColor
    badge.badgeBorderWidth = state.borderWidth
    badge.badgeRadius = state.radius
    badge.badgeCornerRadius = state.cornerRadius
    badge.badgeFont = state.font
    badge.badgeMargin = state.margin
    badge.badgeMinimumSize = state.minimumSize
    badge.badgeContentInsets = state.contentInsets
    badge.badgeTextAttributes = state.textAttributes
    cylUpdateBadgeAccessibility(badge, value)
    badge.visibility = if (state.paused) View.INVISIBLE else View.VISIBLE
    cylRefreshBadge()
    val reduceMotion = state.respectsReduceMotion && android.provider.Settings.Global.getFloat(context.contentResolver, android.provider.Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    if (!reduceMotion) badge.play(animationType)
    cylPostBadgeEvent(BadgeEvents.didShow, mapOf("value" to value, "animationType" to animationType.name))
    // [EN] The host is laid out: the badge is ready (at once when it is, on its first layout otherwise). [CN] 宿主已布局：角标就绪（已布局则立即发出，否则在首次布局时）。
    if (isLaidOut) cylPostBadgeEvent(BadgeEvents.didBecomeReady) else addOnLayoutChangeListener(object : View.OnLayoutChangeListener {
        override fun onLayoutChange(v: View, l: Int, t: Int, r: Int, b: Int, ol: Int, ot: Int, oR: Int, ob: Int) {
            v.removeOnLayoutChangeListener(this)
            v.cylPostBadgeEvent(BadgeEvents.didBecomeReady)
        }
    })
}

// [EN] The app's own wording replaces the built-in one; "" writes nothing and takes the badge out of TalkBack. [CN] App 自定义描述取代内置描述；"" 不写任何内容，角标不参与朗读。
private fun View.cylUpdateBadgeAccessibility(badge: CYLBadgeView, value: String?) {
    // [EN] A host that describes its own badge: writing here too would have it read twice. [CN] 宿主自行描述角标：这里再写会被读两遍。
    if (cylBadgeIsDescribedByHost()) {
        badge.contentDescription = null
        badge.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        return
    }
    val custom = cylBadgeState.accessibilityDescription
    badge.contentDescription = if (custom == null) CYLBadgeAccessibilityDescription(context, value) else custom.ifEmpty { null }
    badge.importantForAccessibility = if (custom == "") View.IMPORTANT_FOR_ACCESSIBILITY_NO else View.IMPORTANT_FOR_ACCESSIBILITY_AUTO
}

/**
 * [EN] Posts a badge moment through CYLDeallocBlockExecutor on this view (`LifecycleRegistry.of(view).addCustomCallback(BadgeEvents.didShow)`,
 *      on the tab button's `CYLTabBarItem` through the forward, or `LifecycleCenter.addCustomCallback` for every badge). [CN] 通过
 *      CYLDeallocBlockExecutor 在本视图上发出角标时机事件（可在本视图、经转发在 Tab 按钮的 `CYLTabBarItem` 上监听，或用 `LifecycleCenter` 监听所有角标）。
 */
internal fun View.cylPostBadgeEvent(name: String, userInfo: Map<String, Any?>? = null) {
    LifecycleRegistry.of(this).postLifecycleEvent(name, userInfo)
}

/**
 * [EN] `-cylClearBadge`: removes the badge. [CN] 移除角标。
 */
fun View.cylClearBadge() {
    val state = cylBadgeState
    val had = state.badge != null
    state.badge?.let { badge -> badge.stopAnimation(); cylDetachBadge(badge) }
    state.badge = null
    state.value = null
    state.paused = false
    if (had) cylPostBadgeEvent(BadgeEvents.didClear)
}

/**
 * [EN] Moves this view's badge to [target], which takes over its value, style, appearance values and pause state; this view loses it. Used when a view is
 *      rebuilt (a skin makes new tab buttons): the badge must survive, so the old badge is taken out without a `didClear` and the new one is shown
 *      without an animation. When this view has no badge, only the style that was set on it goes to [target], where [target] has none of its own. Nothing happens when [target] is this view.
 * [CN] 把本视图的角标移到 [target]：值、样式、外观值与暂停状态都由 [target] 接手，本视图不再有角标。视图被重建时使用（换肤会创建新的 Tab 按钮）：
 *      角标必须保留，所以旧角标不发出 `didClear` 就被取走，新角标不播放动画地显示。本视图没有角标时，只把其上设置过、且 [target] 自身没有的样式交给它。[target] 就是本视图时什么也不做。
 */
fun View.cylMoveBadgeTo(target: View) {
    if (target === this) return
    val old = cylBadgeState
    val new = target.cylBadgeState
    val value = old.value
    if (value == null) {
        // [EN] No badge now, but the style set on this view is kept for the next one. Only what was set: the target may have its own.
        // [CN] 此刻没有角标，但本视图上设置的样式要留给下一个。只复制设置过的值：target 可能有自己的样式。
        new.explicitMaximumBadgeNumber = new.explicitMaximumBadgeNumber ?: old.explicitMaximumBadgeNumber
        new.explicitCenterOffset = new.explicitCenterOffset ?: old.explicitCenterOffset
        new.explicitMargin = new.explicitMargin ?: old.explicitMargin
        new.explicitRadius = new.explicitRadius ?: old.explicitRadius
        new.explicitCornerRadius = new.explicitCornerRadius ?: old.explicitCornerRadius
        new.explicitFont = new.explicitFont ?: old.explicitFont
        new.explicitBackgroundColor = new.explicitBackgroundColor ?: old.explicitBackgroundColor
        new.explicitTextColor = new.explicitTextColor ?: old.explicitTextColor
        new.explicitBorderColor = new.explicitBorderColor ?: old.explicitBorderColor
        new.explicitBorderWidth = new.explicitBorderWidth ?: old.explicitBorderWidth
        new.contentInsets = new.contentInsets ?: old.contentInsets
        new.textAttributes = new.textAttributes ?: old.textAttributes
        new.accessibilityDescription = new.accessibilityDescription ?: old.accessibilityDescription
        if (new.minimumSize == CYLSize.zero) new.minimumSize = old.minimumSize
        if (new.style == CYLEnums.CYLBadgeStyle.RedDot) new.style = old.style
        if (!old.respectsReduceMotion) new.respectsReduceMotion = false
        if (old.hostReplacedByIconView) new.hostReplacedByIconView = true
        if (old.keepShowingPlusButtonLabel) new.keepShowingPlusButtonLabel = true
        if (new.delayIfNeededForSeconds == 0.0) new.delayIfNeededForSeconds = old.delayIfNeededForSeconds
        return
    }
    new.explicitMaximumBadgeNumber = old.explicitMaximumBadgeNumber; new.explicitCenterOffset = old.explicitCenterOffset
    new.explicitMargin = old.explicitMargin; new.explicitRadius = old.explicitRadius; new.explicitCornerRadius = old.explicitCornerRadius
    new.explicitFont = old.explicitFont; new.explicitBackgroundColor = old.explicitBackgroundColor; new.explicitTextColor = old.explicitTextColor
    new.explicitBorderColor = old.explicitBorderColor; new.explicitBorderWidth = old.explicitBorderWidth
    new.minimumSize = old.minimumSize; new.contentInsets = old.contentInsets; new.textAttributes = old.textAttributes
    new.accessibilityDescription = old.accessibilityDescription; new.style = old.style
    new.respectsReduceMotion = old.respectsReduceMotion; new.hostReplacedByIconView = old.hostReplacedByIconView
    new.keepShowingPlusButtonLabel = old.keepShowingPlusButtonLabel; new.delayIfNeededForSeconds = old.delayIfNeededForSeconds
    val paused = old.paused
    old.badge?.let { badge -> badge.stopAnimation(); cylDetachBadge(badge) }
    old.badge = null; old.value = null; old.paused = false
    target.cylShowBadgeValue(value, CYLEnums.CYLBadgeAnimationType.None)
    if (paused) target.cylPauseBadge()
}

/**
 * [EN] `-cylResumeBadge`: shows a paused badge again. [CN] 重新显示暂停的角标。
 */
fun View.cylResumeBadge() {
    val state = cylBadgeState
    state.paused = false
    state.badge?.visibility = View.VISIBLE
}

/**
 * [EN] `-cylIsPauseBadge`: hidden but kept (e.g. the selected tab with `cyl_hidesBadgeOfSelectedTab`). [CN] 是否暂停（隐藏但保留）。
 */
fun View.cylIsPauseBadge(): Boolean = cylBadgeState.paused

/**
 * [EN] Hides the badge without removing it (the iOS "pause"). [CN] 隐藏但不移除角标（iOS 的“暂停”）。
 */
fun View.cylPauseBadge() {
    val state = cylBadgeState
    state.paused = true
    state.badge?.visibility = View.INVISIBLE
}

/**
 * [EN] `-cylIsHidden`: the view or one of its parents is hidden. [CN] 视图或其父视图是否隐藏。
 */
fun View.cylIsHidden(): Boolean {
    var view: View? = this
    while (view != null) {
        if (view.visibility != View.VISIBLE) return true
        view = view.parent as? View
    }
    return false
}

/**
 * [EN] `-cylGetActualBadgeSuperView`: the parent the badge is added to. [CN] 角标实际添加到的父视图。
 */
fun View.cylGetActualBadgeSuperView(): ViewGroup? = (this as? CYLBadgeHosting)?.cylBadgeAnchorView ?: (parent as? ViewGroup)

/**
 * [EN] A view that names the view its badge is added to (owner answer to the Android extraction question, docs/Animated-Item-Badge-CrossPlatform.md:
 *      the same `CYLBadgeHosting` as iOS, so `:cylbadge` never names a tab bar class). The tab button and the plus button adopt it.
 *      Requirements only; a new member of this released interface is always optional (a default implementation).
 * [CN] 给出其角标所加到的视图的视图（对 Android 抽离问题的回答，见 docs/Animated-Item-Badge-CrossPlatform.md：与 iOS 相同的 `CYLBadgeHosting`，
 *      因此 `:cylbadge` 从不提到 TabBar 的类）。Tab 按钮与加号按钮遵守它。这里只有要求；此接口发布后新增的成员一律是可选的（带默认实现）。
 */
interface CYLBadgeHosting {
    /** [EN] The view the badge is added to. [CN] 角标所加到的视图。 */
    val cylBadgeAnchorView: ViewGroup

    /** [EN] The view the badge is placed against, the icon; default the host itself. [CN] 角标对齐的视图，即图标；默认是宿主自身。 */
    val cylBadgeIconView: View get() = cylBadgeAnchorView

    /**
     * [EN] true: the host places its badge itself in its own layout (the plus button), so the badge gets no margins; default false.
     * [CN] true：宿主在自己的布局中放置角标（加号按钮），因此角标没有外边距；默认 false。
     */
    val cylBadgePlacesBadge: Boolean get() = false

    /**
     * [EN] true while the host puts the badge description into its own `contentDescription` (iOS `cylBadgeHostDescribesBadge`): the badge
     *      component then writes no description on the badge view and takes it out of TalkBack, so the badge is not read twice. Default false.
     *      Read each time the badge is shown or its description changes, on this host for the badge on its `cylBadgeAnchorView`.
     * [CN] 宿主把角标描述写进自己的 `contentDescription` 时为 true（iOS 的 `cylBadgeHostDescribesBadge`）：此时角标组件不在角标视图上写描述，
     *      并让它不参与 TalkBack 朗读，角标不会被读两遍。默认 false。每次显示角标或其描述变化时读取，针对本宿主 `cylBadgeAnchorView` 上的角标。
     */
    val cylBadgeHostDescribesBadge: Boolean get() = false
}

/**
 * [EN] Whether a host describes the badge shown on this view itself: this view or one of its ancestors is a [CYLBadgeHosting] whose
 *      `cylBadgeAnchorView` is this view and whose `cylBadgeHostDescribesBadge` is true (an animated item, or a cell around it).
 * [CN] 是否有宿主自行描述显示在本视图上的角标：本视图或其某个祖先是 [CYLBadgeHosting]，其 `cylBadgeAnchorView` 就是本视图，且
 *      `cylBadgeHostDescribesBadge` 为 true（动效 item，或包着它的 cell）。
 */
internal fun View.cylBadgeIsDescribedByHost(): Boolean {
    var view: View? = this
    while (view != null) {
        val host = view as? CYLBadgeHosting
        if (host != null && host.cylBadgeAnchorView === this && host.cylBadgeHostDescribesBadge) return true
        view = view.parent as? View
    }
    return false
}

/**
 * [EN] `-cylIsReady`: the view is laid out. [CN] 视图已布局。
 */
fun View.cylIsReady(): Boolean = width > 0 && height > 0

/**
 * [EN] `-cylFindBarButtonContentView`: this view (Android bar buttons are plain views). [CN] 本视图（Android 的栏按钮即普通视图）。
 */
fun View.cylFindBarButtonContentView(): View = this

/**
 * [EN] Adds the badge to `host`. A tab button or the plus button holds it as a child. Any other view (an `ImageView`, a
 *      label) cannot, so, as on iOS where the badge is a subview of the view above everything, it goes into the parent's
 *      overlay: drawn above the parent's children, never laid out by the parent (a `LinearLayout` would otherwise place
 *      it after the other children), and moved with the view whenever it is laid out.
 * [CN] 把角标添加到 `host`。Tab 按钮或 PlusButton 把它作为子视图。其他视图（`ImageView`、文字）不能包含子视图，因此与 iOS 角标是视图的子视图、
 *      位于最上层一样，放入父视图的 overlay：绘制在父视图所有子视图之上，不参与父视图的布局（否则 `LinearLayout` 会把它排在其他子视图后面），
 *      并在视图每次布局时跟随移动。
 */
private fun View.cylAttachBadge(badge: CYLBadgeView, host: ViewGroup) {
    val state = cylBadgeState
    if (host === this) {
        if (badge.parent !== host) {
            cylDetachBadge(badge)
            host.addView(badge, ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        }
        return
    }
    if (state.overlayHost !== host) {
        cylDetachBadge(badge)
        host.overlay.add(badge)
        state.overlayHost = host
    }
    if (!state.followsLayout) {
        state.followsLayout = true
        addOnLayoutChangeListener { view, _, _, _, _, _, _, _, _ -> view.cylRefreshBadge() }
    }
}

private fun View.cylDetachBadge(badge: CYLBadgeView) {
    val state = cylBadgeState
    state.overlayHost?.let { overlayHost -> overlayHost.overlay.remove(badge); state.overlayHost = null }
    (badge.parent as? ViewGroup)?.removeView(badge)
}

/**
 * [EN] `-[UIView cyl_layoutBadgeAtTopRightCorner]`: the badge's left and top for an anchor whose top-right corner is
 *      (`anchorRight`, `anchorTop`): its center at (right + 2, top) plus `cylBadgeCenterOffset`, as on iOS.
 * [CN] 锚点右上角为 (`anchorRight`, `anchorTop`) 时角标的 left 与 top：中心位于 (right + 2, top) 再加上 `cylBadgeCenterOffset`，与 iOS 相同。
 */
fun cylBadgeOrigin(anchorRight: Int, anchorTop: Int, badge: View, offset: CYLOffset, density: Float): Pair<Int, Int> {
    val left = (anchorRight + CYL_BADGE_CORNER_GAP_DP * density - badge.measuredWidth / 2f + offset.horizontal * density).toInt()
    val top = (anchorTop - badge.measuredHeight / 2f + offset.vertical * density).toInt()
    return left to top
}

/**
 * [EN] iOS puts a badge's center 2 pt right of its host's right edge. [CN] iOS 把角标中心放在宿主右边缘右侧 2 pt 处。
 */
const val CYL_BADGE_CORNER_GAP_DP = 2f

/**
 * [EN] `-cylRefreshBadge`: places the badge at the top-right corner plus `cylBadgeCenterOffset`. [CN] 把角标放到右上角并加上偏移。
 */
fun View.cylRefreshBadge() {
    val state = cylBadgeState
    val badge = state.badge ?: return
    badge.measure(View.MeasureSpec.UNSPECIFIED, View.MeasureSpec.UNSPECIFIED)
    val density = resources.displayMetrics.density
    state.overlayHost?.let {
        // [EN] In the parent's overlay: the view's top-right corner in the parent's coordinates. [CN] 在父视图的 overlay 中：视图右上角在父视图中的坐标。
        val (trailingLeft, top) = cylBadgeOrigin(right, top, badge, state.centerOffset, density)
        // [EN] Mirrored around the view's centre for the top left corner. [CN] 以视图中线镜像到左上角。
        val left = if (state.mirrorsInRightToLeft && layoutDirection == View.LAYOUT_DIRECTION_RTL) this.left + right - trailingLeft - badge.measuredWidth else trailingLeft
        badge.layout(left, top, left + badge.measuredWidth, top + badge.measuredHeight)
        return
    }
    val host = badge.parent as? ViewGroup ?: return
    val anchor = (this as? CYLBadgeHosting)?.cylBadgeIconView ?: this
    val anchorRight = if (host === this) anchor.right else right
    val anchorTop = if (host === this) anchor.top else top
    // [EN] The plus button places its badge itself (the host's own layout, `cylBadgePlacesBadge`), with no margins: margins make the FrameLayout
    //      measure itself around the badge, so each new badge value widened the button by half a badge and stretched its image.
    // [CN] PlusButton 自己放置角标（`CYLPlusButton.onLayout`），不使用 margin：margin 会让 FrameLayout 把角标计入自身尺寸，每次角标变化都会把按钮
    //      加宽半个角标并拉伸图片。
    if (host is CYLBadgeHosting && host.cylBadgePlacesBadge) {
        (badge.layoutParams as? ViewGroup.MarginLayoutParams)?.let { params -> params.setMargins(0, 0, 0, 0); badge.layoutParams = params }
        host.requestLayout()
        badge.bringToFront()
        return
    }
    val params = badge.layoutParams as? FrameLayout.LayoutParams ?: FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
    params.leftMargin = (anchorRight - badge.measuredWidth / 2 + state.centerOffset.horizontal * density).toInt()
    params.topMargin = (anchorTop - badge.measuredHeight / 2 + state.centerOffset.vertical * density).toInt()
    if (host is FrameLayout) badge.layoutParams = params
    else badge.layout(params.leftMargin, params.topMargin, params.leftMargin + badge.measuredWidth, params.topMargin + badge.measuredHeight)
    badge.bringToFront()
}

/**
 * [EN] `-cylResetBadgeAppearance`: drops the values set on this view, so it follows `CYLBadgeAppearance` again. [CN] 清除本视图上设置的值，重新跟随 `CYLBadgeAppearance`。
 */
fun View.cylResetBadgeAppearance() {
    val state = cylBadgeState
    state.explicitBackgroundColor = null; state.explicitTextColor = null; state.explicitBorderColor = null; state.explicitBorderWidth = null
    state.explicitRadius = null; state.explicitCornerRadius = null; state.explicitFont = null; state.explicitMargin = null; state.explicitCenterOffset = null
    state.explicitMaximumBadgeNumber = null
    state.value?.let { cylShowBadgeValue(it, CYLEnums.CYLBadgeAnimationType.None) }
}

/**
 * [EN] `-cylResetBadgeAttributes:`: the named style keys ([CYLBadgeAttributeKey]) go back to their defaults on this view. Applied at the next show,
 *      the description at once. [CN] 让指定的样式键在本视图上恢复默认值。下次显示时生效，描述立即生效。
 */
fun View.cylResetBadgeAttributes(names: Collection<String>) {
    val state = cylBadgeState
    for (name in names) {
        when (name) {
            CYLBadgeAttributeKey.COLOR -> state.explicitBackgroundColor = null
            CYLBadgeAttributeKey.TEXT_COLOR -> state.explicitTextColor = null
            CYLBadgeAttributeKey.FONT -> state.explicitFont = null
            CYLBadgeAttributeKey.RADIUS -> state.explicitRadius = null
            CYLBadgeAttributeKey.CENTER_OFFSET -> state.explicitCenterOffset = null
            CYLBadgeAttributeKey.MAXIMUM_NUMBER -> state.explicitMaximumBadgeNumber = null
            CYLBadgeAttributeKey.BORDER_COLOR -> state.explicitBorderColor = null
            CYLBadgeAttributeKey.BORDER_WIDTH -> state.explicitBorderWidth = null
            CYLBadgeAttributeKey.RESPECTS_REDUCE_MOTION -> state.respectsReduceMotion = true
            CYLBadgeAttributeKey.MINIMUM_SIZE -> state.minimumSize = CYLSize.zero
            CYLBadgeAttributeKey.CONTENT_INSETS -> state.contentInsets = null
            CYLBadgeAttributeKey.ACCESSIBILITY_DESCRIPTION -> cylBadgeAccessibilityDescription = null
        }
    }
}

// MARK: - CYLBadgeProtocol properties 属性

/** [EN] A text badge's smallest size (dp); zero: no limit. A dot ignores it. Applied at the next show. [CN] 文字角标的最小尺寸（dp）；零表示不限。红点忽略。下次显示时生效。 */
var View.cylBadgeMinimumSize: CYLSize
    get() = cylBadgeState.minimumSize
    set(value) { cylBadgeState.minimumSize = value }
/** [EN] The space around a text badge's text (dp); once set, even to zero, it replaces `cylBadgeMargin`. null: unset. Applied at the next show. [CN] 文字角标的内边距（dp）；一旦设置（即使为零）即取代 `cylBadgeMargin`。null：未设置。下次显示时生效。 */
var View.cylBadgeContentInsets: CYLEdgeInsets?
    get() = cylBadgeState.contentInsets
    set(value) { cylBadgeState.contentInsets = value }
/** [EN] Android's text attributes: spans laid over the font and text color (they win), used for drawing and sizing. No style key. Applied at the next show. [CN] Android 的文字属性：叠加在字体与文字颜色之上的 span（以它为准），用于绘制与量尺寸。没有样式键。下次显示时生效。 */
var View.cylBadgeTextAttributes: List<CharacterStyle>?
    get() = cylBadgeState.textAttributes
    set(value) { cylBadgeState.textAttributes = value }
/** [EN] What TalkBack says for the badge; "": nothing; null: the built-in wording. Applied at once. [CN] TalkBack 对角标的朗读内容；""：不朗读；null：内置描述。立即生效。 */
var View.cylBadgeAccessibilityDescription: String?
    get() = cylBadgeState.accessibilityDescription
    set(value) {
        val state = cylBadgeState
        state.accessibilityDescription = value
        state.badge?.let { cylUpdateBadgeAccessibility(it, state.value) }
    }

var View.cylBadgeBackgroundColor: Int
    get() = cylBadgeState.backgroundColor
    set(value) { cylBadgeState.backgroundColor = value; cylBadge?.badgeBackgroundColor = value; cylBadge?.invalidate() }
var View.cylBadgeTextColor: Int
    get() = cylBadgeState.textColor
    set(value) { cylBadgeState.textColor = value; cylBadge?.badgeTextColor = value; cylBadge?.invalidate() }
var View.cylBadgeBorderColor: Int?
    get() = cylBadgeState.borderColor
    set(value) { cylBadgeState.borderColor = value; cylBadge?.badgeBorderColor = value; cylBadge?.invalidate() }
var View.cylBadgeBorderWidth: Float
    get() = cylBadgeState.borderWidth
    set(value) { cylBadgeState.borderWidth = value; cylBadge?.badgeBorderWidth = value; cylBadge?.invalidate() }
var View.cylBadgeFont: CYLFont
    get() = cylBadgeState.font
    set(value) { cylBadgeState.font = value; cylBadge?.badgeFont = value; cylBadge?.requestLayout() }
var View.cylBadgeCenterOffset: CYLOffset
    get() = cylBadgeState.centerOffset
    set(value) { cylBadgeState.centerOffset = value; cylRefreshBadge() }
var View.cylBadgeAnimationType: CYLEnums.CYLBadgeAnimationType
    get() = cylBadgeState.animationType
    set(value) { cylBadgeState.animationType = value }
var View.cylBadgeMaximumBadgeNumber: Int
    get() = cylBadgeState.maximumBadgeNumber
    set(value) { cylBadgeState.maximumBadgeNumber = value; cylBadgeState.value?.let { cylShowBadgeValue(it, CYLEnums.CYLBadgeAnimationType.None) } }
var View.cylBadgeRadius: Float
    get() = cylBadgeState.radius
    set(value) { cylBadgeState.radius = value; cylBadge?.badgeRadius = value; cylBadge?.requestLayout() }
var View.cylBadgeMargin: Float
    get() = cylBadgeState.margin
    set(value) { cylBadgeState.margin = value; cylBadge?.badgeMargin = value; cylBadge?.requestLayout() }
var View.cylBadgeCornerRadius: Float?
    get() = cylBadgeState.cornerRadius
    set(value) { cylBadgeState.cornerRadius = value; cylBadge?.badgeCornerRadius = value; cylBadge?.invalidate() }
var View.cylBadgeRespectsReduceMotion: Boolean
    get() = cylBadgeState.respectsReduceMotion
    set(value) { cylBadgeState.respectsReduceMotion = value }
var View.cylBadgeHostReplacedByIconView: Boolean
    get() = cylBadgeState.hostReplacedByIconView
    set(value) { cylBadgeState.hostReplacedByIconView = value }
var View.cylKeepShowingPlusButtonLabel: Boolean
    get() = cylBadgeState.keepShowingPlusButtonLabel
    set(value) { cylBadgeState.keepShowingPlusButtonLabel = value }
/**
 * [EN] `cylDelayIfNeededForSeconds`: iOS delays the badge until the tab bar is laid out; Android lays out synchronously, so the value is kept only. [CN] iOS 延迟到 TabBar 布局完成；Android 同步布局，只保存该值。
 */
var View.cylDelayIfNeededForSeconds: Double
    get() = cylBadgeState.delayIfNeededForSeconds
    set(value) { cylBadgeState.delayIfNeededForSeconds = value }
/**
 * [EN] `cylBadgeFrame`: the badge's frame in its parent, in px. [CN] 角标在父视图中的位置（px）。
 */
val View.cylBadgeFrame: RectF
    get() = cylBadge?.let { RectF(it.left.toFloat(), it.top.toFloat(), it.right.toFloat(), it.bottom.toFloat()) } ?: RectF()
