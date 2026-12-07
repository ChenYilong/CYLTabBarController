package com.cyl.tabbar

import android.app.Application
import android.view.ContextThemeWrapper
import android.view.View
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import androidx.test.core.app.ApplicationProvider
import com.google.android.material.bottomnavigation.BottomNavigationView
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The default tab bar height is `CYLDefaultTabBarHeight` (64 dp, owner decision 2026-12-01). `CYLConstants.cyl_systemTabBarHeight` still reports the
 *      theme's Material height, which a real BottomNavigationView in the same theme measures to.
 * [CN] 默认 TabBar 高度为 `CYLDefaultTabBarHeight`（64 dp，负责人决定 2026-12-01）。`CYLConstants.cyl_systemTabBarHeight` 仍返回主题的 Material 高度，
 *      与同一主题中真实 BottomNavigationView 的测量结果相同。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLSystemTabBarHeightTest {

    private fun themed(style: Int) = ContextThemeWrapper(ApplicationProvider.getApplicationContext<Application>(), style)

    private fun measuredBottomNavigationDp(context: ContextThemeWrapper): Float {
        val bar = BottomNavigationView(context)
        for (index in 0 until 4) bar.menu.add(0, index, index, "Tab $index").setIcon(android.R.drawable.ic_menu_view)
        bar.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(4000, View.MeasureSpec.AT_MOST))
        return bar.measuredHeight / context.resources.displayMetrics.density
    }

    /**
     * [EN] A controller without `tabBarHeight` is 64 dp tall, the navigation bar of the API 37 emulator's system apps (owner decision 2026-12-01),
     *      whatever the theme's Material height is. [CN] 未设置 `tabBarHeight` 的控制器高 64 dp，即 API 37 模拟器系统应用的导航栏高度（负责人决定 2026-12-01），与主题中的 Material 高度无关。
     */
    @Test
    fun theDefaultHeightIsTheCurrentSystemNavigationBars() {
        val activity = Robolectric.buildActivity(FragmentActivity::class.java).create().get()
        activity.setTheme(com.google.android.material.R.style.Theme_Material3_DayNight)
        assertEquals(64f, CYLTabBarController(activity, listOf(Fragment(), Fragment()), listOf(emptyMap<String, Any?>(), emptyMap())).tabBarHeight, 0f)
    }

    @Test
    fun material3ThemeGives80dpTheHeightOfItsBottomNavigationView() {
        val context = themed(com.google.android.material.R.style.Theme_Material3_DayNight)
        assertEquals(80f, CYLConstants.cyl_systemTabBarHeight(context), 0.5f)
        assertEquals(measuredBottomNavigationDp(context), CYLConstants.cyl_systemTabBarHeight(context), 1f)
    }

    @Test
    fun material2ThemeGives56dpTheHeightOfItsBottomNavigationView() {
        val context = themed(com.google.android.material.R.style.Theme_MaterialComponents_DayNight)
        assertEquals(56f, CYLConstants.cyl_systemTabBarHeight(context), 0.5f)
        assertEquals(measuredBottomNavigationDp(context), CYLConstants.cyl_systemTabBarHeight(context), 1f)
    }
}
