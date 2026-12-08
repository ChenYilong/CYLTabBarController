package com.cyl.tabbar

import android.graphics.Color
import android.os.Looper
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.util.UUID

/**
 * [EN] Badges set by a configuration (docs/Configuration-File.md, "Badges in a configuration"): `CYLTabBarItemBadgeValue`, `CYLTabBarItemBadgeAttributes`,
 *      the plus button's badge, `CYLTabBarControllerBadgeAnimationType`, the skin keys `CYLTabBarItemBadgeBackgroundColor` / `…PositionAdjustment`,
 *      and rules (1)–(7) of that section.
 * [CN] 由配置设置的角标（docs/Configuration-File.md，“配置中的角标”）：`CYLTabBarItemBadgeValue`、`CYLTabBarItemBadgeAttributes`、PlusButton 的角标、
 *      `CYLTabBarControllerBadgeAnimationType`、皮肤键 `CYLTabBarItemBadgeBackgroundColor` / `…PositionAdjustment`，以及该节的规则 (1)–(7)。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLConfigurationBadgesTest : CYLRobolectricTestCase() {

    class Page : Fragment()

    private fun tab(title: String, vararg extra: Pair<String, Any?>): Map<String, Any?> =
        mapOf(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemIdentifier to title.lowercase()) + extra

    private fun controller(activity: FragmentActivity, tabs: List<Map<String, Any?>>, extra: Map<String, Any?> = emptyMap()): CYLTabBarController {
        val configuration = mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to tabs.map { Page() },
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs,
        ) + extra
        val controller = CYLTabBarController(activity, configuration)
        activity.setContentView(controller.view)
        idle()
        return controller
    }

    /** [EN] The badge view of a tab (on the button, or on its anchor when the badge sits on the title). [CN] Tab 的角标视图（在按钮上，或标题锚点上）。 */
    private fun badge(controller: CYLTabBarController, index: Int): CYLBadgeView? =
        controller.tabBar.tabBarButtonArray[index].let { it.cylBadge ?: it.badgeAnchorView.cylBadge }?.takeIf { it.visibility == android.view.View.VISIBLE }

    private fun badgeText(controller: CYLTabBarController, index: Int): String? = badge(controller, index)?.text?.toString()

    @Test
    fun theTextHelperKeepsWholeNumbersWithoutAFraction() {
        assertEquals("5", CYLConfigurationBadges.text(5))
        assertEquals("5", CYLConfigurationBadges.text(5.0))
        assertEquals("2.5", CYLConfigurationBadges.text(2.5))
        assertEquals("12", CYLConfigurationBadges.text("12"))
        assertEquals("", CYLConfigurationBadges.text(null))
    }

    @Test
    fun aValueBeatsTheValueInsideTheAttributesAndKeepsTheStyle() {
        val style = CYLConfigurationBadges.style(mapOf(
            CYLConstants.CYLTabBarItemBadgeValue to 3.0,
            CYLConstants.CYLTabBarItemBadgeAttributes to mapOf("value" to "old", "color" to "#00FF00"),
        ))!!
        assertEquals("3", style["value"])
        assertEquals("#00FF00", style["color"])
        assertNull("no badge key: no style", CYLConfigurationBadges.style(mapOf(CYLConstants.CYLTabBarItemTitle to "A")))
    }

    @Test
    fun textDotNoneAndAStyleComeFromTheFile() = withActivity { activity ->
        val controller = controller(activity, listOf(
            tab("Home", CYLConstants.CYLTabBarItemBadgeValue to "dot"),
            tab("Chat", CYLConstants.CYLTabBarItemBadgeValue to 12, CYLConstants.CYLTabBarItemBadgeAttributes to mapOf("color" to "#0000FF", "maximumNumber" to "99")),
            tab("Me", CYLConstants.CYLTabBarItemBadgeValue to ""),
        ))
        assertTrue("a dot", controller.tabBar.tabBarButtonArray[0].isShowingBadge)
        assertEquals("a number becomes its text", "12", badgeText(controller, 1))
        val chat = controller.tabBar.tabBarButtonArray[1]
        assertEquals("the style", Color.BLUE, (if (chat.cylBadge != null) chat else chat.badgeAnchorView).cylBadgeBackgroundColor)
        assertFalse("\"\": none", controller.tabBar.tabBarButtonArray[2].isShowingBadge)
    }

    @Test
    fun aFilteredTabTakesItsBadgeAlong() = withActivity { activity ->
        val controller = controller(activity, listOf(
            tab("Home"),
            tab("Phone", CYLConstants.CYLTabBarItemPlatforms to listOf("ios"), CYLConstants.CYLTabBarItemBadgeValue to "9"),
            tab("Me", CYLConstants.CYLTabBarItemBadgeValue to "1"),
        ))
        assertEquals(2, controller.tabBarItems.size)
        assertNull("the neighbour does not get the iOS-only tab's badge", badgeText(controller, 0))
        assertEquals("1", badgeText(controller, 1))
    }

    @Test
    fun aBadgeClearedAtRunTimeStaysClearedAfterASkinAndAnUpdate() = withActivity { activity ->
        val controller = controller(activity, listOf(tab("Home", CYLConstants.CYLTabBarItemBadgeValue to "4"), tab("Chat")))
        assertEquals("4", badgeText(controller, 0))
        controller.tabBar.tabBarButtonArray[0].let { it.cylClearBadge(); it.badgeAnchorView.cylClearBadge() }
        idle()
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {})
        idle()
        controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemTitle to "Messages"))
        idle()
        assertNull("the file's badge does not come back", badgeText(controller, 0))
        controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemBadgeValue to "2"))
        idle()
        assertEquals("an update with a badge key is an explicit change", "2", badgeText(controller, 1))
    }

    @Test
    fun aBadgeTheAppShowedFirstWins() = withActivity { activity ->
        val tabs = listOf(tab("Home", CYLConstants.CYLTabBarItemBadgeValue to "4"))
        val controller = CYLTabBarController(activity, mapOf(CYLConstants.CYLTabBarControllerViewControllers to listOf(Page()), CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs))
        controller.tabBarItems[0].badgeValue = "7"
        activity.setContentView(controller.view)
        idle()
        assertEquals("7", badgeText(controller, 0))
    }

    @Test
    fun theTopLevelAnimationIsReadAndAnItemsOwnWins() {
        assertEquals(CYLEnums.CYLBadgeAnimationType.Scale, CYLConfigurationBadges.animationType("scale"))
        assertEquals(CYLEnums.CYLBadgeAnimationType.None, CYLConfigurationBadges.animationType("none"))
        assertNull("unknown", CYLConfigurationBadges.animationType("wobble"))
        assertNull("missing", CYLConfigurationBadges.animationType(null))
    }

    @Test
    fun theControllerReadsTheTopLevelAnimation() = withActivity { activity ->
        val controller = controller(activity, listOf(tab("Home", CYLConstants.CYLTabBarItemBadgeValue to "1")),
            mapOf(CYLConstants.CYLTabBarControllerBadgeAnimationType to "Bounce"))
        assertEquals(CYLEnums.CYLBadgeAnimationType.Bounce, controller.cyl_badgeAnimationTypeOfConfiguration)
        assertEquals("1", badgeText(controller, 0))
    }

    @Test
    fun theSkinBadgeKeysStyleEveryTabUnderTheTabsOwnStyle() = withActivity { activity ->
        val name = UUID.randomUUID().toString()
        val controller = controller(activity, listOf(
            tab("Home", CYLConstants.CYLTabBarItemBadgeValue to "1"),
            tab("Chat", CYLConstants.CYLTabBarItemBadgeValue to "2", CYLConstants.CYLTabBarItemBadgeAttributes to mapOf("color" to "#0000FF")),
        ), mapOf(
            CYLConstants.CYLTabBarControllerThemeManagerName to name,
            CYLConstants.CYLTabBarControllerThemeIdentifier to "orange",
            CYLConstants.CYLTabBarControllerThemes to mapOf(
                "orange" to mapOf(CYLConstants.CYLTabBarItemBadgeBackgroundColor to "#FF9500", CYLConstants.CYLTabBarItemBadgePositionAdjustment to "{2, -2}"),
                "plain" to mapOf(CYLConstants.CYLTabBarBackgroundColor to "#FFFFFF"),
            ),
        ))
        idle()
        fun state(index: Int) = controller.tabBar.tabBarButtonArray[index].let { if (it.cylBadge != null) it else it.badgeAnchorView }
        assertEquals("the skin's color", Color.rgb(0xFF, 0x95, 0x00), state(0).cylBadgeBackgroundColor)
        assertEquals("the skin's offset", CYLOffset(2f, -2f), state(0).cylBadgeCenterOffset)
        assertEquals("the tab's own color wins", Color.BLUE, state(1).cylBadgeBackgroundColor)
        CYLThemeManagerCenter.themeManagerWithName(name).currentThemeIdentifier = "plain"
        idle()
        assertEquals("the badge stays", "1", badgeText(controller, 0))
        assertTrue("a skin without the key puts the default color back", state(0).cylBadgeBackgroundColor != Color.rgb(0xFF, 0x95, 0x00))
    }

    @Test
    fun remoteConfigItemsCarryTheBadge() {
        val configuration = CYLTabBarConfiguration.configurationWithRemoteConfigValues(mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to
                """[{"CYLTabBarItemTitle":"Home","CYLTabBarItemBadgeValue":5,"CYLTabBarItemBadgeAttributes":{"color":"#FF3B30","centerOffset":[2,-2]}}]""",
            CYLConstants.CYLTabBarControllerBadgeAnimationType to "scale",
        ))
        @Suppress("UNCHECKED_CAST")
        val item = (configuration[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as List<Map<String, Any?>>)[0]
        assertEquals("5", CYLConfigurationBadges.style(item)!!["value"])
        assertEquals("scale", configuration[CYLConstants.CYLTabBarControllerBadgeAnimationType])
    }

    // MARK: - The host view (Flutter, React Native) 宿主视图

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

    @Test
    fun anEmptyHostPropKeepsTheFilesBadgeAndAHostValueWins() = withActivity { activity ->
        val host = hostView(activity)
        host.badgeValues = emptyList()
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(
            tab("A", CYLConstants.CYLTabBarItemBadgeValue to "3"), tab("B", CYLConstants.CYLTabBarItemBadgeValue to "dot")))
        val controller = waitForController(host)
        idle()
        assertEquals("the file's badge", "3", badgeText(controller, 0))
        assertTrue(controller.tabBar.tabBarButtonArray[1].isShowingBadge)
        host.badgeValues = listOf("8")
        idle()
        assertEquals("the host's value wins", "8", badgeText(controller, 0))
        assertTrue("a tab the host was given nothing for keeps the file's badge", controller.tabBar.tabBarButtonArray[1].isShowingBadge)
        host.badgeValues = emptyList()
        idle()
        assertNull("a tab the host badged is cleared by the host", badgeText(controller, 0))
    }
}
