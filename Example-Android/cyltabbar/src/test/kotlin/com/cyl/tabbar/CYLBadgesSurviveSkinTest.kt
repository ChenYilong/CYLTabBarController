package com.cyl.tabbar

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] Applying a skin, or updating one tab, makes new tab buttons; the badges set before stay, as on iOS (items are updated in place there, issue #601).
 * [CN] 应用皮肤或更新单个 Tab 会创建新的 Tab 按钮；之前设置的角标保持不变，与 iOS 一致（iOS 原地更新 item，issue #601）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLBadgesSurviveSkinTest : CYLRobolectricTestCase() {

    private fun badgeText(controller: CYLTabBarController, index: Int): String? =
        (controller.tabBar.tabBarButtonArray[index].let { button ->
            button.cylBadge ?: button.badgeAnchorView.cylBadge
        })?.takeIf { it.visibility == android.view.View.VISIBLE }?.text

    private val skin = object : CYLTabBarTheme {
        override fun cyl_userInterfaceStyleForTabBarController(tabBarController: CYLTabBarController) =
            android.content.res.Configuration.UI_MODE_NIGHT_YES
    }

    @Test
    fun aNumberAndADotSurviveASkinAndTheOldButtonsAreGone() = withActivity { activity ->
        val controller = controllerWith(activity, "Home", "Chat", "Me")
        val before = controller.tabBar.tabBarButtonArray.toList()
        controller.tabBarItems[0].cylShowBadgeValue("7", CYLEnums.CYLBadgeAnimationType.None)
        controller.tabBar.tabBarButtonArray[1].badgeValue = ""
        idle()
        controller.cyl_applyTabBarTheme(skin)
        idle()
        val after = controller.tabBar.tabBarButtonArray
        assertFalse("the skin rebuilt the buttons", before[0] === after[0])
        assertEquals("a number", "7", badgeText(controller, 0))
        assertNotNull("a dot", after[1].badgeAnchorView.cylBadge)
        assertTrue("the dot is shown", after[1].isShowingBadge)
        assertEquals("a tab without a badge has none", null, badgeText(controller, 2))
        controller.cyl_applyTabBarTheme(null)
        idle()
        assertEquals("and back", "7", badgeText(controller, 0))
        assertTrue(controller.tabBar.tabBarButtonArray[1].isShowingBadge)
    }

    @Test
    fun aBadgeAndItsStyleSurviveTheUpdateOfOneTab() = withActivity { activity ->
        val controller = controllerWith(activity, "Home", "Chat")
        controller.tabBar.tabBarButtonArray[1].cylBadgeCornerRadius = 2f
        controller.tabBarItems[1].cylShowBadgeValue("12", CYLEnums.CYLBadgeAnimationType.None)
        idle()
        controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "Start"))
        idle()
        assertEquals("12", badgeText(controller, 1))
        val state = controller.tabBar.tabBarButtonArray[1].let { if (it.cylBadge != null) it else it.badgeAnchorView }
        assertEquals("the style moved with it", 2f, state.cylBadge!!.badgeCornerRadius)
    }
}
