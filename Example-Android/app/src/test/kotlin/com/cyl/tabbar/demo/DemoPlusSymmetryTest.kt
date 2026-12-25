package com.cyl.tabbar.demo

import android.os.Looper
import android.view.View
import android.view.ViewGroup
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabCardItem
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] The PlusButton symmetry demo page (docs/PlusButton-Symmetry.md): the Discover tab lists it (not the first tab), and its controls
 *      rebuild the bar: five tabs fold into 3 + More with the plus button in the middle, three tabs fold into 1 + More, the requested
 *      index is not read while the symmetry is on, and with the symmetry off the earlier behavior (three visible tabs, the requested
 *      first index) comes back.
 * [CN] PlusButton 对称演示页（docs/PlusButton-Symmetry.md）：发现 Tab 列出该行（不在第一个 Tab），其控件会重建 TabBar：5 个 Tab 折叠为 3 个加“更多”，PlusButton
 *      在中间；3 个 Tab 折叠为 1 个加“更多”；对称开启时不读取请求的下标；关闭对称则恢复之前的行为（3 个可见 Tab，请求的第一个下标生效）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class DemoPlusSymmetryTest {

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    /** [EN] The view with this tag (the demo's controls carry one for tests). [CN] 带此 tag 的视图（演示的控件带有供测试使用的 tag）。 */
    private fun find(root: View, identifier: String): View? {
        if (root.tag == identifier) return root
        if (root is ViewGroup) for (index in 0 until root.childCount) find(root.getChildAt(index), identifier)?.let { return it }
        return null
    }

    private fun tap(activity: DemoPlusSymmetryActivity, identifier: String) {
        val control = find(activity.window.decorView, identifier)
        assertNotNull("$identifier exists", control)
        control!!.performClick()
        idle()
    }

    private fun bar() = CYLTabBarController.cyl_activeTabBarController()!!.tabBar

    @After
    fun tearDown() {
        // [EN] The provider of the demo's context is static: no other test may see it. [CN] 演示 context 的提供者是静态的：不能让其他测试看到它。
        com.cyl.tabbar.CYLPlusButton.removePlusButtonForTabBarContext("CYLPlusSymmetryDemo")
    }

    @Test
    fun theDiscoverTabListsThePageAndNotTheFirstTab() {
        val activity = Robolectric.buildActivity(MainActivity::class.java).setup().get()
        idle()
        val pages = activity.supportFragmentManager.fragments.filterIsInstance<DemoListFragment>()
        val home = pages.first { it.page == DemoCatalog.HOME }
        val discover = pages.first { it.page == DemoCatalog.DISCOVER }
        assertTrue(DemoCatalog.sections(home).none { it.title == "Symmetric PlusButton" })
        val row = DemoCatalog.sections(discover).first { it.title == "Symmetric PlusButton" }.rows.single()
        row.action(discover)
        assertEquals(DemoPlusSymmetryActivity::class.java.name, shadowOf(activity).nextStartedActivity.component?.className)
    }

    /**
     * [EN] The two tab count buttons say what they do ("Remove a tab", "Add a tab") instead of a code name; the other controls have
     *      no content description, so a screen reader reads their text ("Index: None", "Symmetric: on", "PlusButton page: on").
     * [CN] 两个 Tab 数按钮朗读它们的作用（“Remove a tab”“Add a tab”），而不是代号；其他控件没有 content description，读屏器朗读它们的文字。
     */
    @Test
    fun theCountButtonsAreSpokenAndTheOthersReadTheirText() {
        val activity = Robolectric.buildActivity(DemoPlusSymmetryActivity::class.java).setup().get()
        idle()
        val root = activity.window.decorView
        assertEquals("Remove a tab", find(root, "symmetry-tabs-minus")!!.contentDescription)
        assertEquals("Add a tab", find(root, "symmetry-tabs-plus")!!.contentDescription)
        for (identifier in listOf("symmetry-index", "symmetry-switch", "symmetry-page", "symmetry-summary")) {
            assertNull("$identifier is read by its text", find(root, identifier)!!.contentDescription)
        }
        assertEquals("Index: None", (find(root, "symmetry-index") as android.widget.Button).text.toString())
        tap(activity, "symmetry-index")
        assertEquals("Index: First", (find(root, "symmetry-index") as android.widget.Button).text.toString())
        tap(activity, "symmetry-index")
        assertEquals("Index: Middle", (find(root, "symmetry-index") as android.widget.Button).text.toString())
        tap(activity, "symmetry-index")
        assertEquals("Index: Last", (find(root, "symmetry-index") as android.widget.Button).text.toString())
    }

    /** [EN] The rows of a control as one line each: identifier, title, dot, icon, kind. [CN] 一个控件的行，每行一句：标识、标题、圆点、图标、类型。 */
    private fun rows(rows: List<CYLTabCardItem>?): List<String>? = rows?.map {
        "${it.identifier}|${it.title}|dot=${it.showsUnreadDot}|icon=${it.image != null}|${it.kind}"
    }

    /**
     * [EN] The rows a long press opens are the table of docs/Tab-Card.md, "Acceptance criteria": tab 1 has `row1`; tab 2 has `row1` with
     *      a dot and `row2`; tab 3 has `row1`, `row2` without an icon, `row3` with a dot, `row4` and the create row "New item"; the plus
     *      button has `row1` and the create row; More has none. A chosen row is shown in the summary.
     * [CN] 长按打开的行即 docs/Tab-Card.md「Acceptance criteria」的表格：第 1 个 Tab 为 `row1`；第 2 个 Tab 为带圆点的 `row1` 与 `row2`；第 3 个 Tab 为
     *      `row1`、无图标的 `row2`、带圆点的 `row3`、`row4` 与 create 行“New item”；PlusButton 为 `row1` 与 create 行；“更多”没有行。所选的行显示在摘要中。
     */
    @Test
    fun theRowsOfTheTabsAndThePlusButtonAreTheTableOfTheDocument() {
        val activity = Robolectric.buildActivity(DemoPlusSymmetryActivity::class.java).setup().get()
        idle()
        val controller = CYLTabBarController.cyl_activeTabBarController()!!
        val block = controller.cyl_itemsForLongPressControlBlock!!
        val buttons = bar().tabBarButtonArray
        val normal = CYLEnums.CYLTabCardItemKind.Normal
        val create = CYLEnums.CYLTabCardItemKind.Create
        assertEquals(listOf("row1|Row 1|dot=false|icon=true|$normal"), rows(block(controller, buttons[0])))
        assertEquals(
            listOf("row1|Row 1|dot=true|icon=true|$normal", "row2|Row 2|dot=false|icon=true|$normal"),
            rows(block(controller, buttons[1])),
        )
        assertEquals(
            listOf(
                "row1|Row 1|dot=false|icon=true|$normal", "row2|Row 2|dot=false|icon=false|$normal",
                "row3|Row 3|dot=true|icon=true|$normal", "row4|Row 4|dot=false|icon=true|$normal", "create|New item|dot=false|icon=false|$create",
            ),
            rows(block(controller, buttons[2])),
        )
        assertEquals(
            listOf("row1|Row 1|dot=false|icon=true|$normal", "create|New item|dot=false|icon=false|$create"),
            rows(block(controller, bar().plusButton!!)),
        )
        assertNull(block(controller, bar().cyl_moreButton!!))
        val chosen = block(controller, buttons[1])!![1]
        chosen.action!!.invoke(chosen)
        assertEquals("Chosen: Row 2", (find(activity.window.decorView, "symmetry-summary") as android.widget.TextView).text.toString())
    }

    @Test
    fun theControlsRebuildTheBar() {
        val activity = Robolectric.buildActivity(DemoPlusSymmetryActivity::class.java).setup().get()
        idle()
        // [EN] Five tabs and a plus page: 3 tabs + More, the plus button in the middle of the four items. [CN] 5 个 Tab 与 PlusButton 页面：3 个 Tab 加“更多”，PlusButton 在四项的中间。
        assertNotNull(bar().cyl_moreButton)
        assertEquals(3, bar().cyl_visibleTabCount)
        assertEquals(2, bar().plusButtonIndex())
        tap(activity, "symmetry-tabs-minus")
        tap(activity, "symmetry-tabs-minus")
        // [EN] Three tabs: 1 tab + More(2), the plus button at index 1. [CN] 3 个 Tab：1 个 Tab 加“更多”（含 2 个），PlusButton 在下标 1。
        assertNotNull(bar().cyl_moreButton)
        assertEquals(1, bar().cyl_visibleTabCount)
        assertEquals(1, bar().plusButtonIndex())
        // [EN] The requested index is first now, and is not read while the symmetry is on. [CN] 请求的下标变为第一个，对称开启时不被读取。
        tap(activity, "symmetry-index")
        assertEquals(1, bar().plusButtonIndex())
        // [EN] The symmetry off: the earlier behavior, three visible tabs and the plus button first. [CN] 关闭对称：恢复之前的行为，3 个可见 Tab，PlusButton 在最前。
        tap(activity, "symmetry-switch")
        assertNull(bar().cyl_moreButton)
        assertEquals(0, bar().plusButtonIndex())
    }
}
