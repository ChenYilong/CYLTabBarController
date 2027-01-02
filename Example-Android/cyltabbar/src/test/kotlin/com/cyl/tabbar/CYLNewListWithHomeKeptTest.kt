package com.cyl.tabbar

import android.content.Context
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] A reordered bar that gets a new list with only the first page kept shows the order of that list.
 * [CN] 已重排的栏收到只保留第一个页面的新列表时，按该列表的顺序显示。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLNewListWithHomeKeptTest {

    private val context = "new-list-home-kept"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private val userOrder = listOf("A", "E", "B", "C", "D", "F")
    private lateinit var activity: FragmentActivity
    private lateinit var host: ActivityController<FragmentActivity>
    private lateinit var pages: List<Fragment>

    @After
    fun destroyActivity() {
        host.pause().stop().destroy()
    }

    @Before
    fun setUp() {
        host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        activity = host.get()
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
        pages = names.map { CYLPlusSymmetrySupport.Page() }
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun tabs(titles: List<String>) =
        titles.map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it) }

    private fun bar(keyed: Boolean): CYLTabBarController {
        if (keyed) {
            activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit()
                .putString("cyl.tabOrder.CYLTabBarController", """["A","E","B","C","D","F"]""").commit()
        }
        val controller = CYLTabBarController(activity, pages, tabs(names), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        if (!keyed) {
            controller.cyl_tabOrderStorageKey = null
            controller.cyl_applyTabOrder(userOrder)
            idle()
        }
        assertEquals("the bar is reordered", userOrder, controller.tabBarItems.map { it.title })
        return controller
    }

    private fun CYLTabBarController.setHomeAndNewTabs(titles: List<String>) {
        setViewControllers(listOf(pages[0]) + List(titles.size - 1) { CYLPlusSymmetrySupport.Page() }, tabs(titles))
        idle()
    }

    @Test
    fun fiveNewTabsShowInTheOrderGiven() {
        val controller = bar(keyed = true)
        val given = listOf("A", "X", "Y", "Z", "W", "V")
        controller.setHomeAndNewTabs(given)
        assertEquals(given, controller.tabBarItems.map { it.title })
    }

    @Test
    fun withoutAKeyFiveNewTabsShowInTheOrderGiven() {
        val controller = bar(keyed = false)
        val given = listOf("A", "X", "Y", "Z", "W", "V")
        controller.setHomeAndNewTabs(given)
        assertEquals(given, controller.tabBarItems.map { it.title })
    }

    @Test
    fun withoutAKeyNewPagesInANewOrderShowThatOrder() {
        val controller = bar(keyed = false)
        val given = listOf("A", "D", "C", "B", "E", "F")
        controller.setHomeAndNewTabs(given)
        assertEquals(given, controller.tabBarItems.map { it.title })
    }
}
