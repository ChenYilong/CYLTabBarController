package com.cyl.tabbar

import android.content.Context
import android.os.Looper
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] The order of the tabs on a real bar (docs/More-Sheet.md, "Saving and applying"): eligibility, the stored order at launch and
 *      after the tabs are set again, the selected tab by identity, reset and the reports.
 * [CN] 真实栏上的 Tab 顺序（docs/More-Sheet.md「Saving and applying」）：是否允许排序、启动与重新设置 Tab 后的存储顺序、按对象保持选中、还原与上报。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabOrderApplyTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()

    @After
    fun destroyActivities() {
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    class Page : Fragment()

    private val context = "tab-order"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private lateinit var activity: FragmentActivity
    private val reports = mutableListOf<List<String>>()

    private val preferences get() = activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE)
    private val key = "cyl.tabOrder.CYLTabBarController"

    @Before
    fun setUp() {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        preferences.edit().clear().commit()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun store(text: String) = preferences.edit().putString(key, text).commit()

    private fun attributes(identifiers: List<String?>) = identifiers.mapIndexed { index, identifier ->
        mutableMapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to names[index]).apply {
            if (identifier != null) put(CYLConstants.CYLTabBarItemIdentifier, identifier)
        }
    }

    private fun build(identifiers: List<String?> = names): CYLTabBarController {
        val controller = CYLTabBarController(activity, names.map { Page() }, attributes(identifiers), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        shadowOf(Looper.getMainLooper()).idle()
        controller.cyl_didReorderTabsBlock = { _, order -> reports.add(order) }
        return controller
    }

    private fun CYLTabBarController.titles() = tabBarItems.map { it.title }

    @Test
    fun afterAReorderTheIndexMembersReportThePlaceShownNotTheAppsPlace() {
        val controller = build()
        val app = controller.viewControllers.toList()
        controller.selectedIndex = 1
        val moved = listOf("A", "E", "B", "C", "D", "F")
        controller.cyl_didMoveTabs(names, moved, names)
        controller.cyl_applyTabOrder(moved)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("B's place shown, not its place in the app's list", 2, controller.selectedIndex)
        assertEquals(2, controller.cyl_selectedIndexIgnoringPlusButton)
        assertEquals("B", controller.cyl_selectedTabBarItemIdentifier)
        assertEquals(2, controller.cyl_indexOfTabBarItemIdentifier("B"))
        assertEquals(listOf(0, 4, 1, 2, 3, 5).map { app[it] }, controller.cyl_viewControllersIgnoringPlusButton)
        assertEquals("no translation", 1, controller.cyl_selectedIndexForIndexIgnoringPlusButton(1))
        controller.cyl_selectedIndexIgnoringPlusButton = 1
        assertEquals("E", controller.cyl_selectedTabBarItemIdentifier)
    }

    @Test
    fun theStoredOrderIsShownAtLaunchWithTheFirstTabLockedAndNothingIsReported() {
        store("""["D","C","B","A","E","F"]""")
        val controller = build()
        assertEquals(listOf("A", "D", "C", "B", "E", "F"), controller.titles())
        assertEquals(0, controller.selectedIndex)
        assertEquals(emptyList<List<String>>(), reports)
    }

    @Test
    fun aResetBeforeTheFirstTabsForgetsTheOrderAndReportsNothing() {
        store("""["A","D","C","B","E","F"]""")
        val controller = CYLTabBarController(activity)
        controller.context = context
        controller.cyl_didReorderTabsBlock = { _, order -> reports.add(order) }
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_didReorderTabsWithIdentifiers(tabBarController: CYLTabBarController, identifiers: List<String>) {
                reports.add(identifiers)
            }
        }
        controller.cyl_resetTabOrder()
        assertNull("the stored order is gone", preferences.getString(key, null))
        assertEquals(emptyList<List<String>>(), reports)
        controller.setViewControllers(names.map { Page() }, attributes(names))
        activity.setContentView(controller.view)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(names, controller.titles())
    }

    @Test
    fun aHostViewsBarKeepsTheAppsOrder() {
        store("""["A","D","C","B","E","F"]""")
        val controller = build()
        controller.cyl_keepsAppTabOrder = true
        assertEquals(names, controller.titles())
    }

    @Test
    fun withoutTheLibrarysMoreTheStoredOrderIsLeftAlone() {
        CYLPlusButton.removePlusButtonForTabBarContext(context)
        store("""["A","D","C","B","E","F"]""")
        assertEquals(names, build().titles())
        assertEquals("""["A","D","C","B","E","F"]""", preferences.getString(key, null))
    }

    @Test
    fun aValueOfAnotherTypeUnderTheKeyIsNoSavedOrder() {
        preferences.edit().putInt(key, 7).commit()
        val controller = build()
        assertEquals(names, controller.titles())
        controller.cyl_resetTabOrder()
        assertEquals(names, controller.titles())
        assertEquals(emptyList<List<String>>(), reports)
    }

    @Test
    fun anEmptyOrNilKeyKeepsTheShownOrder() {
        store("""["A","D","C","B","E","F"]""")
        val controller = build()
        val shown = controller.titles()
        controller.cyl_tabOrderStorageKey = ""
        assertEquals(shown, controller.titles())
        controller.cyl_tabOrderStorageKey = null
        assertEquals(shown, controller.titles())
    }

    @Test
    fun aMovedTabKeepsItsBadgeValue() {
        val controller = build()
        controller.tabBar.cyl_tabBarButtonWithTabIndex(4)!!.cylShowBadgeValue("3")
        controller.cyl_applyTabOrder(listOf("A", "E", "B", "C", "D", "F"))
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("3", controller.tabBar.cyl_tabBarButtonWithTabIndex(1)!!.cylBadgeState.badge?.text?.toString())
    }

    @Test
    fun aMissingIdentifierShowsTheAppsOrder() {
        store("""["A","D","C","B","E","F"]""")
        assertEquals(names, build(listOf("A", null, "C", "D", "E", "F")).titles())
    }

    @Test
    fun aRenamedDuplicateDoesNotAllowReordering() {
        store("""["A","D","C","B","B-2","F"]""")
        val normalized = CYLTabBarConfiguration.cyl_normalizedConfiguration(
            mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes(listOf("A", "B", "C", "D", "B", "F"))),
        )
        @Suppress("UNCHECKED_CAST")
        val items = normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as List<Map<String, Any?>>
        assertEquals("B-2", items[4][CYLConstants.CYLTabBarItemIdentifier])
        val controller = CYLTabBarController(activity, names.map { Page() }, items, CYLEnums.CYLTabBarStyleType.Default, context)
        assertEquals(names, controller.titles())
    }

    @Test
    fun aMoveStoresAndReportsOnceAndOneThatChangesNothingDoesNeither() {
        val controller = build()
        controller.cyl_didMoveTabs(names, names, names)
        assertNull(preferences.getString(key, null))
        val moved = listOf("A", "E", "B", "C", "D", "F")
        controller.cyl_didMoveTabs(names, moved, names)
        assertEquals(listOf(moved), reports)
        assertEquals("""["A","E","B","C","D","F"]""", preferences.getString(key, null))
        assertEquals("the bar waits for the list to close", names, controller.titles())
    }

    @Test
    fun applyingAnOrderKeepsTheSelectedTabItsItemAndItsPage() {
        val controller = build()
        controller.selectedIndex = 4
        shadowOf(Looper.getMainLooper()).idle()
        val page = controller.selectedViewController!!
        val item = controller.tabBarItems[4]
        controller.cyl_applyTabOrder(listOf("A", "E", "B", "C", "D", "F"))
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf("A", "E", "B", "C", "D", "F"), controller.titles())
        assertEquals(1, controller.selectedIndex)
        assertSame(page, controller.selectedViewController)
        assertSame(item, controller.tabBarItems[1])
        assertEquals(false, page.isHidden)
    }

    @Test
    fun tabsSetAgainKeepTheStoredOrder() {
        store("""["A","E","B","C","D","F"]""")
        val controller = build()
        controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "Home"))
        assertEquals(listOf("Home", "E", "B", "C", "D", "F"), controller.titles())
        controller.cyl_resetTabOrder()
        assertEquals("the app's order survived the library's own set", listOf("Home", "B", "C", "D", "E", "F"), controller.titles())
    }

    @Test
    fun resetReportsOnceAndOnlyWhenSomethingWasStoredOrMoved() {
        val controller = build()
        controller.cyl_resetTabOrder()
        assertEquals(emptyList<List<String>>(), reports)
        controller.cyl_applyTabOrder(listOf("A", "E", "B", "C", "D", "F"))
        controller.cyl_resetTabOrder()
        controller.cyl_resetTabOrder()
        assertEquals(listOf(names), reports)
        assertEquals(names, controller.titles())
        store("""["A","B","C","D","E","F"]""")
        controller.cyl_resetTabOrder()
        assertEquals(listOf(names, names), reports)
        assertNull(preferences.getString(key, null))
    }

    @Test
    fun theSwitchAndTheKeyApplyAtOnceAndTheDelegateHearsToo() {
        store("""["A","E","B","C","D","F"]""")
        val controller = build()
        controller.cyl_moreSheetReorderingEnabled = false
        assertEquals(names, controller.titles())
        controller.cyl_moreSheetReorderingEnabled = true
        assertEquals(listOf("A", "E", "B", "C", "D", "F"), controller.titles())
        controller.cyl_tabOrderStorageKey = null
        assertEquals("the shown order stays until the tabs are set again", listOf("A", "E", "B", "C", "D", "F"), controller.titles())
        val heard = mutableListOf<List<String>>()
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_didReorderTabsWithIdentifiers(tabBarController: CYLTabBarController, identifiers: List<String>) {
                heard.add(identifiers)
            }
        }
        controller.cyl_didMoveTabs(names, names.reversed(), names)
        assertEquals(listOf(names.reversed()), heard)
        assertEquals("a null key stores nothing", """["A","E","B","C","D","F"]""", preferences.getString(key, null))
    }
}
