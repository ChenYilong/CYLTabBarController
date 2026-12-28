package com.cyl.tabbar

import android.os.Bundle
import android.view.View
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.widget.Toolbar
import androidx.core.view.WindowCompat
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] A controller shown in place of another one (`setContentView` again, e.g. to switch styles) gets no insets from AppCompat's action bar
 *      layout, so it works out its safe area itself: the pages must start where those of the first controller did, below the action bar.
 * [CN] 替换另一个控制器显示的控制器（再次 `setContentView`，例如切换样式）收不到 AppCompat ActionBar 布局的 insets，需自行计算安全区：
 *      其页面必须与第一个控制器的页面起点相同，即位于 ActionBar 下方。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35], qualifiers = "w411dp-h891dp-xxhdpi")
class CYLTabBarActionBarInsetsTest : CYLRobolectricTestCase() {

    /** [EN] An edge-to-edge activity, as Android 15 forces it, with the theme and window features of the case. [CN] edge-to-edge 的 Activity（与 Android 15 的强制行为相同），使用各用例的主题与窗口特性。 */
    class Screen : AppCompatActivity() {
        lateinit var first: CYLTabBarController

        override fun onCreate(savedInstanceState: Bundle?) {
            setTheme(theme_)
            if (overlay) supportRequestWindowFeature(androidx.appcompat.app.AppCompatDelegate.FEATURE_SUPPORT_ACTION_BAR_OVERLAY)
            super.onCreate(savedInstanceState)
            WindowCompat.setDecorFitsSystemWindows(window, false)
            // [EN] Before the window's first layout, as an app does: this controller gets the action bar layout's insets.
            // [CN] 与 App 一样在窗口首次布局之前设置：该控制器能收到 ActionBar 布局的 insets。
            first = CYLTabBarController(this, listOf(CYLTestPage(), CYLTestPage()), attributes("Home", "Me"))
            setContentView(first.view)
        }
    }

    private fun withScreen(theme: Int = androidx.appcompat.R.style.Theme_AppCompat_Light, actionBarOverlay: Boolean = false, block: (Screen) -> Unit) {
        theme_ = theme
        overlay = actionBarOverlay
        val controller = Robolectric.buildActivity(Screen::class.java).setup()
        try {
            block(controller.get())
        } finally {
            controller.pause().stop().destroy()
        }
    }

    /** [EN] Where the pages start in the window. [CN] 页面在窗口中的起始位置。 */
    private fun pagesTop(controller: CYLTabBarController): Int {
        val location = IntArray(2)
        controller.pagesContainer.getLocationInWindow(location)
        return location[1]
    }

    private fun actionBarBottom(activity: Screen): Int {
        val bar = activity.window.decorView.findViewById<View>(androidx.appcompat.R.id.action_bar_container)
        if (bar == null || !bar.isShown) return 0
        val location = IntArray(2)
        bar.getLocationInWindow(location)
        return location[1] + bar.height
    }

    /** [EN] The pages' top of a first controller and of the one that replaces it. [CN] 第一个控制器与替换它的控制器的页面顶部位置。 */
    private fun tops(activity: Screen): Pair<Int, Int> {
        idle()
        val first = pagesTop(activity.first)
        val second = pagesTop(controllerWith(activity, "Home", "Me"))
        println("system bars ${androidx.core.view.ViewCompat.getRootWindowInsets(activity.window.decorView)?.getInsets(androidx.core.view.WindowInsetsCompat.Type.systemBars())}")
        println("pages top: first $first, second $second, action bar bottom ${actionBarBottom(activity)}")
        return first to second
    }

    @Test
    fun aReplacementControllerStartsBelowTheActionBar() = withScreen { activity ->
        val (first, second) = tops(activity)
        assertTrue("the action bar is on screen", actionBarBottom(activity) > 0)
        assertEquals("the first controller's pages are below the action bar", actionBarBottom(activity), first)
        assertEquals("and so are the replacement's", first, second)
    }

    @Test
    fun aReplacementControllerStartsBelowAnOverlayActionBar() = withScreen(actionBarOverlay = true) { activity ->
        val (first, second) = tops(activity)
        assertEquals(first, second)
    }

    /** [EN] The worked out safe area does not stay: hiding and showing the action bar moves the replacement's pages. [CN] 计算出的安全区不会固定不变：隐藏与显示 ActionBar 时，替换控制器的页面随之移动。 */
    @Test
    fun aReplacementControllerFollowsTheActionBarHiddenAndShownLater() = withScreen { activity ->
        idle()
        val second = controllerWith(activity, "Home", "Me")
        assertEquals(actionBarBottom(activity), pagesTop(second))
        activity.supportActionBar!!.hide()
        idle()
        assertEquals("hidden", 0, pagesTop(second))
        activity.supportActionBar!!.show()
        idle()
        assertTrue(actionBarBottom(activity) > 0)
        assertEquals("shown again", actionBarBottom(activity), pagesTop(second))
    }

    @Test
    fun aHiddenActionBarAddsNothing() = withScreen { activity ->
        activity.supportActionBar!!.hide()
        idle()
        val (first, second) = tops(activity)
        assertEquals(0, actionBarBottom(activity))
        assertEquals(first, second)
    }

    @Test
    fun noActionBarAddsNothing() = withScreen(androidx.appcompat.R.style.Theme_AppCompat_Light_NoActionBar) { activity ->
        val (first, second) = tops(activity)
        assertNull(activity.window.decorView.findViewById<View>(androidx.appcompat.R.id.action_bar_container))
        assertEquals(first, second)
    }

    @Test
    fun aToolbarAsTheActionBarAddsNothing() = withScreen(androidx.appcompat.R.style.Theme_AppCompat_Light_NoActionBar) { activity ->
        activity.setSupportActionBar(Toolbar(activity))
        val (first, second) = tops(activity)
        assertNull(activity.window.decorView.findViewById<View>(androidx.appcompat.R.id.action_bar_container))
        assertEquals(first, second)
    }

    private companion object {
        var theme_ = 0
        var overlay = false
    }
}
