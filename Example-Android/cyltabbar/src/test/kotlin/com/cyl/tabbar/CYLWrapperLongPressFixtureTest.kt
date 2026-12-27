package com.cyl.tabbar

import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] The long-press card rows React Native and Flutter emit (CrossPlatform/wrapper-fixtures/long_press_items.json, which their own tests
 *      build and compare) given as JSON to the host view: the card of a tab, or of the plus button, lists the rows, and choosing a row reports
 *      the tab's index (-1 for the plus button), its identifier, the row's identifier and the tab's title.
 * [CN] 把 React Native 与 Flutter 输出的长按卡片各行（CrossPlatform/wrapper-fixtures/long_press_items.json，由它们各自的测试生成并比较）以 JSON
 *      交给宿主视图：Tab 或加号按钮的卡片列出各行，选中一行时报告 Tab 的下标（加号按钮为 -1）、其标识、该行的标识与 Tab 的标题。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLWrapperLongPressFixtureTest {
    @Test
    fun theRowsOfAWrapperConfigurationOpenItsCardAndAChosenRowIsReported() {
        val path = requireNotNull(System.getProperty("cyl.wrapperLongPress")) { "cyl.wrapperLongPress is set by cyltabbar/build.gradle.kts" }
        val cases = JSONObject(java.io.File(path).readText()).getJSONArray("cases")
        assertEquals(2, cases.length())
        for (number in 0 until cases.length()) withActivity { activity ->
            val case = cases.getJSONObject(number)
            val name = case.getString("name")
            val root = FrameLayout(activity)
            activity.setContentView(root)
            val host = CYLTabBarHostView(activity)
            root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
            root.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2000, View.MeasureSpec.EXACTLY))
            root.layout(0, 0, 1080, 2000)
            val chosen = ArrayList<List<Any>>()
            host.didSelectLongPressItem = { index, identifier, item, title -> chosen += listOf(index, identifier, item, title) }
            assertTrue("case $name is accepted", host.setConfigurationJSON(case.getJSONObject("configuration").toString()))
            val controller = waitForController(host)
            val tabIndex = case.getInt("tabIndex")
            if (tabIndex < 0) controller.cyl_plusButtonLongPressed(controller.tabBar.plusButton!!)
            else controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[tabIndex])
            settle()
            assertEquals("case $name: the rows of the card", strings(case.getJSONArray("expectedTitles")), cardTitles(controller))
            cardRows(controller)[case.getInt("selectRow")].performClick()
            settle()
            val report = case.getJSONArray("expectedReport")
            val expected = listOf<Any>(report.getInt(0), report.getString(1), report.getString(2), report.getString(3))
            assertEquals("case $name: the chosen row", listOf(expected), chosen)
            host.configuration = null
            shadowOf(Looper.getMainLooper()).idle()
        }
    }

    private fun strings(array: JSONArray): List<String> = (0 until array.length()).map { array.getString(it) }

    private fun waitForController(host: CYLTabBarHostView): CYLTabBarController {
        repeat(150) {
            shadowOf(Looper.getMainLooper()).idle()
            host.tabBarController?.let { return it }
            Thread.sleep(20)
        }
        throw AssertionError("the tab bar controller was not built")
    }
}
