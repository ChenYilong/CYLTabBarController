package com.cyl.tabbar

import android.view.View
import androidx.fragment.app.Fragment
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The `CYLTabBar (CYLTabBarControllerExtention)` members and `CYLPlusButtonCurrentWidth()` of the Android API map:
 *      `cyl_selectedControl`, `cyl_visibleControls()`, `cyl_selectedIndex()`, `cyl_hasPlusChildViewController()`.
 * [CN] Android API 对照表中的 `CYLTabBar (CYLTabBarControllerExtention)` 成员与 `CYLPlusButtonCurrentWidth()`。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarParityMembersTest {

    class Page : Fragment()

    private val sevenTitles = arrayOf("Home", "Message", "Find", "Shop", "Video", "Music", "Me")

    private fun controller(activity: androidx.fragment.app.FragmentActivity, vararg titles: String): CYLTabBarController {
        val controller = CYLTabBarController(activity, titles.map { Page() }, attributes(*titles))
        activity.setContentView(controller.view)
        idle()
        return controller
    }

    @Test
    fun selectedControlFollowsTheSelectedTab() = withActivity { activity ->
        val controller = controller(activity, "Home", "Message", "Me")
        val bar = controller.tabBar
        assertSame(bar.tabBarButtonArray[0], bar.cyl_selectedControl)
        assertEquals(0, bar.cyl_selectedIndex())
        bar.tabBarButtonArray[2].performClick()
        idle()
        assertSame(bar.tabBarButtonArray[2], bar.cyl_selectedControl)
        assertEquals(2, bar.cyl_selectedIndex())
        assertEquals(listOf<View>(*bar.tabBarButtonArray.toTypedArray()), bar.cyl_visibleControls())
        assertFalse(bar.cyl_hasPlusChildViewController())
    }

    @Test
    fun selectedControlIsMoreWhileAHiddenTabShows() = withActivity { activity ->
        val controller = controller(activity, *sevenTitles)
        val bar = controller.tabBar
        assertEquals("the four visible tabs, then More", 5, bar.cyl_visibleControls().size)
        assertSame(bar.cyl_moreButton, bar.cyl_visibleControls().last())
        controller.selectedIndex = 6
        idle()
        assertSame(bar.cyl_moreButton, bar.cyl_selectedControl)
        assertEquals(4, bar.cyl_selectedIndex())
    }

    @Test
    fun plusButtonPageIsTheSelectedControl() = withActivity { activity ->
        CYLPlusButton.registerPlusButton(CYLTabBarControllerTest.TestPlusButton)
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), attributes("Home", "Me"), CYLEnums.CYLTabBarStyleType.Default, "plus-test")
        activity.setContentView(controller.view)
        idle()
        val bar = controller.tabBar
        assertTrue(bar.cyl_hasPlusChildViewController())
        bar.plusButton!!.performClick()
        idle()
        assertSame(bar.plusButton, bar.cyl_selectedControl)
        assertTrue("the plus button is not among the visible controls", bar.cyl_visibleControls().none { it === bar.plusButton })
        assertTrue(CYLTabBar.CYLPlusButtonCurrentWidth() >= 0f)
        assertEquals(CYLTabBar.CYLPlusButtonWidth, CYLTabBar.CYLPlusButtonCurrentWidth(), 0f)
        CYLPlusButton.removePlusButtonForTabBarContext("plus-test")
    }

    @Test
    fun currentPlusWidthIsZeroWithoutAPlusButton() = withActivity { activity ->
        controller(activity, "Home", "Me")
        assertEquals(0f, CYLTabBar.CYLPlusButtonCurrentWidth(), 0f)
    }

    @Test
    fun noControllerNoSelectedControl() = withActivity { activity ->
        assertNull(CYLTabBar(activity).cyl_selectedControl)
    }

    @Test
    fun loginStateAndStyleChangesPostTheirNotifications() = withActivity { activity ->
        val controller = controller(activity, "Home", "Me")
        val names = ArrayList<String>()
        val senders = ArrayList<Any?>()
        val token = CYLNotificationCenter.addObserver(null, controller) { names += it.name; senders += it.`object` }
        controller.cyl_loggedIn = true
        controller.cyl_loggedIn = false
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.FlatDesign
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.FlatDesign
        CYLNotificationCenter.removeObserver(token)
        assertEquals(
            listOf(CYLConstants.CYLTabBarLoginStateDidChangeNotification, CYLConstants.CYLTabBarLoginStateDidChangeNotification,
                CYLConstants.CYLTabBarStyleTypeDidChangeNotification),
            names)
        assertTrue(senders.all { it === controller })
    }

    @Test
    fun itemWidthNotificationIsPostedByTheLayout() = withActivity { activity ->
        val posted = ArrayList<Any?>()
        val token = CYLNotificationCenter.addObserver(CYLConstants.CYLTabBarItemWidthDidChangeNotification) { posted += it.`object` }
        val controller = controller(activity, "Home", "Message", "Me")
        CYLNotificationCenter.removeObserver(token)
        assertTrue("posted when the bar was laid out", posted.any { it === controller.tabBar })
    }
}
