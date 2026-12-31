package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.os.Looper
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.RelativeLayout
import java.util.concurrent.TimeUnit
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] The keyboard covers the tab bar, as on iOS: the bar is not drawn, touched or read above it, and the pages use the room
 *      down to it (docs/Android-Library.md). The window's insets are replaced, since Robolectric shows no
 *      keyboard; API 23 and 29 give them as the system window inset, API 30 and later as the IME's own.
 * [CN] 与 iOS 相同，键盘盖住 TabBar：TabBar 在键盘上方不绘制、不响应触摸、不被读屏朗读，页面使用直到键盘为止的空间（docs/Android-Library.md）。
 *      Robolectric 不显示键盘，因此替换窗口的 insets；API 23 与 29 以系统窗口 inset 表示，API 30 及以上以 IME 自身的 inset 表示。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [23, 29, 30, 34], qualifiers = "w1080dp-h2400dp-mdpi")
class CYLTabBarKeyboardTest : CYLRobolectricTestCase() {

    // [EN] The controller's view in a host view smaller than the window, as a window resized for the keyboard makes it smaller. [CN] 控制器视图放在小于窗口的宿主中，键盘缩小窗口时它随之变小。
    private val width = 1000
    private val height = 2000
    private val keyboard = 900
    private val navigation = 48

    /** [EN] The window's insets with a keyboard `ime` px high (0: none) over a navigation bar. [CN] 导航栏之上高 `ime` 像素的键盘（0 表示没有）的窗口 insets。 */
    @Suppress("DEPRECATION")
    private fun window(ime: Int, floating: Boolean = false, navigation: Int = this.navigation): WindowInsetsCompat {
        val builder = WindowInsetsCompat.Builder()
        if (Build.VERSION.SDK_INT >= 30) {
            builder.setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, navigation))
                .setInsetsIgnoringVisibility(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, navigation))
                .setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, ime))
                .setVisible(WindowInsetsCompat.Type.ime(), ime > 0 || floating)
        } else {
            // [EN] Built insets carry no root, whose stable inset compat takes the navigation bar from: the keyboard alone.
            // [CN] 构造出的 insets 没有根节点（compat 从根节点的 stable inset 得到导航栏）：只给键盘。
            builder.setSystemWindowInsets(Insets.of(0, 0, 0, ime))
        }
        return builder.build()
    }

    private class Screen(val controller: CYLTabBarController, var insets: WindowInsetsCompat) {
        var pagesBottomInset = -1
        var pagesKeyboardInset = -1
        var pagesSeeKeyboard = false
    }

    private fun show(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default,
        context: String? = null, parent: ViewGroup = FrameLayout(activity),
        viewWidth: Int = width, viewHeight: Int = height, navigation: Int = this.navigation): Screen {
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("Home", "Me"), style, context)
        val screen = Screen(controller, window(0, navigation = navigation))
        controller.windowInsets = { screen.insets }
        ViewCompat.setOnApplyWindowInsetsListener(controller.pagesContainer) { _, insets ->
            screen.pagesBottomInset = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
            screen.pagesKeyboardInset = insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
            screen.pagesSeeKeyboard = insets.isVisible(WindowInsetsCompat.Type.ime())
            insets
        }
        parent.addView(controller.view, FrameLayout.LayoutParams(viewWidth, viewHeight))
        activity.setContentView(parent)
        idle()
        frame(screen)
        return screen
    }

    private fun resize(controller: CYLTabBarController, viewWidth: Int, viewHeight: Int) {
        controller.view.layoutParams = FrameLayout.LayoutParams(viewWidth, viewHeight)
        idle()
    }

    /** [EN] One frame: true when it was dropped to be laid out again. [CN] 一帧：返回 true 表示该帧被丢弃、需重新布局。 */
    private fun frame(screen: Screen): Boolean {
        val dropped = screen.controller.view.viewTreeObserver.dispatchOnPreDraw()
        idle()
        return dropped
    }

    // [EN] One frame without moving the clock on. [CN] 不推进时钟的一帧。
    private fun frameNow(screen: Screen) {
        screen.controller.view.viewTreeObserver.dispatchOnPreDraw()
        shadowOf(Looper.getMainLooper()).idle()
    }

    /** [EN] The keyboard comes up: `resized` is a window that gives the column less room (adjustResize). [CN] 键盘弹出：`resized` 表示窗口缩小列的高度（adjustResize）。 */
    private fun keyboardUp(screen: Screen, resized: Boolean, ime: Int = keyboard) {
        screen.insets = window(ime)
        if (resized) resize(screen.controller, width, height - ime)
        frame(screen)
    }

    private fun keyboardDown(screen: Screen) {
        screen.insets = window(0)
        resize(screen.controller, width, height)
        frame(screen)
    }

    private fun assertCovered(screen: Screen, message: String) {
        val view = screen.controller.view
        assertTrue("$message: the bar's top ${screen.controller.tabBar.top} is not below the view ${view.height}", screen.controller.tabBar.top >= view.height)
        // [EN] Below API 30 the pages of a floating bar reach under the keyboard by the inset they hold. [CN] API 30 以下浮动 TabBar 的页面按其持有的 inset 向键盘下方延伸。
        // [EN] Only where the view ends at the keyboard or below its top. [CN] 仅当视图结束于键盘顶部或其下方时。
        val at = IntArray(2).also { view.getLocationInWindow(it) }
        val reaches = at[1] + view.height >= view.rootView.height - screen.insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
        val floating = Build.VERSION.SDK_INT < 30 && screen.controller.tabBar.styleRenderer.drawsPagesUnderTabBar && reaches
        val under = if (floating) maxOf(0, screen.pagesBottomInset, screen.pagesKeyboardInset) else 0
        assertEquals("$message: the pages reach the keyboard", view.height + under, screen.controller.pagesContainer.bottom)
    }

    @Test
    fun theBarNeverRidesOnTheKeyboardInAnyStyleOrWindow() = withActivity { activity ->
        for (style in CYLEnums.CYLTabBarStyleType.values()) for (resized in listOf(true, false)) {
            val screen = show(activity, style)
            val bar = screen.controller.tabBar
            val restingTop = bar.top
            val restingPages = screen.controller.pagesContainer.height
            assertEquals("$style: at rest on the bottom", height, bar.bottom)
            keyboardUp(screen, resized)
            if (resized) assertCovered(screen, "$style") else {
                // [EN] Nothing made room: the bar keeps its place and is only not drawn, touched or read. [CN] 没有留出空间：TabBar 位置不变，只是不绘制、不响应触摸、不被朗读。
                assertTrue("$style: covered", screen.controller.isTabBarCoveredByKeyboard)
                assertEquals("$style: the bar keeps its place", restingTop, bar.top)
                assertEquals("$style: the pages keep their size", restingPages, screen.controller.pagesContainer.height)
            }
            keyboardDown(screen)
            assertEquals("$style resized=$resized: back at its place", restingTop, bar.top)
            assertEquals("$style resized=$resized: back at its place", height, bar.bottom)
            assertEquals("$style resized=$resized: the pages are as before", restingPages, screen.controller.pagesContainer.height)
        }
    }

    // [EN] A phone in landscape: 1080 high, a keyboard about 400, the navigation buttons at the side, none below.
    // [CN] 横屏手机：窗口高 1080，键盘约 400，导航键在侧面，底部没有。
    @Test
    @Config(sdk = [23, 29, 30, 34], qualifiers = "w2400dp-h1080dp-land-mdpi")
    fun inLandscapeTheBarLiesBelowThePage() = withActivity { activity ->
        for (style in CYLEnums.CYLTabBarStyleType.values()) {
            // [EN] As large as the window from the start: a larger view reads the overflow as a system bar.
            // [CN] 一开始就与窗口同大：更大的视图会把超出部分当作系统栏。
            val screen = show(activity, style, viewWidth = ViewGroup.LayoutParams.MATCH_PARENT,
                viewHeight = ViewGroup.LayoutParams.MATCH_PARENT, navigation = 0)
            val view = screen.controller.view
            val atRest = view.height
            val bar = screen.controller.tabBar
            val restingTop = bar.top
            assertEquals("$style: the bar is on the bottom", atRest, bar.bottom)
            assertTrue("$style: the pages have room, the bar's top is $restingTop", restingTop > atRest / 2)
            screen.insets = window(400, navigation = 0)
            resize(screen.controller, 2400, atRest - 400)
            frame(screen)
            assertTrue("$style: covered", screen.controller.isTabBarCoveredByKeyboard)
            assertCovered(screen, "$style")
            screen.insets = window(0, navigation = 0)
            resize(screen.controller, 2400, atRest)
            frame(screen)
            assertEquals("$style: back at its place", restingTop, bar.top)
            assertEquals("$style: back on the bottom", atRest, bar.bottom)
        }
    }

    // [EN] A page that handles the keyboard as documented, its field at the bottom: it must not be squeezed to no height
    //      on the way, or the field gives up the focus.
    // [CN] 按文档自行处理键盘、输入框位于底部的页面：途中不能被压到零高度，否则输入框会失去焦点。
    private fun assertTheFieldKeepsTheFocus(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType, wide: Int, ime: Int) {
        val screen = show(activity, style, viewWidth = ViewGroup.LayoutParams.MATCH_PARENT,
            viewHeight = ViewGroup.LayoutParams.MATCH_PARENT, navigation = 0)
        val field = EditText(activity)
        val page = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            addView(View(activity), LinearLayout.LayoutParams(1, 0, 1f))
            addView(field, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        }
        ViewCompat.setOnApplyWindowInsetsListener(page) { _, insets ->
            var end = page.height
            var child: View = page
            while (true) {
                val parent = child.parent as? View ?: break
                end += child.top - parent.scrollY
                child = parent
            }
            val below = page.rootView.height - end
            // [EN] As the demo page: the keyboard is read from the window. [CN] 与演示页面一致：键盘从窗口读取。
            val keyboard = screen.insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
            val bar = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
            page.setPadding(0, 0, 0, if (keyboard > below) keyboard - below else bar)
            insets
        }
        screen.controller.pagesContainer.addView(page, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        idle()
        frame(screen)
        assertTrue("$style: the field takes the focus", field.requestFocus())
        val heights = mutableListOf<Int>()
        var focusChanges = 0
        field.addOnLayoutChangeListener { _, _, top, _, bottom, _, _, _, _ -> heights.add(bottom - top) }
        field.setOnFocusChangeListener { _, _ -> focusChanges++ }
        val atRest = screen.controller.view.height
        screen.insets = window(ime, navigation = 0)
        resize(screen.controller, wide, atRest - ime)
        frame(screen)
        frame(screen)
        assertTrue("$style: still focused", field.isFocused)
        assertTrue("$style: never laid out without a height, $heights", heights.all { it > 0 })
        assertEquals("$style: no focus change", 0, focusChanges)
        (screen.controller.view.parent as ViewGroup).removeView(screen.controller.view)
    }

    // [EN] Landscape: little height is left beside a keyboard. [CN] 横屏：键盘之外剩余高度很小。
    @Config(sdk = [30, 34], qualifiers = "w2400dp-h1080dp-land-mdpi")
    @Test
    fun aFocusedFieldKeepsTheFocusWhenTheKeyboardOpensInLandscape() = withActivity { activity ->
        for (style in CYLEnums.CYLTabBarStyleType.values()) assertTheFieldKeepsTheFocus(activity, style, 2400, 560)
    }

    @Config(sdk = [30, 34])
    @Test
    fun aFocusedFieldKeepsTheFocusWhenTheKeyboardOpensInPortrait() = withActivity { activity ->
        for (style in CYLEnums.CYLTabBarStyleType.values()) assertTheFieldKeepsTheFocus(activity, style, width, 900)
    }

    // [EN] A header above the controller and a parent that measures it twice in a pass, the documented page padding by its
    //      bottom inset: frames are drawn again with the keyboard up.
    // [CN] 控制器上方有标题栏、父视图每次布局测量两次、页面按文档以底部 inset 留内边距：键盘弹出时仍能继续绘制。
    @Test
    @Config(sdk = [30, 34])
    fun aParentThatMeasuresTwiceDoesNotKeepDroppingFrames() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)) for (relative in listOf(true, false)) {
            val screen = show(activity, style)
            val view = screen.controller.view
            (view.parent as ViewGroup).removeView(view)
            val header = View(activity).apply { id = View.generateViewId() }
            val box: ViewGroup = if (relative) RelativeLayout(activity).apply {
                addView(header, RelativeLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 168))
                addView(view, RelativeLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
                    .apply { addRule(RelativeLayout.BELOW, header.id) })
            } else LinearLayout(activity).apply {
                orientation = LinearLayout.VERTICAL
                addView(header, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 168))
                addView(view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT, 1f))
            }
            val outer = FrameLayout(activity)
            outer.addView(box, FrameLayout.LayoutParams(width, height))
            activity.setContentView(outer)
            val page = View(activity)
            ViewCompat.setOnApplyWindowInsetsListener(page) { _, insets ->
                page.setPadding(0, 0, 0, insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom)
                insets
            }
            (screen.controller.viewControllers[0].view as FrameLayout).addView(page)
            idle()
            frame(screen)
            // [EN] The box ends at the keyboard's top, as in a resized window. [CN] 容器结束于键盘顶部，与被缩小的窗口一致。
            val top = IntArray(2).also { box.getLocationInWindow(it) }[1]
            screen.insets = window(keyboard)
            box.layoutParams = FrameLayout.LayoutParams(width, view.rootView.height - keyboard - top)
            idle()
            repeat(4) { frame(screen) }
            assertFalse("$style relative=$relative: frames are dropped for ever", view.viewTreeObserver.dispatchOnPreDraw())
        }
    }

    // [EN] Android's documented way of following the keyboard: the view has its full height first, the animation's first step
    //      lifts it afterwards, from a listener added later than the controller's.
    // [CN] Android 文档中跟随键盘的做法：视图先恢复完整高度，动画第一步随后由比控制器更晚添加的监听器把它抬起。
    @Test
    fun theBarStaysCoveredWhenTheFirstStepLiftsTheViewAfterTheCheck() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        keyboardUp(screen, resized = true)
        var lift = true
        view.viewTreeObserver.addOnPreDrawListener {
            if (lift && screen.insets.getInsets(WindowInsetsCompat.Type.ime()).bottom == 0) {
                lift = false
                view.translationY = -keyboard.toFloat()
            }
            true
        }
        // [EN] Without moving the clock on by a second: the half second of standing still would be over.
        // [CN] 时钟不能前进一秒：否则半秒静止的时限已过。
        fun next() {
            shadowOf(Looper.getMainLooper()).idleFor(50, TimeUnit.MILLISECONDS)
            frameNow(screen)
        }
        screen.insets = window(0)
        view.layoutParams = FrameLayout.LayoutParams(width, height)
        next()
        next()
        assertFalse("the first step ran", lift)
        assertEquals("the view has its full height", height, view.height)
        assertTrue("lifted", screen.controller.isTabBarCoveredByKeyboard)
        view.translationY = 0f
        next()
        assertFalse("back at its place", screen.controller.isTabBarCoveredByKeyboard)
    }

    @Test
    fun aResizedWindowShowsTheBarInTheFirstDrawnFrame() = withActivity { activity ->
        val screen = show(activity)
        keyboardUp(screen, resized = true)
        screen.insets = window(0)
        screen.controller.view.layoutParams = FrameLayout.LayoutParams(width, height)
        // [EN] Without moving the clock on by a second: the half second of standing still would be over.
        // [CN] 时钟不能前进一秒：否则半秒静止的时限已过。
        var dropped = true
        var tries = 0
        while (dropped && tries++ < 4) {
            shadowOf(Looper.getMainLooper()).idleFor(50, TimeUnit.MILLISECONDS)
            dropped = screen.controller.view.viewTreeObserver.dispatchOnPreDraw()
        }
        assertFalse("a frame is drawn", dropped)
        assertFalse("with the bar", screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] Nothing is resized, so nothing else asks for another frame: the held check drops its own.
    // [CN] 没有任何尺寸变化，也就没有别的原因请求下一帧：被暂缓的检查自己丢弃该帧。
    @Test
    fun theHeldFrameIsDroppedWhereNothingIsResized() = withActivity { activity ->
        val screen = show(activity)
        keyboardUp(screen, resized = false)
        screen.insets = window(0)
        val observer = screen.controller.view.viewTreeObserver
        assertTrue("held", observer.dispatchOnPreDraw())
        assertTrue("still covered", screen.controller.isTabBarCoveredByKeyboard)
        assertTrue("the bar comes back", observer.dispatchOnPreDraw())
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
        assertFalse("and is drawn", observer.dispatchOnPreDraw())
    }

    // [EN] A rotation and "no keyboard" in one layout: the old place is not waited for. [CN] 旋转与“无键盘”发生在同一次布局：不等待原位置。
    @Test
    fun aRotationInTheSameLayoutAsTheClosingWaitsForNothing() = withActivity { activity ->
        val screen = show(activity)
        keyboardUp(screen, resized = true)
        screen.insets = window(0)
        screen.controller.view.layoutParams = FrameLayout.LayoutParams(width - 100, height - 500)
        shadowOf(Looper.getMainLooper()).idleFor(50, TimeUnit.MILLISECONDS)
        frameNow(screen)
        frameNow(screen)
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] Edge to edge under AppCompat's action bar layout: the insets handed to the controller count the keyboard into the system bars.
    // [CN] edge-to-edge 且使用 AppCompat 的 ActionBar 布局：传给控制器的 insets 把键盘计入系统栏。
    @Test
    @Config(sdk = [30, 34])
    fun aKeyboardCountedIntoTheSystemBarsLeavesNoStripAboveIt() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.System)) {
            val screen = show(activity, style)
            val view = screen.controller.view
            val pages = screen.controller.pagesContainer
            val list = android.widget.ScrollView(activity).apply {
                addView(View(activity).apply { minimumHeight = 6000 }, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 6000))
            }
            (screen.controller.viewControllers[0].view as FrameLayout).addView(list)
            ViewCompat.dispatchApplyWindowInsets(view, window(0))
            idle()
            frame(screen)
            list.scrollTo(0, 100000)
            idle()
            val atRest = pages.bottom
            val atEnd = list.scrollY
            screen.insets = window(keyboard)
            ViewCompat.dispatchApplyWindowInsets(view, window(keyboard, navigation = keyboard))
            idle()
            repeat(2) { frame(screen) }
            assertTrue("$style: covered", screen.controller.isTabBarCoveredByKeyboard)
            assertEquals("$style: the pages reach the keyboard", view.height - keyboard, pages.bottom)
            screen.insets = window(0)
            ViewCompat.dispatchApplyWindowInsets(view, window(0))
            idle()
            repeat(2) { frame(screen) }
            assertEquals("$style: as before", atRest, pages.bottom)
            assertEquals("$style: still at its end", atEnd, list.scrollY)
        }
    }

    // [EN] The same window with the bar hidden by the app: it takes no area, the pages keep the whole height.
    // [CN] 同一窗口下 App 隐藏了 TabBar：它不占区域，页面保持完整高度。
    @Test
    @Config(sdk = [30, 34])
    fun aHiddenBarLeavesThePagesTheWholeViewUnderACountedKeyboard() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        screen.controller.setTabBarHidden(true, false)
        ViewCompat.dispatchApplyWindowInsets(view, window(0))
        idle()
        frame(screen)
        screen.insets = window(keyboard)
        ViewCompat.dispatchApplyWindowInsets(view, window(keyboard, navigation = keyboard))
        idle()
        repeat(2) { frame(screen) }
        assertEquals(view.height, screen.controller.pagesContainer.bottom)
    }

    // [EN] The demo page's arithmetic (`ime` minus the room below the page) in that window: no padding, the field at the keyboard's top.
    // [CN] 该窗口下演示页面的算法（`ime` 减去页面下方的空间）：不留白，输入框位于键盘顶部。
    @Test
    @Config(sdk = [30, 34])
    fun aPageThatHandlesACountedKeyboardPadsNothing() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        val field = View(activity)
        val page = FrameLayout(activity).apply {
            addView(field, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 100, android.view.Gravity.BOTTOM))
        }
        (screen.controller.viewControllers[0].view as FrameLayout).addView(page)
        ViewCompat.dispatchApplyWindowInsets(view, window(0))
        idle()
        frame(screen)
        screen.insets = window(keyboard)
        ViewCompat.dispatchApplyWindowInsets(view, window(keyboard, navigation = keyboard))
        idle()
        repeat(2) { frame(screen) }
        // [EN] The page's bottom edge in the controller's view, which ends where the window does. [CN] 页面底边在控制器视图中的位置；该视图结束于窗口底部。
        fun bottomOf(child: View): Int {
            var end = child.height
            var at = child
            while (at !== view) {
                val parent = at.parent as View
                end += at.top - parent.scrollY
                at = parent
            }
            return end
        }
        page.setPadding(0, 0, 0, maxOf(0, keyboard - (view.height - bottomOf(page))))
        idle()
        assertEquals("padding", 0, page.paddingBottom)
        assertEquals("the field ends at the keyboard's top", view.height - keyboard, bottomOf(field))
    }

    // [EN] The same window in a scrolling parent: the controller keeps its content's height, not 0 and not the size hint.
    // [CN] 同一窗口、位于滚动父视图中：控制器保持内容高度，而非 0 或尺寸提示。
    @Test
    @Config(sdk = [30, 34])
    fun anUnspecifiedHeightKeepsItsContentUnderACountedKeyboard() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.System)) {
            val screen = show(activity, style)
            val view = screen.controller.view
            screen.insets = window(keyboard)
            ViewCompat.dispatchApplyWindowInsets(view, window(keyboard, navigation = keyboard))
            idle()
            for (hint in listOf(0, 500)) {
                view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(hint, View.MeasureSpec.UNSPECIFIED))
                assertTrue("$style, hint $hint: ${view.measuredHeight}", view.measuredHeight > keyboard)
            }
        }
    }

    // [EN] A parent with 100 px below the controller hands down reduced insets: the pages still reach the keyboard.
    // [CN] 控制器下方有 100 px 内容的父视图向下传递缩减后的 insets：页面仍延伸到键盘。
    @Test
    @Config(sdk = [30, 34])
    fun aParentThatReducesTheCountedInsetsLeavesNoStripEither() = withActivity { activity ->
        val below = 100
        val screen = show(activity, viewHeight = height - below)
        val view = screen.controller.view
        ViewCompat.dispatchApplyWindowInsets(view, window(0, navigation = 0))
        idle()
        frame(screen)
        screen.insets = window(keyboard)
        ViewCompat.dispatchApplyWindowInsets(view, window(keyboard - below, navigation = keyboard - below))
        idle()
        repeat(2) { frame(screen) }
        assertEquals("the pages reach the keyboard", height - keyboard, screen.controller.pagesContainer.bottom)
    }

    // [EN] The same window with a floating bar: the pages' bottom inset is the keyboard, not the bar grown by it.
    // [CN] 同一窗口下的浮动 TabBar：页面的底部 inset 是键盘高度，而非随之增高的 TabBar。
    @Test
    @Config(sdk = [30, 34])
    fun aKeyboardCountedIntoTheSystemBarsIsTheInsetUnderAFloatingBar() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val screen = show(activity, style)
            val view = screen.controller.view
            ViewCompat.dispatchApplyWindowInsets(view, window(0))
            idle()
            frame(screen)
            val atRest = screen.pagesBottomInset
            screen.insets = window(keyboard)
            ViewCompat.dispatchApplyWindowInsets(view, window(keyboard, navigation = keyboard))
            idle()
            repeat(2) { frame(screen) }
            assertEquals("$style: the keyboard", keyboard, screen.pagesBottomInset)
            screen.insets = window(0)
            ViewCompat.dispatchApplyWindowInsets(view, window(0))
            idle()
            repeat(2) { frame(screen) }
            assertEquals("$style: as before", atRest, screen.pagesBottomInset)
        }
    }

    // [EN] A container that passes down only the insets it did not cover: the bar has no safe area while the view is short.
    // [CN] 容器只向下传递自己未覆盖的 insets：视图偏短期间 TabBar 没有安全区。
    @Test
    @Config(sdk = [30, 34])
    fun aListAtItsEndStaysThereWhenTheSafeAreaComesBackWithTheLastStep() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        val list = android.widget.ScrollView(activity).apply {
            addView(View(activity).apply { minimumHeight = 6000 }, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 6000))
        }
        (screen.controller.viewControllers[0].view as FrameLayout).addView(list)
        ViewCompat.dispatchApplyWindowInsets(view, window(0))
        idle()
        frame(screen)
        list.scrollTo(0, 100000)
        idle()
        val atEnd = list.scrollY
        val barHeight = screen.controller.tabBar.height
        assertTrue("scrolled, $atEnd", atEnd > 0)
        keyboardUp(screen, resized = true)
        screen.insets = window(0)
        ViewCompat.dispatchApplyWindowInsets(view, window(0, navigation = 0))
        for (step in listOf(height - 800, height - 30, height - 5, height)) {
            if (step == height) ViewCompat.dispatchApplyWindowInsets(view, window(0))
            view.layoutParams = FrameLayout.LayoutParams(width, step)
            shadowOf(Looper.getMainLooper()).idleFor(50, TimeUnit.MILLISECONDS)
            frameNow(screen)
            if (step == height - 30) assertTrue("the bar is lower without its safe area", screen.controller.tabBar.measuredHeight < barHeight)
        }
        idle()
        frame(screen)
        assertEquals("still at its end", atEnd, list.scrollY)
    }

    // [EN] A full height measure comes first (a parent that measures twice, or a lift that follows): the room comes back.
    // [CN] 先有一次完整高度的测量（父视图测量两次，或随后才抬起）：留出的空间重新生效。
    @Test
    fun thePagesFillTheViewAgainAfterAMeasureAtFullHeight() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        val pages = screen.controller.pagesContainer
        val barHeight = screen.controller.tabBar.height
        val atRest = pages.height
        keyboardUp(screen, resized = true)
        screen.insets = window(0)
        for (step in listOf(height - 800, height - 100)) {
            view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
            view.layoutParams = FrameLayout.LayoutParams(width, step)
            shadowOf(Looper.getMainLooper()).idleFor(50, TimeUnit.MILLISECONDS)
            frameNow(screen)
            assertEquals("$step", minOf(step - view.paddingTop, height - view.paddingTop - barHeight), pages.height)
        }
        keyboardDown(screen)
        assertEquals(atRest, pages.height)
    }

    // [EN] A container that gives the height back in steps while the keyboard closes (Compose `imePadding`): a list at its end
    //      under a classic bar is where it was. [CN] 容器在键盘收起时分步归还高度（Compose 的 `imePadding`）：经典 TabBar 下位于底部的
    //      列表保持原位。
    @Test
    fun aListAtItsEndStaysThereWhenTheHeightComesBackInSteps() = withActivity { activity ->
        for (scrollView in listOf(true, false)) {
            val screen = show(activity)
            val view = screen.controller.view
            val list: ViewGroup = if (scrollView) android.widget.ScrollView(activity).apply {
                addView(View(activity).apply { minimumHeight = 6000 }, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 6000))
            } else android.widget.ListView(activity).apply {
                adapter = android.widget.ArrayAdapter(activity, android.R.layout.simple_list_item_1, List(100) { "Row ${it + 1}" })
            }
            (screen.controller.viewControllers[0].view as FrameLayout).addView(list)
            idle()
            frame(screen)
            if (list is android.widget.ListView) list.setSelection(99) else list.scrollTo(0, 100000)
            idle()
            fun position() = if (list is android.widget.ListView) "${list.firstVisiblePosition} ${list.getChildAt(0).top}" else "${list.scrollY}"
            val atEnd = position()
            assertTrue("scrolled, $atEnd", if (list is android.widget.ListView) list.firstVisiblePosition > 0 else list.scrollY > 0)
            keyboardUp(screen, resized = true)
            screen.insets = window(0)
            for (step in listOf(height - 800, height - 100, height - 5, height)) {
                view.layoutParams = FrameLayout.LayoutParams(width, step)
                shadowOf(Looper.getMainLooper()).idleFor(50, TimeUnit.MILLISECONDS)
                frameNow(screen)
            }
            idle()
            frame(screen)
            assertEquals("${list.javaClass.simpleName}: still at its end", atEnd, position())
        }
    }

    // [EN] A header above the controller, hidden with the keyboard up and back in the same layout as the closing.
    // [CN] 控制器上方的标题栏在键盘弹出时隐藏，收起时在同一次布局中回来。
    @Test
    fun aListAtItsEndStaysThereWhenAHeaderComesBackWithTheClosing() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.FlatDesign)) {
            val screen = show(activity, style)
            val view = screen.controller.view
            (view.parent as ViewGroup).removeView(view)
            val header = View(activity)
            val box = LinearLayout(activity).apply {
                orientation = LinearLayout.VERTICAL
                addView(header, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 200))
                addView(view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
            }
            val outer = FrameLayout(activity)
            outer.addView(box, FrameLayout.LayoutParams(width, height))
            activity.setContentView(outer)
            val list = android.widget.ScrollView(activity).apply {
                clipToPadding = false
                addView(View(activity).apply { minimumHeight = 6000 }, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 6000))
            }
            ViewCompat.setOnApplyWindowInsetsListener(list) { _, insets ->
                list.setPadding(0, 0, 0, insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom)
                insets
            }
            (screen.controller.viewControllers[0].view as FrameLayout).addView(list)
            ViewCompat.dispatchApplyWindowInsets(view, window(0))
            idle()
            frame(screen)
            list.scrollTo(0, 100000)
            idle()
            val atEnd = list.scrollY
            assertTrue("$style: scrolled, $atEnd", atEnd > 0)
            val top = IntArray(2).also { box.getLocationInWindow(it) }[1]
            screen.insets = window(keyboard)
            header.visibility = View.GONE
            box.layoutParams = FrameLayout.LayoutParams(width, view.rootView.height - keyboard - top)
            idle()
            repeat(2) { frame(screen) }
            screen.insets = window(0)
            header.visibility = View.VISIBLE
            box.layoutParams = FrameLayout.LayoutParams(width, height)
            idle()
            repeat(3) { frame(screen) }
            assertEquals("$style: still at its end", atEnd, list.scrollY)
        }
    }

    @Test
    fun theFrameWithTheBarOnTheKeyboardIsDropped() = withActivity { activity ->
        val screen = show(activity)
        screen.insets = window(keyboard)
        shadowOf(screen.controller.view).clearWasInvalidated()
        assertTrue("not drawn", screen.controller.view.viewTreeObserver.dispatchOnPreDraw())
        assertTrue("its drawing is recorded again", shadowOf(screen.controller.view).wasInvalidated())
        idle()
        assertFalse("the next frame is", screen.controller.view.viewTreeObserver.dispatchOnPreDraw())
    }

    // [EN] API 30 and later: below it the built insets cannot say that a floating keyboard is visible. [CN] 仅 API 30 及以上：更低版本构造的 insets 无法表示悬浮键盘可见。
    @Test
    @Config(sdk = [30, 34])
    fun aFloatingOrAHardwareKeyboardChangesNothing() = withActivity { activity ->
        val screen = show(activity)
        val top = screen.controller.tabBar.top
        screen.insets = window(0, floating = true)
        assertFalse(frame(screen))
        assertEquals(top, screen.controller.tabBar.top)
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] On API 23 to 29 the compat library caps a page's system bar inset at the navigation bar, 0 here: API 30 and later.
    // [CN] API 23 至 29 上 compat 库把页面的系统栏 inset 限制为导航栏高度（这里为 0）：仅 API 30 及以上。
    @Test
    @Config(sdk = [30, 34])
    fun aFloatingBarIsNoBottomInsetOfThePagesWhileCovered() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val screen = show(activity, style)
            ViewCompat.requestApplyInsets(screen.controller.view)
            idle()
            val resting = screen.pagesBottomInset
            assertTrue("$style: the bar's height is the inset at rest, $resting", resting > 0)
            keyboardUp(screen, resized = true)
            assertEquals("$style: no empty strip above the keyboard", 0, screen.pagesBottomInset)
            keyboardDown(screen)
            assertEquals("$style: the inset is back", resting, screen.pagesBottomInset)
        }
    }

    @Test
    @Config(sdk = [30, 34])
    fun insetsConsumedAboveTheControllerDoNotKeepTheStrip() = withActivity { activity ->
        val parent = FrameLayout(activity)
        ViewCompat.setOnApplyWindowInsetsListener(parent) { _, _ -> WindowInsetsCompat.CONSUMED }
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, parent = parent)
        screen.pagesBottomInset = -1
        keyboardUp(screen, resized = true)
        assertEquals(0, screen.pagesBottomInset)
        assertEquals("who consumed the keyboard's insets applies them, not the pages too", 0, screen.pagesKeyboardInset)
        keyboardDown(screen)
        assertTrue("the inset is back, ${screen.pagesBottomInset}", screen.pagesBottomInset > 0)
    }

    // [EN] As AppCompat's action bar layout: the insets come down when the window's change, a request brings nothing.
    // [CN] 模拟 AppCompat 的 ActionBar 布局：insets 仅在窗口变化时向下传递，请求不会带来任何分发。
    private fun deliver(screen: Screen) {
        ViewCompat.dispatchApplyWindowInsets(screen.controller.view, screen.insets)
        idle()
    }

    @Test
    @Config(sdk = [30, 34])
    fun thePagesInsetFollowsTheKeyboardWhenInsetsComeDownOnlyOnAChange() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val parent = FrameLayout(activity)
            ViewCompat.setOnApplyWindowInsetsListener(parent) { _, _ -> WindowInsetsCompat.CONSUMED }
            val screen = show(activity, style, parent = parent)
            deliver(screen)
            val resting = screen.pagesBottomInset
            assertTrue("$style: the bar's height is the inset at rest, $resting", resting > 0)
            screen.insets = window(keyboard)
            deliver(screen)
            frame(screen)
            assertEquals("$style: not resized, the bar's inset stays", resting, screen.pagesBottomInset)
            assertEquals("$style: the keyboard's inset reaches the page", keyboard, screen.pagesKeyboardInset)
            resize(screen.controller, width, height - keyboard)
            frame(screen)
            assertEquals("$style: no empty strip above the keyboard", 0, screen.pagesBottomInset)
            assertEquals("$style: the keyboard's inset goes on as it came", keyboard, screen.pagesKeyboardInset)
            deliver(screen)
            assertEquals("$style: also when it comes down with the room already made", keyboard, screen.pagesKeyboardInset)
            screen.insets = window(0)
            deliver(screen)
            resize(screen.controller, width, height)
            frame(screen)
            assertEquals("$style: the last row scrolls above the bar again", resting, screen.pagesBottomInset)
        }
    }

    @Test
    @Config(sdk = [30, 34])
    fun aNewBarHeightReachesThePagesWhenInsetsComeDownOnlyOnAChange() = withActivity { activity ->
        val parent = FrameLayout(activity)
        ViewCompat.setOnApplyWindowInsetsListener(parent) { _, _ -> WindowInsetsCompat.CONSUMED }
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, parent = parent)
        deliver(screen)
        val resting = screen.pagesBottomInset
        screen.controller.tabBarHeight += 20f
        screen.controller.tabBar.requestLayout()
        idle()
        assertTrue("$resting then ${screen.pagesBottomInset}", screen.pagesBottomInset > resting)
    }

    private fun consumingParent(activity: FragmentActivity) = FrameLayout(activity).also {
        ViewCompat.setOnApplyWindowInsetsListener(it) { _, _ -> WindowInsetsCompat.CONSUMED }
    }

    // [EN] A window panned by `scroll` px, as adjustPan does: the root's own scroll, which no view property shows. [CN] 按 adjustPan 的方式平移 `scroll` 像素的窗口：根节点自身的滚动。
    private fun pan(view: View, scroll: Int) {
        val root = View::class.java.getDeclaredMethod("getViewRootImpl").invoke(view)!!
        root.javaClass.getDeclaredField("mCurScrollY").apply { isAccessible = true }.setInt(root, scroll)
    }

    // [EN] The window's insets with a status bar of 100 px. [CN] 状态栏高 100 像素的窗口 insets。
    private fun windowWithStatusBar(ime: Int) = WindowInsetsCompat.Builder(window(ime))
        .setInsets(WindowInsetsCompat.Type.statusBars(), Insets.of(0, 100, 0, 0)).build()

    @Test
    fun aPannedWindowDoesNotMoveTheViewsPlace() = withActivity { activity ->
        val view = show(activity, parent = consumingParent(activity))
        val resting = view.controller.placeInWindow()
        pan(view.controller.view, 800)
        assertEquals(resting, view.controller.placeInWindow())
        pan(view.controller.view, 0)
    }

    // [EN] A view removed during a transition, or put into an overlay: its parents end before the window's root. [CN] 转场中移除或放入 overlay 的视图：父链到不了窗口根视图。
    @Test
    fun aViewInAnOverlayDoesNotCrash() = withActivity { activity ->
        val parent = FrameLayout(activity)
        val screen = show(activity, parent = parent)
        screen.insets = window(keyboard)
        parent.overlay.add(screen.controller.view)
        idle()
        frame(screen)
        assertTrue("attached in the overlay", screen.controller.view.isAttachedToWindow)
    }

    // [EN] Built insets whose window bottom was consumed above (a top inset keeps them dispatched). [CN] 底部已被上层消费的 insets（保留顶部 inset 使其仍被分发）。
    @Suppress("DEPRECATION")
    private fun consumedAbove() = WindowInsetsCompat.Builder().setSystemWindowInsets(Insets.of(0, 24, 0, 0)).build()

    // [EN] Robolectric's API 23 does not pass these built insets on to the pages. [CN] Robolectric 的 API 23 不会把这类构造的 insets 传给页面。
    @Test
    @Config(sdk = [29])
    @Suppress("DEPRECATION")
    fun belowApi30TheKeyboardChangesNoInsetsThatComeDown() = withActivity { activity ->
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign)
        var bottom = -1
        ViewCompat.setOnApplyWindowInsetsListener(screen.controller.pagesContainer) { _, insets -> bottom = insets.systemWindowInsetBottom; insets }
        screen.insets = window(keyboard)
        ViewCompat.dispatchApplyWindowInsets(screen.controller.view, consumedAbove())
        idle()
        assertEquals("opening, before the view is shorter", screen.controller.cyl_overlayTabBarHeight(), bottom)
        resize(screen.controller, width, height - keyboard)
        frame(screen)
        bottom = -1
        ViewCompat.dispatchApplyWindowInsets(screen.controller.view, consumedAbove())
        idle()
        assertEquals("while it is up", screen.controller.cyl_overlayTabBarHeight(), bottom)
    }

    @Test
    @Config(sdk = [23, 29])
    fun belowApi30ADispatchOfTheControllersOwnWaitsForTheKeyboardToGo() = withActivity { activity ->
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, parent = consumingParent(activity))
        var deliveries = 0
        ViewCompat.setOnApplyWindowInsetsListener(screen.controller.pagesContainer) { _, insets -> deliveries++; insets }
        keyboardUp(screen, resized = true)
        askAgain(screen)
        frame(screen)
        assertEquals(0, deliveries)
        keyboardDown(screen)
        frame(screen)
        assertTrue("given once it is gone", deliveries > 0)
    }

    private fun askAgain(screen: Screen) {
        val asking = View(screen.controller.view.context)
        (screen.controller.viewControllers[0].view as FrameLayout).addView(asking)
        ViewCompat.requestApplyInsets(asking)
        idle()
    }

    // [EN] A controller attached while the keyboard is up gives what overlaps the view, follows a new height and takes it back.
    // [CN] 键盘弹出时附加的控制器给出与视图重叠的部分，跟随新高度，并在收起后收回。
    @Test
    @Config(sdk = [30, 34])
    fun aKeyboardInsetGivenAtAttachFollowsTheKeyboardAndGoesWithIt() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.FlatDesign)) for (below in listOf(0, 48)) {
            val parent = consumingParent(activity)
            val screen = show(activity, style, parent = parent)
            val view = screen.controller.view
            val lower = view.rootView.height - screen.controller.placeInWindow().top - below
            parent.removeView(view)
            screen.insets = window(keyboard)
            parent.addView(view, FrameLayout.LayoutParams(width, lower))
            idle()
            frame(screen)
            assertEquals("$style $below: the part over the view", keyboard - below, screen.pagesKeyboardInset)
            askAgain(screen)
            assertEquals("$style $below: asked again", keyboard - below, screen.pagesKeyboardInset)
            screen.insets = window(keyboard + 80)
            frame(screen)
            assertEquals("$style $below: a higher keyboard", keyboard + 80 - below, screen.pagesKeyboardInset)
            screen.insets = window(0)
            frame(screen)
            assertEquals("$style $below: taken back", 0, screen.pagesKeyboardInset)
        }
    }

    @Test
    @Config(sdk = [30, 34])
    fun aRequestBringsNoKeyboardThePagesDidNotHave() = withActivity { activity ->
        val screen = show(activity, parent = consumingParent(activity))
        keyboardUp(screen, resized = false)
        askAgain(screen)
        assertEquals(0, screen.pagesKeyboardInset)
    }

    // [EN] Opening and closing a resized window that is not edge to edge: no pass gives a floating bar's page a keyboard inset.
    // [CN] 在非 edge-to-edge 的缩小窗口中弹出与收起：浮动 TabBar 的页面在任何一次分发中都收不到键盘 inset。
    @Test
    @Config(sdk = [30, 34])
    fun aFloatingBarsPageNeverSeesTheKeyboardInAResizedWindow() = withActivity { activity ->
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, parent = consumingParent(activity))
        var most = 0
        ViewCompat.setOnApplyWindowInsetsListener(screen.controller.pagesContainer) { _, insets ->
            most = maxOf(most, insets.getInsets(WindowInsetsCompat.Type.ime()).bottom)
            insets
        }
        keyboardUp(screen, resized = true)
        keyboardDown(screen)
        assertEquals(0, most)
    }

    // [EN] A header above the controller collapses while typing: the measure still sees the old place. [CN] 输入时控制器上方的页眉收起：测量时看到的仍是旧位置。
    @Test
    @Config(sdk = [30, 34])
    fun aViewThatMovesInTheLayoutThatResizesItGivesThePagesTheRightInset() = withActivity { activity ->
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, parent = consumingParent(activity))
        val view = screen.controller.view
        // [EN] The height that ends at the keyboard's top, from where the parent starts. [CN] 从父视图顶部起、结束于键盘顶部的高度。
        val bottom = view.rootView.height - keyboard - screen.controller.placeInWindow().top
        screen.insets = window(keyboard)
        view.layoutParams = FrameLayout.LayoutParams(width, bottom - 100).apply { topMargin = 100 }
        idle()
        frame(screen)
        view.layoutParams = FrameLayout.LayoutParams(width, bottom)
        idle()
        frame(screen)
        frame(screen)
        assertEquals(0, screen.pagesBottomInset)
    }

    // [EN] A container that follows the keyboard's animation: the window says "no keyboard" before the view is back. [CN] 跟随键盘动画的容器：视图复原之前窗口已报告没有键盘。
    @Test
    fun theBarStaysCoveredUntilTheViewIsBackHalfASecondAtMost() = withActivity { activity ->
        val screen = show(activity)
        keyboardUp(screen, resized = true)
        screen.insets = window(0)
        frameNow(screen)
        // [EN] The first check without a keyboard is held back. [CN] 无键盘后的第一次检查被暂缓。
        frameNow(screen)
        assertCovered(screen, "the view still short")
        shadowOf(Looper.getMainLooper()).idleFor(400, TimeUnit.MILLISECONDS)
        frameNow(screen)
        assertTrue("covered at 400 ms", screen.controller.isTabBarCoveredByKeyboard)
        shadowOf(screen.controller.view).clearWasInvalidated()
        shadowOf(Looper.getMainLooper()).idleFor(200, TimeUnit.MILLISECONDS)
        assertTrue("a frame is asked for, nothing else draws", shadowOf(screen.controller.view).wasInvalidated())
        frameNow(screen)
        assertFalse("back at 600 ms", screen.controller.isTabBarCoveredByKeyboard)
        keyboardUp(screen, resized = true)
        keyboardDown(screen)
        assertFalse("a view that is back at once waits for nothing", screen.controller.isTabBarCoveredByKeyboard)
    }

    @Test
    @Config(sdk = [30, 34])
    fun aFloatingBarsInsetComesBackBeforeTheViewDoes() = withActivity { activity ->
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign)
        ViewCompat.requestApplyInsets(screen.controller.view)
        idle()
        val resting = screen.pagesBottomInset
        keyboardUp(screen, resized = true)
        assertEquals(0, screen.pagesBottomInset)
        screen.insets = window(0)
        frame(screen)
        assertCovered(screen, "the view still short")
        assertEquals("the pages have the bar's inset when the view grows", resting, screen.pagesBottomInset)
    }

    // [EN] Closed before the opening animation ended: the view never reached the keyboard's top, so no room was made.
    // [CN] 弹出动画结束前即收起：视图从未到达键盘顶部，因此没有留出空间。
    @Test
    fun theBarStaysCoveredWhenTheKeyboardClosesBeforeRoomWasMade() = withActivity { activity ->
        val screen = show(activity)
        screen.insets = window(keyboard)
        resize(screen.controller, width, height - 100)
        frameNow(screen)
        assertFalse(screen.controller.isRoomMadeForKeyboard)
        screen.insets = window(0)
        frameNow(screen)
        // [EN] The first check without a keyboard is held back. [CN] 无键盘后的第一次检查被暂缓。
        frameNow(screen)
        assertTrue("the view still short", screen.controller.isTabBarCoveredByKeyboard)
        resize(screen.controller, width, height)
        frameNow(screen)
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] A host that its container lifts and puts back: the same height, another place. [CN] 宿主视图被容器抬起后放回：高度不变，位置不同。
    @Test
    fun theBarStaysCoveredWhileTheViewIsLiftedAtTheSameHeight() = withActivity { activity ->
        val screen = show(activity)
        fun place(top: Int) {
            screen.controller.view.layoutParams = FrameLayout.LayoutParams(width, 1000).apply { topMargin = top }
            idle()
        }
        place(1000)
        frameNow(screen)
        screen.insets = window(keyboard)
        place(100)
        frameNow(screen)
        screen.insets = window(0)
        frameNow(screen)
        // [EN] The first check without a keyboard is held back. [CN] 无键盘后的第一次检查被暂缓。
        frameNow(screen)
        assertTrue("still lifted", screen.controller.isTabBarCoveredByKeyboard)
        place(1000)
        frameNow(screen)
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] A container that follows the keyboard by translationY: no layout changes. A moving view is waited for, three seconds at most.
    // [CN] 用 translationY 跟随键盘的容器：布局不变。视图仍在移动时继续等待，最多三秒。
    @Test
    fun theBarStaysCoveredWhileATranslatedContainerMoves() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        fun moveTo(translation: Int, after: Long = 0) {
            shadowOf(Looper.getMainLooper()).idleFor(after, TimeUnit.MILLISECONDS)
            view.translationY = translation.toFloat()
            frameNow(screen)
        }
        screen.insets = window(keyboard)
        moveTo(-keyboard)
        screen.insets = window(0)
        frameNow(screen)
        // [EN] The first check without a keyboard is held back. [CN] 无键盘后的第一次检查被暂缓。
        frameNow(screen)
        for (step in 1..4) {
            moveTo(-keyboard + step * 100, after = 400)
            assertTrue("moving, step $step", screen.controller.isTabBarCoveredByKeyboard)
        }
        moveTo(0)
        assertFalse("back at its place", screen.controller.isTabBarCoveredByKeyboard)
        screen.insets = window(keyboard)
        moveTo(-keyboard)
        screen.insets = window(0)
        frameNow(screen)
        // [EN] The first check without a keyboard is held back. [CN] 无键盘后的第一次检查被暂缓。
        frameNow(screen)
        for (step in 1..7) moveTo(-keyboard + step * 50, after = 400)
        assertTrue("2.8 seconds", screen.controller.isTabBarCoveredByKeyboard)
        moveTo(-keyboard + 450, after = 400)
        assertFalse("three seconds at most", screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] A rotation or a split screen with the keyboard up: the old place is not waited for. [CN] 键盘弹出时旋转或分屏：不等待原位置。
    @Test
    fun aWidthChangeWithTheKeyboardUpForgetsTheRestingPlace() = withActivity { activity ->
        val screen = show(activity)
        screen.insets = window(keyboard)
        frameNow(screen)
        resize(screen.controller, width - 100, height - 500)
        frameNow(screen)
        screen.insets = window(0)
        frameNow(screen)
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
    }

    @Test
    @Config(sdk = [30, 34])
    fun aPageThatAsksWhileTheKeyboardIsUpDoesNotGoOnSeeingIt() = withActivity { activity ->
        val screen = show(activity, parent = consumingParent(activity))
        screen.insets = window(keyboard)
        frame(screen)
        askAgain(screen)
        screen.insets = window(0)
        frame(screen)
        assertFalse(screen.pagesSeeKeyboard)
    }

    // [EN] A floating keyboard with gesture navigation reports its own navigation bar. [CN] 手势导航下悬浮键盘会报告它自己的导航栏。
    @Test
    fun aKeyboardNoHigherThanTheNavigationBarCoversNothing() = withActivity { activity ->
        val screen = show(activity)
        // [EN] A navigation bar higher than 48 dp where built insets can carry one. [CN] 构造的 insets 能携带导航栏时，使其高于 48 dp。
        val least = if (Build.VERSION.SDK_INT >= 30) 80 else 48
        screen.insets = window(least, navigation = least)
        assertFalse(frame(screen))
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
        screen.insets = window(least + 1, navigation = least)
        frame(screen)
        assertTrue(screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] A scrolling parent passes its own height as a hint: it is not the view's height. [CN] 可滚动的父视图会把自身高度作为提示传入：它不是本视图的高度。
    @Test
    fun aSizeHintWithoutALimitMakesNoRoom() = withActivity { activity ->
        val screen = show(activity)
        screen.insets = window(keyboard)
        screen.controller.view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(100, View.MeasureSpec.UNSPECIFIED))
        assertFalse(screen.controller.isRoomMadeForKeyboard)
    }

    @Test
    fun aViewWithoutAnExactHeightDoesNotKeepDroppingFrames() = withActivity { activity ->
        for (scrolling in listOf(false, true)) {
            val parent: ViewGroup = if (scrolling) android.widget.ScrollView(activity) else FrameLayout(activity)
            val screen = show(activity, parent = parent)
            screen.controller.view.layoutParams = FrameLayout.LayoutParams(width, ViewGroup.LayoutParams.WRAP_CONTENT)
            idle()
            screen.insets = window(keyboard)
            frame(screen)
            frame(screen)
            assertFalse("scrolling=$scrolling", frame(screen))
        }
    }

    // [EN] The app cancels its own animations on the bar: the library's show arrives all the same.
    // [CN] App 取消自己在 TabBar 上的动画：库的显示动画仍会到达。
    @Test
    fun aCancelOnTheBarsAnimatorDoesNotStopTheShow() = withActivity { activity ->
        val controller = show(activity).controller
        controller.setTabBarHidden(true, true)
        idle()
        controller.setTabBarHidden(false, true)
        // [EN] Before any frame: Robolectric ends an animation on the next one. [CN] 在任何帧之前：Robolectric 会在下一帧结束动画。
        controller.tabBar.animate().cancel()
        idle()
        assertEquals(View.VISIBLE, controller.tabBar.visibility)
        assertEquals("at its place", 0f, controller.tabBar.translationY, 0f)
    }

    // [EN] An animation the app started just before the show runs beside it. [CN] App 在显示之前刚启动的动画与之并行。
    @Test
    fun theAppsOwnAnimationOnTheBarRunsBesideTheShow() = withActivity { activity ->
        val controller = show(activity).controller
        controller.setTabBarHidden(true, true)
        idle()
        controller.tabBar.alpha = 0f
        controller.tabBar.animate().alpha(1f)
        controller.setTabBarHidden(false, true)
        idle()
        assertEquals("the app's animation arrived", 1f, controller.tabBar.alpha, 0f)
        assertEquals("at its place", 0f, controller.tabBar.translationY, 0f)
    }
    // [EN] A window that stopped dispatching (edge to edge switched off) leaves old received insets. [CN] 停止分发的窗口（关闭 edge-to-edge）留下旧的 insets。
    @Test
    @Config(sdk = [30, 34])
    fun oldReceivedInsetsGiveNoKeyboardTheWindowDoesNotHave() = withActivity { activity ->
        val screen = show(activity, parent = consumingParent(activity))
        screen.insets = window(keyboard)
        deliver(screen)
        frame(screen)
        assertEquals(keyboard, screen.pagesKeyboardInset)
        screen.insets = window(0)
        frame(screen)
        askAgain(screen)
        assertEquals(0, screen.pagesKeyboardInset)
    }

    @Test
    fun aCoveredBarTakesNoNewTouchButAPressThatBeganBeforeEndsAsATap() = withActivity { activity ->
        val screen = show(activity)
        val controller = screen.controller
        val bar = controller.tabBar
        val button = bar.cyl_tabBarButtonWithTabIndex(1)!!
        var longPresses = 0
        button.setOnLongClickListener { longPresses++; true }
        val x = bar.left + (button.left + button.right) / 2f
        val y = bar.top + (button.top + button.bottom) / 2f
        fun send(action: Int): Boolean = MotionEvent.obtain(SystemClock.uptimeMillis(), SystemClock.uptimeMillis(), action, x, y, 0)
            .let { val taken = controller.view.dispatchTouchEvent(it); it.recycle(); taken }
        send(MotionEvent.ACTION_DOWN)
        keyboardUp(screen, resized = false)
        shadowOf(Looper.getMainLooper()).idleFor(2, TimeUnit.SECONDS)
        assertEquals("the pending long press is dropped", 0, longPresses)
        send(MotionEvent.ACTION_UP)
        idle()
        assertEquals("the tap that began before counts", 1, controller.selectedIndex)
        assertFalse("a new touch is not taken", send(MotionEvent.ACTION_DOWN))
    }

    @Test
    @Config(sdk = [23, 29])
    fun belowApi30AResizedWindowGetsNoInsetsWhileTheKeyboardIsUp() = withActivity { activity ->
        for (style in CYLEnums.CYLTabBarStyleType.values()) {
            val screen = show(activity, style, parent = consumingParent(activity))
            var deliveries = 0
            ViewCompat.setOnApplyWindowInsetsListener(screen.controller.pagesContainer) { _, insets -> deliveries++; insets }
            keyboardUp(screen, resized = true)
            assertEquals("$style: the page would read the keyboard again", 0, deliveries)
            keyboardDown(screen)
            if (style == CYLEnums.CYLTabBarStyleType.Default || style == CYLEnums.CYLTabBarStyleType.System)
                assertEquals("$style: nothing changes for the pages", 0, deliveries)
        }
    }

    @Test
    fun aClassicBarsPagesGetNothingAnewForTheKeyboard() = withActivity { activity ->
        val screen = show(activity, parent = consumingParent(activity))
        var deliveries = 0
        ViewCompat.setOnApplyWindowInsetsListener(screen.controller.pagesContainer) { _, insets -> deliveries++; insets }
        keyboardUp(screen, resized = true)
        keyboardDown(screen)
        assertEquals(0, deliveries)
    }

    @Test
    fun aCoveredBarTakesNoFocusAndKeepsWhatTheAppSets() = withActivity { activity ->
        val screen = show(activity)
        val bar = screen.controller.tabBar
        val focusability = bar.descendantFocusability
        keyboardUp(screen, resized = true)
        assertEquals(ViewGroup.FOCUS_BLOCK_DESCENDANTS, bar.descendantFocusability)
        keyboardDown(screen)
        assertEquals(focusability, bar.descendantFocusability)
        keyboardUp(screen, resized = true)
        bar.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        keyboardDown(screen)
        assertEquals("set by the app while covered", View.IMPORTANT_FOR_ACCESSIBILITY_NO, bar.importantForAccessibility)
    }

    @Test
    fun theBarIsDrawnAgainFromItsPlace() = withActivity { activity ->
        val screen = show(activity)
        for (ime in listOf(keyboard, 0)) {
            screen.insets = window(ime)
            // [EN] The first check without a keyboard is held back. [CN] 无键盘后的第一次检查被暂缓。
            if (ime == 0) screen.controller.view.viewTreeObserver.dispatchOnPreDraw()
            shadowOf(screen.controller.tabBar).clearWasInvalidated()
            screen.controller.view.viewTreeObserver.dispatchOnPreDraw()
            assertTrue("$ime", shadowOf(screen.controller.tabBar).wasInvalidated())
            idle()
        }
    }

    @Test
    fun aViewAttachedAgainWithoutAKeyboardShowsItsBar() = withActivity { activity ->
        val parent = FrameLayout(activity)
        val screen = show(activity, parent = parent)
        keyboardUp(screen, resized = true)
        parent.removeView(screen.controller.view)
        screen.insets = window(0)
        parent.addView(screen.controller.view, FrameLayout.LayoutParams(width, height))
        idle()
        frame(screen)
        assertFalse(screen.controller.isTabBarCoveredByKeyboard)
        assertEquals(height, screen.controller.tabBar.bottom)
        assertTrue(screen.controller.tabBar.isShown)
    }

    // [EN] No other test keeps the controller's own source of the insets. [CN] 其他测试都替换了控制器自身的 insets 来源。
    @Test
    @Config(sdk = [30, 34])
    fun theKeyboardIsReadFromTheWindowsOwnInsets() = withActivity { activity ->
        val controller = CYLTabBarController(activity, listOf(CYLTestPage()), attributes("Home"), CYLEnums.CYLTabBarStyleType.Default, null)
        val parent = consumingParent(activity)
        parent.addView(controller.view)
        activity.setContentView(parent)
        idle()
        assertEquals(controller.view.rootWindowInsets, controller.windowInsets()?.toWindowInsets())
    }

    // [EN] A scroll listener asks on every event: the running animation is left to arrive. [CN] 滚动监听每个事件都调用：让进行中的动画到达终点。
    @Test
    fun askingAgainForTheSameAnimationDoesNotRestartIt() = withActivity { activity ->
        val screen = show(activity)
        val controller = screen.controller
        controller.setTabBarHidden(true, false)
        controller.setTabBarHidden(false, true)
        // [EN] The library's own animator: the second call keeps it. [CN] 库自己的动画对象：第二次调用保留它。
        val field = CYLTabBarController::class.java.getDeclaredField("barAnimator").apply { isAccessible = true }
        val running = field.get(controller) as android.animation.ObjectAnimator
        controller.setTabBarHidden(false, true)
        assertSame(running, field.get(controller))
        assertTrue("still running", running.isStarted)
    }

    @Test
    fun scrollingDuringTheAppsHideAnimationLeavesTheBarHidden() = withActivity { activity ->
        val screen = show(activity)
        val controller = screen.controller
        controller.cyl_hidesTabBarOnScroll = true
        controller.setTabBarHidden(true, true)
        controller.cyl_scrollDidChange(10)
        controller.cyl_scrollDidChange(-10)
        idle()
        assertEquals(View.GONE, controller.tabBar.visibility)
    }

    @Test
    fun aShowDuringTheHideAnimationKeepsTheBar() = withActivity { activity ->
        val screen = show(activity)
        screen.controller.setTabBarHidden(true, true)
        screen.controller.setTabBarHidden(false, true)
        shadowOf(Looper.getMainLooper()).idleFor(1, TimeUnit.SECONDS)
        assertEquals(View.VISIBLE, screen.controller.tabBar.visibility)
        assertEquals(0f, screen.controller.tabBar.translationY, 0f)
    }

    @Test
    fun aShowWithoutAnimationDuringTheHideAnimationStays() = withActivity { activity ->
        val screen = show(activity)
        screen.controller.setTabBarHidden(true, true)
        screen.controller.setTabBarHidden(false, false)
        shadowOf(Looper.getMainLooper()).idleFor(1, TimeUnit.SECONDS)
        assertEquals(View.VISIBLE, screen.controller.tabBar.visibility)
    }

    @Test
    fun aHideWithoutAnimationDuringTheShowAnimationStays() = withActivity { activity ->
        val screen = show(activity)
        screen.controller.setTabBarHidden(true, false)
        screen.controller.setTabBarHidden(false, true)
        screen.controller.setTabBarHidden(true, false)
        shadowOf(Looper.getMainLooper()).idleFor(1, TimeUnit.SECONDS)
        assertEquals(View.GONE, screen.controller.tabBar.visibility)
    }

    @Test
    fun theAppsOwnHiddenStateIsItsOwn() = withActivity { activity ->
        val screen = show(activity)
        val controller = screen.controller
        keyboardUp(screen, resized = true)
        assertEquals("covered is not hidden", View.VISIBLE, controller.tabBar.visibility)
        controller.setTabBarHidden(true, false)
        keyboardDown(screen)
        assertEquals("the app's hidden bar stays hidden", View.GONE, controller.tabBar.visibility)
        keyboardUp(screen, resized = true)
        controller.setTabBarHidden(false, false)
        assertCovered(screen, "shown by the app while the keyboard is up")
        keyboardDown(screen)
        assertEquals(height, controller.tabBar.bottom)
    }

    @Test
    fun switchingTheTabAndRotatingKeepTheBarCovered() = withActivity { activity ->
        val screen = show(activity)
        keyboardUp(screen, resized = true)
        screen.controller.selectedIndex = 1
        frame(screen)
        assertCovered(screen, "another tab")
        screen.insets = window(300)
        resize(screen.controller, 900, 500)
        frame(screen)
        assertCovered(screen, "landscape")
    }

    @Test
    fun aCoveredBarIsNotReadByTheScreenReader() = withActivity { activity ->
        val screen = show(activity)
        val bar = screen.controller.tabBar
        bar.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        keyboardUp(screen, resized = false)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS, bar.importantForAccessibility)
        keyboardDown(screen)
        assertEquals("what the app set", View.IMPORTANT_FOR_ACCESSIBILITY_YES, bar.importantForAccessibility)
    }

    @Test
    fun aCoveredBarIsNotDrawn() = withActivity { activity ->
        val screen = show(activity)
        var drawn = 0
        screen.controller.tabBar.foreground = object : ColorDrawable(-1) {
            override fun draw(canvas: Canvas) { drawn++ }
        }
        // [EN] A canvas larger than the resized view, as the window behind the keyboard. [CN] 画布大于缩小后的视图，相当于键盘后面的窗口。
        val canvas = Canvas(Bitmap.createBitmap(1080, 2400, Bitmap.Config.ARGB_8888))
        screen.controller.view.draw(canvas)
        assertTrue("drawn at rest", drawn > 0)
        keyboardUp(screen, resized = true)
        drawn = 0
        screen.controller.view.draw(canvas)
        assertEquals(0, drawn)
    }

    object RaisedPlusButton : CYLPlusButtonSubclassing {
        override fun plusButton(context: android.content.Context) = CYLPlusButton.cyl_plusButtonWithImage(context, ColorDrawable(-1).apply { setBounds(0, 0, 120, 120) }, "Plus", null, null).apply {
            minimumWidth = 150
            minimumHeight = 300
        }
        override fun indexOfPlusButtonInTabBar() = 1
        override fun tabBarContext() = "keyboard-plus"
    }

    @Test
    fun theRaisedPlusButtonOfACoveredBarTakesNoTouch() = withActivity { activity ->
        CYLPlusButton.registerPlusButton(RaisedPlusButton)
        try {
            val screen = show(activity, context = "keyboard-plus")
            val bar = screen.controller.tabBar
            val plus = bar.plusButton!!
            assertTrue("it rises over the bar", plus.top < 0)
            var touched = 0
            plus.setOnTouchListener { _, _ -> touched++; true }
            fun touchJustAboveTheBar(barTop: Int) {
                val now = SystemClock.uptimeMillis()
                val x = bar.left + (plus.left + plus.right) / 2f
                for (action in listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)) {
                    val event = MotionEvent.obtain(now, now, action, x, barTop + plus.top / 2f, 0)
                    screen.controller.view.dispatchTouchEvent(event)
                    event.recycle()
                }
            }
            touchJustAboveTheBar(bar.top)
            assertTrue("touched at rest", touched > 0)
            keyboardUp(screen, resized = true)
            touched = 0
            touchJustAboveTheBar(bar.top)
            assertEquals(0, touched)
            keyboardDown(screen)
            // [EN] Pressed, then the keyboard comes up: the press is cancelled. [CN] 按下后键盘弹出：按压被取消。
            val actions = ArrayList<Int>()
            plus.setOnTouchListener { _, event -> actions.add(event.actionMasked); true }
            val now = SystemClock.uptimeMillis()
            val x = bar.left + (plus.left + plus.right) / 2f
            val y = bar.top + plus.top / 2f
            fun send(action: Int) = MotionEvent.obtain(now, now, action, x, y, 0).let { screen.controller.view.dispatchTouchEvent(it); it.recycle() }
            send(MotionEvent.ACTION_DOWN)
            keyboardUp(screen, resized = true)
            send(MotionEvent.ACTION_UP)
            assertEquals(listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_CANCEL), actions)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext("keyboard-plus")
        }
    }

    // [EN] A keyboard lower than the bar: the pages stay as high as at rest, so a list at its end does not move.
    // [CN] 键盘低于 TabBar：页面保持静止时的高度，位于底部的列表不移动。
    @Test
    @Config(sdk = [30, 34])
    fun aKeyboardLowerThanTheBarDoesNotMakeThePagesHigher() = withActivity { activity ->
        val screen = show(activity)
        val pages = screen.controller.pagesContainer
        val resting = pages.height
        val low = screen.controller.tabBar.height - 10
        assertTrue("a keyboard that counts: $low", low > navigation)
        keyboardUp(screen, resized = true, ime = low)
        assertTrue(screen.controller.isRoomMadeForKeyboard)
        assertEquals(resting, pages.height)
        keyboardDown(screen)
        assertEquals(resting, pages.height)
    }

    // [EN] A header comes above the controller while typing: on closing the pages never pass the place they end at afterwards.
    // [CN] 输入时控制器上方出现标题栏：收起过程中页面不超过之后结束的位置。
    @Test
    fun aHeaderThatCameWhileTypingLetsNoStepPassTheNewRestingPlace() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        val bar = screen.controller.tabBar.height
        val header = 200
        // [EN] Laid out without moving the clock on: the half second of standing still must not be over at the check below.
        // [CN] 布局时不推进时钟：下面检查时静止的半秒不能已经过去。
        fun place(viewHeight: Int) {
            view.layoutParams = FrameLayout.LayoutParams(width, viewHeight).apply { topMargin = header }
            shadowOf(Looper.getMainLooper()).idle()
        }
        keyboardUp(screen, resized = true)
        place(height - keyboard - header)
        frameNow(screen)
        screen.insets = window(0)
        place(height - header - 20)
        assertTrue("still closing", screen.controller.isRoomMadeForKeyboard)
        assertTrue("${screen.controller.pagesContainer.height}", screen.controller.pagesContainer.height <= height - header - bar)
        place(height - header)
        frame(screen)
        assertEquals(height - header - bar, screen.controller.pagesContainer.height)
    }

    // [EN] A container lifted by the keyboard, and a back gesture holding the keyboard half-way: the bar stays covered as long as it is held.
    // [CN] 被键盘抬起的容器，返回手势让键盘停在半途：按住期间 TabBar 一直被盖住。
    @Test
    @Config(sdk = [30, 34])
    fun theBarStaysCoveredWhileAHeldGestureKeepsTheKeyboardHalfWay() = withActivity { activity ->
        val screen = show(activity)
        val view = screen.controller.view
        screen.insets = window(keyboard)
        view.translationY = -keyboard.toFloat()
        frameNow(screen)
        val animation = android.view.WindowInsetsAnimation(android.view.WindowInsets.Type.ime(), null, 100)
        screen.controller.tabBar.dispatchWindowInsetsAnimationPrepare(animation)
        screen.insets = window(0)
        view.translationY = -keyboard / 2f
        frameNow(screen)
        frameNow(screen)
        for (second in 1..5) {
            shadowOf(Looper.getMainLooper()).idleFor(1, TimeUnit.SECONDS)
            frameNow(screen)
            assertTrue("held for $second s", screen.controller.isTabBarCoveredByKeyboard)
        }
        screen.controller.tabBar.dispatchWindowInsetsAnimationEnd(animation)
        frameNow(screen)
        shadowOf(Looper.getMainLooper()).idleFor(600, TimeUnit.MILLISECONDS)
        frameNow(screen)
        assertFalse("released and standing still", screen.controller.isTabBarCoveredByKeyboard)
    }

    // [EN] Below API 30 the pages keep a floating bar's inset: they reach under the keyboard by it, and no strip is left.
    // [CN] API 30 以下页面保留浮动 TabBar 的 inset：页面按它向键盘下方延伸，不留空白。
    @Test
    @Config(sdk = [23, 29])
    fun belowApi30NoStripIsLeftUnderAFloatingBarsPages() = withActivity { activity ->
        val screen = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign, viewWidth = ViewGroup.LayoutParams.MATCH_PARENT,
            viewHeight = ViewGroup.LayoutParams.MATCH_PARENT, navigation = 0)
        val view = screen.controller.view
        val atRest = view.height
        val inset = maxOf(screen.pagesBottomInset, screen.pagesKeyboardInset)
        assertTrue("the bar is the pages' inset: $inset", inset > 0)
        screen.insets = window(keyboard, navigation = 0)
        resize(screen.controller, view.width, atRest - keyboard)
        frame(screen)
        assertEquals("the inset the page holds ends at the keyboard", view.height + inset, screen.controller.pagesContainer.height)
        screen.insets = window(0, navigation = 0)
        resize(screen.controller, view.width, atRest)
        frame(screen)
        assertEquals(atRest, screen.controller.pagesContainer.height)
    }
}
