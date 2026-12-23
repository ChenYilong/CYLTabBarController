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
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().get()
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
        val owner = Robolectric.buildActivity(CountingActivity::class.java).setup()
        activity = owner.get()
        make("tab-order-rebuild-plain")
        assertEquals(0, (activity as CountingActivity).opened)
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
