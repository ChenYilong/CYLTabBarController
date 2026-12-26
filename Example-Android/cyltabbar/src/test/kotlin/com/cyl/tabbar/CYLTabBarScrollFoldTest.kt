package com.cyl.tabbar

import android.content.Context
import android.view.View
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] F1 of docs/Tab-Bar-Scroll.md: the scrollable mode shows every tab, without "More" and without the symmetric layout.
 * [CN] docs/Tab-Bar-Scroll.md 的 F1：滚动模式显示全部 Tab，没有「更多」，也不使用对称布局。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarScrollFoldTest : CYLRobolectricTestCase() {
    private val support = CYLPlusSymmetrySupport

    private fun assertEveryTab(tabBar: CYLTabBar, n: Int, where: String) {
        assertNull("no More, $where", tabBar.cyl_moreButton)
        assertEquals("visible tabs, $where", n, tabBar.cyl_visibleTabCount)
        assertTrue("every button shows, $where", tabBar.tabBarButtonArray.all { it.visibility == View.VISIBLE })
    }

    private fun withBar(n: Int, symmetric: Boolean, plusPage: Boolean = false, requested: Int = CYLPlusButton.INDEX_NOT_SET,
                        block: (CYLPlusSymmetrySupport.Built) -> Unit) = withActivity { activity ->
        val built = support.build(activity, n, plusPage, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = requested))
        try {
            block(built)
        } finally {
            built.close()
        }
    }

    private fun scroll(built: CYLPlusSymmetrySupport.Built, scrolls: Boolean = true) {
        built.bar.cyl_scrollMode = if (scrolls) CYLTabBarScrollMode.Scrollable else CYLTabBarScrollMode.Fixed
        settle()
    }

    @Test
    fun everyTabShowsWithAPlusButton() {
        for (n in listOf(3, 5, 8)) for (symmetric in listOf(true, false)) for (page in listOf(true, false)) withBar(n, symmetric, page) { built ->
            scroll(built)
            assertEveryTab(built.bar, n, "n=$n symmetric=$symmetric page=$page")
            assertEquals("the plus button is where it is without symmetry", n / 2, built.bar.plusButtonIndex())
        }
    }

    @Test
    fun everyTabShowsWithoutAPlusButton() {
        for (n in listOf(3, 5, 8)) withActivity { activity ->
            val controller = controllerWith(activity, *Array(n) { "Tab$it" })
            controller.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable
            settle()
            assertEveryTab(controller.tabBar, n, "n=$n")
        }
    }

    @Test
    fun thePlusButtonKeepsItsOwnIndex() = withBar(5, symmetric = true, requested = 1) { built ->
        assertEquals("the symmetric place in the fixed mode", 2, built.bar.plusButtonIndex())
        scroll(built)
        assertEquals(1, built.bar.plusButtonIndex())
    }

    @Test
    fun aChangeOfTheModeFoldsAtOnceAndKeepsTheSelection() = withBar(5, symmetric = true) { built ->
        val controller = built.controller
        assertNotNull(built.bar.cyl_moreButton)
        controller.selectedIndex = 4
        settle()
        scroll(built)
        assertEveryTab(built.bar, 5, "to scrollable")
        assertEquals(4, controller.selectedIndex)
        assertFalse(controller.viewControllers[4].isHidden)
        scroll(built, false)
        assertNotNull("folded again", built.bar.cyl_moreButton)
        assertEquals(4, controller.selectedIndex)
        assertFalse(controller.viewControllers[4].isHidden)
    }

    @Test
    fun theCardAndTheSheetOfMoreGoWhenTheBarScrolls() {
        withBar(5, symmetric = true) { built ->
            val controller = built.controller
            controller.cyl_moreButtonLongPressed(built.bar.cyl_moreButton!!)
            settle()
            assertTrue(controller.cyl_isTabCardShowing)
            scroll(built)
            assertFalse(controller.cyl_isTabCardShowing)
        }
        withBar(5, symmetric = true) { built ->
            val controller = built.controller
            controller.cyl_moreButtonTapped(built.bar.cyl_moreButton!!)
            settle()
            assertTrue(controller.cyl_moreSheet.isShowing)
            scroll(built)
            assertFalse(controller.cyl_moreSheet.isShowing)
        }
    }

    @Test
    fun aStoredOrderIsNotAppliedWhileNothingFolds() = withActivity { activity: FragmentActivity ->
        val names = listOf("A", "B", "C", "D", "E")
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit()
            .putString("cyl.tabOrder.CYLTabBarController", """["A","E","B","C","D"]""").commit()
        val context = "scroll-fold-order"
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
        try {
            val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, mapOf(
                CYLConstants.CYLTabBarControllerContext to context,
                CYLConstants.CYLTabBarControllerScrollMode to "scrollable",
                CYLConstants.CYLTabBarControllerViewControllers to names.map { CYLTestPage() },
                CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes(*names.toTypedArray()).mapIndexed { index, tab ->
                    tab + (CYLConstants.CYLTabBarItemIdentifier to names[index])
                },
            ))
            activity.setContentView(controller.view)
            idle()
            assertEquals(names, controller.tabBarItems.map { it.title })
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    @Test
    fun aSwipeFromTheLastTabStops() = withBar(5, symmetric = true) { built ->
        scroll(built)
        val controller = built.controller
        controller.selectedIndex = 4
        settle()
        assertNull(controller.cyl_swipeTarget(1))
        assertFalse(controller.cyl_switchToAdjacentTabWithStep(1, false))
        assertEquals(4, controller.selectedIndex)
    }
}
