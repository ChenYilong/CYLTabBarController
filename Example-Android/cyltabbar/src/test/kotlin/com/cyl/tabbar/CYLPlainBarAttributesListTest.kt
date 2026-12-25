package com.cyl.tabbar

import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] A bar without a plus button keeps the attributes list the app gave, also when it is longer or shorter than the pages, as in
 *      the previous release.
 * [CN] 没有 PlusButton 的栏保留 App 给出的属性列表，即使它比页面多或少，与上一个版本相同。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPlainBarAttributesListTest {

    private val names = listOf("A", "B", "C")
    private lateinit var activity: FragmentActivity
    private lateinit var host: ActivityController<FragmentActivity>

    @After
    fun destroyActivity() {
        host.pause().stop().destroy()
    }

    @Before
    fun setUp() {
        host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        activity = host.get()
    }

    private fun tabs(titles: List<String>) =
        titles.map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it) }

    @Test
    fun aTabHiddenAndShownAgainKeepsItsTitle() {
        val pages = names.map { CYLPlusSymmetrySupport.Page() }
        val controller = CYLTabBarController(activity, pages, tabs(names), CYLEnums.CYLTabBarStyleType.Default, "plain-bar-attributes")
        activity.setContentView(controller.view)
        idle()
        controller.setViewControllers(pages.take(2), controller.tabBarItemsAttributes)
        idle()
        assertEquals(listOf("A", "B"), controller.tabBarItems.map { it.title })
        controller.setViewControllers(pages, controller.tabBarItemsAttributes)
        idle()
        assertEquals(names, controller.tabBarItems.map { it.title })
    }

    @Test
    fun aTabWithoutAttributesStillHasNone() {
        val pages = names.map { CYLPlusSymmetrySupport.Page() }
        val controller = CYLTabBarController(activity, pages, tabs(names), CYLEnums.CYLTabBarStyleType.Default, "plain-bar-attributes")
        activity.setContentView(controller.view)
        idle()
        controller.setViewControllers(pages, tabs(listOf("A", "B")))
        idle()
        assertNull(controller.tabBarItemAttributesAtIndex(2))
    }
}
