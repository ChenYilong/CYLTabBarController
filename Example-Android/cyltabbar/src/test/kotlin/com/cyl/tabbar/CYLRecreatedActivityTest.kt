package com.cyl.tabbar

import android.graphics.Color
import android.os.Bundle
import android.os.Looper
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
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
 * [EN] A light / dark switch recreates an activity without `configChanges`. With an app that only creates its controller in `onCreate`, the
 *      library keeps one set of pages and the bar color of the current mode.
 * [CN] 未声明 `configChanges` 的 Activity 在切换深浅色时会重建。App 只需在 `onCreate` 中创建控制器，库保持一套页面，TabBar 颜色与当前模式一致。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "night")
class CYLRecreatedActivityTest {

    class Page : Fragment()

    class Host : FragmentActivity() {
        lateinit var controller: CYLTabBarController

        override fun onCreate(savedInstanceState: Bundle?) {
            super.onCreate(savedInstanceState)
            controller = CYLTabBarController(this, mapOf(
                CYLConstants.CYLTabBarControllerViewControllers to listOf(Page(), Page()),
                CYLConstants.CYLTabBarControllerThemeManagerName to "CYLRecreatedActivityTest",
                CYLConstants.CYLTabBarControllerThemes to mapOf(
                    "light" to mapOf(CYLConstants.CYLTabBarItemSelectedTitleColor to "#0000FF"),
                    "dark" to mapOf(CYLConstants.CYLTabBarBackgroundColor to "#000000"),
                ),
                CYLConstants.CYLTabBarControllerThemeIdentifier to "light",
                CYLConstants.CYLTabBarControllerDarkThemeIdentifier to "dark",
                CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(
                    mapOf(CYLConstants.CYLTabBarItemTitle to "A"), mapOf(CYLConstants.CYLTabBarItemTitle to "B")),
            ))
            setContentView(controller.view)
        }
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))

    @Test
    fun darkLaunchThenLightDarkLightKeepsOneSetOfPages() {
        val activity = Robolectric.buildActivity(Host::class.java).setup().visible()
        idle()
        assertEquals(2, activity.get().supportFragmentManager.fragments.filterIsInstance<Page>().size)
        assertEquals(Color.BLACK, activity.get().controller.cyl_tabBarBackgroundColor)
        for ((qualifiers, dark) in listOf("+notnight" to false, "+night" to true, "+notnight" to false)) {
            RuntimeEnvironment.setQualifiers(qualifiers)
            activity.recreate().visible()
            idle()
            assertEquals("pages after $qualifiers", 2, activity.get().supportFragmentManager.fragments.filterIsInstance<Page>().size)
            val color = activity.get().controller.cyl_tabBarBackgroundColor
            if (dark) assertEquals(Color.BLACK, color) else assertNull("no dark color after $qualifiers", color)
        }
    }
}
