package com.cyl.tabbar

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.InputMethodManager
import android.view.ViewConfiguration
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.OnBackPressedCallback
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver

/**
 * [EN] One tab of the sheet. [CN] 面板中的一个 Tab。
 */
internal class CYLMoreSheetEntry(val title: CharSequence, val icon: Drawable?, val showsBadge: Boolean, val badgeDescription: CharSequence?, val isCurrent: Boolean,
                                 val spoken: CharSequence = title, val isEnabled: Boolean = true)

/**
 * [EN] What the sheet shows. `identifiers` null: the plain list of `entries`, the folded tabs. Else `entries` are in the order of
 *      `identifiers`, the displayed order of all tabs, and `current` is the app's own.
 * [CN] 面板显示的内容。`identifiers` 为 null：仅列出 `entries`（折叠的 Tab）。否则 `entries` 按 `identifiers`（全部 Tab 的显示顺序）排列，
 *      `current` 是 App 自己的顺序。
 */
internal class CYLMoreSheetContent(
    val entries: List<CYLMoreSheetEntry>,
    val identifiers: List<String>? = null,
    val current: List<String> = emptyList(),
    val slots: Int = 0,
    val locked: Int = 0,
)

/**
 * [EN] The sheet of a tap on the library "More" (docs/More-Sheet.md): a layer in the activity's decor view with a grabber, a
 *      medium and a large height, and a list that is always reorderable when the tabs allow it. Every way out ends in one finishing
 *      step that runs once. `onMove` gets each move that changes the order; `onFinish` gets the order and the chosen position.
 * [CN] 点击库的「更多」弹出的面板（docs/More-Sheet.md）：位于 Activity decor 视图中的一层，带拖动条、中与大两种高度，Tab 满足条件时列表
 *      始终可排序。所有关闭途径都走同一个只执行一次的结束步骤。`onMove` 得到每次改变顺序的移动；`onFinish` 得到顺序与所选位置。
 */
internal class CYLMoreSheet(private val activity: FragmentActivity) {

    private var layer: Layer? = null
    private var back: OnBackPressedCallback? = null
    private var observer: LifecycleEventObserver? = null
    private var blocked: List<Blocked> = emptyList()
    private var unlisten: (() -> Unit)? = null
    private var previousFocus: View? = null

    /**
     * [EN] Runs when the sheet is gone, by any way out. [CN] 面板以任何方式消失时执行。
     */
    var onClosed: (() -> Unit)? = null

    /**
     * [EN] What the sheet takes from a view of the window, given back when it is gone. [CN] 面板从窗口中某个视图拿走的东西，面板消失后归还。
     */
    private class Blocked(val view: View, val accessibility: Int, val focus: Int?)

    val isShowing: Boolean get() = layer != null

    /**
     * [EN] The layer, for tests. [CN] 覆盖层，供测试使用。
     */
    internal val layerView: View? get() = layer

    /**
     * [EN] Whether the layer was given the window insets, for tests. [CN] 覆盖层是否拿到了窗口 insets，供测试使用。
     */
    internal val hasInsets: Boolean get() = layer?.hasInsets == true

    fun show(
        content: CYLMoreSheetContent,
        rtl: Boolean,
        dark: Boolean,
        onMove: (before: List<String>, order: List<String>) -> Unit,
        onFinish: (order: List<String>?, chosen: String?, chosenPosition: Int?) -> Unit,
    ): Boolean {
        if (layer != null) return false
        val decor = activity.window.decorView as? ViewGroup ?: return false
        previousFocus = decor.findFocus()
        blocked = (0 until decor.childCount).map { decor.getChildAt(it) }.map { Blocked(it, it.importantForAccessibility, (it as? ViewGroup)?.descendantFocusability) }
        for (entry in blocked) {
            entry.view.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            (entry.view as? ViewGroup)?.descendantFocusability = ViewGroup.FOCUS_BLOCK_DESCENDANTS
        }
        val newLayer = Layer(activity, content, rtl, dark, onMove) { order, chosen, position ->
            if (close()) onFinish(order, chosen, position)
        }
        layer = newLayer
        // [EN] The page's keyboard would cover the sheet. [CN] 页面的键盘会盖住面板。
        (activity.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager).hideSoftInputFromWindow(decor.windowToken, 0)
        decor.addView(newLayer, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        // [EN] A view added to a shown window gets no insets by itself; the rows end above the navigation bar with them.
        // [CN] 添加到已显示窗口的视图不会自动收到 insets；有了它们，各行才能停在导航栏之上。
        ViewCompat.getRootWindowInsets(decor)?.let { ViewCompat.dispatchApplyWindowInsets(newLayer, it) }
        back = object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() = newLayer.finish()
        }.also { activity.onBackPressedDispatcher.addCallback(activity, it) }
        observer = LifecycleEventObserver { _, event -> if (event == Lifecycle.Event.ON_DESTROY) discard() }
            .also { activity.lifecycle.addObserver(it) }
        // [EN] The library's own language changed: the texts are stale, as after a system language change.
        // [CN] 库自身的语言改变：文字已过期，与系统语言改变相同处理。
        unlisten = CYLLocalization.addLanguageListener { newLayer.post { newLayer.finish() } }
        // [EN] With keys the first row, not "Restore order", which one more Enter would run. [CN] 使用按键时焦点在第一行，而不是再按一次确认键就会执行的「还原顺序」。
        if (!newLayer.focusFirstRow()) newLayer.requestFocus()
        return true
    }

    /**
     * [EN] Ends the sheet as Done does. [CN] 与「完成」相同地结束面板。
     */
    fun dismiss() {
        layer?.finish()
    }

    /**
     * [EN] Removes the sheet without its finishing callback: the tabs under it were replaced. [CN] 移除面板且不回调结束步骤：其下的 Tab 已被替换。
     */
    fun discard(restoreFocus: Boolean = true) {
        // [EN] Not when the bar leaves the window: the view that had the focus may be leaving with it. [CN] TabBar 离开窗口时不归还：原先持有焦点的视图可能正随之离开。
        if (!restoreFocus) previousFocus = null
        close()
    }

    private fun close(): Boolean {
        val current = layer ?: return false
        layer = null
        back?.remove()
        back = null
        observer?.let { activity.lifecycle.removeObserver(it) }
        observer = null
        unlisten?.invoke()
        unlisten = null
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
        previousFocus?.takeIf { it.cylIsSeenWhole() }?.requestFocus()
        previousFocus = null
        onClosed?.invoke()
        return true
    }

    private class Layer(
        context: Context,
        private val content: CYLMoreSheetContent,
        rtl: Boolean,
        private val dark: Boolean,
        private val onMove: (List<String>, List<String>) -> Unit,
        private val onEnd: (List<String>?, String?, Int?) -> Unit,
    ) : FrameLayout(context) {

        private val density = resources.displayMetrics.density
        private val surface = if (dark) 0xFF1C1C1E.toInt() else 0xFFF2F2F7.toInt()
        private val textColor = if (dark) 0xFFFFFFFF.toInt() else 0xFF000000.toInt()
        private val secondary = if (dark) 0xFFA1A1A6.toInt() else 0xFF6C6C70.toInt()
        private val accent = if (dark) 0xFF0A84FF.toInt() else 0xFF007AFF.toInt()
        private var order: List<String>? = content.identifiers
        private val entries = content.identifiers?.zip(content.entries)?.toMap()
        private var rows: List<CYLMoreSheetRow> = emptyList()
        private val rowViews = HashMap<String, View>()
        private var large = false
        private var topInset = 0
        var ended = false
        var hasInsets = false
            private set

        private val list = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        private val scroll = ScrollView(context)
        private val restore = button(string(R.string.cyl_more_sheet_restore)) { restoreOrder() }
        private val panel = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply {
                setColor(surface)
                val radius = dp(16).toFloat()
                cornerRadii = floatArrayOf(radius, radius, radius, radius, 0f, 0f, 0f, 0f)
            }
            // [EN] Swallows the touches without being an item of its own for a screen reader or the keys.
            // [CN] 吞掉触摸，但不成为读屏或按键的独立项。
            //noinspection ClickableViewAccessibility
            setOnTouchListener { _, _ -> true }
        }

        init {
            layoutDirection = if (rtl) LAYOUT_DIRECTION_RTL else LAYOUT_DIRECTION_LTR
            isFocusableInTouchMode = true
            // [EN] The rows come before the layer for the arrow keys. [CN] 方向键优先到达各行，而不是覆盖层。
            descendantFocusability = FOCUS_AFTER_DESCENDANTS
            addView(View(context).apply {
                setBackgroundColor(0x66000000)
                importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
                setOnClickListener { finish() }
                isFocusable = false
            }, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
            val header = FrameLayout(context)
            header.addView(View(context).apply {
                background = GradientDrawable().apply { setColor(secondary); cornerRadius = dp(2).toFloat() }
                importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
            }, LayoutParams(dp(36), dp(4), Gravity.TOP or Gravity.CENTER_HORIZONTAL).apply { topMargin = dp(8) })
            val title = text(string(R.string.cyl_more), 17f, textColor).apply {
                setTypeface(typeface, android.graphics.Typeface.BOLD)
                ViewCompat.setAccessibilityHeading(this, true)
                ViewCompat.setScreenReaderFocusable(this, true)
            }
            // [EN] Beside each other, so a long restore text cannot run over the title; the sides are equal, so the title stays centered.
            // [CN] 三者并排，较长的还原文字不会盖住标题；两侧等宽，标题保持居中。
            val bar = LinearLayout(context).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
            val start = FrameLayout(context).apply { addView(restore, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT, Gravity.START)) }
            val end = FrameLayout(context).apply {
                addView(button(context.getString(android.R.string.ok)) { finish() }, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT, Gravity.END))
            }
            bar.addView(start, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
            bar.addView(title, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            bar.addView(end, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
            bar.minimumHeight = dp(48)
            // [EN] The margins keep a grown bar clear of the grabber. [CN] 上下边距使变高的栏不盖住拖动条。
            header.addView(bar, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT, Gravity.CENTER_VERTICAL).apply { topMargin = dp(8); bottomMargin = dp(8) })
            header.minimumHeight = dp(64)
            // [EN] A drag, not a click, so there is no `performClick`; without it the sheet is still scrolled, chosen from and dismissed.
            // [CN] 这是拖动而不是点击，因此没有 `performClick`；不用它仍可滚动、选择与关闭面板。
            //noinspection ClickableViewAccessibility
            header.setOnTouchListener(heightGesture())
            panel.addView(header, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            val body = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
            if (order != null) {
                body.addView(text(string(R.string.cyl_more_sheet_explainer), 13f, secondary).apply {
                    textAlignment = View.TEXT_ALIGNMENT_VIEW_START
                    setPadding(dp(16), dp(8), dp(16), dp(8))
                    ViewCompat.setScreenReaderFocusable(this, true)
                })
            }
            body.addView(list)
            scroll.addView(body)
            panel.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
            addView(panel, LayoutParams(LayoutParams.MATCH_PARENT, 0, Gravity.BOTTOM))
            ViewCompat.setAccessibilityPaneTitle(panel, string(R.string.cyl_more))
            ViewCompat.setOnApplyWindowInsetsListener(this) { _, insets ->
                // [EN] The root's insets or the dispatched ones, the larger on each side: what comes down from the decor view may have the bars
                //      taken out, while this layer covers the whole window. [CN] 根视图的内边距与分发到的内边距逐边取较大者：从 decor view 传下来的值可能已扣除
                //      系统栏，而覆盖层覆盖整个窗口。
                val types = WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()
                val root = ViewCompat.getRootWindowInsets(this)?.getInsets(types) ?: androidx.core.graphics.Insets.NONE
                val bars = androidx.core.graphics.Insets.max(root, insets.getInsets(types))
                hasInsets = true
                topInset = bars.top
                panel.setPadding(bars.left, 0, bars.right, bars.bottom)
                requestLayout()
                insets
            }
            reload()
        }

        private fun dp(value: Int) = (value * density).toInt()

        private fun string(id: Int): String = CYLLocalization.string(context, id)

        private fun text(value: CharSequence, size: Float, color: Int) = TextView(context).apply {
            text = value
            setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
            setTextColor(color)
        }

        private fun button(title: String, action: () -> Unit) = text(title, 17f, accent).apply {
            gravity = Gravity.CENTER
            minWidth = dp(48)
            minHeight = dp(48)
            setPadding(dp(16), 0, dp(16), 0)
            isClickable = true
            isFocusable = true
            setOnClickListener { action() }
            accessibilityDelegate = object : AccessibilityDelegate() {
                override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfo) {
                    super.onInitializeAccessibilityNodeInfo(host, info)
                    info.className = android.widget.Button::class.java.name
                }
            }
        }

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val height = MeasureSpec.getSize(heightMeasureSpec)
            (panel.layoutParams as LayoutParams).height = if (large) height - topInset - dp(8) else height / 2
            super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        }

        /**
         * [EN] A drag of the header: up is the large height, down the medium one, then gone. [CN] 拖动标题栏：向上为大高度，向下为中高度，再向下关闭。
         */
        @SuppressLint("ClickableViewAccessibility")
        private fun heightGesture(): OnTouchListener {
            var start = 0f
            return OnTouchListener { _, event ->
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> start = event.rawY
                    MotionEvent.ACTION_UP -> {
                        val moved = event.rawY - start
                        if (moved < -dp(48)) {
                            large = true
                            requestLayout()
                        } else if (moved > dp(48)) {
                            if (large) {
                                large = false
                                requestLayout()
                            } else {
                                finish()
                            }
                        }
                    }
                }
                true
            }
        }

        fun finish(chosen: String? = null, position: Int? = null) {
            if (ended) return
            ended = true
            onEnd(order, chosen, position)
        }

        // [EN] One finger works the sheet: a second one could drag another row, or restore the order under the first.
        // [CN] 面板只接受一根手指：第二根手指会拖动另一行，或在第一根手指下方还原顺序。
        override fun dispatchTouchEvent(event: MotionEvent): Boolean =
            event.actionMasked == MotionEvent.ACTION_POINTER_DOWN || super.dispatchTouchEvent(event)

        override fun dispatchKeyEvent(event: KeyEvent): Boolean {
            if (event.keyCode == KeyEvent.KEYCODE_ESCAPE) {
                if (event.action == KeyEvent.ACTION_UP) finish()
                return true
            }
            return super.dispatchKeyEvent(event)
        }

        // [EN] The wheel, a touchpad and a hovering pointer stop here: the page behind does not react, as for touch. [CN] 滚轮、触控板与悬停指针止步于此：与触摸一样，后面的页面不响应。
        override fun onGenericMotionEvent(event: MotionEvent): Boolean =
            super.onGenericMotionEvent(event) || event.isFromSource(InputDevice.SOURCE_CLASS_POINTER)

        @SuppressLint("ClickableViewAccessibility")
        override fun onHoverEvent(event: MotionEvent): Boolean {
            super.onHoverEvent(event)
            return true
        }

        // [EN] `finish` ends the sheet, not the activity. [CN] `finish` 结束的是面板，不是 Activity。
        @SuppressLint("ChromeOsOnConfigurationChanged")
        override fun onConfigurationChanged(newConfig: android.content.res.Configuration?) {
            super.onConfigurationChanged(newConfig)
            // [EN] Language, text size, dark mode or orientation changed: the rows are stale. [CN] 语言、字号、深色模式或方向变化：各行已过期。
            post { finish() }
        }

        private fun reload() {
            list.removeAllViews()
            rowViews.clear()
            val shown = order
            if (shown == null) {
                restore.visibility = GONE
                content.entries.forEachIndexed { position, entry -> list.addView(row(entry, locked = false, movable = false) { finish(position = position) }) }
                focusByDefault()
                return
            }
            restore.visibility = if (CYLMoreSheetOrder.isDefault(shown, content.current)) GONE else VISIBLE
            rows = CYLMoreSheetOrder.rows(shown, content.slots, content.locked)
            for (row in rows) {
                val identifier = when (row) {
                    is CYLMoreSheetRow.Locked -> row.identifier
                    is CYLMoreSheetRow.Bar -> row.identifier
                    is CYLMoreSheetRow.Folded -> row.identifier
                    CYLMoreSheetRow.Split -> null
                }
                if (identifier == null) {
                    list.addView(text(string(R.string.cyl_more_sheet_not_in_bar), 13f, secondary).apply {
                        textAlignment = View.TEXT_ALIGNMENT_VIEW_START
                        setPadding(dp(16), dp(16), dp(16), dp(8))
                        ViewCompat.setAccessibilityHeading(this, true)
                        ViewCompat.setScreenReaderFocusable(this, true)
                    })
                    continue
                }
                val entry = entries!!.getValue(identifier)
                val view = row(entry, locked = row is CYLMoreSheetRow.Locked, movable = row !is CYLMoreSheetRow.Locked, identifier) { finish(chosen = identifier) }
                rowViews[identifier] = view
                list.addView(view)
            }
            focusByDefault()
        }

        // [EN] For the arrow key that ends touch mode. [CN] 用于结束触摸模式的那次方向键。
        private fun focusByDefault() {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) firstRow()?.isFocusedByDefault = true
        }

        private fun firstRow(): View? = (0 until list.childCount).map(list::getChildAt).firstOrNull { it.isFocusable }

        /**
         * [EN] False in touch mode, where a row takes no focus. [CN] 触摸模式下返回 false，此时行不接收焦点。
         */
        fun focusFirstRow(): Boolean = firstRow()?.requestFocus() == true

        private fun restoreOrder() = change(content.current)

        private fun change(next: List<String>) {
            // [EN] The closed layer is removed a moment later and still gets the lift of a finger: nothing is moved or reported then.
            // [CN] 已关闭的覆盖层稍后才移除，仍会收到手指抬起：此时不再移动或上报任何内容。
            if (ended) return
            val before = order ?: return
            if (next == before) return
            order = next
            onMove(before, next)
            reload()
        }

        /**
         * [EN] One screen reader step of a row: the action's id and text, and the order after it. [CN] 一行的读屏单步操作：操作的 id、文字与移动后的顺序。
         */
        private class Step(val id: Int, val label: String, val next: List<String>)

        // [EN] "Move up" and "Move down" (docs/More-Sheet.md, "Accessibility"): only the ones that move the row.
        // [CN] 「上移」与「下移」（docs/More-Sheet.md「Accessibility」）：只提供能移动该行的操作。
        private fun steps(identifier: String): List<Step> {
            val shown = order ?: return emptyList()
            val index = shown.indexOf(identifier)
            return listOfNotNull(
                CYLMoreSheetOrder.moveStep(shown, index, -1, content.locked)?.let { Step(R.id.cyl_more_sheet_move_up, string(R.string.cyl_more_sheet_move_up), it) },
                CYLMoreSheetOrder.moveStep(shown, index, 1, content.locked)?.let { Step(R.id.cyl_more_sheet_move_down, string(R.string.cyl_more_sheet_move_down), it) },
            )
        }

        // [EN] The rows are rebuilt: the focus goes to the moved tab's new row. [CN] 各行会重建：焦点移到被移动 Tab 的新行。
        @SuppressLint("AccessibilityFocus")
        private fun step(identifier: String, next: List<String>) {
            change(next)
            val view = rowViews[identifier] ?: return
            view.post { view.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null) }
            // [EN] After the new row is laid out the list scrolls to it, or the focus would sit on a row out of sight.
            // [CN] 新行完成布局后，列表滚动到该行，否则焦点会停在看不见的行上。
            view.addOnLayoutChangeListener(object : View.OnLayoutChangeListener {
                override fun onLayoutChange(v: View, l: Int, t: Int, r: Int, b: Int, oldL: Int, oldT: Int, oldR: Int, oldB: Int) {
                    v.removeOnLayoutChangeListener(this)
                    v.post {
                        v.requestRectangleOnScreen(Rect(0, 0, v.width, v.height), true)
                        v.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
                    }
                }
            })
        }

        @SuppressLint("ClickableViewAccessibility")
        private fun row(entry: CYLMoreSheetEntry, locked: Boolean, movable: Boolean, identifier: String? = null, choose: () -> Unit): View = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = dp(56)
            setPaddingRelative(dp(16), 0, 0, 0)
            setBackgroundColor(if (dark) 0xFF2C2C2E.toInt() else 0xFFFFFFFF.toInt())
            isClickable = true
            isFocusable = true
            // [EN] A disabled tab's row is dimmed and cannot be chosen; it can still be moved. [CN] 禁用 Tab 的行变暗且不能选择；仍可移动。
            setOnClickListener { if (entry.isEnabled) choose() }
            alpha = rowAlpha(entry)
            isSelected = entry.isCurrent
            accessibilityDelegate = rowActions(entry, identifier, movable)
            addView(ImageView(context).apply {
                // [EN] Only a copy is tinted: an icon that cannot be copied is the one the bar draws.
                // [CN] 只给副本着色：无法复制的图标就是栏正在绘制的那个。
                val copy = entry.icon?.constantState?.newDrawable()?.mutate()
                setImageDrawable(copy ?: entry.icon)
                if (copy != null) imageTintList = ColorStateList.valueOf(textColor)
                importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
            }, LinearLayout.LayoutParams(dp(28), dp(28)).apply { marginEnd = dp(16) })
            addView(text(entry.title, 17f, textColor).apply {
                // [EN] A title in another script still starts beside the icon. [CN] 其他书写方向的标题同样从图标旁开始。
                textAlignment = View.TEXT_ALIGNMENT_VIEW_START
                importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
            },
                LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
            val pinned = if (locked) string(R.string.cyl_more_sheet_pinned) else null
            addMarks(this, entry, pinned)
            if (movable && order != null) addGrip(this)
            contentDescription = listOfNotNull(entry.spoken, entry.badgeDescription, pinned).joinToString(", ")
        }

        private fun rowAlpha(entry: CYLMoreSheetEntry) = if (entry.isEnabled) 1f else 0.4f

        private fun rowActions(entry: CYLMoreSheetEntry, identifier: String?, movable: Boolean): AccessibilityDelegate {
            val steps = if (movable && identifier != null) steps(identifier) else emptyList()
            return object : AccessibilityDelegate() {
                override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfo) {
                    super.onInitializeAccessibilityNodeInfo(host, info)
                    info.className = android.widget.Button::class.java.name
                    info.isEnabled = entry.isEnabled
                    steps.forEach { info.addAction(AccessibilityNodeInfo.AccessibilityAction(it.id, it.label)) }
                }

                override fun performAccessibilityAction(host: View, action: Int, args: Bundle?): Boolean {
                    val step = steps.firstOrNull { it.id == action } ?: return super.performAccessibilityAction(host, action, args)
                    step(identifier!!, step.next)
                    return true
                }
            }
        }

        // [EN] The badge dot stands before the grip, never in its place. [CN] 角标圆点位于拖动手柄之前，不占其位置。
        private fun addMarks(row: LinearLayout, entry: CYLMoreSheetEntry, pinned: String?) {
            if (entry.showsBadge) {
                row.addView(View(context).apply {
                    background = GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(0xFFFF3B30.toInt()) }
                    importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
                }, LinearLayout.LayoutParams(dp(8), dp(8)).apply { marginEnd = dp(8) })
            }
            if (pinned != null) {
                row.addView(text("\uD83D\uDD12 $pinned", 13f, secondary).apply { importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO },
                    LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { marginEnd = dp(16) })
            }
        }

        @SuppressLint("ClickableViewAccessibility")
        private fun addGrip(row: LinearLayout) {
            row.addView(text("\u2261", 24f, secondary).apply {
                gravity = Gravity.CENTER
                importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
                setOnTouchListener(drag(row))
            }, LinearLayout.LayoutParams(dp(56), dp(56)))
        }

        /**
         * [EN] The hand-written drag (E20): the model's `target` picks the row, the others make room, the edges scroll. [CN] 手写拖动（E20）：由模型的 `target` 决定目标行，其他行让位，到边缘自动滚动。
         */
        private fun drag(row: View): OnTouchListener = RowDrag(row)

        @SuppressLint("ClickableViewAccessibility")
        private inner class RowDrag(private val row: View) : View.OnTouchListener {
            private var downY = 0f
            private var lastY = 0f
            private var downScroll = 0
            private var from = 0
            private var to = 0
            private var dragging = false
            private val slop = ViewConfiguration.get(context).scaledTouchSlop
            private val autoScroll = Runnable { autoScrollStep() }

            private fun update() {
                val heights = (0 until list.childCount).map { list.getChildAt(it).height.toDouble() }
                val split = rows.indexOf(CYLMoreSheetRow.Split).takeIf { it >= 0 }
                val moved = lastY - downY + (scroll.scrollY - downScroll)
                row.translationY = moved
                to = CYLMoreSheetOrder.target(heights, split, content.locked, from, (row.top + moved).toDouble())
                for (index in 0 until list.childCount) {
                    if (index == from) continue
                    val shift = when (index) {
                        in from + 1..to -> -row.height
                        in to until from -> row.height
                        else -> 0
                    }
                    list.getChildAt(index).animate().translationY(shift.toFloat()).setDuration(120).start()
                }
            }

            private fun autoScrollStep() {
                if (!dragging) return
                val place = IntArray(2)
                scroll.getLocationOnScreen(place)
                val step = when {
                    // [EN] Only the way the finger has moved: a still press on a row at an edge scrolls nothing.
                    // [CN] 只沿手指移动的方向滚动：在边缘行上静止按压不会滚动。
                    lastY < downY - slop && lastY < place[1] + dp(48) -> -dp(8)
                    lastY > downY + slop && lastY > place[1] + scroll.height - dp(48) -> dp(8)
                    else -> 0
                }
                if (step != 0 && scroll.canScrollVertically(step)) {
                    scroll.scrollBy(0, step)
                    update()
                }
                scroll.postDelayed(autoScroll, 16)
            }

            override fun onTouch(grip: View, event: MotionEvent): Boolean {
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> down(grip, event)
                    MotionEvent.ACTION_MOVE -> {
                        lastY = event.rawY
                        update()
                    }
                    MotionEvent.ACTION_UP -> up()
                    MotionEvent.ACTION_CANCEL -> cancel()
                }
                return true
            }

            private fun down(grip: View, event: MotionEvent) {
                grip.parent.requestDisallowInterceptTouchEvent(true)
                from = list.indexOfChild(row)
                to = from
                downY = event.rawY
                lastY = downY
                downScroll = scroll.scrollY
                dragging = true
                row.elevation = dp(8).toFloat()
                scroll.postDelayed(autoScroll, 16)
            }

            private fun up() {
                dragging = false
                val before = order
                val next = before?.let { CYLMoreSheetOrder.move(it, from, to, content.slots, content.locked) }
                if (next != null && next != before) change(next) else reload()
            }

            // [EN] Rebuilding the list cancels the grip it removes: only a cancel of a held drag counts, and the list is rebuilt
            //      after the event, or the rebuild would run inside itself and break the list.
            // [CN] 重建列表会向被移除的手柄发送取消事件：只处理仍在拖动时的取消，并在事件之后重建，否则重建会嵌套执行并损坏列表。
            private fun cancel() {
                if (!dragging) return
                dragging = false
                post { reload() }
            }
        }

        // [EN] The system's dismiss action (screen reader) ends the sheet like Done. [CN] 系统的关闭操作（读屏）与「完成」一样结束面板。
        override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
            super.onInitializeAccessibilityNodeInfo(info)
            info.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_DISMISS)
            info.isDismissable = true
        }

        override fun performAccessibilityAction(action: Int, arguments: Bundle?): Boolean {
            if (action == AccessibilityNodeInfo.ACTION_DISMISS) {
                finish()
                return true
            }
            return super.performAccessibilityAction(action, arguments)
        }
    }
}
