package com.cyl.tabbar.demo

import android.os.Looper
import android.view.View
import android.view.ViewGroup
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLTabBar
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] The two tab bars of the C16 screen follow the chosen style, Liquid Glass or FlatDesign.
 * [CN] C16 界面的两个 TabBar 跟随所选样式（液态玻璃或扁平样式）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class DemoTwoTabBarsTest {

    private fun bars(view: View): List<CYLTabBar> = when (view) {
        is CYLTabBar -> listOf(view)
        is ViewGroup -> (0 until view.childCount).flatMap { bars(view.getChildAt(it)) }
        else -> emptyList()
    }

    private fun styles(): List<CYLEnums.CYLTabBarStyleType?> {
        val activity = Robolectric.buildActivity(TwoTabBarsActivity::class.java).setup().visible().get()
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(2000))
        return bars(activity.window.decorView).map { it.tabBarController()?.tabBarStyleType }
    }

    @Test
    fun bothBarsFollowTheChosenStyle() {
        for (style in listOf(CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign)) {
            DemoTabBarStyle.save(RuntimeEnvironment.getApplication(), style)
            assertEquals(listOf(style, style), styles())
        }
    }
}
