package com.cyl.tabbar

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.util.IdentityHashMap

/**
 * [EN] A bar without the symmetric layout behaves as the previous release. The expected tables in `resources/previous-bar` were not written by
 *      hand: this file ran against the sources of commit b850b68ad and wrote them. So it uses only what that release had, and names the
 *      symmetry key by its text, which that release ignores.
 * [CN] 非对称布局的栏与上一个版本行为相同。`resources/previous-bar` 中的期望表不是手写的：本文件在提交 b850b68ad 的源码上运行并写出它们
 *      因此本文件只使用该版本已有的内容，
 *      对称布局的配置键以文本写出（该版本忽略它）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPreviousBarBehaviourTest {

    class Page : Fragment()

    private val labels = IdentityHashMap<Fragment, String>()
    private val table = StringBuilder()

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun label(page: Fragment?): String = if (page == null) "-" else labels.getOrPut(page) { "p${labels.size}" }

    private fun tab(title: String, identifier: String = title, pageIdentifier: String? = null): Map<String, Any?> =
        mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemIdentifier to identifier) +
            (pageIdentifier?.let { mapOf<String, Any?>(CYLConstants.CYLTabBarItemPageIdentifier to it) } ?: emptyMap())

    private fun CYLTabBarController.record(step: String) {
        idle()
        table.append(step)
            .append(" | pages ").append(viewControllers.map { label(it) })
            .append(" | titles ").append(tabBarItems.map { it.title })
            .append(" | attributes ").append((0..viewControllers.size + 1).map { tabBarItemAttributesAtIndex(it)?.get(CYLConstants.CYLTabBarItemTitle) })
            .append(" | selected ").append(selectedIndex).append(' ').append(label(selectedViewController))
            .append('\n')
    }

    private fun code(activity: FragmentActivity, context: String): Pair<CYLTabBarController, List<Fragment>> {
        val pages = List(3) { Page() }
        val controller = CYLTabBarController(activity, pages, listOf(tab("A"), tab("B"), tab("C")), CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        controller.record("start")
        controller.selectedIndex = 1
        controller.record("select 1")
        return controller to pages
    }

    private fun run(plus: Boolean): String {
        var bar = 0
        fun <T> onABar(block: (FragmentActivity, String) -> T): T {
            val host = Robolectric.buildActivity(FragmentActivity::class.java).setup()
            val context = "previous-bar-$plus-${bar++}"
            if (plus) CYLPlusButton.cyl_registerPlusButtonWithAttributes(
                host.get(),
                mapOf(CYLConstants.CYLTabBarItemImage to ColorDrawable(Color.RED), "CYLPlusButtonKeepsItemsSymmetric" to false),
                tabBarContext = context,
            )
            labels.clear()
            table.append("-- bar ").append(bar).append('\n')
            try {
                return block(host.get(), context)
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext(context)
                host.pause().stop().destroy()
            }
        }
        onABar { activity, context ->
            val (controller, pages) = code(activity, context)
            controller.setViewControllers(pages.take(2), controller.tabBarItemsAttributes)
            controller.record("fewer pages, the controller's list")
            controller.setViewControllers(pages, controller.tabBarItemsAttributes)
            controller.record("all back, the controller's list")
        }
        onABar { activity, context ->
            val (controller, pages) = code(activity, context)
            controller.setViewControllers(pages, listOf(tab("D"), tab("E")))
            controller.record("3 pages, 2 maps")
            controller.updateTabBarItemAtIndex(2, mapOf(CYLConstants.CYLTabBarItemTitle to "Z"))
            controller.record("update of the tab without a map")
            controller.setViewControllers(pages, listOf("F", "G", "H", "I", "J").map { tab(it) })
            controller.record("3 pages, 5 maps")
        }
        onABar { activity, context ->
            val (controller, _) = code(activity, context)
            controller.replaceViewControllerAtIndex(1, Page(), tab("D"))
            controller.record("replace 1")
            controller.replaceViewControllerAtIndex(0, Page(), null)
            controller.record("replace 0, no map")
        }
        onABar { activity, context ->
            val (controller, pages) = code(activity, context)
            controller.setViewControllers(listOf(pages[0], pages[2], pages[1]), listOf(tab("A"), tab("C"), tab("B")))
            controller.record("swap")
            controller.cyl_applyTabBarTheme(object : CYLTabBarTheme {
                override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController) =
                    List(3) { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to "skin$it") }
            })
            controller.record("skin on")
            controller.cyl_applyTabBarTheme(null)
            controller.record("skin off")
        }
        for (removed in listOf(false, true)) onABar { activity, context ->
            val registry = CYLTabBarPageRegistry()
            registry.registerPageProvider({ _, _ -> Page() }, listOf("home", "web"))
            val tabs = listOf(tab("Home", pageIdentifier = "home"), tab("News", pageIdentifier = "web"), tab("Shop", pageIdentifier = "web"))
            val controller = CYLTabBarController(activity, mapOf(
                CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs,
                CYLConstants.CYLTabBarControllerPageRegistry to registry,
                CYLConstants.CYLTabBarControllerContext to context,
            ))
            activity.setContentView(controller.view)
            controller.selectedIndex = 1
            controller.record("shared page ID")
            controller.reloadTabBarItemsWithAttributes(if (removed) listOf(tabs[0], tabs[2]) else listOf(tabs[0], tabs[2], tabs[1]))
            controller.record(if (removed) "reload without News" else "reload swapped")
        }
        return table.toString()
    }

    private fun check(plus: Boolean) {
        val name = if (plus) "plus-not-symmetric" else "no-plus"
        val actual = run(plus)
        java.io.File("build/previous-bar").apply { mkdirs() }.resolve("$name.txt").writeText(actual)
        val expected = javaClass.classLoader!!.getResource("previous-bar/$name.txt")?.readText().orEmpty()
        assertEquals(expected.replace("\r\n", "\n"), actual)
    }

    @Test
    fun aBarWithoutAPlusButton() = check(false)

    @Test
    fun aBarWithAPlusButtonThatIsNotSymmetric() = check(true)
}
