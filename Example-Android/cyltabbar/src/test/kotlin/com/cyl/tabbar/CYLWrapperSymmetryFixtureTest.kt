package com.cyl.tabbar

import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] The configurations React Native and Flutter emit (CrossPlatform/wrapper-fixtures/plus_symmetry.json, which their own tests
 *      build and compare) given as JSON to the host view: the requested index 1 acts only while `CYLPlusButtonKeepsItemsSymmetric`
 *      is false, else the plus button is in the middle.
 * [CN] 把 React Native 与 Flutter 输出的配置（CrossPlatform/wrapper-fixtures/plus_symmetry.json，由它们各自的测试生成并比较）以 JSON
 *      交给宿主视图：要求的下标 1 只在 `CYLPlusButtonKeepsItemsSymmetric` 为 false 时生效，否则加号按钮位于正中。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLWrapperSymmetryFixtureTest {
    @Test
    fun theIndexOfAWrapperConfigurationActsOnlyWhenTheSymmetryKeyIsFalse() {
        val path = requireNotNull(System.getProperty("cyl.wrapperSymmetry")) { "cyl.wrapperSymmetry is set by cyltabbar/build.gradle.kts" }
        val cases = JSONObject(java.io.File(path).readText()).getJSONArray("cases")
        assertEquals(3, cases.length())
        for (number in 0 until cases.length()) withActivity { activity ->
            val case = cases.getJSONObject(number)
            val name = case.getString("name")
            val root = FrameLayout(activity)
            activity.setContentView(root)
            val host = CYLTabBarHostView(activity)
            root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
            root.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2000, View.MeasureSpec.EXACTLY))
            root.layout(0, 0, 1080, 2000)
            assertTrue("case $name is accepted", host.setConfigurationJSON(case.getJSONObject("configuration").toString()))
            var attempts = 0
            while (host.tabBarController == null && attempts++ < 150) {
                shadowOf(Looper.getMainLooper()).idle()
                Thread.sleep(20)
            }
            val bar = requireNotNull(host.tabBarController) { "case $name: the tab bar controller was not built" }.tabBar
            try {
                assertEquals("case $name", case.getInt("plusIndex"), bar.plusButtonIndex())
            } finally {
                host.configuration = null
                shadowOf(Looper.getMainLooper()).idle()
            }
        }
    }
}
