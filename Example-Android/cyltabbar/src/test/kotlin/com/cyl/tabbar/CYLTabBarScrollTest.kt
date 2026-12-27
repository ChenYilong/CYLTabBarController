package com.cyl.tabbar

import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.accessibility.AccessibilityNodeInfo
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * [EN] The scrollable mode and the stops of a swipe (docs/Tab-Bar-Scroll.md). The rule ids are the document's.
 * [CN] 滚动模式与滑动停靠点（docs/Tab-Bar-Scroll.md）。规则编号即该文档中的编号。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarScrollTest : CYLRobolectricTestCase() {
    // MARK: - The shared case table 共享用例表

    private fun cases(): JSONObject {
        val path = requireNotNull(System.getProperty("cyl.tabBarScrollCases")) { "cyl.tabBarScrollCases is set by cyltabbar/build.gradle.kts" }
        return JSONObject(java.io.File(path).readText())
    }

    private fun JSONArray.objects() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.doubles() = DoubleArray(length()) { getDouble(it) }

    @Test
    fun sharedRowsW2W3W4() {
        for (row in cases().getJSONArray("rows").objects()) {
            val name = row.getString("name")
            val width = row.getDouble("width")
            val space = row.getDouble("space")
            val slots = row.getJSONArray("slots")
            val need = DoubleArray(slots.length()) {
                val slot = slots.get(it)
                if (slot is JSONObject) maxOf(slot.getDouble("plus"), width / slots.length() / 2) else (slot as Number).toDouble() + space
            }
            val expected = row.getJSONObject("expected")
            val widths = CYLTabBarScrollLayout.widths(width, need)
            assertEquals(name, expected.getBoolean("scrolls"), need.sum() > width)
            expected.getJSONArray("widths").doubles().forEachIndexed { index, value -> assertEquals("$name slot $index", value, widths[index], 0.01) }
        }
    }

    @Test
    fun sharedOffsetsS1() {
        val rows = cases().getJSONArray("rows").objects().associateBy { it.getString("name") }
        for (case in cases().getJSONArray("offsets").objects()) {
            val row = rows.getValue(case.getString("row"))
            val widths = row.getJSONObject("expected").getJSONArray("widths").doubles()
            val scrolled = CYLTabBarScrollLayout.offset(widths, row.getDouble("width"), case.getInt("selected"))
            assertEquals(case.toString(), case.getJSONObject("expected").getDouble("scrolled"), scrolled, 0.01)
        }
    }

    @Test
    fun sharedSwipesP1ToP5() {
        val swipes = cases().getJSONArray("swipes").objects()
        assertEquals(25, swipes.size)
        for (case in swipes) sharedSwipe(case)
    }

    // [EN] One shared case on a real controller: the order, the disabled, refused and login tabs are what the app says. [CN] 在真实控制器上运行一个共享用例。
    private fun sharedSwipe(case: JSONObject) = withActivity { activity ->
        fun names(key: String) = case.optJSONArray(key)?.let { array -> (0 until array.length()).map { array.get(it).toString() } }.orEmpty()
        val order = names("order")
        val tabs = order.filter { it != "+" }
        val context = "scroll-shared"
        val hasPlus = "+" in order
        if (hasPlus) CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, order.indexOf("+"), if (case.optBoolean("plusHasPage")) CYLTestPage() else null, false))
        try {
            val titles = tabs.toTypedArray()
            val controller = CYLTabBarController(activity, tabs.map { CYLTestPage() }, attributes(*titles), CYLEnums.CYLTabBarStyleType.Default, if (hasPlus) context else "scroll-shared-none")
            activity.setContentView(controller.view)
            idle()
            fun nameOf(page: Fragment) = tabs[controller.viewControllers.indexOf(page)]
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_shouldSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment) = nameOf(viewController) !in names("refused")
                override fun tabBarController_requiresLoginToSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment) = nameOf(viewController) in names("login")
            }
            for (name in names("disabled")) {
                if (name == "+") controller.tabBar.plusButton!!.isEnabled = false else controller.tabBarItems[tabs.indexOf(name)].isEnabled = false
            }
            val from = case.get("from").toString()
            val stop = if (from == "+") CYLTabBarScrollLayout.PLUS_STOP else tabs.indexOf(from)
            val got = controller.cyl_swipeTarget(if (case.getString("towards") == "next") 1 else -1, from = stop)
            val tab = when (got) {
                is CYLTabBarController.CYLSwipeTarget.Tab -> tabs[got.index]
                CYLTabBarController.CYLSwipeTarget.Plus -> "+"
                else -> null
            }
            assertEquals(case.toString(), if (case.isNull("expected")) null else case.get("expected").toString(), tab)
            val login = (got as? CYLTabBarController.CYLSwipeTarget.Login)?.let { tabs[it.index] }
            assertEquals(case.toString(), if (case.isNull("expectedLogin")) null else case.optString("expectedLogin").takeIf { it.isNotEmpty() }, login)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    // MARK: - V1, V2: the keys 配置键

    @Test
    fun valuesOfTheKeysV1() {
        val scrollable = CYLTabBarScrollMode.Scrollable
        for (value in listOf<Any>(scrollable, "scrollable", "SCROLLABLE", "CYLTabBarScrollModeScrollable", 1, 1.0, "1")) {
            assertEquals("$value", scrollable, CYLTabBarScrollLayout.scrollModeValue(value))
        }
        assertEquals(CYLTabBarScrollMode.Fixed, CYLTabBarScrollLayout.scrollModeValue("CYLTabBarScrollModeFixed"))
        for (value in listOf<Any?>(null, "scroll", 2, -1, 0.5, true)) assertNull("$value", CYLTabBarScrollLayout.scrollModeValue(value))
        assertEquals(0f, CYLTabBarScrollLayout.itemSpaceValue(0))
        assertEquals(12.5f, CYLTabBarScrollLayout.itemSpaceValue(" 12.5 "))
        for (value in listOf<Any?>(null, -1, "wide", Float.NaN, "Infinity")) assertNull("$value", CYLTabBarScrollLayout.itemSpaceValue(value))
    }

    private fun configured(activity: FragmentActivity, extra: Map<String, Any?>): CYLTabBarController {
        val titles = arrayOf("A", "B", "C")
        val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, extra + mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to titles.map { CYLTestPage() },
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes(*titles),
        ))
        activity.setContentView(controller.view)
        idle()
        return controller
    }

    @Test
    fun theKeysSetTheModeAndCodeWinsV1V2() = withActivity { activity ->
        val tabBar = configured(activity, mapOf("CYLTabBarControllerScrollMode" to "scrollable", "CYLTabBarControllerItemSpaceInScrollMode" to "200")).tabBar
        assertEquals(CYLTabBarScrollMode.Scrollable, tabBar.cyl_scrollMode)
        assertEquals(200f, tabBar.cyl_itemSpaceInScrollMode)
        assertTrue(tabBar.cyl_rowScrolls)
        tabBar.cyl_scrollMode = CYLTabBarScrollMode.Fixed
        idle()
        assertFalse(tabBar.cyl_rowScrolls)

        val wrong = configured(activity, mapOf("CYLTabBarControllerScrollMode" to "sideways", "CYLTabBarControllerItemSpaceInScrollMode" to -3)).tabBar
        assertEquals(CYLTabBarScrollMode.Fixed, wrong.cyl_scrollMode)
        assertEquals(24f, wrong.cyl_itemSpaceInScrollMode)
    }

    @Test
    fun theManifestAndProtocolBuffersCarryTheKeysV1() = withActivity { activity ->
        val manifest = CYLTabBarManifest.manifestWithDictionary(activity, mapOf(
            "schemaVersion" to 1, "id" to "scroll", "version" to "1",
            "tabBar" to mapOf("list" to emptyList<Any?>(), "scrollMode" to "scrollable", "itemSpaceInScrollMode" to 8)), null)
        assertEquals("scrollable", manifest.configuration()["CYLTabBarControllerScrollMode"])
        assertEquals(8, (manifest.configuration()["CYLTabBarControllerItemSpaceInScrollMode"] as Number).toInt())

        fun field(number: Int, text: String) = byteArrayOf(((number shl 3 or 2) and 0x7F or 0x80).toByte(), ((number shl 3) shr 7).toByte(), text.length.toByte()) + text.toByteArray()
        val parsed = CYLTabBarConfigurationParser.dictionaryWithData(field(17, "scrollable") + field(18, "8"), CYLTabBarConfigurationFormat.Protobuf)
        assertEquals("scrollable", parsed["CYLTabBarControllerScrollMode"])
        assertEquals("8", parsed["CYLTabBarControllerItemSpaceInScrollMode"])
    }

    // [EN] Without supportsRtl no view resolves to right to left. [CN] 未声明 supportsRtl 时没有视图解析为从右到左。
    private fun rightToLeft(activity: FragmentActivity, controller: CYLTabBarController) {
        activity.applicationInfo.flags = activity.applicationInfo.flags or android.content.pm.ApplicationInfo.FLAG_SUPPORTS_RTL
        controller.tabBar.layoutDirection = View.LAYOUT_DIRECTION_RTL
        idle()
    }

    // MARK: - The bar TabBar

    // [EN] Eight tabs that surely do not fit: each gets 100 dp of space. [CN] 一定放不下的 8 个 Tab：每个间距 100 dp。
    private fun scrolling(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType? = null, rightToLeft: Boolean = false): CYLTabBarController {
        val controller = controllerWith(activity, "A", "B", "C", "D", "E", "F", "G", "H")
        if (style != null) controller.tabBarStyleType = style
        if (rightToLeft) rightToLeft(activity, controller)
        controller.tabBar.cyl_itemSpaceInScrollMode = 100f
        controller.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
        idle()
        assertTrue(controller.tabBar.cyl_rowScrolls)
        return controller
    }

    private fun CYLTabBar.centerOfTab(index: Int) = tabBarButtonArray[index].let { it.left + it.width / 2 - scrollX }

    @Test
    fun theSelectedTabMovesToTheMiddleS1() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        assertEquals(0, tabBar.scrollX)
        controller.selectedIndex = 4
        idle(2)
        assertTrue("centred", abs(tabBar.centerOfTab(4) - tabBar.width / 2) <= 1)
        controller.selectedIndex = 7
        idle(2)
        assertEquals("the end of the row", tabBar.width, tabBar.tabBarButtonArray[7].right - tabBar.scrollX)
        assertEquals("tabBarItemWidth is the mean slot", tabBar.tabBarButtonArray.map { it.width }.average().toFloat(), tabBar.tabBarItemWidth, 1f)
    }

    @Test
    fun rightToLeftTheRowStartsOnTheRightS1() = withActivity { activity ->
        val controller = scrolling(activity, rightToLeft = true)
        val tabBar = controller.tabBar
        assertEquals(0, tabBar.scrollX)
        assertEquals("first tab at the right edge", tabBar.width, tabBar.tabBarButtonArray[0].right)
        controller.selectedIndex = 7
        idle(2)
        assertTrue(tabBar.scrollX < 0)
        assertEquals("last tab at the left edge", 0, tabBar.tabBarButtonArray[7].left - tabBar.scrollX)
    }

    @Test
    fun onlyASelectionMovesTheRowS2() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        tabBar.scrollTo(150, 0)
        tabBar.tabBarButtonArray[7].cylShowBadgeValue("9")
        tabBar.refreshSelection()
        idle(2)
        assertEquals(150, tabBar.scrollX)
    }

    private fun drag(view: View, fromX: Float, toX: Float, y: Float, duration: Long = 600) {
        val start = SystemClock.uptimeMillis()
        view.dispatchTouchEvent(MotionEvent.obtain(start, start, MotionEvent.ACTION_DOWN, fromX, y, 0))
        for (step in 1..6) {
            view.dispatchTouchEvent(MotionEvent.obtain(start, start + step * duration / 6, MotionEvent.ACTION_MOVE, fromX + (toX - fromX) * step / 6, y, 0))
        }
        view.dispatchTouchEvent(MotionEvent.obtain(start, start + duration, MotionEvent.ACTION_UP, toX, y, 0))
    }

    @Test
    fun aDragScrollsAndSelectsNothingS3() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val controller = scrolling(activity, style)
            val tabBar = controller.tabBar
            // [EN] From the selected tab, where the glass lens is: drawn once, then on the tabs' own height. [CN] 从选中 Tab（玻璃透镜所在处）开始：先绘制一次，再取 Tab 自身的高度。
            drawn(tabBar)
            val y = tabBar.cyl_itemsFrame.centerY().toFloat()
            drag(tabBar, tabBar.centerOfTab(0).toFloat(), tabBar.centerOfTab(0) - 100f, y)
            idle(3)
            assertTrue("$style scrolled", tabBar.scrollX > 0)
            assertEquals("$style selected nothing", 0, controller.selectedIndex)
            drag(tabBar, 30f, tabBar.width - 30f, y, duration = 60)
            idle(3)
            assertEquals("$style stops at the start", 0, tabBar.scrollX)
        }
    }

    @Test
    fun whatTheRowCutsOffTakesNoTouchM3() = withActivity { activity ->
        val controller = scrolling(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        val tabBar = controller.tabBar
        assertTrue(tabBar.cyl_inVisibleRow(tabBar.width / 2f))
        assertFalse("outside the capsule", tabBar.cyl_inVisibleRow(2f))
        tabBar.scrollTo(100, 0)
        assertFalse(tabBar.cyl_inVisibleRow(tabBar.width - 2f))
    }

    @Test
    fun theLensHasThePlaceAndWidthOfItsSlotM4() = withActivity { activity ->
        val controller = scrolling(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        val tabBar = controller.tabBar
        controller.selectedIndex = 3
        idle(2)
        val slot = FloatArray(2)
        assertTrue(tabBar.cyl_slotFrame(3f, slot))
        val button = tabBar.tabBarButtonArray[3]
        assertEquals(button.left + button.width / 2f - tabBar.scrollX, slot[0], 2f)
        assertEquals(button.width.toFloat(), slot[1], 40f)
        assertEquals(3f, tabBar.cyl_slotPositionAt(slot[0]), 0.01f)
        tabBar.cyl_scrollMode = CYLTabBarScrollMode.Fixed
        idle()
        assertFalse("the plain fixed mode computes it in the style", tabBar.cyl_slotFrame(0f, slot))
    }

    @Test
    fun aHiddenBarDoesNotMoveS5() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        controller.setTabBarHidden(true, false)
        controller.selectedIndex = 7
        idle(2)
        assertEquals(0, tabBar.scrollX)
        controller.setTabBarHidden(false, false)
        idle(2)
        assertTrue("moves once it shows", tabBar.scrollX > 0)
    }

    @Test
    fun hiddenTabsAreReachableS7() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        assertTrue(tabBar.canScrollHorizontally(1))
        assertFalse(tabBar.canScrollHorizontally(-1))
        assertTrue(tabBar.createAccessibilityNodeInfo().isScrollable)
        assertTrue(tabBar.performAccessibilityAction(AccessibilityNodeInfo.ACTION_SCROLL_FORWARD, null))
        idle(2)
        assertTrue(tabBar.scrollX > 0)
        val last = tabBar.tabBarButtonArray[7]
        tabBar.requestChildRectangleOnScreen(last, android.graphics.Rect(0, 0, last.width, last.height), true)
        assertEquals(tabBar.width, last.right - tabBar.scrollX)
    }

    @Test
    fun widthsFollowTheContentW1W3W5() = withActivity { activity ->
        val titles = arrayOf("A", "B", "C")
        val pictured = attributes(*titles).map { it + (CYLConstants.CYLTabBarItemImage to android.graphics.drawable.ColorDrawable(-1)) }
        val controller = CYLTabBarController(activity, titles.map { CYLTestPage() }, pictured)
        activity.setContentView(controller.view)
        idle()
        val tabBar = controller.tabBar
        tabBar.cyl_itemSpaceInScrollMode = 0f
        tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
        idle()
        controller.tabBarItems[1].cyl_iconSize = CYLSize(tabBar.width / 2f, tabBar.width / 2f)
        tabBar.requestLayout()
        idle()
        // [EN] The icon is drawn within the bar's height: it asks for no more than that. [CN] 图标绘制在 TabBar 高度内：所需宽度不超过它。
        val limited = tabBar.tabBarButtonArray.map { it.width }
        assertTrue("equal shares: $limited", limited.max() - limited.min() <= 1)
        controller.adjustTabBarItemImageViewSizeDependOnSuperView = false
        tabBar.requestLayout()
        idle()
        val widths = tabBar.tabBarButtonArray.map { it.width }
        assertTrue("the wide icon keeps its need: $widths", widths[1] >= tabBar.width / 2)
        assertEquals("the others share the rest", widths[0], widths[2])
        assertFalse(tabBar.cyl_rowScrolls)
        controller.selectedIndex = 1
        idle()
        assertEquals("W5", widths, tabBar.tabBarButtonArray.map { it.width })
    }

    private fun slotWidths(tabBar: CYLTabBar) = tabBar.tabBarButtonArray.map { it.width }

    // [EN] Three short tabs, then the given change. [CN] 三个短标题 Tab，然后做指定的改动。
    private fun scrollableThree(activity: FragmentActivity, block: (CYLTabBarController) -> Unit) {
        val controller = controllerWith(activity, "A", "B", "C")
        controller.tabBar.cyl_itemSpaceInScrollMode = 0f
        controller.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
        idle()
        block(controller)
    }

    @Test
    fun aViewOfTheAppIsPartOfTheContentW1() = withActivity { activity ->
        scrollableThree(activity) { controller ->
            val tabBar = controller.tabBar
            tabBar.tabBarButtonArray[1].cyl_coverView = View(activity).apply { minimumWidth = 200; minimumHeight = 20 }
            tabBar.requestLayout()
            idle()
            assertTrue("${slotWidths(tabBar)}", tabBar.tabBarButtonArray[1].width >= 200)
        }
    }

    @Test
    fun aSmallSelectedFontDoesNotNarrowATabW5() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        controller.tabBarItems[1].title = "A rather long title"
        controller.tabBarItems[1].cyl_selectedTitleFont = CYLFont(4f)
        tabBar.cyl_itemSpaceInScrollMode = 101f
        idle()
        val before = slotWidths(tabBar)
        controller.selectedIndex = 1
        idle(2)
        assertEquals(before, slotWidths(tabBar))
    }

    @Test
    fun theSelectedTitleIsPartOfTheContentW5() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        val short = tabBar.tabBarButtonArray[1].width
        controller.tabBarItems[1].cyl_selectedTitle = "A much longer title while selected"
        tabBar.requestLayout()
        idle()
        val widths = slotWidths(tabBar)
        assertTrue(widths[1] > short)
        controller.selectedIndex = 1
        idle(2)
        assertEquals(widths, slotWidths(tabBar))
    }

    @Test
    fun aSlotIsContentInsetsAndSpaceW1() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        val plain = slotWidths(tabBar)
        // [EN] A button is its slot less the insets: the slot is the step to the next button. [CN] 按钮宽度为 slot 减去边距：slot 即到下一个按钮的距离。
        fun slot() = tabBar.tabBarButtonArray[1].left - tabBar.tabBarButtonArray[0].left
        val step = slot()
        tabBar.cyl_itemEdgeInsets = CYLEdgeInsets(0f, 30f, 0f, 0f)
        tabBar.requestLayout()
        idle()
        slotWidths(tabBar).forEachIndexed { index, width -> assertEquals("content $index", plain[index].toFloat(), width.toFloat(), 1f) }
        assertEquals("the slot grows by the insets", step + 30f, slot().toFloat(), 1f)
    }

    @Test
    fun centredItemPositioningIsNotUsedWhileScrollingW3() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        tabBar.standardAppearance = CYLTabBarAppearance(stackedItemPositioningCentered = true, stackedItemSpacing = 10f)
        tabBar.requestLayout()
        idle()
        assertEquals(0, tabBar.tabBarButtonArray[0].left)
        assertEquals(tabBar.tabBarButtonArray[0].right, tabBar.tabBarButtonArray[1].left)
    }

    @Test
    fun theSpacingOfAnotherStyleIsNotCountedW3() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B", "C")
        val tabBar = controller.tabBar
        tabBar.standardAppearance = CYLTabBarAppearance(stackedItemPositioningCentered = true, stackedItemSpacing = 100f)
        tabBar.requestLayout()
        idle()
        tabBar.cyl_itemSpaceInScrollMode = 0f
        tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        idle(2)
        assertFalse(tabBar.cyl_rowScrolls)
        val filled = slotWidths(tabBar).sum()
        assertTrue("the slots fill the row: $filled of ${tabBar.cyl_itemsFrame.width()}", tabBar.cyl_itemsFrame.width() - filled <= 3)
    }

    private fun advance(millis: Long) = shadowOf(android.os.Looper.getMainLooper()).idleFor(java.time.Duration.ofMillis(millis))

    private fun touch(view: View, action: Int, x: Float, y: Float, down: Long) {
        view.dispatchTouchEvent(MotionEvent.obtain(down, SystemClock.uptimeMillis(), action, x, y, 0))
    }

    private fun CYLTabBar.isCentred(index: Int) = abs(centerOfTab(index) - width / 2) <= 1
    private fun CYLTabBar.atTheEnd() = tabBarButtonArray.last().right - scrollX == width

    @Test
    fun aTapDuringTheMoveIsStillThatTabS4() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        slowFrames()
        controller.selectedIndex = 7
        advance(48)
        val x = tabBar.width / 2f
        val index = tabBar.tabBarButtonArray.indexOfFirst { x + tabBar.scrollX >= it.left && x + tabBar.scrollX < it.right }
        val at = tabBar.scrollX
        val y = tabBar.cyl_itemsFrame.centerY().toFloat()
        val down = SystemClock.uptimeMillis()
        touch(tabBar, MotionEvent.ACTION_DOWN, x, y, down)
        advance(90)
        assertTrue("the row moved under the finger: ${tabBar.scrollX - at}", tabBar.scrollX - at > 48)
        touch(tabBar, MotionEvent.ACTION_UP, x, y, down)
        settle()
        assertEquals(index, controller.selectedIndex)
    }

    // [EN] Eight tabs and a raised plus button in the middle, scrolling. [CN] 8 个 Tab 与居中的凸起 PlusButton，可滚动。
    private fun scrollingPlus(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default, block: (CYLTabBarController) -> Unit) {
        val built = CYLPlusSymmetrySupport.build(activity, 8, plusPage = false, unlimited = true, symmetric = false, options = CYLPlusSymmetrySupport.Options(style = style, scroll = true))
        try {
            built.controller.tabBar.cyl_itemSpaceInScrollMode = 100f
            settle()
            assertTrue(built.controller.tabBar.cyl_rowScrolls)
            block(built.controller)
        } finally {
            built.close()
        }
    }

    private fun CYLTabBar.centerOfPlus() = plusButton!!.let { it.x + it.width / 2f - scrollX }

    @Test
    fun thePlusButtonStaysUnderAFingerThatCameDownDuringTheMoveS4() = withActivity { activity ->
        scrollingPlus(activity) { controller ->
            val tabBar = controller.tabBar
            var taps = 0
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { if (control === tabBar.plusButton) taps++ }
            }
            slowFrames()
            controller.selectedIndex = 7
            for (frame in 0 until 15) {
                if (tabBar.centerOfPlus() < tabBar.width - 45f) break
                advance(8)
            }
            val x = tabBar.centerOfPlus()
            val y = tabBar.plusButton!!.y + tabBar.plusButton!!.height / 2f
            val at = tabBar.scrollX
            val down = SystemClock.uptimeMillis()
            touch(tabBar, MotionEvent.ACTION_DOWN, x, y, down)
            advance(90)
            assertEquals("held", at, tabBar.scrollX)
            touch(tabBar, MotionEvent.ACTION_UP, x, y, down)
            settle()
            assertEquals(1, taps)
            assertTrue("the move goes on", tabBar.atTheEnd())
        }
    }

    @Test
    fun aDragOnTheRaisedPartOfThePlusButtonScrollsS3() = withActivity { activity ->
        scrollingPlus(activity) { controller ->
            val tabBar = controller.tabBar
            var taps = 0
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { taps++ }
            }
            val plus = tabBar.plusButton!!
            tabBar.scrollTo((plus.x + plus.width / 2f).toInt() - tabBar.width / 2, 0)
            val at = tabBar.scrollX
            assertTrue("part of it is above the bar: ${plus.y}", plus.y < -5f)
            drag(tabBar, tabBar.centerOfPlus(), tabBar.centerOfPlus() - 100f, -4f)
            idle(2)
            assertTrue(tabBar.scrollX > at)
            assertEquals(0, taps)
        }
    }

    @Test
    fun anInterruptedMoveIsMadeAgainS1S5() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        slowFrames()
        controller.selectedIndex = 7
        advance(60)
        controller.setTabBarHidden(true, false)
        advance(400)
        assertFalse("stopped part way", tabBar.atTheEnd())
        controller.setTabBarHidden(false, false)
        settle()
        assertTrue(tabBar.atTheEnd())
    }

    @Test
    fun aBarThatAnimatesAwayDoesNotMoveS5() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        slowFrames()
        controller.setTabBarHidden(true, true)
        controller.selectedIndex = 7
        // [EN] A layout during the animation, when the bar is still VISIBLE. [CN] 动画期间（TabBar 仍为 VISIBLE）进行一次布局。
        tabBar.forceLayout()
        tabBar.measure(View.MeasureSpec.makeMeasureSpec(tabBar.width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(tabBar.height, View.MeasureSpec.EXACTLY))
        tabBar.layout(tabBar.left, tabBar.top, tabBar.right, tabBar.bottom)
        advance(200)
        assertEquals(0, tabBar.scrollX)
        controller.setTabBarHidden(false, false)
        settle()
        assertTrue("moves once it shows", tabBar.scrollX > 0)
    }

    @Test
    fun aRowThatComesToFitStopsMovingS2() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        slowFrames()
        controller.selectedIndex = 7
        advance(60)
        assertTrue(tabBar.cyl_isScrolling)
        CYLPlusSymmetrySupport.layout(controller, width = 6000)
        assertFalse(tabBar.cyl_rowScrolls)
        assertFalse(tabBar.cyl_isScrolling)
        settle()
        assertEquals(0, tabBar.scrollX)
    }

    @Test
    fun aSelectionMadeDuringADragIsShownAfterItS1() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        val y = tabBar.cyl_itemsFrame.centerY().toFloat()
        val down = SystemClock.uptimeMillis()
        touch(tabBar, MotionEvent.ACTION_DOWN, 200f, y, down)
        advance(300)
        touch(tabBar, MotionEvent.ACTION_MOVE, 150f, y, down)
        controller.selectedIndex = 7
        idle(2)
        touch(tabBar, MotionEvent.ACTION_UP, 150f, y, down)
        idle(2)
        assertTrue(tabBar.atTheEnd())
    }

    @Test
    fun aFingerAlreadyDownDoesNotDragACoveredRowS5() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        val y = tabBar.cyl_itemsFrame.centerY().toFloat()
        val down = SystemClock.uptimeMillis()
        touch(tabBar, MotionEvent.ACTION_DOWN, 250f, y, down)
        controller.setTabBarHidden(true, false)
        idle()
        touch(tabBar, MotionEvent.ACTION_MOVE, 150f, y, down)
        touch(tabBar, MotionEvent.ACTION_MOVE, 50f, y, down)
        touch(tabBar, MotionEvent.ACTION_UP, 50f, y, down)
        assertEquals(0, tabBar.scrollX)
    }

    @Test
    fun aCardStopsAMovingRowAndItGoesOnAfterwardsS5() = withActivity { activity ->
        val titles = arrayOf("A", "B", "C", "D", "E", "F", "G", "H")
        val controller = CYLTabBarController(activity, titles.map { CYLTestPage() }, attributes(*titles))
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("row", "Row")) }
        activity.setContentView(controller.view)
        idle()
        val tabBar = controller.tabBar
        tabBar.cyl_itemSpaceInScrollMode = 100f
        tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
        idle()
        slowFrames()
        controller.selectedIndex = 7
        advance(60)
        controller.cyl_tabButtonLongPressed(tabBar.tabBarButtonArray[1])
        advance(600)
        assertTrue(controller.cyl_isTabCardShowing)
        assertFalse("stopped under the card", tabBar.atTheEnd())
        controller.cyl_dismissTabCard(false)
        settle()
        assertTrue(tabBar.atTheEnd())
    }

    @Test
    fun aRowThatDoesNotScrollIsNotLaidOutAfterACardS5() = withActivity { activity ->
        val controller = CYLTabBarController(activity, List(3) { CYLTestPage() }, attributes("A", "B", "C"))
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("row", "Row")) }
        activity.setContentView(controller.view)
        idle()
        val tabBar = controller.tabBar
        var layouts = 0
        tabBar.didLayoutSubViewsBlock = { layouts++ }
        fun cardWith(selection: Int): Int {
            layouts = 0
            controller.cyl_tabButtonLongPressed(tabBar.tabBarButtonArray[0])
            idle()
            assertTrue(controller.cyl_isTabCardShowing)
            controller.selectedIndex = selection
            idle()
            controller.cyl_dismissTabCard(false)
            idle(2)
            return layouts
        }
        // [EN] A selection from code under the card costs no layout of its own. [CN] 卡片下由代码做出的选中不额外引起布局。
        val without = cardWith(0)
        val plain = controller.run { layouts = 0; selectedIndex = 1; idle(); layouts.also { selectedIndex = 0; idle() } }
        val with = cardWith(1)
        assertTrue("$with layouts with a selection, $without without, $plain for a selection alone", with <= maxOf(without, plain))
    }

    @Test
    fun aRowThatStopsOverflowingEndsTheDragM2() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        val y = tabBar.cyl_itemsFrame.centerY().toFloat()
        val down = SystemClock.uptimeMillis()
        touch(tabBar, MotionEvent.ACTION_DOWN, 200f, y, down)
        touch(tabBar, MotionEvent.ACTION_MOVE, 100f, y, down)
        assertTrue(tabBar.cyl_isScrolling)
        tabBar.cyl_scrollMode = CYLTabBarScrollMode.Fixed
        idle()
        assertFalse(tabBar.cyl_isScrolling)
    }

    private fun twoFingers(view: View, action: Int, down: Long, vararg xs: Pair<Int, Float>) {
        val y = (view as CYLTabBar).cyl_itemsFrame.centerY().toFloat()
        val properties = Array(xs.size) { index -> MotionEvent.PointerProperties().also { it.id = xs[index].first; it.toolType = MotionEvent.TOOL_TYPE_FINGER } }
        val coords = Array(xs.size) { index -> MotionEvent.PointerCoords().also { it.x = xs[index].second; it.y = y; it.pressure = 1f; it.size = 1f } }
        view.dispatchTouchEvent(MotionEvent.obtain(down, SystemClock.uptimeMillis(), action, xs.size, properties, coords, 0, 0, 1f, 1f, 0, 0,
            android.view.InputDevice.SOURCE_TOUCHSCREEN, 0))
    }

    @Test
    fun theRowGoesOnFromTheRemainingFingerS3() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        val down = SystemClock.uptimeMillis()
        twoFingers(tabBar, MotionEvent.ACTION_DOWN, down, 0 to 250f)
        twoFingers(tabBar, MotionEvent.ACTION_MOVE, down, 0 to 200f)
        twoFingers(tabBar, MotionEvent.ACTION_MOVE, down, 0 to 190f)
        twoFingers(tabBar, MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, 0 to 190f, 1 to 40f)
        val at = tabBar.scrollX
        assertTrue(at > 0)
        twoFingers(tabBar, MotionEvent.ACTION_POINTER_UP, down, 0 to 190f, 1 to 40f)
        twoFingers(tabBar, MotionEvent.ACTION_MOVE, down, 1 to 40f)
        assertEquals("no jump", at, tabBar.scrollX)
    }

    // [EN] The bar as its parent draws it, with `above` pixels over its top. [CN] 按父视图的方式绘制 TabBar，其上方留 `above` 像素。
    private fun drawn(tabBar: CYLTabBar, above: Int = 0): android.graphics.Bitmap {
        val bitmap = android.graphics.Bitmap.createBitmap(tabBar.width, tabBar.height + above, android.graphics.Bitmap.Config.ARGB_8888)
        val canvas = android.graphics.Canvas(bitmap)
        canvas.translate(-tabBar.scrollX.toFloat(), above.toFloat())
        tabBar.draw(canvas)
        return bitmap
    }

    private fun CYLTabBar.rowEnds(): Pair<Int, Int> = (0 until width).first { cyl_inVisibleRow(it + 0.5f) } to (0 until width).last { cyl_inVisibleRow(it + 0.5f) } + 1

    @Test
    fun nothingOfTheRowIsDrawnBesideTheCapsuleM1() = withActivity { activity ->
        val controller = scrolling(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        val tabBar = controller.tabBar
        controller.tabBarItems.forEach { it.title = "WWWWWWWW" }
        idle(2)
        val (left, right) = tabBar.rowEnds()
        assertTrue(left > 2 && right < tabBar.width - 2)
        fun margins(): List<Int> {
            val bitmap = drawn(tabBar)
            return ((0 until left - 1) + (right + 1 until tabBar.width)).flatMap { x -> (0 until bitmap.height).map { bitmap.getPixel(x, it) } }
        }
        val first = margins()
        for (x in 20..200 step 20) {
            tabBar.scrollTo(x, 0)
            assertEquals("scrolled $x", first, margins())
        }
    }

    @Test
    fun aTapBesideTheCapsuleSelectsNothingM3() = withActivity { activity ->
        val controller = scrolling(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        val tabBar = controller.tabBar
        val (left, _) = tabBar.rowEnds()
        tabBar.scrollTo(tabBar.tabBarButtonArray[1].left + 20, 0)
        drag(tabBar, left / 2f, left / 2f, tabBar.cyl_itemsFrame.centerY().toFloat(), duration = 30)
        idle(2)
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun theCapsuleCutsOnlyItsLowerCornersOffThePlusButtonM1() = withActivity { activity ->
        scrollingPlus(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass) { controller ->
            val tabBar = controller.tabBar
            val plus = tabBar.plusButton!!
            plus.minimumHeight = 200
            plus.setBackgroundColor(android.graphics.Color.RED)
            tabBar.requestLayout()
            idle(2)
            val (left, _) = tabBar.rowEnds()
            tabBar.scrollTo((plus.x - left + 10).toInt(), 0)
            val row = tabBar.cyl_itemsFrame
            val corner = row.bottom - 2
            assertTrue("the button covers the corner and the top: ${plus.y} ${plus.height}", plus.y < -4f && plus.y + plus.height >= corner)
            val above = 200
            val bitmap = drawn(tabBar, above)
            assertFalse("cut at the lower corner", bitmap.getPixel(left + 1, corner + above) == android.graphics.Color.RED)
            assertEquals("whole above the bar", android.graphics.Color.RED, bitmap.getPixel(left + 1, above - 3))
        }
    }

    @Test
    fun theLensGoesToThePlusButtonOnlyWhenASwipeWouldP4() = withActivity { activity ->
        plusBar(activity, page = true) { controller, _ ->
            val tabBar = controller.tabBar
            val plus = tabBar.plusButtonIndex()
            assertEquals(plus, tabBar.cyl_nearestTabSlot(plus.toFloat()))
            tabBar.plusButton!!.isEnabled = false
            assertTrue(tabBar.cyl_nearestTabSlot(plus.toFloat()) != plus)
        }
    }

    // MARK: - Part 2: swiping 滑动

    private fun swipePages(controller: CYLTabBarController, toLeft: Boolean) {
        val width = controller.pagesContainer.width.toFloat()
        drag(controller.pagesContainer, width * if (toLeft) 0.9f else 0.1f, width * if (toLeft) 0.1f else 0.9f, 100f, duration = 300)
        idle(2)
    }

    // [EN] Two tabs and a plus button; the pages have views, so a swipe can move them. [CN] 两个 Tab 与一个 PlusButton；页面有视图，滑动可以移动它们。
    private fun plusBar(activity: FragmentActivity, page: Boolean, block: (CYLTabBarController, MutableList<Any>) -> Unit) {
        val context = "scroll-test-$page"
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, if (page) CYLTestPage() else null, true))
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("A", "B"), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        val told = mutableListOf<Any>()
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment) { told += viewController }
            override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { told += control }
        }
        controller.cyl_swipesBetweenPages = true
        try {
            block(controller, told)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    @Test
    fun aPageSwipeGoesOntoAndOffThePlusPageP1P6() = withActivity { activity ->
        plusBar(activity, page = true) { controller, told ->
            swipePages(controller, toLeft = true)
            val tabBar = controller.tabBar
            assertTrue("onto the plus page", tabBar.plusButtonActive)
            assertEquals(0, controller.selectedIndex)
            assertEquals(2, told.size)
            assertNotNull(told.firstOrNull { it === tabBar.plusButton })
            swipePages(controller, toLeft = true)
            assertFalse(tabBar.plusButtonActive)
            assertEquals("off it to the tab after it", 1, controller.selectedIndex)
            swipePages(controller, toLeft = false)
            assertTrue(tabBar.plusButtonActive)
            swipePages(controller, toLeft = false)
            assertFalse(tabBar.plusButtonActive)
            assertEquals(0, controller.selectedIndex)
        }
    }

    @Test
    fun stepsStopAtThePlusPageP1() = withActivity { activity ->
        plusBar(activity, page = true) { controller, _ ->
            assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
            assertTrue(controller.tabBar.plusButtonActive)
            assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
            assertEquals(1, controller.selectedIndex)
            assertFalse(controller.cyl_switchToAdjacentTabWithStep(1, false))
            controller.tabBar.plusButton!!.isEnabled = false
            controller.selectedIndex = 0
            assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
            assertEquals("P4: a disabled plus button is passed over", 1, controller.selectedIndex)
        }
    }

    @Test
    fun aPlusButtonWithoutAPageIsPassedOverP2() = withActivity { activity ->
        plusBar(activity, page = false) { controller, told ->
            swipePages(controller, toLeft = true)
            assertEquals(1, controller.selectedIndex)
            assertFalse(told.any { it === controller.tabBar.plusButton })
        }
    }

    @Test
    fun aStepOfTwoCountsPlacesInTheOrderP3() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B", "C", "D")
        controller.tabBarItems[1].isEnabled = false
        assertTrue(controller.cyl_switchToAdjacentTabWithStep(2, false))
        assertEquals(2, controller.selectedIndex)
        controller.selectedIndex = 0
        controller.tabBarItems[2].isEnabled = false
        controller.tabBarItems[1].isEnabled = true
        assertFalse(controller.cyl_switchToAdjacentTabWithStep(2, false))
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun noIndexIsThePlusStop() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B", "C")
        val tabBar = controller.tabBar
        fun colour() = tabBar.tabBarButtonArray[0].titleLabel.currentTextColor
        val selected = colour()
        tabBar.cyl_updateIndicatorPosition(0, -0.5f)
        assertEquals(selected, colour())
        tabBar.cyl_updateIndicatorPosition(-1, 0.5f)
        assertEquals(selected, colour())
    }

    @Test
    fun aBarHiddenByScrollingShowsForThePlusPage() = withActivity { activity ->
        plusBar(activity, page = true) { controller, _ ->
            controller.cyl_hidesTabBarOnScroll = true
            controller.cyl_simulateHideOnScrollForTesting()
            idle()
            assertTrue(controller.cyl_isTabBarHiddenByScroll)
            swipePages(controller, toLeft = true)
            assertTrue(controller.tabBar.plusButtonActive)
            assertFalse(controller.cyl_isTabBarHiddenByScroll)
        }
    }

    // [EN] A provider that gives a new page on every call. [CN] 每次调用给出新页面的提供者。
    private class FreshPages(context: String, val pages: MutableList<Fragment> = mutableListOf()) :
        CYLPlusButtonSubclassing by CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true) {
        override fun plusChildViewController(): Fragment = CYLTestPage().also { pages += it }
        override fun shouldSelectPlusChildViewController() = true
    }

    private fun freshPlusBar(activity: FragmentActivity, block: (CYLTabBarController, FreshPages) -> Unit) {
        val context = "scroll-fresh"
        val provider = FreshPages(context)
        CYLPlusButton.registerPlusButton(provider)
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("A", "B"), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        controller.cyl_swipesBetweenPages = true
        try {
            block(controller, provider)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    private fun plusPagesOf(activity: FragmentActivity) = activity.supportFragmentManager.fragments.filter { it.tag?.endsWith("-plus") == true }

    @Test
    fun aSwipeShowsThePageTheProviderGivesNow() = withActivity { activity ->
        freshPlusBar(activity) { controller, _ ->
            swipePages(controller, toLeft = true)
            val first = plusPagesOf(activity).single()
            swipePages(controller, toLeft = true)
            swipePages(controller, toLeft = false)
            assertTrue(controller.tabBar.plusButtonActive)
            val shown = plusPagesOf(activity).filter { !it.isHidden }
            assertEquals(1, shown.size)
            assertTrue("the new page, not the first", shown[0] !== first)
            assertEquals(View.VISIBLE, shown[0].requireView().visibility)
        }
    }

    @Test
    fun aCancelledSwipeLeavesNoPageBehind() = withActivity { activity ->
        freshPlusBar(activity) { controller, _ ->
            val width = controller.pagesContainer.width.toFloat()
            drag(controller.pagesContainer, width * 0.6f, width * 0.5f, 100f, duration = 600)
            idle(2)
            assertFalse(controller.tabBar.plusButtonActive)
            assertEquals(emptyList<Fragment>(), plusPagesOf(activity))
        }
    }

    @Test
    fun aRemovedPlusButtonLeavesStepsWorkingP1() = withActivity { activity ->
        plusBar(activity, page = true) { controller, _ ->
            assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
            CYLPlusButton.removePlusButtonForTabBarContext("scroll-test-true")
            idle()
            assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
            assertEquals(1, controller.selectedIndex)
        }
    }

    @Test
    fun aTabUnloadedByAMemoryWarningIsReachedByASwipeP1() = withActivity { activity ->
        plusBar(activity, page = false) { controller, _ ->
            controller.unloadsUnselectedViewsOnMemoryWarning = true
            controller.selectedIndex = 1
            idle()
            controller.selectedIndex = 0
            idle()
            CYLTabBarController.cyl_simulateMemoryWarningForTabBarController(controller)
            idle()
            assertTrue(controller.viewControllers[1].isDetached)
            swipePages(controller, toLeft = true)
            assertEquals(1, controller.selectedIndex)
            assertNotNull(controller.viewControllers[1].view)
        }
    }

    @Test
    fun rightToLeftTheSwipesAreMirroredP6() = withActivity { activity ->
        plusBar(activity, page = true) { controller, _ ->
            rightToLeft(activity, controller)
            swipePages(controller, toLeft = false)
            assertTrue("the next stop is on the left", controller.tabBar.plusButtonActive)
            swipePages(controller, toLeft = false)
            assertEquals(1, controller.selectedIndex)
            assertFalse(controller.tabBar.plusButtonActive)
        }
    }

    @Test
    fun foldedTabsFollowTheLastVisibleOneP3() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B", "C", "D", "E", "F", "G")
        assertEquals(listOf(0, 1, 2, 3, 4, 5, 6), controller.tabBar.cyl_swipeOrder(7))
        assertEquals(4, (controller.cyl_swipeTarget(1, from = 3) as CYLTabBarController.CYLSwipeTarget.Tab).index)
    }

    @Test
    fun theSelectionSlotIsInTheMiddleAfterANewWidthS1() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        controller.selectedIndex = 4
        idle(2)
        CYLPlusSymmetrySupport.layout(controller, width = 279)
        assertTrue("centred again", abs(tabBar.centerOfTab(4) - tabBar.width / 2.0).roundToInt() <= 1)
    }

    @Test
    fun aTouchThatStopsAFlingSelectsNothingS4() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        drag(tabBar, tabBar.width - 30f, 30f, tabBar.height - 10f, duration = 60)
        drag(tabBar, tabBar.width / 2f, tabBar.width / 2f, tabBar.height - 10f, duration = 30)
        idle(3)
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun aTapWhileTheRowMovesToASelectionIsATapS4() = withActivity { activity ->
        val controller = scrolling(activity)
        val tabBar = controller.tabBar
        controller.selectedIndex = 7
        idle()
        shadowOf(android.os.Looper.getMainLooper()).idleFor(java.time.Duration.ofMillis(60))
        val index = tabBar.tabBarButtonArray.indexOfFirst { it.left - tabBar.scrollX >= 0 && it.right - tabBar.scrollX <= tabBar.width }
        val x = tabBar.centerOfTab(index).toFloat()
        drag(tabBar, x, x, tabBar.height - 10f, duration = 30)
        idle(2)
        assertEquals(index, controller.selectedIndex)
    }

    @Test
    fun theLensFollowsTheWeightsInTheFixedModeM4() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B", "C")
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        val tabBar = controller.tabBar
        tabBar.cyl_itemWidthWeights = listOf(1f, 3f, 1f)
        idle()
        val slot = FloatArray(2)
        assertTrue(tabBar.cyl_slotFrame(1f, slot))
        val button = tabBar.tabBarButtonArray[1]
        assertEquals(button.left + button.width / 2f, slot[0], 2f)
        assertEquals(button.width.toFloat(), slot[1], 16f)
    }

    private fun scrollingHost(activity: FragmentActivity, overflow: Boolean, block: (CYLTabBarHostView, CYLTabBar) -> Unit) {
        val root = android.widget.FrameLayout(activity)
        activity.setContentView(root)
        val host = CYLTabBarHostView(activity).apply { heightIncludesOverflow = overflow }
        root.addView(host, android.widget.FrameLayout.LayoutParams(android.view.ViewGroup.LayoutParams.MATCH_PARENT, 300))
        fun layout() {
            root.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2000, View.MeasureSpec.EXACTLY))
            root.layout(0, 0, 1080, 2000)
        }
        layout()
        val image = android.graphics.drawable.BitmapDrawable(activity.resources, android.graphics.Bitmap.createBitmap(80, 80, android.graphics.Bitmap.Config.ARGB_8888))
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes("A", "B", "C", "D", "E", "F", "G", "H"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemIdentifier to "plus",
                CYLConstants.CYLTabBarItemImage to image),
            CYLConstants.CYLTabBarControllerScrollMode to "scrollable",
            CYLConstants.CYLTabBarControllerItemSpaceInScrollMode to 300,
        )
        for (attempt in 0 until 150) {
            idle()
            if (host.tabBarController != null) break
            Thread.sleep(20)
        }
        val tabBar = host.tabBarController!!.tabBar
        layout()
        idle()
        assertNotNull(tabBar.plusButton)
        assertTrue(tabBar.cyl_rowScrolls)
        block(host, tabBar)
    }

    @Test
    fun aHostViewReportsItsRectsOnceTheRowStandsStillM2() = withActivity { activity ->
        scrollingHost(activity, overflow = false) { host, tabBar ->
            tabBar.scrollTo(tabBar.plusButton!!.let { (it.x + it.width / 2f).toInt() } - tabBar.width / 2 - 200, 0)
            idle()
            var reports = 0
            host.touchableRectsDidChange = { reports++ }
            val before = host.touchableRects
            val y = tabBar.cyl_itemsFrame.centerY().toFloat()
            val down = SystemClock.uptimeMillis()
            touch(tabBar, MotionEvent.ACTION_DOWN, tabBar.width - 20f, y, down)
            for (step in 1..4) {
                advance(200)
                touch(tabBar, MotionEvent.ACTION_MOVE, tabBar.width - 20f - step * 50f, y, down)
            }
            assertEquals("nothing while the finger moves the row", 0, reports)
            advance(200)
            touch(tabBar, MotionEvent.ACTION_UP, tabBar.width - 220f, y, down)
            idle(3)
            assertTrue(before != host.touchableRects)
            assertEquals(1, reports)
        }
    }

    @Test
    fun aPlusButtonTheRowMovesAwayUnderAFingerIsNotTappedM3() = withActivity { activity ->
        scrollingHost(activity, overflow = true) { host, tabBar ->
            val plus = tabBar.plusButton!!
            val middle = (plus.x + plus.width / 2f).toInt() - tabBar.width / 2
            var taps = 0
            host.tabBarController!!.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { taps++ }
            }
            tabBar.scrollTo(middle, 0)
            idle()
            val bar = android.graphics.Rect()
            tabBar.getDrawingRect(bar)
            host.offsetDescendantRectToMyCoords(tabBar, bar)
            val x = plus.left - tabBar.scrollX + plus.width / 2f
            val y = bar.top - 3f
            val start = android.os.SystemClock.uptimeMillis()
            fun send(action: Int) = host.dispatchTouchEvent(android.view.MotionEvent.obtain(start, start + 30, action, x, y, 0))
            send(android.view.MotionEvent.ACTION_DOWN)
            tabBar.scrollTo(0, 0)
            idle()
            assertTrue("cut off", plus.left - tabBar.scrollX >= tabBar.width)
            send(android.view.MotionEvent.ACTION_UP)
            idle(2)
            assertEquals(0, taps)
        }
    }

    @Test
    fun theRaisedPartInTheStripOfAHostViewScrollsAndTapsS3() = withActivity { activity ->
        scrollingHost(activity, overflow = true) { host, tabBar ->
            // [EN] As tall as a host is told to be, so that the raised part is in the strip above the content. [CN] 高度与告知宿主的一致，使凸起部分位于内容上方的透明区域。
            host.layoutParams.height = Math.round(host.preferredHeight * activity.resources.displayMetrics.density)
            val root = host.parent as View
            host.requestLayout()
            root.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2000, View.MeasureSpec.EXACTLY))
            root.layout(0, 0, 1080, 2000)
            idle()
            val plus = tabBar.plusButton!!
            tabBar.scrollTo((plus.x + plus.width / 2f).toInt() - tabBar.width / 2, 0)
            idle()
            val place = android.graphics.Rect()
            plus.getDrawingRect(place)
            host.offsetDescendantRectToMyCoords(plus, place)
            val bar = android.graphics.Rect()
            tabBar.getDrawingRect(bar)
            host.offsetDescendantRectToMyCoords(tabBar, bar)
            assertTrue("part of it is in the strip", place.top < bar.top - 4)
            val x = place.exactCenterX()
            // [EN] Above the content, where only the host view's own delegate reaches the button. [CN] 位于内容之上，只有宿主视图自己的 delegate 能到达按钮。
            val y = host.tabBarController!!.view.top - 3f
            assertTrue("the button reaches above the content", place.top < y)
            var taps = 0
            host.tabBarController!!.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { taps++ }
            }
            drag(host, x, x, y, duration = 30)
            idle(2)
            assertEquals(1, taps)
            val at = tabBar.scrollX
            drag(host, x, x - 200f, y)
            idle(2)
            assertTrue(tabBar.scrollX > at)
            assertEquals(1, taps)
        }
    }
}
