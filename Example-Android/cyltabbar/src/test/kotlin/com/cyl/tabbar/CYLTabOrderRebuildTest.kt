package com.cyl.tabbar

import android.content.Context
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] A reordered bar whose tabs are built again (docs/More-Sheet.md, "Saving and applying"): reload, set, replace, update, skin and
 *      removal keep every page with its own title, the selected tab and the app's order. Also a bar without "More", which keeps the
 *      app's order.
 * [CN] 已重排的栏重新构建 Tab（docs/More-Sheet.md「Saving and applying」）：重新加载、设置、替换、更新、换肤与移除都保持页面与标题的对应、选中项与 App 顺序。
 *      没有「更多」的栏则保持 App 顺序。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabOrderRebuildTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()

    @After
    fun destroyActivities() {
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    private val context = "tab-order-rebuild"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private val userOrder = listOf("A", "E", "B", "C", "D", "F")
    private val stored = """["A","E","B","C","D","F"]"""
    private val key = "cyl.tabOrder.CYLTabBarController"
    private val appAttributes = attributes(*names.toTypedArray())
    private lateinit var activity: FragmentActivity
    private lateinit var pages: List<Fragment>
    private val preferences get() = activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE)

    @Before
    fun setUp() {
        newActivity()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun newActivity() {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        preferences.edit().clear().commit()
        pages = names.map { CYLPlusSymmetrySupport.Page() }
    }

    private fun attributes(vararg titles: String) =
        titles.map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it) }

    private fun show(controller: CYLTabBarController): CYLTabBarController {
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        return controller
    }

    private fun make(context: String = this.context) =
        show(CYLTabBarController(activity, pages, appAttributes, CYLEnums.CYLTabBarStyleType.Default, context))

    /** [EN] A reordered bar that stores nothing. [CN] 不存储顺序的已重排栏。 */
    private fun movedWithoutAKey(): CYLTabBarController {
        val controller = make()
        controller.cyl_tabOrderStorageKey = null
        controller.cyl_applyTabOrder(userOrder)
        idle()
        return controller
    }

    private fun storedBar(): CYLTabBarController {
        preferences.edit().putString(key, stored).commit()
        return make()
    }

    private fun CYLTabBarController.titles() = tabBarItems.map { it.title }

    private fun CYLTabBarController.titleOf(page: Fragment) = titles()[viewControllers.indexOf(page)]

    private fun CYLTabBarController.selectedTitle() = titles()[selectedIndex]

    private fun CYLTabBarController.badged() = tabBar.tabBarButtonArray.filter { it.cylIsShowBadge() }.map { it.item.title }

    private fun fromPageIdentifiers(registry: CYLTabBarPageRegistry, titles: List<String>) = show(CYLTabBarController(activity, mapOf(
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes(*titles.toTypedArray()),
        CYLConstants.CYLTabBarControllerPageRegistry to registry,
        CYLConstants.CYLTabBarControllerContext to context,
    )))

    @Test
    fun aReloadByPageIdInANewOrderShowsTheNewOrder() {
        val registry = CYLTabBarPageRegistry()
        registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, names)
        val controller = fromPageIdentifiers(registry, listOf("A", "B", "C"))
        val before = controller.viewControllers
        controller.reloadTabBarItemsWithAttributes(attributes("C", "A", "B"))
        assertEquals(listOf("C", "A", "B"), controller.titles())
        assertEquals("the pages move with their tabs", listOf(before[2], before[0], before[1]), controller.viewControllers)
    }

    @Test
    fun aReloadByPageIdOnAReorderedBarTakesTheNewAppOrder() {
        val registry = CYLTabBarPageRegistry()
        registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, names)
        val controller = fromPageIdentifiers(registry, names)
        controller.cyl_tabOrderStorageKey = null
        controller.cyl_applyTabOrder(userOrder)
        idle()
        assertEquals("the bar is reordered", userOrder, controller.titles())
        val newOrder = listOf("F", "A", "B", "C", "D", "E")
        controller.reloadTabBarItemsWithAttributes(attributes(*newOrder.toTypedArray()))
        idle()
        controller.cyl_resetTabOrder()
        idle()
        assertEquals(newOrder, controller.titles())
    }

    @Test
    fun aReloadWithTheAppsOwnListKeepsEveryPageUnderItsTitle() {
        val controller = storedBar()
        assertEquals("the bar is reordered", userOrder, controller.titles())
        controller.reloadTabBarItemsWithAttributes(appAttributes)
        assertEquals(names, pages.map { controller.titleOf(it) })
    }

    @Test
    fun aReloadWithTheShownListKeepsEveryPageUnderItsTitle() {
        val controller = storedBar()
        controller.reloadTabBarItemsWithAttributes(controller.tabBarItemsAttributes)
        assertEquals(names, pages.map { controller.titleOf(it) })
        controller.cyl_resetTabOrder()
        assertEquals("the app's order survived", names, controller.titles())
    }

    /**
     * [EN] `setViewControllers` with the shown list makes that list the app's order, so a reset after it leaves the bar as shown, with
     *      a storage key and without one (docs/More-Sheet.md, E21).
     * [CN] 用显示中的列表调用 `setViewControllers` 后，该列表即 App 的顺序，因此之后的重置保持栏上的顺序，无论有无存储键（docs/More-Sheet.md，E21）。
     */
    @Test
    fun aResetAfterSettingTheShownListKeepsTheShownOrder() {
        for (keyed in listOf(true, false)) {
            if (!keyed) newActivity()
            val controller = if (keyed) storedBar() else movedWithoutAKey()
            val mode = if (keyed) "with a storage key" else "without a storage key"
            assertEquals("$mode: the bar is reordered", userOrder, controller.titles())
            controller.setViewControllers(controller.viewControllers, controller.tabBarItemsAttributes)
            idle()
            controller.cyl_resetTabOrder()
            idle()
            assertEquals("$mode: the order after the reset", userOrder, controller.titles())
            assertEquals("$mode: every page under its title", names, pages.map { controller.titleOf(it) })
        }
    }

    @Test
    fun withoutAKeyAReplacedSelectedTabStaysSelected() {
        val controller = movedWithoutAKey()
        controller.selectedIndex = 1
        val fresh = CYLPlusSymmetrySupport.Page()
        controller.replaceViewControllerAtIndex(1, fresh, null)
        idle()
        assertEquals(fresh, controller.selectedViewController)
    }

    @Test
    fun withoutAKeyTheSameTabsSetAgainKeepTheSelectedTab() {
        val controller = movedWithoutAKey()
        controller.selectedIndex = 1
        controller.setViewControllers(pages, appAttributes)
        idle()
        assertEquals("E", controller.selectedTitle())
    }

    @Test
    fun aLoadedPageIsReportedWhereItIsShown() {
        val completions = mutableListOf<CYLTabBarPageCompletion>()
        val registry = CYLTabBarPageRegistry()
        registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, names.filter { it != "E" })
        registry.registerAsyncPageFactory({ _, completion -> completions.add(completion); null }, "E")
        val controller = fromPageIdentifiers(registry, names)
        controller.cyl_tabOrderStorageKey = null
        controller.cyl_applyTabOrder(userOrder)
        controller.selectedIndex = 1
        val reported = mutableListOf<Int>()
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun cyl_tabBarController_didLoadPage(tabBarController: CYLTabBarController, page: CYLViewController?, placeholder: CYLViewController, index: Int) {
                reported.add(index)
            }
        }
        val page = CYLPlusSymmetrySupport.Page()
        completions.last()(page)
        idle()
        assertEquals("the app's order again", names, controller.titles())
        assertEquals(listOf(4), reported)
        assertEquals(page, controller.selectedViewController)
    }

    @Test
    fun withoutAKeyAnUpdateOfOneTabKeepsTheOrderAndBadgesThatTab() {
        val controller = movedWithoutAKey()
        controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemBadgeValue to "5"))
        idle()
        assertEquals(userOrder, controller.titles())
        assertEquals(listOf("E"), controller.badged())
    }

    @Test
    fun withoutAKeyASkinKeepsTheShownOrder() {
        val controller = movedWithoutAKey()
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {})
        controller.cyl_applyTabBarTheme(null)
        assertEquals(userOrder, controller.titles())
    }

    @Test
    fun aBadgeOfAnUpdateThatEndsTheOrderStaysOnItsTab() {
        val controller = storedBar()
        controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemIdentifier to "A", CYLConstants.CYLTabBarItemBadgeValue to "5"))
        idle()
        assertEquals("a repeated identifier shows the app's order", names, controller.titles())
        assertEquals(listOf("E"), controller.badged())
    }

    @Test
    fun newPagesUnderASkinKeepTheirTitlesWhenTheSkinGoes() {
        val controller = storedBar()
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {})
        val fresh = names.map { CYLPlusSymmetrySupport.Page() }
        controller.setViewControllers(fresh, appAttributes)
        controller.cyl_applyTabBarTheme(null)
        assertEquals(names, fresh.map { controller.titleOf(it) })
    }

    @Test
    fun afterTheAppRemovesATabTheResetStillShowsTheAppsOrder() {
        val controller = storedBar()
        controller.setViewControllers(controller.viewControllers.dropLast(1), controller.tabBarItemsAttributes.dropLast(1))
        assertEquals(userOrder.dropLast(1), controller.titles())
        controller.cyl_resetTabOrder()
        assertEquals(names.dropLast(1), controller.titles())
    }

    @Test
    fun afterAPageCannotBeLoadedTheResetStillShowsTheAppsOrder() {
        preferences.edit().putString(key, stored).commit()
        val completions = mutableListOf<CYLTabBarPageCompletion>()
        val registry = CYLTabBarPageRegistry()
        registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, names.dropLast(1))
        registry.registerAsyncPageFactory({ _, completion -> completions.add(completion); null }, "F")
        val controller = fromPageIdentifiers(registry, names)
        completions.last()(null)
        idle()
        assertEquals(userOrder.dropLast(1), controller.titles())
        controller.cyl_resetTabOrder()
        assertEquals(names.dropLast(1), controller.titles())
    }

    @Test
    fun whenMoreGoesAwayTheAppsOrderShowsAndTheStoredOneStays() {
        val changes = listOf<(CYLTabBarController) -> Unit>(
            { it.cyl_showsAllTabs = true },
            { it.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable },
            { CYLPlusButton.removePlusButtonForTabBarContext(context) },
        )
        for (change in changes) {
            newActivity()
            CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
            val controller = storedBar()
            assertEquals(userOrder, controller.titles())
            change(controller)
            idle()
            assertEquals(names, controller.titles())
            assertEquals(stored, preferences.getString(key, null))
        }
    }

    @Test
    fun aBarWithoutMoreDoesNotOpenTheOrderFile() {
        val owner = Robolectric.buildActivity(CountingActivity::class.java).setup().also { hosts += it }
        activity = owner.get()
        make("tab-order-rebuild-plain")
        assertEquals(0, (activity as CountingActivity).opened)
    }

    @Test
    fun aReorderUnderThePlusPageShowsNoTabPage() {
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, CYLPlusSymmetrySupport.Page(), true))
        val controller = make()
        controller.cyl_plusButtonTapped(controller.tabBar.plusButton!!)
        idle()
        assertTrue("every tab page is hidden", pages.all { it.isHidden })
        controller.cyl_applyTabOrder(userOrder)
        idle()
        assertEquals(userOrder, controller.titles())
        assertTrue("the plus page is still shown", controller.tabBar.plusButtonActive)
        assertEquals("tab pages shown under it", emptyList<String>(), names.filterIndexed { index, _ -> !pages[index].isHidden })
    }

    @Test
    fun aResetWithATabWithoutAnIdentifierReportsNothing() {
        preferences.edit().putString(key, stored).commit()
        val tabs = appAttributes.map { if (it[CYLConstants.CYLTabBarItemTitle] == "B") it - CYLConstants.CYLTabBarItemIdentifier else it }
        val controller = show(CYLTabBarController(activity, pages, tabs, CYLEnums.CYLTabBarStyleType.Default, context))
        val reports = mutableListOf<List<String>>()
        controller.cyl_didReorderTabsBlock = { _, order -> reports.add(order) }
        controller.cyl_resetTabOrder()
        idle()
        assertEquals(null, preferences.getString(key, null))
        assertEquals(emptyList<List<String>>(), reports)
    }

    @Test
    fun aResetAskedWithTheSheetOpenClearsTheOrderOfItsOwnKey() {
        preferences.edit().putString("user-2", stored).commit()
        val controller = storedBar()
        controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
        idle()
        assertTrue(controller.cyl_moreSheet.isShowing)
        controller.cyl_resetTabOrder()
        controller.cyl_tabOrderStorageKey = "user-2"
        idle()
        assertEquals(null, preferences.getString(key, null))
        assertEquals(stored, preferences.getString("user-2", null))
        assertEquals(userOrder, controller.titles())
    }

    @Test
    fun aBadgeOfAnUpdateSurvivesAPageReplacedBeforeTheNextLayout() {
        val controller = make("tab-order-rebuild-plain")
        controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemBadgeValue to "5"))
        // [EN] In the same turn, before a layout. [CN] 同一轮中、布局之前。
        controller.replaceViewControllerAtIndex(1, CYLPlusSymmetrySupport.Page(), null)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        assertEquals(listOf("B"), controller.badged())
    }

    @Test
    fun anUpdateThatMovesTheOrderNamesNoOtherTabsOldTitle() {
        val controller = storedBar()
        val oldTitles = ArrayList<Any?>()
        val token = CYLNotificationCenter.addObserver(CYLConstants.CYLTabBarItemTitleDidChangeNotification) {
            oldTitles += it.userInfo.get(CYLConstants.CYLTabBarItemOldTitleKey)
        }
        try {
            // [EN] A repeated identifier ends the reordering: the bar goes back to the app's order, and no title changes.
            // [CN] 重复的标识结束重排：栏回到 App 顺序，没有任何标题改变。
            controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemIdentifier to "A"))
            idle()
        } finally {
            CYLNotificationCenter.removeObserver(token)
        }
        assertEquals(names, controller.titles())
        assertEquals(emptyList<Any?>(), oldTitles)
    }

    @Test
    fun withoutAKeyRegisteringThePlusButtonAgainKeepsTheOrder() {
        val controller = movedWithoutAKey()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
        idle()
        assertEquals(userOrder, controller.titles())
    }

    class CountingActivity : FragmentActivity() {
        var opened = 0
        override fun getSharedPreferences(name: String?, mode: Int): android.content.SharedPreferences {
            if (name == "cyl_tab_order") opened++
            return super.getSharedPreferences(name, mode)
        }
    }

    @Test
    fun newPagesKeepTheSelectedIndexOnABarWithoutAPlusButton() {
        preferences.edit().putString(key, """["A","D","C","B","E","F"]""").commit()
        val controller = make("tab-order-rebuild-plain")
        assertEquals(names, controller.titles())
        controller.selectedIndex = 1
        val fresh = names.map { CYLPlusSymmetrySupport.Page() }
        controller.setViewControllers(fresh, appAttributes)
        idle()
        assertEquals(1, controller.selectedIndex)
        assertEquals(fresh[1], controller.selectedViewController)
        assertTrue("the stored order is left alone", preferences.contains(key))
    }
}
