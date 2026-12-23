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
 * [EN] A tab removed from a reordered bar: each page that stays keeps the entry that names it, also when the pages and the entries are in
 *      different orders (the app's own list and the shown one).
 * [CN] 从已重排的栏移除一个 Tab：保留的每个页面保留指向它的条目，页面与条目顺序不同（App 自己的列表与显示顺序的列表）时亦然。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLRemovedTabOnReorderedBarTest {

    private val context = "removed-tab-reordered-bar"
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

    /**
     * [EN] The tab `removed` is gone. The pairs come first: with a key the titles alone stand in the right order even when they are on
     *      the wrong pages.
     * [CN] Tab `removed` 已移除。先检查配对：有键时即使标题在错误的页面上，仅看标题的顺序也是对的。
     */
    private fun CYLTabBarController.checkWithout(removed: String, keyed: Boolean) {
        idle()
        val kept = names - removed
        assertEquals("the title of each page", kept, kept.map { tabBarItems[viewControllers.indexOf(pages[names.indexOf(it)])].title })
        assertEquals("the identifier of each page", kept, kept.map { cyl_tabBarItemIdentifiers[viewControllers.indexOf(pages[names.indexOf(it)])] })
        assertEquals("the order", if (keyed) userOrder - removed else kept, tabBarItems.map { it.title })
    }

    private fun removeWithTheAppsPagesAndTheBarsEntries(keyed: Boolean) {
        val controller = bar(keyed)
        controller.setViewControllers(pages.take(5), controller.tabBarItemsAttributes.filter { it[CYLConstants.CYLTabBarItemIdentifier] != "F" })
        controller.checkWithout("F", keyed)
    }

    /** [EN] All six entries of the bar, one more than there are pages. [CN] 栏的全部六个条目，比页面多一个。 */
    private fun removeAPageWithEveryEntryOfTheBar(keyed: Boolean) {
        val controller = bar(keyed)
        controller.setViewControllers(pages.filter { it !== pages[2] }, controller.tabBarItemsAttributes)
        controller.checkWithout("C", keyed)
    }

    private fun removeWithTheShownPagesAndTheAppsEntries(keyed: Boolean) {
        val controller = bar(keyed)
        controller.setViewControllers(controller.viewControllers.filter { it !== pages[5] }, tabs(names - "F"))
        controller.checkWithout("F", keyed)
    }

    @Test
    fun aRemovedPageWithEveryEntryOfTheBarKeepsTheTitles() = removeAPageWithEveryEntryOfTheBar(keyed = true)

    @Test
    fun withoutAKeyARemovedPageWithEveryEntryOfTheBarKeepsTheTitles() = removeAPageWithEveryEntryOfTheBar(keyed = false)

    @Test
    fun theAppsPagesWithTheBarsEntriesKeepTheirTitles() = removeWithTheAppsPagesAndTheBarsEntries(keyed = true)

    @Test
    fun withoutAKeyTheAppsPagesWithTheBarsEntriesKeepTheirTitles() = removeWithTheAppsPagesAndTheBarsEntries(keyed = false)

    @Test
    fun theShownPagesWithTheAppsEntriesKeepTheirTitles() = removeWithTheShownPagesAndTheAppsEntries(keyed = true)

    @Test
    fun withoutAKeyTheShownPagesWithTheAppsEntriesKeepTheirTitles() = removeWithTheShownPagesAndTheAppsEntries(keyed = false)
}
