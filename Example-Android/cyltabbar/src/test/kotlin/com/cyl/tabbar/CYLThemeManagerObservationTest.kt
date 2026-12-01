package com.cyl.tabbar

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.util.UUID

/**
 * [EN] Which theme managers drive a tab bar, as on iOS: the bar's own (`cyl_themeManager`) with any theme, another one only with a
 *      tab bar theme. A bar whose configuration names its own manager still takes a skin chosen on the default manager.
 * [CN] 哪些主题管理器决定 TabBar（与 iOS 一致）：TabBar 自己的（`cyl_themeManager`）任意主题生效，其他管理器仅 TabBar 主题生效。
 *      配置指定了自己管理器的 TabBar，仍然接受默认管理器上选择的皮肤。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLThemeManagerObservationTest {

    class Page : Fragment()

    private class Skin(private val color: Int) : CYLTabBarTheme {
        override fun cyl_customizeTabBarController(tabBarController: CYLTabBarController) {
            tabBarController.cyl_tabBarBackgroundColor = color
        }
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    @Test
    fun aBarWithItsOwnManagerTakesASkinOfTheDefaultManagerAndOnlyATabBarSkinOfAnother() {
        val name = UUID.randomUUID().toString()
        val host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        val controller = CYLTabBarController(host.get(), mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to listOf(Page(), Page()),
            CYLConstants.CYLTabBarControllerThemeManagerName to name,
            CYLConstants.CYLTabBarControllerThemes to mapOf("day" to mapOf(CYLConstants.CYLTabBarBackgroundColor to "#112233")),
            CYLConstants.CYLTabBarControllerThemeIdentifier to "day",
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(
                mapOf(CYLConstants.CYLTabBarItemTitle to "A"), mapOf(CYLConstants.CYLTabBarItemTitle to "B")),
        ))
        host.get().setContentView(controller.view)
        idle()
        fun background() = (controller.tabBar.background as ColorDrawable).color
        assertEquals(Color.parseColor("#112233"), background())

        val identifier = UUID.randomUUID().toString()
        val manager = CYLThemeManager.defaultManager
        val before = manager.currentThemeIdentifier
        try {
            manager.addThemeIdentifier(identifier, Skin(Color.GREEN))
            manager.currentThemeIdentifier = identifier
            idle()
            assertEquals("a tab bar skin of the default manager", Color.GREEN, background())

            manager.addThemeIdentifier("$identifier-plain", Any())
            manager.currentThemeIdentifier = "$identifier-plain"
            idle()
            assertEquals("another manager's theme that is no tab bar skin changes nothing", Color.GREEN, background())
        } finally {
            manager.currentThemeIdentifier = before
            idle()
            host.pause().stop().destroy()
        }
    }
}
