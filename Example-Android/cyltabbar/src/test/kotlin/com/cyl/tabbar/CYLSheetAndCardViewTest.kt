package com.cyl.tabbar

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.ScrollView
import android.widget.TextView
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] What the More sheet and the tab card look like and how they take input (docs/More-Sheet.md, docs/Tab-Card.md), on a 360 x 800 dp
 *      window: dragging, arrow keys, the header, right to left, screen reader items, the keyboard, a skin and a long press on "More".
 * [CN] More 面板与 Tab 卡片的外观与输入（docs/More-Sheet.md、docs/Tab-Card.md），窗口为 360 x 800 dp：拖动、方向键、标题栏、从右到左、
 *      读屏项、键盘、皮肤与长按「更多」。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w360dp-h800dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLSheetAndCardViewTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()

    @After
    fun destroyActivities() {
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    private lateinit var activity: FragmentActivity
    private var built: CYLPlusSymmetrySupport.Built? = null

    @After
    fun tearDown() {
        built?.close()
        CYLLocalization.language = null
    }

    private fun start(
        n: Int, style: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default, customAttributes: List<Map<String, Any?>>? = null,
        plusPage: Boolean = false,
    ): CYLTabBarController {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
        val result = CYLPlusSymmetrySupport.build(activity, n, plusPage = plusPage, unlimited = false, symmetric = true, options = CYLPlusSymmetrySupport.Options(style = style, customAttributes = customAttributes))
        built = result
        lay()
        idleFor(1000)
        return result.controller
    }

    private fun lay() {
        idle()
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 360, 800)
    }

    private fun openSheet(controller: CYLTabBarController): ViewGroup {
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        lay()
        return controller.cyl_moreSheet.layerView as ViewGroup
    }

    private fun all(view: View): List<View> =
        listOf(view) + ((view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { all(group.getChildAt(it)) } }.orEmpty())

    private fun row(layer: View, title: String): ViewGroup =
        all(layer).first { it.contentDescription?.toString()?.substringBefore(",") == title } as ViewGroup

    private fun texts(layer: View): List<TextView> = all(layer).filterIsInstance<TextView>()

    private fun text(layer: View, id: Int): TextView = texts(layer).first { it.text.toString() == CYLLocalization.string(activity, id) }

    private fun place(view: View): Rect =
        IntArray(2).also { view.getLocationInWindow(it) }.let { Rect(it[0], it[1], it[0] + view.width, it[1] + view.height) }

    private fun order(layer: View): List<String> =
        all(layer).mapNotNull { it.contentDescription?.toString()?.substringBefore(",") }.filter { it.startsWith("Tab") }

    /** [EN] The window's own touch mode switch, which the arrow keys flip on a device. [CN] 窗口自身的触摸模式开关，设备上按方向键时会切换。 */
    private fun ensureTouchMode(inTouchMode: Boolean): Boolean {
        val root = activity.window.decorView.parent
        val method = Class.forName("android.view.ViewRootImpl").getDeclaredMethod("ensureTouchModeLocally", Boolean::class.javaPrimitiveType)
        method.isAccessible = true
        return method.invoke(root, inTouchMode) as Boolean
    }

    /** [EN] One press of Down, handled as the window's root handles it. [CN] 按一次向下键，处理方式与窗口根视图相同。 */
    private fun pressDown() {
        val decor = activity.window.decorView
        if (ensureTouchMode(false)) return
        if (decor.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_DPAD_DOWN))) return
        val focused = decor.findFocus()
        if (focused == null) {
            decor.restoreDefaultFocus()
            return
        }
        val next = focused.focusSearch(View.FOCUS_DOWN)
        if (next != null && next !== focused) next.requestFocus(View.FOCUS_DOWN)
    }

    @Test
    fun aStillPressOnTheLastVisibleGripChangesNothing() {
        val controller = start(8)
        val reported = mutableListOf<List<String>>()
        controller.cyl_didReorderTabsBlock = { _, identifiers -> reported += identifiers }
        val layer = openSheet(controller)
        val before = order(layer)
        val scroll = all(layer).filterIsInstance<ScrollView>().single()
        val grip = texts(row(layer, "Tab5")).last { it.text.toString() == "\u2261" }
        scroll.scrollTo(0, place(grip).centerY() - (place(scroll).bottom - 24))
        val spot = place(grip)
        assertTrue("the list goes on below", scroll.canScrollVertically(1))
        assertEquals("the grip is at the end of the visible list", place(scroll).bottom - 24, spot.centerY())
        touch(layer, MotionEvent.ACTION_DOWN, spot.exactCenterX(), spot.exactCenterY())
        idleFor(120)
        touch(layer, MotionEvent.ACTION_UP, spot.exactCenterX(), spot.exactCenterY())
        idle()
        assertEquals(emptyList<List<String>>(), reported)
        assertEquals(before, order(layer))
    }

    @Test
    fun theDownKeyReachesARowOfACardOpenedByTouch() {
        val controller = start(6)
        ensureTouchMode(true)
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "A"), CYLTabCardItem("b", "B")) }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
        settle()
        lay()
        val rows = cardRows(controller)
        val decor = activity.window.decorView
        repeat(3) { if (decor.findFocus() !in rows) pressDown() }
        assertTrue("three presses of Down reach a row, not ${decor.findFocus()}", decor.findFocus() in rows)
    }

    @Test
    fun theDownKeyReachesARowOfASheetOpenedByKey() {
        val controller = start(3)
        ensureTouchMode(false)
        val layer = openSheet(controller)
        val decor = activity.window.decorView
        val rows = listOf("Tab0", "Tab1", "Tab2").map { row(layer, it) }
        repeat(6) { if (decor.findFocus() !in rows) pressDown() }
        assertTrue("six presses of Down reach a row, not ${decor.findFocus()}", decor.findFocus() in rows)
    }

    @Test
    fun focusAskedOfTheSheetGoesIntoItNotToTheSheetOrItsScrim() {
        val controller = start(3)
        ensureTouchMode(false)
        val layer = openSheet(controller)
        assertTrue(layer.requestFocus())
        val focused = activity.window.decorView.findFocus()
        assertTrue("not the sheet's own layer: $focused", focused !== layer)
        assertTrue("not the scrim: $focused", focused !== layer.getChildAt(0))
    }

    private fun openWithAStoredOrder(touch: Boolean): Pair<ViewGroup, CYLTabBarController> {
        val controller = start(8)
        controller.cyl_tabOrderStorageKey = "focus"
        ensureTouchMode(true)
        var layer = openSheet(controller)
        assertTrue(row(layer, "Tab5").performAccessibilityAction(R.id.cyl_more_sheet_move_down, null))
        controller.cyl_moreSheet.dismiss()
        lay()
        ensureTouchMode(touch)
        layer = openSheet(controller)
        assertEquals(View.VISIBLE, text(layer, R.string.cyl_more_sheet_restore).visibility)
        return layer to controller
    }

    private fun firstRow(layer: View): View = row(layer, order(layer).first())

    @Test
    fun aSheetOpenedByKeyFocusesItsFirstRowNotRestoreOrder() {
        val (layer, _) = openWithAStoredOrder(touch = false)
        assertEquals(firstRow(layer), activity.window.decorView.findFocus())
    }

    @Test
    fun theFirstArrowKeyInASheetOpenedByTouchReachesItsFirstRow() {
        val (layer, _) = openWithAStoredOrder(touch = true)
        // [EN] The one press that ends touch mode: a second one would reach the row from anywhere above it. [CN] 仅按结束触摸模式的那一次：再按一次从上方任何位置都能到达该行。
        pressDown()
        assertEquals(firstRow(layer), activity.window.decorView.findFocus())
    }

    private fun assertTheRestoreTextIsWhole() {
        org.robolectric.RuntimeEnvironment.setFontScale(2f)
        val (layer, _) = openWithAStoredOrder(touch = true)
        val restore = text(layer, R.string.cyl_more_sheet_restore)
        val text = requireNotNull(restore.layout)
        assertTrue("${text.lineCount} lines of ${text.height}px in ${restore.height}px", text.height <= restore.height)
        assertEquals("nothing is cut", 0, (0 until text.lineCount).sumOf { text.getEllipsisCount(it) })
        assertTrue("the header holds it", place(restore).bottom <= place(restore.parent.parent.parent as View).bottom)
    }

    @Test
    fun theRestoreTextIsWholeAtTheLargestFontScale() = assertTheRestoreTextIsWhole()

    @Test
    @Config(qualifiers = "de-w360dp-h800dp-mdpi")
    fun theGermanRestoreTextIsWholeAtTheLargestFontScale() = assertTheRestoreTextIsWhole()

    @Test
    fun aTabThatIsLiftedUnderTheSheetOnlyClosesIt() {
        val controller = start(8)
        openSheet(controller)
        controller.tabBar.tabBarButtonArray[1].performClick()
        lay()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun aPlusButtonThatIsLiftedUnderTheSheetOnlyClosesIt() {
        val controller = start(8, plusPage = true)
        openSheet(controller)
        controller.tabBar.plusButton!!.performClick()
        lay()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertFalse("the plus button's page is not selected", controller.tabBar.plusButtonActive)
    }

    @Test
    fun aSmallDriftBeforeTheLiftKeepsTheMoreCardOpen() {
        val controller = start(6, style = CYLEnums.CYLTabBarStyleType.LiquidGlass)
        controller.selectedIndex = 5
        settle()
        lay()
        val bar = controller.tabBar
        val more = bar.cyl_moreButton!!
        val x = more.left + more.width / 2f
        val y = more.top + more.height / 2f
        bar.styleRenderer.drawBehindItems(bar, Canvas(Bitmap.createBitmap(bar.width, bar.height, Bitmap.Config.ARGB_8888)))
        val bubble = CYLLiquidGlassTabBarStyle::class.java.getDeclaredField("bubble").apply { isAccessible = true }.get(bar.styleRenderer) as RectF
        assertTrue("the bubble $bubble is behind More", bubble.contains(x, y))
        touch(bar, MotionEvent.ACTION_DOWN, x, y)
        idleFor(600)
        assertTrue(controller.cyl_isTabCardShowing)
        val drift = x + bar.cyl_touchSlop + 4f
        touch(bar, MotionEvent.ACTION_MOVE, drift, y)
        touch(bar, MotionEvent.ACTION_MOVE, drift + 1f, y)
        touch(bar, MotionEvent.ACTION_UP, drift + 1f, y)
        settle()
        assertTrue(controller.cyl_isTabCardShowing)
    }

    @Test
    @Config(qualifiers = "de-w360dp-h800dp-mdpi")
    fun theRestoreItemEndsBeforeTheTitle() {
        val controller = start(8)
        val layer = openSheet(controller)
        assertTrue(row(layer, "Tab5").performAccessibilityAction(R.id.cyl_more_sheet_move_down, null))
        lay()
        val title = text(layer, R.string.cyl_more)
        val restore = text(layer, R.string.cyl_more_sheet_restore)
        assertEquals(View.VISIBLE, restore.visibility)
        val end = place(restore).right - restore.paddingRight
        assertTrue("\"${restore.text}\" ends at $end, over \"${title.text}\" at ${place(title).left}", end <= place(title).left)
    }

    @Test
    fun aRowKeepsItsInsetBeforeTheIconInBothDirections() {
        for (rtl in listOf(false, true)) {
            built?.close()
            val controller = start(6)
            // [EN] Without supportsRtl no view resolves to right to left. [CN] 未声明 supportsRtl 时没有视图解析为从右到左。
            activity.applicationInfo.flags = activity.applicationInfo.flags or ApplicationInfo.FLAG_SUPPORTS_RTL
            if (rtl) controller.tabBar.layoutDirection = View.LAYOUT_DIRECTION_RTL
            val layer = openSheet(controller)
            val row = row(layer, "Tab1")
            assertEquals("rtl=$rtl", if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR, row.layoutDirection)
            assertEquals("rtl=$rtl", (16 * activity.resources.displayMetrics.density).toInt() to 0, row.paddingStart to row.paddingEnd)
        }
    }

    @Test
    fun theTextsOfTheSheetAreItemsOfTheirOwn() {
        val controller = start(6)
        val layer = openSheet(controller)
        fun takesTheFocus(view: View) = view.isClickable || view.isFocusable || view.isScreenReaderFocusable
        val swallowed = listOf(R.string.cyl_more, R.string.cyl_more_sheet_explainer, R.string.cyl_more_sheet_not_in_bar).map { text(layer, it) }.filter { text ->
            !takesTheFocus(text) && generateSequence(text.parent as? View) { if (it === layer) null else it.parent as? View }.any { takesTheFocus(it) }
        }
        assertEquals(emptyList<CharSequence>(), swallowed.map { it.text })
    }

    @Test
    fun theSheetClosesTheKeyboardOfThePage() {
        val controller = start(6)
        val field = EditText(activity)
        activity.findViewById<ViewGroup>(android.R.id.content).addView(field, ViewGroup.LayoutParams(200, 48))
        lay()
        assertTrue(field.requestFocus())
        val keyboard = activity.getSystemService(InputMethodManager::class.java)
        keyboard.showSoftInput(field, 0)
        assertTrue(shadowOf(keyboard).isSoftInputVisible)
        openSheet(controller)
        assertFalse(shadowOf(keyboard).isSoftInputVisible)
    }

    @Test
    fun aDarkSkinChangesNeitherTheCardNorTheSheet() {
        val controller = start(5)
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
            override fun cyl_userInterfaceStyleForTabBarController(tabBarController: CYLTabBarController): Int = Configuration.UI_MODE_NIGHT_YES
        })
        settle()
        assertTrue("the skin makes the bar dark", CYLUserInterface.isDark(controller.tabBar))
        assertEquals(Color.WHITE, controller.tabBar.cyl_cardColors().surface)
        val layer = openSheet(controller)
        assertEquals(Color.BLACK, texts(layer).first { it.text.toString() == "Tab1" }.currentTextColor)
    }

    @Test
    fun aRowShowsTheTitleElseTheIdentifier() {
        val tabs: List<Map<String, Any?>> = attributes("Tab0", "Tab1", "Tab2", "Tab3") + listOf(
            mapOf(CYLConstants.CYLTabBarItemTitle to "Message", CYLConstants.CYLTabBarItemIdentifier to "message", CYLConstants.CYLTabBarItemAccessibilityLabel to "Message, 3 unread"),
            mapOf(CYLConstants.CYLTabBarItemImage to ColorDrawable(Color.GRAY), CYLConstants.CYLTabBarItemIdentifier to "home"),
        )
        val controller = start(6, customAttributes = tabs)
        val layer = openSheet(controller)
        val shown = texts(layer).map { it.text.toString() }
        val folded = listOf("Tab3", "Message", "home")
        assertEquals("the sheet", folded, listOf("Tab3", "Message", "home", "Message, 3 unread").filter { it in shown })
        controller.cyl_moreSheet.dismiss()
        settle()
        controller.cyl_moreButtonLongPressed(controller.tabBar.cyl_moreButton!!)
        settle()
        assertEquals("the card", folded, cardTitles(controller))
    }

    @Test
    fun aHeldTabOpensNoCardOverTheSheet() {
        val controller = start(6)
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "A")) }
        val held = controller.tabBar.tabBarButtonArray[1]
        val more = controller.tabBar.cyl_moreButton!!
        touch(held, MotionEvent.ACTION_DOWN)
        idleFor(100)
        touch(more, MotionEvent.ACTION_DOWN)
        touch(more, MotionEvent.ACTION_UP)
        idleFor(600)
        assertTrue(controller.cyl_moreSheet.isShowing)
        assertFalse(controller.cyl_isTabCardShowing)
        touch(held, MotionEvent.ACTION_UP)
    }

    @Test
    fun theDismissActionOfTheScreenReaderEndsTheSheet() {
        val controller = start(6)
        val layer = openSheet(controller)
        assertTrue(layer.performAccessibilityAction(AccessibilityNodeInfo.ACTION_DISMISS, null))
        lay()
        settle()
        assertFalse(controller.cyl_moreSheet.isShowing)
    }

    @Test
    fun theScreenReaderReturnsToMoreAfterAResetWithTheSheetOpen() {
        val controller = start(6)
        val manager = activity.getSystemService(AccessibilityManager::class.java)
        shadowOf(manager).setEnabled(true)
        shadowOf(manager).setTouchExplorationEnabled(true)
        row(openSheet(controller), "Tab5").performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
        controller.cyl_resetTabOrder()
        lay()
        settle()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertTrue(controller.tabBar.cyl_moreButton!!.isAccessibilityFocused)
    }

    @Test
    fun theScreenReaderReturnsToMoreAfterTheSheet() {
        val controller = start(6)
        val manager = activity.getSystemService(AccessibilityManager::class.java)
        shadowOf(manager).setEnabled(true)
        shadowOf(manager).setTouchExplorationEnabled(true)
        val last = row(openSheet(controller), "Tab5")
        last.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
        assertTrue(last.isAccessibilityFocused)
        controller.cyl_moreSheet.dismiss()
        lay()
        settle()
        assertTrue(controller.tabBar.cyl_moreButton!!.isAccessibilityFocused)
    }

    @Test
    fun aRowMovedByTheScreenReaderStaysVisible() {
        val controller = start(8)
        val layer = openSheet(controller)
        repeat(6) {
            assertTrue(row(layer, "Tab1").performAccessibilityAction(R.id.cyl_more_sheet_move_down, null))
            lay()
            idleFor(300)
        }
        val moved = row(layer, "Tab1")
        val part = Rect()
        assertEquals(moved.height, if (moved.getGlobalVisibleRect(part)) part.height() else 0)
    }

    @Test
    fun theSheetDoesNotTintAnIconItCannotCopy() {
        var tinted = 0
        val icon = object : Drawable() {
            override fun draw(canvas: Canvas) = Unit
            override fun setAlpha(alpha: Int) = Unit
            override fun setColorFilter(colorFilter: ColorFilter?) = Unit
            // [EN] Black is the sheet's text color in light mode. [CN] 黑色是浅色模式下面板的文字颜色。
            override fun setTintList(tint: ColorStateList?) { if (tint?.defaultColor == Color.BLACK) tinted++ }
            @Deprecated("Deprecated in Java")
            override fun getOpacity() = PixelFormat.TRANSLUCENT
        }
        val tabs = attributes("Tab0", "Tab1", "Tab2", "Tab3", "Tab4", "Tab5").toMutableList()
        tabs[1] = tabs[1] + mapOf(CYLConstants.CYLTabBarItemImage to icon, CYLConstants.CYLTabBarItemIconRenderingMode to "original")
        val controller = start(6, customAttributes = tabs)
        tinted = 0
        openSheet(controller)
        assertEquals(0, tinted)
    }

    @Test
    fun theSheetFollowsTheLibraryLanguageAsTheBarDoes() {
        CYLLocalization.language = "ar"
        val controller = start(6)
        // [EN] The test app's manifest has no supportsRtl; without it no view resolves to right to left. [CN] 测试 App 的清单未声明 supportsRtl；否则没有视图解析为从右到左。
        activity.applicationInfo.flags = activity.applicationInfo.flags or ApplicationInfo.FLAG_SUPPORTS_RTL
        assertTrue(controller.tabBar.cyl_isRightToLeftLayout)
        assertEquals(View.LAYOUT_DIRECTION_RTL, openSheet(controller).layoutDirection)
    }

    @Test
    fun aHoldOnMoreCallsNoItemGestureReceiver() {
        val controller = start(6)
        val heard = ArrayList<String>()
        controller.cyl_didLongPressControlBlock = { _, _ -> heard += "block" }
        controller.cyl_tabBarItemGestureHandler = { _, _, _, _ -> heard += "gesture handler" }
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard += "delegate" }
            override fun tabBarController_didRecognizeTabBarItemGesture(tabBarController: CYLTabBarController, gesture: CYLEnums.CYLTabBarItemGesture, control: View, viewController: CYLViewController?) { heard += "delegate gesture" }
        }
        controller.cyl_moreButtonLongPressed(controller.tabBar.cyl_moreButton!!)
        assertEquals(listOf("block", "delegate"), heard)
    }
}
