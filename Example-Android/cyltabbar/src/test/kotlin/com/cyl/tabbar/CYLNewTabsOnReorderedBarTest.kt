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
 * [EN] A new set of tabs that keeps only the first page of a reordered bar is the app's new order, not the list as shown.
 * [CN] 只保留已重排栏第一个页面的一组新 Tab 是 App 的新顺序，而不是按显示顺序给出的列表。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLNewTabsOnReorderedBarTest {

    private val context = "new-tabs-on-reordered-bar"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private val userOrder = listOf("A", "E", "B", "C", "D", "F")
    private val pages = names.map { CYLPlusSymmetrySupport.Page() }
    private lateinit var activity: FragmentActivity
    private lateinit var host: ActivityController<FragmentActivity>
    private val preferences get() = activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE)

    @After
    fun destroyActivity() {
        host.pause().stop().destroy()
    }

    @Before
    fun setUp() {
        host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        activity = host.get()
        preferences.edit().clear().commit()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() {
        CYLPlusButton.removePlusButtonForTabBarContext(context)
    }

    private fun tabs(titles: List<String>): List<Map<String, Any?>> =
        titles.map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it) }

    private fun show(): CYLTabBarController {
        val controller = CYLTabBarController(activity, pages, tabs(names), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        return controller
    }

    private fun CYLTabBarController.titles() = tabBarItems.map { it.title }

    private fun CYLTabBarController.setNew(titles: List<String>) {
        val next = listOf<Fragment>(pages[0]) + List(titles.size - 1) { CYLPlusSymmetrySupport.Page() }
        setViewControllers(next, tabs(titles))
        idle()
    }

    @Test
    fun newTabsWithNewIdentifiersKeepTheOrderOfTheApp() {
        preferences.edit().putString("cyl.tabOrder.CYLTabBarController", """["A","E","B","C","D","F"]""").commit()
        val controller = show()
        assertEquals("the bar is reordered", userOrder, controller.titles())
        val next = listOf("A", "X", "Y", "Z", "W", "V")
        controller.setNew(next)
        assertEquals(next, controller.titles())
    }

    @Test
    fun withoutAKeyNewPagesInANewOrderShowThatOrder() {
        val controller = show()
        controller.cyl_tabOrderStorageKey = null
        controller.cyl_applyTabOrder(userOrder)
        idle()
        assertEquals("the bar is reordered", userOrder, controller.titles())
        val next = listOf("A", "F", "E", "D", "C", "B")
        controller.setNew(next)
        assertEquals(next, controller.titles())
    }
}
