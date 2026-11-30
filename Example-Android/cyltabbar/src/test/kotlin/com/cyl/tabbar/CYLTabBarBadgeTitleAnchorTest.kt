package com.cyl.tabbar

import android.view.View
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import kotlin.math.abs
import kotlin.math.ceil

/**
 * [EN] A tab with a title and no icon shows its badge at the top right of the title's visible text, also after the value changes.
 * [CN] 只有标题、没有图标的 Tab，角标显示在标题可见文字的右上角，数值变化后也是如此。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarBadgeTitleAnchorTest : CYLRobolectricTestCase() {

    private fun assertBadgeOnTitle(button: CYLTabBarItemButton) {
        val badge = (0 until button.childCount).map { button.getChildAt(it) }.filterIsInstance<CYLBadgeView>().single()
        val title = button.titleLabel
        val textRight = title.left + title.totalPaddingLeft - title.scrollX + ceil(title.layout.getLineRight(0)).toInt()
        val density = button.resources.displayMetrics.density
        val centerX = (badge.left + badge.right) / 2f
        val centerY = (badge.top + badge.bottom) / 2f
        assertTrue("badge centre x $centerX, text right $textRight", abs(centerX - (textRight + 2 * density)) <= 1.5f)
        assertTrue("badge centre y $centerY, text top ${title.top}", abs(centerY - title.top) <= 1.5f)
    }

    @Test
    fun aTitleOnlyTabPutsTheBadgeAtTheTopRightOfTheTitleText() = withActivity { activity ->
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("Home", "Me"))
        activity.setContentView(controller.view)
        idle()
        val button = controller.tabBar.tabBarButtonArray[1]
        assertNull("a title-only tab has no icon", button.iconView.drawable)
        controller.tabBarItems[1].cylShowBadgeValue("3", CYLEnums.CYLBadgeAnimationType.None)
        button.measure(View.MeasureSpec.makeMeasureSpec(button.width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(button.height, View.MeasureSpec.EXACTLY))
        button.layout(button.left, button.top, button.right, button.bottom)
        assertBadgeOnTitle(button)
        // [EN] A new value refreshes the badge without a layout of the button. [CN] 新数值只刷新角标，不重新布局按钮。
        controller.tabBarItems[1].cylShowBadgeValue("1234", CYLEnums.CYLBadgeAnimationType.None)
        assertBadgeOnTitle(button)
    }
}
