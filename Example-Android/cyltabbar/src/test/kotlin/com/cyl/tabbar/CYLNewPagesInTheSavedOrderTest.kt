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
 * [EN] Without a storage key the app holds the order: new pages it sets in its saved order show in that order.
 * [CN] 没有存储键时由 App 保存顺序：App 按其保存的顺序设置的新页面按该顺序显示。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLNewPagesInTheSavedOrderTest {

    private val context = "new-pages-saved-order"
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

    private fun reorderedBarWithoutAKey(): CYLTabBarController {
        val controller = CYLTabBarController(activity, pages, tabs(names), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        controller.cyl_tabOrderStorageKey = null
        controller.cyl_applyTabOrder(userOrder)
        idle()
        assertEquals("the bar is reordered", userOrder, controller.tabBarItems.map { it.title })
        return controller
    }

    @Test
    fun allNewPagesShowInTheOrderGiven() {
        val controller = reorderedBarWithoutAKey()
        val fresh = userOrder.map { CYLPlusSymmetrySupport.Page() }
        controller.setViewControllers(fresh, tabs(userOrder))
        idle()
        assertEquals(userOrder, controller.tabBarItems.map { it.title })
        assertEquals(fresh, controller.viewControllers)
    }

    @Test
    fun twoNewPagesShowInTheOrderGiven() {
        val controller = reorderedBarWithoutAKey()
        val given = ArrayList(controller.viewControllers)
        given[1] = CYLPlusSymmetrySupport.Page()
        given[2] = CYLPlusSymmetrySupport.Page()
        controller.setViewControllers(given, controller.tabBarItemsAttributes)
        idle()
        assertEquals(userOrder, controller.tabBarItems.map { it.title })
        assertEquals(given, controller.viewControllers)
    }
}
