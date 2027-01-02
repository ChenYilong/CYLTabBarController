package com.cyl.tabbar

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] A touch on a plus button made from a configuration, while the More sheet is open, only closes it: its action does not run.
 * [CN] More 面板打开时触摸由配置创建的 PlusButton 只关闭面板：不执行其 action。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTouchClosesOnlyTest {

    @Test
    fun theActionOfAConfigurationPlusButtonDoesNotRun() = withActivity { activity ->
        var actions = 0
        val context = "closes-only-configuration"
        val controller = CYLTabBarController(activity, mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to List(6) { CYLPlusSymmetrySupport.Page() },
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes("A", "B", "C", "D", "E", "F"),
            CYLConstants.CYLTabBarControllerContext to context,
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(
                CYLConstants.CYLTabBarItemTitle to "Plus",
                CYLConstants.CYLTabBarItemImage to ColorDrawable(Color.RED),
            ),
            CYLConstants.CYLTabBarControllerPlusButtonAction to { _: CYLPlusButton -> actions++; Unit },
        ))
        try {
            activity.setContentView(controller.view)
            idle()
            val plus = requireNotNull(controller.tabBar.plusButton) { "the configuration has a plus button" }
            controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
            idle()
            assertEquals("the sheet is open", true, controller.cyl_moreSheet.isShowing)
            plus.performClick()
            idle()
            assertFalse(controller.cyl_moreSheet.isShowing)
            assertEquals("the action does not run", 0, actions)
            plus.performClick()
            idle()
            assertEquals("the next touch runs it", 1, actions)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    @Test
    fun aSwipeOnATabOnlyClosesTheSheet() = swipeUnder("sheet", { it.cyl_moreButtonTapped(it.tabBar.cyl_moreButton!!) }) { it.cyl_moreSheet.isShowing }

    @Test
    fun aSwipeOnATabOnlyClosesTheCard() = swipeUnder("card", { it.cyl_moreButtonLongPressed(it.tabBar.cyl_moreButton!!) }) { it.cyl_isTabCardShowing }

    private fun swipeUnder(name: String, open: (CYLTabBarController) -> Unit, showing: (CYLTabBarController) -> Boolean) = withActivity { activity ->
        val built = CYLPlusSymmetrySupport.build(activity, 8, plusPage = false, unlimited = false, symmetric = true)
        try {
            val controller = built.controller
            var heard = 0
            controller.cyl_swipeToSwitchTabEnabled = true
            controller.cyl_tabBarItemGestureHandler = { _, _, _, _ -> heard++ }
            open(controller)
            idle()
            assertTrue("the $name is open", showing(controller))
            heard = 0
            built.bar.tabBarButtonArray[1].onSwipe!!.invoke(true)
            settle()
            assertFalse("the swipe closes the $name", showing(controller))
            assertEquals("and selects nothing", 0, controller.selectedIndex)
            assertEquals("and reports no gesture", 0, heard)
        } finally {
            built.close()
        }
    }
}
