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
 * [EN] The second round of the tab card (docs/Tab-Card.md after its revision): the numbers of the revised document (the `card.row` block, the
 *      circular radius, 22 sp, the colours, the pressed row, the check mark and the create icon), how the card opens and closes (the first frame,
 *      Back, the haptic, a change of configuration, a bar that leaves the window), what a tap, a key or a long press does while a card is open or
 *      on the plus button, and the holes the review found in the older tests. Every test names the review finding it closes.
 * [CN] Tab 卡片的第二轮（修订后的 docs/Tab-Card.md）：修订文档中的数值（`card.row` 块、圆弧圆角、22 sp、颜色、按下的行、对勾与 create 图标）、卡片如何打开与关闭
 *      （第一帧、Back、触觉、配置变化、离开窗口的 TabBar）、卡片打开时或在 PlusButton 上，点击、按键与长按会怎样，以及评审在旧测试中发现的漏洞。
 *      每个测试都写明它所关闭的评审条目。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabCardRound2Test {
    private val support = CYLPlusSymmetrySupport

    private fun open(activity: FragmentActivity, n: Int = 5, plusPage: Boolean = false, symmetric: Boolean? = null, customAttributes: List<Map<String, Any?>>? = null) =
        support.build(activity, n, plusPage = plusPage, unlimited = false, symmetric = symmetric, customAttributes = customAttributes)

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

    private fun plain(identifier: String = "a", title: String = "Plain") = CYLTabCardItem(identifier, title)

    private fun items() = listOf(
        CYLTabCardItem("first", "First item", ColorDrawable(Color.GRAY), showsUnreadDot = true),
        CYLTabCardItem("second", "Second item", ColorDrawable(Color.GRAY)),
        CYLTabCardItem("new", "New item", kind = CYLTabCardItemKind.Create),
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
     * [EN] D02, D07, N-row: a rendered row has the `card.row` block of the case file: the icon box at 23, 24 across, the title at 61.5 (= 23 + 24 +
     *      14.5), 23.6 without an icon, ending 24.5 before the end or 58 with a marker, the dot 9.6 across centered 32.3 from the end. 22 sp.
     * [CN] D02、D07、N-row：绘制出的一行符合用例文件的 `card.row` 块：图标框距起点 23、宽 24，标题起点 61.5（= 23 + 24 + 14.5），无图标时 23.6，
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
     * [EN] D01: the card has the circular radius `min(36, height / 2)` (a one-row card of 80.3 dp: 36, not 40).
     * [CN] D01：卡片使用圆弧圆角 `min(36, 高度 / 2)`（单行卡片 80.3 dp：36，而不是 40）。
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
     * [EN] D07, D05, D06 (light and dark): the row icon, the create icon (title colour with the plus punched in the card's fill), and the check
     *      mark (title colour, 17 dp, centered 32.3 from the end) are drawn in the roles of the colour table; the dot is the app's tint.
     * [CN] D07、D05、D06（浅色与深色）：行图标、create 图标（标题颜色，其上以卡片填充色挖出加号）与对勾（标题颜色、17 dp、圆心距终点 32.3）按颜色表的角色绘制；圆点为 App 的着色。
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
     * [EN] D07: the dot is the app's tint: `selectedTintColor` when the app set one; else the theme's primary color; else `#007AFF`. It does
     *      not follow the skin or the style.
     * [CN] D07：圆点是 App 的着色：App 设置过 `selectedTintColor` 时用它；否则用主题的主色；再否则 `#007AFF`。不跟随皮肤或样式。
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
     * [EN] D07: a pressed row is washed with the pressed colour (`rgba(120,120,128,0.20)` light, `0.36` dark), without a ripple.
     * [CN] D07：按下的行以按下颜色洗淡（浅色 `rgba(120,120,128,0.20)`、深色 `0.36`），没有波纹。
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
     * [EN] D10: the current folded row has a check mark and no dot, and no ", New content" is spoken on it, even when its tab has a badge.
     * [CN] D10：当前的折叠行有对勾而没有圆点，即使其 Tab 有角标，也不朗读“, New content”。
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
            assertEquals("the title ends 58 before the end: the check mark's room (S-r08)", 58f, (rows[0].width - rows[0].titleView.right).toFloat(), 1f)
            assertEquals("and nothing about the badge is spoken", "Tab3", rows[0].contentDescription.toString())
            assertEquals("the other row has the dot and says so", "Tab4, " + CYLBadgeAccessibilityDescription(activity, "1"), rows[1].contentDescription.toString())
        } finally {
            built.close()
        }
    }

    /**
     * [EN] D07 (sizes): at a high density (where a rounded pixel is a tenth of a dp) the check mark is 17 dp across and the dot 9.6 dp.
     * [CN] D07（尺寸）：在高密度下（一个取整的像素只有十分之一 dp）对勾宽 17 dp，圆点宽 9.6 dp。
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
     * [EN] D11: a create row has no dot, even with `showsUnreadDot` (S-r11).
     * [CN] D11：create 行没有圆点，即使 `showsUnreadDot` 为 true（S-r11）。
     */
    @Test
    fun aCreateRowHasNoDotEvenWhenItsFlagIsSet() = withActivity { activity ->
        val built = open(activity, 4)
        try {
            openLongPressCard(activity, built, listOf(CYLTabCardItem("c", "New item", kind = CYLTabCardItemKind.Create, showsUnreadDot = true)))
            val row = cardRows(built.controller)[0] as CYLTabCardRowView
            assertNull(row.markerView)
            assertEquals("and no dot is spoken", "New item", row.contentDescription.toString())
        } finally {
            built.close()
        }
    }

    /**
     * [EN] D20: the card and a row carry their test ids as tag and as the resource id of the node; the id is never part of the spoken text.
     * [CN] D20：卡片与行以 tag 和节点的资源 id 带有测试 id；id 绝不是朗读文字的一部分。
     */
    @Test
    fun theCardAndItsRowsHaveTestIdsThatAreNeverSpoken() = withActivity { activity ->
        val built = open(activity)
        try {
            openLongPressCard(activity, built)
            val card = built.controller.cyl_card.cardView!!
            assertEquals("cyl.tabCard", card.tag)
            assertEquals("cyl.tabCard", accessibilityInfo(card).viewIdResourceName)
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
     * [EN] D3, L5, L9: right after the card is added, before the opening step ran, the card and the veil are invisible (no flash of the final
     *      look), the card is scaled to 0.96; the opening step only animates them to 1.
     * [CN] D3、L5、L9：卡片刚加入、打开步骤尚未执行时，卡片与蒙层不可见（不会闪现最终外观），卡片缩放为 0.96；打开步骤只是把它们动画到 1。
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
     * [EN] D10: the close is 150 ms of ease-in-out and only fades: the card does not scale; the layer goes when the animation ends.
     * [CN] D10：关闭是 150 毫秒的 ease-in-out，只有淡出：卡片不缩放；动画结束时覆盖层消失。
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
     * [EN] D9: Back during the fade is caught too: it does not leave the screen.
     * [CN] D9：淡出期间的 Back 同样被接住：不会离开当前界面。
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
     * [EN] D10: the haptic follows the tab taps: the light style is a key tap, the other styles a long press.
     * [CN] D10：触觉与 Tab 点击一致：轻触样式为按键点按，其他样式为长按。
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
     * [EN] L11: a change of the configuration (language, font size, dark mode, orientation) closes the card.
     * [CN] L11：配置变化（语言、字号、深色模式、方向）会关闭卡片。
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
     * [EN] L2: a bar that leaves the window takes its card with it at once.
     * [CN] L2：离开窗口的 TabBar 立即带走其卡片。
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
     * [EN] D16: a reload of the tabs closes the card before it replaces them; D15 (the other way): a programmatic selection does not close it.
     * [CN] D16：重新加载 Tab 时先关闭卡片再替换 Tab；D15（反过来）：程序化的选中不会关闭卡片。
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
     * [EN] L4, D8, S-k14, N-k08, N-k09: a tap on a tab and on the PlusButton closes the card and selects nothing (so does a tap on More).
     * [CN] L4、D8、S-k14、N-k08、N-k09：点击 Tab 与 PlusButton 会关闭卡片且不选中任何东西（点击「更多」同样如此）。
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
            controller.cyl_tabButtonTapped(controller.tabBar.tabBarButtonArray[2])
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

    /**
     * [EN] L4, D08: while a card is open, the page and the bar are out of the screen reader and the keyboard focus (also a view beside the
     *      controller's view); Escape closes the card; everything is given back.
     * [CN] L4、D08：卡片打开期间，页面与 TabBar（以及与控制器视图并列的视图）不在读屏与键盘焦点范围内；Escape 关闭卡片；一切都被归还。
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
     * [EN] D17: a tap on the card's padding does nothing (the card stays); a tap outside the card closes it. Also: when the screen reader asks
     *      the card to dismiss, it closes.
     * [CN] D17：点击卡片的内边距什么都不做（卡片保持打开）；点击卡片之外会关闭它。读屏要求关闭时卡片也会关闭。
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
     * [EN] D1, SYM-2: with symmetry off, or without a plus button, a long press on More is nothing: no callback, and the lift is the tap of the
     *      previous release.
     * [CN] D1、SYM-2：对称关闭或没有 PlusButton 时，长按「更多」什么都不是：没有回调，抬起就是上一个版本的点击。
     */
    @Test
    fun aLongPressOnMoreWithoutTheCardIsAPlainTap() {
        val heard = ArrayList<String>()
        withActivity { activity ->
            val built = open(activity, 7, symmetric = false)
            try {
                val controller = built.controller
                controller.cyl_didLongPressControlBlock = { _, _ -> heard += "false" }
                longPress(built.bar.cyl_moreButton!!)
                assertTrue("symmetry off: the library's page opens, as before", controller.cyl_isMoreSelected)
                assertFalse(controller.cyl_isTabCardShowing)
            } finally {
                built.close()
            }
        }
        withActivity { activity ->
            val controller = CYLTabBarController(activity, (0 until 7).map { CYLPlusSymmetrySupport.Page() }, attributes(*Array(7) { "Tab$it" }), CYLEnums.CYLTabBarStyleType.Default, "no-plus-round2")
            activity.setContentView(controller.view)
            idle()
            try {
                controller.cyl_didLongPressControlBlock = { _, _ -> heard += "no plus" }
                longPress(controller.tabBar.cyl_moreButton!!)
                assertTrue("no plus button: the library's page opens, as before", controller.cyl_isMoreSelected)
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext("no-plus-round2")
            }
        }
        assertTrue("no callback in either case", heard.isEmpty())
    }

    @Test
    fun aLongPressOnMoreIsATapWhenNobodyListens() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            longPress(built.bar.cyl_moreButton!!)
            assertEquals(1, heard)
            assertFalse("a listener: the lift does nothing", controller.cyl_isMoreSelected)
            assertFalse(controller.cyl_isTabCardShowing)
            controller.cyl_didLongPressControlBlock = null
            longPress(built.bar.cyl_moreButton!!)
            assertTrue("nobody listens: it was a tap, the library's page", controller.cyl_isMoreSelected)
            assertFalse("and no card", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] L8: More takes the long press duration of the controller, when it is created and when the duration changes.
     * [CN] L8：「更多」使用控制器的长按时长，创建时与时长变化时都是。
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
     * [EN] L8: a "More" that is created after the duration was set takes that duration at once (not only when the duration changes).
     * [CN] L8：在时长设置之后才创建的「更多」立即使用该时长（而不只是在时长变化时）。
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
     * [EN] D2, L7: the lift after a long press is neither a swipe nor a tap, however far the finger went.
     * [CN] D2、L7：长按之后的抬起既不是滑动也不是点击，无论手指移动多远。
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
     * [EN] D13, Q5: a long press on the plus button fires the four callbacks with the plus button, asks the supplier and opens the card above it;
     *      the lift selects nothing (not the plus page either); the duration is the controller's.
     * [CN] D13、Q5：长按 PlusButton 以 PlusButton 触发四个回调、询问提供者并在其上方打开卡片；抬起不选中任何东西（也不进入 PlusButton 页面）；时长为控制器的时长。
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
     * [EN] D13: with a listener but no rows, a long press on the plus button fires the callbacks and its lift clicks the plus button as before;
     *      with no listener at all nothing is armed.
     * [CN] D13：只有监听者而没有行时，长按 PlusButton 触发回调，其抬起照旧点击 PlusButton；完全没有监听者时不启用长按。
     */
    @Test
    fun withoutRowsTheLiftOfALongPressOnThePlusButtonStillClicksIt() = withActivity { activity ->
        val built = open(activity, plusPage = true)
        try {
            val controller = built.controller
            val plus = built.bar.plusButton!!
            longPress(plus)
            assertTrue("no listener: a long press is a click", built.bar.plusButtonActive)
            controller.selectedIndex = 0
            var heard = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> heard++ }
            longPress(plus)
            assertEquals("a listener hears it", 1, heard)
            assertFalse("no card", controller.cyl_isTabCardShowing)
            assertTrue("and the lift clicks the plus button", built.bar.plusButtonActive)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] D12: a supplier that is set wins over the delegate, even when it returns null.
     * [CN] D12：设置了提供者时，即使它返回 null，也以它为准，不再询问代理。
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
     * [EN] D6: the insets of the window reach the card: a cutout on one side moves it, a status bar takes room from it; no room closes it.
     * [CN] D6：窗口的内边距会到达卡片：一侧的挖孔使其移动，状态栏占用其空间；没有空间时关闭。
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
            fun expected(left: Float, top: Float) = CYLTabCardLayout.frame(320f, 470f, left, 0f, top, there[0].toFloat(), there[1].toFloat(), anchor.width.toFloat(), 5)
            val none = expected(0f, 0f)
            assertEquals("no insets", none.y, card.top.toFloat(), 1f)
            fun dispatch(left: Int, top: Int) {
                val insets = WindowInsetsCompat.Builder()
                    .setInsets(WindowInsetsCompat.Type.statusBars(), Insets.of(0, top, 0, 0))
                    .setInsets(WindowInsetsCompat.Type.displayCutout(), Insets.of(left, 0, 0, 0))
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
            dispatch(left = 0, top = 460)
            settle()
            assertFalse("no room at all: the card closes", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    /**
     * [EN] S-c33: a change of one dimension of the window alone closes the card.
     * [CN] S-c33：窗口仅一个维度变化也会关闭卡片。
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
     * [EN] S-b06 (card side): a tab titled "More" is selected by its slot and opens no card.
     * [CN] S-b06（卡片一侧）：标题为“More”的 Tab 通过其槽位被选中，且不打开卡片。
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
     * [EN] N-h09: the card's two closes of the same card (a tap on the veil during the fade) deliver one dismissal, once.
     * [CN] N-h09：同一张卡片的两次关闭（淡出期间点击蒙层）只送达一次消失通知。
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
     * [EN] L14: an image that cannot be copied (no constant state) is shown as the caller made it: it is not stopped and not tinted.
     * [CN] L14：无法复制的图片（没有 constant state）按调用方给出的样子显示：不停止、不着色。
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
