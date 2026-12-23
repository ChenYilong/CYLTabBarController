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

    private fun items(vararg titles: String) = titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) }

    /**
     * [EN] As built until the Android More sheet replaces it: a host bar with six tabs and no plus button, or with a plus button that
     *      returns false for `CYLPlusButtonKeepsItemsSymmetric`, shows four tabs and "More" (the previous release's fold), and a tap on
     *      "More" opens the same popup list of the two folded tabs, with no event for the tap and "More" not held selected, as on the
     *      symmetric bar.
     * [CN] 以现状为准，直到 Android 的 More 面板取代它：宿主的 TabBar 有 6 个 Tab 且没有 PlusButton，或 PlusButton 的 `CYLPlusButtonKeepsItemsSymmetric`
     *      为 false 时，显示四个 Tab 与「更多」（上一个版本的折叠），点击「更多」打开同一个折叠两个 Tab 的弹出列表，点击本身没有事件，「更多」不保持选中，
     *      与对称的 TabBar 相同。
     */
    @Test
    fun aTapOnMoreOpensTheSameListWithNoPlusButtonAndWithSymmetryOff() {
        for (variant in listOf("no plus button", "symmetry off")) withActivity { activity ->
            val host = hostView(activity)
            val events = ArrayList<Pair<Int, String>>()
            host.didSelectTab = { index, identifier -> events += index to identifier }
            host.configuration = if (variant == "no plus button") {
                mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", "C", "D", "E", "F"))
            } else {
                mapOf(
                    CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", "C", "D", "E", "F"),
                    CYLConstants.CYLTabBarControllerPlusButton to mapOf(
                        CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemIdentifier to "plus",
                        CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)),
                        CYLConstants.CYLPlusButtonKeepsItemsSymmetric to false,
                    ),
                )
            }
            val controller = waitForController(host)
            val bar = controller.tabBar
            assertEquals("$variant: four tabs and More", 4, bar.cyl_visibleTabCount)
            bar.cyl_moreButton!!.performClick()
            shadowOf(Looper.getMainLooper()).idle()
            assertTrue("$variant: the list is open", host.cyl_morePopup.isShowing)
            assertEquals("$variant: the two folded tabs", listOf("E", "F"), host.cyl_morePopupTitles)
            assertTrue("$variant: no event for the tap on More", events.isEmpty())
            assertFalse("$variant: More is not held selected", controller.cyl_isMoreSelected || bar.cyl_moreButton!!.isSelected)
            host.cyl_chooseFoldedTab(0)
            shadowOf(Looper.getMainLooper()).idle()
            assertEquals("$variant: the row reports the tab", listOf(4 to "e"), events)
        }
    }

    /**
     * [EN] A row reads as the tab's accessibility label when it has one, else its title, as the rows of the library's own page do.
     * [CN] 一行朗读 Tab 的无障碍标签，没有则朗读标题，与库自带页面的行相同。
     */
    @Test
    fun aRowTakesTheAccessibilityLabelBeforeTheTitle() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(
                mapOf(CYLConstants.CYLTabBarItemTitle to "Home"),
                mapOf(CYLConstants.CYLTabBarItemTitle to "Message", CYLConstants.CYLTabBarItemAccessibilityLabel to "Inbox"),
                mapOf(CYLConstants.CYLTabBarItemTitle to "Me"),
            ),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(
                CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemIdentifier to "plus",
                CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)),
            ),
        )
        val controller = waitForController(host)
        controller.tabBar.cyl_moreButton!!.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf("Inbox", "Me"), host.cyl_morePopupTitles)
        val adapter = popupOf(host).listView!!.adapter
        assertEquals(listOf("Inbox", "Me"), (0 until adapter.count).map { adapter.getItem(it) })
    }

    /**
     * [EN] Detaching the host takes the open list with it (the popup is a window of its own that the view tree does not close).
     * [CN] 宿主脱离窗口时带走已打开的列表（弹窗是独立的窗口，视图树不会关闭它）。
     */
    @Test
    fun detachingTheHostClosesTheOpenList() = withActivity { activity ->
        val (host, _) = openList(activity)
        assertTrue(host.cyl_morePopup.isShowing)
        (host.parent as ViewGroup).removeView(host)
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse("the list goes with the host", host.cyl_morePopup.isShowing)
    }

    /** [EN] The popup of the host, which the class keeps private (read through its field). [CN] 宿主的弹窗（该类将其设为私有，通过字段读取）。 */
    private fun popupOf(host: CYLTabBarHostView): android.widget.ListPopupWindow {
        val field = CYLMoreListPopup::class.java.getDeclaredField("popup").apply { isAccessible = true }
        return field.get(host.cyl_morePopup) as android.widget.ListPopupWindow
    }

    private fun openList(activity: FragmentActivity, onSelect: (Int, String) -> Unit = { _, _ -> }): Pair<CYLTabBarHostView, CYLTabBarController> {
        val host = hostView(activity)
        host.didSelectTab = onSelect
        host.configuration = configuration(activity, "Home", "Message", "Me")
        val controller = waitForController(host)
        controller.tabBar.cyl_moreButton!!.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("the list is open", host.cyl_morePopup.isShowing)
        return host to controller
    }

    /** [EN] A click on a row of the popup's own list reports the event of the tab and closes the list. [CN] 点击弹窗列表自己的一行会报告该 Tab 的事件并关闭列表。 */
    @Test
    fun aClickOnARowOfThePopupReportsTheTabAndClosesTheList() = withActivity { activity ->
        val events = ArrayList<Pair<Int, String>>()
        val (host, controller) = openList(activity) { index, identifier -> events += index to identifier }
        popupOf(host).performItemClick(1)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf(2 to "me"), events)
        assertEquals(2, controller.selectedIndex)
        assertFalse(host.cyl_morePopup.isShowing)
    }

    /** [EN] The adapter holds the folded tabs' titles in fold order, and the list hangs on the "More" button. [CN] 适配器按折叠顺序持有折叠 Tab 的标题，列表悬挂在「更多」按钮上。 */
    @Test
    fun thePopupListHoldsTheFoldedTitlesAndHangsOnTheMoreButton() = withActivity { activity ->
        val (host, controller) = openList(activity)
        val popup = popupOf(host)
        val adapter = popup.listView!!.adapter
        assertEquals(listOf("Message", "Me"), (0 until adapter.count).map { adapter.getItem(it) })
        assertTrue("the anchor is More", popup.anchorView === controller.tabBar.cyl_moreButton)
    }

    /** [EN] A rebuild of the host (no configuration) takes the open list with it. [CN] 宿主重建（没有配置）时会带走已打开的列表。 */
    @Test
    fun removingTheControllerClosesTheOpenList() = withActivity { activity ->
        val (host, _) = openList(activity)
        host.configuration = null
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse(host.cyl_morePopup.isShowing)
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
