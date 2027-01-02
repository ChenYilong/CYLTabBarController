package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.json.JSONObject
import java.io.File

/**
 * [EN] `CYLTabBarHostView` (the view the React Native and Flutter components wrap) and `CYLTabBarControllerPlusButton`, on
 *      the JVM (Robolectric).
 * [CN] JVM 上（Robolectric）的 `CYLTabBarHostView`（React Native 与 Flutter 组件封装的视图）与 `CYLTabBarControllerPlusButton`。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarHostViewTest {

    private fun image(activity: FragmentActivity) = BitmapDrawable(activity.resources, Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888))

    /** [EN] A host view laid out at the bottom of the activity. [CN] 布局在 Activity 底部的宿主视图。 */
    private fun hostView(activity: FragmentActivity): CYLTabBarHostView {
        val root = FrameLayout(activity)
        activity.setContentView(root)
        val host = CYLTabBarHostView(activity)
        root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
        root.measure(android.view.View.MeasureSpec.makeMeasureSpec(1080, android.view.View.MeasureSpec.EXACTLY), android.view.View.MeasureSpec.makeMeasureSpec(2000, android.view.View.MeasureSpec.EXACTLY))
        root.layout(0, 0, 1080, 2000)
        return host
    }

    /** [EN] Images load on a background thread, then the bar is built on the main thread. [CN] 图片在后台线程加载，然后在主线程创建 TabBar。 */
    private fun waitForController(host: CYLTabBarHostView): CYLTabBarController {
        repeat(150) {
            shadowOf(Looper.getMainLooper()).idle()
            host.tabBarController?.let { return it }
            Thread.sleep(20)
        }
        throw AssertionError("the tab bar controller was not built")
    }

    /**
     * [EN] Waits for a condition on the main thread; the manifest is downloaded on a background thread, which Robolectric
     *      starts slowly. [CN] 在主线程等待一个条件；清单在后台线程下载，Robolectric 启动该线程较慢。
     */
    private fun waitUntil(condition: () -> Boolean) {
        val deadline = System.currentTimeMillis() + 30_000
        while (System.currentTimeMillis() < deadline) {
            shadowOf(Looper.getMainLooper()).idle()
            if (condition()) return
            Thread.sleep(20)
        }
    }

    private fun items(vararg titles: String, identifiers: Boolean = true) = titles.map {
        if (identifiers) mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) else mapOf(CYLConstants.CYLTabBarItemTitle to it)
    }

    private fun loginConfiguration() = mapOf(
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"),
        CYLConstants.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers to listOf("b"),
    )

    /** [EN] Where the library caches `cyl_loggedIn` (the iOS NSUserDefaults key). [CN] 库缓存 `cyl_loggedIn` 的位置（iOS NSUserDefaults 键）。 */
    private fun cacheLoggedIn(activity: FragmentActivity, value: Boolean) =
        activity.getSharedPreferences("CYLTabBarController", android.content.Context.MODE_PRIVATE).edit().putBoolean("CYLTabBarControllerLoggedIn", value).commit()

    /** [EN] A logged out host on A; B needs login, is requested, and the app logs in and selects it, as the examples do. [CN] 未登录、位于 A 的宿主；B 需要登录，App 按示例的方式登录后选中它。 */
    private fun hostAfterLoggingInToB(activity: FragmentActivity): Pair<CYLTabBarHostView, CYLTabBarController> {
        cacheLoggedIn(activity, false)
        val host = hostView(activity)
        var requested = -1
        host.didRequestLogin = { index, _, _ -> requested = index }
        host.loggedIn = false
        host.selectedIndex = 0
        host.configuration = loginConfiguration()
        val controller = waitForController(host)
        tap(controller, 1)
        assertEquals(1, requested)
        assertEquals(0, controller.selectedIndex)
        host.loggedIn = true
        host.selectedIndex = 1
        assertEquals(1, controller.selectedIndex)
        return host to controller
    }

    private fun tap(controller: CYLTabBarController, index: Int) = controller.cyl_tabButtonTapped(controller.tabBar.tabBarButtonArray[index])

    /** [EN] What React Native and Flutter do with an answer: the number, then the index. [CN] React Native 与 Flutter 应答的做法：先编号，后下标。 */
    private fun answer(host: CYLTabBarHostView, index: Int, tapNumber: Int) {
        host.answeredTapNumber = tapNumber
        host.selectedIndex = index
    }

    @Test
    fun aLateAnswerToAnOlderTapIsNotApplied() = withActivity { activity ->
        val (host, controller) = hostAfterLoggingInToB(activity)
        val numbers = mutableListOf<Int>()
        host.didSelectTab = { _, _ -> numbers += host.tapNumber }
        tap(controller, 0)
        tap(controller, 1)
        assertEquals(listOf(1, 2), numbers)
        answer(host, 0, 1)
        assertEquals(1, controller.selectedIndex)
        // [EN] The newest answer names another tab: a host that drops it keeps tab 1. [CN] 最新的应答指向另一个 Tab：丢弃它的宿主会停留在 Tab 1。
        answer(host, 0, 2)
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun theAnswerToTheNewestTapAndTheAppsOwnChoiceAreApplied() = withActivity { activity ->
        val (host, controller) = hostAfterLoggingInToB(activity)
        // [EN] The app answers the newest tap with another tab; the answer is applied. [CN] App 用另一个 Tab 应答最新的点击；该应答生效。
        tap(controller, 0)
        answer(host, 1, host.tapNumber)
        assertEquals(1, controller.selectedIndex)
        // [EN] The app's own choice has no number, also after taps it did not answer. [CN] App 自己的选择没有编号，未应答的点击之后也是如此。
        tap(controller, 0)
        tap(controller, 1)
        host.selectedIndex = 0
        assertEquals(0, controller.selectedIndex)
        // [EN] A number above the current count is applied (this view has not counted it yet). [CN] 高于当前计数的编号会被应用（本视图尚未计数到它）。
        answer(host, 1, host.tapNumber + 5)
        assertEquals(1, controller.selectedIndex)
    }

    /** [EN] Tabs A (0), B (1, needs login) and C (2). [CN] Tab A（0）、B（1，需要登录）与 C（2）。 */
    private fun threeTabsWithBLoginRequired() = mapOf(
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", "C"),
        CYLConstants.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers to listOf("b"),
    )

    /**
     * [EN] A logged out host on A (0). B (1) needs login and is requested; then the user taps C (2), and the app has not
     *      answered that tap.
     * [CN] 未登录、位于 A（0）的宿主。B（1）需要登录并被请求；随后用户点击 C（2），App 尚未应答该点击。
     */
    private fun hostAfterTappingLoginTabThenC(activity: FragmentActivity, requested: MutableList<Int>): Pair<CYLTabBarHostView, CYLTabBarController> {
        cacheLoggedIn(activity, false)
        val host = hostView(activity)
        host.didRequestLogin = { index, _, _ -> requested += index }
        host.loggedIn = false
        host.selectedIndex = 0
        host.configuration = threeTabsWithBLoginRequired()
        val controller = waitForController(host)
        tap(controller, 1)
        tap(controller, 2)
        assertEquals(listOf(1), requested)
        assertEquals(2, controller.selectedIndex)
        return host to controller
    }

    @Test
    fun aTapTheAppHasNotAnsweredIsKeptAcrossLoginCompletion() = withActivity { activity ->
        val requested = mutableListOf<Int>()
        val (host, controller) = hostAfterTappingLoginTabThenC(activity, requested)
        // [EN] Only the login completion: the app has not answered the tap on C. [CN] 只有登录完成：App 尚未应答对 C 的点击。
        host.loggedIn = true
        assertEquals(2, controller.selectedIndex)
    }

    /**
     * [EN] A logged out controller with a login handler that keeps its completion. B (1) needs login and is tapped; the handler
     *      keeps the completion, so the answer can come later.
     * [CN] 未登录且带登录处理器的控制器；B（1）需要登录并被点击，处理器保留 completion，应答可以稍后到达。
     */
    private fun controllerWithHeldLoginAnswer(activity: FragmentActivity): Pair<CYLTabBarController, CYLTabBarLoginCompletion> {
        cacheLoggedIn(activity, false)
        val host = hostView(activity)
        host.loggedIn = false
        host.selectedIndex = 0
        host.configuration = threeTabsWithBLoginRequired()
        val controller = waitForController(host)
        var held: CYLTabBarLoginCompletion? = null
        controller.cyl_loginHandler = { _, _, completion -> held = completion }
        tap(controller, 1)
        assertEquals(0, controller.selectedIndex)
        return controller to checkNotNull(held) { "the login was not started" }
    }

    @Test
    fun aLateLoginAnswerDoesNotSelectATabTheUserMovedOnFrom() = withActivity { activity ->
        val (controller, answer) = controllerWithHeldLoginAnswer(activity)
        // [EN] The user taps C (2) while the login is still open; the late success must not select B. [CN] 登录仍未完成时用户点击 C（2）；迟到的成功不得选中 B。
        tap(controller, 2)
        assertEquals(2, controller.selectedIndex)
        answer(true)
        assertEquals(2, controller.selectedIndex)
    }

    @Test
    fun aLoginAnswerSelectsTheRequestedTabWhenNothingHappenedMeanwhile() = withActivity { activity ->
        val (controller, answer) = controllerWithHeldLoginAnswer(activity)
        answer(true)
        assertEquals(1, controller.selectedIndex)
    }

    @Test
    fun aTapTheAppHasNotAnsweredIsKeptAcrossARebuild() = withActivity { activity ->
        val (host, controller) = hostAfterTappingLoginTabThenC(activity, mutableListOf())
        host.configuration = threeTabsWithBLoginRequired()
        // [EN] The old controller stays until the new one is built, so wait for a different one.
        // [CN] 新控制器建好之前旧控制器仍在，因此等待另一个控制器。
        waitUntil { host.tabBarController.let { it != null && it !== controller } }
        val rebuilt = checkNotNull(host.tabBarController) { "the tab bar was not rebuilt" }
        assertNotSame(controller, rebuilt)
        assertEquals(2, rebuilt.selectedIndex)
    }

    /**
     * [EN] Sets the same configuration again and returns the controller it builds; the old controller stays until then.
     * [CN] 再次设置同一配置并返回它创建的控制器；在此之前旧控制器仍在。
     */
    private fun rebuild(host: CYLTabBarHostView, old: CYLTabBarController): CYLTabBarController {
        host.configuration = threeTabsWithBLoginRequired()
        waitUntil { host.tabBarController.let { it != null && it !== old } }
        val rebuilt = checkNotNull(host.tabBarController) { "the tab bar was not rebuilt" }
        assertNotSame(old, rebuilt)
        return rebuilt
    }

    @Test
    fun aRefusedTapKeepsTheOldTabAcrossARebuild() = withActivity { activity ->
        val (host, controller) = hostAfterTappingLoginTabThenC(activity, mutableListOf())
        // [EN] The app refuses the tap on C: it answers with that tap's number and keeps A (0).
        // [CN] App 拒绝对 C 的点击：以该点击的编号应答，并保持 A（0）。
        answer(host, 0, host.tapNumber)
        assertEquals(0, controller.selectedIndex)
        assertEquals(0, rebuild(host, controller).selectedIndex)
    }

    @Test
    fun aCancelledLoginDoesNotSelectTheLoginTabAfterARebuild() = withActivity { activity ->
        cacheLoggedIn(activity, false)
        val host = hostView(activity)
        var requested = -1
        host.didRequestLogin = { index, _, _ -> requested = index }
        host.loggedIn = false
        host.selectedIndex = 0
        host.configuration = threeTabsWithBLoginRequired()
        val controller = waitForController(host)
        tap(controller, 1)
        assertEquals(1, requested)
        // [EN] The user cancels the login: the app does nothing. [CN] 用户取消登录：App 不做任何操作。
        assertEquals(0, controller.selectedIndex)
        assertEquals(0, rebuild(host, controller).selectedIndex)
    }

    @Test
    fun withoutTheAppsLoginStateTheCachedOneIsUsedAndReported() = withActivity { activity ->
        cacheLoggedIn(activity, true)
        val host = hostView(activity)
        var reported: Boolean? = null
        host.loginStateDidChange = { reported = it }
        host.configuration = loginConfiguration()
        val controller = waitForController(host)
        assertEquals(true, reported)
        assertTrue(host.loggedIn)
        assertTrue(controller.cyl_loggedIn)
    }

    @Test
    fun theAppsLoginStateWinsAndATabThatNeedsLoginIsRequested() = withActivity { activity ->
        cacheLoggedIn(activity, true)
        val host = hostView(activity)
        var reported: Boolean? = null
        var requested: String? = null
        host.loginStateDidChange = { reported = it }
        host.didRequestLogin = { index, identifier, title -> requested = "$index $identifier $title" }
        host.loggedIn = false
        host.configuration = loginConfiguration()
        val controller = waitForController(host)
        assertEquals(false, reported)
        assertFalse(controller.cyl_loggedIn)
        // [EN] Logged out: the tab is not selected, the app is asked to log in. [CN] 未登录：不选中该 Tab，请求 App 登录。
        assertTrue(controller.cyl_interceptLoginIfNeededForViewController(controller.viewControllers[1]))
        assertEquals("1 b B", requested)
        host.selectedIndex = 1
        assertEquals(0, controller.selectedIndex)
        // [EN] Logging in applies the selection set before it; logging out there goes back to the first tab.
        // [CN] 登录后，之前设置的选中生效；在此退出登录回到第一个 Tab。
        host.loggedIn = true
        assertEquals(1, controller.selectedIndex)
        var selected = -1
        host.didSelectTab = { index, _ -> selected = index }
        host.loggedIn = false
        assertEquals(0, controller.selectedIndex)
        assertEquals(0, selected)
        // [EN] After a reset the next tab bar uses the cached state again. [CN] 重置后，之后创建的 TabBar 重新使用缓存的状态。
        cacheLoggedIn(activity, true)
        host.resetLoggedIn()
        host.configuration = null
        host.configuration = loginConfiguration()
        waitForController(host)
        assertEquals(true, reported)
    }

    @Test
    fun aHiddenTabBarTakesNoTouches() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"))
        val controller = waitForController(host)
        host.tabBarHidden = true
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(controller.tabBar.visibility != android.view.View.VISIBLE || controller.tabBar.translationY > 0f)
        assertTrue(host.touchableRects.isEmpty())
        val down = android.view.MotionEvent.obtain(0, 0, android.view.MotionEvent.ACTION_DOWN, 10f, 10f, 0)
        assertFalse(host.dispatchTouchEvent(down))
        host.tabBarHidden = false
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(android.view.View.VISIBLE, controller.tabBar.visibility)
    }

    @Test
    fun aMemoryWarningUnloadsTheUnselectedTabsButTheOnesKeptLoaded() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", "C", "D").mapIndexed { index, item ->
                if (index == 2) item + (CYLConstants.CYLTabBarItemSelectedTitle to "C selected") else item
            },
            CYLConstants.CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning to "true",
            CYLConstants.CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers to "a, b",
        )
        val controller = waitForController(host)
        assertTrue(controller.unloadsUnselectedViewsOnMemoryWarning)
        assertEquals(listOf("a", "b"), controller.cyl_keepsLoadedTabBarItemIdentifiers)
        // [EN] Load every tab but D, then select C. [CN] 加载除 D 以外的所有 Tab，然后选中 C。
        for (index in 0..2) {
            host.selectedIndex = index
            shadowOf(Looper.getMainLooper()).idle()
        }
        // [EN] The host creates every (empty) page when it builds the tab bar, as on iOS: D, never selected, is unloaded.
        // [CN] 宿主在创建 TabBar 时创建所有（空白的）页面，与 iOS 相同：从未选中的 D 被卸载。
        assertEquals("A: kept: shouldUnload returned NO\nB: kept: shouldUnload returned NO\nC selected: kept: selected\nD: unloaded", host.simulateMemoryWarning())
        host.selectedIndex = 0
        shadowOf(Looper.getMainLooper()).idle()
        host.badgeValues = listOf("", "8", "100", "NEW")
        shadowOf(Looper.getMainLooper()).idle()
        host.simulateMemoryWarning()
        shadowOf(Looper.getMainLooper()).idle()
        assertNull(controller.viewControllers[2].view)
        // [EN] Unloading pages keeps the tab badges. [CN] 卸载页面不影响 Tab 角标。
        assertSame(controller, host.tabBarController)
        assertEquals("8", controller.tabBar.cyl_tabBarButtonWithTabIndex(1)?.cylBadge?.text)
    }

    @Test
    fun aBadgeBlockThatWaitedForALayoutDoesNotUndoLaterBadges() = withActivity { activity ->
        // [EN] React Native lays this view out itself: a badge block set before the tab buttons were ready waits for a global
        //      layout, while later badges are applied at once. When a layout pass finally comes (a memory warning detaches
        //      pages), the waiting block must show the current badges, not the ones of its time.
        // [CN] React Native 自行布局本视图：Tab 按钮就绪前设置的角标 block 会等待一次全局布局，而之后的角标立即应用。最终出现布局时
        //      （内存警告分离页面），等待中的 block 必须显示当前的角标，而不是当时的角标。
        val host = hostView(activity)
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"))
        val controller = waitForController(host)
        val tabBar = controller.tabBar
        tabBar.cyl_tabBarButtonWithTabIndex(1)?.let { it.layout(0, 0, 0, 0) }
        host.badgeValues = listOf("", "")
        tabBar.cyl_tabBarButtonWithTabIndex(1)?.let { it.layout(0, 0, 100, 100) }
        host.badgeValues = listOf("", "8")
        assertEquals("8", tabBar.cyl_tabBarButtonWithTabIndex(1)?.cylBadge?.text)
        tabBar.viewTreeObserver.dispatchOnGlobalLayout()
        assertEquals("8", tabBar.cyl_tabBarButtonWithTabIndex(1)?.cylBadge?.text)
    }

    @Test
    fun aBlockWaitingForTheTabButtonsRunsAfterAManualLayout() = withActivity { activity ->
        // [EN] React Native lays its native views out itself, outside a layout pass: no global layout event comes, but the tab
        //      bar's own layout does, and the waiting block runs then. [CN] React Native 自行布局其原生视图，不经过布局流程：不会收到全局
        //      布局事件，但 TabBar 自身的布局会发生，等待中的 block 随之执行。
        val host = hostView(activity)
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"))
        val controller = waitForController(host)
        val tabBar = controller.tabBar
        tabBar.cyl_tabBarButtonWithTabIndex(1)?.layout(0, 0, 0, 0)
        var runs = 0
        controller.performWhenTabBarItemsReady { runs++ }
        assertEquals(0, runs)
        tabBar.requestLayout()
        tabBar.measure(android.view.View.MeasureSpec.makeMeasureSpec(tabBar.width, android.view.View.MeasureSpec.EXACTLY),
            android.view.View.MeasureSpec.makeMeasureSpec(tabBar.height, android.view.View.MeasureSpec.EXACTLY))
        tabBar.layout(tabBar.left, tabBar.top, tabBar.right, tabBar.bottom)
        assertEquals(1, runs)
        // [EN] Once only, also when a global layout comes later. [CN] 只执行一次，之后发生全局布局也不会再执行。
        tabBar.viewTreeObserver.dispatchOnGlobalLayout()
        tabBar.requestLayout()
        tabBar.layout(tabBar.left, tabBar.top, tabBar.right, tabBar.bottom)
        assertEquals(1, runs)
    }

    @Test
    fun theTitleOffsetChangesAtRuntimeAndWinsOverTheConfiguration() = withActivity { activity ->
        val host = hostView(activity)
        val configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"),
            CYLConstants.CYLTabBarControllerTitlePositionAdjustment to listOf(0, -3.5),
        )
        host.configuration = configuration
        val controller = waitForController(host)
        assertEquals(-3.5f, controller.titlePositionAdjustment.vertical)
        host.titlePositionAdjustment = CYLOffset(0f, 4f)
        // [EN] The same tab bar, its titles moved. [CN] 同一个 TabBar，标题已移动。
        assertSame(controller, host.tabBarController)
        assertEquals(4f, controller.titlePositionAdjustment.vertical)
        // [EN] A tab bar built again keeps the offset set at runtime. [CN] 重新创建的 TabBar 保留运行时设置的偏移。
        host.configuration = null
        host.configuration = configuration
        assertEquals(4f, waitForController(host).titlePositionAdjustment.vertical)
    }

    @Test
    fun theTabIconPlaybackPolicyIsAppliedAtBuildAndLiveAndPlayAllReachesTheController() = withActivity { activity ->
        val host = hostView(activity)
        val configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"))
        // [EN] Set before the tab bar exists: the tab bar is built with it. [CN] 在 TabBar 创建之前设置：TabBar 以它创建。
        host.animationSpeed = 2f
        host.animationLoops = true
        host.configuration = configuration
        val controller = waitForController(host)
        assertEquals(2f, controller.tabBarItemAnimationSpeed, 0.001f)
        assertTrue(controller.tabBarItemAnimationLoops)
        // [EN] Live: the same tab bar, the new policy. [CN] 实时：同一个 TabBar，新的策略。
        host.animationSpeed = 0.5f
        host.animationLoops = false
        assertSame(controller, host.tabBarController)
        assertEquals(0.5f, controller.tabBarItemAnimationSpeed, 0.001f)
        assertFalse(controller.tabBarItemAnimationLoops)
        // [EN] 0 or less keeps the speed in use (the library's default is not forced back). [CN] 0 或更小保持当前速度（不强制恢复库的默认值）。
        host.animationSpeed = 0f
        assertEquals(0.5f, controller.tabBarItemAnimationSpeed, 0.001f)
        host.playAllAnimations()
        assertSame(controller, host.tabBarController)
    }

    @Test
    fun invalidJSONChangesNothing() = withActivity { activity ->
        val host = CYLTabBarHostView(activity)
        assertFalse(host.setConfigurationJSON("[1, 2]"))
        assertFalse(host.setConfigurationJSON("not json"))
        assertNull(host.configuration)
        assertTrue(host.setConfigurationJSON("""{"CYLTabBarControllerTabBarItemsAttributes": [{"CYLTabBarItemTitle": "A"}]}"""))
        assertEquals(listOf(mapOf("CYLTabBarItemTitle" to "A")), host.configuration?.get(CYLConstants.CYLTabBarControllerTabBarItemsAttributes))
    }

    @Test
    fun buildsWithEmptyPagesAndItsOwnContext() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"))
        val controller = waitForController(host)
        assertEquals(2, controller.viewControllers.size)
        assertTrue(controller.viewControllers.all { it is CYLTabBarHostEmptyPage })
        assertTrue(controller.context.orEmpty().startsWith("CYLTabBarHostView-"))
        assertSame(controller.view, host.getChildAt(0))
    }

    @Test
    fun tabsWithoutAnIdentifierStillGetPages() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", identifiers = false))
        assertEquals(2, waitForController(host).viewControllers.size)
    }

    @Test
    fun selectedIndexAndTabCallback() = withActivity { activity ->
        val host = hostView(activity)
        var selected: Pair<Int, String>? = null
        host.didSelectTab = { index, identifier -> selected = index to identifier }
        host.selectedIndex = 1
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"))
        val controller = waitForController(host)
        assertEquals(1, controller.selectedIndex)
        controller.delegate?.tabBarController_didSelectViewController(controller, controller.viewControllers[0])
        assertEquals(0 to "home", selected)
    }

    /** [EN] A host view's images are names or URLs on the app's side: original under "automatic", even with an icon color. [CN] 宿主图片在 App 侧是名称或 URL："automatic" 下保持原图，设了图标颜色也是。 */
    @Test
    fun hostImagesStayOriginalUnderAutomatic() = withActivity { activity ->
        val host = hostView(activity)
        host.imageResolver = { value -> if (value == "custom:icon") image(activity) else null }
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf("a", "b").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it, CYLConstants.CYLTabBarItemImage to "custom:icon",
                CYLConstants.CYLTabBarItemIconColor to "#007AFF", CYLConstants.CYLTabBarItemSelectedIconColor to "#007AFF")
        })
        val buttons = waitForController(host).tabBar.tabBarButtonArray
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(2, buttons.size)
        buttons.forEach {
            assertNotNull("the host's image", it.iconView.drawable)
            assertNull("original", it.iconView.colorFilter)
        }
    }

    @Test
    fun removingConfigurationRestartsTapNumbersAndRetainsTheLastTappedTab() = withActivity { activity ->
        val host = hostView(activity)
        val configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B", "C"))
        host.selectedIndex = 1
        host.configuration = configuration
        val controller = waitForController(host)
        assertEquals(1, controller.selectedIndex)
        controller.delegate?.tabBarController_didSelectViewController(controller, controller.viewControllers[2])
        assertEquals(1, host.tapNumber)

        host.answeredTapNumber = host.tapNumber
        host.configuration = null
        assertEquals(0, host.tapNumber)
        assertEquals(0, host.answeredTapNumber)

        host.configuration = configuration
        val rebuilt = waitForController(host)
        assertEquals(2, rebuilt.selectedIndex)
        host.didSelectTab = { _, _ -> }
        rebuilt.delegate?.tabBarController_didSelectViewController(rebuilt, rebuilt.viewControllers[1])
        assertEquals(1, host.tapNumber)
    }

    @Test
    fun imageResolverTurnsValuesIntoDrawables() = withActivity { activity ->
        val host = hostView(activity)
        val drawable = image(activity)
        var calls = 0
        host.imageResolver = { value -> calls++; if (value == "custom:icon") drawable else null }
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(
            mapOf(CYLConstants.CYLTabBarItemTitle to "A", CYLConstants.CYLTabBarItemIdentifier to "a", CYLConstants.CYLTabBarItemImage to "custom:icon"),
            mapOf(CYLConstants.CYLTabBarItemTitle to "B", CYLConstants.CYLTabBarItemIdentifier to "b"),
        ))
        val controller = waitForController(host)
        assertEquals(1, calls)
        assertSame(drawable, controller.tabBarItems[0].image)
    }

    @Test
    fun plusButtonKeyRegistersAPlusButtonWithItsAction() = withActivity { activity ->
        val host = hostView(activity)
        var taps = 0
        host.didTapPlusButton = { taps++ }
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerContext to "host-test-plus",
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Post", CYLConstants.CYLTabBarItemImage to image(activity)),
        )
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton
        assertNotNull(plusButton)
        plusButton!!.plusChildViewControllerButtonClicked()
        assertEquals(1, taps)
    }

    /**
     * [EN] A plus button that only the routed file describes, with an image name that resolves to nothing: it is shown with
     *      the default image, its tap reaches `didTapPlusButton`, and its page reports -1 with its page ID.
     * [CN] 只在路由指向的文件中描述、图片名找不到图片的 PlusButton：使用默认图片显示，点击会调用 `didTapPlusButton`，其页面报告 -1 与页面 ID。
     */
    @Test
    fun plusButtonOfTheRoutedFileGetsItsActionAndADefaultImage() = withActivity { activity ->
        File(activity.filesDir, "cyl-host-routed.json").writeText(JSONObject(mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(mapOf(CYLConstants.CYLTabBarItemTitle to "Home"), mapOf(CYLConstants.CYLTabBarItemTitle to "Me")),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(
                CYLConstants.CYLTabBarItemTitle to "Check",
                CYLConstants.CYLTabBarItemImage to "cyl_no_such_image",
                CYLConstants.CYLTabBarItemPageIdentifier to "selfcheck",
            ),
        )).toString())
        val host = hostView(activity)
        var taps = 0
        val selected = ArrayList<Pair<Int, String>>()
        host.didTapPlusButton = { taps++ }
        host.didSelectTab = { index, identifier -> selected.add(index to identifier) }
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerContext to "host-test-routed-plus",
            CYLConstants.CYLTabBarControllerConfigurationRoute to "sandbox:Documents/cyl-host-routed.json",
        )
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton
        assertNotNull(plusButton)
        assertNotNull(plusButton!!.imageView.drawable)
        plusButton.plusChildViewControllerButtonClicked()
        assertEquals(1, taps)
        assertTrue((-1 to "selfcheck") in selected)
    }

    /**
     * [EN] A long press on the plus button reports -1, its page ID as the identifier (it has no `CYLTabBarItemIdentifier`)
     *      and its title, also when only the routed file describes the button.
     * [CN] 长按 PlusButton 时报告 -1、以其页面 ID 作为 identifier（它没有 `CYLTabBarItemIdentifier`）与其标题；按钮只在路由文件中描述时也是如此。
     */
    @Test
    fun longPressOnThePlusButtonOfTheRoutedFileReportsItsPageIdentifier() = withActivity { activity ->
        File(activity.filesDir, "cyl-host-routed-long.json").writeText(JSONObject(mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to listOf(mapOf(CYLConstants.CYLTabBarItemTitle to "Home"), mapOf(CYLConstants.CYLTabBarItemTitle to "Me")),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(
                CYLConstants.CYLTabBarItemTitle to "Check",
                CYLConstants.CYLTabBarItemImage to "cyl_no_such_image",
                CYLConstants.CYLTabBarItemPageIdentifier to "selfcheck",
            ),
        )).toString())
        val host = hostView(activity)
        val pressed = ArrayList<Triple<Int, String, String>>()
        host.didLongPressTab = { index, identifier, title -> pressed.add(Triple(index, identifier, title)) }
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerContext to "host-test-routed-plus-long",
            CYLConstants.CYLTabBarControllerConfigurationRoute to "sandbox:Documents/cyl-host-routed-long.json",
        )
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton
        assertNotNull(plusButton)
        controller.cyl_didLongPressControlBlock!!.invoke(controller, plusButton!!)
        assertEquals(listOf(Triple(-1, "selfcheck", "Check")), pressed)
    }

    @Test
    fun plusButtonWithoutAnImageNameIsNotRegistered() = withActivity { activity ->
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(CYLConstants.CYLTabBarItemTitle to "A"), null, "host-test-no-image")
        assertNull(CYLPlusButton.plusButtonForTabBarContext("host-test-no-image", activity))
    }

    @Test
    fun eachContextKeepsItsOwnPlusButton() = withActivity { activity ->
        var tapsA = 0
        var tapsB = 0
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(CYLConstants.CYLTabBarItemTitle to "A", CYLConstants.CYLTabBarItemImage to image(activity)), { tapsA++ }, "host-test-a")
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(CYLConstants.CYLTabBarItemImage to image(activity)), { tapsB++ }, "host-test-b")
        val plusA = CYLPlusButton.plusButtonForTabBarContext("host-test-a", activity)
        val plusB = CYLPlusButton.plusButtonForTabBarContext("host-test-b", activity)
        assertNotNull(plusA)
        assertNotNull(plusB)
        plusA!!.plusChildViewControllerButtonClicked()
        assertEquals(1 to 0, tapsA to tapsB)
        plusB!!.plusChildViewControllerButtonClicked()
        assertEquals(1 to 1, tapsA to tapsB)
    }

    @Test
    fun plusButtonImageSizeDrawsItsImagesAspectFit() = withActivity { activity ->
        val wide = BitmapDrawable(activity.resources, Bitmap.createBitmap(160, 80, Bitmap.Config.ARGB_8888))
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(
            CYLConstants.CYLTabBarItemTitle to "Post",
            CYLConstants.CYLTabBarItemImage to wide,
            CYLConstants.CYLPlusButtonImageSize to listOf(20, 20),
        ), null, "host-test-image-size")
        val plusButton = CYLPlusButton.plusButtonForTabBarContext("host-test-image-size", activity)!!
        val density = activity.resources.displayMetrics.density
        val drawable = plusButton.imageView.drawable
        assertEquals("aspect fit in 20 × 20 dp", (20 * density).toInt(), drawable.intrinsicWidth)
        assertEquals((10 * density).toInt(), drawable.intrinsicHeight)
    }

    @Test
    fun plusButtonLayoutKeys() = withActivity { activity ->
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(
            CYLConstants.CYLTabBarItemTitle to "Menu",
            CYLConstants.CYLPlusButtonBackgroundImage to image(activity),
            CYLConstants.CYLTabBarItemTitleColor to "#FFFFFF",
            CYLConstants.CYLTabBarItemTitleFont to 15,
            CYLConstants.CYLPlusButtonIndexInTabBar to 1,
            CYLConstants.CYLPlusButtonCenterYMultiplier to 0.3,
            CYLConstants.CYLPlusButtonCenterYOffset to "-10",
            CYLConstants.CYLTabBarItemIdentifier to "plus",
        ), null, "host-test-layout")
        val plusButton = CYLPlusButton.plusButtonForTabBarContext("host-test-layout", activity)!!
        val provider = plusButton.provider!!
        assertEquals(1, provider.indexOfPlusButtonInTabBar())
        // [EN] No symmetry key: the default, so the index above is carried but does not act. [CN] 没有对称键：使用默认值 true，上面的下标会被保留但不生效。
        assertTrue(provider.keepsTabBarItemsSymmetric())
        assertEquals(0.3f, provider.multiplierOfTabBarHeight(56f), 0.0001f)
        assertEquals(-10f, provider.constantOfPlusButtonCenterYOffsetForTabBarHeight(56f), 0.0001f)
        assertEquals("plus", provider.tabBarItemIdentifier())
        // [EN] A title on a background image does not line up with the tab titles. [CN] 画在背景图上的标题不与 Tab 标题对齐。
        assertFalse(provider.alignsTitleWithTabBarItemTitles())
        assertNotNull(plusButton.background)
        assertEquals(android.graphics.Color.WHITE, plusButton.titleLabel.currentTextColor)
        assertNull(provider.plusChildViewController())
    }

    @Test
    fun plusButtonPageAndInteractionKeys() = withActivity { activity ->
        val menu = androidx.fragment.app.Fragment()
        val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, mapOf(
            CYLConstants.CYLTabBarControllerContext to "host-test-page",
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPageResolver to { identifier: String, _: Map<String, Any?> -> if (identifier == "menu") menu else androidx.fragment.app.Fragment() },
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemImage to image(activity),
                CYLConstants.CYLTabBarItemPageIdentifier to "menu"),
            CYLConstants.CYLTabBarControllerTabButtonTapAnimation to "bounce",
            CYLConstants.CYLTabBarControllerSwipeToSwitchTab to true,
            CYLConstants.CYLTabBarControllerUserInterfaceStyle to "dark",
        ))
        assertSame(menu, CYLPlusButton.plusChildViewControllerForTabBarContext("host-test-page"))
        assertEquals(1, CYLPlusButton.plusButtonForTabBarContext("host-test-page", activity)!!.provider!!.indexOfPlusButtonInTabBar())
        assertEquals(CYLEnums.CYLTabButtonTapAnimationType.Bounce, controller.cyl_tabButtonTapAnimationType)
        assertTrue(controller.cyl_swipeToSwitchTabEnabled)
    }

    /**
     * [EN] The bar of a host has no pages, so the key of the page swipe moves nothing. [CN] 宿主的 TabBar 没有页面，因此页面滑动的配置键不移动任何内容。
     */
    @Test
    fun theSwipeKeySwitchesNothingInAHost() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"),
            CYLConstants.CYLTabBarControllerSwipeToSwitchTab to true,
        )
        val controller = waitForController(host)
        val view = controller.pagesContainer
        val start = android.os.SystemClock.uptimeMillis()
        fun event(at: Long, action: Int, part: Float) =
            view.dispatchTouchEvent(android.view.MotionEvent.obtain(start, start + at, action, view.width * part, view.height / 2f, 0))
        assertTrue(view.width > 0 && view.height > 0)
        event(0, android.view.MotionEvent.ACTION_DOWN, 0.9f)
        for (step in 1..8) event(step * 60L, android.view.MotionEvent.ACTION_MOVE, 0.9f - 0.1f * step)
        event(540, android.view.MotionEvent.ACTION_UP, 0.1f)
        shadowOf(android.os.Looper.getMainLooper()).idleFor(java.time.Duration.ofSeconds(2))
        assertEquals(0, controller.selectedIndex)
    }

    @Test
    fun hostReportsThePlusPageAsMinusOne() = withActivity { activity ->
        val host = hostView(activity)
        var selected: Pair<Int, String>? = null
        var taps = 0
        host.didSelectTab = { index, identifier -> selected = index to identifier }
        host.didTapPlusButton = { taps++ }
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemImage to image(activity),
                CYLConstants.CYLTabBarItemIdentifier to "plus", CYLConstants.CYLTabBarItemPageIdentifier to "menu"),
        )
        val controller = waitForController(host)
        assertEquals(2, controller.viewControllers.size)
        controller.tabBar.plusButton!!.plusChildViewControllerButtonClicked()
        assertEquals(1, taps)
        assertEquals(-1 to "plus", selected)
    }

    @Test
    fun plusButtonWithoutAnImageIsNotRegistered() = withActivity { activity ->
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(CYLConstants.CYLTabBarItemTitle to "No image"), null, "host-test-no-image")
        assertNull(CYLPlusButton.plusButtonForTabBarContext("host-test-no-image", activity))
    }

    @Test
    fun configuredPlusTitleColorSurvivesTheTabBarTint() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Menu",
                CYLConstants.CYLPlusButtonBackgroundImage to image(activity), CYLConstants.CYLTabBarItemTitleColor to "#FFFFFF",
                CYLConstants.CYLTabBarItemSelectedTitleColor to "#FF0000", CYLConstants.CYLTabBarItemPageIdentifier to "menu"),
        )
        val controller = waitForController(host)
        val plus = controller.tabBar.plusButton as CYLConfigurationPlusButton
        fun drawnColor(): Int? = (plus.titleLabel.text as? android.text.Spanned)
            ?.getSpans(0, plus.titleLabel.text.length, android.text.style.ForegroundColorSpan::class.java)?.singleOrNull()?.foregroundColor
        // [EN] The tab bar tints the title on every selection change; the configured color is drawn over it.
        // [CN] TabBar 每次选中变化时为标题着色；配置的颜色绘制在其上。
        controller.selectedIndex = 1
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(android.graphics.Color.WHITE, drawnColor())
        plus.isSelected = true
        assertEquals(android.graphics.Color.RED, drawnColor())
        plus.isSelected = false
        assertEquals(android.graphics.Color.WHITE, drawnColor())
    }

    @Test
    fun aConfiguredPlusButtonOnLiquidGlassShowsItsSelectedImage() = withActivity { activity ->
        val host = hostView(activity)
        val normal = Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)
        val selected = Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)
        // [EN] As the React Native and Flutter hosts: two images and a page. [CN] 与 React Native、Flutter 宿主相同：两张图片与一个页面。
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, normal),
                CYLConstants.CYLTabBarItemSelectedImage to BitmapDrawable(activity.resources, selected),
                CYLConstants.CYLTabBarItemPageIdentifier to "menu"),
        )
        val controller = waitForController(host)
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        shadowOf(Looper.getMainLooper()).idle()
        val plus = controller.tabBar.plusButton!!
        fun shown() = (plus.currentImage as BitmapDrawable).bitmap
        assertSame(normal, shown())
        plus.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertSame(selected, shown())
        controller.tabBar.tabBarButtonArray[0].performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertSame(normal, shown())
    }

    @Test
    fun plusBadgeSitsOnTheVisibleImage() = withActivity { activity ->        // [EN] A 40 x 40 image whose visible part is 10..30: 10 px of transparent margin on each side.
        // [CN] 40 x 40 的图片，可见部分为 10..30：四周各有 10 像素透明边距。
        val bitmap = Bitmap.createBitmap(40, 40, Bitmap.Config.ARGB_8888)
        for (y in 10 until 30) for (x in 10 until 30) bitmap.setPixel(x, y, android.graphics.Color.BLUE)
        val drawable = BitmapDrawable(activity.resources, bitmap).apply { setTargetDensity(activity.resources.displayMetrics) }
        val visible = CYLConfigurationPlusButton.opaqueBounds(drawable)!!
        val size = drawable.intrinsicWidth.toFloat()
        assertEquals(size / 4, visible.left.toFloat(), 1f)
        assertEquals(size * 3 / 4, visible.right.toFloat(), 1f)
        assertEquals(size / 4, visible.top.toFloat(), 1f)
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(CYLConstants.CYLTabBarItemTitle to "Menu",
            CYLConstants.CYLPlusButtonBackgroundImage to drawable), null, "host-test-badge-offset")
        val plus = CYLPlusButton.plusButtonForTabBarContext("host-test-badge-offset", activity)!!
        val density = activity.resources.displayMetrics.density
        assertEquals(CYLOffset(-(drawable.intrinsicWidth - visible.right) / density, visible.top / density), plus.cylBadgeCenterOffset)
        assertTrue(plus.cylBadgeCenterOffset.horizontal < 0 && plus.cylBadgeCenterOffset.vertical > 0)
        assertNull(CYLConfigurationPlusButton.opaqueBounds(BitmapDrawable(activity.resources, Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888))))
    }

    @Test
    fun transparentStripPassesTouchesExceptOnThePlusButton() = withActivity { activity ->
        val root = FrameLayout(activity)
        activity.setContentView(root)
        val host = CYLTabBarHostView(activity).apply { heightIncludesOverflow = true }
        root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 400))
        fun layOut() {
            root.measure(android.view.View.MeasureSpec.makeMeasureSpec(1080, android.view.View.MeasureSpec.EXACTLY), android.view.View.MeasureSpec.makeMeasureSpec(2000, android.view.View.MeasureSpec.EXACTLY))
            root.layout(0, 0, 1080, 2000)
            shadowOf(Looper.getMainLooper()).idle()
        }
        layOut()
        var taps = 0
        var rectsChanged = 0
        host.didTapPlusButton = { taps++ }
        host.touchableRectsDidChange = { rectsChanged++ }
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Post",
                CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(120, 120, Bitmap.Config.ARGB_8888)),
                CYLConstants.CYLPlusButtonCenterYMultiplier to 0.0),
        )
        val controller = waitForController(host)
        val density = activity.resources.displayMetrics.density
        // [EN] As React Native and Flutter do: the view takes its preferred height. [CN] 与 React Native、Flutter 相同：视图使用其需要的高度。
        repeat(3) {
            layOut()
            host.layoutParams = host.layoutParams.apply { height = (host.preferredHeight * density).toInt() }
        }
        layOut()
        assertEquals(2, host.touchableRects.size)
        assertTrue(rectsChanged > 0)
        val bar = host.touchableRects[0]
        val plus = host.touchableRects[1]
        // [EN] The content starts below the strip; only the plus button reaches into it. [CN] 内容从透明区域下方开始；只有 PlusButton 伸入其中。
        assertEquals(controller.view.top.toFloat(), bar.top * density, 1f)
        assertTrue(plus.top < bar.top)
        fun touch(action: Int, x: Float, y: Float): Boolean {
            val event = android.view.MotionEvent.obtain(0, 0, action, x, y, 0)
            return host.dispatchTouchEvent(event).also { event.recycle() }
        }
        // [EN] In the strip, beside the plus button: not taken. [CN] 透明区域中、PlusButton 旁边：不接收。
        assertFalse(touch(android.view.MotionEvent.ACTION_DOWN, 4f, plus.top * density + 2))
        // [EN] The plus button's part in the strip: taken, and a tap. [CN] PlusButton 位于透明区域中的部分：接收，并完成点击。
        val x = plus.centerX() * density
        val y = (plus.top + (bar.top - plus.top) / 2) * density
        assertTrue(touch(android.view.MotionEvent.ACTION_DOWN, x, y))
        touch(android.view.MotionEvent.ACTION_UP, x, y)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, taps)
    }

    /**
     * [EN] The manifest at `manifestURL` is downloaded and its configuration is applied under the app's own one, which wins.
     * [CN] `manifestURL` 处的清单会被下载，它的配置位于 App 自己的配置之下，App 的配置优先。
     */
    @Test
    fun theManifestIsDownloadedAndItsConfigurationIsAppliedUnderTheAppsOwn() = withActivity { activity ->
        val host = hostView(activity)
        val file = File(activity.filesDir, "cyl-host-manifest.json")
        file.writeText(JSONObject(linkedMapOf<String, Any?>(
            "schemaVersion" to 1,
            "id" to "host-manifest",
            "version" to "1.0.0",
            "runtime" to mapOf("platforms" to listOf("android")),
            "tabBar" to mapOf("list" to listOf(
                mapOf("key" to "home", "text" to "Home", "pagePath" to "home"),
                mapOf("key" to "me", "text" to "Me", "pagePath" to "me"))),
        )).toString())
        var source: String? = null
        var failure: String? = null
        host.didApplyManifest = { source = it }
        host.didFailManifest = { failure = it }
        // [EN] The app's own configuration wins over the manifest's. [CN] App 自己的配置优先于清单的。
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerStyleType to "default")
        host.manifestURL = file.toURI().toString()
        waitUntil { source != null || failure != null }
        assertNull("the manifest failed: $failure", failure)
        assertEquals("remote", source)
        val controller = waitForController(host)
        assertEquals(2, controller.tabBarItems.size)
        assertEquals("Home", controller.tabBarItems[0].title)
        assertEquals("Me", controller.tabBarItems[1].title)
    }

    /**
     * [EN] A manifest that cannot be downloaded is reported; the tab bar keeps the app's own configuration.
     * [CN] 无法下载的清单会被报告；TabBar 保留 App 自己的配置。
     */
    @Test
    fun aManifestThatCannotBeDownloadedIsReported() = withActivity { activity ->
        val host = hostView(activity)
        var failure: String? = null
        host.didFailManifest = { failure = it }
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("A", "B"))
        host.manifestURL = File(activity.filesDir, "does-not-exist.json").toURI().toString()
        waitUntil { failure != null }
        assertNotNull(failure)
        val controller = waitForController(host)
        assertEquals(2, controller.tabBarItems.size)
    }
}
