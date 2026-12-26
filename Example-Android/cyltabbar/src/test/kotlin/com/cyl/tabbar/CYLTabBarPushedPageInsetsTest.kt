package com.cyl.tabbar

import android.os.Bundle
import android.os.Looper
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] A view added to a page after the controller appeared, in a window whose insets a view above consumes, still gets the
 *      floating tab bar's height as its bottom inset, so its last rows scroll above the bar.
 * [CN] 在上层视图消费 insets 的窗口中，控制器显示后才添加到页面的视图仍以浮动 TabBar 的高度作为底部 inset，最后几行可滚到 TabBar 上方。
 */
@RunWith(RobolectricTestRunner::class)
// [EN] API 30 and later: on 23 to 29 the compat library caps a page's system bar inset at the navigation bar. [CN] 仅 API 30 及以上：23 至 29 上 compat 库把页面的系统栏 inset 限制为导航栏高度。
@Config(sdk = [30, 34])
class CYLTabBarPushedPageInsetsTest : CYLRobolectricTestCase() {

    // [EN] API 23 to 29: `systemBars()` alone is capped at the navigation bar, the bar's whole height reads as `ime()`.
    // [CN] API 23 至 29：单独的 `systemBars()` 限制为导航栏高度，TabBar 的完整高度读作 `ime()`。
    @Test
    @Config(sdk = [23, 29])
    fun belowApi30APushedPageReadsTheBarsHeightFromBothTypesTogether() = withActivity { activity ->
        val page = Pushed(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, attributes("Home"))
        page.show()
        idle()
        page.push()
        var bars = -1
        var both = -1
        ViewCompat.setOnApplyWindowInsetsListener(page.view) { _, insets ->
            bars = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
            both = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.ime()).bottom
            insets
        }
        idle()
        assertEquals("both types together", page.controller.cyl_overlayTabBarHeight(), both)
        assertTrue("alone it is less, $bars", bars < both)
    }

    @Test
    fun aViewPushedLaterGetsTheFloatingBarsInset() = pushedLater(deliveredOnce = false)

    // [EN] As AppCompat's action bar layout: the controller got the insets once, a request brings nothing.
    // [CN] 模拟 AppCompat 的 ActionBar 布局：控制器收到过一次 insets，之后请求不会带来任何分发。
    @Test
    fun aViewPushedAfterTheOnlyDeliveryGetsTheFloatingBarsInset() = pushedLater(deliveredOnce = true)

    private fun pushedLater(deliveredOnce: Boolean) = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val controller = CYLTabBarController(activity, listOf(CYLTestPage()), attributes("Home"), style, null)
            val parent = FrameLayout(activity)
            ViewCompat.setOnApplyWindowInsetsListener(parent) { _, _ -> WindowInsetsCompat.CONSUMED }
            parent.addView(controller.view)
            activity.setContentView(parent)
            idle()
            if (deliveredOnce) {
                ViewCompat.dispatchApplyWindowInsets(controller.view, WindowInsetsCompat.Builder().build())
                idle()
            }
            var bottom = -1
            val pushed = View(activity)
            ViewCompat.setOnApplyWindowInsetsListener(pushed) { _, insets ->
                bottom = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
                insets
            }
            (controller.viewControllers[0].view as FrameLayout).addView(pushed)
            ViewCompat.requestApplyInsets(pushed)
            idle()
            assertEquals("$style: the bar's height", controller.cyl_overlayTabBarHeight(), bottom)
        }
    }

    private class Pushed(val activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType, attributes: List<Map<String, Any?>>) {
        val controller = CYLTabBarController(activity, listOf(CYLTestPage()), attributes, style, null)
        var bottom = -1
        var deliveries = 0
        var asksAgain = false
        val view = View(activity)

        fun show() {
            val parent = FrameLayout(activity)
            ViewCompat.setOnApplyWindowInsetsListener(parent) { _, _ -> WindowInsetsCompat.CONSUMED }
            parent.addView(controller.view)
            activity.setContentView(parent)
        }

        fun push() {
            ViewCompat.setOnApplyWindowInsetsListener(view) { v, insets ->
                bottom = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
                if (asksAgain && ++deliveries < 50) ViewCompat.requestApplyInsets(v)
                insets
            }
            (controller.viewControllers[0].view as FrameLayout).addView(view)
            ViewCompat.requestApplyInsets(view)
        }
    }

    // [EN] A page whose view only listens for the insets and never asks for them. [CN] 页面视图只监听 insets，从不主动请求。
    class Listening : Fragment() {
        var bottom = -1

        override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
            View(requireContext()).also { view ->
                ViewCompat.setOnApplyWindowInsetsListener(view) { _, insets ->
                    bottom = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
                    insets
                }
            }
    }

    @Test
    fun pagesSetLaterGetTheFloatingBarsInset() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val before = Pushed(activity, style, attributes("Home", "Mine"))
            before.show()
            idle()
            val pages = listOf(Listening(), Listening())
            before.controller.setViewControllers(pages, attributes("Home", "Mine"))
            idle()
            assertEquals("$style: the selected page", before.controller.cyl_overlayTabBarHeight(), pages[0].bottom)
            before.controller.selectedIndex = 1
            idle()
            assertEquals("$style: a tab selected later", before.controller.cyl_overlayTabBarHeight(), pages[1].bottom)
        }
    }

    @Test
    fun aPageThatHidesTheBarGetsNoStripForIt() = withActivity { activity ->
        val page = Pushed(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, attributes("Home"))
        page.show()
        idle()
        // [EN] An edge to edge window with a navigation bar. [CN] 带导航栏的 edge-to-edge 窗口。
        ViewCompat.dispatchApplyWindowInsets(page.controller.view, WindowInsetsCompat.Builder()
            .setInsets(WindowInsetsCompat.Type.navigationBars(), androidx.core.graphics.Insets.of(0, 0, 0, 48)).build())
        idle()
        page.controller.setTabBarHidden(true, true)
        page.push()
        // [EN] Before the 250 ms animation ends, when the bar is still VISIBLE. [CN] 在 250 毫秒动画结束前，TabBar 仍为 VISIBLE。
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("only the navigation bar", 48, page.bottom)
        idle()
        page.controller.setTabBarHidden(false, true)
        idle()
        assertEquals("shown again", page.controller.cyl_overlayTabBarHeight(), page.bottom)
    }

    @Test
    fun aPageThatAsksAgainWhileItGetsTheInsetsDoesNotLoop() = withActivity { activity ->
        val page = Pushed(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, attributes("Home"))
        page.show()
        idle()
        page.asksAgain = true
        page.push()
        idle()
        assertTrue("${page.deliveries} deliveries", page.deliveries in 1..5)
    }

    @Test
    fun aStyleChangeReachesThePagesWhenInsetsAreConsumedAbove() = withActivity { activity ->
        val page = Pushed(activity, CYLEnums.CYLTabBarStyleType.Default, attributes("Home"))
        page.show()
        idle()
        page.push()
        idle()
        assertEquals(0, page.bottom)
        page.controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.FlatDesign
        idle()
        assertEquals(page.controller.cyl_overlayTabBarHeight(), page.bottom)
        page.controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.Default
        idle()
        assertEquals(0, page.bottom)
    }
}
