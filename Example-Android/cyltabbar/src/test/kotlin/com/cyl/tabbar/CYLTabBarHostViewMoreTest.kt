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
 *      empty, so on a symmetric bar a tap on "More" shows the sheet of docs/More-Sheet.md, and a row reports the event a tap on that tab
 *      reports: `didSelectTab` with the app index. Any other bar keeps the previous release's "More".
 * [CN] React Native 与 Flutter 宿主视图中的「更多」（docs/PlusButton-Symmetry.md，“Work each platform needs”）：宿主的页面是空白的，
 *      因此对称栏上点击「更多」弹出 docs/More-Sheet.md 的面板，点击一行报告与点击该 Tab 相同的事件：下标为 App 下标的 `didSelectTab`。其他栏保留上一个版本的「更多」。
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
        assertTrue("the sheet of the folded tabs is open", controller.cyl_moreSheet.isShowing)
        assertEquals(listOf("Message", "Me"), sheetTitles(controller))
        assertFalse("not the library's page, which has no room in a host", controller.cyl_isMoreSelected)
        assertTrue("and no event for the tap on More itself", events.isEmpty())

        sheetRows(controller)[1].performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("the event of a tap on the tab: its app index and identifier", listOf(2 to "me"), events)
        assertEquals(2, controller.selectedIndex)
        assertTrue("More shows the selection", bar.cyl_moreButton!!.isSelected)
        assertFalse("the sheet is closed", controller.cyl_moreSheet.isShowing)
    }

    @Test
    fun aSymmetricHostBarNeverOpensTheOrderFile() {
        val owner = org.robolectric.Robolectric.buildActivity(CYLTabOrderRebuildTest.CountingActivity::class.java).setup()
        val activity = owner.get()
        val host = hostView(activity)
        host.configuration = configuration(activity, "A", "B", "C", "D", "E", "F")
        assertNotNull(waitForController(host).tabBar.cyl_moreButton)
        assertEquals(0, activity.opened)
    }

    /** [EN] The rows of the open sheet: the views that carry a description, in order. [CN] 打开的面板中的各行：按顺序带描述的视图。 */
    private fun sheetRows(controller: CYLTabBarController): List<android.view.View> {
        fun collect(view: android.view.View): List<android.view.View> =
            if (view.contentDescription != null) listOf(view)
            else (view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { collect(group.getChildAt(it)) } }.orEmpty()
        return controller.cyl_moreSheet.layerView?.let(::collect).orEmpty()
    }

    private fun sheetTitles(controller: CYLTabBarController) = sheetRows(controller).map { it.contentDescription.toString() }

    private fun openSheet(activity: FragmentActivity, onSelect: (Int, String) -> Unit = { _, _ -> }): Pair<CYLTabBarHostView, CYLTabBarController> {
        val host = hostView(activity)
        host.didSelectTab = onSelect
        host.configuration = configuration(activity, "Home", "Message", "Me")
        val controller = waitForController(host)
        controller.tabBar.cyl_moreButton!!.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("the sheet is open", controller.cyl_moreSheet.isShowing)
        return host to controller
    }

    private fun items(vararg titles: String) = titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) }

    /**
     * [EN] A host bar with no plus button, or with a plus button that returns false for `CYLPlusButtonKeepsItemsSymmetric`, keeps the
     *      previous release's "More": a tap selects it and reports no tab.
     * [CN] 没有 PlusButton，或 PlusButton 的 `CYLPlusButtonKeepsItemsSymmetric` 为 false 的宿主栏保留上一个版本的「更多」：点击即选中它，不报告任何 Tab。
     */
    @Test
    fun aTapOnMoreWithoutASymmetricLayoutSelectsMoreAsInThePreviousRelease() {
        for (plus in listOf<Map<String, Any?>?>(mapOf(CYLConstants.CYLPlusButtonKeepsItemsSymmetric to false), null)) withActivity { activity ->
            val host = hostView(activity)
            val events = ArrayList<Int>()
            host.didSelectTab = { index, _ -> events += index }
            val base = configuration(activity, "A", "B", "C", "D", "E", "F", "G")
            val plusMap = base[CYLConstants.CYLTabBarControllerPlusButton] as Map<*, *>
            host.configuration = if (plus == null) base - CYLConstants.CYLTabBarControllerPlusButton
                else base + (CYLConstants.CYLTabBarControllerPlusButton to (plusMap.entries.associate { it.key as String to it.value } + plus))
            val controller = waitForController(host)
            controller.tabBar.cyl_moreButton!!.performClick()
            shadowOf(Looper.getMainLooper()).idle()
            assertTrue("More is selected, plus=$plus", controller.cyl_isMoreSelected)
            assertFalse("no sheet, plus=$plus", controller.cyl_moreSheet.isShowing)
            assertTrue("no event, plus=$plus", events.isEmpty())
        }
    }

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
        assertEquals(listOf("Inbox", "Me"), sheetTitles(controller))
    }

    @Test
    fun detachingTheHostClosesTheOpenSheet() = withActivity { activity ->
        val (host, controller) = openSheet(activity)
        (host.parent as ViewGroup).removeView(host)
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse("the sheet goes with the host", controller.cyl_moreSheet.isShowing)
    }

    @Test
    fun removingTheControllerClosesTheOpenSheet() = withActivity { activity ->
        val (host, controller) = openSheet(activity)
        host.configuration = null
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse(controller.cyl_moreSheet.isShowing)
    }

    /** [EN] The data of a tab's long-press items becomes a card, a row reports `didSelectLongPressItem`; the supplier of the host wins. [CN] Tab 的长按 items 数据生成卡片，选中某一行报告 `didSelectLongPressItem`；宿主的提供方法优先。 */
    @Test
    fun theLongPressItemsOfATabAreDataAndARowReportsItsChoice() = withActivity { activity ->
        val host = hostView(activity)
        val chosen = ArrayList<List<Any>>()
        host.didSelectLongPressItem = { tab, tabIdentifier, item, title -> chosen += listOf(tab, tabIdentifier, item, title) }
        val base = configuration(activity, "Home", "Message", "Me")
        val tabs = (base[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as List<*>).mapIndexed { index, tab ->
            if (index != 0) tab else (tab as Map<*, *>).entries.associate { it.key as String to it.value } + (CYLConstants.CYLTabBarItemLongPressItems to listOf(
                mapOf("identifier" to "a", "title" to "First item", "showsUnreadDot" to true),
                mapOf("identifier" to "b", "title" to "Second item", "enabled" to false),
                mapOf("identifier" to "c", "title" to "New item", "kind" to "create"),
            ))
        }
        host.configuration = base + (CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs)
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals(listOf("First item", "Second item", "New item"), cardTitles(controller))
        cardRows(controller)[2].performClick()
        settle()
        assertEquals(listOf(listOf<Any>(0, "home", "c", "Home")), chosen)
        assertFalse(controller.cyl_isTabCardShowing)

        host.itemsForLongPressTab = { _, _, _ -> listOf(CYLTabCardItem("own", "Own item")) }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals("the host's supplier wins", listOf("Own item"), cardTitles(controller))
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
            sheetRows(controller)[row].performClick()
            shadowOf(Looper.getMainLooper()).idle()
            assertEquals(listOf(3 + row), events)
        }
    }

    /**
     * [EN] A tap on "More" of a symmetric bar in a host selects nothing and tells the app nothing; the sheet covers the bar, so no
     *      selected look is held on "More" and the selected tab keeps its own.
     * [CN] 宿主中对称 TabBar 的「更多」被点击时不选中任何项，也不向 App 报告任何事件；面板盖住 TabBar，因此「更多」不保持选中外观，原先选中的 Tab 保持其外观。
     */
    @Test
    fun aTapOnMoreOfASymmetricBarSelectsNothingAndHoldsNoSelectedLook() = withActivity { activity ->
        val (_, controller) = openSheet(activity) { _, _ -> throw AssertionError("the tap on More reports nothing") }
        val bar = controller.tabBar
        assertEquals("nothing is selected by the tap", 0, controller.selectedIndex)
        assertFalse(bar.cyl_moreButton!!.isSelected)
        assertTrue("and the current tab keeps its look", bar.tabBarButtonArray[0].isSelected)
        controller.cyl_moreSheet.dismiss()
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse(bar.cyl_moreButton!!.isSelected)
        assertTrue(bar.tabBarButtonArray[0].isSelected)
        assertEquals(0, controller.selectedIndex)
    }

    /**
     * [EN] A long press on "More" fires the controller's callbacks with the More control (index -1) but the host reports it neither as a tab
     *      nor as the plus button, which has index -1 too; on a symmetric bar it opens the card of the folded tabs. A tab is still reported.
     * [CN] 长按「更多」会以「更多」控件（下标 -1）触发控制器的回调，但 Host 既不把它报告为 Tab，也不报告为同样下标为 -1 的 PlusButton；对称栏上它打开折叠 Tab 的卡片。
     *      Tab 仍照常报告。
     */
    @Test
    fun aLongPressOnMoreIsReportedNeitherAsATabNorAsThePlusButton() = withActivity { activity ->
        val host = hostView(activity)
        val reported = ArrayList<Triple<Int, String, String>>()
        host.didLongPressTab = { index, identifier, title -> reported += Triple(index, identifier, title) }
        host.configuration = configuration(activity, "Home", "Message", "Me")
        val controller = waitForController(host)
        controller.cyl_moreButtonLongPressed(controller.tabBar.cyl_moreButton!!)
        assertTrue("nothing for More", reported.isEmpty())
        assertTrue("the card of the folded tabs", controller.cyl_isTabCardShowing)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        assertEquals(listOf(Triple(0, "home", "Home")), reported)
    }

    /**
     * [EN] A hold on "More" of a host bar opens no sheet, symmetric or not (no plus button): nothing is reported, nothing is selected, and
     *      the lift is no tap. The symmetric bar shows the card of the folded tabs; the other one is the previous release's hold.
     * [CN] 按住宿主 TabBar 的「更多」不会打开面板，无论 TabBar 是否对称（没有 PlusButton）：不报告任何东西、不选中任何东西，抬起也不是点击。
     *      对称的 TabBar 显示折叠 Tab 的卡片；另一种是上一个版本的按住。
     */
    @Test
    fun aHoldOnMoreOpensNoListInAHostWhetherTheBarIsSymmetricOrNot() {
        for (symmetric in listOf(false, true)) withActivity { activity ->
            val host = hostView(activity)
            val reported = ArrayList<Int>()
            val events = ArrayList<Int>()
            host.didLongPressTab = { index, _, _ -> reported += index }
            host.didSelectTab = { index, _ -> events += index }
            host.configuration = if (symmetric) configuration(activity, "A", "B", "C", "D", "E", "F") else
                mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", "C", "D", "E", "F"))
            val controller = waitForController(host)
            val more = controller.tabBar.cyl_moreButton!!
            touch(more, android.view.MotionEvent.ACTION_DOWN)
            idleFor(700)
            touch(more, android.view.MotionEvent.ACTION_UP)
            settle()
            assertFalse("symmetric=$symmetric: no sheet", controller.cyl_moreSheet.isShowing)
            assertEquals("symmetric=$symmetric: the card only on the symmetric bar", symmetric, controller.cyl_isTabCardShowing)
            assertTrue("symmetric=$symmetric: nothing reported", reported.isEmpty() && events.isEmpty())
            assertFalse("symmetric=$symmetric: nothing selected", controller.cyl_isMoreSelected)
            assertEquals("symmetric=$symmetric", 0, controller.selectedIndex)
        }
    }
}
