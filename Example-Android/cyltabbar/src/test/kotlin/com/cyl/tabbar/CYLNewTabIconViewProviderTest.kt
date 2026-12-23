package com.cyl.tabbar

import android.content.Context
import android.view.View
import androidx.fragment.app.Fragment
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
 * [EN] A new tab with its own identifier in a reordered bar shows its own icon, not the icon view provider of the tab it replaces.
 * [CN] 已重排的栏中，带有自己标识的新 Tab 显示自己的图标，而不是被替换 Tab 的图标视图 provider。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLNewTabIconViewProviderTest {

    private val context = "new-tab-icon-view-provider"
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

    /** [EN] A provider on `old`, then the app puts the new tab G in its place. [CN] 为 `old` 设置 provider，然后 App 用新 Tab G 取代它。 */
    private fun check(old: String) {
        val controller = CYLTabBarController(activity, pages, tabs(names), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        controller.cyl_tabOrderStorageKey = null
        controller.cyl_applyTabOrder(userOrder)
        idle()
        assertEquals("the bar is reordered", userOrder, controller.tabBarItems.map { it.title })
        controller.setTabBarItemIconViewProvider({ View(activity) }, userOrder.indexOf(old))
        val updated = ArrayList(pages)
        updated[names.indexOf(old)] = CYLPlusSymmetrySupport.Page()
        controller.setViewControllers(updated, tabs(names.map { if (it == old) "G" else it }))
        idle()
        val button = controller.tabBar.tabBarButtonArray.single { it.item.title == "G" }
        assertNull(button.cyl_iconViewProvider)
        assertNull(button.cyl_customIconView)
    }

    @Test
    fun aNewTabOnTheBarShowsItsOwnIcon() = check("B")

    @Test
    fun aNewLastTabShowsItsOwnIcon() = check("F")
}
