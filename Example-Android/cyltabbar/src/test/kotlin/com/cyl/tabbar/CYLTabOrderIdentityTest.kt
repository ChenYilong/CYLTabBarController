package com.cyl.tabbar

import android.content.Context
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] What belongs to a tab goes with it when the order changes: the app's views on its button, an icon from a URL, a
 *      configuration badge and a tap that waits for a login.
 * [CN] 顺序改变时属于 Tab 的内容随之移动：App 放在按钮上的视图、来自 URL 的图标、配置角标以及等待登录的点击。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabOrderIdentityTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()

    @After
    fun destroyActivities() {
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    private val context = "tab-order-identity"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private val userOrder = listOf("A", "E", "B", "C", "D", "F")
    private val stored = """["A","E","B","C","D","F"]"""
    private val appAttributes = names.map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it) }
    private lateinit var activity: FragmentActivity
    private val pages = names.map { CYLPlusSymmetrySupport.Page() }
    private val preferences get() = activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE)

    @Before
    fun setUp() {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        preferences.edit().clear().commit()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun make(attributes: List<Map<String, Any?>> = appAttributes) =
        CYLTabBarController(activity, pages, attributes, CYLEnums.CYLTabBarStyleType.Default, context)

    private fun show(controller: CYLTabBarController): CYLTabBarController {
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        return controller
    }

    private fun CYLTabBarController.titles() = tabBarItems.map { it.title }

    private fun find(view: View, description: String): View? =
        if (view.contentDescription?.toString() == description) view
        else (view as? ViewGroup)?.let { group -> (0 until group.childCount).firstNotNullOfOrNull { find(group.getChildAt(it), description) } }

    @Test
    fun aCoverAReplacedIconAndAnIconProviderMoveWithTheirTab() {
        val controller = show(make())
        val bar = controller.tabBar
        val cover = View(activity)
        val icon = View(activity)
        bar.cyl_tabBarButtonWithTabIndex(1)!!.cyl_coverView = cover
        bar.cyl_tabBarButtonWithTabIndex(2)!!.cyl_replaceTabImageViewWithNewView(icon, true)
        controller.setTabBarItemIconViewProvider({ _ -> View(activity) }, 3)
        controller.cyl_applyTabOrder(userOrder)
        idle()
        fun tabsWhere(matches: (CYLTabBarItemButton) -> Boolean) = bar.tabBarButtonArray.filter(matches).map { it.item.title }
        assertEquals(listOf("B"), tabsWhere { cover.parent === it })
        assertEquals(listOf("C"), tabsWhere { icon.parent === it })
        assertEquals(listOf("D"), tabsWhere { it.cyl_customIconView != null })
    }

    @Test
    fun aUrlIconGoesToItsTabWhenTheOwnKeyHasAnOrder() {
        val png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
        val file = java.io.File.createTempFile("tab-icon", ".png")
        file.deleteOnExit()
        file.writeBytes(java.util.Base64.getDecoder().decode(png))
        preferences.edit().putString("own", stored).commit()
        val controller = make(appAttributes.map {
            if (it[CYLConstants.CYLTabBarItemTitle] == "C") it + (CYLConstants.CYLTabBarItemImageURL to file.absolutePath) else it
        })
        controller.cyl_tabOrderStorageKey = "own"
        show(controller)
        assertEquals(userOrder, controller.titles())
        // [EN] The icon is read on the library's own thread and set on the main one. [CN] 图标在库的线程读取，在主线程设置。
        repeat(200) {
            if (controller.tabBarItems.none { it.image != null }) {
                Thread.sleep(20)
                idle()
            }
        }
        assertEquals(listOf("C"), controller.tabBarItems.filter { it.image != null }.map { it.title })
    }

    @Test
    fun aConfigurationBadgeGoesToItsTabWhenTheOwnKeyHasAnOrder() {
        preferences.edit().putString("own", stored).commit()
        val controller = CYLTabBarController(activity, mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to pages,
            CYLConstants.CYLTabBarControllerContext to context,
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to appAttributes.map {
                if (it[CYLConstants.CYLTabBarItemTitle] == "B") it + (CYLConstants.CYLTabBarItemBadgeValue to "7") else it
            },
        ))
        controller.cyl_tabOrderStorageKey = "own"
        show(controller)
        assertEquals(userOrder, controller.titles())
        assertEquals(listOf("B"), controller.tabBar.tabBarButtonArray.filter { it.cylIsShowBadge() }.map { it.item.title })
    }

    @Test
    fun aLoginThatChangesTheKeySelectsTheTappedTab() {
        preferences.edit().putString("user-1", stored).commit()
        val controller = show(make())
        val reported = mutableListOf<Fragment>()
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController) {
                reported.add(viewController)
            }
        }
        controller.cyl_loginRequiredTabBarItemIdentifiers = listOf("C")
        controller.cyl_presentLoginBlock = { bar, _, finish ->
            bar.cyl_tabOrderStorageKey = "user-1"
            finish(true)
        }
        controller.cyl_tabButtonTapped(controller.tabBar.cyl_tabBarButtonWithTabIndex(2)!!)
        idle()
        assertEquals(userOrder, controller.titles())
        assertEquals(listOf<Fragment>(pages[2]), reported)
        assertEquals(pages[2], controller.selectedViewController)
    }

    @Test
    fun aRowOfTheTabSelectedBeforeLeavesThePlusPage() {
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, CYLPlusSymmetrySupport.Page(), true))
        val controller = show(make())
        controller.selectedIndex = 1
        controller.cyl_plusButtonTapped(controller.tabBar.plusButton!!)
        idle()
        assertTrue(controller.tabBar.plusButtonActive)
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        idle()
        find(controller.cyl_moreSheet.layerView!!, "B")!!.performClick()
        idle()
        assertFalse(controller.tabBar.plusButtonActive)
        assertFalse(pages[1].isHidden)
    }
}
