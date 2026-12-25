package com.cyl.tabbar

import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config

/**
 * [EN] On a bar without a plus button a reload gives the pages of one page ID back in tab order, as in the previous release
 *      (docs/Tab-Page-Registry.md).
 * [CN] 没有 PlusButton 的栏重新加载时，同一页面 ID 的页面按 Tab 顺序复用，与上一个版本相同（docs/Tab-Page-Registry.md）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLSharedPageIdentifierReloadTest {

    private lateinit var activity: FragmentActivity
    private lateinit var host: ActivityController<FragmentActivity>

    @After
    fun destroyActivity() {
        host.pause().stop().destroy()
    }

    @Before
    fun setUp() {
        host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
        activity = host.get()
    }

    private fun tab(title: String, identifier: String): Map<String, Any?> = mapOf(
        CYLConstants.CYLTabBarItemTitle to title,
        CYLConstants.CYLTabBarItemIdentifier to identifier,
        CYLConstants.CYLTabBarItemPageIdentifier to "list",
    )

    private val first = tab("First", "a")
    private val second = tab("Second", "b")

    private fun bar(): CYLTabBarController {
        val registry = CYLTabBarPageRegistry()
        registry.registerPageProvider({ _, _ -> CYLPlusSymmetrySupport.Page() }, listOf("list"))
        val controller = CYLTabBarController(activity, mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(first, second),
            CYLConstants.CYLTabBarControllerPageRegistry to registry,
            CYLConstants.CYLTabBarControllerContext to "shared-page-id-without-plus",
        ))
        activity.setContentView(controller.view)
        idle()
        assertEquals("both tabs have a page", 2, controller.viewControllers.size)
        assertEquals(0, controller.selectedIndex)
        return controller
    }

    @Test
    fun aReloadInAnotherOrderReusesThePagesInTabOrder() {
        val controller = bar()
        val pages = controller.viewControllers.toList()
        controller.reloadTabBarItemsWithAttributes(listOf(second, first))
        idle()
        assertEquals(listOf("Second", "First"), controller.tabBarItems.map { it.title })
        assertSame("the first tab keeps the first page", pages[0], controller.viewControllers[0])
        assertSame("the page on screen stays", pages[0], controller.selectedViewController)
    }

    @Test
    fun aReloadWithOneTabKeepsTheFirstPage() {
        val controller = bar()
        val pages = controller.viewControllers.toList()
        controller.reloadTabBarItemsWithAttributes(listOf(second))
        idle()
        assertEquals(1, controller.viewControllers.size)
        assertSame("the page on screen stays", pages[0], controller.viewControllers[0])
    }
}
