package com.cyl.tabbar

import android.content.Context
import android.view.View
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The app's own selection while the More sheet is open selects the tab: only a tap of the user is used up by closing the sheet.
 * [CN] 「更多」面板打开时，App 自己的选中调用会选中该 Tab：只有用户的点击才会仅用于关闭面板。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w360dp-h800dp-mdpi")
class CYLAppSelectionUnderTheSheetTest {

    private fun withOpenSheet(plusPage: Boolean = false, block: (CYLTabBarController) -> Unit) = withActivity { activity: FragmentActivity ->
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
        val built = CYLPlusSymmetrySupport.build(activity, 8, plusPage = plusPage, unlimited = false, symmetric = true)
        try {
            idle()
            val decor = activity.window.decorView
            decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
            decor.layout(0, 0, 360, 800)
            idleFor(1000)
            val controller = built.controller
            assertEquals("tab0", controller.cyl_selectedTabBarItemIdentifier)
            controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
            idle()
            assertTrue("the sheet is open", controller.cyl_moreSheet.isShowing)
            block(controller)
        } finally {
            built.close()
        }
    }

    @Test
    fun aSelectionByIdentifierSelectsTheTab() = withOpenSheet { controller ->
        assertTrue(controller.cyl_selectTabBarItemWithIdentifier("tab2"))
        idle()
        assertEquals("tab2", controller.cyl_selectedTabBarItemIdentifier)
        assertTrue("the sheet stays open", controller.cyl_moreSheet.isShowing)
    }

    @Test
    fun aStepToTheNextTabSelectsIt() = withOpenSheet { controller ->
        assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
        idle()
        assertEquals("tab1", controller.cyl_selectedTabBarItemIdentifier)
        assertTrue("the sheet stays open", controller.cyl_moreSheet.isShowing)
    }

    @Test
    fun aStepOntoThePlusPageLeavesTheSheetOpen() = withOpenSheet(plusPage = true) { controller ->
        val order = controller.tabBar.cyl_swipeOrder(controller.viewControllers.size)
        controller.selectedIndex = order[order.indexOf(CYLTabBarScrollLayout.PLUS_STOP) - 1]
        idle()
        assertTrue(controller.cyl_moreSheet.isShowing)
        assertTrue(controller.cyl_switchToAdjacentTabWithStep(1, false))
        idle()
        assertTrue(controller.tabBar.plusButtonActive)
        assertTrue("the sheet stays open", controller.cyl_moreSheet.isShowing)
    }
}
