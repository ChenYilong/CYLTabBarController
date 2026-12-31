package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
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

    // [EN] A plus button registration stayed after its host view was gone, so a context must never be given twice. Two views with
    //      the same identity hash cannot be produced in a test: the check that fails with a hash is that the numbers are counted.
    //      The other assertions hold with a hash too, as long as it does not collide.
    // [CN] PlusButton 的注册在宿主视图释放后曾一直保留，因此 context 绝不能重复。测试无法造出 identity hash 相同的两个视图：
    //      用 hash 时会失败的检查是编号连续计数。其他断言在 hash 不冲突时同样成立。
    @Test
    fun eachHostViewHasItsOwnContextForItsLife() = withActivity { activity ->
        val tabs = items("Home", "Me")
        val first = hostView(activity)
        first.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs,
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Post", CYLConstants.CYLTabBarItemImage to image(activity)),
        )
        val built = waitForController(first)
        assertNotNull(built.tabBar.plusButton)
        val context = built.context
        first.configuration = first.configuration!! + (CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Mine"))
        waitUntil { first.tabBarController !== built }
        assertEquals("kept across a rebuild", context, waitForController(first).context)
        (first.parent as ViewGroup).removeView(first)

        val second = hostView(activity)
        second.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabs)
        val later = waitForController(second)
        assertNotEquals(context, later.context)
        assertNull("no plus button of the released view", later.tabBar.plusButton)
        assertEquals("counted, not hashed", context!!.substringAfterLast('-').toLong() + 1, later.context!!.substringAfterLast('-').toLong())
    }

    private fun plusConfiguration(activity: FragmentActivity) = mapOf(
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
        CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Post", CYLConstants.CYLTabBarItemImage to image(activity)),
    )

    /** [EN] Sets `configuration` and waits for the controller built from it. [CN] 设置 `configuration` 并等待由它创建的控制器。 */
    private fun rebuild(host: CYLTabBarHostView, configuration: Map<String, Any?>): CYLTabBarController {
        val old = host.tabBarController
        host.configuration = configuration
        waitUntil { host.tabBarController !== old }
        return waitForController(host)
    }

    @Test
    fun aConfigurationWithoutAPlusButtonTakesItBack() = withActivity { activity ->
        val host = hostView(activity)
        val first = rebuild(host, plusConfiguration(activity))
        assertNotNull(first.tabBar.plusButton)
        val later = rebuild(host, mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me")))
        assertNull(later.tabBar.plusButton)
        assertEquals(-1, later.tabBar.plusButtonIndex())
        assertNull(CYLPlusButton.providerForTabBarContext(later.context))
    }

    @Test
    fun aPlusButtonTheAppRegisteredForItsContextStays() = withActivity { activity ->
        val context = "host-test-app-plus"
        @Suppress("UNCHECKED_CAST")
        val attributes = plusConfiguration(activity)[CYLConstants.CYLTabBarControllerPlusButton] as Map<String, Any?>
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, attributes, null, context)
        try {
            val provider = CYLPlusButton.providerForTabBarContext(context)
            val host = hostView(activity)
            val configuration = mapOf(
                CYLConstants.CYLTabBarControllerContext to context,
                CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            )
            assertNotNull(rebuild(host, configuration).tabBar.plusButton)
            assertNotNull(rebuild(host, configuration + (CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Mine"))).tabBar.plusButton)
            (host.parent as ViewGroup).removeView(host)
            assertSame(provider, CYLPlusButton.providerForTabBarContext(context))
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    // [EN] A removed view may be attached again, so what it registered is taken back at each removal and registered again.
    // [CN] 移除的视图可能重新附加，因此每次移除时撤销注册，附加时重新注册。
    @Test
    fun aRemovedHostViewLeavesNoPlusButtonBehindAndGetsItBack() = withActivity { activity ->
        val host = hostView(activity)
        val first = rebuild(host, plusConfiguration(activity))
        val context = first.context
        assertNotNull(CYLPlusButton.plusButtonForTabBarContext(context))
        val root = host.parent as ViewGroup
        root.removeView(host)
        assertNull(CYLPlusButton.providerForTabBarContext(context))
        assertNull(CYLPlusButton.plusButtonForTabBarContext(context))
        root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
        waitUntil { host.tabBarController.let { it != null && it !== first } }
        assertNotNull(waitForController(host).tabBar.plusButton)
    }

    // [EN] Two host views on one named context: removing one leaves the registration the other one uses.
    // [CN] 两个宿主视图使用同一个命名 context：移除其中一个不影响另一个使用的注册。
    @Test
    fun removingOneOfTwoHostViewsOnANamedContextKeepsItsPlusButton() = withActivity { activity ->
        val context = "host-test-shared-plus"
        val configuration = plusConfiguration(activity) + (CYLConstants.CYLTabBarControllerContext to context)
        try {
            val first = hostView(activity)
            val firstController = rebuild(first, configuration)
            val root = first.parent as ViewGroup
            val second = CYLTabBarHostView(activity)
            root.addView(second, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
            root.measure(android.view.View.MeasureSpec.makeMeasureSpec(1080, android.view.View.MeasureSpec.EXACTLY), android.view.View.MeasureSpec.makeMeasureSpec(2000, android.view.View.MeasureSpec.EXACTLY))
            root.layout(0, 0, 1080, 2000)
            rebuild(second, configuration)
            root.removeView(second)
            assertNotNull(CYLPlusButton.providerForTabBarContext(context))
            firstController.tabBar.cyl_reloadTabButtons()
            assertNotNull(firstController.tabBar.plusButton)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    @Test
    fun aHostViewWithoutTabsKeepsNoPlusButtonRegistered() = withActivity { activity ->
        val host = hostView(activity)
        val context = rebuild(host, plusConfiguration(activity)).context
        host.configuration = plusConfiguration(activity) + (CYLConstants.CYLTabBarControllerTabBarItemsAttributes to emptyList<Map<String, Any?>>())
        waitUntil { host.tabBarController == null }
        assertNull(CYLPlusButton.providerForTabBarContext(context))
        assertNotNull(rebuild(host, plusConfiguration(activity)).tabBar.plusButton)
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

    // [EN] No layout follows the end of the show animation: the touch areas are right from its start.
    // [CN] 显示动画结束后不会再布局：触摸区域从动画开始时就是正确的。
    @Test
    fun aBarShownAgainWithAnimationTakesTouchesAtItsPlace() = withActivity { activity ->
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
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Post",
                CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(120, 120, Bitmap.Config.ARGB_8888)),
                CYLConstants.CYLPlusButtonCenterYMultiplier to 0.0),
        )
        val controller = waitForController(host)
        val density = activity.resources.displayMetrics.density
        repeat(3) {
            layOut()
            host.layoutParams = host.layoutParams.apply { height = (host.preferredHeight * density).toInt() }
        }
        layOut()
        val before = host.touchableRects
        assertEquals(2, before.size)
        host.tabBarHidden = true
        shadowOf(Looper.getMainLooper()).idle()
        host.tabBarHidden = false
        assertTrue("the animation still holds the bar shifted", controller.tabBar.translationY > 0)
        assertEquals(before, host.touchableRects)
    }

    /** [EN] A host with a raised plus button, laid out at its preferred height. [CN] 带凸出 PlusButton、按首选高度布局的宿主。 */
    private fun hostWithPlusButton(activity: FragmentActivity): Pair<CYLTabBarHostView, () -> Unit> {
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
        host.configuration = mapOf(
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items("Home", "Me"),
            CYLConstants.CYLTabBarControllerPlusButton to mapOf(CYLConstants.CYLTabBarItemTitle to "Post",
                CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(120, 120, Bitmap.Config.ARGB_8888)),
                CYLConstants.CYLPlusButtonCenterYMultiplier to 0.0),
        )
        waitForController(host)
        repeat(3) {
            layOut()
            host.layoutParams = host.layoutParams.apply { height = (host.preferredHeight * activity.resources.displayMetrics.density).toInt() }
        }
        layOut()
        return host to ::layOut
    }

    // [EN] A bar the app moved itself takes touches where it is drawn. [CN] App 自己移动的 TabBar 在其绘制位置接收触摸。
    @Test
    fun aBarTheAppMovedTakesTouchesWhereItIsDrawn() = withActivity { activity ->
        val (host, layOut) = hostWithPlusButton(activity)
        val before = host.touchableRects[0].top
        host.tabBarController!!.tabBar.translationY = -8f
        host.requestLayout()
        layOut()
        host.layout(host.left, host.top, host.right, host.bottom + 1)
        assertEquals(before - 8 / activity.resources.displayMetrics.density, host.touchableRects[0].top, 0.5f)
    }

    // [EN] A bar hidden through the controller (scrolling hides it the same way) takes no touches. [CN] 由控制器隐藏（滚动隐藏同理）的 TabBar 不接收触摸。
    @Test
    fun aBarHiddenThroughTheControllerTakesNoTouches() = withActivity { activity ->
        val (host, layOut) = hostWithPlusButton(activity)
        var taps = 0
        host.didTapPlusButton = { taps++ }
        val before = host.touchableRects
        assertEquals(2, before.size)
        val density = activity.resources.displayMetrics.density
        val x = before[1].centerX() * density
        val y = (before[1].top + (before[0].top - before[1].top) / 2) * density
        fun tap() {
            for (action in listOf(android.view.MotionEvent.ACTION_DOWN, android.view.MotionEvent.ACTION_UP)) {
                val event = android.view.MotionEvent.obtain(0, 0, action, x, y, 0)
                host.dispatchTouchEvent(event)
                event.recycle()
            }
            shadowOf(Looper.getMainLooper()).idle()
        }
        tap()
        assertEquals("the tap reaches the plus button", 1, taps)
        for (animated in listOf(true, false)) {
            host.tabBarController!!.setTabBarHidden(true, animated)
            shadowOf(Looper.getMainLooper()).idle()
            layOut()
            assertTrue("animated=$animated: ${host.touchableRects}", host.touchableRects.isEmpty())
            tap()
            assertEquals("animated=$animated", 1, taps)
            host.tabBarController!!.setTabBarHidden(false, false)
            layOut()
            assertEquals("animated=$animated: back", before, host.touchableRects)
        }
    }

    @Test
    fun theKeyboardCoveringTheBarEndsTheHostViewsTouches() = withActivity { activity ->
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
        val x = plus.centerX() * density
        val y = (plus.top + (bar.top - plus.top) / 2) * density
        // [EN] The keyboard covers the bar: nothing of it takes a touch, the raised plus button included. [CN] 键盘盖住 TabBar：它的任何部分都不接收触摸，包括凸出的 PlusButton。
        fun keyboard(height: Int) {
            controller.windowInsets = {
                androidx.core.view.WindowInsetsCompat.Builder()
                    .setInsets(androidx.core.view.WindowInsetsCompat.Type.ime(), androidx.core.graphics.Insets.of(0, 0, 0, height)).build()
            }
            controller.view.viewTreeObserver.dispatchOnPreDraw()
            layOut()
        }
        // [EN] With swiping the pages take any touch, so only the host's own check refuses it. [CN] 开启滑动切页时页面接收任何触摸，只有宿主自身的判断会拒绝。
        controller.cyl_swipesBetweenPages = true
        controller.view.setOnTouchListener { _, _ -> true }
        keyboard(900)
        assertTrue(host.touchableRects.isEmpty())
        assertFalse(touch(android.view.MotionEvent.ACTION_DOWN, x, controller.view.top + controller.view.height - 2f))
        keyboard(0)
        controller.view.setOnTouchListener(null)
        assertEquals(2, host.touchableRects.size)
        // [EN] A press on the plus button ends when the keyboard comes up: its delegate goes away. [CN] 键盘弹出时 PlusButton 上的按压结束：它的代理即将移除。
        val actions = ArrayList<Int>()
        controller.tabBar.plusButton!!.setOnTouchListener { _, event -> actions.add(event.actionMasked); false }
        touch(android.view.MotionEvent.ACTION_DOWN, x, y)
        keyboard(900)
        assertEquals(listOf(android.view.MotionEvent.ACTION_DOWN, android.view.MotionEvent.ACTION_CANCEL), actions)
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
