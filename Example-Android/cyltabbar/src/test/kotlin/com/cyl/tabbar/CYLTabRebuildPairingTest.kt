package com.cyl.tabbar

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.view.View
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.ParameterizedRobolectricTestRunner
import org.robolectric.Robolectric
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] What belongs to a tab (page, title, icon, badge, cover, replaced icon, identifier) and the selection stay together when a
 *      reordered bar builds its tabs again, under a skin and after the skin is removed: each step, for pages from code, from unique
 *      page IDs and from a page ID that two tabs share, with and without a storage key.
 * [CN] 已重排的栏重新构建 Tab 时，属于某个 Tab 的内容（页面、标题、图标、角标、封面、替换的图标、标识）与选中项保持一致，换肤中与移除皮肤后亦然：
 *      每个操作分别用于代码给出的页面、唯一页面 ID 与两个 Tab 共用的页面 ID，有存储键与没有存储键。
 */
@RunWith(ParameterizedRobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabRebuildPairingTest(private val step: Step, private val source: Source, private val keyed: Boolean) {

    enum class Source { CODE, PAGE_IDS, SHARED_PAGE_ID }

    enum class Step {
        RELOAD_APP_LIST, RELOAD_SHOWN_LIST, SET_APP_LIST, SET_SHOWN_LIST, SET_SHOWN_PAGES_APP_ATTRIBUTES, UPDATE_ONE, REPLACE_ONE,
        REPLACE_TWO_SHOWN_LIST, REPLACE_TWO_APP_LIST, REMOVE_ONE, KEY_CHANGE,
    }

    companion object {
        @JvmStatic
        @ParameterizedRobolectricTestRunner.Parameters(name = "{0} {1} keyed={2}")
        fun cases(): List<Array<Any>> =
            Step.entries.flatMap { step -> Source.entries.flatMap { source -> listOf(true, false).map { arrayOf<Any>(step, source, it) } } }
    }

    private val context = "tab-rebuild-pairing"
    private val names = listOf("A", "B", "C", "D", "E", "F")
    private val colors = listOf(Color.RED, Color.GREEN, Color.BLUE, Color.CYAN, Color.MAGENTA, Color.YELLOW)
    private val userOrder = listOf("A", "E", "B", "C", "D", "F")
    private val pages = HashMap<String, Fragment>()
    private val appAttributes = names.mapIndexed { index, name ->
        val tab = mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to name, CYLConstants.CYLTabBarItemIdentifier to name,
            CYLConstants.CYLTabBarItemImage to ColorDrawable(colors[index]))
        if (source == Source.SHARED_PAGE_ID && (name == "B" || name == "E")) tab + (CYLConstants.CYLTabBarItemPageIdentifier to "web") else tab
    }
    private lateinit var activity: FragmentActivity
    private lateinit var host: ActivityController<FragmentActivity>

    @After
    fun tearDown() {
        // [EN] The library's registries hold a window until it is destroyed, and this table is long. [CN] 窗口销毁前库的注册表会持有它，而本表很长。
        host.pause().stop().destroy()
        CYLPlusButton.removePlusButtonForTabBarContext(context)
    }

    private fun bar(): CYLTabBarController {
        host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        activity = host.get()
        val preferences = activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE)
        preferences.edit().clear().commit()
        if (keyed) preferences.edit().putString("cyl.tabOrder.CYLTabBarController", """["A","E","B","C","D","F"]""").commit()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
        val controller = if (source == Source.CODE) {
            CYLTabBarController(activity, names.map { CYLPlusSymmetrySupport.Page() }, appAttributes, CYLEnums.CYLTabBarStyleType.Default, context)
        } else {
            val registry = CYLTabBarPageRegistry()
            registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, names + "web")
            CYLTabBarController(activity, mapOf(
                CYLConstants.CYLTabBarControllerTabBarItemsAttributes to appAttributes,
                CYLConstants.CYLTabBarControllerPageRegistry to registry,
                CYLConstants.CYLTabBarControllerContext to context,
            ))
        }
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
        controller.tabBarItems.forEachIndexed { index, item -> pages[item.title!!] = controller.viewControllers[index] }
        controller.tabBar.tabBarButtonArray.forEach { button ->
            val name = button.item.title!!
            button.badgeValue = name
            if (name == "D") {
                button.cyl_replaceTabImageViewWithNewView(View(activity).apply { tag = name }, true)
            } else {
                button.cyl_coverView = View(activity).apply { tag = name }
            }
        }
        controller.selectedIndex = userOrder.indexOf("C")
        idle()
        return controller
    }

    private fun CYLTabBarController.check(where: String, expected: Set<String>) {
        val titles = tabBarItems.map { it.title!! }
        assertEquals("$where: the tabs", expected, titles.toSet())
        titles.forEachIndexed { index, name ->
            val button = tabBar.tabBarButtonArray[index]
            val mark = if (name == "D") button.cyl_tabButtonReplacement()?.view else button.cyl_coverView
            assertEquals(
                "$where: tab $name",
                listOf(true, colors[names.indexOf(name)], name, name, name),
                listOf(viewControllers[index] === pages[name], (tabBarItems[index].image as ColorDrawable).color, button.badgeValue,
                    mark?.tag, cyl_tabBarItemIdentifiers[index]),
            )
        }
        assertEquals("$where: the selected tab", "C", titles[selectedIndex])
    }

    private fun CYLTabBarController.apply(step: Step): Set<String> {
        fun appPages() = names.map { pages.getValue(it) }
        fun replace(vararg replaced: String) = replaced.forEach { pages[it] = CYLPlusSymmetrySupport.Page() }
        when (step) {
            Step.RELOAD_APP_LIST -> reloadTabBarItemsWithAttributes(appAttributes)
            Step.RELOAD_SHOWN_LIST -> reloadTabBarItemsWithAttributes(tabBarItemsAttributes)
            Step.SET_APP_LIST -> setViewControllers(appPages(), appAttributes)
            Step.SET_SHOWN_LIST -> setViewControllers(viewControllers, tabBarItemsAttributes)
            Step.SET_SHOWN_PAGES_APP_ATTRIBUTES -> setViewControllers(viewControllers, appAttributes)
            Step.UPDATE_ONE -> updateTabBarItemAtIndex(2, mapOf(CYLConstants.CYLTabBarItemTitle to tabBarItems[2].title))
            Step.REPLACE_ONE -> {
                val name = tabBarItems[1].title!!
                replace(name)
                replaceViewControllerAtIndex(1, pages.getValue(name), null)
            }
            Step.REPLACE_TWO_SHOWN_LIST -> {
                val titles = tabBarItems.map { it.title!! }
                replace(titles[1], titles[2])
                setViewControllers(titles.map { pages.getValue(it) }, tabBarItemsAttributes)
            }
            Step.REPLACE_TWO_APP_LIST -> {
                replace("B", "E")
                setViewControllers(appPages(), appAttributes)
            }
            Step.REMOVE_ONE -> {
                val kept = tabBarItems.indices.filter { tabBarItems[it].title != "E" }
                setViewControllers(kept.map { viewControllers[it] }, kept.map { tabBarItemsAttributes[it] })
                return names.toSet() - "E"
            }
            Step.KEY_CHANGE -> cyl_tabOrderStorageKey = "another"
        }
        return names.toSet()
    }

    /**
     * [EN] The shown order after `step`: with a key the stored order, except under a new key, where nothing is stored; without one the order of the
     *      list the app gave, the app's own order after a call of the library that sets the tabs anew.
     * [CN] `step` 之后的显示顺序：有键时为存储的顺序（新键下没有存储时除外）；无键时为 App 所给列表的顺序，库重新设置 Tab 的调用之后为 App 顺序。
     */
    private fun expectedOrder(): List<String> {
        val staysWithoutAKey = listOf(Step.SET_SHOWN_LIST, Step.SET_SHOWN_PAGES_APP_ATTRIBUTES, Step.UPDATE_ONE, Step.REPLACE_TWO_SHOWN_LIST)
        return when {
            step == Step.REMOVE_ONE -> userOrder - "E"
            step == Step.KEY_CHANGE -> names
            keyed || step in staysWithoutAKey -> userOrder
            else -> names
        }
    }

    @Test
    fun everythingStaysWithItsTab() {
        val controller = bar()
        controller.check("before", names.toSet())
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
            override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController) =
                List(tabBarController.viewControllers.size) { emptyMap<String, Any?>() }
        })
        idle()
        controller.check("under a skin", names.toSet())
        val expected = controller.apply(step)
        idle()
        CYLPlusSymmetrySupport.layout(controller)
        idle()
        controller.check("after the step", expected)
        assertEquals("the order after the step", expectedOrder(), controller.tabBarItems.map { it.title })
        controller.cyl_applyTabBarTheme(null)
        idle()
        controller.check("without the skin", expected)
    }
}
