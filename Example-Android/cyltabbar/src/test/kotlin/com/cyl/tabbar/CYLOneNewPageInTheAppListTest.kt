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
 * [EN] One new page in the app's own page list, set with the attributes read from a reordered bar: every page keeps its title.
 * [CN] App 自己的页面列表中有一个新页面，并与从已重排的栏读出的属性一起设置：每个页面保持其标题。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLOneNewPageInTheAppListTest {

    private val context = "one-new-page-app-list"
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

    private fun check(keyed: Boolean) {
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
        val updated = ArrayList(pages)
        updated[4] = CYLPlusSymmetrySupport.Page()
        controller.setViewControllers(updated, controller.tabBarItemsAttributes)
        idle()
        assertEquals(names, updated.map { controller.tabBarItems[controller.viewControllers.indexOf(it)].title })
    }

    @Test
    fun withAStoredOrderEveryPageKeepsItsTitle() = check(keyed = true)

    @Test
    fun withoutAKeyEveryPageKeepsItsTitle() = check(keyed = false)
}
