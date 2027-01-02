package com.cyl.tabbar.demo

import android.os.Looper
import androidx.fragment.app.Fragment
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLTabBarController
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] The device recreates the activity at a light / dark switch (no `configChanges`). Launched dark, FlatDesign, then light, dark, light: each
 *      new activity keeps the chosen style, has one set of pages, and has the bar color of its mode.
 * [CN] 设备在切换深浅色时重建 Activity（未声明 `configChanges`）。深色启动、选 FlatDesign、再切浅色、深色、浅色：每个新 Activity 保持所选样式、
 *      只有一套页面，TabBar 颜色与当前模式一致。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "night")
class DemoAppearanceSwitchTest {

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(2000))

    private fun controller() = CYLTabBarController.cyl_activeTabBarController() ?: error("no tab bar controller")

    private fun pages(activity: MainActivity): List<Fragment> = activity.supportFragmentManager.fragments.filterIsInstance<DemoListFragment>()

    @Test
    fun darkLaunchFlatDesignThenLightDarkLight() {
        val host = Robolectric.buildActivity(MainActivity::class.java).setup().visible()
        idle()
        val pageCount = pages(host.get()).size
        assertEquals("starts in Liquid Glass", CYLEnums.CYLTabBarStyleType.LiquidGlass, controller().tabBarStyleType)
        assertEquals("glass tag lists", true, DemoTabBarStyle.isGlass(host.get()))
        host.get().onOptionsItemSelected(org.robolectric.fakes.RoboMenuItem(1))
        idle()
        assertEquals(CYLEnums.CYLTabBarStyleType.FlatDesign, controller().tabBarStyleType)
        assertEquals("flat tag lists", false, DemoTabBarStyle.isGlass(host.get()))
        for ((qualifiers, dark) in listOf("+notnight" to false, "+night" to true, "+notnight" to false)) {
            RuntimeEnvironment.setQualifiers(qualifiers)
            host.recreate().visible()
            idle()
            val step = "after $qualifiers"
            assertEquals("style $step", CYLEnums.CYLTabBarStyleType.FlatDesign, controller().tabBarStyleType)
            assertEquals("one set of pages $step", pageCount, pages(host.get()).size)
            if (dark) assertEquals("dark bar $step", 0xFF1C1C1E.toInt(), controller().cyl_tabBarBackgroundColor) else assertNull("no dark bar color $step", controller().cyl_tabBarBackgroundColor)
        }
    }
}
