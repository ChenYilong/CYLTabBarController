package com.cyl.tabbar

import android.os.Bundle
import android.os.SystemClock
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import androidx.viewpager2.widget.ViewPager2
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

// [EN] A page that draws nothing. [CN] 不绘制任何内容的页面。
class CYLTestHeadlessPage : Fragment()

// [EN] A page whose content scrolls sideways. [CN] 内容可横向滚动的页面。
class CYLTestRowPage : Fragment() {
    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        HorizontalScrollView(inflater.context).apply { addView(FrameLayout(context).apply { minimumWidth = 5000 }) }
}

/**
 * [EN] Swiping to another tab (docs/Tab-Bar-Scroll.md, Part 2). The rule ids are the document's.
 * [CN] 滑动切换 Tab（docs/Tab-Bar-Scroll.md 第 2 部分）。规则编号即该文档中的编号。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarSwipeTest : CYLRobolectricTestCase() {
    private fun event(view: View, start: Long, at: Long, action: Int, x: Float, y: Float = 100f) {
        view.dispatchTouchEvent(MotionEvent.obtain(start, start + at, action, x, y, 0))
    }

    // [EN] A drag from `from` to `to`, both as parts of the width. [CN] 从 `from` 拖到 `to`，均为宽度的比例。
    private fun drag(controller: CYLTabBarController, from: Float, to: Float, duration: Long = 600, end: Int = MotionEvent.ACTION_UP, y: Float = 100f) {
        val view = controller.pagesContainer
        val width = view.width.toFloat()
        val start = SystemClock.uptimeMillis()
        event(view, start, 0, MotionEvent.ACTION_DOWN, width * from, y)
        for (step in 1..8) event(view, start, step * duration / 8, MotionEvent.ACTION_MOVE, width * (from + (to - from) * step / 8), y)
        event(view, start, duration, end, width * to, y)
        settle()
    }

    private fun next(controller: CYLTabBarController) = drag(controller, 0.9f, 0.1f)
    private fun previous(controller: CYLTabBarController) = drag(controller, 0.1f, 0.9f)

    private class Heard : CYLTabBarControllerDelegate {
        val told = ArrayList<String>()
        var asked = 0
        var loginAsked = 0
        var refused: Set<Int> = emptySet()
        var login: Set<Int> = emptySet()
        var custom: Set<Int> = emptySet()
        var succeeds = true
        var onLogin: (CYLTabBarController) -> Unit = {}
        override fun tabBarController_shouldSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment): Boolean {
            asked++
            return tabBarController.viewControllers.indexOf(viewController) !in refused
        }
        override fun tabBarController_requiresLoginToSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment) =
            tabBarController.viewControllers.indexOf(viewController) in login
        override fun tabBarController_presentLoginForViewController(tabBarController: CYLTabBarController, viewController: Fragment, completion: (Boolean) -> Unit) {
            loginAsked++
            onLogin(tabBarController)
            completion(succeeds)
        }
        override fun tabBarController_shouldPerformCustomActionForViewController(tabBarController: CYLTabBarController, viewController: Fragment) =
            tabBarController.viewControllers.indexOf(viewController) in custom
        override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment) {
            told += "page${tabBarController.viewControllers.indexOf(viewController)}"
        }
        override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { told += "control" }
    }

    private fun swiping(activity: FragmentActivity, vararg titles: String): Pair<CYLTabBarController, Heard> {
        val controller = controllerWith(activity, *titles)
        val heard = Heard()
        controller.delegate = heard
        controller.cyl_swipeToSwitchTabEnabled = true
        return controller to heard
    }

    @Test
    fun theSwitchSwipesThePagesAndTellsAsATapP7() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B", "C")
        next(controller)
        assertEquals(1, controller.selectedIndex)
        assertEquals(listOf("page1", "control"), heard.told)
        previous(controller)
        assertEquals(0, controller.selectedIndex)
        previous(controller)
        assertEquals("P5: the start stands still", 0, controller.selectedIndex)
        controller.selectedIndex = 2
        next(controller)
        assertEquals("P5: and the end", 2, controller.selectedIndex)
    }

    @Test
    fun eitherSwitchTurnsThePageSwipeOn() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B", "C")
        next(controller)
        assertEquals("off by default", 0, controller.selectedIndex)
        controller.cyl_swipesBetweenPages = true
        next(controller)
        assertEquals(1, controller.selectedIndex)
        controller.cyl_swipesBetweenPages = false
        next(controller)
        assertEquals(1, controller.selectedIndex)
        controller.cyl_swipeToSwitchTabEnabled = true
        next(controller)
        assertEquals(2, controller.selectedIndex)
    }

    @Test
    fun theConfigurationKeyTurnsThePageSwipeOn() = withActivity { activity ->
        val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to listOf(CYLTestPage(), CYLTestPage()),
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes("A", "B"),
            CYLConstants.CYLTabBarControllerSwipeToSwitchTab to true,
        ))
        activity.setContentView(controller.view)
        idle()
        next(controller)
        assertEquals(1, controller.selectedIndex)
    }

    @Test
    fun aFlickOnTheBarSwitchesNothingInAnyStyleP0() {
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign)) withActivity { activity ->
            val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage(), CYLTestPage()), attributes("A", "B", "C"), style, null)
            activity.setContentView(controller.view)
            idle()
            controller.cyl_swipeToSwitchTabEnabled = true
            controller.cyl_swipesBetweenPages = true
            val gestures = ArrayList<CYLEnums.CYLTabBarItemGesture>()
            controller.cyl_tabBarItemGestureHandler = { _, gesture, _, _ -> gestures += gesture }
            val button = controller.tabBar.tabBarButtonArray[0]
            val start = SystemClock.uptimeMillis()
            val y = button.height / 2f
            event(button, start, 0, MotionEvent.ACTION_DOWN, button.width - 1f, y)
            event(button, start, 40, MotionEvent.ACTION_MOVE, -200f, y)
            event(button, start, 80, MotionEvent.ACTION_UP, -200f, y)
            settle()
            assertEquals("$style", 0, controller.selectedIndex)
            assertEquals("$style: the gesture is still reported", listOf(CYLEnums.CYLTabBarItemGesture.SwipeLeft), gestures)
        }
    }

    @Test
    fun tabsThatCannotBeSelectedArePassedOverP4() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B", "C", "D", "E")
        controller.tabBarItems[1].isEnabled = false
        heard.refused = setOf(2)
        heard.custom = setOf(3)
        next(controller)
        assertEquals(4, controller.selectedIndex)
    }

    @Test
    fun aPlaceholderIsPassedOverP4() = withActivity { activity ->
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTabBarPagePlaceholder(), CYLTestPage()), attributes("A", "B", "C"))
        activity.setContentView(controller.view)
        idle()
        controller.cyl_swipeToSwitchTabEnabled = true
        next(controller)
        assertEquals(2, controller.selectedIndex)
    }

    @Test
    fun theAppIsAskedOnceForATabInOneSwipe() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B", "C")
        heard.refused = setOf(1, 2)
        drag(controller, 0.9f, 0.1f)
        assertEquals("two tabs, many moves", 2, heard.asked)
        drag(controller, 0.9f, 0.1f)
        assertEquals("the next swipe asks again", 4, heard.asked)
        heard.refused = emptySet()
        heard.asked = 0
        next(controller)
        assertEquals(1, controller.selectedIndex)
        assertEquals(1, heard.asked)
    }

    @Test
    fun aLoginIsAskedAtTheLiftAndThePagesStayP6() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B", "C")
        heard.login = setOf(1)
        heard.succeeds = false
        val view = controller.pagesContainer
        val width = view.width.toFloat()
        val start = SystemClock.uptimeMillis()
        event(view, start, 0, MotionEvent.ACTION_DOWN, width * 0.9f)
        for (step in 1..8) event(view, start, step * 60L, MotionEvent.ACTION_MOVE, width * (0.9f - 0.1f * step))
        assertEquals("nothing is asked before the lift", 0, heard.loginAsked)
        assertEquals("the page does not move", 0f, controller.viewControllers[0].requireView().translationX)
        event(view, start, 540, MotionEvent.ACTION_UP, width * 0.1f)
        settle()
        assertEquals(1, heard.loginAsked)
        assertEquals("a refused login leaves the tab", 0, controller.selectedIndex)
        assertEquals(emptyList<String>(), heard.told)
        heard.succeeds = true
        next(controller)
        assertEquals("the search ended at the login tab", 1, controller.selectedIndex)
        assertEquals(listOf("page1", "control"), heard.told)
    }

    @Test
    fun aShortOrCancelledDragAsksNoLoginP6() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B")
        heard.login = setOf(1)
        drag(controller, 0.9f, 0.7f)
        drag(controller, 0.9f, 0.1f, end = MotionEvent.ACTION_CANCEL)
        assertEquals(0, heard.loginAsked)
        assertEquals(0, controller.selectedIndex)
        drag(controller, 0.9f, 0.7f, duration = 40)
        assertEquals("a fling is a real swipe", 1, heard.loginAsked)
    }

    @Test
    fun aDisabledLoginTabIsPassedOverBeforeTheLoginP6() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B", "C")
        heard.login = setOf(1)
        controller.tabBarItems[1].isEnabled = false
        next(controller)
        assertEquals(2, controller.selectedIndex)
        assertEquals(0, heard.loginAsked)
    }

    @Test
    fun rightToLeftThePageSwipeIsMirroredP7() = withActivity { activity ->
        val (controller, _) = swiping(activity, "A", "B", "C")
        activity.applicationInfo.flags = activity.applicationInfo.flags or android.content.pm.ApplicationInfo.FLAG_SUPPORTS_RTL
        controller.tabBar.layoutDirection = View.LAYOUT_DIRECTION_RTL
        settle()
        assertTrue(controller.tabBar.cyl_isRightToLeftLayout)
        next(controller)
        assertEquals("a swipe to the left goes back", 0, controller.selectedIndex)
        previous(controller)
        assertEquals(1, controller.selectedIndex)
    }

    @Test
    fun aRowInAPageKeepsTheDragP8() = withActivity { activity ->
        val controller = CYLTabBarController(activity, listOf(CYLTestRowPage(), CYLTestPage()), attributes("A", "B"))
        activity.setContentView(controller.view)
        idle()
        controller.cyl_swipeToSwitchTabEnabled = true
        next(controller)
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun aStepFollowsTheRulesOfASwipe() = withActivity { activity ->
        val (controller, heard) = swiping(activity, "A", "B", "C", "D")
        heard.refused = setOf(1)
        assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
        assertEquals("a refused tab is passed over", 2, controller.selectedIndex)
        assertEquals("each tab is asked once", 2, heard.asked)
        heard.login = setOf(3)
        heard.succeeds = false
        assertFalse(controller.cyl_switchToAdjacentTabWithStep(1, false))
        assertEquals(1, heard.loginAsked)
        assertEquals(2, controller.selectedIndex)
        heard.succeeds = true
        assertFalse("the step itself selected nothing", controller.cyl_switchToAdjacentTabWithStep(1, false))
        assertEquals("the login did", 3, controller.selectedIndex)
    }

    private fun withPlusPage(activity: FragmentActivity, page: Fragment, block: (CYLTabBarController) -> Unit) {
        val context = "swipe-plus"
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, page, false))
        try {
            val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("A", "B"),
                CYLEnums.CYLTabBarStyleType.Default, context)
            activity.setContentView(controller.view)
            idle()
            controller.cyl_swipeToSwitchTabEnabled = true
            block(controller)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    @Test
    fun aPlusPageWithoutAViewDoesNotStayAdded() = withActivity { activity ->
        val page = CYLTestHeadlessPage()
        withPlusPage(activity, page) { controller ->
            next(controller)
            assertFalse(page.isAdded)
            assertEquals(0, controller.selectedIndex)
        }
    }

    @Test
    fun aPageTakenBackAfterTheStateIsSavedStillLeaves() = withActivity { activity ->
        val page = CYLTestPage()
        withPlusPage(activity, page) { controller ->
            controller.cyl_showPageForSwipe(page)
            assertTrue(page.isAdded)
            android.app.Instrumentation().callActivityOnSaveInstanceState(activity, Bundle())
            assertTrue(activity.supportFragmentManager.isStateSaved)
            controller.cyl_hidePageAfterSwipe(page)
            idle()
            assertTrue(page.isHidden)
            controller.cyl_removePageAfterSwipe(page)
            idle()
            assertFalse(page.isAdded)
        }
    }

    @Test
    fun aCancelledSwipeFromThePlusPageLeavesNoIndicatorOnATab() = withActivity { activity ->
        withPlusPage(activity, CYLTestPage()) { controller ->
            controller.tabBar.cyl_indicator = CYLTabBarIndicator()
            settle()
            next(controller)
            assertTrue(controller.tabBar.plusButtonActive)
            drag(controller, 0.9f, 0.7f, end = MotionEvent.ACTION_CANCEL)
            drag(controller, 0.9f, 0.7f)
            assertTrue(controller.tabBar.plusButtonActive)
            assertNull(controller.tabBar.cyl_indicator!!.cyl_bounds)
        }
    }

    @Test
    fun aPageTheLoginRemovedIsNotSelectedAfterAStepOrASwipe() {
        for (step in listOf(true, false)) withActivity { activity ->
            val (controller, heard) = swiping(activity, "A", "B", "C")
            controller.cyl_loggedIn = false
            heard.login = setOf(1)
            heard.onLogin = { it.setViewControllers(listOf(it.viewControllers[0], it.viewControllers[2]), attributes("A", "C")) }
            if (step) controller.cyl_switchToAdjacentTabWithStep(1, false) else next(controller)
            settle()
            assertEquals(1, heard.loginAsked)
            assertEquals("step=$step", 0, controller.selectedIndex)
        }
    }

    @Test
    fun aShowDuringAnAnimatedHideShowsTheBar() {
        for (animated in listOf(true, false)) withActivity { activity ->
            val controller = controllerWith(activity, "A", "B")
            controller.setTabBarHidden(true, true)
            assertEquals("still animating", View.VISIBLE, controller.tabBar.visibility)
            controller.setTabBarHidden(false, animated)
            settle()
            assertEquals("animated=$animated", View.VISIBLE, controller.tabBar.visibility)
            assertEquals(0f, controller.tabBar.translationY)
        }
    }

    @Test
    fun aPagerTurnsBothSwitchesOff() = withActivity { activity ->
        val controller = controllerWith(activity, "A", "B")
        controller.cyl_swipeToSwitchTabEnabled = true
        controller.cyl_swipesBetweenPages = true
        controller.cyl_setupWithViewPager2(ViewPager2(activity))
        assertFalse(controller.cyl_swipeToSwitchTabEnabled)
        assertFalse(controller.cyl_swipesBetweenPages)
    }
}
