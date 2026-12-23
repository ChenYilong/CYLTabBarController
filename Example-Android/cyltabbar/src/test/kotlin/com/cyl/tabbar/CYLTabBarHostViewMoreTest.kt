package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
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

/**
 * [EN] "More" in the host view of React Native and Flutter (docs/PlusButton-Symmetry.md, "Work each platform needs"): the pages of a host are
 *      empty, so a tap on "More" opens a list of the folded tabs in a popup on the button, and a row reports the event a tap on that tab
 *      reports: `didSelectTab` with the app index. Before, a tap on "More" was dropped and the folded tabs were out of reach.
 * [CN] React Native 与 Flutter 宿主视图中的「更多」（docs/PlusButton-Symmetry.md，“Work each platform needs”）：宿主的页面是空白的，所以点击「更多」在按钮上弹出
 *      折叠 Tab 的列表，点击一行报告与点击该 Tab 相同的事件：下标为 App 下标的 `didSelectTab`。此前点击「更多」被丢弃，折叠的 Tab 无法到达。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarHostViewMoreTest {
    private fun hostView(activity: FragmentActivity): CYLTabBarHostView {
        val root = FrameLayout(activity)
        activity.setContentView(root)
        val host = CYLTabBarHostView(activity)
        root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
        root.measure(android.view.View.MeasureSpec.makeMeasureSpec(1080, android.view.View.MeasureSpec.EXACTLY), android.view.View.MeasureSpec.makeMeasureSpec(2000, android.view.View.MeasureSpec.EXACTLY))
        root.layout(0, 0, 1080, 2000)
        return host
    }

    private fun waitForController(host: CYLTabBarHostView): CYLTabBarController {
        repeat(150) {
            shadowOf(Looper.getMainLooper()).idle()
            host.tabBarController?.let { return it }
            Thread.sleep(20)
        }
        throw AssertionError("the tab bar controller was not built")
    }

    private fun configuration(activity: FragmentActivity, vararg titles: String) = mapOf(
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) },
        CYLConstants.CYLTabBarControllerPlusButton to mapOf(
            CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemIdentifier to "plus",
            CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)),
        ),
    )

    /** [EN] The remote configuration example: three tabs and a plus button with no index become one tab, the plus button and "More". [CN] 远程配置示例：三个 Tab 加 PlusButton（没有下标）变为一个 Tab、PlusButton 与「更多」。 */
    @Test
    fun aTapOnMoreOpensTheFoldedTabsAndARowReportsTheSameEventAsTheTab() = withActivity { activity ->
        val host = hostView(activity)
        val events = ArrayList<Pair<Int, String>>()
        host.didSelectTab = { index, identifier -> events += index to identifier }
        host.configuration = configuration(activity, "Home", "Message", "Me")
        val controller = waitForController(host)
        val bar = controller.tabBar
        assertEquals(1, bar.cyl_visibleTabCount)
        assertNotNull(bar.cyl_moreButton)
        assertEquals("one tab, the plus button and More", 1, bar.plusButtonIndex())

        bar.cyl_moreButton!!.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("a list of the folded tabs is open on the button", host.cyl_morePopup.isShowing)
        assertEquals(listOf("Message", "Me"), host.cyl_morePopupTitles)
        assertFalse("not the library's page, which has no room in a host", controller.cyl_isMoreSelected)
        assertTrue("and no event for the tap on More itself", events.isEmpty())

        host.cyl_chooseFoldedTab(1)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("the event of a tap on the tab: its app index and identifier", listOf(2 to "me"), events)
        assertEquals(2, controller.selectedIndex)
        assertTrue("More shows the selection", bar.cyl_moreButton!!.isSelected)
        assertFalse("the list is closed", host.cyl_morePopup.isShowing)
    }

    @Test
    fun everyFoldedTabReportsItsOwnAppIndex() {
        for (row in 0 until 2) withActivity { activity ->
            val host = hostView(activity)
            val events = ArrayList<Int>()
            host.didSelectTab = { index, _ -> events += index }
            host.configuration = configuration(activity, "A", "B", "C", "D", "E")
            val controller = waitForController(host)
            assertEquals(3, controller.tabBar.cyl_visibleTabCount)
            controller.tabBar.cyl_moreButton!!.performClick()
            shadowOf(Looper.getMainLooper()).idle()
            host.cyl_chooseFoldedTab(row)
            shadowOf(Looper.getMainLooper()).idle()
            assertEquals(listOf(3 + row), events)
        }
    }
}
