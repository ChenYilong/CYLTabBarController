package com.cyl.tabbar

import android.content.Context
import android.content.res.Configuration
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.StateListDrawable
import android.os.SystemClock
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.EditText
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import androidx.viewpager2.widget.ViewPager2
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.util.ReflectionHelpers
import java.util.UUID

/**
 * [EN] What an open tab card or More sheet does to the rest of the window, and how it is closed (docs/Tab-Card.md, docs/More-Sheet.md):
 *      a configuration change, the focus, the pointer, the page swipe and the long press without a touch.
 * [CN] 打开的 Tab 卡片或 More 面板对窗口其余部分的影响以及关闭方式（docs/Tab-Card.md、docs/More-Sheet.md）：配置变化、焦点、指针、页面滑动与
 *      不用触摸的长按。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w360dp-h800dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLOpenLayerTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()
    private lateinit var activity: FragmentActivity
    private var built: CYLPlusSymmetrySupport.Built? = null

    @After
    fun tearDown() {
        built?.close()
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    private fun lay() {
        idle()
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 360, 800)
    }

    private fun start(n: Int = 6, symmetric: Boolean = true, scroll: Boolean = false): CYLTabBarController {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
        val result = CYLPlusSymmetrySupport.build(activity, n, plusPage = false, unlimited = scroll, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(scroll = scroll))
        built = result
        lay()
        idleFor(1000)
        return result.controller
    }

    private val decor: ViewGroup get() = activity.window.decorView as ViewGroup

    /** [EN] A page with a view, which the library's page swipe moves. [CN] 带视图的页面，库的页面滑动移动它。 */
    class Shown : androidx.fragment.app.Fragment() {
        override fun onCreateView(inflater: android.view.LayoutInflater, container: ViewGroup?, savedInstanceState: android.os.Bundle?): View =
            FrameLayout(inflater.context)
    }

    private fun swiping(n: Int = 6, symmetric: Boolean = true): CYLTabBarController {
        val controller = start(n, symmetric)
        controller.setViewControllers(List(n) { Shown() }, attributes(*Array(n) { "Tab$it" }))
        controller.cyl_swipesBetweenPages = true
        lay()
        return controller
    }

    private fun openSheet(controller: CYLTabBarController): View {
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        lay()
        return controller.cyl_moreSheet.layerView!!
    }

    private fun openCard(controller: CYLTabBarController, tab: Int = 1, rows: List<CYLTabCardItem> = listOf(CYLTabCardItem("a", "Row 1"))) {
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> rows }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[tab])
        lay()
        settle()
    }

    private fun followingSkin(controller: CYLTabBarController) {
        val manager = CYLThemeManagerCenter.themeManagerWithName(UUID.randomUUID().toString())
        manager.addThemeIdentifier("a", object : CYLTabBarTheme {
            override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController): List<Map<String, Any?>> =
                List(tabBarController.viewControllers.size) { mapOf(CYLConstants.CYLTabBarItemTitle to "Skinned$it") }
        })
        manager.currentThemeIdentifier = "a"
        manager.identifierForTrait = { "a" }
        controller.cyl_themeManager = manager
        lay()
    }

    private fun changeConfigurationOfTheWindow() = decor.dispatchConfigurationChanged(Configuration(activity.resources.configuration))

    // MARK: - A configuration change the activity handles 由 Activity 自己处理的配置变化

    @Test
    fun aConfigurationChangeWithTheSheetOpenDoesNotCrashAFollowingSkin() {
        val controller = start()
        followingSkin(controller)
        val layer = openSheet(controller)
        assertTrue("the sheet is the last child of the window", decor.getChildAt(decor.childCount - 1) === layer)
        changeConfigurationOfTheWindow()
        lay()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals("and the layer left the window", null, layer.parent)
    }

    @Test
    fun aConfigurationChangeWithTheCardOpenDoesNotCrashAFollowingSkin() {
        val controller = start()
        followingSkin(controller)
        openCard(controller)
        val layer = controller.cyl_card.layerView!!
        assertTrue(decor.getChildAt(decor.childCount - 1) === layer)
        changeConfigurationOfTheWindow()
        lay()
        assertFalse(controller.cyl_isTabCardShowing)
        assertEquals(null, layer.parent)
    }

    @Test
    fun aCardThatWentDoesNotCloseTheNextOne() {
        val controller = start()
        followingSkin(controller)
        openCard(controller)
        changeConfigurationOfTheWindow()
        // [EN] The layer that went still has its own close queued. [CN] 已消失的覆盖层仍有排队中的关闭调用。
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "Row 1")) }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[2])
        lay()
        settle()
        assertTrue(controller.cyl_isTabCardShowing)
    }

    // MARK: - Focus 焦点

    private fun field(controller: CYLTabBarController): EditText = EditText(activity).also {
        controller.pagesContainer.addView(it, FrameLayout.LayoutParams(200, 100))
        lay()
    }

    @Test
    fun theFieldThatHadTheFocusGetsItBackFromTheCard() {
        val controller = start()
        val field = field(controller)
        assertTrue(field.requestFocus())
        assertTrue(field.isInTouchMode)
        openCard(controller)
        assertFalse(field.isFocused)
        controller.cyl_dismissTabCard(animated = false)
        idle()
        assertTrue(field.isFocused)
    }

    @Test
    fun noFieldGetsACursorWhenNoneHadTheFocus() {
        val controller = start()
        val field = field(controller)
        field.clearFocus()
        decor.findFocus()?.clearFocus()
        val before = decor.findFocus()
        assertTrue(field.isInTouchMode)
        openCard(controller)
        controller.cyl_dismissTabCard(animated = false)
        idle()
        assertEquals(before, decor.findFocus())
    }

    @Test
    fun theFieldThatHadTheFocusGetsItBackFromTheSheet() {
        val controller = start()
        val field = field(controller)
        assertTrue(field.requestFocus())
        openSheet(controller)
        assertFalse(field.isFocused)
        controller.cyl_moreSheet.dismiss()
        idle()
        assertTrue(field.isFocused)
    }

    /** [EN] A field at the top of a scrolling page, scrolled out of sight while it keeps the focus. [CN] 滚动页面顶部的输入框，保持焦点的同时被滚出视野。 */
    private fun scrolledAway(controller: CYLTabBarController): Pair<android.widget.ScrollView, EditText> {
        val field = EditText(activity)
        val content = android.widget.LinearLayout(activity).apply {
            orientation = android.widget.LinearLayout.VERTICAL
            addView(field, 200, 100)
            addView(View(activity), 200, 2000)
        }
        val scroll = android.widget.ScrollView(activity).apply { addView(content) }
        controller.pagesContainer.addView(scroll, FrameLayout.LayoutParams(300, 300))
        lay()
        assertTrue(field.requestFocus())
        scroll.scrollTo(0, 800)
        return scroll to field
    }

    @Test
    fun aFieldScrolledOutOfSightGetsNoFocusBackAndThePageStays() {
        val controller = start()
        val (scroll, field) = scrolledAway(controller)
        openCard(controller)
        controller.cyl_dismissTabCard(animated = false)
        lay()
        assertEquals("card", 800, scroll.scrollY)
        assertFalse(field.isFocused)
        scroll.scrollTo(0, 0)
        assertTrue(field.requestFocus())
        scroll.scrollTo(0, 800)
        openSheet(controller)
        controller.cyl_moreSheet.dismiss()
        lay()
        assertEquals("sheet", 800, scroll.scrollY)
        assertFalse(field.isFocused)
    }

    @Test
    fun aFieldOfAPageThatWasHiddenGetsNoFocusBack() {
        val controller = start()
        val field = field(controller)
        assertTrue(field.requestFocus())
        openCard(controller)
        field.visibility = View.INVISIBLE
        controller.cyl_dismissTabCard(animated = false)
        idle()
        assertFalse(field.isFocused)
    }

    @Test
    fun aBarThatLeavesTheWindowGivesTheFocusToNobody() {
        val controller = start()
        val field = field(controller)
        assertTrue(field.requestFocus())
        openSheet(controller)
        (controller.tabBar.parent as ViewGroup).removeView(controller.tabBar)
        idle()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertFalse(field.isFocused)
    }

    private fun leaveTouchMode() {
        val root = org.robolectric.util.ReflectionHelpers.callInstanceMethod<Any>(decor, "getViewRootImpl")
        org.robolectric.util.ReflectionHelpers.callInstanceMethod<Any?>(root, "ensureTouchModeLocally",
            org.robolectric.util.ReflectionHelpers.ClassParameter.from(Boolean::class.javaPrimitiveType, false))
        idle()
        assertFalse(decor.isInTouchMode)
    }

    @Test
    fun withAKeyboardTheSheetLeavesTheFocusInTheFieldThatHadIt() {
        val controller = start()
        val field = field(controller)
        leaveTouchMode()
        assertTrue(field.requestFocus())
        openSheet(controller)
        controller.cyl_moreSheet.dismiss()
        lay()
        assertTrue(field.isFocused)
    }

    @Test
    fun withAKeyboardAResetUnderTheSheetLeavesTheFocusInTheField() {
        val controller = start()
        val field = field(controller)
        leaveTouchMode()
        assertTrue(field.requestFocus())
        openSheet(controller)
        controller.cyl_resetTabOrder()
        lay()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertTrue(field.isFocused)
    }

    @Test
    fun withAKeyboardTheCardGivesThePressedTabTheFocusWhenTheFieldWentAway() {
        val controller = start()
        val field = field(controller)
        leaveTouchMode()
        assertTrue(field.requestFocus())
        openCard(controller)
        field.visibility = View.INVISIBLE
        controller.cyl_dismissTabCard(animated = false)
        idle()
        assertTrue(controller.tabBar.tabBarButtonArray[1].isFocused)
    }

    @Test
    fun aSheetOpenedWhileACardFadesBlocksNothingAfterwards() {
        val controller = start()
        val before = (0 until decor.childCount).map { decor.getChildAt(it) }
        val values = before.map { it.importantForAccessibility to (it as? ViewGroup)?.descendantFocusability }
        openCard(controller)
        controller.cyl_dismissTabCard()
        openSheet(controller)
        settle()
        controller.cyl_moreSheet.dismiss()
        lay()
        assertEquals(values, before.map { it.importantForAccessibility to (it as? ViewGroup)?.descendantFocusability })
    }

    @Test
    fun aSheetThatWentDoesNotCloseTheNextOne() {
        val controller = start()
        followingSkin(controller)
        openSheet(controller)
        changeConfigurationOfTheWindow()
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        lay()
        settle()
        assertTrue(controller.cyl_moreSheet.isShowing)
    }

    // MARK: - Under the card 卡片之下

    private fun drag(view: View, fromX: Float, toX: Float, y: Float, lift: Boolean = true) {
        val time = SystemClock.uptimeMillis()
        fun send(action: Int, x: Float) = MotionEvent.obtain(time, time, action, x, y, 0).also { view.dispatchTouchEvent(it); it.recycle() }
        send(MotionEvent.ACTION_DOWN, fromX)
        send(MotionEvent.ACTION_MOVE, (fromX + toX) / 2)
        send(MotionEvent.ACTION_MOVE, toX)
        if (lift) send(MotionEvent.ACTION_UP, toX)
    }

    private class Recorder(context: Context) : FrameLayout(context) {
        var disallowed = false
        override fun requestDisallowInterceptTouchEvent(disallowIntercept: Boolean) {
            if (disallowIntercept) disallowed = true
            super.requestDisallowInterceptTouchEvent(disallowIntercept)
        }
    }

    @Test
    fun aDriftUnderAnOpenCardScrollsNothingAndTheTabIsReleased() {
        val controller = start(12, symmetric = false, scroll = true)
        val recorder = Recorder(activity)
        (controller.view.parent as ViewGroup).removeView(controller.view)
        recorder.addView(controller.view)
        activity.setContentView(recorder)
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "Row 1")) }
        lay()
        idleFor(1000)
        val bar = controller.tabBar
        val button = bar.tabBarButtonArray[1]
        val x = button.left + button.width / 2f
        val y = button.top + button.height / 2f
        drag(bar, x, x - 150, y)
        idleFor(2000)
        assertTrue("the bar scrolls without a card", bar.scrollX > 0)
        bar.scrollTo(0, 0)
        // [EN] The flags of the drag above, which a new touch through these parents would clear. [CN] 清除上一次拖动留下的标志（经由这些父视图的新触摸会清除它）。
        (bar.parent as ViewGroup).requestDisallowInterceptTouchEvent(false)
        recorder.disallowed = false
        val time = SystemClock.uptimeMillis()
        fun send(action: Int, at: Float) = MotionEvent.obtain(time, time, action, at, y, 0).also { bar.dispatchTouchEvent(it); it.recycle() }
        send(MotionEvent.ACTION_DOWN, x)
        idleFor(700)
        assertTrue(controller.cyl_isTabCardShowing)
        assertFalse("the tab looks pressed no longer", button.isPressed)
        assertTrue("and no view above the bar takes the touch", recorder.disallowed)
        send(MotionEvent.ACTION_MOVE, x - 100)
        send(MotionEvent.ACTION_MOVE, x - 200)
        send(MotionEvent.ACTION_UP, x - 200)
        idleFor(2000)
        assertEquals(0, bar.scrollX)
    }

    @Test
    fun theRowShownIsTheRowChosenWhenTheAppListChanges() {
        val controller = start()
        val chosen = ArrayList<String>()
        fun item(name: String) = CYLTabCardItem(name, name, action = { chosen.add(it.identifier) })
        val rows = mutableListOf(item("A"), item("B"), item("C"))
        openCard(controller, rows = rows)
        rows.add(0, item("X"))
        cardRows(controller)[1].performClick()
        settle()
        assertEquals(listOf("B"), chosen)
    }

    @Test
    fun aPageSwipeDoesNotRunUnderACardOrTheSheet() {
        val controller = swiping()
        val pages = controller.pagesContainer
        openCard(controller)
        drag(pages, 320f, 20f, 100f)
        idleFor(1000)
        assertEquals("card", 0, controller.selectedIndex)
        assertTrue("and the card stays", controller.cyl_isTabCardShowing)
        controller.cyl_dismissTabCard(animated = false)
        openSheet(controller)
        drag(pages, 320f, 20f, 100f)
        idleFor(1000)
        assertEquals("sheet", 0, controller.selectedIndex)
        controller.cyl_moreSheet.dismiss()
        lay()
        drag(pages, 320f, 20f, 100f)
        idleFor(1000)
        assertEquals("and it swipes again after", 1, controller.selectedIndex)
    }

    @Test
    fun theColorsOfASwipeGoToTheTabThatComesInNotToTheDisabledOne() {
        val controller = swiping(4, symmetric = false)
        controller.tabBarItems[1].isEnabled = false
        lay()
        val titles = controller.tabBar.tabBarButtonArray.map { it.titleLabel }
        val skipped = titles[1].currentTextColor
        val other = titles[3].currentTextColor
        drag(controller.pagesContainer, 320f, 120f, 100f, lift = false)
        assertEquals("the skipped tab is not blended", skipped, titles[1].currentTextColor)
        assertTrue("the tab that comes in is", titles[2].currentTextColor != other)
    }

    @Test
    fun aPageSwipePassesOverADisabledTab() {
        val controller = swiping()
        controller.tabBarItems[1].isEnabled = false
        drag(controller.pagesContainer, 320f, 20f, 100f)
        idleFor(1000)
        assertEquals(2, controller.selectedIndex)
    }

    @Test
    fun aRunningPageSwipeEndsWithoutSelectingWhenACardOpens() {
        val controller = swiping()
        val pages = controller.pagesContainer
        drag(pages, 320f, 20f, 100f, lift = false)
        assertTrue("the drag moved the page", controller.selectedViewController!!.requireView().translationX < 0)
        openCard(controller)
        assertEquals(0f, controller.selectedViewController!!.requireView().translationX, 0f)
        val time = SystemClock.uptimeMillis()
        MotionEvent.obtain(time, time, MotionEvent.ACTION_UP, 20f, 100f, 0).also { pages.dispatchTouchEvent(it); it.recycle() }
        idleFor(1000)
        assertEquals(0, controller.selectedIndex)
    }

    private fun pager(controller: CYLTabBarController): ViewPager2 = ViewPager2(activity).also {
        controller.cyl_setupWithViewPager2(it)
        settlePager()
    }

    private fun settlePager() = repeat(4) { lay(); idleFor(500) }

    private fun swipedTo(pager: ViewPager2): Int {
        drag(pager, 320f, 20f, 100f)
        settlePager()
        return pager.currentItem
    }

    @Test
    fun aPagerTakesNoSwipeUnderACardOrTheSheet() {
        val controller = start()
        val pager = pager(controller)
        openCard(controller)
        assertEquals("card", 0, swipedTo(pager))
        controller.cyl_dismissTabCard(animated = false)
        openSheet(controller)
        assertEquals("sheet", 0, swipedTo(pager))
        controller.cyl_moreSheet.dismiss()
        settlePager()
        assertEquals("and it swipes again after", 1, swipedTo(pager))
    }

    @Test
    fun aRunningPagerDragDoesNotSelectWhenACardOpens() {
        val controller = start()
        val pager = pager(controller)
        drag(pager, 320f, 100f, 100f, lift = false)
        openCard(controller)
        val time = SystemClock.uptimeMillis()
        fun send(action: Int, x: Float) = MotionEvent.obtain(time, time, action, x, 100f, 0).also { pager.dispatchTouchEvent(it); it.recycle() }
        send(MotionEvent.ACTION_MOVE, 20f)
        send(MotionEvent.ACTION_UP, 20f)
        settlePager()
        assertEquals(0, pager.currentItem)
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun aCardOrTheSheetOpensWhileTheAppFakeDragsItsPager() {
        val controller = start()
        val pager = pager(controller)
        assertTrue(pager.beginFakeDrag())
        pager.fakeDragBy(-50f)
        lay()
        val pages = pager.getChildAt(0) as ViewGroup
        val dragged = pages.getChildAt(0).left
        assertTrue("the fake drag moved the page", dragged < 0)
        openSheet(controller)
        assertTrue(controller.cyl_moreSheet.isShowing)
        assertEquals("and the sheet leaves it there", dragged, pages.getChildAt(0).left)
        controller.cyl_moreSheet.discard()
        openCard(controller)
        assertTrue(controller.cyl_isTabCardShowing)
        pager.endFakeDrag()
    }

    @Test
    fun aTabChosenByTapOrBySheetRowDuringAFakeDragEndsTheDrag() {
        val controller = start()
        controller.setViewControllers(List(6) { Shown() }, attributes(*Array(6) { "Tab$it" }))
        lay()
        val pager = pager(controller)
        assertTrue(pager.beginFakeDrag())
        pager.fakeDragBy(-50f)
        controller.tabBar.tabBarButtonArray[1].performClick()
        assertFalse(pager.isFakeDragging)
        settlePager()
        assertEquals(1, controller.selectedIndex)
        assertEquals(1, pager.currentItem)
        assertEquals(ViewPager2.SCROLL_STATE_IDLE, pager.scrollState)
        assertTrue(pager.beginFakeDrag())
        pager.fakeDragBy(-50f)
        fun find(view: View): android.widget.TextView? = if (view is android.widget.TextView && view.text.toString() == "Tab4") view
            else (view as? ViewGroup)?.let { group -> (0 until group.childCount).firstNotNullOfOrNull { find(group.getChildAt(it)) } }
        (find(openSheet(controller))!!.parent as View).performClick()
        assertFalse(pager.isFakeDragging)
        settlePager()
        assertEquals(4, controller.selectedIndex)
        assertEquals(4, pager.currentItem)
        assertEquals(ViewPager2.SCROLL_STATE_IDLE, pager.scrollState)
    }

    @Test
    fun aCardOpenedDuringADragThatMovedNothingPausesAndResumesNoPage() {
        val controller = start()
        controller.setViewControllers(List(6) { Shown() }, attributes(*Array(6) { "Tab$it" }))
        lay()
        val pager = pager(controller)
        controller.selectedIndex = 5
        settlePager()
        val events = ArrayList<String>()
        pager.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
            override fun onPageSelected(position: Int) { events += "selected $position" }
        })
        events.clear()
        controller.viewControllers.forEachIndexed { index, page ->
            page.lifecycle.addObserver(androidx.lifecycle.LifecycleEventObserver { _, event ->
                if (event == androidx.lifecycle.Lifecycle.Event.ON_PAUSE || event == androidx.lifecycle.Lifecycle.Event.ON_RESUME) events += "$event $index"
            })
        }
        idle()
        events.clear()
        // [EN] Past the last page: a drag that moves no page. [CN] 越过最后一页：拖动没有移动任何页面。
        drag(pager, 320f, 100f, 100f, lift = false)
        assertEquals(ViewPager2.SCROLL_STATE_DRAGGING, pager.scrollState)
        openCard(controller)
        settlePager()
        assertEquals(emptyList<String>(), events)
        assertEquals(ViewPager2.SCROLL_STATE_IDLE, pager.scrollState)
    }

    @Test
    fun aCardOpenedDuringADragLeavesThePagerAtRest() {
        val controller = start()
        val pager = pager(controller)
        drag(pager, 320f, 100f, 100f, lift = false)
        openCard(controller)
        settlePager()
        assertEquals(ViewPager2.SCROLL_STATE_IDLE, pager.scrollState)
        MotionEvent.obtain(0, SystemClock.uptimeMillis(), MotionEvent.ACTION_CANCEL, 100f, 100f, 0).also { pager.dispatchTouchEvent(it); it.recycle() }
        controller.cyl_dismissTabCard(animated = false)
        controller.selectedIndex = 2
        settlePager()
        assertEquals(2, controller.selectedIndex)
        assertEquals(2, pager.currentItem)
    }

    @Test
    fun whatTheAppSetsOnItsPagerWhileTheSheetIsOpenStays() {
        val controller = start()
        val pager = pager(controller)
        openSheet(controller)
        pager.isUserInputEnabled = false
        controller.cyl_moreSheet.dismiss()
        settlePager()
        assertFalse(pager.isUserInputEnabled)
        openSheet(controller)
        pager.isUserInputEnabled = true
        controller.cyl_moreSheet.dismiss()
        settlePager()
        assertTrue(pager.isUserInputEnabled)
    }

    @Test
    fun aRowUnderAPointerShowsThePressedFill() {
        val controller = start()
        openCard(controller)
        val row = cardRows(controller)[0]
        row.isHovered = true
        val background = row.background as StateListDrawable
        assertEquals(controller.tabBar.cyl_cardColors().pressed, (background.current as ColorDrawable).color)
    }

    private fun pointer(action: Int, x: Float, y: Float) = MotionEvent.obtain(0, 0, action, x, y, 0).apply { source = InputDevice.SOURCE_STYLUS }

    private fun reachesThePage(controller: CYLTabBarController, open: () -> Unit): Int {
        var received = 0
        val page = object : View(activity) {
            override fun onGenericMotionEvent(event: MotionEvent): Boolean { received++; return true }
            override fun onHoverEvent(event: MotionEvent): Boolean = onGenericMotionEvent(event)
        }
        controller.pagesContainer.addView(page, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        lay()
        val at = IntArray(2).also { page.getLocationInWindow(it) }
        fun send(action: Int) = decor.dispatchGenericMotionEvent(pointer(action, at[0] + page.width / 2f, at[1] + page.height / 2f))
        send(MotionEvent.ACTION_SCROLL)
        assertEquals("the page takes the wheel without a layer", 1, received)
        open()
        received = 0
        send(MotionEvent.ACTION_SCROLL)
        send(MotionEvent.ACTION_HOVER_ENTER)
        send(MotionEvent.ACTION_HOVER_MOVE)
        return received
    }

    @Test
    fun theWheelAndTheHoverStopAtTheCard() {
        val controller = start()
        assertEquals(0, reachesThePage(controller) { openCard(controller) })
    }

    @Test
    fun theWheelAndTheHoverStopAtTheSheet() {
        val controller = start()
        assertEquals(0, reachesThePage(controller) { openSheet(controller) })
    }

    // MARK: - A long press without a touch 不用触摸的长按

    @Test
    fun anAccessibilityServiceOpensTheCardOfATabAndOfMore() {
        val controller = start()
        val button = controller.tabBar.tabBarButtonArray[1]
        assertFalse("no listener, no long press", button.isLongClickable)
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "Row 1")) }
        assertTrue(button.isLongClickable)
        assertTrue(button.createAccessibilityNodeInfo().actionList.contains(AccessibilityNodeInfo.AccessibilityAction.ACTION_LONG_CLICK))
        assertTrue(button.performAccessibilityAction(AccessibilityNodeInfo.ACTION_LONG_CLICK, null))
        lay()
        settle()
        assertTrue(controller.cyl_isTabCardShowing)
        controller.cyl_dismissTabCard(animated = false)
        val more = controller.tabBar.cyl_moreButton!!
        assertTrue(more.isLongClickable)
        assertTrue(more.performAccessibilityAction(AccessibilityNodeInfo.ACTION_LONG_CLICK, null))
        lay()
        settle()
        assertTrue(controller.cyl_isTabCardShowing)
    }

    @Test
    fun aGestureHandlerAloneMakesATabLongClickableAndTheAppCanStillPlayHaptics() {
        val controller = start()
        val button = controller.tabBar.tabBarButtonArray[1]
        assertFalse(button.isLongClickable)
        controller.cyl_tabBarItemGestureHandler = { _, _, _, _ -> }
        assertTrue(button.isLongClickable)
        var inside: Boolean? = null
        controller.cyl_didLongPressControlBlock = { _, control -> inside = control.isHapticFeedbackEnabled }
        assertTrue("a haptic the app plays on the control is played", button.isHapticFeedbackEnabled)
        // [EN] What the framework finds when the listener returns, before it plays its own. [CN] 监听器返回后、框架播放触感前看到的状态。
        val info = ReflectionHelpers.getField<Any>(button, "mListenerInfo")
        assertTrue(ReflectionHelpers.getField<View.OnLongClickListener>(info, "mOnLongClickListener").onLongClick(button))
        assertEquals(true, inside)
        assertFalse("the framework plays none", button.isHapticFeedbackEnabled)
        button.isHapticFeedbackEnabled = true
        assertTrue(button.performLongClick())
        assertTrue("and the control has it again afterwards", button.isHapticFeedbackEnabled)
    }

    @Test
    fun aDraggedPagerWithPaddingComesToRestInItsPlace() {
        val controller = start()
        val pager = pager(controller)
        val pages = pager.getChildAt(0) as androidx.recyclerview.widget.RecyclerView
        pages.setPadding(30, 0, 30, 0)
        pages.clipToPadding = false
        settlePager()
        drag(pager, 320f, 100f, 100f, lift = false)
        openCard(controller)
        settlePager()
        assertEquals(ViewPager2.SCROLL_STATE_IDLE, pager.scrollState)
        assertEquals(0, pager.currentItem)
        assertEquals(30, pages.layoutManager!!.findViewByPosition(0)!!.left)
    }

    @Test
    fun aCardThatOpensUnderAHeldFingerEndsTheHighlight() {
        val controller = start()
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "Row 1")) }
        val field = CYLTabBarController::class.java.getDeclaredField("highlightedControl").apply { isAccessible = true }
        fun highlighted() = (field.get(controller) as java.lang.ref.WeakReference<*>?)?.get()
        val button = controller.tabBar.tabBarButtonArray[1]
        touch(button, MotionEvent.ACTION_DOWN)
        assertTrue("a finger highlights", highlighted() === button)
        idleFor(700)
        assertTrue(controller.cyl_isTabCardShowing)
        assertEquals(null, highlighted())
    }

    @Test
    fun aHeldCentreKeyOpensTheCard() {
        val controller = start()
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "Row 1")) }
        val button = controller.tabBar.tabBarButtonArray[1]
        // [EN] As the focused button receives the key. [CN] 即获得焦点的按钮收到按键时。
        button.onKeyDown(KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_DPAD_CENTER))
        idleFor(ViewConfiguration.getLongPressTimeout() + 100L)
        assertTrue(controller.cyl_isTabCardShowing)
        button.onKeyUp(KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent(KeyEvent.ACTION_UP, KeyEvent.KEYCODE_DPAD_CENTER))
        idle()
        assertEquals("the lift is no tap", 0, controller.selectedIndex)
    }

    @Test
    fun aLongPressFromAServiceDuringAHoldRunsOnce() {
        val controller = start()
        var runs = 0
        controller.cyl_didLongPressControlBlock = { _, _ -> runs++ }
        val button = controller.tabBar.tabBarButtonArray[1]
        assertTrue("a listener alone makes a long press", button.isLongClickable)
        touch(button, MotionEvent.ACTION_DOWN)
        idleFor(100)
        assertTrue(button.performAccessibilityAction(AccessibilityNodeInfo.ACTION_LONG_CLICK, null))
        idleFor(1000)
        touch(button, MotionEvent.ACTION_UP)
        assertEquals(1, runs)
    }

    @Test
    fun theClickAfterALongPressFromAServiceStillSelects() {
        val controller = start()
        controller.cyl_didLongPressControlBlock = { _, _ -> }
        val first = controller.tabBar.tabBarButtonArray[1]
        assertTrue(first.performAccessibilityAction(AccessibilityNodeInfo.ACTION_LONG_CLICK, null))
        assertTrue(first.performAccessibilityAction(AccessibilityNodeInfo.ACTION_CLICK, null))
        idle()
        assertEquals("a service's click", 1, controller.selectedIndex)
        controller.selectedIndex = 0
        assertTrue(first.performAccessibilityAction(AccessibilityNodeInfo.ACTION_LONG_CLICK, null))
        touch(first, MotionEvent.ACTION_DOWN)
        touch(first, MotionEvent.ACTION_UP)
        idle()
        assertEquals("a finger's tap", 1, controller.selectedIndex)
    }
}
