package com.cyl.tabbar

import android.content.Context
import android.view.View
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] What happens to a reordered bar while something else changes it: a download that ends late, a skin, a delegate that resets the
 *      order, a reload by page ID and a card that is still closing.
 * [CN] 已重排的栏在其他改动发生时的行为：迟到结束的下载、皮肤、还原顺序的代理、按页面 ID 重新加载，以及仍在关闭的卡片。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLReorderedBarUpdatesTest {

    private val context = "reordered-bar-updates"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private val userOrder = listOf("A", "E", "B", "C", "D", "F")
    private val pages = names.map { CYLPlusSymmetrySupport.Page() }
    private lateinit var host: ActivityController<FragmentActivity>
    private lateinit var activity: FragmentActivity

    @Before
    fun setUp() {
        host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        activity = host.get()
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() {
        CYLPlusButton.removePlusButtonForTabBarContext(context)
        host.pause().stop().destroy()
    }

    private fun tab(title: String, pageIdentifier: String? = null): Map<String, Any?> =
        mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemIdentifier to title) +
            (pageIdentifier?.let { mapOf<String, Any?>(CYLConstants.CYLTabBarItemPageIdentifier to it) } ?: emptyMap())

    private fun show(controller: CYLTabBarController): CYLTabBarController {
        activity.setContentView(controller.view)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        return controller
    }

    private fun make() = show(CYLTabBarController(activity, pages, names.map { tab(it) }, CYLEnums.CYLTabBarStyleType.Default, context))

    /** [EN] A bar reordered without a storage key. [CN] 没有存储键、已重排的栏。 */
    private fun CYLTabBarController.reorder(order: List<String> = userOrder): CYLTabBarController {
        cyl_tabOrderStorageKey = null
        cyl_applyTabOrder(order)
        idle()
        assertEquals("the bar is reordered", order, tabBarItems.map { it.title })
        return this
    }

    private fun CYLTabBarController.pageOf(identifier: String): Fragment = viewControllers[cyl_tabBarItemIdentifiers.indexOf(identifier)]

    private fun iconFile(): String {
        val png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
        val file = java.io.File.createTempFile("tab-icon", ".png")
        file.deleteOnExit()
        file.writeBytes(java.util.Base64.getDecoder().decode(png))
        return file.absolutePath
    }

    /** [EN] Waits until a tab has an icon: it is read on the library's thread and set on the main one. [CN] 等待某个 Tab 取得图标。 */
    private fun CYLTabBarController.awaitIcon(title: String) {
        repeat(200) {
            if (tabBarItems.first { it.title == title }.image == null) {
                Thread.sleep(20)
                idle()
            }
        }
    }

    private fun CYLTabBarController.titlesWithIcon() = tabBarItems.filter { it.image != null }.map { it.title }

    @Test
    fun aLateIconFollowsItsTabThroughAReorderAndANewPage() {
        val controller = make().reorder()
        controller.setTabBarItemIconWithURL(iconFile(), null, null, 1)
        // [EN] The looper does not run in between: the download ends after the change. [CN] 其间不运行 Looper：下载在改动之后结束。
        controller.replaceViewControllerAtIndex(1, CYLPlusSymmetrySupport.Page(), null)
        assertEquals(names, controller.tabBarItems.map { it.title })
        controller.awaitIcon("E")
        assertEquals(listOf("E"), controller.titlesWithIcon())
    }

    @Test
    fun theLateIconOfATabReorderedAndThenRemovedIsDropped() {
        val controller = make()
        controller.cyl_tabOrderStorageKey = null
        controller.setTabBarItemIconWithURL(iconFile(), null, null, 4)
        controller.cyl_applyTabOrder(userOrder)
        controller.setViewControllers(pages.filter { it !== pages[4] }, names.filter { it != "E" }.map { tab(it) })
        controller.setTabBarItemIconWithURL(iconFile(), null, null, controller.tabBarItems.indexOfFirst { it.title == "A" })
        controller.awaitIcon("A")
        assertEquals(listOf("A"), controller.titlesWithIcon())
    }

    @Test
    fun onABarNeverReorderedALateIconKeepsItsPlace() {
        CYLPlusButton.removePlusButtonForTabBarContext(context)
        fun tabsOf(count: Int) = names.take(count).map { tab(it) }
        val controller = show(CYLTabBarController(activity, pages.take(3), tabsOf(3), CYLEnums.CYLTabBarStyleType.Default, context))
        controller.setTabBarItemIconWithURL(iconFile(), null, null, 2)
        controller.setViewControllers(pages.take(2), tabsOf(2))
        controller.setViewControllers(pages.take(3), tabsOf(3))
        controller.awaitIcon("C")
        assertEquals(listOf("C"), controller.titlesWithIcon())
    }

    @Test
    fun aSkinManagerSetBeforeTheFirstTabsKeepsTheirTitles() {
        val controller = CYLTabBarController(activity)
        val manager = CYLThemeManager("skin-before-the-tabs")
        manager.addThemeIdentifier("empty", object : CYLTabBarTheme {
            override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController) =
                List(2) { emptyMap<String, Any?>() }
        })
        controller.cyl_themeManager = manager
        controller.setViewControllers(pages.take(2), names.take(2).map { tab(it) })
        show(controller)
        manager.currentThemeIdentifier = "empty"
        idle()
        assertEquals("with the skin", names.take(2), controller.tabBarItems.map { it.title })
        manager.currentThemeIdentifier = null
        idle()
        assertEquals("without it", names.take(2), controller.tabBarItems.map { it.title })
    }

    @Test
    fun theLateIconOfARemovedTabIsDropped() {
        val controller = make().reorder()
        controller.setTabBarItemIconWithURL(iconFile(), null, null, 1)
        controller.setViewControllers(pages.filter { it !== pages[4] }, names.filter { it != "E" }.map { tab(it) })
        // [EN] One queue: once this icon is set, the one asked for before it has arrived too. [CN] 同一队列：它设置后，之前请求的图标也已到达。
        controller.setTabBarItemIconWithURL(iconFile(), null, null, controller.tabBarItems.indexOfFirst { it.title == "F" })
        controller.awaitIcon("F")
        assertEquals(listOf("F"), controller.titlesWithIcon())
    }

    @Test
    fun aSkinThatResetsTheOrderNamesEachTabsOwnOldTitle() {
        val controller = make().reorder()
        val wrong = ArrayList<String>()
        var named = 0
        val observer = CYLNotificationCenter.addObserver(CYLConstants.CYLTabBarItemTitleDidChangeNotification) {
            val index = it.userInfo.get(CYLConstants.CYLTabBarItemIndexKey) as Int
            val old = it.userInfo.get(CYLConstants.CYLTabBarItemOldTitleKey)
            val own = names[pages.indexOf(controller.viewControllers[index])]
            named++
            if (old != own) wrong += "$own was called $old"
        }
        try {
            controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
                override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController) =
                    List(6) { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to "skin$it") }

                override fun cyl_customizeTabBarController(tabBarController: CYLTabBarController) = tabBarController.cyl_resetTabOrder()
            })
            idle()
        } finally {
            CYLNotificationCenter.removeObserver(observer)
        }
        assertEquals("every title changed", 6, named)
        assertEquals(emptyList<String>(), wrong)
    }

    @Test
    fun aTapSelectsItsPageWhenTheDelegateResetsTheOrderFirst() {
        val controller = make().reorder()
        val reported = ArrayList<Fragment>()
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_shouldSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean {
                tabBarController.cyl_resetTabOrder()
                return true
            }
            override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController) {
                reported.add(viewController)
            }
        }
        controller.cyl_tabButtonTapped(controller.tabBar.cyl_tabBarButtonWithTabIndex(1)!!)
        idle()
        assertSame(pages[4], controller.selectedViewController)
        assertEquals(listOf<Fragment>(pages[4]), reported)
    }

    private fun fromPageIdentifiers(tabs: List<Map<String, Any?>>): CYLTabBarController {
        val registry = CYLTabBarPageRegistry()
        registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, listOf("home", "web", "shop", "other"))
        return show(CYLTabBarController(activity, mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs,
            CYLConstants.CYLTabBarControllerPageRegistry to registry,
            CYLConstants.CYLTabBarControllerContext to context,
        )))
    }

    @Test
    fun aNewTabWithASharedPageIdentifierTakesNoOtherTabsPage() {
        val tabs = listOf(tab("Home", "home"), tab("News", "web"), tab("Shop", "web"), tab("C", "other"), tab("D", "other"), tab("E", "other"))
        val controller = fromPageIdentifiers(tabs).reorder(listOf("Home", "Shop", "C", "D", "E", "News"))
        val news = controller.pageOf("News")
        val shop = controller.pageOf("Shop")
        controller.reloadTabBarItemsWithAttributes(listOf(tabs[0], tab("New", "web")) + tabs.drop(1))
        idle()
        assertSame(news, controller.pageOf("News"))
        assertSame(shop, controller.pageOf("Shop"))
        assertNotSame(news, controller.pageOf("New"))
        assertNotSame(shop, controller.pageOf("New"))
    }

    @Test
    fun aReloadThatSwapsThePageIdentifiersOfTwoTabsSwapsTheirPages() {
        val tabs = listOf(tab("Home", "home"), tab("News", "web"), tab("Shop", "shop"), tab("C", "other"), tab("D", "other"), tab("E", "other"))
        val controller = fromPageIdentifiers(tabs).reorder(listOf("Home", "Shop", "C", "D", "E", "News"))
        val news = controller.pageOf("News")
        val shop = controller.pageOf("Shop")
        controller.reloadTabBarItemsWithAttributes(listOf(tabs[0], tab("News", "shop"), tab("Shop", "web")) + tabs.drop(3))
        idle()
        assertSame(shop, controller.pageOf("News"))
        assertSame(news, controller.pageOf("Shop"))
    }

    @Test
    fun aChoiceStillOnItsWayIsNotLostInAnUpdate() {
        val built = CYLPlusSymmetrySupport.build(activity, 4, plusPage = false, unlimited = false, symmetric = null)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _: CYLTabBarController, _: View ->
                listOf(CYLTabCardItem("rename", "Rename", action = {
                    controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "Chosen"))
                }))
            }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            val decor = activity.window.decorView
            decor.measure(View.MeasureSpec.makeMeasureSpec(320, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(470, View.MeasureSpec.EXACTLY))
            decor.layout(0, 0, 320, 470)
            cardRows(controller)[0].performClick()
            controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemTitle to "Updated"))
            settle()
            assertEquals(listOf("Chosen", "Updated"), controller.tabBarItems.take(2).map { it.title })
        } finally {
            built.close()
        }
    }

    private fun layoutDecor() {
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(320, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(470, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 320, 470)
    }

    private fun pagesWithout(index: Int) = pages.filter { it !== pages[index] }

    /**
     * [EN] A card row removes the page `removed`; `during` runs while the card still fades out, before the choice has arrived.
     * [CN] 卡片的一行移除页面 `removed`；`during` 在卡片仍在淡出、选择尚未送达时运行。
     */
    private fun CYLTabBarController.whileARowRemoves(removed: Int, during: CYLTabBarController.() -> Unit) {
        cyl_itemsForLongPressControlBlock = { _: CYLTabBarController, _: View ->
            listOf(CYLTabCardItem("close", "Close", action = {
                setViewControllers(pagesWithout(removed), names.filter { it != names[removed] }.map { tab(it) })
            }))
        }
        cyl_tabButtonLongPressed(tabBar.tabBarButtonArray[1])
        settle()
        layoutDecor()
        cardRows(this)[0].performClick()
        during()
        settle()
    }

    private fun CYLTabBarController.titles() = tabBarItems.map { it.title }

    @Test
    fun anUpdateByIndexWhileARowRemovesATabMeansTheSamePage() {
        val controller = make()
        controller.whileARowRemoves(0) { updateTabBarItemAtIndex(3, mapOf(CYLConstants.CYLTabBarItemTitle to "Updated")) }
        assertEquals(listOf("B", "C", "Updated", "E", "F"), controller.titles())
    }

    @Test
    fun anUpdateByPageWhileARowRemovesATabMeansThatPage() {
        val controller = make()
        controller.whileARowRemoves(0) { updateTabBarItemForViewController(pages[3], mapOf(CYLConstants.CYLTabBarItemTitle to "Updated")) }
        assertEquals(listOf("B", "C", "Updated", "E", "F"), controller.titles())
    }

    @Test
    fun anUpdateOfTheTabThatARowRemovesDoesNothing() {
        val controller = make()
        controller.whileARowRemoves(0) { updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "Updated")) }
        assertEquals(names - "A", controller.titles())
    }

    @Test
    fun aReplacementWhileARowRemovesATabMeansTheSamePage() {
        val controller = make()
        val replacement = CYLPlusSymmetrySupport.Page()
        controller.whileARowRemoves(0) { replaceViewControllerAtIndex(3, replacement, null) }
        assertEquals(listOf(pages[1], pages[2], replacement, pages[4], pages[5]), controller.viewControllers)
        assertEquals(names - "A", controller.titles())
    }

    @Test
    fun aResetOfTheOrderWhileARowRemovesATabKeepsItRemoved() {
        val controller = make().reorder()
        controller.whileARowRemoves(2) { cyl_resetTabOrder() }
        assertEquals(pagesWithout(2), controller.viewControllers)
        assertEquals(names - "C", controller.titles())
    }

    @Test
    fun aSkinWhileARowRemovesATabKeepsItRemoved() {
        val controller = make()
        controller.whileARowRemoves(2) {
            cyl_applyTabBarTheme(object : CYLTabBarTheme {
                override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController) =
                    List(6) { emptyMap<String, Any?>() }
            })
        }
        assertEquals(pagesWithout(2), controller.viewControllers)
        assertEquals(names - "C", controller.titles())
    }

    @Test
    fun aStyleChangeWhileARowRemovesATabKeepsItRemoved() {
        val controller = make()
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
            override fun cyl_userInterfaceStyleForTabBarController(tabBarController: CYLTabBarController) =
                android.content.res.Configuration.UI_MODE_NIGHT_YES
        })
        idle()
        controller.whileARowRemoves(2) { tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass }
        assertEquals(pagesWithout(2), controller.viewControllers)
        assertEquals(names - "C", controller.titles())
    }

    /**
     * [EN] Chooses the first folded tab in the card of "More" and runs `during` before the choice has arrived.
     * [CN] 在「更多」的卡片中选择第一个折叠 Tab，并在选择送达前运行 `during`。
     */
    private fun CYLTabBarController.whileAFoldedTabIsChosen(during: CYLTabBarController.() -> Unit): Fragment {
        val chosen = viewControllers[tabBar.cyl_visibleTabCount]
        assertNotSame("not selected before", chosen, selectedViewController)
        cyl_moreButtonLongPressed(tabBar.cyl_moreButton!!)
        settle()
        layoutDecor()
        cardRows(this)[0].performClick()
        during()
        settle()
        return chosen
    }

    @Test
    fun aFoldedTabChosenBeforeTheTabsAreSetAgainIsSelected() {
        val controller = make().reorder()
        val chosen = controller.whileAFoldedTabIsChosen { setViewControllers(viewControllers, tabBarItemsAttributes) }
        assertSame(chosen, controller.selectedViewController)
    }
}
