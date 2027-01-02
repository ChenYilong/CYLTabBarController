package com.cyl.tabbar

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import androidx.viewpager2.widget.ViewPager2
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.util.ReflectionHelpers

/**
 * [EN] What follows a tab or the plus button through a change: a disabled tab in the lists of "More", the pages of a ViewPager2 through a
 *      reorder, the sheet's insets, a badge style, the plus button through skins, and what an app compiled earlier needs.
 * [CN] 在变化中跟随 Tab 或 PlusButton 的内容：「更多」各列表中的禁用 Tab、重排时 ViewPager2 的页面、面板的内边距、角标样式、换肤时的
 *      PlusButton，以及此前编译的 App 所需的内容。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w360dp-h800dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabStateFollowsTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()
    private lateinit var activity: FragmentActivity
    private var built: CYLPlusSymmetrySupport.Built? = null
    private var plusContext: String? = null
    private val calls = mutableListOf<String>()

    @After
    fun tearDown() {
        built?.close()
        plusContext?.let { CYLPlusButton.removePlusButtonForTabBarContext(it) }
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    private fun newActivity() {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
    }

    private fun lay() {
        idle()
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 360, 800)
    }

    private fun start(n: Int = 6, symmetric: Boolean = true, style: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default): CYLTabBarController {
        newActivity()
        val result = CYLPlusSymmetrySupport.build(activity, n, plusPage = false, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(style = style))
        built = result
        lay()
        idleFor(1000)
        result.controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_shouldPerformCustomActionForViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean {
                calls.add("custom")
                return false
            }
            override fun tabBarController_shouldSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean {
                calls.add("should")
                return true
            }
            override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController) { calls.add("did") }
        }
        return result.controller
    }

    private fun all(view: View): List<View> =
        listOf(view) + ((view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { all(group.getChildAt(it)) } }.orEmpty())

    private fun row(root: View, title: String): View = all(root).first { it.contentDescription?.toString()?.substringBefore(",") == title }

    private fun openSheet(controller: CYLTabBarController): ViewGroup {
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        lay()
        return controller.cyl_moreSheet.layerView as ViewGroup
    }

    private fun assertDimmedAndNotEnabled(row: View) {
        assertTrue("dimmed", row.alpha < 1f)
        assertFalse("read as not enabled", row.createAccessibilityNodeInfo().isEnabled)
    }

    // MARK: - A disabled tab in the lists of "More" 「更多」各列表中的禁用 Tab

    @Test
    fun aDisabledRowOfTheSheetIsDimmedDoesNothingAndStillMoves() {
        val controller = start()
        controller.tabBarItems[4].isEnabled = false
        val layer = openSheet(controller)
        val disabled = row(layer, "Tab4")
        assertDimmedAndNotEnabled(disabled)
        disabled.performClick()
        lay()
        assertTrue("the sheet stays", controller.cyl_moreSheet.isShowing)
        assertEquals(0, controller.selectedIndex)
        assertTrue(calls.isEmpty())
        assertTrue(disabled.performAccessibilityAction(R.id.cyl_more_sheet_move_down, null))
        lay()
        controller.cyl_moreSheet.dismiss()
        lay()
        assertEquals("tab4", controller.cyl_tabBarItemIdentifiers[5])
        assertFalse("the new button takes the state", controller.tabBar.tabBarButtonArray[5].isEnabled)
        controller.selectedIndex = 5
        assertEquals("code can still select it", 5, controller.selectedIndex)
    }

    @Test
    fun aTabDisabledWhileTheSheetShowsItIsRefusedBeforeAnyQuestion() {
        val controller = start()
        var logins = 0
        controller.cyl_loginHandler = { _, _, _ -> logins++ }
        controller.cyl_loginRequiredBlock = { _, page -> page === controller.viewControllers[4] }
        controller.cyl_loggedIn = false
        val layer = openSheet(controller)
        controller.tabBarItems[4].isEnabled = false
        row(layer, "Tab4").performClick()
        lay()
        assertEquals(0, controller.selectedIndex)
        assertEquals(0, logins)
        assertTrue(calls.toString(), calls.isEmpty())
    }

    @Test
    fun aDisabledRowOfTheCardOfMoreIsDimmedAndDoesNothing() {
        val controller = start()
        controller.tabBarItems[4].isEnabled = false
        controller.cyl_moreButtonLongPressed(controller.tabBar.cyl_moreButton!!)
        lay()
        settle()
        val disabled = cardRows(controller).first { it.contentDescription?.toString() == "Tab4" }
        assertDimmedAndNotEnabled(disabled)
        disabled.performClick()
        settle()
        assertTrue(controller.cyl_isTabCardShowing)
        assertEquals(0, controller.selectedIndex)
        assertTrue(calls.isEmpty())
    }

    @Test
    fun aDisabledRowOfTheListOfMoreIsDimmedAndDoesNothing() {
        val controller = start(8, symmetric = false)
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        lay()
        calls.clear()
        val list = controller.cyl_moreViewController.requireView()
        assertEquals("enabled rows are not dimmed", 1f, row(list, "Tab6").alpha, 0f)
        controller.tabBarItems[6].isEnabled = false
        lay()
        val disabled = row(list, "Tab6")
        assertDimmedAndNotEnabled(disabled)
        disabled.performClick()
        lay()
        assertEquals(0, controller.selectedIndex)
        assertTrue(calls.toString(), calls.isEmpty())
    }

    @Test
    fun aSwipeOnATabPassesOverADisabledTab() {
        val controller = start(4, symmetric = false)
        controller.selectedIndex = 1
        controller.tabBarItems[2].isEnabled = false
        assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
        lay()
        assertEquals(3, controller.selectedIndex)
        listOf(0, 1, 2).forEach { controller.tabBarItems[it].isEnabled = false }
        assertFalse(controller.cyl_switchToAdjacentTabWithStep(-1, false))
        assertEquals(3, controller.selectedIndex)
    }

    @Test
    fun aDisabledTabStaysDisabledWithItsPageThroughARebuild() {
        val controller = start(4, symmetric = false)
        controller.tabBarItems[2].isEnabled = false
        controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "New"))
        lay()
        assertEquals(listOf(true, true, false, true), controller.tabBarItems.map { it.isEnabled })
        assertFalse(controller.tabBar.tabBarButtonArray[2].isEnabled)
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
            override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController): List<Map<String, Any?>> =
                List(4) { mapOf(CYLConstants.CYLTabBarItemTitle to "Skin$it") }
        })
        lay()
        assertEquals(listOf(true, true, false, true), controller.tabBarItems.map { it.isEnabled })
        val pages = List(4) { CYLPlusSymmetrySupport.Page() }
        controller.setViewControllers(pages, attributes("A", "B", "C", "D"))
        lay()
        assertEquals("other pages are enabled", List(4) { true }, controller.tabBarItems.map { it.isEnabled })
    }

    @Test
    fun aRowOfAClosedSheetMovesAndReportsNothing() {
        val controller = start()
        var reports = 0
        controller.cyl_didReorderTabsBlock = { _, _ -> reports++ }
        val row = row(openSheet(controller), "Tab4")
        controller.cyl_moreSheet.dismiss()
        row.performAccessibilityAction(R.id.cyl_more_sheet_move_down, null)
        lay()
        assertEquals(0, reports)
    }

    @Test
    fun aBadgeStyleMovedToAViewKeepsWhatThatViewSetItself() {
        newActivity()
        val old = View(activity)
        val new = View(activity)
        old.cylBadgeState.backgroundColor = Color.GREEN
        old.cylBadgeState.textColor = Color.BLACK
        new.cylBadgeState.backgroundColor = Color.BLUE
        old.cylMoveBadgeTo(new)
        assertEquals(Color.BLUE, new.cylBadgeState.backgroundColor)
        assertEquals(Color.BLACK, new.cylBadgeState.textColor)
    }

    @Test
    fun theGlassBubbleGoesBackFromATabThatRefuses() {
        val controller = start(4, symmetric = false, style = CYLEnums.CYLTabBarStyleType.LiquidGlass)
        controller.tabBarItems[2].isEnabled = false
        lay()
        val bar = controller.tabBar
        fun center(index: Int) = bar.tabBarButtonArray[index].let { it.left + it.width / 2f }
        fun send(action: Int, x: Float) = touch(bar, action, x, bar.tabBarButtonArray[0].let { it.top + it.height / 2f })
        // [EN] The bubble has a frame once it was drawn. [CN] 气泡绘制后才有框。
        bar.draw(android.graphics.Canvas(android.graphics.Bitmap.createBitmap(bar.width, bar.height, android.graphics.Bitmap.Config.ARGB_8888)))
        val spring = ReflectionHelpers.getField<Any>(bar.styleRenderer, "position")
        // [EN] The first move only starts the drag; the bubble then follows the finger by three slots, past the plus button's. [CN] 第一次移动只开始拖动；之后气泡随手指移动三个槽位，越过 PlusButton 的槽位。
        val tab = center(1) - center(0)
        val start = center(0) + tab / 2
        send(android.view.MotionEvent.ACTION_DOWN, center(0))
        send(android.view.MotionEvent.ACTION_MOVE, start)
        send(android.view.MotionEvent.ACTION_MOVE, start + 3 * tab)
        assertEquals("the bubble is over the disabled tab", 3f, ReflectionHelpers.getField<Float>(spring, "target"), 0.2f)
        send(android.view.MotionEvent.ACTION_UP, start + 3 * tab)
        lay()
        assertEquals(0, controller.selectedIndex)
        assertEquals(0f, ReflectionHelpers.getField<Float>(spring, "target"), 0f)
    }

    // MARK: - A ViewPager2 through a reorder 重排时的 ViewPager2

    class Counted : Fragment() {
        var changes = 0
        override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View = FrameLayout(inflater.context)
        override fun onResume() { super.onResume(); changes++ }
        override fun onPause() { super.onPause(); changes++ }
    }

    private class Pager(val controller: CYLTabBarController, val pager: ViewPager2, val pages: List<Counted>) {
        val scrolls = ArrayList<Int>()
    }

    private fun pager(): Pager {
        newActivity()
        val context = "pager-state"
        plusContext = context
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
        val pages = List(6) { Counted() }
        val controller = CYLTabBarController(activity, pages, attributes("A", "B", "C", "D", "E", "F"), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        val pager = ViewPager2(activity)
        controller.cyl_setupWithViewPager2(pager)
        lay()
        controller.selectedIndex = 1
        repeat(4) { lay(); idleFor(500) }
        assertEquals(1, pager.currentItem)
        val result = Pager(controller, pager, pages)
        pager.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
            override fun onPageScrolled(position: Int, positionOffset: Float, positionOffsetPixels: Int) {
                if (positionOffset > 0f) result.scrolls.add(position)
            }
        })
        pages.forEach { it.changes = 0 }
        return result
    }

    private fun settlePager() = repeat(6) { lay(); idleFor(500) }

    private fun assertMovedInPlace(state: Pager, at: Int) {
        settlePager()
        assertEquals(at, state.controller.selectedIndex)
        assertEquals(at, state.pager.currentItem)
        assertEquals("no page resumed or paused", List(6) { 0 }, state.pages.map { it.changes })
        assertEquals("no page scrolled by", emptyList<Int>(), state.scrolls)
    }

    @Test
    fun aReorderAndAResetMoveThePagerWithoutShowingAnotherPage() {
        val state = pager()
        state.controller.cyl_didMoveTabs(listOf("a", "b", "c", "d", "e", "f"), listOf("a", "c", "d", "e", "b", "f"), listOf("a", "b", "c", "d", "e", "f"))
        state.controller.cyl_applyTabOrder(listOf("a", "c", "d", "e", "b", "f"))
        assertMovedInPlace(state, 4)
        state.controller.cyl_resetTabOrder()
        assertMovedInPlace(state, 1)
    }

    @Test
    fun aNewSetOfTheSameTabsOnAReorderedBarMovesThePagerInPlace() {
        val state = pager()
        state.controller.cyl_didMoveTabs(listOf("a", "b", "c", "d", "e", "f"), listOf("a", "c", "d", "e", "b", "f"), listOf("a", "b", "c", "d", "e", "f"))
        state.controller.cyl_applyTabOrder(listOf("a", "c", "d", "e", "b", "f"))
        assertMovedInPlace(state, 4)
        // [EN] A repeated identifier ends the reordering: the same pages come back in the app's order. [CN] 重复的标识结束排序：相同页面回到 App 的顺序。
        state.controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemIdentifier to "c"))
        assertMovedInPlace(state, 1)
    }

    @Test
    fun aTabChosenRightAfterAMoveIsTheOneThePagerShows() {
        val state = pager()
        state.controller.selectedIndex = 0
        settlePager()
        val order = listOf("a", "b", "e", "c", "d", "f")
        state.controller.cyl_didMoveTabs(listOf("a", "b", "c", "d", "e", "f"), order, listOf("a", "b", "c", "d", "e", "f"))
        state.controller.cyl_applyTabOrder(order)
        state.controller.selectedIndex = 2
        settlePager()
        assertEquals(2, state.controller.selectedIndex)
        assertEquals(2, state.pager.currentItem)
    }

    // [EN] The order changes while the pager still runs to the chosen tab. [CN] 翻页控件仍在滚向所选 Tab 时顺序改变。
    private fun chosenThenMoved(chosen: Int, order: List<String>, first: (CYLTabBarController) -> Unit = {}) {
        val state = pager()
        state.controller.selectedIndex = 0
        settlePager()
        state.controller.selectedIndex = chosen
        first(state.controller)
        val page = state.controller.selectedViewController as Counted
        state.controller.cyl_didMoveTabs(listOf("a", "b", "c", "d", "e", "f"), order, listOf("a", "b", "c", "d", "e", "f"))
        state.controller.cyl_applyTabOrder(order)
        settlePager()
        assertRestsOn(state, page)
    }

    // MARK: - A fake drag of the app before a jump 跳转前 App 的模拟拖动

    // [EN] A drag the app holds still, so that ending it flings nowhere. [CN] App 停住不动的拖动，结束时不会抛滑。
    private fun slowDrag(pager: ViewPager2) {
        assertTrue(pager.beginFakeDrag())
        repeat(10) { idleFor(16); pager.fakeDragBy(-5f) }
        repeat(10) { idleFor(50); pager.fakeDragBy(0f) }
    }

    // [EN] Dragged on `from`, changed, at rest; then the neighbour the jump must not have aimed at is tapped. [CN] 在 `from` 上拖动、修改、停稳；再点击跳转不应指向的相邻 Tab。
    private fun draggedThenChanged(from: Int, neighbour: Int, change: (Pager) -> Unit) {
        val state = pager()
        state.controller.selectedIndex = from
        settlePager()
        slowDrag(state.pager)
        change(state)
        settlePager()
        assertRestsOn(state, state.controller.selectedViewController as Counted)
        state.controller.tabBar.tabBarButtonArray[neighbour].performClick()
        settlePager()
        assertEquals(neighbour, state.controller.selectedIndex)
        assertRestsOn(state, state.controller.selectedViewController as Counted)
    }

    private fun move(state: Pager, order: List<String>) {
        state.controller.cyl_didMoveTabs(listOf("a", "b", "c", "d", "e", "f"), order, listOf("a", "b", "c", "d", "e", "f"))
        state.controller.cyl_applyTabOrder(order)
    }

    @Test
    fun aMoveDuringAFakeDragLeavesTheNeighbourTabToBeChosen() = draggedThenChanged(1, 5) { move(it, listOf("a", "c", "d", "e", "b", "f")) }

    @Test
    fun aTabUpdatedAndAnotherChosenDuringAFakeDragLeaveTheNeighbourTabToBeChosen() = draggedThenChanged(1, 4) {
        it.controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "Z"))
        it.controller.selectedIndex = 3
    }

    @Test
    fun aMoveOntoThePageBeforeTheDraggedOneLeavesThatTabToBeChosen() = draggedThenChanged(4, 4) { move(it, listOf("a", "b", "c", "e", "d", "f")) }

    @Test
    fun aMoveToTheLastPageDuringAFakeDragLeavesTheNeighbourTabToBeChosen() = draggedThenChanged(1, 4) { move(it, listOf("a", "c", "d", "e", "f", "b")) }

    @Test
    fun aMoveRightAfterTheAppEndsItsFakeDragLeavesTheNeighbourTabToBeChosen() = draggedThenChanged(1, 5) {
        it.pager.endFakeDrag()
        move(it, listOf("a", "c", "d", "e", "b", "f"))
    }

    private fun assertRestsOn(state: Pager, page: Counted) {
        assertEquals(ViewPager2.SCROLL_STATE_IDLE, state.pager.scrollState)
        assertEquals(page, state.controller.selectedViewController)
        assertEquals(state.controller.selectedIndex, state.pager.currentItem)
        assertEquals(listOf(page), state.pages.filter { it.isResumed })
        assertEquals(0, (page.requireView().parent as View).left)
    }

    @Test
    fun aMoveDuringAShortScrollToATabEndsOnItsResumedPage() = chosenThenMoved(2, listOf("a", "b", "e", "c", "d", "f"))

    @Test
    fun aMoveDuringALongScrollToATabEndsOnItsResumedPage() = chosenThenMoved(5, listOf("a", "f", "b", "c", "d", "e"))

    @Test
    fun aTabUpdatedAndAnotherChosenDuringAScrollEndsOnItsResumedPage() {
        val state = pager()
        state.controller.selectedIndex = 0
        settlePager()
        state.controller.selectedIndex = 2
        state.controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "A"))
        state.controller.selectedIndex = 3
        val page = state.controller.selectedViewController as Counted
        settlePager()
        assertRestsOn(state, page)
    }

    // [EN] With the pages' parent GONE nothing is laid out, but posted work still runs. [CN] 页面父视图为 GONE 时不做布局，但投递的任务仍会执行。
    @Test
    fun aMoveWhileThePagerIsNotLaidOutEndsOnTheChosenPage() {
        val state = pager()
        val all = listOf("a", "b", "c", "d", "e", "f")
        val order = listOf("a", "c", "b", "d", "e", "f")
        state.controller.cyl_didMoveTabs(all, order, all)
        state.controller.cyl_applyTabOrder(order)
        state.controller.selectedIndex = 0
        settlePager()
        state.controller.pagesContainer.visibility = View.GONE
        state.controller.selectedIndex = 1
        val page = state.controller.selectedViewController as Counted
        state.controller.cyl_resetTabOrder()
        settlePager()
        state.controller.pagesContainer.visibility = View.VISIBLE
        settlePager()
        assertRestsOn(state, page)
    }

    @Test
    fun noPageSlidesAcrossTheSelectedOneOnAMove() {
        val state = pager()
        val order = listOf("a", "c", "d", "e", "b", "f")
        state.controller.cyl_didMoveTabs(listOf("a", "b", "c", "d", "e", "f"), order, listOf("a", "b", "c", "d", "e", "f"))
        state.controller.cyl_applyTabOrder(order)
        // [EN] Laid out without running what the layout posts: a slide would still be at its start. [CN] 只布局而不执行布局投递的任务：滑动仍停在起点。
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 360, 800)
        val pages = state.pager.getChildAt(0) as ViewGroup
        assertEquals(List(pages.childCount) { 0f }, (0 until pages.childCount).map { pages.getChildAt(it).translationX })
        lay()
        assertTrue("the animator is back", (pages as androidx.recyclerview.widget.RecyclerView).itemAnimator != null)
    }

    @Test
    fun aPagerBouncesBackFromADisabledTab() {
        val state = pager()
        state.controller.tabBarItems[2].isEnabled = false
        state.pager.setCurrentItem(2, false)
        settlePager()
        assertEquals(1, state.controller.selectedIndex)
        assertEquals(1, state.pager.currentItem)
    }

    // MARK: - The sheet's insets 面板的内边距

    private fun insets(top: Int, bottom: Int) = WindowInsetsCompat.Builder()
        .setInsets(WindowInsetsCompat.Type.statusBars(), Insets.of(0, top, 0, 0))
        .setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, bottom))
        .build()

    @Test
    fun laterInsetsWithoutTheNavigationBarDoNotTakeTheSheetsBottomRoom() {
        val controller = start()
        // [EN] What the root of the window reports, which Robolectric leaves empty. [CN] 窗口根报告的内边距（Robolectric 中默认为空）。
        val root = ReflectionHelpers.callInstanceMethod<Any>(activity.window.decorView, "getViewRootImpl")
        ReflectionHelpers.setField(root, "mLastWindowInsets", insets(24, 48).toWindowInsets())
        assertEquals(48, ViewCompat.getRootWindowInsets(activity.window.decorView)!!.getInsets(WindowInsetsCompat.Type.systemBars()).bottom)
        val layer = openSheet(controller)
        val panel = layer.getChildAt(1)
        assertEquals(48, panel.paddingBottom)
        ViewCompat.dispatchApplyWindowInsets(layer, insets(24, 0))
        assertEquals(48, panel.paddingBottom)
    }

    // MARK: - A badge style 角标样式

    @Test
    fun aBadgeStyleSetOnATabFollowsItWhenNoBadgeShows() {
        val controller = start()
        val button = controller.tabBar.tabBarButtonArray[1]
        button.cylBadgeState.backgroundColor = Color.GREEN
        button.cylShowBadgeValue("1", CYLEnums.CYLBadgeAnimationType.None)
        button.cylClearBadge()
        controller.cyl_applyTabOrder(listOf("tab0", "tab2", "tab1", "tab3", "tab4", "tab5").also {
            assertEquals("tab1", controller.cyl_tabBarItemIdentifiers[1])
        })
        lay()
        assertEquals("tab1", controller.cyl_tabBarItemIdentifiers[2])
        assertEquals(Color.GREEN, controller.tabBar.tabBarButtonArray[2].cylBadgeState.backgroundColor)
    }

    @Test
    fun aShownBadgeAndTheButtonsBadgeAttributesBothFollowTheTab() {
        val controller = start()
        val button = controller.tabBar.tabBarButtonArray[1]
        val style = mapOf<String, Any?>(CYLBadgeAttributeKey.COLOR to "#00FF00")
        button.badgeAttributes = style
        button.cylShowBadgeValue("7", CYLEnums.CYLBadgeAnimationType.None)
        controller.cyl_applyTabOrder(listOf("tab0", "tab2", "tab1", "tab3", "tab4", "tab5"))
        lay()
        val moved = controller.tabBar.tabBarButtonArray[2]
        assertEquals(style, moved.badgeAttributes)
        assertEquals("7", moved.cylBadgeState.value)
    }

    // MARK: - The plus button through skins and alignment 换肤与对齐时的 PlusButton

    private class Plus(private val context: String, private val page: Fragment?, private val normal: ColorDrawable, private val selected: ColorDrawable) : CYLPlusButtonSubclassing {
        override fun plusButton(context: Context) = CYLPlusButton(context).apply {
            setTitle("Plus")
            setImageDrawable(normal)
            setSelectedImageDrawable(selected)
        }
        override fun plusChildViewController() = page
        override fun tabBarContext() = this.context
        override fun alignsTitleWithTabBarItemTitles() = true
    }

    private fun plusBar(tabs: List<Map<String, Any?>>): CYLTabBarController {
        newActivity()
        val context = "plus-state"
        plusContext = context
        CYLPlusButton.registerPlusButton(Plus(context, CYLPlusSymmetrySupport.Page(), ColorDrawable(Color.RED), ColorDrawable(Color.BLUE)))
        val controller = CYLTabBarController(activity, tabs.map { CYLPlusSymmetrySupport.Page() }, tabs, CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        lay()
        return controller
    }

    private fun skin(vararg values: Pair<String, Any?>) = object : CYLTabBarTheme {
        override fun cyl_plusButtonAttributesForTabBarController(tabBarController: CYLTabBarController): Map<String, Any?> = mapOf(*values)
    }

    @Test
    fun thePlusButtonGetsItsOwnPartsBackWhenTheNextSkinDoesNotGiveThem() {
        val controller = plusBar(attributes("A", "B"))
        val plus = controller.tabBar.plusButton!!
        plus.plusChildViewControllerButtonClicked()
        lay()
        assertTrue(plus.isSelected)
        val own = plus.currentImage
        val ownNormal = plus.cyl_normalImage
        controller.cyl_applyTabBarTheme(skin(CYLConstants.CYLTabBarItemTitle to "Skin",
            CYLConstants.CYLTabBarItemImage to "android:drawable/ic_delete", CYLConstants.CYLTabBarItemSelectedImage to "android:drawable/ic_input_add"))
        assertEquals("Skin", plus.cyl_title)
        assertTrue(own !== plus.currentImage)
        controller.cyl_applyTabBarTheme(skin(CYLConstants.CYLTabBarItemImage to "android:drawable/ic_delete"))
        assertEquals("Plus", plus.cyl_title)
        assertSame("the selected image is its own again", own, plus.currentImage)
        controller.cyl_applyTabBarTheme(null)
        assertSame(ownNormal, plus.cyl_normalImage)
        controller.cyl_applyTabBarTheme(skin(CYLConstants.CYLTabBarItemSelectedImage to "android:drawable/ic_input_add",
            CYLConstants.CYLTabBarItemTitle to "Skin"))
        val apps = ColorDrawable(Color.GREEN)
        plus.setSelectedImageDrawable(apps)
        plus.setTitle("App")
        controller.cyl_applyTabBarTheme(null)
        assertSame("what the app set since stays", apps, plus.currentImage)
        assertEquals("App", plus.cyl_title)
    }

    @Test
    fun thePlusTitleIsNotAlignedToATabFoldedUnderMore() {
        val tabs: List<Map<String, Any?>> = listOf(mapOf(CYLConstants.CYLTabBarItemImage to ColorDrawable(Color.GRAY), CYLConstants.CYLTabBarItemIdentifier to "a")) +
            attributes("B", "C")
        val controller = plusBar(tabs)
        val bar = controller.tabBar
        val more = bar.cyl_moreButton!!
        val plus = bar.plusButton!!
        val moreLine = more.top + (more.titleLabel.top + more.titleLabel.bottom) / 2
        val plusLine = plus.top + (plus.titleLabel.top + plus.titleLabel.bottom) / 2
        assertTrue("the title is on the line of \"More\": $plusLine / $moreLine", kotlin.math.abs(plusLine - moreLine) <= 2)
    }

    // MARK: - A renamed duplicate 重命名的重复标识

    @Test
    fun aRenamedTabThatGetsItsOwnIdentifierCanBeReorderedAgain() {
        newActivity()
        val context = "renamed-state"
        plusContext = context
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
        val names = listOf("A", "B", "C", "D", "B", "F")
        val normalized = CYLTabBarConfiguration.cyl_normalizedConfiguration(
            mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to names.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it) }),
        )
        @Suppress("UNCHECKED_CAST")
        val items = normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as List<Map<String, Any?>>
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit()
            .putString("cyl.tabOrder.CYLTabBarController", """["A","own","B","C","D","F"]""").commit()
        val controller = CYLTabBarController(activity, names.map { CYLPlusSymmetrySupport.Page() }, items, CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        lay()
        assertEquals("a renamed duplicate does not count", listOf("A", "B", "C", "D", "B-2", "F"), controller.cyl_tabBarItemIdentifiers)
        controller.updateTabBarItemAtIndex(4, mapOf(CYLConstants.CYLTabBarItemIdentifier to "own"))
        lay()
        assertEquals(listOf("A", "own", "B", "C", "D", "F"), controller.cyl_tabBarItemIdentifiers)
    }

    // MARK: - What a class compiled against the earlier release calls 针对上一版本编译的类所调用的内容

    @Test
    fun theDefaultImplsOfTheInterfacesStay() {
        Class.forName("com.cyl.tabbar.CYLTabBarControllerDelegate\$DefaultImpls")
        Class.forName("com.cyl.tabbar.CYLPlusButtonSubclassing\$DefaultImpls")
    }
}
