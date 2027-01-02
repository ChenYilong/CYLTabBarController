package com.cyl.tabbar

import android.os.Bundle
import android.view.View
import android.view.WindowInsets
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.widget.Toolbar
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.util.ReflectionHelpers
import org.robolectric.util.ReflectionHelpers.ClassParameter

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
            setTheme(themeRes)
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
        themeRes = theme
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

    /**
     * [EN] Robolectric has no status bar: one is added to the insets the window reads, which then reach every view as on a device.
     * [CN] Robolectric 没有状态栏：向窗口读取的 insets 中添加一个，之后与真机一样传给各视图。
     */
    private fun showStatusBar(activity: Screen, height: Int) {
        val viewRoot: Any = activity.window.decorView.parent
        val insetsController = ReflectionHelpers.getField<Any>(viewRoot, "mInsetsController")
        val state = ReflectionHelpers.callInstanceMethod<Any>(insetsController, "getState")
        val int = Int::class.javaPrimitiveType!!
        val source = ReflectionHelpers.callInstanceMethod<Any>(state, "getOrCreateSource",
            ClassParameter.from(int, 1), ClassParameter.from(int, WindowInsets.Type.statusBars()))
        ReflectionHelpers.callInstanceMethod<Any>(source, "setFrame", ClassParameter.from(int, 0), ClassParameter.from(int, 0),
            ClassParameter.from(int, activity.window.decorView.width), ClassParameter.from(int, height))
        ReflectionHelpers.callInstanceMethod<Any>(source, "setVisible", ClassParameter.from(Boolean::class.javaPrimitiveType!!, true))
        ReflectionHelpers.setField(viewRoot, "mLastWindowInsets", null)
        activity.window.decorView.requestApplyInsets()
        idle()
    }

    /** [EN] The pages' top of a first controller and of the one that replaces it. [CN] 第一个控制器与替换它的控制器的页面顶部位置。 */
    private fun tops(activity: Screen): Pair<Int, Int> {
        idle()
        val first = pagesTop(activity.first)
        val second = pagesTop(controllerWith(activity, "Home", "Me"))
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
        assertTrue("the pages are not at the window's top", first > 0)
        assertEquals("the first controller's pages are below the action bar", actionBarBottom(activity), first)
        assertEquals("and so are the replacement's", first, second)
    }

    /** [EN] The action bar lies below the status bar, so its bottom already holds it: the two are not added. [CN] ActionBar 位于状态栏下方，其底边已包含状态栏高度：两者不相加。 */
    @Test
    fun aStatusBarAboveTheActionBarIsCountedOnce() = withScreen { activity ->
        idle()
        showStatusBar(activity, STATUS_BAR)
        val insets = ViewCompat.getRootWindowInsets(activity.window.decorView)!!
        assertEquals("the window has a status bar", STATUS_BAR, insets.getInsets(WindowInsetsCompat.Type.statusBars()).top)
        val bar = activity.window.decorView.findViewById<View>(androidx.appcompat.R.id.action_bar_container)
        assertEquals("the action bar is below it", STATUS_BAR + bar.height, actionBarBottom(activity))
        val (first, second) = tops(activity)
        assertEquals("the first controller's pages", STATUS_BAR + bar.height, first)
        assertEquals("the replacement's", STATUS_BAR + bar.height, second)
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

    /** [EN] A known limit: below API 30 with a stable layout, AppCompat keeps a hidden bar's inset for the first controller only. [CN] 已知限制：API 30 以下使用稳定布局时，AppCompat 只为第一个控制器保留已隐藏 ActionBar 的 inset。 */
    @Test
    @Config(sdk = [29])
    fun belowApi30OnlyTheFirstControllerKeepsAHiddenActionBarsInset() = withScreen { activity ->
        idle()
        val height = activity.window.decorView.findViewById<View>(androidx.appcompat.R.id.action_bar_container).height
        assertTrue("the action bar is laid out", height > 0)
        activity.supportActionBar!!.hide()
        idle()
        val (first, second) = tops(activity)
        assertEquals("the first controller's pages stay one bar lower", height, first)
        assertEquals("the replacement's start at the top", 0, second)
    }

    /** [EN] From API 30 both start at the top. [CN] API 30 起两者都从顶部开始。 */
    @Test
    @Config(sdk = [30])
    fun fromApi30AHiddenActionBarAddsNothing() = withScreen { activity ->
        idle()
        activity.supportActionBar!!.hide()
        idle()
        val (first, second) = tops(activity)
        assertEquals("the first controller's pages", 0, first)
        assertEquals("the replacement's", 0, second)
    }

    private companion object {
        const val STATUS_BAR = 63
        var themeRes = 0
        var overlay = false
    }
}
