package com.cyl.tabbar

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Outline
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.Region
import android.graphics.drawable.Animatable
import android.graphics.drawable.Drawable
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.os.Build
import android.provider.Settings
import android.text.TextPaint
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.InputDevice
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.view.accessibility.AccessibilityNodeInfo
import android.view.animation.PathInterpolator
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.OnBackPressedCallback
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.drawable.DrawableCompat
import androidx.core.view.AccessibilityDelegateCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import kotlin.math.max
import kotlin.math.min

/**
 * [EN] One row of the tab card (docs/Tab-Card.md, "Item model"): the long-press popup of a tab and of the plus button shows these. The card
 *      has no appearance keys: supplying items is the only switch. A row of kind [CYLEnums.CYLTabCardItemKind.Create] gets the library's own icon (a filled
 *      circle with a plus, in the title color); a disabled row is dimmed and does nothing. `action` runs after the card is gone.
 * [CN] 卡片的一行（docs/Tab-Card.md，「Item model」）：Tab 与 PlusButton 的长按弹窗显示它。卡片没有外观配置键：提供 items 是唯一的开关。
 *      [CYLEnums.CYLTabCardItemKind.Create] 类型的行使用库自己绘制的图标（标题颜色的实心圆加加号）；禁用的行变暗且不响应。`action` 在卡片消失之后执行。
 */
class CYLTabCardItem @JvmOverloads constructor(
    val identifier: String,
    val title: CharSequence,
    var image: Drawable? = null,
    var showsUnreadDot: Boolean = false,
    var isEnabled: Boolean = true,
    var kind: CYLEnums.CYLTabCardItemKind = CYLEnums.CYLTabCardItemKind.Normal,
    var action: ((CYLTabCardItem) -> Unit)? = null,
) {
    /**
     * [EN] Whether the row shows the unread dot: `showsUnreadDot` on a normal row (a create row has no dot).
     * [CN] 该行是否显示未读圆点：普通行的 `showsUnreadDot`（create 行没有圆点）。
     */
    val hasUnreadDot: Boolean get() = kind == CYLEnums.CYLTabCardItemKind.Normal && showsUnreadDot
}

/**
 * [EN] A row as the card draws it: the item, whether it is the current row (a check mark in place of the dot), the spoken
 *      label when it is not the title, and the spoken text of its dot (the badge's own text).
 * [CN] 卡片绘制的一行：item、它是否为当前行（以对勾代替圆点）、与标题不同时朗读的标签，
 *      以及其圆点朗读的文字（角标自己的文字）。
 */
internal class CYLTabCardRow(val item: CYLTabCardItem, val checked: Boolean = false, val label: CharSequence? = null, val dotDescription: CharSequence? = null)

/**
 * [EN] The colors of a card: fixed system roles for light and dark mode (docs/Tab-Card.md, "Colors"): fill, text (also the check mark and
 *      the create icon), the accent of the dot, the border, the row icons, the pressed row, and the page's background color the veil is made
 *      of. Skins do not change them (`CYLTabBar.cyl_cardColors`).
 * [CN] 卡片的颜色：浅色与深色模式下固定的系统角色（docs/Tab-Card.md，「Colors」）：填充、文字（也用于对勾与 create 图标）、圆点的强调色、边框、行图标、
 *      按下的行，以及蒙层所用的页面背景色。皮肤不会改变它们（`CYLTabBar.cyl_cardColors`）。
 */
internal class CYLTabCardColors(val surface: Int, val text: Int, val accent: Int, val page: Int, val border: Int, val icon: Int = text, val pressed: Int = 0)

/**
 * [EN] The geometry of the tab card, in dp, as a pure function (docs/Tab-Card.md, "Layout"; the `card` cases of
 *      docs/PlusButton-Symmetry-Cases.json). Coordinates are physical (left to right on the screen); a right-to-left layout needs no
 *      mirroring here, because the pressed control's frame is already where it is on the screen.
 * [CN] 卡片的几何，单位 dp，为纯函数（docs/Tab-Card.md，「Layout」；docs/PlusButton-Symmetry-Cases.json 的 `card` 用例）。坐标为物理坐标
 *      （屏幕上从左到右）；从右到左的布局在这里无需镜像，因为被按住控件的框在屏幕上已经在其所在的位置。
 */
internal object CYLTabCardLayout {
    const val MAX_WIDTH = 300f
    const val WINDOW_INSET = 40f
    const val SIDE_MARGIN = 20f
    const val GAP = 10f
    const val ROW_PITCH = 63.3f
    const val PADDING = 8.5f
    const val MAX_RADIUS = 40f
    const val CIRCULAR_MAX_RADIUS = 36f
    const val TOP_MARGIN = 8f

    /**
     * [EN] The card's frame: `x`, `y`, `width`, `height`, the corner `radius` (continuous corners, `min(40, height / 2)`), `circularRadius` (circular
     *      corners, `min(36, height / 2)`: what Android draws) and whether the rows scroll (they do not fit in the room).
     * [CN] 卡片的框：`x`、`y`、`width`、`height`、圆角 `radius`（连续圆角，`min(40, 高度 / 2)`）、`circularRadius`（圆弧圆角，`min(36, 高度 / 2)`：Android 所绘制的）
     *      以及各行是否需要滚动（空间放不下）。
     */
    class Frame(val x: Float, val y: Float, val width: Float, val height: Float, val radius: Float, val circularRadius: Float, val scrolls: Boolean) {
        /**
         * [EN] Whether a card opens: with no room above the control its height is 0 and none does. [CN] 是否打开卡片：控件之上没有空间时高度为 0，不打开。
         */
        val opens: Boolean get() = height > 0f
    }

    /** [EN] The window's width and the sides of it the system bars and the display cutout cover. [CN] 窗口宽度，以及系统栏与屏幕挖孔占用的边距。 */
    data class Space(val windowWidth: Float, val safeLeft: Float, val safeRight: Float, val safeTop: Float)

    /** [EN] The pressed control: its left edge, top edge and width. [CN] 被按住的控件：左边缘、上边缘与宽度。 */
    data class Anchor(val x: Float, val y: Float, val width: Float)

    /**
     * [EN] The height of a row: `max(63.3, title line height + 16)` dp, so it grows when the system font scale makes the line taller.
     * [CN] 一行的高度：`max(63.3, 标题行高 + 16)` dp，系统字体缩放使标题行更高时随之增大。
     */
    fun rowHeight(titleLineHeight: Float): Float = max(ROW_PITCH, titleLineHeight + ROW_TEXT_PADDING)

    /**
     * [EN] The frame of a card with `rows` rows above `anchor` (`x`, `y`, `width`, `height` of the pressed control) in a window; `safe*` are
     *      the system bars and the display cutout. `min(300, safe width - 40)` wide, centered on the control, then clamped 20 dp inside the safe
     *      area; its bottom edge is 10 dp above the control's top; at most the room up to the top safe area (8 dp margin), then it scrolls;
     *      with no room at all its height is 0 and no card opens.
     * [CN] 在窗口中、位于 `anchor`（被按住控件的 `x`、`y`、`width`、`height`）上方、有 `rows` 行的卡片的框；`safe*` 为系统栏与屏幕挖孔。
     *      宽度 `min(300, 安全区宽度 - 40)`，以控件为中心，再限制在安全区内 20 dp；下边缘在控件上边缘之上 10 dp；高度最多为到顶部安全区的空间（留 8 dp），
     *      之后滚动；完全没有空间时高度为 0，不打开卡片。
     */
    fun frame(space: Space, anchor: Anchor, rows: Int, rowHeight: Float = ROW_PITCH): Frame {
        val (windowWidth, safeLeft, safeRight, safeTop) = space
        val (anchorX, anchorY, anchorWidth) = anchor
        val width = max(0f, min(MAX_WIDTH, windowWidth - safeLeft - safeRight - WINDOW_INSET))
        val low = safeLeft + SIDE_MARGIN
        val high = windowWidth - safeRight - SIDE_MARGIN - width
        val x = if (high < low) low else (anchorX + anchorWidth / 2 - width / 2).coerceIn(low, high)
        val bottom = anchorY - GAP
        val natural = 2 * PADDING + rowHeight * rows
        val room = max(bottom - safeTop - TOP_MARGIN, 0f)
        val height = min(natural, room)
        return Frame(x, bottom - height, width, height, min(MAX_RADIUS, height / 2), min(CIRCULAR_MAX_RADIUS, height / 2), natural > room)
    }

    private const val ROW_TEXT_PADDING = 16f
}

/**
 * [EN] The one component that draws the tab card, for the long press of a tab and of the plus button, in the library and in the React Native / Flutter host
 *      (docs/Tab-Card.md). It is a window-level overlay in the activity's decor view: the veil washes the page with the page's background
 *      color (76 %), is cut out around `holes` (the bar and the plus button, so they stay above it and crisp) and catches every touch, the bar's included; the
 *      card hangs above the pressed control. It knows nothing about tabs or the controller: rows, an anchor view, colors and callbacks go in.
 * [CN] 绘制 Tab 卡片的唯一组件，用于 Tab 与 PlusButton 的长按，在库自身与 React Native / Flutter 宿主中（docs/Tab-Card.md）。它是 Activity decor view 中的
 *      窗口级覆盖层：蒙层以页面的背景色（76 %）洗淡页面，在 `holes`（TabBar 与 PlusButton，使它们保持在蒙层之上且清晰）周围镂空，并接收每一次触摸（包括 TabBar 上的）；
 *      卡片悬挂在被按住的控件之上。它不了解 Tab 或控制器：传入各行、锚点视图、颜色与回调。
 */
internal class CYLTabCard(private val activity: FragmentActivity) {
    private var layer: Layer? = null
    private var closing = false
    private var pendingAfter: (() -> Unit)? = null
    private var back: OnBackPressedCallback? = null
    private var blocked: List<Blocked> = emptyList()
    private var anchor: View? = null
    private var onDismiss: (() -> Unit)? = null
    private var lifecycleObserver: LifecycleEventObserver? = null
    private var previousFocus: View? = null

    /**
     * [EN] Whether a card is open (a card that is fading out is not). [CN] 是否有卡片打开（正在淡出的不算）。
     */
    val isShowing: Boolean get() = layer != null && !closing

    /**
     * [EN] The control the open card hangs above. [CN] 打开的卡片所悬挂的控件。
     */
    val anchorView: View? get() = if (isShowing) anchor else null

    /**
     * [EN] What the open card took from a view of the window: its screen reader mode and what its focus may reach, given back when the card is gone.
     * [CN] 打开的卡片从窗口中某个视图拿走的东西：其读屏模式与焦点可达范围，卡片消失时归还。
     */
    private class Blocked(val view: View, val accessibility: Int, val focus: Int?)

    /**
     * [EN] The layer, for tests. [CN] 覆盖层，供测试使用。
     */
    internal val layerView: View? get() = layer

    /**
     * [EN] The card's view (its rows are its children), for tests. [CN] 卡片的视图（各行为其子视图），供测试使用。
     */
    internal val cardView: View? get() = layer?.card

    /**
     * [EN] The veil, for tests. [CN] 蒙层，供测试使用。
     */
    internal val veilView: View? get() = layer?.veil

    /**
     * [EN] Opens the card with `rows` above `anchor`, right to left when `rtl`. `holes` stay above the veil (the bar). Every other view of the
     *      window (the page, the bar, anything beside them) is hidden from the screen reader and cannot take the keyboard focus while the card
     *      is open. `onChoose` gets the row's position after the card is gone; `onDismiss` runs when the card is gone for any reason, before `onChoose`.
     * [CN] 在 `anchor` 之上打开带 `rows` 的卡片。`holes` 保持在蒙层之上（TabBar）。卡片打开期间，窗口中的其他所有视图（页面、TabBar 以及与它们并列的任何视图）
     *      对读屏隐藏，也不能获得键盘焦点。`onChoose` 在卡片消失之后得到所选行的位置；`onDismiss` 在卡片因任何原因消失时执行，先于 `onChoose`。
     */
    fun show(rows: List<CYLTabCardRow>, anchor: View, holes: List<View>, colors: CYLTabCardColors, rtl: Boolean, onChoose: (Int) -> Unit, onDismiss: () -> Unit): Boolean {
        dismiss(animated = false)
        if (rows.isEmpty()) return false
        val decor = activity.window.decorView as? ViewGroup ?: return false
        if (!hasRoom(decor, anchor, rows.size)) return false
        this.anchor = anchor
        this.onDismiss = onDismiss
        previousFocus = decor.findFocus()
        blocked = (0 until decor.childCount).map { decor.getChildAt(it) }.map { Blocked(it, it.importantForAccessibility, (it as? ViewGroup)?.descendantFocusability) }
        for (entry in blocked) {
            entry.view.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            (entry.view as? ViewGroup)?.descendantFocusability = ViewGroup.FOCUS_BLOCK_DESCENDANTS
        }
        val newLayer = Layer(activity, rows, anchor, holes, colors, rtl, { position -> close(animated = true) { onChoose(position) } }, { close(animated = true) {} })
        layer = newLayer
        closing = false
        decor.addView(newLayer, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        back = object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() = close(animated = true) {}
        }.also { activity.onBackPressedDispatcher.addCallback(activity, it) }
        // [EN] The app going to the background closes the card. [CN] 应用进入后台时关闭卡片。
        val observer = LifecycleEventObserver { _, event -> if (event == Lifecycle.Event.ON_STOP) close(animated = false) {} }
        lifecycleObserver = observer
        activity.lifecycle.addObserver(observer)
        newLayer.post { newLayer.enter() }
        return true
    }

    /**
     * [EN] Whether a card of `rows` rows has any room above `anchor` in the window: a bar at the top of the window has none, and then no
     *      card opens. A window that is not laid out yet counts as roomy.
     * [CN] 在窗口中 `anchor` 之上是否有放得下 `rows` 行卡片的空间：位于窗口顶部的 TabBar 没有空间，此时不打开卡片。尚未布局的窗口视为有空间。
     */
    private fun hasRoom(decor: ViewGroup, anchor: View, rows: Int): Boolean {
        if (decor.height <= 0 || rows <= 0) return true
        val density = decor.resources.displayMetrics.density
        val there = IntArray(2)
        anchor.getLocationInWindow(there)
        val insets = ViewCompat.getRootWindowInsets(decor)?.getInsets(INSET_TYPES)
        val frame = CYLTabCardLayout.frame(
            CYLTabCardLayout.Space(decor.width / density, (insets?.left ?: 0) / density, (insets?.right ?: 0) / density, (insets?.top ?: 0) / density),
            CYLTabCardLayout.Anchor(there[0] / density, there[1] / density, anchor.width / density), rows,
        )
        return frame.opens
    }

    /**
     * [EN] Closes the card if it is open: a fade of 150 ms, the layer stays until it ends. [CN] 如果卡片已打开则关闭：淡出 150 毫秒，结束前覆盖层保持存在。
     */
    fun dismiss(animated: Boolean = true) = close(animated) {}

    private fun close(animated: Boolean, after: () -> Unit) {
        val current = layer ?: return
        // [EN] While the card fades, a later close (a tap, Back, a rotation, a detach) only ends the fade early: the choice made first is
        //      delivered once, and a card closed without a choice delivers nothing. [CN] 卡片淡出期间，之后的关闭（点击、Back、旋转、分离）只会提前结束淡出：
        //      先做出的选择只送达一次，没有做出选择而关闭的卡片不会送达任何东西。
        if (closing) { if (!animated) finish(current, pendingAfter ?: after); return }
        closing = true
        pendingAfter = after
        current.leave()
        if (animated) current.exit { finish(current, after) } else finish(current, after)
    }

    // [EN] Android returns the accessibility focus to the pressed control when the card is gone. Without it the screen reader would start from the top of the window. [CN] Android 在卡片消失后把无障碍焦点还给被按的控件。否则读屏会从窗口顶部重新开始。
    @SuppressLint("AccessibilityFocus")
    private fun finish(current: Layer, after: () -> Unit) {
        if (layer !== current) return
        layer = null
        closing = false
        pendingAfter = null
        // [EN] Back stays caught until the card is gone, so a Back during the fade does not leave the screen. [CN] Back 在卡片消失之前一直被接住，因此淡出期间的 Back 不会离开当前界面。
        back?.remove()
        back = null
        lifecycleObserver?.let { activity.lifecycle.removeObserver(it) }
        lifecycleObserver = null
        current.ended = true
        // [EN] Gone at once, while the page still takes no focus, so the focus the layer held lands nowhere. [CN] 立即设为 GONE，此时页面仍不接收焦点，覆盖层持有的焦点不会落到任何地方。
        current.visibility = View.GONE
        for (entry in blocked) {
            entry.view.importantForAccessibility = entry.accessibility
            entry.focus?.let { (entry.view as? ViewGroup)?.descendantFocusability = it }
        }
        blocked = emptyList()
        // [EN] Removed later: this may run while the decor view hands a configuration change to its children, and taking one out of that
        //      loop crashes it. [CN] 稍后移除：此时 decor view 可能正在向子视图分发配置变化，在这个循环中移除子视图会导致崩溃。
        (current.parent as? ViewGroup)?.let { decor -> decor.post { decor.removeView(current) } }
        val control = anchor
        anchor = null
        val dismissed = onDismiss
        onDismiss = null
        // [EN] The view focus goes back to where it was, else to the pressed control (no effect in touch mode), before the callbacks, so a row
        //      action that moves it wins. [CN] 视图焦点回到原处，原来没有时交给被按的控件（触摸模式下无效果）；在回调之前进行，因此移动焦点的行操作优先。
        // [EN] Nothing when the control left the window (the bar goes), and never to a view that cannot be seen whole: a scrolling page would jump to it.
        // [CN] 控件已离开窗口（TabBar 被移除）时什么也不做，也不交给无法完整看到的视图：否则可滚动页面会跳过去。
        if (control != null && control.isAttachedToWindow) (previousFocus?.takeIf { it.cylIsSeenWhole() } ?: control).requestFocus()
        previousFocus = null
        dismissed?.invoke()
        if (control != null && control.isAttachedToWindow) control.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
        after()
    }

    /**
     * [EN] The window-level layer: the veil and the card. [CN] 窗口级的覆盖层：蒙层与卡片。
     */
    private class Layer(
        context: Context,
        private val rows: List<CYLTabCardRow>,
        private val anchor: View,
        private val holes: List<View>,
        private val colors: CYLTabCardColors,
        private val rtl: Boolean,
        private val onChoose: (Int) -> Unit,
        private val onClose: () -> Unit,
    ) : FrameLayout(context) {
        val veil = Veil(context)
        val card = Card(context)
        init { tag = TAG }
        private val rowViews = ArrayList<View>()
        private val density = resources.displayMetrics.density
        private val rowHeightDp: Float
        private var pivotRight = false
        private val place = IntArray(2)

        /**
         * [EN] The insets the window gave this layer (they arrive with the next layout, and reach the layer even where the root insets are not known).
         * [CN] 窗口交给此覆盖层的内边距（随下一次布局到达，即使根内边距未知也能到达覆盖层）。
         */
        private var dispatched: androidx.core.graphics.Insets = androidx.core.graphics.Insets.NONE

        /**
         * [EN] Set when the card starts to go: the opening step that was posted earlier must not run then. [CN] 卡片开始关闭时设置：之前投递的打开步骤此时不得再执行。
         */
        private var leaving = false

        /**
         * [EN] Set when the card is gone: its layer leaves the window a step later, and nothing still on its way from it may reach a newer card.
         * [CN] 卡片消失时设置：其覆盖层稍后才离开窗口，仍在途中的调用不得作用到新的卡片上。
         */
        var ended = false

        private fun closeCard() { if (!ended) onClose() }

        init {
            layoutDirection = if (rtl) LAYOUT_DIRECTION_RTL else LAYOUT_DIRECTION_LTR
            val paint = TextPaint().apply { textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, TITLE_SP, resources.displayMetrics) }
            rowHeightDp = CYLTabCardLayout.rowHeight((paint.fontMetrics.descent - paint.fontMetrics.ascent) / density)
            addView(veil, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
            addView(card, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
            val content = LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                val padding = (CYLTabCardLayout.PADDING * density).toInt()
                setPadding(0, padding, 0, padding)
            }
            rows.forEachIndexed { position, row ->
                val view = CYLTabCardRowView(context, row, colors, (rowHeightDp * density).toInt(), rtl)
                view.setOnClickListener { if (row.item.isEnabled && !ended) onChoose(position) }
                content.addView(view, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, (rowHeightDp * density).toInt()))
                rowViews += view
            }
            card.scroll.addView(content, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
            card.onDismiss = ::closeCard
            veil.colors = colors
            veil.holes = holes
            veil.onTap = ::closeCard
            // [EN] The closed look is set before the layer is added, so the first frame never shows the card or the veil; `enter()` only animates. [CN] 在覆盖层加入之前就设为关闭时的外观，因此第一帧不会出现卡片或蒙层；`enter()` 只做动画。
            card.alpha = 0f
            veil.alpha = 0f
            if (!reducesMotion(context)) { card.scaleX = OPEN_SCALE; card.scaleY = OPEN_SCALE }
            ViewCompat.setOnApplyWindowInsetsListener(this) { _, insets -> dispatched = insets.getInsets(INSET_TYPES); insets }
        }

        init {
            isFocusableInTouchMode = true
            // [EN] The rows come before the layer for the arrow keys. [CN] 方向键优先到达各行，而不是覆盖层。
            descendantFocusability = FOCUS_AFTER_DESCENDANTS
        }

        fun leave() { leaving = true }

        /**
         * [EN] The system bars and the display cutout: what the root has, and what was dispatched to the layer, side by side the larger.
         * [CN] 系统栏与屏幕挖孔：根视图所知的，与分发给覆盖层的，每一边取较大者。
         */
        private fun insetsNow(): androidx.core.graphics.Insets {
            val root = ViewCompat.getRootWindowInsets(this)?.getInsets(INSET_TYPES) ?: androidx.core.graphics.Insets.NONE
            return androidx.core.graphics.Insets.max(root, dispatched)
        }

        override fun onConfigurationChanged(newConfig: android.content.res.Configuration?) {
            super.onConfigurationChanged(newConfig)
            // [EN] A change of the configuration (language, font size, dark mode, orientation) closes the card: its rows and place are stale. [CN] 配置变化（语言、字号、深色模式、方向）会关闭卡片：其各行与位置已过期。
            post { closeCard() }
        }

        override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
            if (event.keyCode == android.view.KeyEvent.KEYCODE_ESCAPE) {
                if (event.action == android.view.KeyEvent.ACTION_UP) closeCard()
                return true
            }
            return super.dispatchKeyEvent(event)
        }

        // [EN] The wheel, a touchpad and a hovering pointer stop here: the page behind does not react, as for touch. The rows and their scroll
        //      view had their turn before. [CN] 滚轮、触控板与悬停指针止步于此：与触摸一样，后面的页面不响应。各行及其滚动视图已先行处理。
        override fun onGenericMotionEvent(event: MotionEvent): Boolean =
            super.onGenericMotionEvent(event) || event.isFromSource(InputDevice.SOURCE_CLASS_POINTER)

        @SuppressLint("ClickableViewAccessibility")
        override fun onHoverEvent(event: MotionEvent): Boolean {
            super.onHoverEvent(event)
            return true
        }

        /**
         * [EN] The frame the card has now, in dp. [CN] 卡片当前的框，单位 dp。
         */
        fun currentFrame(): CYLTabCardLayout.Frame {
            val here = IntArray(2)
            val there = IntArray(2)
            getLocationInWindow(here)
            anchor.getLocationInWindow(there)
            val insets = insetsNow()
            return CYLTabCardLayout.frame(
                CYLTabCardLayout.Space(width / density, insets.left / density, insets.right / density, insets.top / density),
                CYLTabCardLayout.Anchor((there[0] - here[0]) / density, (there[1] - here[1]) / density, anchor.width / density), rows.size, rowHeightDp,
            )
        }

        override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
            super.onLayout(changed, left, top, right, bottom)
            val frame = currentFrame()
            // [EN] Insets that arrive after the card opened can leave no room: then it closes. [CN] 卡片打开之后才到达的内边距可能使空间不足：此时关闭卡片。
            if (!frame.opens && width > 0 && !leaving) post { closeCard() }
            val widthPx = (frame.width * density).toInt()
            val heightPx = (frame.height * density).toInt()
            card.configure(colors, frame.circularRadius * density, density)
            card.measure(MeasureSpec.makeMeasureSpec(widthPx, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(heightPx, MeasureSpec.EXACTLY))
            val x = (frame.x * density).toInt()
            val y = (frame.y * density).toInt()
            card.layout(x, y, x + widthPx, y + heightPx)
            anchor.getLocationInWindow(place)
            val anchorCenter = place[0] + anchor.width / 2f
            getLocationInWindow(place)
            val layerLeft = place[0]
            pivotRight = anchorCenter - layerLeft > x + widthPx / 2f
            card.pivotX = if (pivotRight) widthPx.toFloat() else 0f
            card.pivotY = heightPx.toFloat()
        }

        override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
            super.onSizeChanged(w, h, oldw, oldh)
            // [EN] A rotation or a resize closes the card (its place is no longer right). [CN] 旋转或改变大小会关闭卡片（其位置不再正确）。
            if (oldw > 0 && oldh > 0 && (w != oldw || h != oldh)) post { closeCard() }
        }

        // [EN] The focus goes to the first row by design (docs/Tab-Card.md, accessibility). [CN] 按设计，焦点落在第一行（docs/Tab-Card.md，无障碍）。
        @SuppressLint("AccessibilityFocus")
        fun enter() {
            // [EN] Nothing opens late: a card that was closed or left before this posted step runs stays closed. [CN] 不会迟开：在这个投递的步骤执行之前已关闭或离开的卡片保持关闭。
            if (leaving || !isAttachedToWindow || !anchor.isAttachedToWindow) return
            card.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(OPEN_MS).setInterpolator(EASE_OUT).start()
            veil.animate().alpha(1f).setDuration(OPEN_MS).setInterpolator(EASE_OUT).start()
            // [EN] In touch mode (after a touch long press) a row cannot take the keyboard focus, so the layer takes it: Escape and the keys
            //      then reach the layer, as when the first row has it. [CN] 触摸模式下（触摸长按之后）行不能获得键盘焦点，所以由覆盖层获得：Escape 等按键同样会到达覆盖层。
            val first = rowViews.firstOrNull()
            if (first == null || !first.requestFocus()) requestFocus()
            first?.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
        }

        /**
         * [EN] The close: 150 ms of ease-in-out, a fade only (no scale); the layer goes when the animation ends (also at once, when the system asks for
         *      no motion). [CN] 关闭：150 毫秒 ease-in-out，只有淡出（不缩放）；动画结束时覆盖层消失（系统要求不要动画时立即消失）。
         */
        fun exit(end: () -> Unit) {
            card.animate().cancel()
            veil.animate().cancel()
            card.animate().scaleX(1f).scaleY(1f).alpha(0f).setDuration(CLOSE_MS).setInterpolator(EASE_IN_OUT).start()
            veil.animate().alpha(0f).setDuration(CLOSE_MS).setInterpolator(EASE_IN_OUT).withEndAction { end() }.start()
        }
    }

    /**
     * [EN] The veil: the background color at 76 %, cut out around the holes so the bar stays crisp above it; it catches every touch, the bar's
     *      included: a tap anywhere closes the card and goes no further. [CN] 蒙层：背景色的 76 %，在 holes 周围镂空，使 TabBar 保持在其上且清晰；
     *      它接收每一次触摸（包括 TabBar 上的）：任何位置的点击都会关闭卡片，且不再向下传递。
     */
    class Veil(context: Context) : View(context) {
        var colors: CYLTabCardColors? = null
        var holes: List<View> = emptyList()
        var onTap: (() -> Unit)? = null
        /**
         * [EN] The holes' frames in this view's coordinates, in px. [CN] 各镂空处在本视图坐标中的框，单位 px。
         */
        fun holeRects(): List<Rect> {
            val here = IntArray(2)
            val there = IntArray(2)
            getLocationInWindow(here)
            return holes.filter { it.isAttachedToWindow && it.visibility == VISIBLE }.map { view ->
                view.getLocationInWindow(there)
                Rect(there[0] - here[0], there[1] - here[1], there[0] - here[0] + view.width, there[1] - here[1] + view.height)
            }
        }

        override fun onDraw(canvas: Canvas) {
            val page = colors?.page ?: return
            canvas.save()
            for (hole in holeRects()) clipOut(canvas, hole)
            canvas.drawColor(ColorUtils.setAlphaComponent(page, (VEIL_ALPHA * 255).toInt()))
            canvas.restore()
        }

        @Suppress("DEPRECATION")
        private fun clipOut(canvas: Canvas, hole: Rect) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) canvas.clipOutRect(hole) else canvas.clipRect(hole, Region.Op.DIFFERENCE)
        }

        override fun onTouchEvent(event: MotionEvent): Boolean {
            if (event.actionMasked == MotionEvent.ACTION_UP) { performClick(); onTap?.invoke() }
            return true
        }

        override fun performClick(): Boolean { super.performClick(); return true }

        init {
            setWillNotDraw(false)
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        }
    }

    /**
     * [EN] The card: a rounded surface with a hairline border (0.5 dp) and a soft shadow, holding the rows in a scroll view without bounce and bar. It is
     *      a menu for the screen reader and closes on its escape action. [CN] 卡片：带 0.5 dp 发丝边框与柔和阴影的圆角表面，各行位于没有回弹与滚动条的
     *      滚动视图中。对读屏而言它是菜单，并在其 escape 动作时关闭。
     */
    class Card(context: Context) : FrameLayout(context) {
        val scroll = ScrollView(context).apply {
            isVerticalScrollBarEnabled = false
            overScrollMode = OVER_SCROLL_NEVER
        }
        var onDismiss: (() -> Unit)? = null
        private var radiusPx = 0f

        init {
            addView(scroll, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
            tag = TAG + ".card"
            clipToOutline = true
            outlineProvider = object : ViewOutlineProvider() {
                override fun getOutline(view: View, outline: Outline) = outline.setRoundRect(0, 0, view.width, view.height, radiusPx)
            }
            ViewCompat.setAccessibilityDelegate(this, object : AccessibilityDelegateCompat() {
                override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfoCompat) {
                    super.onInitializeAccessibilityNodeInfo(host, info)
                    info.roleDescription = CYLLocalization.string(context, R.string.cyl_tab_card_menu)
                    info.viewIdResourceName = "$TAG.card"
                    info.addAction(AccessibilityNodeInfoCompat.AccessibilityActionCompat.ACTION_DISMISS)
                }

                override fun performAccessibilityAction(host: View, action: Int, args: android.os.Bundle?): Boolean {
                    if (action == AccessibilityNodeInfoCompat.ACTION_DISMISS) { onDismiss?.invoke(); return true }
                    return super.performAccessibilityAction(host, action, args)
                }
            })
        }

        /**
         * [EN] Applies the frame's radius, the colors and the shadow. [CN] 应用框的圆角、颜色与阴影。
         */
        fun configure(colors: CYLTabCardColors, radiusPx: Float, density: Float) {
            if (background != null && this.radiusPx == radiusPx) return
            this.radiusPx = radiusPx
            background = GradientDrawable().apply {
                setColor(colors.surface)
                cornerRadius = radiusPx
                setStroke(max(1, Math.round(BORDER_DP * density)), colors.border)
            }
            elevation = SHADOW_DP * density
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                outlineAmbientShadowColor = Color.argb(SHADOW_ALPHA, 0, 0, 0)
                outlineSpotShadowColor = Color.argb(SHADOW_ALPHA, 0, 0, 0)
            }
            invalidateOutline()
        }
    }

    companion object {
        /**
         * [EN] The test id of the card's full-window layer (`cyl.tabCard`, as the document says); the card itself is `cyl.tabCard.card` and a row's is `cyl.tabCard.row.<identifier>`. Never part of a spoken label. [CN] 卡片全窗口覆盖层的测试 id（`cyl.tabCard`，与文档一致）；卡片本身为 `cyl.tabCard.card`，行的为 `cyl.tabCard.row.<identifier>`。绝不进入朗读的标签。
         */
        const val TAG = "cyl.tabCard"
        private val INSET_TYPES = WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()
        private const val TITLE_SP = 22f
        private const val VEIL_ALPHA = 0.76f
        private const val OPEN_SCALE = 0.96f
        private const val OPEN_MS = 200L
        private const val CLOSE_MS = 150L
        private const val SHADOW_ALPHA = 46
        private const val SHADOW_DP = 8f
        private val EASE_IN_OUT = PathInterpolator(0.42f, 0f, 0.58f, 1f)
        private const val BORDER_DP = 0.5f
        private val EASE_OUT = PathInterpolator(0f, 0f, 0.58f, 1f)

        /**
         * [EN] Whether the system asks for no motion (the animator duration scale is 0, or animators are off): the card only fades.
         * [CN] 系统是否要求不要动画（动画时长缩放为 0，或动画已关闭）：此时卡片只淡入淡出。
         */
        fun reducesMotion(context: Context): Boolean {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !ValueAnimator.areAnimatorsEnabled()) return true
            return Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
        }
    }
}

/**
 * [EN] One row of the card (docs/Tab-Card.md, "Layout"): the icon (24 dp box at 23 dp from the leading border, tinted with the icon color), the
 *      title (22 sp; starts 61.5 dp from the leading border, or 23.6 dp without an icon; one line, ellipsis, ending 24.5 dp before the trailing
 *      border, 58 dp with a marker), and the marker at the trailing side, centered 32.3 dp from the trailing border: the unread dot (9.6 dp
 *      across, in the accent color) or, on the current tab's row instead of the dot, the check mark (17 dp, in the title color). Everything is
 *      placed by the `rtl` flag of the card (physical `Gravity.LEFT` / `Gravity.RIGHT` and margins, not start / end), so right to left mirrors it.
 *      A pressed row is washed with the pressed color.
 * [CN] 卡片的一行（docs/Tab-Card.md，「Layout」）：图标（24 dp 的框，距起始边框 23 dp，用图标颜色着色）、标题（22 sp；起点距起始边框 61.5 dp，无图标时为
 *      23.6 dp；单行，省略号，距尾侧边框 24.5 dp 处结束，有标记时为 58 dp），以及尾侧、圆心距尾侧边框 32.3 dp 的标记：未读圆点（直径 9.6 dp，强调色），
 *      或在当前 Tab 的行上代替圆点的对勾（17 dp，标题颜色）。所有位置由卡片的 `rtl` 标志决定（用物理的 `Gravity.LEFT` / `Gravity.RIGHT` 与边距，而不是 start / end），因此从右到左时镜像。按下的行以按下颜色洗淡。
 */
@SuppressLint("ViewConstructor")
internal class CYLTabCardRowView(context: Context, row: CYLTabCardRow, colors: CYLTabCardColors, rowHeightPx: Int, rtl: Boolean = false) : FrameLayout(context) {
    private val density = resources.displayMetrics.density
    val iconView: ImageView?
    val titleView: TextView
    val markerView: View?

    init {
        val item = row.item
        fun px(dp: Float) = (dp * density).toInt()
        // [EN] Placed by the flag, not by the layout direction of the window (an app without RTL support still mirrors with the library language). [CN] 按标志放置，而不依赖窗口的布局方向（未声明 RTL 支持的应用也随库语言镜像）。
        val startGravity = if (rtl) Gravity.RIGHT else Gravity.LEFT
        val endGravity = if (rtl) Gravity.LEFT else Gravity.RIGHT
        minimumHeight = rowHeightPx
        isClickable = true
        isFocusable = true
        tag = CYLTabCard.TAG + ".row." + item.identifier
        background = StateListDrawable().apply {
            val wash = ColorDrawable(colors.pressed)
            addState(intArrayOf(android.R.attr.state_pressed), wash)
            addState(intArrayOf(android.R.attr.state_hovered, android.R.attr.state_enabled), ColorDrawable(colors.pressed))
            addState(intArrayOf(android.R.attr.state_focused), ColorDrawable(colors.pressed))
            addState(intArrayOf(), ColorDrawable(Color.TRANSPARENT))
        }
        val hasIcon = item.image != null || item.kind == CYLEnums.CYLTabCardItemKind.Create
        val showsDot = item.hasUnreadDot && !row.checked
        val hasMarker = row.checked || showsDot
        iconView = if (hasIcon) ImageView(context).apply {
            scaleType = ImageView.ScaleType.FIT_CENTER
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
            setImageDrawable(if (item.kind == CYLEnums.CYLTabCardItemKind.Create) CYLTabCardCreateIcon(colors.text, colors.surface) else tinted(item.image, colors.icon))
        }.also {
            addView(it, LayoutParams(px(ICON_BOX), px(ICON_BOX), startGravity or Gravity.CENTER_VERTICAL).apply { if (rtl) rightMargin = px(ICON_START) else leftMargin = px(ICON_START) })
        } else null
        titleView = TextView(context).apply {
            text = item.title
            setTextSize(TypedValue.COMPLEX_UNIT_SP, TITLE_SP)
            setTextColor(colors.text)
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            gravity = startGravity
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        }
        val titleStart = if (hasIcon) TITLE_START_WITH_ICON else TITLE_START_WITHOUT_ICON
        val titleEnd = if (hasMarker) TITLE_END_WITH_MARKER else TITLE_END
        addView(titleView, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT, startGravity or Gravity.CENTER_VERTICAL).apply {
            leftMargin = px(if (rtl) titleEnd else titleStart)
            rightMargin = px(if (rtl) titleStart else titleEnd)
        })
        val markerSize = if (row.checked) CHECK_SIZE else DOT_SIZE
        markerView = when {
            row.checked -> CheckMark(context, colors.text)
            showsDot -> View(context).apply { background = GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(colors.accent) } }
            else -> null
        }?.also {
            it.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
            addView(it, LayoutParams(px(markerSize), px(markerSize), endGravity or Gravity.CENTER_VERTICAL).apply { if (rtl) leftMargin = px(MARKER_CENTER_END - markerSize / 2) else rightMargin = px(MARKER_CENTER_END - markerSize / 2) })
        }
        alpha = if (item.isEnabled) 1f else DISABLED_ALPHA
        isEnabled = item.isEnabled
        // [EN] Spoken: the label (or the title), then the dot's text. The test id is never part of it. [CN] 朗读：标签（或标题），然后是圆点的文字。测试 id 绝不是其一部分。
        val spoken = row.label ?: item.title
        contentDescription = if (showsDot) spoken.toString() + ", " + (row.dotDescription ?: CYLBadgeAccessibilityDescription(context, "")) else spoken
        ViewCompat.setAccessibilityDelegate(this, object : AccessibilityDelegateCompat() {
            override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfoCompat) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = android.widget.Button::class.java.name
                info.viewIdResourceName = host.tag as? String
                info.isEnabled = item.isEnabled
                if (row.checked) { info.isCheckable = true; info.isChecked = true; info.isSelected = true }
            }
        })
    }

    /**
     * [EN] The image as a tinted copy. An image that cannot be copied (it has no constant state) is left as the caller made it: it is neither
     *      stopped nor tinted. [CN] 着色后的图片副本。无法复制的图片（没有 constant state）保持调用方给出的样子：既不停止也不着色。
     */
    private fun tinted(image: Drawable?, color: Int): Drawable? {
        val copy = image?.constantState?.newDrawable()?.mutate() ?: return image
        // [EN] An animated image gives its still first frame. [CN] 动画图片使用其静止的第一帧。
        if (copy is Animatable) copy.stop()
        val wrapped = DrawableCompat.wrap(copy).mutate()
        DrawableCompat.setTint(wrapped, color)
        return wrapped
    }

    /**
     * [EN] The check mark of the current tab. [CN] 当前 Tab 的对勾。
     */
    private class CheckMark(context: Context, color: Int) : View(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.color = color
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
            strokeWidth = 2f * resources.displayMetrics.density
        }

        private val path = Path()

        override fun onDraw(canvas: Canvas) {
            path.rewind()
            path.moveTo(width * 0.12f, height * 0.55f)
            path.lineTo(width * 0.42f, height * 0.85f)
            path.lineTo(width * 0.9f, height * 0.18f)
            canvas.drawPath(path, paint)
        }
    }

    private companion object {
        const val ICON_BOX = 24f
        const val ICON_START = 23f
        const val TITLE_START_WITH_ICON = 61.5f
        const val TITLE_START_WITHOUT_ICON = 23.6f
        const val TITLE_END = 24.5f
        const val TITLE_END_WITH_MARKER = 58f
        const val DOT_SIZE = 9.6f
        const val CHECK_SIZE = 17f
        const val MARKER_CENTER_END = 32.3f
        const val TITLE_SP = 22f
        const val DISABLED_ALPHA = 0.4f
    }
}

/**
 * [EN] The icon of a `create` row, drawn by the library: a filled circle in the title color (`fill`) with a plus punched out of it in the card's
 *      fill color (`punch`), in the icon box, so it follows light and dark mode. [CN] `create` 行的图标，由库绘制：标题颜色（`fill`）的实心圆，
 *      其上以卡片填充色（`punch`）挖出加号，位于图标框中，因此随浅色与深色模式变化。
 */
internal class CYLTabCardCreateIcon(private val fill: Int, private val punch: Int) : Drawable() {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

    override fun draw(canvas: Canvas) {
        val bounds = bounds
        val radius = min(bounds.width(), bounds.height()) / 2f * CIRCLE_SHARE
        val cx = bounds.exactCenterX()
        val cy = bounds.exactCenterY()
        paint.style = Paint.Style.FILL
        paint.color = fill
        canvas.drawCircle(cx, cy, radius, paint)
        paint.color = punch
        paint.style = Paint.Style.STROKE
        paint.strokeCap = Paint.Cap.ROUND
        paint.strokeWidth = radius * 0.16f
        val arm = radius * 0.5f
        canvas.drawLine(cx - arm, cy, cx + arm, cy, paint)
        canvas.drawLine(cx, cy - arm, cx, cy + arm, paint)
    }

    /**
     * [EN] The colors of the two parts, for tests. [CN] 两部分的颜色，供测试使用。
     */
    internal val colorsOfFillAndPlus: Pair<Int, Int> get() = fill to punch

    override fun setAlpha(alpha: Int) { paint.alpha = alpha }
    override fun setColorFilter(colorFilter: android.graphics.ColorFilter?) { paint.colorFilter = colorFilter }
    @Deprecated("Deprecated in Java")
    override fun getOpacity(): Int = android.graphics.PixelFormat.TRANSLUCENT
    override fun getIntrinsicWidth(): Int = -1
    override fun getIntrinsicHeight(): Int = -1

    private companion object {
        const val CIRCLE_SHARE = 0.95f
    }
}

/**
 * [EN] Whether the view is on screen with nothing of it cut off: in a shown page, not scrolled out of sight. [CN] 视图是否完整地显示在屏幕上：所在页面可见，且未被滚出视野。
 */
internal fun View.cylIsSeenWhole(): Boolean {
    val visible = android.graphics.Rect()
    return isAttachedToWindow && isShown && getGlobalVisibleRect(visible) && visible.width() >= width && visible.height() >= height
}
