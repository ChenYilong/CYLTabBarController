package com.cyl.tabbar

import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import android.view.View
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import com.cyl.animateditem.cyl_styleConfiguration
import com.cyl.animateditem.cyl_userInterfaceStyle
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File
import java.util.UUID

/**
 * [EN] A skin's own interface style (`CYLTabBarUserInterfaceStyle`, `cyl_userInterfaceStyleForTabBarController`), as on iOS:
 *      a dark skin makes the bar and its views resolve like Dark Mode while the system is light. It styles the bar only.
 * [CN] 皮肤自己的界面样式（`CYLTabBarUserInterfaceStyle`、`cyl_userInterfaceStyleForTabBarController`），与 iOS 一致：系统为浅色时，深色皮肤让 TabBar
 *      及其视图按深色模式解析。只影响 TabBar。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLSkinUserInterfaceStyleTest {

    class Page : Fragment()

    private val darkImage = ColorDrawable(Color.GREEN)
    private val lightImage = ColorDrawable(Color.RED)

    private fun configuration(managerName: String, day: Map<String, Any?>, night: Map<String, Any?>): Map<String, Any?> = mapOf(
        CYLConstants.CYLTabBarControllerViewControllers to listOf(Page(), Page()),
        CYLConstants.CYLTabBarControllerThemeManagerName to managerName,
        CYLConstants.CYLTabBarControllerThemes to mapOf("day" to day, "night" to night, "plain" to emptyMap<String, Any?>()),
        CYLConstants.CYLTabBarControllerThemeIdentifier to "day",
        CYLConstants.CYLTabBarControllerDarkThemeIdentifier to "night",
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(
            mapOf(CYLConstants.CYLTabBarItemTitle to "A", CYLConstants.CYLTabBarItemImage to lightImage, CYLConstants.CYLTabBarItemDarkImage to darkImage),
            mapOf(CYLConstants.CYLTabBarItemTitle to "B"),
        ),
    )

    private fun View.isNight() = (cyl_styleConfiguration().uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun withBar(day: Map<String, Any?> = emptyMap(), night: Map<String, Any?> = emptyMap(), test: (CYLTabBarController, CYLThemeManager) -> Unit) {
        val name = UUID.randomUUID().toString()
        val host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        val controller = CYLTabBarController(host.get(), configuration(name, day, night))
        host.get().setContentView(controller.view)
        idle()
        test(controller, CYLThemeManagerCenter.themeManagerWithName(name))
        host.pause().stop().destroy()
    }

    private fun CYLTabBarController.background() = (tabBar.background as ColorDrawable).color

    private fun assertBar(controller: CYLTabBarController, dark: Boolean, message: String) {
        assertEquals("$message: bar", dark, controller.tabBar.isNight())
        for (button in controller.tabBar.tabBarButtonArray) {
            assertEquals("$message: tab button", dark, button.isNight())
            assertEquals("$message: icon view", dark, button.iconView.isNight())
        }
        assertSame("$message: image", if (dark) darkImage else lightImage, controller.tabBar.tabBarButtonArray[0].item.image)
    }

    @Test
    fun theDarkSkinWithoutTheKeyIsDarkInALightSystemAndAnUnstyledSkinRestores() = withBar { controller, manager ->
        assertBar(controller, false, "base skin")
        val lightBackground = controller.background()
        repeat(2) {
            manager.currentThemeIdentifier = "night"
            idle()
            assertEquals("the skin the app chose stays", "night", manager.currentThemeIdentifier)
            assertBar(controller, true, "dark skin")
            assertNotEquals("the bar background follows the skin", lightBackground, controller.background())
            assertEquals("the activity keeps the system theme", Configuration.UI_MODE_NIGHT_NO,
                controller.activity.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK)
            manager.currentThemeIdentifier = "plain"
            idle()
            assertBar(controller, false, "unstyled skin")
            assertEquals(lightBackground, controller.background())
        }
    }

    /**
     * [EN] On Liquid Glass (the LiquidGlass style) a skin's interface style has no effect and the system's decides, as on iOS
     *      (`applyThemeInterfaceStyle`); FlatDesign keeps honouring it.
     * [CN] 液态玻璃（非扁平样式）上皮肤的界面样式不生效，由系统决定，与 iOS（`applyThemeInterfaceStyle`）一致；经典样式与扁平样式仍然使用它。
     */
    @Test
    fun liquidGlassIgnoresTheSkinStyleAndFlatDesignKeepsIt() = withBar { controller, manager ->
        fun tints() = listOf(true, false).map { controller.tabBar.tabBarButtonArray[if (it) 0 else 1].titleColor(it, controller.tabBar) }
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        idle()
        val light = tints()
        manager.currentThemeIdentifier = "night"
        idle()
        assertBar(controller, false, "dark skin on glass in a light system")
        assertEquals("tints follow the system, not the skin", light, tints())
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.FlatDesign
        idle()
        assertBar(controller, true, "the same skin on FlatDesign")
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        idle()
        assertBar(controller, false, "back to glass")
        manager.currentThemeIdentifier = "plain"
        idle()
        assertEquals(light, tints())
    }

    @Test
    fun theDarkSkinInheritsAnExplicitStyleOfTheBaseSkin() = withBar(day = mapOf(CYLConstants.CYLTabBarUserInterfaceStyle to "light")) { controller, manager ->
        manager.currentThemeIdentifier = "night"
        idle()
        assertBar(controller, false, "inherited light")
    }

    @Test
    @Config(qualifiers = "+night")
    fun anExplicitLightSkinStaysLightInADarkSystem() = withBar(night = mapOf(CYLConstants.CYLTabBarUserInterfaceStyle to "Light")) { controller, manager ->
        assertEquals("night", manager.currentThemeIdentifier)
        assertBar(controller, false, "explicit light")
        manager.currentThemeIdentifier = "plain"
        idle()
        assertBar(controller, true, "unstyled skin follows the system")
    }

    @Test
    fun aCoverDrawsItsDarkImageWhileTheBarIsDark() = withBar { controller, manager ->
        val light = ColorDrawable(Color.YELLOW)
        val dark = ColorDrawable(Color.BLUE)
        val context = controller.activity
        val paired = CYLTabBarCoverImageView(context, light, dark)
        val single = CYLTabBarCoverImageView(context, light)
        controller.tabBar.tabBarButtonArray[0].cyl_coverView = paired
        controller.tabBar.tabBarButtonArray[1].cyl_coverView = single
        idle()
        assertSame("light system", light, paired.drawable)
        manager.currentThemeIdentifier = "night"
        idle()
        assertSame("dark skin in a light system", dark, paired.drawable)
        assertSame("no dark image", light, single.drawable)
        manager.currentThemeIdentifier = "plain"
        idle()
        assertSame("unstyled skin", light, paired.drawable)
        RuntimeEnvironment.setQualifiers("+night")
        controller.tabBar.dispatchConfigurationChanged(context.resources.configuration)
        idle()
        assertSame("dark system", dark, paired.drawable)
    }

    /** [EN] The style never feeds the choice of skin: a system change still switches it. [CN] 样式从不影响皮肤选择：系统变化时仍会切换皮肤。 */
    @Test
    fun aSystemChangeStillSwitchesTheSkin() = withBar(day = mapOf(CYLConstants.CYLTabBarUserInterfaceStyle to "dark"),
                                                     night = mapOf(CYLConstants.CYLTabBarUserInterfaceStyle to "light")) { controller, manager ->
        assertEquals("day", manager.currentThemeIdentifier)
        assertBar(controller, true, "styled base skin")
        RuntimeEnvironment.setQualifiers("+night")
        controller.tabBar.dispatchConfigurationChanged(controller.activity.resources.configuration)
        idle()
        assertEquals("night", manager.currentThemeIdentifier)
        assertBar(controller, false, "styled dark-mode skin")
    }

    /** [EN] One skin named as both the base and the dark skin is not dark by that alone; an explicit "dark" still is (same on iOS). [CN] 同时作为基础与深色皮肤的皮肤不因此为深色；显式 "dark" 仍为深色（与 iOS 相同）。 */
    @Test
    fun oneSkinForBothModesIsNotDarkByThatAlone() {
        fun styleOf(skin: Map<String, Any?>): Int {
            val configuration = mapOf(
                CYLConstants.CYLTabBarControllerThemes to mapOf("both" to skin),
                CYLConstants.CYLTabBarControllerThemeIdentifier to "both",
                CYLConstants.CYLTabBarControllerDarkThemeIdentifier to "both",
                CYLConstants.CYLTabBarControllerThemeManagerName to UUID.randomUUID().toString(),
                CYLConstants.CYLTabBarControllerViewControllers to listOf(Page()),
                CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(mapOf(CYLConstants.CYLTabBarItemTitle to "A")),
            )
            val host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
            val controller = CYLTabBarController(host.get(), configuration)
            host.get().setContentView(controller.view)
            idle()
            val style = controller.tabBar.cyl_userInterfaceStyle
            host.pause().stop().destroy()
            return style
        }
        assertEquals(Configuration.UI_MODE_NIGHT_UNDEFINED, styleOf(emptyMap()))
        assertEquals(Configuration.UI_MODE_NIGHT_YES, styleOf(mapOf(CYLConstants.CYLTabBarUserInterfaceStyle to "dark")))
    }

    /** [EN] A skin from code gives its style through the theme method. [CN] 代码中的皮肤通过主题方法给出样式。 */
    @Test
    fun aThemeFromCodeGivesItsStyle() = withBar { controller, _ ->
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
            override fun cyl_userInterfaceStyleForTabBarController(tabBarController: CYLTabBarController) = Configuration.UI_MODE_NIGHT_YES
        })
        idle()
        assertBar(controller, true, "theme method")
        controller.cyl_applyTabBarTheme(null)
        idle()
        assertBar(controller, false, "no theme")
    }

    /**
     * [EN] Guard: bar code reads night mode only through `cyl_styleConfiguration`. The listed reads choose a skin or belong to the app's pages.
     * [CN] 守卫：TabBar 代码只通过 `cyl_styleConfiguration` 读取夜间模式。列出的读取用于选择皮肤或属于应用页面。
     */
    @Test
    fun barCodeDoesNotReadTheSystemNightModeDirectly() {
        val roots = listOf("src/main/kotlin", "../cylanimateditem/src/main/kotlin").map { File(it) }
        // [EN] Controller: the skin choice from the system theme (twice) and the image context. Bar: the system configuration handed to the
        //      children, which style it. Extention: the context-only form of `CYLUserInterface.isDark` (the view form uses the skin). Badge extensions: the sample rows. Component: public forms and unused default arguments.
        // [CN] 控制器：按系统主题选择皮肤（两处）与图片 Context。TabBar：交给子视图的系统配置（子视图自行套用样式）。角标扩展：示例行。组件：公开形式与未使用的默认参数。
        val allowed = mapOf("CYLTabBarController.kt" to 3, "CYLTabBar.kt" to 1, "CYLTabBarControllerExtention.kt" to 1, "CYLBadgeExtensions.kt" to 1,
            "CYLAnimatedItemBuiltInColors.kt" to 5, "CYLAnimatedItemBackgroundRenderer.kt" to 1, "CYLGlassEdge.kt" to 1)
        val found = HashMap<String, Int>()
        for (file in roots.flatMap { root -> root.walk().filter { it.extension == "kt" }.toList() }) {
            val reads = file.readLines().count { line ->
                val code = line.trim()
                !code.startsWith("*") && !code.startsWith("//") && "resources.configuration" in code &&
                    "cyl_styleConfiguration" !in code && "ConfigurationCompat" !in code
            }
            if (reads > (allowed[file.name] ?: 0)) found[file.name] = reads
        }
        assertEquals(emptyMap<String, Int>(), found)
    }
}
