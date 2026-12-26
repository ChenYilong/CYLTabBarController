package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/**
 * [EN] The input paths and the drawing of the tab card (docs/Tab-Card.md): the numbers of the document (the `card.row` block, the
 *      circular radius, 22 sp, the colours, the pressed row, the check mark and the create icon), how the card opens and closes (the first frame,
 *      Back, the haptic, a change of configuration, a bar that leaves the window), what a tap, a key or a long press does while a card is open or
 *      on the plus button, and what the older tests did not reach.
 * [CN] Tab 卡片的第二轮（修订后的 docs/Tab-Card.md）：修订文档中的数值（`card.row` 块、圆弧圆角、22 sp、颜色、按下的行、对勾与 create 图标）、卡片如何打开与关闭
 *      （第一帧、Back、触觉、配置变化、离开窗口的 TabBar）、卡片打开时或在 PlusButton 上，点击、按键与长按会怎样，以及评审在旧测试中发现的漏洞。
 *      每个测试都写明它所关闭的评审条目。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabCardInputPathsTest {
    private val support = CYLPlusSymmetrySupport

    private fun open(activity: FragmentActivity, n: Int = 5, plusPage: Boolean = false, symmetric: Boolean? = null, customAttributes: List<Map<String, Any?>>? = null) =
        support.build(activity, n, plusPage = plusPage, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(customAttributes = customAttributes))

    private fun layoutDecor(activity: FragmentActivity, width: Int = 320, height: Int = 470) {
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, width, height)
    }

    private fun touch(view: View, action: Int, x: Float = 5f, y: Float = 5f) =
        SystemClock.uptimeMillis().let { time -> MotionEvent.obtain(time, time, action, x, y, 0).also { view.dispatchTouchEvent(it); it.recycle() } }

    private fun idleFor(millis: Long) = shadowOf(android.os.Looper.getMainLooper()).idleFor(Duration.ofMillis(millis))

    private fun longPress(view: View, lift: Float = 5f) {
        touch(view, MotionEvent.ACTION_DOWN)
        idleFor(700)
        touch(view, MotionEvent.ACTION_UP, x = lift)
        settle()
    }

    /** [EN] Whether a touch listener sits on the view (what the plus long press is). [CN] 视图上是否有触摸监听器（PlusButton 的长按即是它）。 */
    private fun wired(view: View): Boolean {
        val info = View::class.java.getDeclaredField("mListenerInfo").also { it.isAccessible = true }.get(view) ?: return false
        return info.javaClass.getDeclaredField("mOnTouchListener").also { it.isAccessible = true }.get(info) != null
    }

    private fun plain(identifier: String = "a", title: String = "Plain") = CYLTabCardItem(identifier, title)

    private fun items() = listOf(
        CYLTabCardItem("first", "First item", ColorDrawable(Color.GRAY), showsUnreadDot = true),
        CYLTabCardItem("second", "Second item", ColorDrawable(Color.GRAY)),
        CYLTabCardItem("new", "New item", kind = CYLEnums.CYLTabCardItemKind.Create),
    )

    private fun render(view: View): Bitmap = Bitmap.createBitmap(maxOf(view.width, 1), maxOf(view.height, 1), Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }

    private fun openLongPressCard(activity: FragmentActivity, built: CYLPlusSymmetrySupport.Built, rows: List<CYLTabCardItem> = items(), tab: Int = 1) {
        built.controller.cyl_itemsForLongPressControlBlock = { _, _ -> rows }
        built.controller.cyl_tabButtonLongPressed(built.controller.tabBar.tabBarButtonArray[tab])
        settle()
        layoutDecor(activity)
    }

    // MARK: - 1 The revised document's numbers 修订文档中的数值

    /**
     * [EN] A rendered row has the `card.row` block of the case file: the icon box at 23, 24 across, the title at 61.5 (= 23 + 24 +
     *      14.5), 23.6 without an icon, ending 24.5 before the end or 58 with a marker, the dot 9.6 across centered 32.3 from the end. 22 sp.
     * [CN] 绘制出的一行符合用例文件的 `card.row` 块：图标框距起点 23、宽 24，标题起点 61.5（= 23 + 24 + 14.5），无图标时 23.6，
     *      在距终点 24.5 处结束，有标记时为 58，圆点宽 9.6、圆心距终点 32.3。22 sp。
     */
    @Test
    fun aRenderedRowHasTheNumbersOfTheCardRowBlock() = withActivity { activity ->
        val numbers = cardTable().getJSONObject("row")
        fun number(name: String) = numbers.getDouble(name).toFloat()
        val built = open(activity)
        try {
            val controller = built.controller
            openLongPressCard(activity, built, items() + plain())
            val rows = cardRows(controller).map { it as CYLTabCardRowView }
            val first = rows[0]
            assertEquals("the icon box starts at iconLead", number("iconLead"), first.iconView!!.left.toFloat(), 1f)
            assertEquals("and is iconSize across", number("iconSize"), first.iconView!!.width.toFloat(), 1f)
            assertEquals("the title starts at titleStart", number("titleStart"), first.titleView.left.toFloat(), 1f)
            assertEquals("= lead + size + gap", number("iconLead") + number("iconSize") + number("iconGap"), number("titleStart"), 0.01f)
            assertEquals("the dot is dotSize across", number("dotSize"), first.markerView!!.width.toFloat(), 1f)
            assertEquals("centered markCenter from the end", number("markCenter"), first.width - (first.markerView!!.left + first.markerView!!.width / 2f), 1f)
            assertEquals("a marked title ends titleEndMarked before the end", number("titleEndMarked"), (first.width - first.titleView.right).toFloat(), 1f)
            assertEquals("a plain row's title ends titleEnd before the end", number("titleEnd"), (rows[1].width - rows[1].titleView.right).toFloat(), 1f)
            assertEquals("a row without an icon starts titleStartNoIcon", number("titleStartNoIcon"), rows[3].titleView.left.toFloat(), 1f)
            assertEquals("22 sp", 22f, first.titleView.textSize, 0.05f)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The card has the circular radius `min(36, height / 2)` (a one-row card of 80.3 dp: 36, not 40).
     * [CN] 卡片使用圆弧圆角 `min(36, 高度 / 2)`（单行卡片 80.3 dp：36，而不是 40）。
     */
    @Test
    fun theCardIsDrawnWithTheCircularRadius() = withActivity { activity ->
        val built = open(activity)
        try {
            openLongPressCard(activity, built, listOf(plain()))
            val card = built.controller.cyl_card.cardView!!
            assertEquals("80.3 dp high", 80.3f, card.height.toFloat(), 1f)
            assertEquals("the corner is min(36, h / 2)", 36f, (card.background as GradientDrawable).cornerRadius, 0.5f)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The row icon, the create icon (title colour with the plus punched in the card's fill), and the check
     *      mark (title colour, 17 dp, centered 32.3 from the end) are drawn in the roles of the colour table; the dot is the app's tint.
     * [CN] 行图标、create 图标（标题颜色，其上以卡片填充色挖出加号）与对勾（标题颜色、17 dp、圆心距终点 32.3）按颜色表的角色绘制；圆点为 App 的着色。
     */
    @Test
    fun theIconsAndTheMarksAreDrawnInTheRolesOfTheColorTable() {
        for (qualifier in listOf("", "night")) withActivity(qualifier) { activity ->
            val built = open(activity, n = 6)
            try {
                val controller = built.controller
                val colors = built.bar.cyl_cardColors()
                openLongPressCard(activity, built)
                val rows = cardRows(controller).map { it as CYLTabCardRowView }
                val icon = render(rows[0].iconView!!)
                assertEquals("'$qualifier': the row icon takes the icon color", colors.icon, icon.getPixel(icon.width / 2, icon.height / 2))
                val create = rows[2].iconView!!.drawable as CYLTabCardCreateIcon
                assertEquals("'$qualifier': the create icon is the title color with the card's fill punched in", colors.text to colors.surface, create.colorsOfFillAndPlus)
                val drawn = render(rows[2].iconView!!)
                assertEquals("'$qualifier': the disc", colors.text, drawn.getPixel(3, drawn.height / 2))
                assertEquals("'$qualifier': the plus", colors.surface, drawn.getPixel(drawn.width / 2, drawn.height / 2))
                controller.cyl_dismissTabCard(animated = false)
                showRows(controller, listOf(CYLTabCardRow(CYLTabCardItem("current", "Current"), checked = true)), built.bar.tabBarButtonArray[1])
                settle()
                layoutDecor(activity)
                val row = cardRows(controller)[0] as CYLTabCardRowView
                val mark = row.markerView!!
                assertEquals("'$qualifier': the check mark is 17 across", 17f, mark.width.toFloat(), 1f)
                assertEquals("centered 32.3 from the end", 32.3f, row.width - (mark.left + mark.width / 2f), 1f)
                val ink = render(mark).let { bitmap -> (0 until bitmap.height).flatMap { y -> (0 until bitmap.width).map { x -> bitmap.getPixel(x, y) } } }.filter { Color.alpha(it) == 255 }
                assertTrue("it has ink", ink.isNotEmpty())
                assertTrue("in the title color, not the accent", ink.all { it == colors.text })
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] The dot is the app's tint: `selectedTintColor` when the app set one; else the theme's primary color; else `#007AFF`. It does
     *      not follow the skin or the style.
     * [CN] 圆点是 App 的着色：App 设置过 `selectedTintColor` 时用它；否则用主题的主色；再否则 `#007AFF`。不跟随皮肤或样式。
     */
    @Test
    fun theDotFollowsTheAppsTintAndNothingElse() = withActivity { activity ->
        val built = open(activity)
        try {
            // [EN] The theme's primary color: AppCompat's attribute first, then the framework's. [CN] 主题主色：先取 AppCompat 的属性，再取框架的。
            val value = android.util.TypedValue()
            val themed = intArrayOf(androidx.appcompat.R.attr.colorPrimary, android.R.attr.colorPrimary).firstOrNull {
                activity.theme.resolveAttribute(it, value, true) && value.type >= android.util.TypedValue.TYPE_FIRST_COLOR_INT && value.type <= android.util.TypedValue.TYPE_LAST_COLOR_INT
            } != null
            assertEquals("no tint set: the theme's primary color, else #007AFF", if (themed) value.data else 0xFF007AFF.toInt(), built.bar.cyl_cardColors().accent)
            built.bar.selectedTintColor = 0xFF123456.toInt()
            assertEquals("a tint set by the app", 0xFF123456.toInt(), built.bar.cyl_cardColors().accent)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A pressed row is washed with the pressed colour (`rgba(120,120,128,0.20)` light, `0.36` dark), without a ripple.
     * [CN] 按下的行以按下颜色洗淡（浅色 `rgba(120,120,128,0.20)`、深色 `0.36`），没有波纹。
     */
    @Test
    fun aPressedRowIsWashedWithThePressedColorAndHasNoRipple() {
        for ((qualifier, wash) in listOf("" to 0x33787880, "night" to 0x5C787880)) withActivity(qualifier) { activity ->
            val built = open(activity)
            try {
                openLongPressCard(activity, built)
                val row = cardRows(built.controller)[0]
                assertFalse("'$qualifier': no ripple", row.background is RippleDrawable)
                row.background.state = intArrayOf(android.R.attr.state_pressed)
                assertEquals("'$qualifier': pressed", wash, (row.background.current as ColorDrawable).color)
                row.background.state = intArrayOf()
                assertEquals("'$qualifier': not pressed", Color.TRANSPARENT, (row.background.current as ColorDrawable).color)
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] The current folded row has a check mark and no dot, and no ", New content" is spoken on it, even when its tab has a badge.
     * [CN] 当前的折叠行有对勾而没有圆点，即使其 Tab 有角标，也不朗读“, New content”。
     */
    @Test
    fun theCurrentRowHasACheckMarkInsteadOfTheDotAndSaysNothingAboutIt() = withActivity { activity ->
        val built = open(activity, n = 6)
        try {
            val controller = built.controller
            val dot = CYLBadgeAccessibilityDescription(activity, "1")
            showRows(controller, listOf(
                CYLTabCardRow(CYLTabCardItem("tab3", "Tab3", showsUnreadDot = true), checked = true, dotDescription = dot),
                CYLTabCardRow(CYLTabCardItem("tab4", "Tab4", showsUnreadDot = true), dotDescription = dot),
            ), built.bar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            val rows = cardRows(controller).map { it as CYLTabCardRowView }
            assertNotNull("a check mark on the current row", rows[0].markerView)
            assertEquals("the title ends 58 before the end: the check mark's room", 58f, (rows[0].width - rows[0].titleView.right).toFloat(), 1f)
            assertEquals("and nothing about the badge is spoken", "Tab3", rows[0].contentDescription.toString())
            assertEquals("the other row has the dot and says so", "Tab4, " + CYLBadgeAccessibilityDescription(activity, "1"), rows[1].contentDescription.toString())
        } finally {
            built.close()
        }
    }

    /**
     * [EN] At a high density (where a rounded pixel is a tenth of a dp) the check mark is 17 dp across and the dot 9.6 dp.
     * [CN] 在高密度下（一个取整的像素只有十分之一 dp）对勾宽 17 dp，圆点宽 9.6 dp。
     */
    @Test
    fun theCheckMarkAndTheDotHaveTheirSizesAtAHighDensity() = withActivity("w360dp-h640dp-xxxhdpi") { activity ->
        val built = open(activity, n = 6)
        try {
            val controller = built.controller
            showRows(controller, listOf(
                CYLTabCardRow(CYLTabCardItem("tab3", "Tab3"), checked = true),
                CYLTabCardRow(CYLTabCardItem("tab4", "Tab4", showsUnreadDot = true)),
            ), built.bar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity, 1440, 2560)
            val density = activity.resources.displayMetrics.density
            val rows = cardRows(controller).map { it as CYLTabCardRowView }
            assertEquals("the check mark is 17 dp", 17f, rows[0].markerView!!.width / density, 0.15f)
            assertEquals("the dot is 9.6 dp", 9.6f, rows[1].markerView!!.width / density, 0.15f)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A create row has no dot, even with `showsUnreadDot`.
     * [CN] create 行没有圆点，即使 `showsUnreadDot` 为 true（S-r11）。
     */
    @Test
    fun aCreateRowHasNoDotEvenWhenItsFlagIsSet() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            openLongPressCard(activity, built, listOf(CYLTabCardItem("c", "New item", kind = CYLEnums.CYLTabCardItemKind.Create, showsUnreadDot = true)))
            val row = cardRows(built.controller)[0] as CYLTabCardRowView
            assertNull(row.markerView)
            assertEquals("and no dot is spoken", "New item", row.contentDescription.toString())
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The full-window layer carries `cyl.tabCard` as its tag (the document's id), the card `cyl.tabCard.card` and a row `cyl.tabCard.row.<identifier>`, as tag and as the resource id of the node; the id is never part of the spoken text.
     * [CN] 卡片与行以 tag 和节点的资源 id 带有测试 id；id 绝不是朗读文字的一部分。
     */
    @Test
    fun theCardAndItsRowsHaveTestIdsThatAreNeverSpoken() = withActivity { activity ->
        val built = open(activity)
        try {
            openLongPressCard(activity, built)
            val card = built.controller.cyl_card.cardView!!
            assertEquals("the full-window layer carries the id of the document", "cyl.tabCard", (card.parent as View).tag)
            assertEquals("cyl.tabCard.card", card.tag)
            assertEquals("cyl.tabCard.card", accessibilityInfo(card).viewIdResourceName)
            val row = cardRows(built.controller)[1]
            assertEquals("cyl.tabCard.row.second", row.tag)
            assertEquals("cyl.tabCard.row.second", accessibilityInfo(row).viewIdResourceName)
            assertFalse(row.contentDescription.toString().contains("cyl."))
        } finally {
            built.close()
        }
    }

    // MARK: - 2 Opening and closing 打开与关闭

    /**
     * [EN] Right after the card is added, before the opening step ran, the card and the veil are invisible (no flash of the final
     *      look), the card is scaled to 0.96; the opening step only animates them to 1.
     * [CN] 卡片刚加入、打开步骤尚未执行时，卡片与蒙层不可见（不会闪现最终外观），卡片缩放为 0.96；打开步骤只是把它们动画到 1。
     */
    @Test
    fun theFirstFrameOfTheCardIsInvisible() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            val card = controller.cyl_card.cardView!!
            val veil = controller.cyl_card.veilView!!
            assertEquals("the card is invisible at first", 0f, card.alpha, 0f)
            assertEquals("and the veil", 0f, veil.alpha, 0f)
            assertEquals("scaled to 0.96", 0.96f, card.scaleX, 0.001f)
            settle()
            assertEquals(1f, card.alpha, 0.001f)
            assertEquals(1f, veil.alpha, 0.001f)
            assertEquals(1f, card.scaleX, 0.001f)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The close is 150 ms of ease-in-out and only fades: the card does not scale; the layer goes when the animation ends.
     * [CN] 关闭是 150 毫秒的 ease-in-out，只有淡出：卡片不缩放；动画结束时覆盖层消失。
     */
    @Test
    fun theCloseIsAnEaseInOutFadeWithoutScale() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            openLongPressCard(activity, built)
            val card = controller.cyl_card.cardView!!
            controller.cyl_dismissTabCard(animated = true)
            // [EN] The animator's own settings are read (a frame sampled mid-way is not reliable under the paused test looper). [CN] 读取动画器自身的设置（在暂停的测试 Looper 下，取中间帧并不可靠）。
            assertEquals("150 ms", 150L, card.animate().duration)
            val curve = card.animate().interpolator!!
            assertTrue("ease-in-out: slow at the start", curve.getInterpolation(0.25f) < 0.2f)
            assertTrue("and slow at the end", curve.getInterpolation(0.75f) > 0.8f)
            val scales = (1..10).map { idleFor(15); card.scaleX }
            assertTrue("never scaled: $scales", scales.all { kotlin.math.abs(it - 1f) < 0.001f })
            idleFor(200)
            assertFalse("gone at the end", card.isAttachedToWindow)
            assertFalse(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] Back during the fade is caught too: it does not leave the screen.
     * [CN] 淡出期间的 Back 同样被接住：不会离开当前界面。
     */
    @Test
    fun aBackDuringTheFadeIsCaught() = withActivity { activity ->
        val built = open(activity)
        try {
            openLongPressCard(activity, built)
            built.controller.cyl_dismissTabCard(animated = true)
            activity.onBackPressedDispatcher.onBackPressed()
            assertFalse("the screen stays", activity.isFinishing)
            settle()
            assertFalse(activity.onBackPressedDispatcher.hasEnabledCallbacks())
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The haptic follows the tab taps: the light style is a key tap, the other styles a long press.
     * [CN] 触觉与 Tab 点击一致：轻触样式为按键点按，其他样式为长按。
     */
    @Test
    fun theCardHapticFollowsTheStyleOfTheTabTaps() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val played = ArrayList<Int>()
            controller.cyl_cardHaptic = { _, type -> played += type }
            controller.cyl_tabButtonHapticFeedbackEnabled = true
            controller.cyl_tabButtonHapticFeedbackStyle = CYLEnums.CYLImpactFeedbackStyle.Light
            openLongPressCard(activity, built)
            controller.cyl_dismissTabCard(animated = false)
            controller.cyl_tabButtonHapticFeedbackStyle = CYLEnums.CYLImpactFeedbackStyle.Heavy
            openLongPressCard(activity, built)
            assertEquals(listOf(HapticFeedbackConstants.KEYBOARD_TAP, HapticFeedbackConstants.LONG_PRESS), played)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A change of the configuration (language, font size, dark mode, orientation) closes the card.
     * [CN] 配置变化（语言、字号、深色模式、方向）会关闭卡片。
     */
    @Test
    fun aChangeOfTheConfigurationClosesTheCard() = withActivity { activity ->
        val built = open(activity)
        try {
            openLongPressCard(activity, built)
            built.controller.cyl_card.layerView!!.dispatchConfigurationChanged(android.content.res.Configuration(activity.resources.configuration))
            settle()
            assertFalse(built.controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A bar that leaves the window takes its card with it at once.
     * [CN] 离开窗口的 TabBar 立即带走其卡片。
     */
    @Test
    fun aBarThatLeavesTheWindowTakesItsCardWithIt() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            openLongPressCard(activity, built)
            assertTrue(controller.cyl_isTabCardShowing)
            (controller.view.parent as ViewGroup).removeView(controller.view)
            assertFalse("closed at once, without a fade", controller.cyl_isTabCardShowing)
            assertNull("and its layer is gone", controller.cyl_card.layerView)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A reload of the tabs closes the card before it replaces them; the other way round, a programmatic selection does not close it.
     * [CN] 重新加载 Tab 时先关闭卡片再替换 Tab；反过来，程序化的选中不会关闭卡片。
     */
    @Test
    fun aReloadClosesTheCardAndASelectionDoesNot() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            controller.selectedIndex = 2
            assertTrue("a selection leaves the card open", controller.cyl_isTabCardShowing)
            controller.setViewControllers(controller.viewControllers, controller.tabBarItemsAttributes)
            assertFalse("a reload closes it, at once", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - 3 While a card is open 卡片打开期间

    /**
     * [EN] A tap on a tab and on the PlusButton closes the card and selects nothing (so does a tap on More).
     * [CN] 点击 Tab 与 PlusButton 会关闭卡片且不选中任何东西（点击「更多」同样如此）。
     */
    @Test
    fun aTapOnATabAndOnThePlusButtonClosesTheCardAndSelectsNothing() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val heard = ArrayList<String>()
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { heard += "control" }
            }
            fun reopen() {
                controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
                controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
                settle()
                assertTrue(controller.cyl_isTabCardShowing)
            }
            reopen()
            controller.tabBar.tabBarButtonArray[2].performClick()
            settle()
            assertFalse(controller.cyl_isTabCardShowing)
            assertEquals("the tab is not selected", 0, controller.selectedIndex)
            reopen()
            built.bar.plusButton!!.performClick()
            settle()
            assertFalse(controller.cyl_isTabCardShowing)
            assertFalse("the plus page is not shown", built.bar.plusButtonActive)
            reopen()
            built.bar.cyl_moreButton!!.performClick()
            settle()
            assertFalse("a tap on More closes the long press card and opens nothing", controller.cyl_isTabCardShowing)
            assertTrue("nothing was reported", heard.isEmpty())
        } finally {
            built.close()
        }
    }

    @Test
    fun aFingerOnTheBarThroughTheCardOnlyClosesIt() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            for (view in listOf<View>(controller.tabBar.tabBarButtonArray[1], built.bar.plusButton!!, built.bar.cyl_moreButton!!)) {
                openLongPressCard(activity, built)
                val layer = controller.cyl_card.layerView!!
                val place = IntArray(2).also { view.getLocationOnScreen(it) }
                for (action in listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)) touch(layer, action, place[0] + view.width / 2f, place[1] + view.height / 2f)
                settle()
                assertFalse("the card is gone", controller.cyl_isTabCardShowing)
                assertEquals("and nothing is selected", 0, controller.selectedIndex)
                assertFalse(built.bar.plusButtonActive)
                assertFalse(controller.cyl_moreSheet.isShowing)
            }
        } finally {
            built.close()
        }
    }

    /**
     * [EN] While a card is open, the page and the bar are out of the screen reader and the keyboard focus (also a view beside the
     *      controller's view); Escape closes the card; everything is given back.
     * [CN] 卡片打开期间，页面与 TabBar（以及与控制器视图并列的视图）不在读屏与键盘焦点范围内；Escape 关闭卡片；一切都被归还。
     */
    @Test
    fun theWindowBehindTheCardIsOutOfReachAndEscapeClosesIt() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val decor = activity.window.decorView as ViewGroup
            val beside = FrameLayout(activity)
            decor.addView(beside, 0)
            // [EN] The page's root in the window: the child of the decor that holds the controller's view. [CN] 页面在窗口中的根：装饰视图中包含控制器视图的子视图。
            var pageRoot: View = controller.view
            while (pageRoot.parent is View && pageRoot.parent !== decor) pageRoot = pageRoot.parent as View
            val focusBefore = (pageRoot as ViewGroup).descendantFocusability
            val pageBefore = pageRoot.importantForAccessibility
            val besideBefore = beside.importantForAccessibility
            openLongPressCard(activity, built)
            assertEquals("the page: hidden", View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS, pageRoot.importantForAccessibility)
            assertEquals("a view beside it: hidden too", View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS, beside.importantForAccessibility)
            assertEquals("no keyboard focus behind the card", ViewGroup.FOCUS_BLOCK_DESCENDANTS, pageRoot.descendantFocusability)
            val layer = controller.cyl_card.layerView!!
            assertNotEquals(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS, layer.importantForAccessibility)
            layer.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_ESCAPE))
            layer.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_UP, KeyEvent.KEYCODE_ESCAPE))
            settle()
            assertFalse("Escape closes it", controller.cyl_isTabCardShowing)
            assertEquals("the page is back", pageBefore, pageRoot.importantForAccessibility)
            assertEquals("and the beside view", besideBefore, beside.importantForAccessibility)
            assertEquals("and the focus", focusBefore, pageRoot.descendantFocusability)
        } finally {
            built.close()
        }
    }

    private fun assertNotEquals(unexpected: Int, actual: Int) = assertTrue("not $unexpected", unexpected != actual)

    /**
     * [EN] A tap on the card's padding does nothing (the card stays); a tap outside the card closes it. Also: when the screen reader asks
     *      the card to dismiss, it closes.
     * [CN] 点击卡片的内边距什么都不做（卡片保持打开）；点击卡片之外会关闭它。读屏要求关闭时卡片也会关闭。
     */
    @Test
    fun aTapOnThePaddingDoesNothingAndATapOutsideClosesTheCard() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            openLongPressCard(activity, built)
            val layer = controller.cyl_card.layerView!!
            val card = controller.cyl_card.cardView!!
            fun tap(x: Float, y: Float) {
                for (action in listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)) touch(layer, action, x, y)
                settle()
            }
            tap(card.left + 20f, card.top + 3f)
            assertTrue("the padding above the first row: nothing", controller.cyl_isTabCardShowing)
            tap(card.left + 20f, card.bottom - 3f)
            assertTrue("and below the last", controller.cyl_isTabCardShowing)
            tap(2f, 2f)
            assertFalse("outside the card: it closes", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - 4 Long press 长按

    /**
     * [EN] Where "More" takes no part in the long press (symmetry off, or no plus button), a hold does nothing, as in the previous release: no
     *      callback, nothing selected, the library's More page does not open and no card opens; the lift is no tap.
     * [CN] 「更多」不参与长按的地方（对称关闭或没有 PlusButton），按住什么也不做，与上一个版本相同：没有回调、不选中任何东西、库自带的「更多」页面不打开、
     *      不打开卡片；抬起不是点击。
     */
    @Test
    fun aHoldOnMoreWhereMoreTakesNoPartDoesNothing() {
        val heard = ArrayList<String>()
        withActivity { activity ->
            val built = open(activity, 7, symmetric = false)
            try {
                val controller = built.controller
                controller.cyl_didLongPressControlBlock = { _, _ -> heard += "false" }
                longPress(built.bar.cyl_moreButton!!)
                assertFalse("symmetry off: the library's page does not open", controller.cyl_isMoreSelected)
                assertFalse("and was never added", controller.cyl_moreViewController.isAdded)
                assertEquals(0, controller.selectedIndex)
                assertFalse(controller.cyl_isTabCardShowing)
            } finally {
                built.close()
            }
        }
        withActivity { activity ->
            val controller = CYLTabBarController(activity, (0 until 7).map { CYLPlusSymmetrySupport.Page() }, attributes(*Array(7) { "Tab$it" }), CYLEnums.CYLTabBarStyleType.Default, "no-plus-more-hold")
            activity.setContentView(controller.view)
            idle()
            try {
                controller.cyl_didLongPressControlBlock = { _, _ -> heard += "no plus" }
                longPress(controller.tabBar.cyl_moreButton!!)
                assertFalse("no plus button: the library's page does not open", controller.cyl_isMoreSelected)
                assertFalse(controller.cyl_moreViewController.isAdded)
                assertEquals(0, controller.selectedIndex)
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext("no-plus-more-hold")
            }
        }
        assertTrue("no callback in either case", heard.isEmpty())
    }

    /**
     * [EN] On a symmetric bar a hold on More opens the card of the folded tabs with or without a listener; a listener hears the callback.
     *      The lift selects nothing and opens no page.
     * [CN] 对称的 TabBar 上，无论有无监听者，按住「更多」都打开折叠 Tab 的卡片；监听者收到回调。抬起不选中任何东西、不打开页面。
     */
    @Test
    fun aHoldOnMoreOpensTheCardWithOrWithoutAListener() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            longPress(built.bar.cyl_moreButton!!)
            assertEquals(1, heard)
            assertFalse("a listener: the lift does nothing", controller.cyl_isMoreSelected)
            assertTrue(controller.cyl_isTabCardShowing)
            controller.cyl_dismissTabCard(animated = false)
            settle()
            controller.cyl_didLongPressControlBlock = null
            longPress(built.bar.cyl_moreButton!!)
            assertEquals("nobody listens: no callback", 1, heard)
            assertFalse("and the lift is no tap: the page stays closed", controller.cyl_isMoreSelected)
            assertFalse(controller.cyl_moreViewController.isAdded)
            assertEquals(0, controller.selectedIndex)
            assertTrue("and the card all the same", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] More takes the long press duration of the controller, when it is created and when the duration changes.
     * [CN] 「更多」使用控制器的长按时长，创建时与时长变化时都是。
     */
    @Test
    fun moreFollowsTheLongPressDuration() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            assertEquals(0.5, built.bar.cyl_moreButton!!.longPressDuration, 0.0)
            controller.cyl_tabBarItemLongPressDuration = 0.2
            assertEquals(0.2, built.bar.cyl_moreButton!!.longPressDuration, 0.0)
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            touch(built.bar.cyl_moreButton!!, MotionEvent.ACTION_DOWN)
            idleFor(250)
            assertEquals("it fires after 0.2 s", 1, heard)
            touch(built.bar.cyl_moreButton!!, MotionEvent.ACTION_UP)
            Unit
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A "More" that is created after the duration was set takes that duration at once (not only when the duration changes).
     * [CN] 在时长设置之后才创建的「更多」立即使用该时长（而不只是在时长变化时）。
     */
    @Test
    fun aMoreCreatedLaterTakesTheLongPressDurationAtOnce() = withActivity { activity ->
        val built = open(activity, 2)
        try {
            val controller = built.controller
            assertNull("two tabs and a plus button need no More", controller.tabBar.cyl_moreButton)
            controller.cyl_tabBarItemLongPressDuration = 0.2
            val titles = arrayOf("A", "B", "C", "D", "E", "F", "G")
            controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            idle()
            assertEquals(0.2, controller.tabBar.cyl_moreButton!!.longPressDuration, 0.0)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The lift after a long press is neither a swipe nor a tap, however far the finger went.
     * [CN] 长按之后的抬起既不是滑动也不是点击，无论手指移动多远。
     */
    @Test
    fun theLiftAfterALongPressIsNeitherASwipeNorATap() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            val controller = built.controller
            val gestures = ArrayList<CYLEnums.CYLTabBarItemGesture>()
            controller.cyl_tabBarItemGestureHandler = { _, gesture, _, _ -> gestures += gesture }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            val button = controller.tabBar.tabBarButtonArray[1]
            touch(button, MotionEvent.ACTION_DOWN)
            idleFor(700)
            touch(button, MotionEvent.ACTION_MOVE, x = 200f)
            touch(button, MotionEvent.ACTION_UP, x = 200f)
            settle()
            assertEquals("only the long press is reported", listOf(CYLEnums.CYLTabBarItemGesture.LongPress), gestures)
            assertEquals(0, controller.selectedIndex)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] With nobody listening (no callback, no handler, no delegate, no supplier) a hold on a tab and a slide of more than 48 dp still
     *      swipes, as in the previous release: here the swipe switches the tab.
     * [CN] 没有任何监听者（没有回调、处理器、代理与提供者）时，按住 Tab 再滑动超过 48 dp 仍是滑动，与上一个版本相同：这里滑动会切换 Tab。
     */
    @Test
    fun withNobodyListeningAHoldAndASlideStillSwipes() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            val controller = built.controller
            controller.cyl_swipeToSwitchTabEnabled = true
            val button = controller.tabBar.tabBarButtonArray[1]
            var swipes = 0
            button.onSwipe = button.onSwipe!!.let { wired -> { toLeft: Boolean -> swipes++; wired(toLeft) } }
            touch(button, MotionEvent.ACTION_DOWN)
            idleFor(700)
            touch(button, MotionEvent.ACTION_MOVE, x = -200f)
            touch(button, MotionEvent.ACTION_UP, x = -200f)
            settle()
            assertEquals("the slide after the hold is a swipe", 1, swipes)
            assertEquals("which switches no tab (P0)", 0, controller.selectedIndex)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A long press on the plus button fires the four callbacks with the plus button, asks the supplier and opens the card above it;
     *      the lift selects nothing (not the plus page either); the duration is the controller's.
     * [CN] 长按 PlusButton 以 PlusButton 触发四个回调、询问提供者并在其上方打开卡片；抬起不选中任何东西（也不进入 PlusButton 页面）；时长为控制器的时长。
     */
    @Test
    fun aLongPressOnThePlusButtonOpensTheCardAndItsLiftDoesNotClickIt() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            val heard = ArrayList<String>()
            val gestures = ArrayList<Pair<CYLEnums.CYLTabBarItemGesture, Any?>>()
            controller.cyl_didLongPressControlBlock = { _, control -> heard += if (control === plus) "block" else "other" }
            controller.cyl_tabBarItemGestureHandler = { _, gesture, control, page -> gestures += gesture to (control === plus && page == null) }
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard += if (control === plus) "delegate" else "other" }
                override fun tabBarController_didRecognizeTabBarItemGesture(tabBarController: CYLTabBarController, gesture: CYLEnums.CYLTabBarItemGesture, control: View, viewController: CYLViewController?) { heard += if (control === plus && viewController == null) "recognized" else "other" }
            }
            controller.cyl_itemsForLongPressControlBlock = { _, control -> if (control === plus) items().take(2) else null }
            controller.cyl_tabBarItemLongPressDuration = 0.2
            touch(plus, MotionEvent.ACTION_DOWN)
            idleFor(150)
            assertTrue("not yet", heard.isEmpty())
            idleFor(100)
            assertEquals(listOf("block", "delegate", "recognized"), heard)
            assertEquals(listOf(CYLEnums.CYLTabBarItemGesture.LongPress to true), gestures)
            assertTrue(controller.cyl_isTabCardShowing)
            assertSame(plus, controller.cyl_card.anchorView)
            assertEquals(listOf("First item", "Second item"), cardTitles(controller))
            touch(plus, MotionEvent.ACTION_UP)
            settle()
            assertFalse("the lift did not show the plus page", built.bar.plusButtonActive)
            assertTrue("the card is still open", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The plus button's long press is wired only when a supplier (rows) is set: without one its touch handling is the base's (no listener
     *      on it, the callbacks hear nothing, the lift clicks); with one, the callbacks fire and the lift is swallowed; remove the supplier and it
     *      is unwired again.
     * [CN] 只有设置了提供者（各行）时才接入 PlusButton 的长按：没有提供者时它的触摸处理与基线相同（上面没有监听器，回调收不到任何东西，抬起即点击）；
     *      有提供者时回调触发且抬起被吞掉；移除提供者后又恢复为未接入。
     */
    @Test
    fun theLongPressOfThePlusButtonIsWiredOnlyWhileASupplierIsSet() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            controller.cyl_tabBarItemGestureHandler = { _, _, _, _ -> heard++ }
            assertFalse("no supplier: not wired", wired(built.bar.plusButton!!))
            longPress(plus)
            assertEquals("callbacks alone hear nothing from the plus button", 0, heard)
            assertTrue("and the lift clicks it, as in the base", built.bar.plusButtonActive)

            controller.selectedIndex = 0
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> null }
            assertTrue("a supplier: wired", wired(built.bar.plusButton!!))
            longPress(plus)
            assertEquals("the callbacks fire (block and handler)", 2, heard)
            assertFalse("no rows: no card", controller.cyl_isTabCardShowing)
            assertFalse("the lift of a long press is swallowed", built.bar.plusButtonActive)

            controller.cyl_itemsForLongPressControlBlock = null
            assertFalse("supplier removed: unwired again", wired(built.bar.plusButton!!))
            longPress(plus)
            assertEquals("nothing more heard", 2, heard)
            assertTrue("the lift clicks again", built.bar.plusButtonActive)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] Any delegate wires the plus button's long press; its answer on the hold decides (null: no long press). The wiring follows the
     *      delegate, and a bar rebuilt by `cyl_reloadTabButtons` keeps the wiring that matches.
     * [CN] 只要设置了代理就接入 PlusButton 的长按；按住时由代理的回答决定（null：不算长按）。接入跟随代理，`cyl_reloadTabButtons` 重建 TabBar 后保持相应的接入状态。
     */
    @Test
    fun aDelegateWiresThePlusLongPressToo() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            assertFalse("neither a block nor a delegate: not wired", wired(built.bar.plusButton!!))
            controller.delegate = object : CYLTabBarControllerDelegate {}
            assertTrue("any delegate is asked", wired(built.bar.plusButton!!))
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? = null
            }
            assertTrue(wired(built.bar.plusButton!!))
            built.bar.cyl_reloadTabButtons()
            assertTrue("a reload keeps it", wired(built.bar.plusButton!!))
            controller.delegate = null
            assertFalse(wired(built.bar.plusButton!!))
            built.bar.cyl_reloadTabButtons()
            assertFalse("a reload without a supplier stays unwired", wired(built.bar.plusButton!!))
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A supplier that is set wins over the delegate, even when it returns null.
     * [CN] 设置了提供者时，即使它返回 null，也以它为准，不再询问代理。
     */
    @Test
    fun aSupplierThatReturnsNullStillWinsOverTheDelegate() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            val controller = built.controller
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? = items()
            }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            assertTrue("no supplier: the delegate answers", controller.cyl_isTabCardShowing)
            controller.cyl_dismissTabCard(animated = false)
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> null }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            assertFalse("a supplier that says null: no card", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The plus button is shared by every bar of its context, so it may come to a reload with the long press of another bar on it: the
     *      reload takes that one away when this controller has no supplier, and replaces it by its own when it has one. The touch listener
     *      of the app is another matter (see the next test).
     * [CN] PlusButton 由同一 context 的所有 TabBar 共用，因此重新加载时它上面可能还留着另一个 TabBar 的长按：本控制器没有提供者时重新加载会把它拿掉，
     *      有提供者时换成自己的。App 自己的触摸监听器是另一回事（见下一个测试）。
     */
    @Test
    fun aReloadReplacesTheLongPressAnotherBarLeftOnThePlusButton() = withActivity { activity ->
        val other = open(activity, 2, plusPage = true)
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            try {
                var otherHeard = 0
                other.controller.cyl_itemsForLongPressControlBlock = { _, _ -> null }
                other.controller.cyl_didLongPressControlBlock = { _, _ -> otherHeard++ }
                plus.setOnTouchListener(CYLTabBar.PlusLongPress(plus, other.controller))
                assertTrue("the stale long press is there", wired(plus))
                built.bar.cyl_reloadTabButtons()
                assertFalse("no supplier: the reload takes it away", wired(built.bar.plusButton!!))
                assertNull(built.bar.plusButton!!.cyl_touchListener())
                controller.cyl_itemsForLongPressControlBlock = { _, _ -> null }
                built.bar.plusButton!!.setOnTouchListener(CYLTabBar.PlusLongPress(built.bar.plusButton!!, other.controller))
                built.bar.cyl_reloadTabButtons()
                assertSame("a supplier: it is this controller's now", controller, (built.bar.plusButton!!.cyl_touchListener() as CYLTabBar.PlusLongPress).controller)
                var heard = 0
                controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
                assertNull("replaced, not wrapped", (built.bar.plusButton!!.cyl_touchListener() as CYLTabBar.PlusLongPress).next)
                longPress(built.bar.plusButton!!)
                assertEquals(1, heard)
                assertEquals("the other bar hears nothing", 0, otherHeard)
            } finally {
                other.close()
            }
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The touch listener of the app stays on the plus button: it survives a reload and the coming and going of the supplier, and while the
     *      long press is installed over it, it still hears the touches first.
     * [CN] App 自己的触摸监听器保留在 PlusButton 上：重新加载以及提供者的出现与消失都不会拿掉它，长按装在它之上时它仍先收到触摸。
     */
    @Test
    fun theTouchListenerOfTheAppSurvivesTheReloadAndTheSupplier() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            var touched = 0
            val mine = View.OnTouchListener { _, _ -> touched++; false }
            plus.setOnTouchListener(mine)
            built.bar.cyl_reloadTabButtons()
            assertSame("no supplier: the reload leaves it alone", mine, built.bar.plusButton!!.cyl_touchListener())
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> null }
            val installed = built.bar.plusButton!!.cyl_touchListener() as CYLTabBar.PlusLongPress
            assertSame("a supplier: the long press goes over it and passes the touches on", mine, installed.next)
            touch(built.bar.plusButton!!, MotionEvent.ACTION_DOWN)
            touch(built.bar.plusButton!!, MotionEvent.ACTION_UP)
            assertEquals("the app still hears the touches", 2, touched)
            controller.cyl_itemsForLongPressControlBlock = null
            assertSame("the supplier is gone: the app's listener is back alone", mine, built.bar.plusButton!!.cyl_touchListener())
            built.bar.cyl_reloadTabButtons()
            assertSame(mine, built.bar.plusButton!!.cyl_touchListener())
        } finally {
            built.close()
        }
    }

    @Test
    fun aHoldWhoseBlockIsRemovedByItsOwnCallbackKeepsItsLift() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            val clicks = countClicks(plus)
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            controller.cyl_didLongPressControlBlock = { _, _ -> controller.cyl_itemsForLongPressControlBlock = null }
            longPress(plus)
            assertEquals("the lift does not click", 0, clicks[0])
            assertTrue("the card stays", controller.cyl_card.isShowing)
            assertFalse("after the lift the long press is gone", wired(plus))
        } finally {
            built.close()
        }
    }

    @Test
    fun aBlockSetAgainDuringAShortHoldLeavesNoLongPressBehind() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            val clicks = countClicks(plus)
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            touch(plus, MotionEvent.ACTION_DOWN)
            controller.cyl_itemsForLongPressControlBlock = null
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            touch(plus, MotionEvent.ACTION_UP)
            idleFor(700)
            assertEquals("a short hold is a click", 1, clicks[0])
            assertEquals(0, heard)
            assertFalse(controller.cyl_card.isShowing)
        } finally {
            built.close()
        }
    }

    @Test
    fun theLongPressGoesOverATouchListenerTheAppSetsLater() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            var touched = 0
            plus.setOnTouchListener { _, _ -> touched++; false }
            longPress(plus)
            assertTrue(controller.cyl_card.isShowing)
            assertTrue("the app still hears the touches", touched > 0)
        } finally {
            built.close()
        }
    }

    // MARK: - 4b The long press of the plus button, by its paths 逐条路径看 PlusButton 的长按

    /**
     * [EN] Counts the clicks the plus button gets (the bar's own click listener is replaced for the test).
     * [CN] 统计 PlusButton 收到的点击次数（测试中替换了 TabBar 自己的点击监听器）。
     */
    private fun countClicks(plus: View): IntArray {
        val clicks = IntArray(1)
        plus.setOnClickListener { clicks[0]++ }
        return clicks
    }

    /**
     * [EN] A quick tap with a supplier set (down, up before the duration) fires nothing later: no card opens when the duration passes, and the
     *      plus button is clicked once.
     * [CN] 设置了提供者时的快速点击（在时长之前抬起）之后不会再触发任何东西：时长过去后不打开卡片，PlusButton 被点击一次。
     */
    @Test
    fun aQuickTapWithASupplierClicksOnceAndOpensNoCard() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            val plus = built.bar.plusButton!!
            val clicks = countClicks(plus)
            touch(plus, MotionEvent.ACTION_DOWN)
            touch(plus, MotionEvent.ACTION_UP)
            idleFor(700)
            assertEquals("one click", 1, clicks[0])
            assertEquals("no long press", 0, heard)
            assertFalse("no card", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A finger that moves past the touch slop, or a touch that is cancelled, before the duration passes opens no card and fires nothing.
     * [CN] 在时长之前手指移动超过触摸容差，或触摸被取消，都不会打开卡片，也不触发任何东西。
     */
    @Test
    fun aMoveBeyondTheSlopOrACancelOpensNoCard() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            val plus = built.bar.plusButton!!
            touch(plus, MotionEvent.ACTION_DOWN)
            touch(plus, MotionEvent.ACTION_MOVE, x = 205f)
            idleFor(700)
            assertEquals("moved away: nothing fires", 0, heard)
            assertFalse(controller.cyl_isTabCardShowing)
            touch(plus, MotionEvent.ACTION_UP, x = 205f)
            touch(plus, MotionEvent.ACTION_DOWN)
            touch(plus, MotionEvent.ACTION_CANCEL)
            idleFor(700)
            assertEquals("cancelled: nothing fires", 0, heard)
            assertFalse(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] With a delegate and no block (the delegate gives no rows) a hold on the plus button reports nothing, opens no card, and the lift
     *      clicks the plus button, as in the previous release.
     * [CN] 只有代理、没有 block（代理不给出各行）时，按住 PlusButton 不报告任何东西、不打开卡片，抬起照旧点击 PlusButton，与上一个版本相同。
     */
    @Test
    fun aDelegateThatGivesNoRowsLeavesTheLiftAClick() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            var heard = 0
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
            }
            longPress(built.bar.plusButton!!)
            assertEquals("without rows the hold is no long press", 0, heard)
            assertFalse("no rows: no card", controller.cyl_isTabCardShowing)
            assertTrue("and the lift clicks the plus button", built.bar.plusButtonActive)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A delegate that returns a list is asked first and once, then the callbacks fire; an empty list opens no card and still takes the
     *      lift. Rows it prepares in the callback come too late.
     * [CN] 返回列表的代理先被询问且只询问一次，随后触发回调；空列表不打开卡片，但仍接管抬起。在回调中准备的行来不及显示。
     */
    @Test
    fun theDelegateIsAskedOnceBeforeTheCallbackOfThePlusLongPress() = withActivity { activity ->
        for (ready in listOf(false, true)) {
            val built = open(activity, plusPage = true)
            try {
                val controller = built.controller
                val order = ArrayList<String>()
                var rows: List<CYLTabCardItem> = if (ready) items() else emptyList()
                controller.delegate = object : CYLTabBarControllerDelegate {
                    override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) {
                        order += "delegate"
                        rows = items()
                    }
                    override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? {
                        order += "items"
                        return rows
                    }
                }
                longPress(built.bar.plusButton!!)
                assertEquals(listOf("items", "delegate"), order)
                assertEquals("a card only with rows", ready, controller.cyl_isTabCardShowing)
                assertFalse("the lift does not click", built.bar.plusButtonActive)
                controller.cyl_dismissTabCard(animated = false)
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] With a rows block set the lift never clicks the plus button, also when the block has no rows. [CN] 设置了行的 block 时，即使没有行，抬起也不会点击 PlusButton。
     */
    @Test
    fun aBlockWithoutRowsStillKeepsTheLiftFromClickingThePlusButton() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            var asked = 0
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> asked++; emptyList() }
            longPress(built.bar.plusButton!!)
            assertEquals(1, asked)
            assertFalse(controller.cyl_isTabCardShowing)
            assertFalse("the lift does not click", built.bar.plusButtonActive)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The order of a long press on the plus button: the block, the gesture handler, the delegate, the delegate's gesture report, and only
     *      then the rows are asked for.
     * [CN] 长按 PlusButton 的顺序：block、手势处理器、代理、代理的手势报告，然后才询问各行。
     */
    @Test
    fun theCallbacksOfThePlusLongPressComeBeforeTheRowsAreAskedFor() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val order = ArrayList<String>()
            controller.cyl_didLongPressControlBlock = { _, _ -> order += "block" }
            controller.cyl_tabBarItemGestureHandler = { _, _, _, _ -> order += "handler" }
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { order += "delegate" }
                override fun tabBarController_didRecognizeTabBarItemGesture(tabBarController: CYLTabBarController, gesture: CYLEnums.CYLTabBarItemGesture, control: View, viewController: CYLViewController?) { order += "recognized" }
            }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> order += "items"; items() }
            longPress(built.bar.plusButton!!)
            assertEquals(listOf("block", "handler", "delegate", "recognized", "items"), order)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A second long press on the plus button closes the card (and its lift is swallowed too); after a long press whose lift was swallowed,
     *      the same plus button pressed again with a quick tap clicks once and opens no new card: each press starts from a clean state.
     * [CN] 再次长按 PlusButton 会关闭卡片（其抬起同样被吞掉）；一次抬起被吞掉的长按之后，同一个 PlusButton 再快速点击一次，会点击一次且不打开新卡片：
     *      每次按压都从干净的状态开始。
     */
    @Test
    fun aSecondLongPressClosesTheCardAndTheNextTapStartsClean() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            val plus = built.bar.plusButton!!
            val clicks = countClicks(plus)
            longPress(plus)
            assertTrue("the first long press opens the card", controller.cyl_isTabCardShowing)
            longPress(plus)
            assertFalse("the second closes it", controller.cyl_isTabCardShowing)
            assertEquals("both lifts were swallowed", 0, clicks[0])
            touch(plus, MotionEvent.ACTION_DOWN)
            touch(plus, MotionEvent.ACTION_UP)
            idleFor(700)
            assertEquals("a quick tap clicks once", 1, clicks[0])
            assertFalse("and opens no card", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - 4c The focus of the card 卡片的焦点

    /**
     * [EN] With the screen reader on, the first row takes the keyboard focus and the accessibility focus when the card has opened, and the
     *      pressed control gets the accessibility focus back when it has closed (Android's own departure from docs/Tab-Card.md, which says
     *      the focus is not returned).
     * [CN] 读屏开启时，卡片打开后第一行获得键盘焦点与无障碍焦点，关闭后被按的控件重新获得无障碍焦点（这是 Android 自己对 docs/Tab-Card.md 的偏离，
     *      文档写的是不归还焦点）。
     */
    @Test
    fun theFirstRowTakesTheFocusAndTheControlGetsItBack() = withActivity { activity ->
        val manager = activity.getSystemService(android.view.accessibility.AccessibilityManager::class.java)
        shadowOf(manager).setEnabled(true)
        shadowOf(manager).setTouchExplorationEnabled(true)
        val built = open(activity)
        try {
            val controller = built.controller
            openLongPressCard(activity, built)
            val first = cardRows(controller)[0]
            assertNotNull("the keyboard focus is inside the card layer", controller.cyl_card.layerView!!.findFocus())
            assertTrue("the first row has the accessibility focus", first.isAccessibilityFocused)
            val control = built.bar.tabBarButtonArray[1]
            assertFalse(control.isAccessibilityFocused)
            controller.cyl_dismissTabCard(animated = false)
            assertTrue("the control has the accessibility focus back", control.isAccessibilityFocused)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A key sent to the window reaches the card layer even when the card opened from a touch (touch mode: no row takes the keyboard
     *      focus, the layer does), so Escape closes the card.
     * [CN] 即使卡片由触摸打开（触摸模式：没有行能获得键盘焦点，由覆盖层获得），发给窗口的按键也会到达覆盖层，因此 Escape 关闭卡片。
     */
    @Test
    fun anEscapeSentToTheWindowClosesTheCardOpenedByATouch() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            openLongPressCard(activity, built)
            assertTrue(controller.cyl_isTabCardShowing)
            val decor = activity.window.decorView
            decor.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_ESCAPE))
            decor.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_UP, KeyEvent.KEYCODE_ESCAPE))
            settle()
            assertFalse("Escape closes it", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - 5 Holes of the older tests 旧测试中的漏洞

    @Test
    fun rightToLeftMirrorsTheRowsAndThePivot() = withActivity { activity ->
        CYLLocalization.language = "ar"
        try {
            val built = open(activity, 4)
            try {
                val controller = built.controller
                openLongPressCard(activity, built, tab = 0)
                val row = cardRows(controller)[0] as CYLTabCardRowView
                assertTrue("the dot is in the left half of the row", row.markerView!!.let { it.left + it.width / 2f < row.width / 2f })
                assertEquals("the first tab is at the right: the card grows from its right corner", controller.cyl_card.cardView!!.width.toFloat(), controller.cyl_card.cardView!!.pivotX, 0.5f)
                controller.cyl_dismissTabCard(animated = false)
                openLongPressCard(activity, built, tab = 3)
                assertEquals("the last tab is at the left: the card grows from its left corner", 0f, controller.cyl_card.cardView!!.pivotX, 0.01f)
                controller.cyl_dismissTabCard(animated = false)
                openLongPressCard(activity, built, listOf(CYLTabCardItem("a", "Plain", ColorDrawable(Color.GRAY))), tab = 1)
                val plainRow = cardRows(controller)[0] as CYLTabCardRowView
                assertEquals("RTL: the title starts 61.5 from the right border", 61.5f, (plainRow.width - plainRow.titleView.right).toFloat(), 1f)
            } finally {
                built.close()
            }
        } finally {
            CYLLocalization.language = null
        }
    }

    @Test
    fun theCardGrowsFromTheCornerNearestTheControl() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            val controller = built.controller
            openLongPressCard(activity, built, tab = 3)
            val last = controller.cyl_card.cardView!!
            assertEquals("the last tab: the right corner", last.width.toFloat(), last.pivotX, 0.5f)
            controller.cyl_dismissTabCard(animated = false)
            openLongPressCard(activity, built, tab = 0)
            assertEquals("the first tab: the left corner", 0f, controller.cyl_card.cardView!!.pivotX, 0.5f)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The insets of the window reach the card: a cutout on one side moves it, a status bar takes room from it; no room closes it.
     * [CN] 窗口的内边距会到达卡片：一侧的挖孔使其移动，状态栏占用其空间；没有空间时关闭。
     */
    @Test
    fun theInsetsOfTheWindowMoveTheCardAndTakeItsRoom() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val rows = (0 until 5).map { plain("r$it", "Row $it") }
            openLongPressCard(activity, built, rows)
            val layer = controller.cyl_card.layerView!!
            val card = controller.cyl_card.cardView!!
            val anchor = controller.tabBar.tabBarButtonArray[1]
            val there = IntArray(2).also { anchor.getLocationInWindow(it) }
            fun expected(left: Float, top: Float, right: Float = 0f) = CYLTabCardLayout.frame(CYLTabCardLayout.Space(320f, left, right, top), CYLTabCardLayout.Anchor(there[0].toFloat(), there[1].toFloat(), anchor.width.toFloat()), 5)
            val none = expected(0f, 0f)
            assertEquals("no insets", none.y, card.top.toFloat(), 1f)
            fun dispatch(left: Int, top: Int, right: Int = 0) {
                val insets = WindowInsetsCompat.Builder()
                    .setInsets(WindowInsetsCompat.Type.statusBars(), Insets.of(0, top, 0, 0))
                    .setInsets(WindowInsetsCompat.Type.displayCutout(), Insets.of(left, 0, right, 0))
                    .build()
                ViewCompat.dispatchApplyWindowInsets(layer, insets)
                layer.requestLayout()
                layoutDecor(activity)
            }
            dispatch(left = 150, top = 100)
            val inset = expected(150f, 100f)
            assertEquals("the cutout moves the card: x", inset.x, card.left.toFloat(), 1f)
            assertEquals("and narrows it", inset.width, card.width.toFloat(), 1f)
            assertEquals("the status bar takes room: y", inset.y, card.top.toFloat(), 1f)
            assertEquals("and height", inset.height, card.height.toFloat(), 1f)
            assertTrue("the card scrolls now", inset.scrolls)
            dispatch(left = 0, top = 0, right = 150)
            val right = expected(0f, 0f, right = 150f)
            assertEquals("a cutout on the right narrows the card", right.width, card.width.toFloat(), 1f)
            assertEquals("and moves it", right.x, card.left.toFloat(), 1f)
            dispatch(left = 0, top = 460)
            settle()
            assertFalse("no room at all: the card closes", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A hold belongs to the library whatever kind of listener the app has: the block alone, the gesture handler alone, the rows supplier
     *      alone or the delegate alone. On "More" of a symmetric bar the callback is heard (but for the supplier, which is asked for no rows
     *      there) and the lift selects nothing; on a tab only the supplier takes the slide after the hold, for the others it stays a swipe.
     * [CN] 无论 App 是哪种监听者，按住都归库处理：只有 block、只有手势处理器、只有行的提供者、只有代理。对称 TabBar 的「更多」上，回调被听到（提供者除外，
     *      它在那里不被询问各行）且抬起不选中任何东西；在 Tab 上，只有提供者会接管按住之后的滑动，其他监听者下仍是滑动切换。
     */
    @Test
    fun eachKindOfListenerMakesTheHoldOnMoreTheLibrarysAndItsLiftSelectsNothing() {
        for (kind in listOf("block", "handler", "supplier", "delegate")) withActivity { activity ->
            val built = open(activity)
            try {
                val controller = built.controller
                var heard = 0
                when (kind) {
                    "block" -> controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
                    "handler" -> controller.cyl_tabBarItemGestureHandler = { _, _, _, _ -> heard++ }
                    "supplier" -> controller.cyl_itemsForLongPressControlBlock = { _, _ -> heard++; null }
                    else -> controller.delegate = object : CYLTabBarControllerDelegate {
                        override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
                    }
                }
                longPress(built.bar.cyl_moreButton!!)
                assertFalse("$kind: the lift selects nothing", controller.cyl_isMoreSelected)
                assertFalse("$kind: and opens no page", controller.cyl_moreViewController.isAdded)
                assertTrue("$kind: the card of the folded tabs", controller.cyl_isTabCardShowing)
                assertEquals("$kind: heard once, unless it asks for rows or is an item gesture receiver", if (kind == "supplier" || kind == "handler") 0 else 1, heard)
                controller.cyl_dismissTabCard(animated = false)
                settle()
                controller.cyl_swipeToSwitchTabEnabled = true
                val tab = built.bar.tabBarButtonArray[1]
                var swipes = 0
                tab.onSwipe = tab.onSwipe!!.let { wired -> { toLeft: Boolean -> swipes++; wired(toLeft) } }
                touch(tab, MotionEvent.ACTION_DOWN)
                idleFor(700)
                touch(tab, MotionEvent.ACTION_MOVE, x = -200f)
                touch(tab, MotionEvent.ACTION_UP, x = -200f)
                settle()
                assertEquals("$kind: only a supplier takes the slide after the hold", if (kind == "supplier") 0 else 1, swipes)
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] A change of one dimension of the window alone closes the card.
     * [CN] 窗口仅一个维度变化也会关闭卡片。
     */
    @Test
    fun aResizeOfOneDimensionClosesTheCard() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            layoutDecor(activity, 320, 470)
            openLongPressCard(activity, built)
            layoutDecor(activity, 320, 470)
            assertTrue(controller.cyl_isTabCardShowing)
            layoutDecor(activity, 320, 400)
            settle()
            assertFalse(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A tab titled "More" is selected by its slot and opens no card.
     * [CN] 标题为“More”的 Tab 通过其槽位被选中，且不打开卡片。
     */
    @Test
    fun aTabTitledLikeMoreIsSelectedBySlotAndOpensNoCard() = withActivity { activity ->
        val titles = listOf("Tab0", "More", "Tab2", "Tab3", "Tab4")
        val built = open(activity, 5, customAttributes = titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) })
        try {
            built.bar.cyl_selectSlot(1)
            settle()
            assertEquals(1, built.controller.selectedIndex)
            assertFalse(built.controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The card's two closes of the same card (a tap on the veil during the fade) deliver one dismissal, once.
     * [CN] 同一张卡片的两次关闭（淡出期间点击蒙层）只送达一次消失通知。
     */
    @Test
    fun twoClosesOfOneCardDismissItOnce() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            var dismissed = 0
            val shown = controller.cyl_card.show(listOf(CYLTabCardRow(plain())), controller.tabBar.tabBarButtonArray[0], emptyList(), controller.tabBar.cyl_cardColors(), false, {}, { dismissed++ })
            assertTrue(shown)
            settle()
            controller.cyl_dismissTabCard(animated = true)
            controller.cyl_dismissTabCard(animated = true)
            controller.cyl_dismissTabCard(animated = false)
            settle()
            assertEquals(1, dismissed)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] An image that cannot be copied (no constant state) is shown as the caller made it: it is not stopped and not tinted.
     * [CN] 无法复制的图片（没有 constant state）按调用方给出的样子显示：不停止、不着色。
     */
    @Test
    fun anImageWithoutAConstantStateIsLeftAlone() = withActivity { activity ->
        val built = open(activity)
        try {
            val image = object : ColorDrawable(Color.GRAY) {
                override fun getConstantState(): android.graphics.drawable.Drawable.ConstantState? = null
            }
            openLongPressCard(activity, built, listOf(CYLTabCardItem("a", "Plain", image)))
            val shown = (cardRows(built.controller)[0] as CYLTabCardRowView).iconView!!.drawable
            assertSame("the caller's drawable itself", image, shown)
            assertEquals("not recoloured", Color.GRAY, image.color)
        } finally {
            built.close()
        }
    }
}
