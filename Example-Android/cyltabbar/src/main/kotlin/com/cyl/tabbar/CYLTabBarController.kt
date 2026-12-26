// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
// [EN] kotlin:S1133: the deprecated members are the twins of deprecated iOS API, kept until iOS removes them. [CN] kotlin:S1133：已废弃的成员与 iOS 已废弃的 API 对应，在 iOS 移除前保留。
@file:Suppress("FunctionName", "kotlin:S100", "kotlin:S1133")

package com.cyl.tabbar

import com.cyl.animateditem.cyl_userInterfaceStyle
import com.cyl.animateditem.cyl_setUserInterfaceStyle
import com.cyl.animateditem.cyl_styleConfiguration
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.MotionEvent
import android.view.HapticFeedbackConstants
import android.view.SoundEffectConstants
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import androidx.annotation.ColorInt
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import androidx.fragment.app.FragmentManager
import com.chenyilong.cyldeallocblockexecutor.LifecycleEvent
import com.chenyilong.cyldeallocblockexecutor.LifecycleRegistry
import com.chenyilong.cyldeallocblockexecutor.LifecycleTiming
import java.util.WeakHashMap

/**
 * [EN] Ids of the pages containers. The activity's FragmentManager looks a container up with `findViewById` over the whole window, so the id must
 *      be unique there. `View.generateViewId()` counts up from 1, where a host numbers its own views too (React Native view tags), so these start
 *      high, below the resource ids (0x01000000 and up).
 * [CN] 页面容器的 id。Activity 的 FragmentManager 用 `findViewById` 在整个窗口中查找容器，因此该 id 在窗口内必须唯一。`View.generateViewId()` 从 1 递增，
 *      宿主也在这个区间给自身视图编号（React Native 的视图 tag），所以这里从较大的值开始，且低于资源 id（0x01000000 起）。
 */
private val cylNextPagesContainerId = java.util.concurrent.atomic.AtomicInteger(0x00C00000)

/**
 * [EN] `CYLTabBarController` for Android: the pages (Fragments) above a `CYLTabBar`, selected by index, with the
 *      plus button, badges, identifiers, login interception, themes, gestures, scroll hiding, the page registry and
 *      configurations of the iOS library. Create it, then show `view` (e.g. `activity.setContentView(controller.view)`).
 * [CN] Android 版 `CYLTabBarController`：`CYLTabBar` 上方的页面（Fragment），按下标选中，带 iOS 库的 PlusButton、角标、标识、登录拦截、主题、
 *      手势、滚动隐藏、页面注册表与配置。创建后显示 `view`（例如 `activity.setContentView(controller.view)`）。
 */
private val SYSTEM_BAR_TYPES = WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()

open class CYLTabBarController(val activity: FragmentActivity) {

    constructor(activity: FragmentActivity, viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>) :
        this(activity, viewControllers, tabBarItemsAttributes, CYLEdgeInsets.zero, CYLOffset.zero, CYLEnums.CYLTabBarStyleType.Default, null)

    constructor(activity: FragmentActivity, viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>, imageInsets: CYLEdgeInsets, titlePositionAdjustment: CYLOffset) :
        this(activity, viewControllers, tabBarItemsAttributes, imageInsets, titlePositionAdjustment, CYLEnums.CYLTabBarStyleType.Default, null)

    constructor(activity: FragmentActivity, viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>, imageInsets: CYLEdgeInsets, titlePositionAdjustment: CYLOffset, context: String?) :
        this(activity, viewControllers, tabBarItemsAttributes, imageInsets, titlePositionAdjustment, CYLEnums.CYLTabBarStyleType.Default, context)

    constructor(activity: FragmentActivity, viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>, styleType: CYLEnums.CYLTabBarStyleType, context: String?) :
        this(activity, viewControllers, tabBarItemsAttributes, CYLEdgeInsets.zero, CYLOffset.zero, styleType, context)

    /**
     * [EN] The designated initializer of the iOS library. [CN] iOS 库的指定初始化方法。
     */
    constructor(activity: FragmentActivity, viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>, imageInsets: CYLEdgeInsets, titlePositionAdjustment: CYLOffset, styleType: CYLEnums.CYLTabBarStyleType, context: String?) : this(activity,
        mapOf(CYLConstants.CYLTabBarControllerViewControllers to viewControllers, CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabBarItemsAttributes,
              CYLConstants.CYLTabBarControllerImageInsets to imageInsets, CYLConstants.CYLTabBarControllerTitlePositionAdjustment to titlePositionAdjustment,
              CYLConstants.CYLTabBarControllerStyleType to styleType, CYLConstants.CYLTabBarControllerContext to context))

    /**
     * [EN] `-initWithConfiguration:`: one dictionary with every key (`CYLTabBarControllerViewControllers`...). [CN] 一个字典包含所有键。
     */
    constructor(activity: FragmentActivity, configuration: Map<String, Any?>) : this(activity) {
        initWithConfiguration(configuration)
    }

    // MARK: - Views

    /**
     * [EN] The root view: the pages above the tab bar. [CN] 根视图：页面在 TabBar 之上。
     */
    val view: ViewGroup = CYLTabBarControllerView(activity).also { it.controller = this }
    /**
     * [EN] The container of the pages. [CN] 页面容器。
     */
    val pagesContainer: FrameLayout = CYLTabBarPagesContainer(activity, this).apply {
        id = cylNextPagesContainerId.getAndIncrement()
        // [EN] The root view does not clip (the plus button rises above the bar), so the pages clip themselves to their bounds. [CN] 根视图不裁剪（PlusButton 凸出 TabBar），因此页面自己按边界裁剪。
        outlineProvider = android.view.ViewOutlineProvider.BOUNDS
        clipToOutline = true
    }
    /**
     * [EN] `tabBar` / `cyl_tabBar`. [CN] TabBar。
     */
    val tabBar: CYLTabBar = CYLTabBar(activity).apply { tabBarController = this@CYLTabBarController }
    val cyl_tabBar: CYLTabBar get() = tabBar
    val fragmentManager: FragmentManager get() = activity.supportFragmentManager
    private val fragmentTag = "CYLTabBarController-" + System.identityHashCode(this)

    private var pagesCommitPending = false

    // [EN] The insets the view last got since it was attached, null when none arrived. [CN] 视图附加后最近一次收到的 insets，未收到时为 null。
    private var receivedInsets: WindowInsetsCompat? = null

    /**
     * [EN] The safe area, as on iOS: the pages keep clear of the status bar and the sides, and the tab bar grows by the
     *      navigation bar (`cyl_safeAreaBottom`) with its items above it, so the system bars neither cover nor cut them.
     * [CN] 安全区，与 iOS 相同：页面避开状态栏与两侧，TabBar 增高导航栏的高度（`cyl_safeAreaBottom`），各 Item 位于其上方，系统栏不会遮挡或切割它们。
     */
    private fun applySafeArea(bars: Insets) {
        view.setPadding(bars.left, bars.top, bars.right, 0)
        tabBar.cyl_safeAreaBottom = bars.bottom
    }

    /**
     * [EN] A bar floating over the pages (FlatDesign, Liquid Glass) is their bottom inset, so a list can scroll its last rows above it. [CN] 浮在页面之上的 TabBar（扁平样式、液态玻璃）作为页面的底部 inset，列表可把最后几行滚到 TabBar 上方。
     */
    private fun pagesBottomInset(): Int = when {
        !tabBar.styleRenderer.drawsPagesUnderTabBar || (android.os.Build.VERSION.SDK_INT >= 30 && isRoomMadeForKeyboard && keyboardHeight() > 0) -> 0
        // [EN] A bar the app hid covers only the navigation bar's area; under a keyboard counted there, the keyboard's. [CN] App 隐藏的 TabBar 只剩导航栏区域；键盘计入其中时为键盘区域。
        isHiddenByApp || keyboardInSafeArea() > 0 -> tabBar.cyl_safeAreaBottom
        else -> maxOf(cyl_overlayTabBarHeight(), tabBar.height)
    }

    /**
     * [EN] UNVERIFIED (written without a compiler or a device). The bottom inset the pages last got: the bar's height is known only after it
     *      is laid out, and changes with the style, the plus button, the font scale and the navigation bar, but the insets were dispatched
     *      only when the window's insets changed, so a page could keep a smaller (or zero) inset and its last rows stayed under the bar.
     * [CN] 未验证（没有编译器和设备）。页面上一次收到的底部 inset：TabBar 的高度要等布局后才知道，并随样式、加号按钮、字体缩放与导航栏变化，
     *      但 insets 只在窗口 insets 变化时分发，页面可能保留较小（或为零）的 inset，最后几行就留在 TabBar 下面。
     */
    private var lastPagesBottomInset = -1

    // [EN] The keyboard inset the pages were last given (0: none), and whether a dispatch of ours waits for the keyboard to go.
    // [CN] 页面最近一次收到的键盘 inset（0 表示没有），以及本控制器的某次分发是否在等待键盘收起。
    private var lastPagesKeyboardInset = 0
    private var pagesInsetsWaiting = false

    // [EN] The insets as the pages get them: the bars' are consumed here, a floating bar is the bottom one.
    // [CN] 页面收到的 insets：系统栏的在此消费，浮动 TabBar 作为底部 inset。
    private fun pagesInsets(insets: WindowInsetsCompat, keyboard: Int): WindowInsetsCompat {
        lastPagesBottomInset = pagesBottomInset()
        lastPagesKeyboardInset = keyboard
        pagesInsetsWaiting = false
        val built = WindowInsetsCompat.Builder(insets).setInsets(SYSTEM_BAR_TYPES, Insets.of(0, 0, 0, lastPagesBottomInset))
        if (keyboard != insets.getInsets(WindowInsetsCompat.Type.ime()).bottom) built.setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, keyboard))
        return built.build()
    }

    // [EN] The part of the window's keyboard over this view: what a controller that received no insets can tell the pages.
    // [CN] 窗口键盘与本视图重叠的部分：控制器未收到任何 insets 时能告知页面的值。
    private fun keyboardOverView(): Int {
        val keyboard = keyboardHeight()
        return (keyboard - (view.rootView.height - placeInWindow().bottom)).coerceIn(0, keyboard)
    }

    // [EN] A keyboard stands above the system's own bottom bar: a floating one reports just the bar it draws itself.
    // [CN] 键盘高于系统自身的底部栏：悬浮键盘只报告它自己绘制的导航栏。
    private fun keyboardHeight(): Int {
        val insets = windowInsets() ?: return 0
        val height = insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
        val bar = maxOf(insets.getInsetsIgnoringVisibility(WindowInsetsCompat.Type.navigationBars()).bottom,
            (48 * activity.resources.displayMetrics.density).toInt())
        return if (height > bar) height else 0
    }

    // [EN] The view's height as last measured (0: unspecified). [CN] 视图最近一次测量的高度（未指定时为 0）。
    private var heightMeasured = 0

    // [EN] Where the view's bottom is in the window at rest, null when not known, with the root's size and the view's width then.
    // [CN] 静止时视图底部在窗口中的位置（未知时为 null），以及当时根视图的尺寸与本视图宽度。
    private var restingBottom: Int? = null
    private var restingSize = Triple(0, 0, 0)
    // [EN] The view's height at that place. [CN] 视图在该位置时的高度。
    private var restingHeight = 0
    // [EN] The bar's height at rest, 0 when it is gone: a container may give a lifted bar a smaller safe area. [CN] TabBar 静止时的高度，GONE 时为 0：容器可能给被抬起的 TabBar 较小的安全区。
    internal var restingBarHeight = 0
        private set
    // [EN] The first check before drawing without a keyboard was held back. [CN] 无键盘后的第一次绘制前检查已暂缓。
    private var isFirstCheckWithoutKeyboardHeld = false

    // [EN] The wait on closing (0: none): when it began, and where the bottom last was and since when.
    // [CN] 收起时的等待（0 表示没有）：开始时间、底部最近的位置及其起始时间。
    private var closingSince = 0L
    private var closingStillSince = 0L
    private var closingBottom = 0

    // [EN] With translation and pan: the place seen on screen. [CN] 含平移与窗口 pan：屏幕上实际看到的位置。
    private fun bottomInWindow(height: Int): Int {
        val at = IntArray(2)
        view.getLocationInWindow(at)
        return at[1] + if (height > 0) height else view.height
    }

    private fun windowSize() = Triple(view.rootView.width, view.rootView.height, view.width)

    // [EN] While room is made, the pages of a classic bar must not end lower than they do at rest: a list at its end would move up
    //      and stop short once the bar is back (a keyboard lower than the bar; a view given its height back in steps; a header
    //      that came above while typing). Where the view ended at rest, measured from its top now; null without room made, or
    //      when the size the place was taken at is gone.
    // [CN] 已留出空间时，经典 TabBar 的页面不能比静止时结束得更低：位于底部的列表会下移，TabBar 回来后停在底部之上（键盘低于
    //      TabBar；视图分步恢复高度；输入时上方出现标题栏）。返回静止时视图底部相对当前顶部的高度；未留出空间或记录时的尺寸已改变时为 null。
    internal fun restingPagesEnd(width: Int): Int? {
        if (!isRoomMadeForKeyboard || restingSize.third != width || restingSize.second != view.rootView.height) return null
        val bottom = restingBottom ?: return null
        return bottom - placeInWindow().top
    }

    // [EN] Below API 30 the pages keep a floating bar's inset under a keyboard (a new one cannot be dispatched then), which left a strip
    //      as high as the bar above the keyboard. Where the view ends at the keyboard, the pages reach under it by that inset.
    // [CN] API 30 以下，键盘弹出时页面保留浮动 TabBar 的 inset（此时无法分发新的 inset），键盘上方会留下与 TabBar 等高的空白。
    //      视图正好结束于键盘时，页面按该 inset 向键盘下方延伸。
    internal fun insetUnderKeyboard(height: Int): Int {
        if (android.os.Build.VERSION.SDK_INT >= 30 || !isRoomMadeForKeyboard || !tabBar.styleRenderer.drawsPagesUnderTabBar) return 0
        val keyboard = keyboardHeight()
        if (keyboard == 0 || placeInWindow().top + height < view.rootView.height - keyboard) return 0
        return maxOf(0, lastPagesBottomInset)
    }

    // [EN] Keyboard animations the window runs now (API 30 and later). [CN] 窗口正在执行的键盘动画数（API 30 及以上）。
    private var imeAnimations = 0

    // [EN] A predictive back gesture holds the keyboard half-way while the window already says there is none. The callback sits on
    //      the tab bar, so one the app sets on its own views or on `view` is not replaced.
    // [CN] 预测性返回手势让键盘停在半途，而窗口已报告没有键盘。回调设在 TabBar 上，因此不会替换 App 在自己的视图或 `view` 上设置的回调。
    @androidx.annotation.RequiresApi(30)
    private fun watchKeyboardAnimations() {
        tabBar.setWindowInsetsAnimationCallback(object : android.view.WindowInsetsAnimation.Callback(
            android.view.WindowInsetsAnimation.Callback.DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
            private fun isKeyboard(animation: android.view.WindowInsetsAnimation) = animation.typeMask and android.view.WindowInsets.Type.ime() != 0

            override fun onPrepare(animation: android.view.WindowInsetsAnimation) {
                if (isKeyboard(animation)) imeAnimations++
            }

            override fun onProgress(insets: android.view.WindowInsets, running: MutableList<android.view.WindowInsetsAnimation>) = insets

            override fun onEnd(animation: android.view.WindowInsetsAnimation) {
                if (!isKeyboard(animation) || imeAnimations == 0) return
                imeAnimations--
                view.postInvalidate()
            }
        })
    }

    // [EN] Edge to edge under AppCompat's action bar layout the system bars' inset holds the keyboard, and a covered bar grows by
    //      it: the pages end above that area, not above the bar. 0 in every other window.
    // [CN] edge-to-edge 且使用 AppCompat 的 ActionBar 布局时，系统栏 inset 包含键盘，被盖住的 TabBar 随之增高：页面止于该区域之上，
    //      而非 TabBar 之上。其他窗口返回 0。
    internal fun keyboardInSafeArea(): Int {
        val keyboard = keyboardHeight()
        // [EN] Compared within the same insets: a parent with something below this view may have reduced them.
        // [CN] 在同一组 insets 内比较：下方还有内容的父视图可能缩减过它们。
        val given = receivedInsets?.getInsets(WindowInsetsCompat.Type.ime())?.bottom ?: 0
        val counted = android.os.Build.VERSION.SDK_INT >= 30 && !isRoomMadeForKeyboard && keyboard > 0 && given > 0 && tabBar.cyl_safeAreaBottom >= given
        return if (counted) tabBar.cyl_safeAreaBottom else 0
    }

    // [EN] Someone made room for the keyboard: a view this high, where it is now, ends at or above the keyboard's top.
    // [CN] 有人已为键盘留出空间：这个高度的视图（按当前位置）结束于键盘顶部或其上方。
    private fun roomMadeAt(height: Int): Boolean {
        val keyboard = keyboardHeight()
        // [EN] While the bar stays covered on closing, the room stays as it is. [CN] 收起期间 TabBar 仍被盖住时，留出的空间保持原状。
        // [EN] As high as at rest, the view has its height back, though its place may still be the old one while it is measured
        //      (a header above it coming back in the same layout).
        // [CN] 高度已与静止时相同，即视图已恢复高度，尽管测量时其位置可能仍是旧的（上方的标题栏在同一次布局中回来）。
        if (keyboard == 0) return isTabBarCoveredByKeyboard && height < restingHeight && stillClosing(height)
        return height > 0 && placeInWindow().top + height <= view.rootView.height - keyboard
    }

    // [EN] The window says "no keyboard" while it is still sliding out, and an app's container may still hold the view short or
    //      lifted: a covered bar stays covered until the view's bottom is back where it was at rest, or has not moved for half a
    //      second, three seconds in all at most.
    // [CN] 键盘仍在滑出时窗口已报告没有键盘，App 的容器也可能仍让视图偏短或被抬起：被盖住的 TabBar 保持盖住，直到视图底部回到静止时的
    //      位置，或半秒内未再移动，总共最多三秒。
    private fun stillClosing(height: Int): Boolean {
        val place = restingBottom ?: return false
        if (!isTabBarCoveredByKeyboard) return false
        val bottom = bottomInWindow(height)
        if (bottom >= place) return false
        // [EN] The keyboard is still animated, held by a gesture perhaps: the waits start when that ends. [CN] 键盘仍在动画中（可能被手势按住）：动画结束后才开始计时。
        if (imeAnimations > 0) {
            closingSince = 0
            closingStillSince = 0
            return true
        }
        val now = android.os.SystemClock.uptimeMillis()
        if (closingSince == 0L) closingSince = now
        if (closingStillSince == 0L || bottom != closingBottom) {
            closingBottom = bottom
            closingStillSince = now
            view.postInvalidateDelayed(500)
        }
        return now - closingStillSince < 500 && now - closingSince < 3000
    }

    /**
     * [EN] Gives the pages their insets, directly: a view above may pass them down only when the window's change
     *      (AppCompat's action bar layout), so `requestApplyInsets` reaches nothing and a page kept the old ones. Below API 30
     *      a page reads the keyboard from the window whatever it is given, so this waits until there is none. A controller
     *      that received no insets brings no keyboard the pages did not have; `attached` is the one time it does.
     * [CN] 直接把 insets 分发给页面：上层视图可能只在窗口 insets 变化时才向下传递（AppCompat 的 ActionBar 布局），此时
     *      `requestApplyInsets` 到达不了这里，页面会保留旧值。API 30 以下页面无论收到什么都从窗口读取键盘，因此等键盘收起后再分发。
     *      未收到 insets 的控制器不会带来页面原本没有的键盘；`attached` 是唯一的例外。
     */
    private fun dispatchPagesInsets(attached: Boolean = false) {
        if (android.os.Build.VERSION.SDK_INT < 30 && keyboardHeight() > 0) {
            pagesInsetsWaiting = true
            return
        }
        val received = receivedInsets
        val insets = received ?: windowInsets() ?: return
        val keyboard = when {
            android.os.Build.VERSION.SDK_INT < 30 -> 0
            received != null -> minOf(received.getInsets(WindowInsetsCompat.Type.ime()).bottom, keyboardHeight())
            attached || lastPagesKeyboardInset > 0 -> keyboardOverView()
            else -> 0
        }
        var given = pagesInsets(insets, keyboard)
        // [EN] Built from the window's insets, they would keep its "keyboard visible" with no keyboard inset, past its closing.
        // [CN] 由窗口 insets 构造时会在没有键盘 inset 的情况下保留其“键盘可见”，且收起后仍保留。
        if (received == null && keyboard == 0) given = WindowInsetsCompat.Builder(given).setVisible(WindowInsetsCompat.Type.ime(), false).build()
        ViewCompat.dispatchApplyWindowInsets(pagesContainer, given)
    }

    // [EN] The view's place in its window by the layout alone: `getLocationInWindow` also moves with a window panned for the keyboard.
    //      A view in an overlay has parents that end before the window's root, so they are walked one by one.
    // [CN] 仅按布局计算视图在窗口中的位置：`getLocationInWindow` 还会随为键盘平移的窗口移动。overlay 中的视图向上到不了窗口根视图，因此逐级累加。
    internal fun placeInWindow(): android.graphics.Rect {
        var left = 0
        var top = 0
        var child: View = view
        while (true) {
            val parent = child.parent as? View ?: break
            left += child.left - parent.scrollX
            top += child.top - parent.scrollY
            child = parent
        }
        return android.graphics.Rect(left, top, left + view.width, top + view.height)
    }

    /**
     * [EN] A keyboard that takes room at the bottom of the window covers the tab bar: the bar never rides on it, as on iOS
     *      (a floating or a hardware keyboard takes none): it is not drawn, touched or read. The pages use the room down to it
     *      where room was made for the keyboard ([isRoomMadeForKeyboard]). Its visibility stays what the app and scroll
     *      hiding made it.
     * [CN] 在窗口底部占据空间的键盘会盖住 TabBar：与 iOS 相同，TabBar 绝不浮到键盘上方（悬浮键盘与实体键盘不占空间）：不绘制、
     *      不响应触摸、不被读屏朗读。在已为键盘留出空间时（[isRoomMadeForKeyboard]）页面使用直到键盘为止的空间。TabBar 的可见性仍由 App 与滚动隐藏决定。
     */
    internal var isTabBarCoveredByKeyboard = false
        private set

    // [EN] The view was made shorter for the keyboard: the pages fill it and the bar lies below it. Set while measuring, in the same pass.
    // [CN] 视图已为键盘缩短：页面铺满视图，TabBar 位于其下方。在测量时设置，与该次布局同步。
    internal var isRoomMadeForKeyboard = false
        private set
    private var roomSeenBeforeDrawing = false

    /**
     * [EN] Called while the view is measured, before the pages: they are measured with the insets they are about to have, so a
     *      list at its end stays there. Parents may measure more than once: nothing happens unless it changed.
     * [CN] 在视图测量时、页面测量之前调用：页面按即将生效的 insets 测量，滚动到底部的列表保持在底部。父视图可能多次测量：无变化时什么都不做。
     */
    internal fun updateRoomForKeyboard(height: Int) {
        heightMeasured = height
        val room = roomMadeAt(height)
        if (room == isRoomMadeForKeyboard) return
        isRoomMadeForKeyboard = room
        // [EN] Below API 30 the keyboard changes no insets. Only a larger inset on closing is given from inside the measure
        //      (a list at its end needs it there). Everything else waits for the check before drawing: with a keyboard up the
        //      pages still have their old place here (one that pads by the keyboard would be squeezed to nothing and lose the
        //      focus), and a parent that measures twice would be given one value here and another before drawing for ever.
        // [CN] API 30 以下键盘不改变任何 insets。测量中只分发收起时变大的 inset（滚动到底部的列表需要它在此给出）。其余都等绘制前的
        //      检查：键盘弹出时页面在此仍处于原位置（按键盘留内边距的页面会被压到零高度并失去焦点），而测量两次的父视图会让这里与
        //      绘制前永远给出不同的值。
        if (android.os.Build.VERSION.SDK_INT >= 30 && keyboardHeight() == 0 && pagesBottomInset() > maxOf(0, lastPagesBottomInset)) dispatchPagesInsets()
    }

    // [EN] The window's own insets: they stay when a view above this one consumed them. A test replaces them.
    // [CN] 窗口自身的 insets：上层视图消费掉 insets 后仍然可读。测试中会替换。
    internal var windowInsets: () -> WindowInsetsCompat? = { ViewCompat.getRootWindowInsets(view) }
    private var tabBarImportantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_AUTO
    private var tabBarFocusability = ViewGroup.FOCUS_AFTER_DESCENDANTS
    // [EN] The app hid the bar (`setTabBarHidden`); hiding on scroll is not this. [CN] App 隐藏了 TabBar（`setTabBarHidden`）；滚动隐藏不算。
    private var isHiddenByApp = false

    /**
     * [EN] Asked before every frame, whatever the window does for the keyboard (resize, pan, nothing, edge to edge): a frame
     *      with the bar on the keyboard is dropped and laid out again.
     * [CN] 无论窗口如何应对键盘（resize、pan、nothing、edge-to-edge），每帧绘制前检查：TabBar 浮在键盘上的帧会被丢弃并重新布局。
     */
    private val keyboardCoverListener = android.view.ViewTreeObserver.OnPreDrawListener {
        // [EN] A window in which no measure ran, or one that used an old position. The same height as in the measure.
        // [CN] 没有执行测量，或测量时用了旧位置的情况。与测量使用同一高度。
        val keyboard = keyboardHeight()
        // [EN] An app's container that follows the keyboard is laid out at its full height first and lifted only by the
        //      animation's first step, after this check: the first check without a keyboard is held back, the frame dropped.
        // [CN] 跟随键盘的 App 容器先按完整高度布局，到动画第一步才在本检查之后被抬起：无键盘后的第一次检查暂缓，丢弃该帧。
        if (keyboard > 0) isFirstCheckWithoutKeyboardHeld = false
        // [EN] Rotated or split with no keyboard counting in the same layout: the old place is not waited for.
        // [CN] 同一次布局中旋转或分屏且键盘已不计入：不等待原位置。
        if (isTabBarCoveredByKeyboard && restingBottom != null && restingSize != windowSize()) {
            restingBottom = null
            if (isRoomMadeForKeyboard) view.requestLayout()
        }
        val held = keyboard == 0 && isTabBarCoveredByKeyboard && restingBottom != null && !isFirstCheckWithoutKeyboardHeld
        if (held) isFirstCheckWithoutKeyboardHeld = true
        val closing = held || (keyboard == 0 && stillClosing(view.height))
        val room = if (keyboard == 0) closing && isRoomMadeForKeyboard else roomMadeAt(heightMeasured)
        if (room != isRoomMadeForKeyboard) {
            isRoomMadeForKeyboard = room
            view.requestLayout()
        }
        // [EN] Covered while there is a keyboard, and while it is closing. [CN] 有键盘时盖住，收起过程中同样盖住。
        val covered = keyboard > 0 || closing
        if (!closing) {
            closingSince = 0
            closingStillSince = 0
            // [EN] A rotation or a split screen with the keyboard up: the place at rest is no longer the one to wait for.
            // [CN] 键盘弹出时旋转或分屏：原来的静止位置不再是应等待的位置。
            if (keyboard > 0) {
                if (restingSize != windowSize()) restingBottom = null
            } else {
                restingBottom = bottomInWindow(view.height)
                restingSize = windowSize()
                restingHeight = view.height
                restingBarHeight = if (tabBar.visibility == View.GONE) 0 else tabBar.height
            }
        }
        val coverChanged = covered != isTabBarCoveredByKeyboard
        if (coverChanged) {
            isTabBarCoveredByKeyboard = covered
            // [EN] Neither a screen reader nor the keyboard focus enters a covered bar. A value the app set meanwhile stays, unless it is the one set here.
            // [CN] 读屏与键盘焦点都进不了被盖住的 TabBar。App 在此期间设置的值保持，除非与这里设置的值相同。
            if (covered) {
                tabBarImportantForAccessibility = tabBar.importantForAccessibility
                tabBarFocusability = tabBar.descendantFocusability
                tabBar.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
                tabBar.descendantFocusability = ViewGroup.FOCUS_BLOCK_DESCENDANTS
                tabBar.cyl_cancelPendingLongPresses()
            } else {
                if (tabBar.importantForAccessibility == View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS)
                    tabBar.importantForAccessibility = tabBarImportantForAccessibility
                if (tabBar.descendantFocusability == ViewGroup.FOCUS_BLOCK_DESCENDANTS) tabBar.descendantFocusability = tabBarFocusability
            }
            view.requestLayout()
        }
        val changed = coverChanged || room != roomSeenBeforeDrawing
        roomSeenBeforeDrawing = room
        if (changed) {
            // [EN] Records the drawing again, with the bar or without it: moving the bar alone does not. A blurred bar samples from its new place. [CN] 重新记录绘制（含或不含 TabBar）：仅移动 TabBar 不会重新记录。模糊 TabBar 从新位置取样。
            view.invalidate()
            tabBar.invalidate()
        }
        // [EN] The pages get what they should have and do not: the bar's inset, a dispatch that waited, a keyboard inset given here.
        // [CN] 页面应有而没有的值：TabBar 的 inset、等待中的分发、由本控制器给出的键盘 inset。
        val below30 = android.os.Build.VERSION.SDK_INT < 30
        val give = !(below30 && keyboard > 0) && (pagesInsetsWaiting || pagesBottomInset() != maxOf(0, lastPagesBottomInset) ||
            (receivedInsets == null && lastPagesKeyboardInset > 0 && keyboardOverView() != lastPagesKeyboardInset))
        if (give) dispatchPagesInsets()
        !changed && !give && !held
    }

    private var pagesInsetsPosted = false

    /**
     * [EN] A view of a page asks for insets. A view above this controller may consume the window's (a window that is not edge
     *      to edge) or pass them down only when they change, so a page or view added later (a push) never learned the floating
     *      bar's height and its last rows stayed under the bar: the pages get the insets again.
     * [CN] 页面中的某个视图请求 insets。上层视图可能消费窗口的 insets（非 edge-to-edge 窗口），或只在其变化时向下传递，之后添加的页面或视图
     *      （push）得不到浮动 TabBar 的高度，最后几行留在 TabBar 下面：因此再次分发给页面。
     */
    internal fun pageRequestedInsets() {
        if (pagesInsetsPosted) return
        pagesInsetsPosted = true
        view.post {
            if (view.isAttachedToWindow) dispatchPagesInsets()
            // [EN] Cleared after: a page that asks again while it gets them does not loop. [CN] 分发后再清除：页面在接收时再次请求不会形成循环。
            pagesInsetsPosted = false
        }
    }

    /**
     * [EN] The part of the window's system bars that overlaps this view, when no insets arrived after it was attached.
     * [CN] 视图附加后没有收到 insets 时，窗口系统栏与本视图重叠的部分。
     */
    private fun applySafeAreaFromWindow() {
        val window = windowInsets() ?: return
        val raw = window.getInsets(SYSTEM_BAR_TYPES)
        val place = placeInWindow()
        val root = view.rootView
        val bars = Insets.of(
            maxOf(0, raw.left - place.left),
            maxOf(0, raw.top - place.top),
            maxOf(0, place.right - (root.width - raw.right)),
            maxOf(0, place.bottom - (root.height - raw.bottom)),
        )
        applySafeArea(bars)
        dispatchPagesInsets(attached = true)
    }

    /**
     * [EN] The [CYLTabBarHostView] showing this bar: its pages are empty, so the glass samples what is behind the host.
     * [CN] 显示本 TabBar 的 [CYLTabBarHostView]：其页面为空，因此玻璃取样宿主后面的内容。
     */
    internal var cyl_backdropHost: View? = null

    /**
     * [EN] A bar that shows the pages through it (FlatDesign's blur, Liquid Glass) draws again when the pages changed in this
     *      frame (scrolling, an animation), and only then: invalidating it on every frame asked for the next frame forever
     *      (60 fps while idle), which kept the main thread busy and delayed switching pages.
     * [CN] 透出页面的 TabBar（扁平样式的模糊、液态玻璃）只在页面本帧有变化时（滚动、动画）重绘：每帧都 invalidate 会不断请求下一帧（空闲时也 60 fps），
     *      使主线程一直忙碌，延迟页面切换。
     */
    private val backdropListener = android.view.ViewTreeObserver.OnPreDrawListener {
        if (tabBar.styleRenderer.drawsPagesUnderTabBar &&
            (cyl_backdropHost?.let { host -> com.cyl.animateditem.cyl_viewsBehind(host).any { it.isDirty } } ?: pagesContainer.isDirty)) tabBar.invalidate()
        true
    }

    /**
     * [EN] The height of a bar floating over the pages, in px. [CN] 浮在页面之上的 TabBar 的高度（像素）。
     */
    internal fun cyl_overlayTabBarHeight(): Int {
        val itemsHeight = (tabBarHeight * activity.resources.displayMetrics.density).toInt()
        return tabBar.styleRenderer.barHeight(tabBar, itemsHeight, tabBar.cyl_safeAreaBottom)
    }

    init {
        view.addView(pagesContainer, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        view.addView(tabBar, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        // [EN] Dispatch the pages' bottom inset again when the bar's laid-out height changes. [CN] TabBar 布局后的高度变化时，重新分发页面的底部 inset。
        tabBar.addOnLayoutChangeListener { _, _, top, _, bottom, _, oldTop, _, oldBottom ->
            if (bottom - top == oldBottom - oldTop) return@addOnLayoutChangeListener
            val inset = pagesBottomInset()
            // [EN] Posted: this is in the middle of a layout. [CN] 此处正在布局中，因此投递到下一步执行。
            if (inset != lastPagesBottomInset) view.post { if (view.isAttachedToWindow) dispatchPagesInsets() }
        }
        // [EN] Edge-to-edge windows (forced from Android 15) draw under the system bars, as iOS does: the pages keep clear of
        //      the status bar and the sides, and the tab bar grows by the navigation bar like iOS's bottom safe area, so the
        //      system bar no longer covers or cuts the items. The bars' insets stop here; the keyboard's go on to the pages.
        // [CN] edge-to-edge 窗口（Android 15 起强制）绘制到系统栏下方，与 iOS 相同：页面避开状态栏与两侧，TabBar 像 iOS 的底部安全区一样
        //      增高导航栏的高度，系统栏不再遮挡或切割各 Item。系统栏的 insets 在此消费，键盘的 insets 继续传给页面。
        ViewCompat.setOnApplyWindowInsetsListener(view) { _, insets ->
            receivedInsets = insets
            applySafeArea(insets.getInsets(SYSTEM_BAR_TYPES))
            // [EN] The keyboard's inset goes on as it came. [CN] 键盘的 inset 原样向下传递。
            pagesInsets(insets, insets.getInsets(WindowInsetsCompat.Type.ime()).bottom)
        }
        // [EN] A controller shown in place of another (`setContentView` again, e.g. to switch styles) may get no insets: AppCompat's
        //      action bar layout passes them to its content only when they change. Then the safe area is worked out from the
        //      window's insets and where this view is on screen, as iOS does, or the system bars would cover the tabs.
        // [CN] 替换另一个控制器显示时（再次 `setContentView`，例如切换样式）可能收不到 insets：AppCompat 的 ActionBar 布局只在 insets 变化时
        //      才传给内容。此时按窗口的 insets 与本视图在屏幕上的位置计算安全区，与 iOS 相同，否则系统栏会遮挡各 Tab。
        view.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) {
                receivedInsets = null
                lastPagesKeyboardInset = 0
                pagesInsetsWaiting = false
                restingBottom = null
                isFirstCheckWithoutKeyboardHeld = false
                ViewCompat.requestApplyInsets(v)
                v.post { if (receivedInsets == null) applySafeAreaFromWindow() }
            }
            override fun onViewDetachedFromWindow(v: View) = Unit
        })
        // [EN] Fragments need their container in the window: transactions wait until `view` is attached. [CN] Fragment 需要容器已在窗口中：事务等到 `view` 附加后再提交。
        pagesContainer.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) {
                if (pagesCommitPending) commitPages()
                v.viewTreeObserver.addOnWindowFocusChangeListener(windowFocusListener)
                v.viewTreeObserver.addOnGlobalLayoutListener(keyboardListener)
                v.viewTreeObserver.addOnPreDrawListener(backdropListener)
                v.viewTreeObserver.addOnPreDrawListener(keyboardCoverListener)
            }
            override fun onViewDetachedFromWindow(v: View) {
                // [EN] An animation may end unheard off the window. [CN] 离开窗口后动画结束可能收不到通知。
                imeAnimations = 0
                v.viewTreeObserver.removeOnWindowFocusChangeListener(windowFocusListener)
                v.viewTreeObserver.removeOnGlobalLayoutListener(keyboardListener)
                v.viewTreeObserver.removeOnPreDrawListener(backdropListener)
                v.viewTreeObserver.removeOnPreDrawListener(keyboardCoverListener)
            }
        })
        // [EN] The activity pausing (a call, another app, the recents screen) shows a bar hidden by scrolling (#13). [CN] Activity 暂停（来电、其他 App、最近任务）时恢复滚动隐藏的 TabBar（#13）。
        // [EN] The activity being destroyed runs the controller's teardown blocks (CYLDeallocBlockExecutor), like `dealloc` on iOS: the memory callbacks below unregister there.
        // [CN] Activity 销毁时运行控制器的销毁块（CYLDeallocBlockExecutor），与 iOS 的 `dealloc` 相同：下面的内存回调在此注销。
        activity.lifecycle.addObserver(androidx.lifecycle.LifecycleEventObserver { _, event ->
            when (event) {
                androidx.lifecycle.Lifecycle.Event.ON_PAUSE -> cyl_restoreTabBarHiddenByScroll()
                androidx.lifecycle.Lifecycle.Event.ON_DESTROY -> {
                    // [EN] The theme managers outlive the activity: a listener left behind keeps it alive and rebuilds its tabs at every skin change. [CN] 主题管理器的生命周期长于 Activity：残留的监听器会使其无法回收，并在每次换肤时重建它的 Tab。
                    CYLThemeManager.defaultManager.removeListener(themeListener)
                    cyl_themeManager.removeListener(themeListener)
                    liveFragmentTags.remove(fragmentTag)
                    cylLifecycleCallbacks.runDealloc()
                    CYLPlusButton.cyl_releaseButtons(activity, tabBar)
                }
                else -> Unit
            }
        })
        if (android.os.Build.VERSION.SDK_INT >= 30) watchKeyboardAnimations()
        liveFragmentTags.add(fragmentTag)
        registerActive(this)
    }

    /**
     * [EN] A recreated activity (a light / dark switch without `configChanges`) restores the pages of the destroyed controller; this controller
     *      adds its own, so the restored ones are removed, or every recreation would stack one more set. A living controller's pages are kept.
     * [CN] 重建的 Activity（切换深浅色且未声明 `configChanges`）会恢复已销毁控制器的页面；本控制器会添加自己的页面，因此移除恢复的页面，否则每次重建都会
     *      多叠一套。仍存活的控制器的页面保持不变。
     */
    private fun cyl_removeRestoredPages(transaction: androidx.fragment.app.FragmentTransaction) {
        for (page in fragmentManager.fragments) {
            val owner = restoredPageTag.matchEntire(page.tag ?: continue)?.groupValues?.get(1) ?: continue
            if (owner !in liveFragmentTags && page !in viewControllers) transaction.remove(page)
        }
    }

    /**
     * [EN] Adds the pages to the container and shows the selected one, now or once the view is attached. [CN] 把页面加入容器并显示选中的页面，立即或等视图附加后。
     */
    /**
     * [EN] Android only: where the pages live when they are not the controller's own fragments, e.g. an app's ViewPager2
     *      (`cyl_setupWithViewPager2`). The controller then asks it to show the selected page instead of showing and hiding
     *      fragments itself.
     * [CN] 仅 Android：页面不由控制器自己的 Fragment 事务管理时页面所在的位置，例如 App 的 ViewPager2（`cyl_setupWithViewPager2`）。此时控制器让它显示
     *      选中的页面，而不是自己显示和隐藏 Fragment。
     */
    internal interface CYLPagesHost {
        fun cyl_showPage(index: Int)
        fun cyl_pagesDidChange()
    }

    internal var cyl_pagesHost: CYLPagesHost? = null

    /**
     * [EN] The host's pages come back after the plus button's page hid them; the plus button's page leaves; the host shows the selected page. [CN] PlusButton 的页面隐藏过的宿主页面重新显示；PlusButton 的页面离开；宿主显示选中的页面。
     */
    private fun commitPagesToHost(host: CYLPagesHost) {
        val transaction = fragmentManager.beginTransaction()
        // [EN] A plus page restored with a recreated activity would stay on top of the pager. [CN] 随重建的 Activity 恢复的 PlusButton 页面会一直盖在翻页控件上。
        cyl_removeRestoredPages(transaction)
        for (page in viewControllers) if (page.isAdded && page.isHidden) transaction.show(page)
        fragmentManager.findFragmentByTag("$fragmentTag-plus")?.takeIf { it.isAdded && !it.isHidden && !tabBar.plusButtonActive }?.let { transaction.hide(it) }
        cyl_applyMoreList(transaction)
        transaction.commitNowAllowingStateLoss()
        host.cyl_showPage(selectedIndex)
    }

    private fun commitPages() {
        if (!pagesContainer.isAttachedToWindow || fragmentManager.isDestroyed) {
            pagesCommitPending = true
            return
        }
        pagesCommitPending = false
        cyl_pagesHost?.let { host ->
            commitPagesToHost(host)
            return
        }
        val transaction = fragmentManager.beginTransaction()
        cyl_removeRestoredPages(transaction)
        viewControllers.forEachIndexed { index, page ->
            if (!page.isAdded) transaction.add(pagesContainer.id, page, "$fragmentTag-$index")
            // [EN] A tab unloaded by a memory warning creates its view again when selected (#426). [CN] 被内存警告卸载的 Tab 在选中时重新创建视图（#426）。
            if (index == selectedIndex && page.isDetached) transaction.attach(page)
            if (index == selectedIndex && !cyl_isMoreSelected) transaction.show(page) else transaction.hide(page)
        }
        cyl_applyMoreList(transaction)
        // [EN] The plus button's page (`plusChildViewController`) leaves the screen when a tab is selected; it was added last,
        //      so left shown it would cover the selected tab's page. On iOS it is one of the view controllers and is replaced.
        // [CN] 选中 Tab 时 PlusButton 的页面（`plusChildViewController`）离开屏幕；它最后添加，若仍显示会盖住选中 Tab 的页面。iOS 上它是 viewControllers
        //      之一，会被替换。
        val plusChild = fragmentManager.findFragmentByTag("$fragmentTag-plus")
        if (plusChild != null && plusChild.isAdded && !plusChild.isHidden && !tabBar.plusButtonActive) transaction.hide(plusChild)
        transaction.commitNowAllowingStateLoss()
    }

    // MARK: - CYLTabBarController properties 属性

    /**
     * [EN] `tabBarStyleType`: the classic bar (`Default` / `System`), FlatDesign (translated from iOS `CYLFlatDesignTabBar`) or
     *      Liquid Glass (a floating glass capsule, after Kyant's AndroidLiquidGlass). FlatDesign and Liquid Glass float over
     *      the pages, which get the bar's height as their bottom inset. See `CYLTabBarStyle.kt`.
     * [CN] `tabBarStyleType`：经典 TabBar（`Default` / `System`）、扁平样式（由 iOS 的 `CYLFlatDesignTabBar` 翻译）或液态玻璃（浮动的玻璃胶囊，
     *      参考 Kyant 的 AndroidLiquidGlass）。扁平样式与液态玻璃浮在页面之上，页面以 TabBar 的高度作为底部 inset。见 `CYLTabBarStyle.kt`。
     */
    var tabBarStyleType: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default
        set(value) {
            val changed = field != value
            field = value
            tabBar.styleRenderer = CYLTabBarStyleRenderer.forStyle(value)
            cylSyncThemeInterfaceStyle()
            ViewCompat.requestApplyInsets(view)
            // [EN] And directly: a view above may not pass them down again. [CN] 同时直接分发：上层视图可能不会再次向下传递。
            pageRequestedInsets()
            view.requestLayout()
            if (changed) CYLNotificationCenter.post(CYLConstants.CYLTabBarStyleTypeDidChangeNotification, this)
        }
    /**
     * [EN] `context`: selects the plus button (`CYLPlusButtonSubclassing.tabBarContext`). [CN] 选择 PlusButton 的 context。
     */
    var context: String? = null
        set(value) { field = value; tabBar.context_ = value }
    var delegate: CYLTabBarControllerDelegate? = null
    var viewControllers: List<Fragment> = emptyList()
        private set
    /**
     * [EN] The items, one per page. [CN] 每个页面一个 item。
     */
    var tabBarItems: List<CYLTabBarItem> = emptyList()
        private set
    var tabBarItemsAttributes: List<Map<String, Any?>> = emptyList()
        private set
    /**
     * [EN] The tab bar height, in dp. Without a value set, the current Android system navigation bar's
     *      (`CYLConstants.CYLDefaultTabBarHeight`, 64, the current Android system navigation bar); a value the app sets wins.
     * [CN] TabBar 高度（dp）。未设置时为 `CYLConstants.CYLDefaultTabBarHeight`（64，当前 Android 系统导航栏高度）；App 设置的值优先。
     */
    var tabBarHeight: Float = CYLConstants.CYLDefaultTabBarHeight
        set(value) { field = value; tabBar.requestLayout() }
    var imageInsets: CYLEdgeInsets = CYLEdgeInsets.zero
        set(value) { field = value; tabBar.requestLayout() }
    var titlePositionAdjustment: CYLOffset = CYLOffset.zero
        set(value) { field = value; tabBar.requestLayout() }
    var imagePositionAdjustment: CYLOffset = CYLOffset.zero
    var automaticallyAdjustsImageOnlyTabs: Boolean = true
    var adjustTabBarItemImageViewSizeDependOnSuperView: Boolean = true
    var unloadsUnselectedViewsOnMemoryWarning: Boolean = false
    /**
     * [EN] The playback speed of every tab animation (#428); 0, negative or not finite: the default. [CN] 所有 Tab 动画的播放速度（#428）；0、负数或非有限值表示默认值。
     */
    var tabBarItemAnimationSpeed: Float = 1f
        set(value) {
            field = value
            for (button in tabBar.tabBarButtonArray) if (button.cyl_isTabBarItemAnimationReady()) button.cyl_setTabBarItemAnimationSpeed(value)
        }
    /**
     * [EN] `tabBarItemAnimationLoops`: every tab animation repeats until this is false (off by default: they play
     *      once); applies to the animations already playing.
     * [CN] 所有 Tab 动画重复播放直到设为 false（默认关闭：只播放一次）；对正在播放的动画同样生效。
     */
    var tabBarItemAnimationLoops: Boolean = false
        set(value) {
            field = value
            for (button in tabBar.tabBarButtonArray) if (button.cyl_isTabBarItemAnimationReady()) button.cyl_setTabBarItemAnimationLoops(value)
            // [EN] GIF images (docs/GIF-Animation.md): off stops them on their first frame; on repeats the selected tab's.
            // [CN] GIF 图片：关闭时停在第一帧；开启时重复播放选中 Tab 的 GIF。
            for (button in tabBar.tabBarButtonArray) {
                if (!value) cyl_gifImagesOfTabButton(button).forEach { it.stop() }
                else if (button.isSelected) cyl_playAnimatedImagesOfTabButton(button)
            }
        }

    /**
     * [EN] The GIF images (`CYLGIFDrawable`) of a tab button: its normal and selected image and the drawable it shows.
     * [CN] Tab 按钮的 GIF 图片（`CYLGIFDrawable`）：普通与选中图片，以及正在显示的 Drawable。
     */
    private fun cyl_gifImagesOfTabButton(control: View): List<CYLGIFDrawable> {
        val button = control as? CYLTabBarItemButton ?: return emptyList()
        return listOfNotNull(button.item.image, button.item.selectedImage, button.iconView.drawable)
            .filterIsInstance<CYLGIFDrawable>().distinct()
    }

    /**
     * [EN] Plays the GIF images of a tab button (docs/GIF-Animation.md, as iOS `-cyl_playAnimatedImagesOfTabButton:`): once,
     *      or repeating while `tabBarItemAnimationLoops` is on. They rest on their first frame otherwise.
     * [CN] 播放 Tab 按钮的 GIF 图片（与 iOS `-cyl_playAnimatedImagesOfTabButton:` 一致）：播放一次，`tabBarItemAnimationLoops` 开启时重复播放。
     *      其他时候停在第一帧。
     */
    fun cyl_playAnimatedImagesOfTabButton(control: View) {
        for (gif in cyl_gifImagesOfTabButton(control)) gif.play(tabBarItemAnimationLoops)
    }

    /**
     * [EN] `-cyl_playAllTabBarItemAnimations`: applies the speed and the loop setting, then plays every tab icon
     *      animation from progress 0 ("Play all").
     * [CN] 应用速度与循环设置，然后让所有 Tab 图标动画从进度 0 开始播放（「全部播放」）。
     */
    fun cyl_playAllTabBarItemAnimations() {
        tabBar.cyl_setAllTabBarItemAnimationsSpeed(tabBarItemAnimationSpeed, tabBarItemAnimationLoops)
        tabBar.cyl_restartAllTabBarItemAnimations()
        for (button in tabBar.tabBarButtonArray) cyl_playAnimatedImagesOfTabButton(button)
    }
    /**
     * [EN] `noNeedUIDesignCompatibility`: false means FlatDesign (`tabBarStyleType`), true Liquid Glass; prefer `tabBarStyleType`. [CN] false 表示扁平样式（`tabBarStyleType`），true 表示液态玻璃；建议直接设置 `tabBarStyleType`。
     */
    var noNeedUIDesignCompatibility: Boolean
        get() = tabBarStyleType != CYLEnums.CYLTabBarStyleType.FlatDesign
        set(value) { tabBarStyleType = if (value) CYLEnums.CYLTabBarStyleType.LiquidGlass else CYLEnums.CYLTabBarStyleType.FlatDesign }
    var allowsVerticalBar: Boolean = false
    var viewDidLayoutSubviewsBlock: CYLViewDidLayoutSubViewsBlock? = null
    // [EN] The callbacks of this controller (CYLDeallocBlockExecutor, as on iOS). The layout block is the keyed `.end` callback `cyl.core.layoutBlock` on `viewDidLayoutSubviews`; it reads `viewDidLayoutSubviewsBlock` when it runs.
    // [CN] 本控制器的回调（CYLDeallocBlockExecutor，与 iOS 相同）。布局 block 是 viewDidLayoutSubviews 上带 key 的 `.end` 回调 `cyl.core.layoutBlock`，执行时读取 `viewDidLayoutSubviewsBlock`。
    private val cylLifecycleCallbacks = LifecycleRegistry.of(this).also {
        // [EN] The core dispatches `.end` of the layout event itself, where the block runs today. [CN] 核心自己在原来执行 block 的位置派发布局事件的 `.end`。
        it.setManualLifecycleDispatch(true, setOf(LifecycleEvent.viewDidLayoutSubviews), setOf(LifecycleTiming.end))
        registerLayoutBlockCallback(it, false)
        registerMemoryWarningCallback(it)
    }
    /**
     * [EN] The animation file of each animated tab, in tab order (`CYLTabBarAnimation…` and the library keys). [CN] 每个有动画的 Tab 的动画文件，按 Tab 顺序。
     */
    val tabBarItemAnimationURLs: MutableList<String> = ArrayList()
    /**
     * [EN] The animation size of each animated tab (dp). [CN] 每个有动画的 Tab 的动画尺寸（dp）。
     */
    val tabBarItemAnimationSizes: MutableList<CYLSize> = ArrayList()
    /**
     * [EN] Whether any tab shows an animation view. [CN] 是否有 Tab 显示动画视图。
     */
    val tabBarItemAnimationViewAdded: Boolean get() = tabBar.tabBarButtonArray.any { it.cyl_isTabBarItemAnimationReady() }

    /**
     * [EN] `lottieAnimationSpeed` (deprecated): `tabBarItemAnimationSpeed`. [CN] 已废弃：即 `tabBarItemAnimationSpeed`。
     */
    @Deprecated("Use tabBarItemAnimationSpeed", ReplaceWith("tabBarItemAnimationSpeed"))
    var lottieAnimationSpeed: Float
        get() = tabBarItemAnimationSpeed
        set(value) { tabBarItemAnimationSpeed = value }
    /**
     * [EN] `lottieViewAdded` (deprecated): `tabBarItemAnimationViewAdded`. [CN] 已废弃：即 `tabBarItemAnimationViewAdded`。
     */
    @Deprecated("Use tabBarItemAnimationViewAdded", ReplaceWith("tabBarItemAnimationViewAdded"))
    val lottieViewAdded: Boolean get() = tabBarItemAnimationViewAdded
    /**
     * [EN] `lottieURLs` (deprecated): `tabBarItemAnimationURLs`. [CN] 已废弃：即 `tabBarItemAnimationURLs`。
     */
    @Deprecated("Use tabBarItemAnimationURLs", ReplaceWith("tabBarItemAnimationURLs"))
    val lottieURLs: MutableList<String> get() = tabBarItemAnimationURLs
    /**
     * [EN] `lottieSizes` (deprecated): `tabBarItemAnimationSizes`. [CN] 已废弃：即 `tabBarItemAnimationSizes`。
     */
    @Deprecated("Use tabBarItemAnimationSizes", ReplaceWith("tabBarItemAnimationSizes"))
    val lottieSizes: MutableList<CYLSize> get() = tabBarItemAnimationSizes

    /**
     * [EN] `-lottieAnimationViewContentMode` (use `tabBarItemAnimationViewContentMode`); override in a subclass. [CN] 请使用 `tabBarItemAnimationViewContentMode`；可在子类中重写。
     */
    open fun lottieAnimationViewContentMode(): android.widget.ImageView.ScaleType = android.widget.ImageView.ScaleType.FIT_CENTER
    /**
     * [EN] `-tabBarItemAnimationViewContentMode`: the scale of every animation view, for any library; default `lottieAnimationViewContentMode()`. [CN] 所有动画视图的缩放方式；默认为 `lottieAnimationViewContentMode()`。
     */
    open fun tabBarItemAnimationViewContentMode(): android.widget.ImageView.ScaleType = lottieAnimationViewContentMode()

    /**
     * [EN] Adds the animation of every tab that names one (#604), and shows the selected one's last frame (#389). [CN] 为每个指定了动画的 Tab 添加动画，并显示选中 Tab 的最后一帧（#389）。
     */
    private fun cyl_addTabBarItemAnimations() {
        tabBarItemAnimationURLs.clear()
        tabBarItemAnimationSizes.clear()
        tabBar.tabBarButtonArray.forEachIndexed { index, button ->
            val attributes = tabBarItemsAttributes.getOrNull(index) ?: return@forEachIndexed
            val url = CYLTabBarItemAnimationURLOfAttributes(attributes) ?: return@forEachIndexed
            val size = CYLTabBarConfiguration.sizeValue(CYLTabBarItemAttributesAnimationValue(attributes, CYLConstants.CYLTabBarAnimationSize))
                ?: CYLConstants.cyl_tabBarItemAnimationSizeValue(null, button.item.image)
            tabBarItemAnimationURLs += url
            tabBarItemAnimationSizes += size
            button.item.cyl_tabBarItemAnimationURL = url
            button.item.cyl_tabBarItemAnimationSizeValue = size
            button.cyl_addTabBarItemAnimationWithURL(url, size, tabBarItemAnimationViewContentMode(), tabBarItemAnimationSpeed)
            if (tabBarItemAnimationLoops) button.cyl_setTabBarItemAnimationLoops(true)
        }
        cyl_playSelectedTabBarItemAnimation(defaultSelected = true)
    }

    /**
     * [EN] Plays the selected tab's animation (or shows its last frame) and stops the others. [CN] 播放选中 Tab 的动画（或显示最后一帧），停止其他动画。
     */
    private fun cyl_playSelectedTabBarItemAnimation(defaultSelected: Boolean) {
        if (tabBarItemAnimationURLs.isEmpty()) return
        val selected = if (tabBar.plusButtonActive) tabBar.plusButton else tabBar.cyl_tabBarButtonWithTabIndex(selectedIndex)
        // [EN] The plus button has no tab item. [CN] PlusButton 没有 Tab item。
        val item = if (tabBar.plusButtonActive) null else tabBar.cyl_tabBarButtonWithTabIndex(selectedIndex)?.item
        tabBar.cyl_animationLottieImageWithSelectedControl(selected, item?.cyl_tabBarItemAnimationURL, item?.cyl_tabBarItemAnimationSizeValue, defaultSelected, tabBarItemAnimationViewContentMode())
    }

    /**
     * [EN] `selectedIndex`: setting it selects the page (no delegate questions). [CN] 设置即选中页面（不询问代理）。
     */
    var selectedIndex: Int = 0
        set(value) {
            if (value < 0 || value >= viewControllers.size) return
            val previous = field
            // [EN] Back from the plus button's page to the same tab: its animation plays again. [CN] 从 PlusButton 页面回到同一个 Tab：其动画再次播放。
            val fromPlusPage = tabBar.plusButtonActive
            field = value
            tabBar.plusButtonActive = false
            cyl_isMoreSelected = false
            showSelectedPage()
            tabBar.refreshSelection()
            cyl_applyNavigationTitleOfSelectedPage()
            // [EN] Another tab: a bar hidden by scrolling comes back (issue #13, as on iOS). [CN] 切换到其他 Tab：滚动隐藏的 TabBar 恢复显示（issue #13，与 iOS 一致）。
            if (previous != value) cyl_restoreTabBarHiddenByScroll()
            if (previous != value || fromPlusPage) cyl_playSelectedTabBarItemAnimation(defaultSelected = false)
            if (previous != value && !revertingTransition) runTransition(previous, value)
        }

    private var revertingTransition = false

    /**
     * [EN] Asks the delegate for a transition animator (`CYLTabBarSlideTransitionAnimator`) and, when it returns one, slides
     *      the pages; an interaction controller (`CYLTabBarInteractiveTransition`) makes the pan drive it. A cancelled
     *      interactive transition selects the previous tab again.
     * [CN] 向代理询问转场动画对象（`CYLTabBarSlideTransitionAnimator`），返回时滑动切换页面；交互控制器（`CYLTabBarInteractiveTransition`）
     *      让拖动驱动转场。取消的交互转场会重新选中之前的 Tab。
     */
    private fun runTransition(previous: Int, index: Int) {
        // [EN] A pager (`cyl_setupWithViewPager2`) moves its own pages. [CN] 翻页控件（`cyl_setupWithViewPager2`）自己移动页面。
        if (cyl_pagesHost != null) return
        val delegate = delegate ?: return
        val from = viewControllers.getOrNull(previous) ?: return
        val to = viewControllers.getOrNull(index) ?: return
        val toView = to.view ?: return
        val animator = delegate.tabBarController_animationControllerForTransition(this, from, to) ?: return
        val fromView = from.view
        val completion: (Boolean) -> Unit = { finished ->
            if (finished) {
                if (from.isHidden) fromView?.visibility = View.GONE
            } else {
                revertingTransition = true
                selectedIndex = previous
                revertingTransition = false
                if (to.isHidden) toView.visibility = View.GONE
            }
        }
        val interaction = delegate.tabBarController_interactionControllerForAnimationController(this, animator)
        if (interaction != null) {
            animator.prepare(fromView, toView, completion)
            interaction.startInteractiveTransition(animator, pagesContainer.width)
        } else {
            animator.animateTransition(fromView, toView, completion)
        }
    }
    val selectedViewController: Fragment? get() = viewControllers.getOrNull(selectedIndex)

    var tabBarHidden: Boolean = false
        set(value) { setTabBarHidden(value, false) }

    /**
     * [EN] `-setTabBarHidden:animated:`: the app hides or shows the bar, which ends a scroll hiding session. [CN] App 隐藏或显示 TabBar，结束滚动隐藏会话。
     */
    fun setTabBarHidden(hidden: Boolean, animated: Boolean) {
        cyl_isTabBarHiddenByScroll = false
        applyTabBarHidden(hidden, animated)
        if (isHiddenByApp != hidden) {
            isHiddenByApp = hidden
            pageRequestedInsets()
        }
    }

    // [EN] Where a running hide or show animation is going, null when none runs. [CN] 正在进行的显示或隐藏动画的目标，无动画时为 null。
    private var animatingToHidden: Boolean? = null
    // [EN] The library's own show animation is running. [CN] 库自己的显示动画正在进行。
    internal val isShowingWithAnimation: Boolean get() = animatingToHidden == false

    // [EN] The library's own animator, not `tabBar.animate()`: what the app runs, cancels or listens to there is left alone,
    //      and only this class cancels this one.
    // [CN] 库自己的动画对象，而不是 `tabBar.animate()`：App 在那里运行、取消或监听的动画不受影响，本动画只由本类取消。
    private var barAnimator: android.animation.ObjectAnimator? = null

    private fun applyTabBarHidden(hidden: Boolean, animated: Boolean) {
        // [EN] During a hide animation the bar is still VISIBLE: the target counts. [CN] 隐藏动画期间 TabBar 仍为 VISIBLE：以目标状态为准。
        // [EN] While one runs the call starts again from where the bar is. [CN] 动画进行中时，从 TabBar 当前位置重新开始。
        if (animatingToHidden == null && (tabBar.visibility != View.VISIBLE) == hidden) return
        // [EN] Already on its way there: starting again on every call (a scroll listener) would never let it arrive.
        // [CN] 已在前往该状态：每次调用（如滚动监听）都重新开始会使它永远无法到达。
        if (animated && animatingToHidden == hidden) return
        // [EN] Its end would undo this call; a cancel ends it too, so the listener goes first. [CN] 否则其结束回调会撤销本次调用；取消也会触发结束回调，故先移除监听器。
        barAnimator?.removeAllListeners()
        barAnimator?.cancel()
        barAnimator = null
        animatingToHidden = null
        if (animated) {
            animatingToHidden = hidden
            val animator = android.animation.ObjectAnimator.ofFloat(tabBar, View.TRANSLATION_Y, if (hidden) tabBar.height.toFloat() else 0f)
            animator.duration = 250
            animator.addListener(object : android.animation.AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: android.animation.Animator) {
                    animatingToHidden = null
                    tabBar.visibility = if (hidden) View.GONE else View.VISIBLE
                }
            })
            barAnimator = animator
            if (!hidden) tabBar.visibility = View.VISIBLE
            animator.start()
        } else {
            tabBar.translationY = 0f
            tabBar.visibility = if (hidden) View.GONE else View.VISIBLE
        }
    }

    // MARK: - Initialization 初始化

    private var pagesFromPageIdentifiers = false
    var cyl_pageRegistry: CYLTabBarPageProviding? = null
        private set
    var cyl_pageResolver: CYLTabBarPageProvider? = null
        private set
    var cyl_pageLookupOrder: List<CYLTabBarPageSource> = CYLTabBarPageRegistry.defaultPageLookupOrder
        private set
    var cyl_skippedTabs: List<CYLTabBarSkippedTab> = emptyList()
        private set
    val cyl_pagesFromPageIdentifiers: Boolean get() = pagesFromPageIdentifiers
    private val pagesByPageIdentifier = LinkedHashMap<String, MutableList<Fragment>>()

    private fun initWithConfiguration(configuration: Map<String, Any?>) {
        val appVersion = try { activity.packageManager.getPackageInfo(activity.packageName, 0).versionName } catch (error: Exception) { null }
        val darkMode = (activity.resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) == android.content.res.Configuration.UI_MODE_NIGHT_YES
        // [EN] The routed file, then localized texts first, as on iOS. [CN] 与 iOS 一样，先读取路由指向的文件，再本地化文本。
        val localized = CYLTabBarConfigurationLocalization.localize(activity, CYLTabBarConfiguration.withRoutedFile(activity, configuration))
        val normalized = CYLTabBarConfiguration.cyl_normalizedConfiguration(localized, "android", appVersion, darkMode)
        @Suppress("UNCHECKED_CAST")
        var items = (normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as? List<Map<String, Any?>>) ?: emptyList()
        @Suppress("UNCHECKED_CAST")
        var pages = (normalized[CYLConstants.CYLTabBarControllerViewControllers] as? List<*>)?.filterIsInstance<Fragment>()?.distinct()
        if (pages != null && pages.isEmpty()) pages = null
        val skipped = ArrayList<CYLTabBarSkippedTab>()
        val kept = ArrayList<Map<String, Any?>>()
        pages = if (pages != null) pagesFromCode(items, pages, kept, skipped) else pagesFromPageIdentifiers(normalized, items, kept, skipped)
        items = kept
        cyl_skippedTabs = skipped
        imageInsets = (normalized[CYLConstants.CYLTabBarControllerImageInsets] as? CYLEdgeInsets) ?: CYLTabBarConfiguration.edgeInsetsValue(normalized[CYLConstants.CYLTabBarControllerImageInsets]) ?: CYLEdgeInsets.zero
        titlePositionAdjustment = (normalized[CYLConstants.CYLTabBarControllerTitlePositionAdjustment] as? CYLOffset) ?: CYLTabBarConfiguration.offsetValue(normalized[CYLConstants.CYLTabBarControllerTitlePositionAdjustment]) ?: CYLOffset.zero
        tabBarStyleType = (normalized[CYLConstants.CYLTabBarControllerStyleType] as? CYLEnums.CYLTabBarStyleType) ?: CYLEnums.CYLTabBarStyleType.Default
        context = normalized[CYLConstants.CYLTabBarControllerContext] as? String
        // [EN] Before the tabs are set: the tab bar looks up the plus button of its context. [CN] 在设置 Tab 之前：TabBar 会查找其 context 的 PlusButton。
        // [EN] A plus button page (`CYLTabBarItemPageIdentifier`) is found like a tab's page. [CN] PlusButton 的页面按 Tab 页面的方式查找。
        CYLConfigurationPlusButton.registerIfNeeded(activity, normalized, context, items.size) { identifier ->
            CYLTabBarPageRegistry.pagesOfTabs(listOf(mapOf(CYLConstants.CYLTabBarItemPageIdentifier to identifier)), cyl_pageRegistry, cyl_pageResolver,
                cyl_pageLookupOrder, ArrayList(), ArrayList()).firstOrNull()
        }
        // [EN] Android only: every tab in the bar, no "More". [CN] 仅 Android：所有 Tab 都显示在 TabBar 中，没有「更多」。
        CYLTabBarConfiguration.boolValue(normalized[CYLConstants.CYLTabBarControllerShowsAllTabs])?.let { cyl_showsAllTabs = it }
        (normalized[CYLConstants.CYLTabBarControllerTabBarItemAnimationSpeed]?.toString()?.toFloatOrNull())?.takeIf { it > 0 && it.isFinite() }?.let { tabBarItemAnimationSpeed = it }
        // [EN] Interactions of the configuration; `CYLTabBarControllerUserInterfaceStyle` is iOS only (Android follows the system).
        // [CN] 配置中的交互；`CYLTabBarControllerUserInterfaceStyle` 仅用于 iOS（Android 跟随系统）。
        CYLTabBarConfiguration.tapAnimationValue(normalized[CYLConstants.CYLTabBarControllerTabButtonTapAnimation])?.let { cyl_tabButtonTapAnimationType = it }
        CYLTabBarConfiguration.boolValue(normalized[CYLConstants.CYLTabBarControllerSwipeToSwitchTab])?.let { cyl_swipeToSwitchTabEnabled = it }
        // [EN] Lists of tab identifiers: a list of strings, or a comma-separated string (as iOS). [CN] Tab 标识列表：字符串列表或逗号分隔的字符串（与 iOS 相同）。
        identifierList(normalized[CYLConstants.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers])?.let { cyl_loginRequiredTabBarItemIdentifiers = it }
        CYLTabBarConfiguration.boolValue(normalized[CYLConstants.CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning])?.let { unloadsUnselectedViewsOnMemoryWarning = it }
        identifierList(normalized[CYLConstants.CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers])?.let { cyl_keepsLoadedTabBarItemIdentifiers = it }
        cyl_badgeAnimationTypeOfConfiguration = CYLConfigurationBadges.animationType(normalized[CYLConstants.CYLTabBarControllerBadgeAnimationType])
        // [EN] The badges belong to the kept tabs (rule 3): a tab left out by its platforms, version or missing page takes its badge along.
        // [CN] 角标属于保留下来的 Tab（规则 3）：因平台、版本或缺少页面被排除的 Tab 连同其角标一起移除。
        cyl_configurationBadgeStyles = items.map { CYLConfigurationBadges.style(it) }
        @Suppress("UNCHECKED_CAST")
        val plusBadge = CYLConfigurationBadges.style(normalized[CYLConstants.CYLTabBarControllerPlusButton] as? Map<String, Any?>)
        setViewControllers(pages, items)
        cyl_adoptPendingPages()
        (normalized[CYLConfigurationThemes.INFO_KEY] as? CYLConfigurationThemes.Info)?.let { cyl_applyConfigurationThemes(it) }
        cyl_applyConfigurationBadges(plusBadge)
        cyl_didInitialize()
    }

    // MARK: - Badges of a configuration 配置中的角标

    /**
     * [EN] `CYLTabBarControllerBadgeAnimationType` of the configuration: the animation of a configuration badge without one of its own. null: none.
     * [CN] 配置的 `CYLTabBarControllerBadgeAnimationType`：没有自身动画的配置角标所用的动画。null：无。
     */
    var cyl_badgeAnimationTypeOfConfiguration: CYLEnums.CYLBadgeAnimationType? = null
        private set

    /** [EN] Each kept tab's badge style from the configuration (null: none), by tab index. [CN] 配置中每个保留 Tab 的角标样式（null 表示无），按 Tab 下标。 */
    private var cyl_configurationBadgeStyles: List<Map<String, Any?>?> = emptyList()

    /** [EN] The badge look the current skin gives every tab (`CYLTabBarItemBadgeBackgroundColor`, `…PositionAdjustment`). [CN] 当前皮肤给所有 Tab 的角标外观。 */
    private var cyl_themeBadgeStyle: Map<String, Any?> = emptyMap()

    /**
     * [EN] Shows the configuration's badges once the tab buttons (and the plus button) exist, once: a later skin switch, `updateTabBarItemAtIndex`
     *      or reload never brings a file badge back (rule 5), and a badge the app showed before the buttons were ready wins.
     * [CN] Tab 按钮（与 PlusButton）存在后显示配置中的角标，只显示一次：之后的换肤、`updateTabBarItemAtIndex` 或重新加载不会恢复文件中的角标（规则 5），
     *      按钮就绪前 App 已显示的角标优先。
     */
    private fun cyl_applyConfigurationBadges(plusStyle: Map<String, Any?>?) {
        val styles = cyl_configurationBadgeStyles
        if (styles.all { it == null } && plusStyle == null) return
        val fallback = cyl_badgeAnimationTypeOfConfiguration ?: CYLEnums.CYLBadgeAnimationType.None
        val items = tabBarItems
        performWhenTabBarItemsReady { controller ->
            // [EN] The tabs were replaced before the buttons were ready: the file's badges belonged to the old ones. [CN] 按钮就绪前 Tab 已被替换：文件中的角标属于旧的 Tab。
            if (controller.tabBarItems.size != items.size) return@performWhenTabBarItemsReady
            controller.tabBarItems.forEachIndexed { index, item ->
                styles.getOrNull(index)?.let { style -> cyl_applyConfigurationBadge(item, style, fallback) }
            }
            if (plusStyle != null) controller.cyl_whenPlusButtonReady { plus ->
                if (!plus.cylIsShowBadge()) CYLConfigurationBadges.show(plus, plusStyle, fallback)
            }
        }
    }

    /** [EN] One tab's file badge, unless the app badged the tab first. [CN] 一个 Tab 的文件角标，除非 App 已先为该 Tab 设置角标。 */
    private fun cyl_applyConfigurationBadge(item: CYLTabBarItem, style: Map<String, Any?>, fallback: CYLEnums.CYLBadgeAnimationType) {
        val button = item.cyl_visiableTabButton
        if (button == null) {
            // [EN] A tab without a button (rule 6): kept on its item. [CN] 没有按钮的 Tab（规则 6）：保存在其 item 上。
            CYLConfigurationBadges.text(style[CYLBadgeAttributeKey.VALUE]).takeIf { it.isNotEmpty() && item.badgeValue == null }?.let { item.badgeValue = it }
            return
        }
        if (button.isShowingBadge || button.cylIsShowBadge() || item.badgeValue != null) return
        CYLConfigurationBadges.show(button, cyl_themeBadgeStyle + style, fallback)
    }

    /** [EN] Runs `block` with the plus button, now or once a layout adds it (it can join after the tab buttons). [CN] 用 PlusButton 执行 `block`，立即或在布局加入它之后（它可能晚于 Tab 按钮）。 */
    private fun cyl_whenPlusButtonReady(block: (CYLPlusButton) -> Unit) {
        tabBar.plusButton?.takeIf { it.width > 0 }?.let { return block(it) }
        tabBar.addOnLayoutChangeListener(object : View.OnLayoutChangeListener {
            override fun onLayoutChange(v: View, left: Int, top: Int, right: Int, bottom: Int, oldLeft: Int, oldTop: Int, oldRight: Int, oldBottom: Int) {
                val plus = tabBar.plusButton?.takeIf { it.width > 0 } ?: return
                tabBar.removeOnLayoutChangeListener(this)
                block(plus)
            }
        })
    }

    /**
     * [EN] The badge look (not the value) on every tab button: the skin's `CYLTabBarItemBadgeBackgroundColor` / `…PositionAdjustment`, under the
     *      tab's own `CYLTabBarItemBadgeAttributes`. Run after every rebuild of the buttons, so a runtime badge keeps the skin's look.
     * [CN] 每个 Tab 按钮的角标外观（不含值）：皮肤的 `CYLTabBarItemBadgeBackgroundColor` / `…PositionAdjustment`，其上为该 Tab 自己的
     *      `CYLTabBarItemBadgeAttributes`。每次重建按钮后执行，使运行时的角标也保持皮肤的外观。
     */
    private fun cyl_applyBadgeLook(previousThemeKeys: Set<String> = emptySet()) {
        val theme = cyl_themeBadgeStyle
        if (theme.isEmpty() && previousThemeKeys.isEmpty()) return
        performWhenTabBarItemsReady { controller ->
            controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
                val own = cyl_configurationBadgeStyles.getOrNull(index).orEmpty()
                val reset = previousThemeKeys - theme.keys - own.keys
                val look = theme.filterKeys { it !in own } + own.filterKeys { it in theme || it in previousThemeKeys }
                // [EN] Both places a tab badge can live: the button (the View badge API) and its icon anchor (`badgeValue`).
                // [CN] Tab 角标可能所在的两处：按钮（View 角标 API）与其图标锚点（`badgeValue`）。
                if (reset.isNotEmpty() || look.isNotEmpty()) {
                    for (host in listOf(button, button.badgeAnchorView)) cyl_restyleBadgeHost(host, reset, look)
                }
            }
        }
    }

    /** [EN] Resets `reset`, applies `look`, and shows a shown badge again with them. [CN] 重置 `reset`、应用 `look`，并用它们重新显示已显示的角标。 */
    private fun cyl_restyleBadgeHost(host: View, reset: Set<String>, look: Map<String, Any?>) {
        if (reset.isNotEmpty()) host.cylResetBadgeAttributes(reset)
        if (look.isNotEmpty()) host.cylApplyBadgeAttributes(look)
        CYLConfigurationBadges.restyleShownBadge(host)
    }

    /**
     * [EN] Registers the skins of the configuration with the theme manager (`CYLTabBarControllerThemeManagerName`, or
     *      `cyl_themeManager`), and applies the first one unless a skin was chosen before. With a dark skin, the manager
     *      follows Dark Mode (`identifierForTrait`), unless it already has its own way or another skin was chosen.
     * [CN] 把配置中的皮肤注册到主题管理器（`CYLTabBarControllerThemeManagerName` 或 `cyl_themeManager`），除非之前已选择皮肤，否则应用首个皮肤。
     *      有深色皮肤时，管理器跟随深色模式（`identifierForTrait`），除非它已有自己的方式或已选择了其他皮肤。
     */
    private fun cyl_applyConfigurationThemes(info: CYLConfigurationThemes.Info) {
        info.managerName?.let { cyl_themeManager = CYLThemeManagerCenter.themeManagerWithName(it) }
        val manager = cyl_themeManager
        for (theme in info.themes) manager.addThemeIdentifier(theme.identifier, theme)
        // [EN] A skin of an earlier configuration that this one does not have is not a choice to keep (as iOS).
        // [CN] 之前配置中的皮肤、而本配置中没有，不属于需要保留的选择（与 iOS 相同）。
        val stale = manager.currentTheme is CYLTabBarConfigurationTheme && info.themes.none { it.identifier == manager.currentThemeIdentifier }
        val current = manager.currentThemeIdentifier.takeUnless { stale }
        if (current == null) manager.currentThemeIdentifier = info.initial
        val keepsChoice = current != null && current != info.base && current != info.dark
        val dark = info.dark
        if (dark != null && !keepsChoice) {
            if (manager.identifierForTrait == null) {
                val base = info.base
                manager.identifierForTrait = { isDark -> if (isDark) dark else base }
            }
            // [EN] Also when the shared manager already follows the mode: an activity recreated after a light / dark switch (no `configChanges`) gets a new
            //      controller in the same process, which must pick the skin of the NEW mode (reported by the CYLTableViewPlaceHolder session, 2026-11-27).
            // [CN] 共享的管理器已在跟随模式时也要更新：切换浅色 / 深色后重建的 Activity（未声明 `configChanges`）在同一进程中得到新的控制器，必须选用「新」模式的皮肤
            //      （CYLTableViewPlaceHolder 会话报告，2026-11-27）。
            manager.updateThemeForTraitCollection(activity.resources.configuration)
        }
    }

    private fun excludedTab(item: Map<String, Any?>) = CYLTabBarSkippedTab(CYLTabBarPageSkipReason.EXCLUDED, CYLTabBarPageRegistry.pageIdentifierOfTab(item),
        com.cyl.tabbar.pages.TabItem(item), item[CYLTabBarConfiguration.EXCLUSION_REASON_KEY] as? String)

    /**
     * [EN] Pages given from code, matched to the tabs by index; an excluded tab takes its page out (B22). [CN] 代码传入的页面，按下标对应 Tab；被排除的 Tab 连同页面一起移除（B22）。
     */
    private fun pagesFromCode(items: List<Map<String, Any?>>, pages: List<Fragment>, kept: MutableList<Map<String, Any?>>, skipped: MutableList<CYLTabBarSkippedTab>): List<Fragment> {
        val keptPages = ArrayList<Fragment>()
        for (index in 0 until maxOf(items.size, pages.size)) {
            val item = items.getOrNull(index)
            if (item?.get(CYLTabBarConfiguration.EXCLUDED_KEY) == true) {
                skipped += excludedTab(item)
                continue
            }
            kept += item ?: emptyMap()
            pages.getOrNull(index)?.let { keptPages += it }
        }
        while (kept.size > keptPages.size) kept.removeAt(kept.size - 1)
        while (kept.size < keptPages.size) kept += emptyMap<String, Any?>()
        return keptPages
    }

    /**
     * [EN] Pages resolved from the tabs' page IDs through the controller's page sources (docs/Tab-Page-Registry.md). [CN] 通过控制器的页面来源，按 Tab 的页面 ID 解析页面（docs/Tab-Page-Registry.md）。
     */
    private fun pagesFromPageIdentifiers(normalized: Map<String, Any?>, items: List<Map<String, Any?>>, kept: MutableList<Map<String, Any?>>, skipped: MutableList<CYLTabBarSkippedTab>): List<Fragment> {
        pagesFromPageIdentifiers = true
        cyl_pageRegistry = normalized[CYLConstants.CYLTabBarControllerPageRegistry] as? CYLTabBarPageProviding
        @Suppress("UNCHECKED_CAST")
        cyl_pageResolver = normalized[CYLConstants.CYLTabBarControllerPageResolver] as? CYLTabBarPageProvider
        @Suppress("UNCHECKED_CAST")
        cyl_pageLookupOrder = (normalized[CYLConstants.CYLTabBarControllerPageLookupOrder] as? List<CYLTabBarPageSource>) ?: CYLTabBarPageRegistry.defaultPageLookupOrder
        val resolvable = ArrayList<Map<String, Any?>>()
        for (item in items) {
            when {
                item.isEmpty() -> skipped += CYLTabBarSkippedTab(CYLTabBarPageSkipReason.INVALID_TAB, null, null, "a placeholder for a tab that is not a dictionary")
                item[CYLTabBarConfiguration.EXCLUDED_KEY] == true -> skipped += excludedTab(item)
                else -> resolvable += item
            }
        }
        return CYLTabBarPageRegistry.pagesOfTabs(resolvable, cyl_pageRegistry, cyl_pageResolver, cyl_pageLookupOrder, kept, skipped)
    }

    /**
     * [EN] `-cyl_didInitialize`: a hook for subclasses, called once at the end of every initializer. [CN] 子类钩子，每个初始化方法末尾调用一次。
     */
    open fun cyl_didInitialize() { /* [EN] For subclasses. [CN] 供子类重写。 */ }

    /**
     * [EN] `-setViewControllers:` with the attributes: builds the items and the tab buttons. [CN] 设置页面与属性：创建 item 与 Tab 按钮。
     */
    fun setViewControllers(viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>) {
        val removed = this.viewControllers.filter { it !in viewControllers && it.isAdded }
        if (removed.isNotEmpty()) fragmentManager.beginTransaction().apply { removed.forEach { remove(it) } }.commitNowAllowingStateLoss()
        this.viewControllers = viewControllers
        this.tabBarItemsAttributes = tabBarItemsAttributes
        tabBarItems = viewControllers.indices.map { index -> makeItem(tabBarItemsAttributes.getOrNull(index) ?: emptyMap()) }
        pagesByPageIdentifier.clear()
        viewControllers.forEachIndexed { index, page ->
            CYLTabBarPageRegistry.pageIdentifierOfTab(tabBarItemsAttributes.getOrNull(index) ?: emptyMap())?.let { pagesByPageIdentifier.getOrPut(it) { ArrayList() } += page }
        }
        if (selectedIndex >= viewControllers.size) selectedIndex = 0
        cyl_pagesHost?.cyl_pagesDidChange()
        commitPages()
        tabBar.cyl_reloadTabButtons()
        // [EN] New buttons get the skin's badge look again (a carried-over badge keeps it). [CN] 新按钮重新获得皮肤的角标外观（转移过来的角标保持该外观）。
        cyl_applyBadgeLook()
        cyl_addTabBarItemAnimations()
        loadImageURLs()
        cyl_applyLaunchTabBarThemeIfNeeded()
        cyl_applyNavigationTitleOfSelectedPage()
        // [EN] Every new set of tabs (also a theme switch and a reload) lets the one-time layout block run once more, as on iOS (`cylRearmViewDidLayoutSubviewsBlockInvokeOnce`).
        // [CN] 每次重新设置 Tab（包括换肤与重新加载）都让只执行一次的布局 block 再执行一次，与 iOS 相同（`cylRearmViewDidLayoutSubviewsBlockInvokeOnce`）。
        cylLifecycleCallbacks.rearmLifecycleCallback(LAYOUT_BLOCK_KEY)
        cylLifecycleCallbacks.invokeLifecycleCallbacks(LifecycleEvent.viewDidLayoutSubviews, LifecycleTiming.end)
    }

    private fun makeItem(attributes: Map<String, Any?>): CYLTabBarItem {
        val item = CYLTabBarItem(attributes)
        val styled = tabBar.cyl_styleConfiguration()
        // [EN] While a skin styles the bar, images are also looked up for its night mode (`drawable-night` resources). [CN] 皮肤设置 TabBar 样式时，图片也按其夜间模式查找（`drawable-night` 资源）。
        val imageContext = cyl_imageContext(styled)
        (attributes[CYLConstants.CYLTabBarItemImage] as? String)?.let { item.image = CYLTabBarConfiguration.drawable(imageContext, it) }
        (attributes[CYLConstants.CYLTabBarItemSelectedImage] as? String)?.let { item.selectedImage = CYLTabBarConfiguration.drawable(imageContext, it) }
        (attributes[CYLConstants.CYLTabBarItemImage] as? android.graphics.drawable.Drawable)?.let { item.image = it }
        (attributes[CYLConstants.CYLTabBarItemSelectedImage] as? android.graphics.drawable.Drawable)?.let { item.selectedImage = it }
        // [EN] `CYLTabBarItemDarkImage` / `CYLTabBarItemSelectedDarkImage` in night mode, as iOS picks them in Dark Mode. [CN] 夜间模式下使用 `CYLTabBarItemDarkImage` / `CYLTabBarItemSelectedDarkImage`，与 iOS 深色模式一致。
        if ((styled.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) == android.content.res.Configuration.UI_MODE_NIGHT_YES) {
            imageValue(attributes[CYLConstants.CYLTabBarItemDarkImage], imageContext)?.let { item.image = it }
            imageValue(attributes[CYLConstants.CYLTabBarItemSelectedDarkImage], imageContext)?.let { item.selectedImage = it }
        }
        if (item.selectedImage == null) item.selectedImage = item.image
        item.cyl_imageInsets = CYLTabBarConfiguration.edgeInsetsValue(attributes[CYLConstants.CYLTabBarItemImageInsets]) ?: CYLEdgeInsets.zero
        item.cyl_titlePositionAdjustment = CYLTabBarConfiguration.offsetValue(attributes[CYLConstants.CYLTabBarItemTitlePositionAdjustment]) ?: CYLOffset.zero
        item.cyl_imagePositionAdjustment = CYLTabBarConfiguration.offsetValue(attributes[CYLConstants.CYLTabBarItemImagePositionAdjustment]) ?: imagePositionAdjustment
        item.cyl_titleColor = CYLTabBarConfiguration.colorValue(attributes[CYLConstants.CYLTabBarItemTitleColor])
        item.cyl_selectedTitleColor = CYLTabBarConfiguration.colorValue(attributes[CYLConstants.CYLTabBarItemSelectedTitleColor])
        item.cyl_iconColor = CYLTabBarConfiguration.colorValue(attributes[CYLConstants.CYLTabBarItemIconColor])
        item.cyl_selectedIconColor = CYLTabBarConfiguration.colorValue(attributes[CYLConstants.CYLTabBarItemSelectedIconColor])
        item.cyl_backgroundColor = CYLTabBarConfiguration.colorValue(attributes[CYLConstants.CYLTabBarItemBackgroundColor])
        item.cyl_selectedBackgroundColor = CYLTabBarConfiguration.colorValue(attributes[CYLConstants.CYLTabBarItemSelectedBackgroundColor])
        item.cyl_titleFont = CYLFont.fromConfigurationValue(attributes[CYLConstants.CYLTabBarItemTitleFont])
        item.cyl_selectedTitleFont = CYLFont.fromConfigurationValue(attributes[CYLConstants.CYLTabBarItemSelectedTitleFont])
        item.cyl_tabBarItemAnimationURL = listOf(CYLConstants.CYLTabBarAnimationURL, CYLConstants.CYLTabBarLottieURL, CYLConstants.CYLTabBarPAGURL, CYLConstants.CYLTabBarRiveURL, CYLConstants.CYLTabBarGIFURL,
                                                 CYLConstants.CYLTabBarAnimationFilePath, CYLConstants.CYLTabBarLottieFilePath, CYLConstants.CYLTabBarPAGFilePath, CYLConstants.CYLTabBarRiveFilePath, CYLConstants.CYLTabBarGIFFilePath)
            .firstNotNullOfOrNull { attributes[it] as? String }
        item.cyl_tabBarItemAnimationSizeValue = listOf(CYLConstants.CYLTabBarAnimationSize, CYLConstants.CYLTabBarLottieSize, CYLConstants.CYLTabBarPAGSize, CYLConstants.CYLTabBarRiveSize, CYLConstants.CYLTabBarGIFSize)
            .firstNotNullOfOrNull { CYLTabBarConfiguration.sizeValue(attributes[it]) }
        return item
    }

    private fun cyl_imageContext(styled: android.content.res.Configuration): android.content.Context =
        if (styled === activity.resources.configuration || styled.uiMode == activity.resources.configuration.uiMode) activity
        else android.view.ContextThemeWrapper(activity.createConfigurationContext(styled), activity.theme)

    private fun imageValue(value: Any?, context: android.content.Context): android.graphics.drawable.Drawable? = when (value) {
        is android.graphics.drawable.Drawable -> value
        is String -> CYLTabBarConfiguration.drawable(context, value)
        else -> null
    }

    /**
     * [EN] `CYLTabBarItemImageURL` / `CYLTabBarItemSelectedImageURL` / `CYLTabBarItemImageURLSize`: icons downloaded after the tabs exist. [CN] 网络图标：Tab 创建后下载。
     */
    private fun loadImageURLs() {
        tabBarItemsAttributes.forEachIndexed { index, attributes ->
            val url = attributes[CYLConstants.CYLTabBarItemImageURL] as? String ?: return@forEachIndexed
            val selected = attributes[CYLConstants.CYLTabBarItemSelectedImageURL] as? String
            setTabBarItemIconWithURL(url, selected, CYLTabBarConfiguration.sizeValue(attributes[CYLConstants.CYLTabBarItemImageURLSize]), index)
        }
    }

    private fun showSelectedPage() {
        commitPages()
        cyl_trackSelectedPageScrollView()
        if (cyl_hidesBadgeOfSelectedTab) {
            tabBar.tabBarButtonArray.forEachIndexed { index, button -> if (index == selectedIndex) button.cylPauseBadge() else if (button.cylIsPauseBadge()) button.cylResumeBadge() }
        }
    }

    // MARK: - Tab taps 点击

    internal fun cyl_tabButtonTapped(button: CYLTabBarItemButton) {
        if (!button.item.isEnabled) return
        val index = button.index
        val page = viewControllers.getOrNull(index) ?: return
        val delegate = delegate
        if (delegate?.tabBarController_shouldPerformCustomActionForViewController(this, page) ?: cyl_isCustomActionTabViewController(page)) {
            // [EN] `cyl_customTabActionHandler` when set, else the delegate. [CN] 设置了 `cyl_customTabActionHandler` 时用它，否则用代理。
            cyl_customActionBlock?.invoke(this, page) ?: delegate?.tabBarController_performCustomActionForViewController(this, page)
            cyl_playTabButtonTapFeedback()
            delegate?.tabBarController_didRecognizeTabBarItemGesture(this, CYLEnums.CYLTabBarItemGesture.Tap, button, page)
            return
        }
        if (delegate?.tabBarController_shouldSelectViewController(this, page) == false) return
        if (cyl_interceptLoginIfNeededForViewController(page) { loggedIn -> if (loggedIn) selectIndexFromTap(index, button, page) }) return
        selectIndexFromTap(index, button, page)
    }

    private fun selectIndexFromTap(index: Int, button: CYLTabBarItemButton, page: Fragment) {
        val reselected = index == selectedIndex && !tabBar.plusButtonActive
        selectedIndex = index
        cyl_playTabButtonAnimationForControl(button)
        cyl_playTabButtonTapFeedback()
        delegate?.tabBarController_didSelectViewController(this, page)
        delegate?.tabBarController_didSelectControl(this, button)
        delegate?.tabBarController_didRecognizeTabBarItemGesture(this, CYLEnums.CYLTabBarItemGesture.Tap, button, page)
        if (reselected) cyl_performReselectBehavior(page)
    }

    internal fun cyl_tabButtonDoubleTapped(button: CYLTabBarItemButton) {
        val item = button.item
        item.cyl_doubleTapBlock?.invoke(item, button.index)
        cyl_tabBarItemGestureHandler?.invoke(this, CYLEnums.CYLTabBarItemGesture.DoubleTap, button, viewControllers.getOrNull(button.index))
        delegate?.tabBarController_didRecognizeTabBarItemGesture(this, CYLEnums.CYLTabBarItemGesture.DoubleTap, button, viewControllers.getOrNull(button.index))
    }

    internal fun cyl_tabButtonLongPressed(button: CYLTabBarItemButton) {
        cyl_didLongPressControlBlock?.invoke(this, button)
        cyl_tabBarItemGestureHandler?.invoke(this, CYLEnums.CYLTabBarItemGesture.LongPress, button, viewControllers.getOrNull(button.index))
        delegate?.tabBarController_didLongPressControl(this, button)
        delegate?.tabBarController_didRecognizeTabBarItemGesture(this, CYLEnums.CYLTabBarItemGesture.LongPress, button, viewControllers.getOrNull(button.index))
    }

    internal fun cyl_tabButtonSwiped(button: CYLTabBarItemButton, toLeft: Boolean) {
        val gesture = if (toLeft) CYLEnums.CYLTabBarItemGesture.SwipeLeft else CYLEnums.CYLTabBarItemGesture.SwipeRight
        cyl_tabBarItemGestureHandler?.invoke(this, gesture, button, viewControllers.getOrNull(button.index))
        delegate?.tabBarController_didRecognizeTabBarItemGesture(this, gesture, button, viewControllers.getOrNull(button.index))
        if (cyl_swipeToSwitchTabEnabled) cyl_switchToAdjacentTabWithStep(if (toLeft) 1 else -1, true)
    }

    // MARK: - Swiping between pages (Android only) 滑动翻页（仅 Android）

    /**
     * [EN] Android only (no iOS counterpart; adapted from QMUITabSegment with ViewPager): a horizontal drag on the pages moves
     *      to the neighbor tab, with the pages, the indicator (`CYLTabBar.cyl_indicator`) and the titles following the finger.
     *      Default false. Selecting this way tells the delegate as a tap does (`didSelectViewController`, `didSelectControl`),
     *      without the tap animation. See docs/Android-Library.md.
     * [CN] 仅 Android（iOS 无对应 API；改编自 QMUITabSegment 配合 ViewPager）：在页面上横向拖动切换到相邻 Tab，页面、指示条（`CYLTabBar.cyl_indicator`）
     *      与标题跟随手指。默认 false。以此方式选中时与点击一样通知代理（`didSelectViewController`、`didSelectControl`），但没有点击动画。
     *      见 docs/Android-Library.md。
     */
    var cyl_swipesBetweenPages: Boolean = false

    /**
     * [EN] The page at `index` when a tap would select it now (no custom action, no login, `shouldSelect`), else null. [CN] 点击能立即选中时返回第 `index` 个页面（无自定义动作、无需登录、`shouldSelect`），否则为 null。
     */
    internal fun cyl_swipeTargetPage(index: Int): Fragment? = cyl_gestureSelectablePage(index)?.takeIf { it.isAdded }

    /**
     * [EN] The page at `index` when a gesture may select it (as a tap would), added or not. [CN] 手势可以选中（与点击一样）时返回第 `index` 个页面，无论是否已添加。
     */
    internal fun cyl_gestureSelectablePage(index: Int): Fragment? {
        val page = viewControllers.getOrNull(index) ?: return null
        if (tabBar.plusButtonActive) return null
        val delegate = delegate
        if (delegate?.tabBarController_shouldPerformCustomActionForViewController(this, page) ?: cyl_isCustomActionTabViewController(page)) return null
        if (!cyl_loggedIn && (delegate?.tabBarController_requiresLoginToSelectViewController(this, page) ?: cyl_isLoginRequiredForViewController(page))) return null
        if (delegate?.tabBarController_shouldSelectViewController(this, page) == false) return null
        return page
    }

    /**
     * [EN] Shows a page that has no view yet (a detached tab) under the selected one, for a swipe. [CN] 为滑动显示一个还没有视图的页面（被分离的 Tab）。
     */
    internal fun cyl_showPageForSwipe(page: Fragment): View? {
        if (!pagesContainer.isAttachedToWindow || fragmentManager.isDestroyed || fragmentManager.isStateSaved) return null
        val transaction = fragmentManager.beginTransaction()
        if (page.isDetached) transaction.attach(page)
        transaction.show(page).commitNowAllowingStateLoss()
        return page.view
    }

    internal fun cyl_hidePageAfterSwipe(page: Fragment) {
        if (fragmentManager.isDestroyed || fragmentManager.isStateSaved) return
        fragmentManager.beginTransaction().hide(page).commitNowAllowingStateLoss()
    }

    /**
     * [EN] Selects the tab a swipe ended on: the pages are already in place, so no transition runs. [CN] 选中滑动结束时的 Tab：页面已就位，不再运行转场。
     */
    internal fun cyl_selectIndexFromSwipe(index: Int) {
        val page = viewControllers.getOrNull(index) ?: return
        revertingTransition = true
        selectedIndex = index
        revertingTransition = false
        delegate?.tabBarController_didSelectViewController(this, page)
        tabBar.cyl_tabBarButtonWithTabIndex(index)?.let { delegate?.tabBarController_didSelectControl(this, it) }
    }

    // MARK: - More (as UIKit's moreNavigationController) 更多（对应 UIKit 的 moreNavigationController）

    /**
     * [EN] Android only (no iOS counterpart; UIKit always adds "More" on iOS): true shows every tab in the bar, with no "More"
     *      tab. Default false, as on iOS: with more than five tabs (a plus button with its own page counts as one, as it is one
     *      of UIKit's view controllers), the bar shows the first four (three with such a plus button) and "More", whose page
     *      (`cyl_moreViewController`) lists the others. The scrollable mode (`CYLTabBar.cyl_scrollMode`) also shows every tab.
     *      Configuration key: `CYLTabBarControllerShowsAllTabs`. See docs/Android-Library.md.
     * [CN] 仅 Android（iOS 无对应 API；iOS 上 UIKit 总会加入「更多」）：true 时所有 Tab 都显示在 TabBar 中，没有「更多」。默认 false，与 iOS 一致：超过 5 个
     *      Tab（有自己页面的 PlusButton 算一个，因为它是 UIKit 的一个视图控制器）时，TabBar 显示前四个（有这种 PlusButton 时为三个）与「更多」，其页面
     *      （`cyl_moreViewController`）列出其余 Tab。滚动模式（`CYLTabBar.cyl_scrollMode`）也会显示所有 Tab。配置键：`CYLTabBarControllerShowsAllTabs`。
     *      见 docs/Android-Library.md。
     */
    var cyl_showsAllTabs: Boolean = false
        set(value) {
            if (field == value) return
            field = value
            if (value && cyl_isMoreSelected) cyl_isMoreSelected = false
            tabBar.cyl_updateMoreButton()
            commitPages()
        }

    /**
     * [EN] Whether the page of "More" (its list) shows now (`moreNavigationController` selected). [CN] 当前是否显示「更多」的页面（其列表），即选中了 `moreNavigationController`。
     */
    var cyl_isMoreSelected: Boolean = false
        private set

    private var moreList: CYLTabBarMoreListFragment? = null

    /**
     * [EN] The page of "More" (UIKit's `moreNavigationController`): the list of the tabs past the ones in the bar. Asked
     *      through the delegate's `shouldSelect` and reported to `didSelectViewController` when "More" is tapped.
     * [CN] 「更多」的页面（对应 UIKit 的 `moreNavigationController`）：列出 TabBar 中放不下的 Tab。点击「更多」时通过代理的 `shouldSelect` 询问，并通知
     *      `didSelectViewController`。
     */
    val cyl_moreViewController: Fragment
        get() = moreList ?: CYLTabBarMoreListFragment().also { it.cyl_tabBarController = this; moreList = it }

    /**
     * [EN] How many tabs the bar shows before "More", for `tabs` tabs: all of them with `cyl_showsAllTabs`, in the scrollable
     *      mode, or with five view controllers or fewer; else four, or three when the plus button has its own page.
     * [CN] 有 `tabs` 个 Tab 时 TabBar 在「更多」之前显示的数量：`cyl_showsAllTabs`、滚动模式或视图控制器不超过 5 个时为全部；否则为四个，PlusButton 有自己的
     *      页面时为三个。
     */
    internal fun cyl_visibleTabCount(tabs: Int, plusHasPage: Boolean): Int {
        if (cyl_showsAllTabs || tabBar.cyl_scrollMode != CYLTabBarScrollMode.Fixed) return tabs
        val viewControllerCount = tabs + if (plusHasPage) 1 else 0
        if (viewControllerCount <= 5) return tabs
        return if (plusHasPage) 3 else 4
    }

    /**
     * [EN] Shows or hides the list of "More" in the pages container. [CN] 在页面容器中显示或隐藏「更多」的列表。
     */
    private fun cyl_applyMoreList(transaction: androidx.fragment.app.FragmentTransaction) {
        val list = moreList
        if (cyl_isMoreSelected) {
            val more = cyl_moreViewController
            if (!more.isAdded) transaction.add(pagesContainer.id, more, "$fragmentTag-more")
            transaction.show(more)
        } else if (list != null && list.isAdded && !list.isHidden) {
            transaction.hide(list)
        }
    }

    /**
     * [EN] A tap on "More": its list, as UIKit's More tab. [CN] 点击「更多」：显示其列表，与 UIKit 的 More Tab 一致。
     */
    internal fun cyl_moreButtonTapped(button: CYLTabBarItemButton) {
        val more = cyl_moreViewController
        if (delegate?.tabBarController_shouldSelectViewController(this, more) == false) return
        cyl_isMoreSelected = true
        tabBar.plusButtonActive = false
        commitPages()
        (more as? CYLTabBarMoreListFragment)?.cyl_reloadRows()
        tabBar.refreshSelection()
        // [EN] The tab selected before goes back to its unselected look, its animation too, as for the plus button's page: "More" has no
        //      animation of its own, so the select path that stops the other tabs never ran and the previous tab kept playing.
        // [CN] 之前选中的 Tab 恢复未选中外观（包括其动画），与 PlusButton 的页面相同：「更多」自己没有动画，停止其他 Tab 的选中路径不会执行，上一个 Tab 会继续播放。
        tabBar.cyl_stopAnimationsOfAllTabBarItemsExcept(button)
        cyl_playTabButtonAnimationForControl(button)
        cyl_playTabButtonTapFeedback()
        delegate?.tabBarController_didSelectViewController(this, more)
        delegate?.tabBarController_didSelectControl(this, button)
    }

    internal fun cyl_plusButtonTapped(plusButton: CYLPlusButton) {
        val provider = plusButton.provider ?: CYLPlusButton.providerForTabBarContext(context) ?: return
        val child = provider.plusChildViewController()
        if (child != null && provider.shouldSelectPlusChildViewController() && pagesContainer.isAttachedToWindow) {
            cyl_takePlusPage(child)
            val transaction = fragmentManager.beginTransaction()
            if (!child.isAdded) transaction.add(pagesContainer.id, child, "$fragmentTag-plus")
            for (page in viewControllers) if (page.isAdded) transaction.hide(page)
            cyl_isMoreSelected = false
            cyl_applyMoreList(transaction)
            transaction.show(child).commitNowAllowingStateLoss()
            plusButton.cyl_plusViewControllerEverAdded = true
            tabBar.plusButtonActive = true
            tabBar.refreshSelection()
            cyl_applyNavigationTitleOfSelectedPage()
            // [EN] The tab selected before goes back to its unselected look, its animation too, as on iOS, where the system
            //      deselects the tab when the plus button's page is selected. Before, its animation kept the selected frame
            //      until another tab was selected.
            // [CN] 之前选中的 Tab 恢复未选中外观（包括其动画），与 iOS 相同：选中 PlusButton 的页面时系统会取消该 Tab 的选中。此前其动画一直停在选中帧，
            //      直到选中另一个 Tab。
            cyl_playSelectedTabBarItemAnimation(defaultSelected = false)
            delegate?.tabBarController_didSelectViewController(this, child)
        }
        cyl_playTabButtonAnimationForControl(plusButton)
        cyl_playTabButtonTapFeedback()
        // [EN] `reportsTapsToDelegate` false keeps the plus button out of `didSelectControl`, as on iOS.
        // [CN] `reportsTapsToDelegate` 为 false 时 PlusButton 不进入 `didSelectControl`，与 iOS 相同。
        if (plusButton.reportsTapsToDelegate) delegate?.tabBarController_didSelectControl(this, plusButton)
    }

    /**
     * [EN] A provider may give every tab bar of its context the same page, and a Fragment is in one place at a time: a page another
     *      bar holds leaves it first, that bar going back to its tab. Shown where it was, it stayed on top of the tabs here, and
     *      in another activity showing it threw.
     * [CN] 提供者可能给同一 context 的每个 TabBar 同一个页面，而 Fragment 同一时刻只能在一处：被另一个 TabBar 持有的页面先从那里离开，
     *      那个 TabBar 回到它的 Tab。若原地显示，它在这里会一直盖住 Tab 页面；跨 Activity 时显示它会抛出异常。
     */
    private fun cyl_takePlusPage(page: Fragment) {
        if (!page.isAdded) return
        val tag = page.tag ?: return
        // [EN] Only a plus page of another controller: what the app added itself is left alone. [CN] 只处理另一个控制器的 PlusButton 页面：App 自己添加的保持不动。
        if (restoredPageTag.matchEntire(tag)?.groupValues?.get(2) != "plus" || tag == "$fragmentTag-plus") return
        val manager = page.parentFragmentManager
        if (manager.isDestroyed) return
        for (other in cyl_liveTabBarControllers()) {
            if (other !== this && other.tabBar.plusButtonActive && tag == "${other.fragmentTag}-plus") other.selectedIndex.let { other.selectedIndex = it }
        }
        manager.beginTransaction().remove(page).commitNowAllowingStateLoss()
    }

    // MARK: - hasPlusButton...

    fun hasPlusButton(): Boolean = tabBar.hasPlusButton()
    fun hasPlusChildViewController(): Boolean = tabBar.hasPlusChildViewController()
    /**
     * [EN] `-allItemsInTabBarCount`: the tabs plus the plus button. [CN] Tab 数加 PlusButton。
     */
    fun allItemsInTabBarCount(): Int = viewControllers.size + (if (hasPlusButton()) 1 else 0)
    /**
     * [EN] `-visiableTabBarSize`: the tab bar size in dp. [CN] TabBar 尺寸（dp）。
     */
    fun visiableTabBarSize(): CYLSize = CYLSize(tabBar.width / density, tabBar.height / density)
    private val density get() = activity.resources.displayMetrics.density

    // MARK: - Updates (#601, #481) 更新

    /**
     * [EN] `-reloadTabBarItemsWithAttributes:`: new attributes for the same pages, or, when created from page IDs, new tabs resolved by ID (pages of kept IDs reused). [CN] 相同页面的新属性；由页面 ID 创建时按 ID 解析新 Tab（已有页面复用）。
     */
    fun reloadTabBarItemsWithAttributes(tabBarItemsAttributes: List<Map<String, Any?>>) {
        if (pagesFromPageIdentifiers) {
            val normalized = CYLTabBarConfiguration.cyl_normalizedConfiguration(mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabBarItemsAttributes))
            @Suppress("UNCHECKED_CAST")
            val items = (normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as? List<Map<String, Any?>>)?.filter { it.isNotEmpty() && it[CYLTabBarConfiguration.EXCLUDED_KEY] != true } ?: emptyList()
            val skipped = ArrayList<CYLTabBarSkippedTab>()
            val kept = ArrayList<Map<String, Any?>>()
            val pages = CYLTabBarPageRegistry.pagesOfTabs(items, cyl_pageRegistry, cyl_pageResolver, cyl_pageLookupOrder, kept, skipped, pagesByPageIdentifier)
            cyl_skippedTabs = skipped
            setViewControllers(pages, kept)
            cyl_adoptPendingPages()
            return
        }
        setViewControllers(viewControllers, tabBarItemsAttributes)
    }

    /**
     * [EN] `-updateTabBarItemAtIndex:attributes:` (#601): one tab's title / icons in place. [CN] 原地更新一个 Tab（#601）。
     */
    fun updateTabBarItemAtIndex(index: Int, attributes: Map<String, Any?>) {
        val current = tabBarItemsAttributes.getOrNull(index) ?: return
        val previous = tabBarItemsAttributes
        val merged = ArrayList(tabBarItemsAttributes)
        merged[index] = current + attributes
        setViewControllers(viewControllers, merged)
        // [EN] Badge keys given to this update are an explicit change: shown now (an update without them keeps the tab's current badge).
        // [CN] 本次更新中给出的角标键是明确的修改：立即显示（不含这些键的更新保留 Tab 当前的角标）。
        CYLConfigurationBadges.style(attributes)?.let { style ->
            val fallback = cyl_badgeAnimationTypeOfConfiguration ?: CYLEnums.CYLBadgeAnimationType.None
            performWhenTabBarItemsReady { controller ->
                controller.tabBarItems.getOrNull(index)?.cyl_visiableTabButton?.let { CYLConfigurationBadges.show(it, cyl_themeBadgeStyle + style, fallback) }
            }
        }
        cyl_postTabBarItemChanges(previous, tabBarItemsAttributes)
    }

    // MARK: - Tab change notifications (as on iOS) Tab 变化通知（与 iOS 相同）

    /**
     * [EN] Posts `name` about the tab at `index`, as iOS does: object is the tab's page; userInfo holds the controller, the
     *      index, the page, the tab's identifier and item, plus `extra`. The plus button's page has the index
     *      `viewControllers.size` (see `-cyl_tabIndexOfControl:`).
     * [CN] 与 iOS 相同地发送关于下标为 `index` 的 Tab 的通知 `name`：object 为该 Tab 的页面；userInfo 包含控制器、下标、页面、Tab 的标识与 item，
     *      以及 `extra`。PlusButton 的页面下标为 `viewControllers.size`（见 `-cyl_tabIndexOfControl:`）。
     */
    private fun cyl_postTabBarItemNotification(name: String, index: Int, page: Any?, extra: Map<String, Any?>) {
        val userInfo = LinkedHashMap<String, Any?>()
        userInfo[CYLConstants.CYLTabBarControllerKey] = this
        userInfo[CYLConstants.CYLTabBarItemIndexKey] = index
        (page as? Fragment)?.let { userInfo[CYLConstants.CYLTabBarItemViewControllerKey] = it }
        tabBarItems.getOrNull(index)?.let { item ->
            userInfo[CYLConstants.CYLTabBarItemKey] = item
            item.cyl_tabBarItemIdentifier?.let { userInfo[CYLConstants.CYLTabBarItemIdentifier] = it }
        }
        userInfo.putAll(extra)
        CYLNotificationCenter.post(name, page, userInfo)
    }

    /**
     * [EN] Compares each tab's attributes before and after an in-place change and, for every tab that changed, posts
     *      `CYLTabBarItemTitleDidChangeNotification` (title or selected title), `CYLTabBarItemIconDidChangeNotification`
     *      (image keys) and `CYLTabBarItemDidChangeNotification`, in this order, with the changed attributes. A skin replaces
     *      every tab's attributes at once on Android, so each tab is compared, not only the ones an update named.
     * [CN] 比较每个 Tab 在原地变化前后的属性，对每个有变化的 Tab 依次发送 `CYLTabBarItemTitleDidChangeNotification`（标题或选中标题）、
     *      `CYLTabBarItemIconDidChangeNotification`（图片 key）与 `CYLTabBarItemDidChangeNotification`，并附上变化的属性。Android 上皮肤一次替换所有 Tab
     *      的属性，因此逐个比较所有 Tab，而不只是更新时指定的 Tab。
     */
    private fun cyl_postTabBarItemChanges(previous: List<Map<String, Any?>>, current: List<Map<String, Any?>>) {
        if (previous.size != current.size) return
        for (index in current.indices) {
            val old = previous[index]
            val new = current[index]
            val changed = (old.keys + new.keys).filter { old[it] != new[it] }.associateWith { new[it] }
            if (changed.isEmpty()) continue
            val page = viewControllers.getOrNull(index)
            val base = mapOf(CYLConstants.CYLTabBarItemChangedAttributesKey to changed)
            if (CYLConstants.CYLTabBarItemTitle in changed || CYLConstants.CYLTabBarItemSelectedTitle in changed) {
                cyl_postTabBarItemNotification(CYLConstants.CYLTabBarItemTitleDidChangeNotification, index, page, base + mapOf(
                    CYLConstants.CYLTabBarItemTitle to new[CYLConstants.CYLTabBarItemTitle],
                    CYLConstants.CYLTabBarItemSelectedTitle to new[CYLConstants.CYLTabBarItemSelectedTitle],
                    CYLConstants.CYLTabBarItemOldTitleKey to old[CYLConstants.CYLTabBarItemTitle]))
            }
            if (changed.keys.any { it in ICON_ATTRIBUTE_KEYS }) {
                cyl_postTabBarItemNotification(CYLConstants.CYLTabBarItemIconDidChangeNotification, index, page, base)
            }
            cyl_postTabBarItemNotification(CYLConstants.CYLTabBarItemDidChangeNotification, index, page, base)
        }
    }

    fun updateTabBarItemForViewController(viewController: Fragment, attributes: Map<String, Any?>) {
        val index = viewControllers.indexOf(viewController)
        if (index >= 0) updateTabBarItemAtIndex(index, attributes)
    }

    fun updateTabBarItemsWithAttributes(attributes: List<Map<String, Any?>>) = reloadTabBarItemsWithAttributes(attributes)

    fun tabBarItemAttributesAtIndex(index: Int): Map<String, Any?>? = tabBarItemsAttributes.getOrNull(index)

    /**
     * [EN] `-setTabBarItemIcon:selectedIcon:size:atIndex:`. [CN] 设置图标。
     */
    fun setTabBarItemIcon(icon: android.graphics.drawable.Drawable?, selectedIcon: android.graphics.drawable.Drawable?, size: CYLSize?, index: Int) {
        val item = tabBarItems.getOrNull(index) ?: return
        if (icon == null && selectedIcon == null) return
        item.image = icon ?: item.image
        item.selectedImage = selectedIcon ?: icon ?: item.selectedImage
        size?.let { item.cyl_iconSize = it }
        tabBar.refreshSelection()
        cyl_postTabBarItemNotification(CYLConstants.CYLTabBarItemIconDidChangeNotification, index, viewControllers.getOrNull(index), emptyMap())
    }

    /**
     * [EN] `-setTabBarItemIconWithURL:selectedURL:size:atIndex:`: downloads on a background thread. [CN] 后台线程下载图标。
     */
    fun setTabBarItemIconWithURL(url: String, selectedURL: String?, size: CYLSize?, index: Int) {
        // [EN] One queue for every tab bar, so a URL is downloaded once and then read from the cache (as iOS `+cyl_loadImageWithURL:`).
        // [CN] 所有 TabBar 共用一个队列，同一 URL 只下载一次，之后读取缓存（与 iOS 的 `+cyl_loadImageWithURL:` 一致）。
        iconLoader.execute {
            val icon = loadDrawable(url)
            val selected = selectedURL?.let { loadDrawable(it) }
            Handler(Looper.getMainLooper()).post { setTabBarItemIcon(icon, selected, size, index) }
        }
    }

    /**
     * [EN] An icon from a URL, a path, an asset name or a resolver name. A GIF rests until played (`CYLGIFDrawable`), as a GIF image does
     *      on iOS (#605).
     * [CN] 来自 URL、路径、asset 名称或解析器名称的图标。GIF 在被播放前停在第一帧（`CYLGIFDrawable`），与 iOS 的 GIF 图片一致（#605）。
     */
    private fun loadDrawable(url: String): android.graphics.drawable.Drawable? {
        iconCache.get(url)?.let { return it.newDrawable(activity.resources) }
        val drawable = decodeDrawable(url) ?: return null
        // [EN] A GIF is not shared (it keeps its own clock). [CN] GIF 不共用（它有自己的时钟）。
        if (drawable !is CYLGIFDrawable) drawable.constantState?.let { iconCache.put(url, it) }
        return drawable
    }

    private fun decodeDrawable(url: String): android.graphics.drawable.Drawable? = try {
        val bytes = when {
            url.startsWith("http") -> CYLImageCache.sharedImageCache(activity).loadData(url)
            else -> CYLTabBarItemAnimationFiles.openLocal(activity, url)?.use { it.readBytes() }
        }
        when (bytes) {
            null -> CYLTabBarConfiguration.drawable(activity, url)
            // [EN] A GIF that cannot be decoded as a movie shows its first frame. [CN] 无法按动画解码的 GIF 显示其第一帧。
            else -> (if (CYLGIFDrawable.isGIF(bytes)) CYLGIFDrawable.fromBytes(bytes) else null)
                ?: android.graphics.drawable.BitmapDrawable(activity.resources, android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.size))
        }
    } catch (error: Exception) { null }

    /**
     * [EN] `-setTabBarItemIconViewProvider:atIndex:`: the tab shows `provider(selected)` in place of its icon, asked again when
     *      its selection changes; null shows the icon again.
     * [CN] Tab 用 `provider(selected)` 代替图标，选中状态变化时再次询问；null 恢复图标。
     */
    fun setTabBarItemIconViewProvider(provider: CYLTabBarItemIconViewProvider?, index: Int) {
        val button = tabBar.cyl_tabBarButtonWithTabIndex(index) ?: return
        button.cyl_iconViewProvider = provider
        button.cyl_applyIconViewProvider()
        cyl_postTabBarItemNotification(CYLConstants.CYLTabBarItemIconDidChangeNotification, index, viewControllers.getOrNull(index),
            mapOf(CYLConstants.CYLTabBarItemIconViewProviderKey to provider))
    }

    fun updatePlusButtonWithAttributes(attributes: Map<String, Any?>) {
        val plus = tabBar.plusButton ?: return
        val oldTitle = plus.cyl_title
        plus.cyl_updateTitle(attributes[CYLConstants.CYLTabBarItemTitle] as? String,
            (attributes[CYLConstants.CYLTabBarItemImage] as? String)?.let { CYLTabBarConfiguration.drawable(activity, it) },
            (attributes[CYLConstants.CYLTabBarItemSelectedImage] as? String)?.let { CYLTabBarConfiguration.drawable(activity, it) })
        cyl_applyNavigationTitleOfSelectedPage()
        // [EN] As on iOS: object is the plus button's page, or the plus button when it has none. [CN] 与 iOS 相同：object 为 PlusButton 的页面，没有页面时为 PlusButton。
        val plusChild = plus.provider?.plusChildViewController()
        val base = mapOf(CYLConstants.CYLTabBarItemChangedAttributesKey to attributes, CYLConstants.CYLPlusButtonKey to plus)
        val post = { name: String, extra: Map<String, Any?> ->
            cyl_postTabBarItemNotification(name, if (plusChild != null) viewControllers.size else -1, plusChild ?: plus, base + extra)
        }
        if (attributes.containsKey(CYLConstants.CYLTabBarItemTitle) && plus.cyl_title != oldTitle) {
            post(CYLConstants.CYLTabBarItemTitleDidChangeNotification, mapOf(
                CYLConstants.CYLTabBarItemTitle to plus.cyl_title, CYLConstants.CYLTabBarItemOldTitleKey to oldTitle))
        }
        if (attributes.keys.any { it in ICON_ATTRIBUTE_KEYS }) post(CYLConstants.CYLTabBarItemIconDidChangeNotification, emptyMap())
        post(CYLConstants.CYLTabBarItemDidChangeNotification, emptyMap())
    }

    /**
     * [EN] `-replaceViewControllerAtIndex:withViewController:attributes:` (#481). [CN] 替换页面（#481）。
     */
    fun replaceViewControllerAtIndex(index: Int, viewController: Fragment, attributes: Map<String, Any?>?) {
        if (index !in viewControllers.indices) return
        val pages = ArrayList(viewControllers); pages[index] = viewController
        val items = ArrayList(tabBarItemsAttributes); if (attributes != null && index < items.size) items[index] = attributes
        setViewControllers(pages, items)
    }

    /**
     * [EN] `-performWhenTabBarItemsReady:`: runs `block` once the tab buttons are laid out (now when they are), e.g. to
     *      show badges on them.
     * [CN] Tab 按钮布局完成后执行 `block`（已布局时立即执行），例如在按钮上显示角标。
     */
    fun performWhenTabBarItemsReady(block: (CYLTabBarController) -> Unit) {
        // [EN] Only the buttons on the bar: a tab under "More" keeps a GONE button that never gets a width, so with more than five tabs the block
        //      never ran (fixed 2026-12-09). [CN] 只看 TabBar 上的按钮：「更多」中的 Tab 保留一个 GONE 按钮，它永远没有宽度，因此超过五个 Tab 时 block 从不执行（2026-12-09 修复）。
        val ready = { tabBar.isLaidOut && tabBar.tabBarButtonArray.filter { it.visibility != View.GONE }.all { it.width > 0 } }
        if (ready()) return block(this)
        // [EN] Waits for whichever comes first: a global layout, or a layout of the tab bar itself. A view laid out by hand,
        //      outside a layout pass (React Native lays out its native views itself), gets no global layout event, so waiting
        //      for it alone could wait forever. The block runs once.
        // [CN] 等待最先发生的事件：一次全局布局，或 TabBar 自身的一次布局。在布局流程之外手动布局的视图（React Native 自行布局其原生视图）
        //      不会收到全局布局事件，只等待它可能会一直等下去。block 只执行一次。
        val observer = tabBar.viewTreeObserver
        var done = false
        lateinit var globalLayout: android.view.ViewTreeObserver.OnGlobalLayoutListener
        lateinit var layoutChange: View.OnLayoutChangeListener
        val runIfReady = {
            if (!done && ready()) {
                done = true
                if (observer.isAlive) observer.removeOnGlobalLayoutListener(globalLayout)
                tabBar.viewTreeObserver.removeOnGlobalLayoutListener(globalLayout)
                tabBar.removeOnLayoutChangeListener(layoutChange)
                block(this)
            }
        }
        globalLayout = android.view.ViewTreeObserver.OnGlobalLayoutListener { runIfReady() }
        layoutChange = View.OnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> runIfReady() }
        observer.addOnGlobalLayoutListener(globalLayout)
        tabBar.addOnLayoutChangeListener(layoutChange)
    }
    /**
     * [EN] `-reloadBadgesWithBlock:`: `block` sets the badges once the tab buttons are ready. [CN] Tab 按钮就绪后由 `block` 设置角标。
     */
    fun reloadBadgesWithBlock(block: (CYLTabBarController) -> Unit) = performWhenTabBarItemsReady(block)
    fun setViewDidLayoutSubViewsBlock(block: ((CYLTabBarController) -> Unit)?) {
        viewDidLayoutSubviewsBlock = block
        registerLayoutBlockCallback(cylLifecycleCallbacks, false)
    }
    fun setViewDidLayoutSubViewsBlockInvokeOnce(once: Boolean, block: ((CYLTabBarController) -> Unit)?) {
        viewDidLayoutSubviewsBlock = block
        registerLayoutBlockCallback(cylLifecycleCallbacks, once)
        cylLifecycleCallbacks.rearmLifecycleCallback(LAYOUT_BLOCK_KEY)
    }

    // [EN] Replaces the keyed layout callback (the replacement starts armed). [CN] 替换带 key 的布局回调（新回调处于未执行状态）。
    private fun registerLayoutBlockCallback(callbacks: LifecycleRegistry, invokeOnce: Boolean) {
        callbacks.addLifecycleCallback<CYLTabBarController>(LifecycleEvent.viewDidLayoutSubviews, LifecycleTiming.end, invokeOnce, LAYOUT_BLOCK_KEY) { owner, _, _ -> owner.viewDidLayoutSubviewsBlock?.invoke(owner) }
    }
    fun updateImageInsets(insets: CYLEdgeInsets) { imageInsets = insets }
    fun hideTabBarShadowImageView() { tabBar.cyl_shadowColor = null; tabBar.refreshSelection() }
    fun setTintColor(@ColorInt color: Int) { tabBar.selectedTintColor = color; tabBar.refreshSelection() }
    /**
     * [EN] `-unloadViewsOfUnselectedViewControllers` (#426): detaches the tabs that are not selected, which destroys their
     *      views (the page instances are kept); a detached tab creates its view again (`onCreateView`, the iOS
     *      `-viewDidLoad`) when it is selected. Tabs for which `shouldUnloadViewOfViewController` returns false are kept.
     * [CN] 分离未选中的 Tab（#426），销毁其视图（保留页面实例）；被分离的 Tab 在选中时重新创建视图（`onCreateView`，即 iOS 的 `-viewDidLoad`）。
     *      `shouldUnloadViewOfViewController` 返回 false 的 Tab 保留。
     */
    fun unloadViewsOfUnselectedViewControllers() {
        // [EN] A pager (`cyl_setupWithViewPager2`) keeps its own pages. [CN] 翻页控件（`cyl_setupWithViewPager2`）自己管理页面。
        if (fragmentManager.isDestroyed || fragmentManager.isStateSaved || cyl_pagesHost != null) return
        val transaction = fragmentManager.beginTransaction()
        var changed = false
        viewControllers.forEachIndexed { index, page ->
            if (index != selectedIndex && page.isAdded && !page.isDetached && page.view != null && shouldUnloadViewOfViewController(page)) {
                transaction.detach(page)
                changed = true
            }
        }
        if (changed) transaction.commitNowAllowingStateLoss()
    }
    /**
     * [EN] `-shouldUnloadViewOfViewController:`: true, except for the tabs in [cyl_keepsLoadedTabBarItemIdentifiers]; override
     *      to keep other tabs loaded.
     * [CN] 返回 true，[cyl_keepsLoadedTabBarItemIdentifiers] 中的 Tab 除外；可重写以保留其他 Tab。
     */
    open fun shouldUnloadViewOfViewController(viewController: Fragment): Boolean =
        cyl_tabBarItemIdentifiers.getOrNull(viewControllers.indexOf(viewController)) !in cyl_keepsLoadedTabBarItemIdentifiers

    /**
     * [EN] `cyl_keepsLoadedTabBarItemIdentifiers`: the tabs a memory warning never unloads, without a subclass (e.g. from
     *      `CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers`).
     * [CN] 内存警告时不卸载的 Tab，无需子类（例如来自 `CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers`）。
     */
    var cyl_keepsLoadedTabBarItemIdentifiers: List<String> = emptyList()

    /**
     * [EN] A list of strings or a comma-separated string, trimmed; null for anything else. [CN] 字符串列表或逗号分隔的字符串（去除空白）；其他值为 null。
     */
    private fun identifierList(value: Any?): List<String>? = when (value) {
        is String -> value.split(',').map { it.trim() }.filter { it.isNotEmpty() }
        is List<*> -> value.mapNotNull { (it as? String)?.trim()?.takeIf { identifier -> identifier.isNotEmpty() } }
        else -> null
    }

    /**
     * [EN] A memory warning (`onTrimMemory` / `onLowMemory`): unloads when `unloadsUnselectedViewsOnMemoryWarning`. [CN] 内存警告：`unloadsUnselectedViewsOnMemoryWarning` 时卸载。
     */
    internal fun cyl_didReceiveMemoryWarning() {
        // [EN] Through CYLDeallocBlockExecutor, like iOS: the keyed `afterSuper` block `cyl.core.memoryWarning` does the work; a real warning
        //      (`onTrimMemory`, `onLowMemory`) and `cyl_simulateMemoryWarning…` both come here. [CN] 与 iOS 相同，经由 CYLDeallocBlockExecutor：
        //      带 key 的 `afterSuper` block `cyl.core.memoryWarning` 完成工作；真实内存警告与 `cyl_simulateMemoryWarning…` 都经过这里。
        cylLifecycleCallbacks.performLifecycle(LifecycleEvent.didReceiveMemoryWarning, callSuper = {}, body = {})
    }

    private fun registerMemoryWarningCallback(callbacks: LifecycleRegistry) {
        callbacks.addLifecycleCallback<CYLTabBarController>(LifecycleEvent.didReceiveMemoryWarning, key = MEMORY_WARNING_KEY) { owner, _, _ ->
            owner.cyl_restoreTabBarHiddenByScroll()
            if (owner.unloadsUnselectedViewsOnMemoryWarning) owner.unloadViewsOfUnselectedViewControllers()
        }
    }

    private val memoryCallbacks: android.content.ComponentCallbacks2 = object : android.content.ComponentCallbacks2 {
        override fun onTrimMemory(level: Int) {
            @Suppress("DEPRECATION")
            if (level >= android.content.ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW) cyl_didReceiveMemoryWarning()
        }
        override fun onConfigurationChanged(newConfig: android.content.res.Configuration) { /* [EN] Not a memory warning. [CN] 不是内存警告。 */ }
        @Deprecated("Deprecated in Java")
        override fun onLowMemory() = cyl_didReceiveMemoryWarning()
    }.also { callbacks ->
        activity.registerComponentCallbacks(callbacks)
        // [EN] Paired with the registration: the keyed teardown block unregisters it when the activity is destroyed (it was never unregistered before).
        // [CN] 与注册配对：带 key 的销毁块在 Activity 销毁时注销（之前从未注销）。
        cylLifecycleCallbacks.addDeallocCallback<CYLTabBarController>("cyl.core.memoryCallbacks") { owner, _, _ ->
            owner.activity.unregisterComponentCallbacks(callbacks)
        }
    }

    // MARK: - CYLTabBarItemIdentifier 标识

    val cyl_tabBarItemIdentifiers: List<String> get() = tabBarItems.mapIndexed { index, item -> item.cyl_tabBarItemIdentifier ?: cyl_defaultTabBarItemIdentifierForViewController(viewControllers[index]) }
    val cyl_selectedTabBarItemIdentifier: String? get() = cyl_tabBarItemIdentifiers.getOrNull(selectedIndex)
    fun cyl_indexOfTabBarItemIdentifier(identifier: String): Int = cyl_tabBarItemIdentifiers.indexOf(identifier)
    fun cyl_viewControllerWithTabBarItemIdentifier(identifier: String): Fragment? = viewControllers.getOrNull(cyl_indexOfTabBarItemIdentifier(identifier))
    fun cyl_controlWithTabBarItemIdentifier(identifier: String): View? = tabBar.cyl_tabBarButtonWithTabIndex(cyl_indexOfTabBarItemIdentifier(identifier))
    /**
     * [EN] `-cyl_selectTabBarItemWithIdentifier:`: true when the tab exists (the delegate and login are asked, like a tap). [CN] Tab 存在时返回 true（像点击一样询问代理与登录）。
     */
    fun cyl_selectTabBarItemWithIdentifier(identifier: String): Boolean {
        val index = cyl_indexOfTabBarItemIdentifier(identifier)
        val button = tabBar.cyl_tabBarButtonWithTabIndex(index) ?: return false
        cyl_tabButtonTapped(button)
        return true
    }
    fun cyl_defaultTabBarItemIdentifierForViewController(viewController: Fragment): String = cyl_defaultTabBarItemIdentifierForClass(viewController.javaClass)

    // MARK: - CYLLogin (#19) 登录

    /**
     * [EN] Whether the user is logged in: `cyl_loginStateProvider` when set, else the cached value. As iOS (NSUserDefaults), the
     *      cached value is kept across launches, in the app's SharedPreferences.
     * [CN] 用户是否已登录：设置了 `cyl_loginStateProvider` 时用它，否则为缓存值。与 iOS（NSUserDefaults）相同，缓存值保存在 App 的 SharedPreferences 中，重启后保留。
     */
    var cyl_loggedIn: Boolean
        get() = cyl_loginStateProvider?.invoke() ?: loginPreferences().getBoolean(LOGGED_IN_KEY, false)
        set(value) {
            loginPreferences().edit().putBoolean(LOGGED_IN_KEY, value).apply()
            // [EN] As iOS: logging out while a tab that needs login is selected selects the first tab that does not.
            // [CN] 与 iOS 相同：选中需要登录的 Tab 时退出登录，会选中第一个不需要登录的 Tab。
            if (!value) leaveTabRequiringLoginIfNeeded()
            // [EN] As iOS (`CYLTabBarLoginStateDidChangeNotification`): posted for every set, after the tab was left. [CN] 与 iOS 相同：每次设置都发送，在离开 Tab 之后。
            CYLNotificationCenter.post(CYLConstants.CYLTabBarLoginStateDidChangeNotification, this)
        }
    private fun leaveTabRequiringLoginIfNeeded() {
        fun requiresLogin(page: Fragment) = delegate?.tabBarController_requiresLoginToSelectViewController(this, page) ?: cyl_isLoginRequiredForViewController(page)
        val selected = viewControllers.getOrNull(selectedIndex) ?: return
        if (!requiresLogin(selected)) return
        viewControllers.indexOfFirst { !requiresLogin(it) }.takeIf { it >= 0 }?.let { selectedIndex = it }
    }
    private fun loginPreferences() = activity.getSharedPreferences(LOGIN_PREFERENCES, android.content.Context.MODE_PRIVATE)
    /**
     * [EN] `cyl_loginStateProvider`: your app's own login state. [CN] App 自己的登录状态。
     */
    var cyl_loginStateProvider: (() -> Boolean)? = null
    /**
     * [EN] `cyl_loginHandler`: shows the login screen, then calls the completion with the result (`cyl_presentLoginBlock`). [CN] 展示登录界面，然后用结果调用 completion（即 `cyl_presentLoginBlock`）。
     */
    var cyl_loginHandler: ((CYLTabBarController, Fragment, CYLTabBarLoginCompletion) -> Unit)?
        get() = cyl_presentLoginBlock
        set(value) { cyl_presentLoginBlock = value }
    var cyl_loginRequiredTabBarItemIdentifiers: List<String> = emptyList()
    var cyl_loginRequiredBlock: ((CYLTabBarController, Fragment) -> Boolean)? = null
    var cyl_presentLoginBlock: ((CYLTabBarController, Fragment, CYLTabBarLoginCompletion) -> Unit)? = null

    fun cyl_isLoginRequiredForViewController(viewController: Fragment): Boolean {
        cyl_loginRequiredBlock?.let { return it(this, viewController) }
        val index = viewControllers.indexOf(viewController)
        val identifier = cyl_tabBarItemIdentifiers.getOrNull(index) ?: return false
        return identifier in cyl_loginRequiredTabBarItemIdentifiers
    }

    /**
     * [EN] `-cyl_interceptLoginIfNeededForViewController:`: true when the selection was intercepted (login is presented; `completion` continues it). [CN] 被拦截时返回 true（展示登录；`completion` 继续选中）。
     */
    fun cyl_interceptLoginIfNeededForViewController(viewController: Fragment, completion: (Boolean) -> Unit = {}): Boolean {
        if (cyl_loggedIn) return false
        val required = delegate?.tabBarController_requiresLoginToSelectViewController(this, viewController) ?: cyl_isLoginRequiredForViewController(viewController)
        if (!required) return false
        val finish: (Boolean) -> Unit = { loggedIn -> if (loggedIn) cyl_loggedIn = true; completion(loggedIn) }
        cyl_presentLoginBlock?.let { it(this, viewController, finish); return true }
        delegate?.tabBarController_presentLoginForViewController(this, viewController, finish)
        return true
    }

    // MARK: - CYLTabBarItemGesture (#535) 手势

    var cyl_tabBarItemGestureHandler: CYLTabBarItemGestureHandler? = null
    var cyl_tabBarItemDoubleTapInterval: Double = 0.3
        set(value) { field = value; tabBar.tabBarButtonArray.forEach { it.doubleTapInterval = value } }
    var cyl_tabBarItemLongPressDuration: Double = 0.5
        set(value) { field = value; tabBar.tabBarButtonArray.forEach { it.longPressDuration = value } }

    // MARK: - CYLSelectedIndexIgnoringPlusButton (#515)

    val cyl_viewControllersIgnoringPlusButton: List<Fragment> get() = viewControllers
    var cyl_selectedIndexIgnoringPlusButton: Int
        get() = selectedIndex
        set(value) { selectedIndex = value }
    fun cyl_selectedIndexForIndexIgnoringPlusButton(index: Int): Int = index

    // MARK: - CYLTabBarItemStyle (#773)

    var cyl_tabBarItemTitleFont: CYLFont? = null
        set(value) { field = value; tabBar.refreshSelection() }
    var cyl_tabBarItemSelectedTitleFont: CYLFont? = null
        set(value) { field = value; tabBar.refreshSelection() }
    @ColorInt var cyl_tabBarItemTitleColor: Int? = null
        set(value) { field = value; tabBar.refreshSelection() }
    @ColorInt var cyl_tabBarItemSelectedTitleColor: Int? = null
        set(value) { field = value; tabBar.refreshSelection() }
    @ColorInt var cyl_tabBarItemImageColor: Int? = null
        set(value) { field = value; tabBar.refreshSelection() }
    @ColorInt var cyl_tabBarItemSelectedImageColor: Int? = null
        set(value) { field = value; tabBar.refreshSelection() }
    @ColorInt var cyl_tabBarBackgroundColor: Int? = null
        set(value) { field = value; tabBar.styleRenderer.applyBackgroundColor(tabBar, value) }
    @ColorInt var cyl_tabBarShadowColor: Int? = 0x33000000
        set(value) { field = value; tabBar.cyl_shadowColor = value; tabBar.refreshSelection() }
    var cyl_fixesOpaqueTabBarSafeAreaInsets: Boolean = true

    // MARK: - CYLReselect / CYLSelectedTabBadge / CYLCustomTabAction

    var cyl_reselectBehavior: CYLEnums.CYLTabBarReselectBehavior = CYLEnums.CYLTabBarReselectBehavior.None
    /**
     * [EN] What a reselect does: pop the page's back stack and / or scroll its scrolling view to the top. [CN] 重复点击：弹出返回栈 / 滚动到顶部。
     */
    private fun cyl_performReselectBehavior(page: Fragment) {
        val behavior = cyl_reselectBehavior
        if (behavior == CYLEnums.CYLTabBarReselectBehavior.PopToRoot || behavior == CYLEnums.CYLTabBarReselectBehavior.PopToRootThenScrollToTop) {
            page.childFragmentManager.popBackStack(null, FragmentManager.POP_BACK_STACK_INCLUSIVE)
        }
        if (behavior == CYLEnums.CYLTabBarReselectBehavior.ScrollToTop || behavior == CYLEnums.CYLTabBarReselectBehavior.PopToRootThenScrollToTop) {
            findScrollingView(page.view)?.let { scrolling -> if (scrolling is androidx.core.view.ScrollingView) (scrolling as View).scrollTo(0, 0) else scrolling.scrollTo(0, 0) }
        }
    }
    private fun findScrollingView(view: View?): View? {
        if (view == null) return null
        if (view is androidx.core.view.ScrollingView || view is android.widget.ScrollView || view is android.widget.AbsListView) return view
        if (view is ViewGroup) for (i in 0 until view.childCount) findScrollingView(view.getChildAt(i))?.let { return it }
        return null
    }

    var cyl_hidesBadgeOfSelectedTab: Boolean = false
        set(value) { field = value; showSelectedPage() }

    var cyl_customActionTabBarItemIdentifiers: List<String> = emptyList()
    var cyl_customActionBlock: ((CYLTabBarController, Fragment) -> Unit)? = null
    var cyl_customActionShouldPerformBlock: ((CYLTabBarController, Fragment) -> Boolean)? = null
    /**
     * [EN] `cyl_shouldPerformCustomTabActionHandler`: whether a tab runs an action instead of being selected. [CN] Tab 是否执行动作而不是被选中。
     */
    var cyl_shouldPerformCustomTabActionHandler: ((CYLTabBarController, Fragment) -> Boolean)?
        get() = cyl_customActionShouldPerformBlock
        set(value) { cyl_customActionShouldPerformBlock = value }
    /**
     * [EN] `cyl_customTabActionHandler`: the action of such a tab. [CN] 这类 Tab 的动作。
     */
    var cyl_customTabActionHandler: ((CYLTabBarController, Fragment) -> Unit)?
        get() = cyl_customActionBlock
        set(value) { cyl_customActionBlock = value }
    fun cyl_isCustomActionTabViewController(viewController: Fragment): Boolean {
        cyl_customActionShouldPerformBlock?.let { return it(this, viewController) }
        val identifier = cyl_tabBarItemIdentifiers.getOrNull(viewControllers.indexOf(viewController)) ?: return false
        return identifier in cyl_customActionTabBarItemIdentifiers
    }
    fun cyl_performCustomTabActionIfNeededForViewController(viewController: Fragment): Boolean {
        if (!cyl_isCustomActionTabViewController(viewController)) return false
        cyl_customActionBlock?.invoke(this, viewController) ?: delegate?.tabBarController_performCustomActionForViewController(this, viewController)
        return true
    }

    // MARK: - CYLInteraction (#535) 交互

    /**
     * [EN] The built-in tap animation; `cyl_defaultTabButtonAnimation` and the page's `cyl_tabButtonAnimation` take precedence. [CN] 内置点击动画；`cyl_defaultTabButtonAnimation` 与页面的 `cyl_tabButtonAnimation` 优先。
     */
    var cyl_tabButtonTapAnimationType: CYLEnums.CYLTabButtonTapAnimationType = CYLEnums.CYLTabButtonTapAnimationType.None
        set(value) { field = value; animationForTapAnimationType = CYLTabButtonAnimationForType(value) }
    private var animationForTapAnimationType: CYLTabButtonAnimation? = null
    /**
     * [EN] `cyl_defaultTabButtonAnimation`: an animation object for every tab button and the plus button. [CN] 所有 Tab 按钮与 PlusButton 的动画对象。
     */
    var cyl_defaultTabButtonAnimation: CYLTabButtonAnimation? = null
    var cyl_tabButtonTapSoundEnabled: Boolean = false
    /**
     * [EN] `cyl_tabButtonTapSoundURL`: the sound of a tap (a file, `content:`, `android.resource:` or asset URI); null, or a
     *      sound that cannot be played: the system click. The player is created once and released when it changes.
     * [CN] 点击音效（文件、`content:`、`android.resource:` 或 asset URI）；null 或无法播放时使用系统点击声。播放器只创建一次，更换时释放。
     */
    var cyl_tabButtonTapSoundURL: android.net.Uri? = null
        set(value) {
            field = value
            tapSoundPlayer?.release()
            tapSoundPlayer = value?.let { uri -> try { android.media.MediaPlayer.create(activity, uri) } catch (error: RuntimeException) { null } }
        }
    private var tapSoundPlayer: android.media.MediaPlayer? = null
    var cyl_tabButtonHapticFeedbackEnabled: Boolean = false
    var cyl_tabButtonHapticFeedbackStyle: CYLEnums.CYLImpactFeedbackStyle = CYLEnums.CYLImpactFeedbackStyle.Light
    var cyl_didLongPressControlBlock: CYLTabBarControllerDidLongPressControlBlock? = null
    var cyl_tabButtonLongPressMinimumDuration: Double
        get() = cyl_tabBarItemLongPressDuration
        set(value) { cyl_tabBarItemLongPressDuration = value }
    var cyl_swipeToSwitchTabEnabled: Boolean = false

    private fun iconViewOf(control: View): View = when (control) {
        is CYLTabBarItemButton -> control.iconView
        is CYLPlusButton -> control.imageView
        else -> control
    }

    private fun titleLabelOf(control: View): android.widget.TextView? = when (control) {
        is CYLTabBarItemButton -> control.titleLabel.takeIf { it.text.isNotEmpty() }
        is CYLPlusButton -> control.titleLabel.takeIf { it.text.isNotEmpty() }
        else -> null
    }

    /**
     * [EN] The page index of a tab button, or of the plus button when it has a child page; -1 otherwise. [CN] Tab 按钮的页面下标，或有子页面的 PlusButton；否则为 -1。
     */
    private fun viewControllerIndexForTabControl(control: View?): Int = when (control) {
        is CYLTabBarItemButton -> control.index.takeIf { it in viewControllers.indices } ?: -1
        is CYLPlusButton -> if (control.provider?.plusChildViewController() != null) viewControllers.size else -1
        else -> -1
    }

    /**
     * [EN] The animation of `control`: its page's `cyl_tabButtonAnimation`, else `cyl_defaultTabButtonAnimation`, else the type's. [CN] `control` 的动画：页面的 `cyl_tabButtonAnimation`，否则 `cyl_defaultTabButtonAnimation`，否则类型对应的动画。
     */
    private fun animationForTabControl(control: View): CYLTabButtonAnimation? {
        val page = when (control) {
            is CYLTabBarItemButton -> viewControllers.getOrNull(control.index)
            is CYLPlusButton -> control.provider?.plusChildViewController()
            else -> null
        }
        return page?.cyl_tabButtonAnimation ?: cyl_defaultTabButtonAnimation ?: animationForTapAnimationType
    }

    private var previousAnimatedControl: java.lang.ref.WeakReference<View>? = null
    private val lastSelectAnimations = java.util.WeakHashMap<View, CYLTabButtonAnimation>()

    /**
     * [EN] When `control`'s last select animation is not `animation`, lets it undo what it left on the button. [CN] `control` 上次的选中动画不是 `animation` 时，让它撤销留在按钮上的状态。
     */
    private fun resetAnimationIfReplaced(control: View, animation: CYLTabButtonAnimation?) {
        val last = lastSelectAnimations[control] ?: return
        if (last === animation) return
        if (last.cyl_respondsToSelector("cyl_resetTabButton")) last.cyl_resetTabButton(control, iconViewOf(control), titleLabelOf(control))
        lastSelectAnimations.remove(control)
    }

    /**
     * [EN] `-cyl_playTabButtonAnimationForControl:`: the button selected before plays its deselect animation, then this one
     *      plays its select animation (or its reselect animation on a tap of the selected tab), as on iOS.
     * [CN] 之前选中的按钮播放取消选中动画，然后本按钮播放选中动画（再次点击已选中的 Tab 时播放重选动画），与 iOS 一致。
     */
    fun cyl_playTabButtonAnimationForControl(control: View) {
        cyl_playAnimatedImagesOfTabButton(control)
        val previous = previousAnimatedControl?.get()
        if (previous != null && previous !== control) resetAnimationIfReplaced(previous, animationForTabControl(previous))
        val index = viewControllerIndexForTabControl(control)
        val previousIndex = viewControllerIndexForTabControl(previous)
        val hasIndexes = index >= 0 && previousIndex >= 0
        if (previous != null && previous !== control) playDeselectAnimation(previous, if (hasIndexes) previousIndex < index else null)
        // [EN] A plus button without a child page selects nothing: it is not recorded. [CN] 没有子页面的 PlusButton 不选中任何页面：不记录。
        if (!(control is CYLPlusButton && index < 0)) previousAnimatedControl = java.lang.ref.WeakReference(control)
        val animation = animationForTabControl(control)
        resetAnimationIfReplaced(control, animation)
        animation ?: return
        lastSelectAnimations[control] = animation
        val isReselect = previous === control && index >= 0 && (index == selectedIndex || control is CYLPlusButton)
        if (isReselect && animation.cyl_implements(CYLTabButtonAnimationStep.Reselect)) {
            animation.cyl_play(CYLTabButtonAnimationStep.Reselect, control, iconViewOf(control), titleLabelOf(control))
            return
        }
        if (hasIndexes && animation.cyl_respondsToSelector("cyl_setFromLeft")) animation.cyl_setFromLeft(previousIndex < index)
        animation.cyl_play(CYLTabButtonAnimationStep.Select, control, iconViewOf(control), titleLabelOf(control))
    }

    /**
     * [EN] The deselect step of the previous tab; `toRight` when both tabs have an index. [CN] 上一个 Tab 的取消选中动画；两个 Tab 都有下标时传入 `toRight`。
     */
    private fun playDeselectAnimation(previous: View, toRight: Boolean?) {
        val animation = animationForTabControl(previous) ?: return
        if (!animation.cyl_implements(CYLTabButtonAnimationStep.Deselect)) return
        if (toRight != null && animation.cyl_respondsToSelector("cyl_setToRight")) animation.cyl_setToRight(toRight)
        animation.cyl_play(CYLTabButtonAnimationStep.Deselect, previous, iconViewOf(previous), titleLabelOf(previous))
    }

    private var highlightedControl: java.lang.ref.WeakReference<View>? = null

    /**
     * [EN] Plays the highlight (finger down) or dehighlight (finger up) animation; one button is highlighted at a time. [CN] 播放按下或抬起动画；同一时间只有一个按钮处于按下状态。
     */
    internal fun cyl_setTabButtonHighlighted(highlighted: Boolean, control: View?) {
        val current = highlightedControl?.get()
        var target = control
        if (highlighted) {
            if (target == null || target === current) return
            if (current != null) cyl_setTabButtonHighlighted(false, current)
        } else {
            target = target ?: current
            if (target == null || target !== current) return
        }
        highlightedControl = if (highlighted) java.lang.ref.WeakReference(target) else null
        val animation = animationForTabControl(target)
        val step = if (highlighted) CYLTabButtonAnimationStep.Highlight else CYLTabButtonAnimationStep.Dehighlight
        if (animation.cyl_implements(step)) animation!!.cyl_play(step, target, iconViewOf(target), titleLabelOf(target))
    }

    internal fun cyl_tabButtonTouchDown(control: View) = cyl_setTabButtonHighlighted(true, control)
    internal fun cyl_tabButtonTouchUp(control: View) = cyl_setTabButtonHighlighted(false, control)

    /**
     * [EN] An item's `badgeValue` got a new value: plays its badge-changed animation on the next frame. [CN] item 的 `badgeValue` 有了新值：在下一帧播放角标变化动画。
     */
    internal fun cyl_tabBarItemBadgeValueDidChange(item: CYLTabBarItem) {
        val control = item.cyl_visiableTabButton ?: return
        val animation = animationForTabControl(control)
        if (!animation.cyl_implements(CYLTabButtonAnimationStep.BadgeChanged)) return
        control.post { animation!!.cyl_play(CYLTabButtonAnimationStep.BadgeChanged, control, control.iconView, null, control.cylBadge) }
    }

    /**
     * [EN] `-cyl_playTabButtonTapFeedback`: the tap sound (`cyl_tabButtonTapSoundURL`, else the click) and the haptic. [CN] 点击音效（`cyl_tabButtonTapSoundURL`，否则系统点击声）与触感。
     */
    fun cyl_playTabButtonTapFeedback() {
        if (cyl_tabButtonTapSoundEnabled) {
            val player = tapSoundPlayer
            if (player != null) { player.seekTo(0); player.start() } else tabBar.playSoundEffect(SoundEffectConstants.CLICK)
        }
        if (cyl_tabButtonHapticFeedbackEnabled) tabBar.performHapticFeedback(if (cyl_tabButtonHapticFeedbackStyle == CYLEnums.CYLImpactFeedbackStyle.Light) HapticFeedbackConstants.KEYBOARD_TAP else HapticFeedbackConstants.LONG_PRESS)
    }

    /**
     * [EN] `-cyl_switchToAdjacentTabWithStep:animated:`: true when a tab was selected. [CN] 切换到相邻 Tab；选中了则返回 true。
     */
    fun cyl_switchToAdjacentTabWithStep(step: Int, animated: Boolean): Boolean {
        val target = selectedIndex + step
        if (target !in viewControllers.indices) return false
        val button = tabBar.cyl_tabBarButtonWithTabIndex(target) ?: return false
        cyl_tabButtonTapped(button)
        return true
    }

    // MARK: - CYLTabBarMinimize (#13) 滚动隐藏

    var cyl_tabBarMinimizeBehavior: CYLEnums.CYLTabBarMinimizeBehavior = CYLEnums.CYLTabBarMinimizeBehavior.Automatic
    /**
     * [EN] `cyl_hidesTabBarOnScroll`: the selected page's scrolling view is observed automatically, as on iOS. [CN] 自动观察选中页面的滚动视图，与 iOS 一致。
     */
    var cyl_hidesTabBarOnScroll: Boolean = false
        set(value) { field = value; if (value) cyl_trackSelectedPageScrollView() else cyl_restoreTabBarHiddenByScroll() }
    var cyl_isTabBarHiddenByScroll: Boolean = false
        private set
    private var lastScrollY = 0
    /**
     * [EN] Attach the page's scrolling view: the tab bar hides on scroll down and shows on scroll up (iOS observes it automatically). [CN] 关联页面的滚动视图：下滑隐藏、上滑显示（iOS 自动观察）。
     */
    fun cyl_trackScrollView(scrollView: View) {
        scrollView.setOnScrollChangeListener { _, _, scrollY, _, oldScrollY -> cyl_scrollDidChange(scrollY - oldScrollY) }
    }
    fun cyl_scrollDidChange(delta: Int) {
        if (!cyl_hidesTabBarOnScroll || cyl_tabBarMinimizeBehavior == CYLEnums.CYLTabBarMinimizeBehavior.Never) return
        // [EN] With the keyboard up the bar stays (iOS does not hide it while typing). [CN] 键盘弹出时 TabBar 保持显示（iOS 输入时不隐藏）。
        if (isKeyboardVisible()) return
        // [EN] During the app's own hide animation the bar is still VISIBLE. [CN] App 自己的隐藏动画期间 TabBar 仍为 VISIBLE。
        if (isHiddenByApp) return
        val down = delta > 0
        val hide = when (cyl_tabBarMinimizeBehavior) { CYLEnums.CYLTabBarMinimizeBehavior.OnScrollUp -> !down; else -> down }
        // [EN] The app hid the bar itself: scrolling does not show it. [CN] App 自己隐藏了 TabBar：滚动不会显示它。
        if (!cyl_isTabBarHiddenByScroll && tabBar.visibility != View.VISIBLE) return
        if (hide != cyl_isTabBarHiddenByScroll && kotlin.math.abs(delta) > 4) {
            cyl_isTabBarHiddenByScroll = hide
            applyTabBarHidden(hide, true)
        }
    }

    /**
     * [EN] Shows a bar hidden by scrolling, as iOS does after an interruption (issue #13): another tab, a push or pop, a
     *      dialog or another window taking the focus, the activity pausing, the keyboard, a memory warning, scroll hiding
     *      turned off. A bar the app hid itself stays hidden.
     * [CN] 恢复滚动隐藏的 TabBar，与 iOS 在意外情况之后的行为一致（issue #13）：切换 Tab、push 或 pop、弹窗或其他窗口获得焦点、Activity 暂停、
     *      键盘弹出、内存警告、关闭滚动隐藏。App 自己隐藏的 TabBar 保持隐藏。
     */
    internal fun cyl_restoreTabBarHiddenByScroll() {
        if (!cyl_isTabBarHiddenByScroll) return
        cyl_isTabBarHiddenByScroll = false
        applyTabBarHidden(false, true)
    }

    private fun isKeyboardVisible(): Boolean =
        androidx.core.view.ViewCompat.getRootWindowInsets(view)?.isVisible(androidx.core.view.WindowInsetsCompat.Type.ime()) == true

    private val windowFocusListener = android.view.ViewTreeObserver.OnWindowFocusChangeListener { hasFocus -> if (!hasFocus) cyl_restoreTabBarHiddenByScroll() }
    private val keyboardListener = android.view.ViewTreeObserver.OnGlobalLayoutListener { if (isKeyboardVisible()) cyl_restoreTabBarHiddenByScroll() }
    fun cyl_simulateHideOnScrollForTesting() = cyl_scrollDidChange(20)

    /**
     * [EN] Finds the selected page's first scrolling view, after its layout, and tracks it. [CN] 在选中页面布局后找到其第一个滚动视图并观察它。
     */
    private fun cyl_trackSelectedPageScrollView() {
        if (!cyl_hidesTabBarOnScroll) return
        val root = selectedViewController?.view ?: return
        root.post { findScrollingView(root)?.let { cyl_trackScrollView(it) } }
    }

    // MARK: - CYLTheme (#216) 主题

    var cyl_themeManager: CYLThemeManager = CYLThemeManager.defaultManager
        // [EN] The default manager is always observed (its tab bar skins reach every bar, as on iOS). [CN] 默认管理器始终保持监听（与 iOS 一致，其 TabBar 皮肤对所有 TabBar 生效）。
        set(value) {
            if (field !== CYLThemeManager.defaultManager) field.removeListener(themeListener)
            field = value
            value.addListener(themeListener)
            cyl_applyTabBarTheme(value.currentTheme)
        }
    private var originalAttributes: List<Map<String, Any?>>? = null
    /** [EN] Undoes what the current skin wrote to the bar. [CN] 撤销当前皮肤写入 TabBar 的值。 */
    private val themeRestores = ArrayList<() -> Unit>()
    /**
     * [EN] The interface style the applied skin asks for (`CYLTabBarUserInterfaceStyle`). Like iOS (`applyThemeInterfaceStyle`: on Liquid Glass
     *      outside FlatDesign a skin's style has no effect and the system's decides), it is not used while `tabBarStyleType` is LiquidGlass; the classic bar and FlatDesign use it.
     * [CN] 当前皮肤要求的界面样式（`CYLTabBarUserInterfaceStyle`）。与 iOS（`applyThemeInterfaceStyle`：非扁平样式的液态玻璃上皮肤的样式不生效，
     *      由系统决定）相同，`tabBarStyleType` 为液态玻璃时不使用；经典样式与扁平样式使用它。
     */
    private var themeRequestedStyle = android.content.res.Configuration.UI_MODE_NIGHT_UNDEFINED

    private fun cylEffectiveThemeStyle(): Int =
        if (tabBarStyleType != CYLEnums.CYLTabBarStyleType.LiquidGlass) themeRequestedStyle else android.content.res.Configuration.UI_MODE_NIGHT_UNDEFINED

    /** [EN] Applies the skin's style again after the bar style changed. [CN] 样式类型改变后重新应用皮肤的界面样式。 */
    private fun cylSyncThemeInterfaceStyle() {
        val style = cylEffectiveThemeStyle()
        if (style == tabBar.cyl_userInterfaceStyle) return
        tabBar.cyl_setUserInterfaceStyle(style)
        if (viewControllers.isNotEmpty()) setViewControllers(viewControllers, tabBarItemsAttributes)
        tabBar.cyl_refreshForStyle()
    }

    /** [EN] Writes a skin's value and remembers the replaced one; the restore leaves a value the app changed since. [CN] 写入皮肤的值并记住被替换的值；若 App 之后改过该值，恢复时保持不变。 */
    private fun <T> setByTheme(value: T, get: () -> T, set: (T) -> Unit) {
        val replaced = get()
        set(value)
        themeRestores += { if (get() == value) set(replaced) }
    }
    private val themeListener = CYLThemeManager.Listener { manager, _, theme ->
        // [EN] As iOS: the bar's manager (`cyl_themeManager`) drives the tab bar; another manager only with a tab bar theme. [CN] 与 iOS 一致：TabBar 的管理器（`cyl_themeManager`）决定 TabBar；其他管理器仅在主题为 TabBar 主题时生效。
        if (manager === cyl_themeManager || theme is CYLTabBarTheme) cyl_applyTabBarTheme(theme)
    }
    private var launchThemeApplied = false

    init {
        CYLThemeManager.defaultManager.addListener(themeListener)
    }

    private fun cyl_applyLaunchTabBarThemeIfNeeded() {
        if (launchThemeApplied) return
        launchThemeApplied = true
        cyl_themeManager.currentTheme?.let { cyl_applyTabBarTheme(it) }
    }

    /**
     * [EN] `-cyl_applyTabBarTheme:`: a `CYLTabBarTheme` (null restores the launch attributes). [CN] 应用主题（null 恢复启动时的属性）。
     */
    fun cyl_applyTabBarTheme(theme: Any?) {
        if (originalAttributes == null) originalAttributes = tabBarItemsAttributes
        val previous = tabBarItemsAttributes
        val tabBarTheme = theme as? CYLTabBarTheme
        // [EN] A new skin starts from what was there before the previous one: what it does not set must not keep the old skin's value. [CN] 新皮肤从上一套皮肤之前的状态开始：它未设置的值不能保留旧皮肤的值。
        themeRestores.forEach { it() }
        themeRestores.clear()
        // [EN] The skin's interface style styles the bar and its views only, never what follows the system (`identifierForTrait`). It is set before the items are made, which pick their dark images with it.
        // [CN] 皮肤的界面样式只作用于 TabBar 及其视图，从不影响跟随系统的部分（`identifierForTrait`）。在创建 item 之前设置，item 据此选择深色图片。
        themeRequestedStyle = tabBarTheme?.cyl_userInterfaceStyleForTabBarController(this) ?: android.content.res.Configuration.UI_MODE_NIGHT_UNDEFINED
        val style = cylEffectiveThemeStyle()
        val styleChanged = style != tabBar.cyl_userInterfaceStyle
        if (styleChanged) tabBar.cyl_setUserInterfaceStyle(style)
        if (tabBarTheme == null) {
            originalAttributes?.let { setViewControllers(viewControllers, it) }
            if (styleChanged) tabBar.cyl_refreshForStyle()
            cyl_setThemeBadgeStyle(emptyMap())
            cyl_postThemeDidApply(previous, null)
            return
        }
        val themedAttributes = tabBarTheme.cyl_tabBarItemsAttributesForTabBarController(this)
        if (themedAttributes != null) {
            val merged = (originalAttributes ?: tabBarItemsAttributes).mapIndexed { index, original -> original + (themedAttributes.getOrNull(index) ?: emptyMap()) }
            setViewControllers(viewControllers, merged)
        } else if (styleChanged) {
            setViewControllers(viewControllers, tabBarItemsAttributes)
        }
        tabBarTheme.cyl_plusButtonAttributesForTabBarController(this)?.let { updatePlusButtonWithAttributes(it) }
        tabBarTheme.cyl_tabBarAppearanceForTabBarController(this)?.let { appearance ->
            appearance.backgroundColor?.let { setByTheme(it, { cyl_tabBarBackgroundColor }) { value -> cyl_tabBarBackgroundColor = value } }
            appearance.shadowColor?.let { setByTheme(it, { cyl_tabBarShadowColor }) { value -> cyl_tabBarShadowColor = value } }
            appearance.titleColor?.let { setByTheme(it, { cyl_tabBarItemTitleColor }) { value -> cyl_tabBarItemTitleColor = value } }
            appearance.selectedTitleColor?.let { setByTheme(it, { cyl_tabBarItemSelectedTitleColor }) { value -> cyl_tabBarItemSelectedTitleColor = value } }
            appearance.iconColor?.let { setByTheme(it, { cyl_tabBarItemImageColor }) { value -> cyl_tabBarItemImageColor = value } }
            appearance.selectedIconColor?.let { setByTheme(it, { cyl_tabBarItemSelectedImageColor }) { value -> cyl_tabBarItemSelectedImageColor = value } }
            // [EN] The bar's images and item layout go to the bar's appearance, which the classic and FlatDesign styles draw. [CN] TabBar 的图片与 Item 布局写入 TabBar 的外观，由经典与扁平样式绘制。
            if (appearance.backgroundImage != null || appearance.shadowImage != null || appearance.stackedItemPositioningCentered) {
                val current = tabBar.standardAppearance ?: CYLTabBarAppearance()
                val themed = current.copy(
                    backgroundImage = appearance.backgroundImage ?: current.backgroundImage,
                    shadowImage = appearance.shadowImage ?: current.shadowImage,
                    stackedItemPositioningCentered = appearance.stackedItemPositioningCentered || current.stackedItemPositioningCentered,
                    stackedItemWidth = if (appearance.stackedItemPositioningCentered) appearance.stackedItemWidth else current.stackedItemWidth,
                    stackedItemSpacing = if (appearance.stackedItemPositioningCentered) appearance.stackedItemSpacing else current.stackedItemSpacing,
                )
                setByTheme(themed, { tabBar.standardAppearance }) { value -> tabBar.standardAppearance = value }
            }
        }
        if (styleChanged) tabBar.cyl_refreshForStyle()
        tabBarTheme.cyl_customizeTabBarController(this)
        cyl_setThemeBadgeStyle(CYLConfigurationBadges.themeStyle { name -> (tabBarTheme as? CYLThemeValueProviding)?.cyl_themeValueForName(name, activity) })
        cyl_postThemeDidApply(previous, tabBarTheme)
    }

    /** [EN] A new skin's badge look; a key the old skin set and the new one does not goes back to its default. [CN] 新皮肤的角标外观；旧皮肤设置而新皮肤没有的键恢复默认值。 */
    private fun cyl_setThemeBadgeStyle(style: Map<String, Any?>) {
        val previous = cyl_themeBadgeStyle.keys
        cyl_themeBadgeStyle = style
        cyl_applyBadgeLook(previous)
    }

    /**
     * [EN] The per-tab notifications of the tabs a skin changed, then `CYLTabBarControllerThemeDidApplyNotification` about every
     *      tab (a skin applies to all of them), with their indexes and identifiers, as on iOS.
     * [CN] 先为皮肤改变的每个 Tab 发送各自的通知，再发送关于所有 Tab（皮肤作用于全部 Tab）的 `CYLTabBarControllerThemeDidApplyNotification`，附上其下标与标识，
     *      与 iOS 相同。
     */
    private fun cyl_postThemeDidApply(previous: List<Map<String, Any?>>, theme: CYLTabBarTheme?) {
        cyl_postTabBarItemChanges(previous, tabBarItemsAttributes)
        if (viewControllers.isEmpty()) return
        CYLNotificationCenter.post(CYLConstants.CYLTabBarControllerThemeDidApplyNotification, this, mapOf(
            CYLConstants.CYLTabBarControllerKey to this,
            CYLConstants.CYLTabBarThemeKey to theme,
            CYLConstants.CYLTabBarItemIndexesKey to viewControllers.indices.toList(),
            CYLConstants.CYLTabBarItemIdentifiersKey to tabBarItems.mapNotNull { it.cyl_tabBarItemIdentifier }))
    }

    // MARK: - Asynchronous pages 异步页面

    val cyl_pendingPages: List<Fragment> get() = viewControllers.filter { it.cyl_isPendingPage }

    private fun cyl_adoptPendingPages() {
        for (page in viewControllers) {
            if (page.cyl_isPendingPage) {
                page.cyl_pageLoadHandler = { placeholder -> cyl_placeholderDidFinishLoading(placeholder) }
            } else if (page.cyl_loadedPage != null || page.cyl_pageLoadFailed) {
                Handler(Looper.getMainLooper()).post { cyl_placeholderDidFinishLoading(page) }
            }
        }
    }

    private fun cyl_placeholderDidFinishLoading(placeholder: Fragment) {
        val index = viewControllers.indexOf(placeholder)
        if (index < 0) return
        placeholder.cyl_pageLoadHandler = null
        val page = placeholder.cyl_loadedPage
        val attributes = tabBarItemsAttributes.getOrNull(index) ?: emptyMap()
        val pages = ArrayList(viewControllers)
        val items = ArrayList(tabBarItemsAttributes)
        val problem = when {
            page == null -> "the asynchronous page factory delivered null"
            page.isAdded && page !in viewControllers -> "the delivered page already belongs to another container"
            page in viewControllers -> "the delivered page is already the page of another tab"
            else -> null
        }
        val wasSelected = selectedIndex == index
        if (problem != null) {
            pages.removeAt(index)
            if (index < items.size) items.removeAt(index)
            cyl_skippedTabs = cyl_skippedTabs + CYLTabBarSkippedTab(CYLTabBarPageSkipReason.PROVIDER_FAILED, CYLTabBarPageRegistry.pageIdentifierOfTab(attributes), com.cyl.tabbar.pages.TabItem(attributes), problem)
            Log.w(TAG, "the tab is removed: $problem")
        } else {
            pages[index] = page!!
        }
        setViewControllers(pages, items)
        if (wasSelected && pages.isNotEmpty()) selectedIndex = minOf(index, pages.size - 1)
        delegate?.cyl_tabBarController_didLoadPage(this, if (problem == null) page else null, placeholder, index)
    }

    // MARK: - CYLActiveTabBarController

    val cyl_isActive: Boolean get() = active[this] != null

    companion object {
        private const val TAG = "CYLTabBarController"
        /** [EN] The fragment tags of the controllers not destroyed yet, and the form of a page's tag. [CN] 尚未销毁的控制器的 Fragment 标签，以及页面标签的格式。 */
        private val liveFragmentTags = java.util.Collections.synchronizedSet(HashSet<String>())
        private val restoredPageTag = Regex("""(CYLTabBarController--?[0-9]+)-([0-9]+|plus|more)""")
        private val active = WeakHashMap<CYLTabBarController, Long>()
        private var created = 0L

        private fun registerActive(controller: CYLTabBarController) { synchronized(active) { active[controller] = ++created } }

        /**
         * [EN] `+cyl_activeTabBarController`: the most recently created live controller. [CN] 最近创建且仍存活的控制器。
         */
        /**
         * [EN] The queue that downloads and decodes the tab icons of every tab bar controller. [CN] 为所有 TabBarController 下载并解码 Tab 图标的队列。
         */
        private val iconLoader = java.util.concurrent.Executors.newSingleThreadExecutor()
        /**
         * [EN] The key of the layout block in CYLDeallocBlockExecutor; `cyl.core.` keys belong to the core. [CN] 布局 block 在 CYLDeallocBlockExecutor 中的 key；`cyl.core.` 开头的 key 属于核心。
         */
        private const val LAYOUT_BLOCK_KEY = "cyl.core.layoutBlock"
        private const val MEMORY_WARNING_KEY = "cyl.core.memoryWarning"
        /**
         * [EN] Decoded tab icons by URL, shared by every tab bar controller. [CN] 按 URL 缓存的已解码 Tab 图标，所有 TabBarController 共用。
         */
        private val iconCache = android.util.LruCache<String, android.graphics.drawable.Drawable.ConstantState>(64)

        @JvmStatic fun cyl_activeTabBarController(): CYLTabBarController? = synchronized(active) { active.entries.maxByOrNull { it.value }?.key }

        /**
         * [EN] Every live controller, oldest first. [CN] 所有存活的控制器，按创建顺序。
         */
        internal fun cyl_liveTabBarControllers(): List<CYLTabBarController> = synchronized(active) { active.entries.sortedBy { it.value }.map { it.key } }

        /**
         * [EN] `+cyl_tabBarControllerForContext:`: the most recent live controller of that context. [CN] 该 context 最近创建且仍存活的控制器。
         */
        /**
         * [EN] Where the login state is cached; the key is the iOS NSUserDefaults key. [CN] 登录状态的缓存位置；键与 iOS 的 NSUserDefaults 键相同。
         */
        private const val LOGIN_PREFERENCES = "CYLTabBarController"
        private const val LOGGED_IN_KEY = "CYLTabBarControllerLoggedIn"
        /**
         * [EN] The keys whose change posts `CYLTabBarItemIconDidChangeNotification`, as on iOS. [CN] 变化时发送 `CYLTabBarItemIconDidChangeNotification` 的 key，与 iOS 相同。
         */
        private val ICON_ATTRIBUTE_KEYS = setOf(CYLConstants.CYLTabBarItemImage, CYLConstants.CYLTabBarItemSelectedImage,
            CYLConstants.CYLTabBarItemDarkImage, CYLConstants.CYLTabBarItemSelectedDarkImage, CYLConstants.CYLTabBarItemImageURL,
            CYLConstants.CYLTabBarItemSelectedImageURL, CYLConstants.CYLTabBarItemImageURLSize)
        @JvmStatic fun cyl_tabBarControllerForContext(context: String?): CYLTabBarController? = synchronized(active) {
            // [EN] A destroyed controller not collected yet is not live: reloaded, it would make a plus button with its dead activity.
            // [CN] 已销毁但尚未回收的控制器不算存活：若重新加载它，会用已销毁的 Activity 创建 PlusButton。
            active.entries.filter { !it.key.activity.isDestroyed && (it.key.context ?: CYLPlusButton.DEFAULT_TAB_BAR_CONTEXT) == (context ?: CYLPlusButton.DEFAULT_TAB_BAR_CONTEXT) }
                .maxByOrNull { it.value }?.key
        }

        /**
         * [EN] The live controller that holds `fragment` (or one of its parents) as a tab. [CN] 以 `fragment`（或其父 Fragment）为 Tab 的存活控制器。
         */
        @JvmStatic fun cyl_tabBarControllerOfFragment(fragment: Fragment): CYLTabBarController? {
            val controllers = synchronized(active) { active.entries.sortedByDescending { it.value }.map { it.key } }
            var candidate: Fragment? = fragment
            while (candidate != null) {
                controllers.firstOrNull { candidate in it.viewControllers || it.tabBar.plusButton?.provider?.plusChildViewController() === candidate }?.let { return it }
                candidate = candidate.parentFragment
            }
            return null
        }

        /**
         * [EN] `+cyl_simulateMemoryWarning`: a memory warning for the active controller. [CN] 为当前活跃的控制器模拟内存警告。
         */
        @JvmStatic fun cyl_simulateMemoryWarning() = cyl_simulateMemoryWarningForTabBarController(cyl_activeTabBarController())
        /**
         * [EN] `+cyl_simulateMemoryWarningForTabBarController:`: what a real memory warning does (`unloadsUnselectedViewsOnMemoryWarning`
         *      unloads the unselected tabs, #426), then logs every tab: loaded or not, and its animation view.
         * [CN] 执行真实内存警告的处理（`unloadsUnselectedViewsOnMemoryWarning` 卸载未选中的 Tab，#426），然后输出每个 Tab：是否已加载及其动画视图。
         */
        @JvmStatic fun cyl_simulateMemoryWarningForTabBarController(tabBarController: CYLTabBarController?) {
            val controller = tabBarController ?: return
            controller.cyl_didReceiveMemoryWarning()
            controller.viewControllers.forEachIndexed { index, page ->
                val button = controller.tabBar.cyl_tabBarButtonWithTabIndex(index)
                android.util.Log.d("CYLTabBarController", "tab $index ${controller.tabBarItems.getOrNull(index)?.title ?: page.javaClass.simpleName}: view ${if (page.view != null) "loaded" else "unloaded"}, animation ${if (button?.cyl_isTabBarItemAnimationReady() == true) "added" else "none"}")
            }
        }

        /**
         * [EN] `+cyl_defaultTabBarItemIdentifierForClass:`: the class name. [CN] 类名。
         */
        @JvmStatic fun cyl_defaultTabBarItemIdentifierForClass(aClass: Class<*>): String = aClass.name

        // MARK: - CYLConfiguration 配置

        @JvmStatic fun tabBarControllerWithConfiguration(activity: FragmentActivity, configuration: Map<String, Any?>) = CYLTabBarController(activity, configuration)

        @JvmStatic fun tabBarControllerWithViewControllers(activity: FragmentActivity, viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>) =
            CYLTabBarController(activity, viewControllers, tabBarItemsAttributes)

        /**
         * [EN] `+configurationWithContentsOfFile:error:` / `+tabBarControllerWithConfigurationFile:error:`. [CN] 从文件创建。
         */
        @JvmStatic @Throws(CYLTabBarConfiguration.CYLConfigurationException::class)
        fun configurationWithContentsOfFile(context: Context, path: String) = CYLTabBarConfiguration.configurationWithContentsOfFile(context, path)

        @JvmStatic @Throws(CYLTabBarConfiguration.CYLConfigurationException::class)
        fun tabBarControllerWithConfigurationFile(activity: FragmentActivity, path: String): CYLTabBarController {
            val controller = CYLTabBarController(activity, configurationWithContentsOfFile(activity, path))
            if (controller.viewControllers.isEmpty()) throw CYLTabBarConfiguration.CYLConfigurationException(CYLTabBarConfiguration.CYLTabBarConfigurationError.NoPages, "no tab of $path found its page")
            return controller
        }

        /**
         * [EN] `+configurationWithRemoteConfigValues:error:`: a configuration from Firebase Remote Config values, without Firebase
         *      (docs/Configuration-File.md, "Firebase Remote Config"). [CN] 根据 Firebase Remote Config 的值生成配置，不依赖 Firebase。
         */
        @JvmStatic @Throws(CYLTabBarConfiguration.CYLConfigurationException::class)
        fun configurationWithRemoteConfigValues(values: Map<String, Any?>) = CYLTabBarConfiguration.configurationWithRemoteConfigValues(values)

        /**
         * [EN] `+configurationWithRoute:error:` / `+tabBarControllerWithConfigurationRoute:error:` (docs/Resource-Routes.md). [CN] 从资源路由创建。
         */
        @JvmStatic @Throws(CYLTabBarConfiguration.CYLConfigurationException::class)
        fun configurationWithRoute(context: Context, route: String) = CYLTabBarConfiguration.configurationWithRoute(context, route)

        @JvmStatic @Throws(CYLTabBarConfiguration.CYLConfigurationException::class)
        fun tabBarControllerWithConfigurationRoute(activity: FragmentActivity, route: String): CYLTabBarController {
            val controller = CYLTabBarController(activity, configurationWithRoute(activity, route))
            if (controller.viewControllers.isEmpty()) throw CYLTabBarConfiguration.CYLConfigurationException(CYLTabBarConfiguration.CYLTabBarConfigurationError.NoPages, "no tab of $route found its page")
            return controller
        }

        @JvmStatic fun loadConfigurationWithURL(url: String, completion: (Map<String, Any?>?, CYLTabBarConfiguration.CYLConfigurationException?) -> Unit) =
            CYLTabBarConfiguration.loadConfigurationWithURL(url, completion)

        /**
         * [EN] `+loadConfigurationWithURLRequest:completion:`. [CN] 使用自己的请求加载配置。
         */
        @JvmStatic fun loadConfigurationWithURLRequest(request: CYLTabBarConfiguration.CYLURLRequest, completion: (Map<String, Any?>?, CYLTabBarConfiguration.CYLConfigurationException?) -> Unit) =
            CYLTabBarConfiguration.loadConfigurationWithURLRequest(request, completion)

        @JvmStatic fun loadTabBarControllerWithConfigurationURL(activity: FragmentActivity, url: String, completion: (CYLTabBarController?, CYLTabBarConfiguration.CYLConfigurationException?) -> Unit) =
            loadTabBarControllerWithConfigurationURLRequest(activity, CYLTabBarConfiguration.CYLURLRequest(url), completion)

        /**
         * [EN] `+loadTabBarControllerWithConfigurationURLRequest:completion:`: a controller from a configuration your request downloads. [CN] 用自己的请求下载配置并创建控制器。
         */
        @JvmStatic fun loadTabBarControllerWithConfigurationURLRequest(activity: FragmentActivity, request: CYLTabBarConfiguration.CYLURLRequest, completion: (CYLTabBarController?, CYLTabBarConfiguration.CYLConfigurationException?) -> Unit) {
            CYLTabBarConfiguration.loadConfigurationWithURLRequest(request) { configuration, error ->
                if (configuration == null) { completion(null, error); return@loadConfigurationWithURLRequest }
                val controller = CYLTabBarController(activity, configuration)
                if (controller.viewControllers.isEmpty()) completion(null, CYLTabBarConfiguration.CYLConfigurationException(CYLTabBarConfiguration.CYLTabBarConfigurationError.NoPages, "no tab found its page")) else completion(controller, null)
            }
        }

        @JvmStatic fun cyl_normalizedConfiguration(configuration: Map<String, Any?>) = CYLTabBarConfiguration.cyl_normalizedConfiguration(configuration)
    }
}

/**
 * [EN] The root view: the pages above the tab bar. A touch in the plus button's touchable rect above the bar (#91) goes to
 *      the plus button, which is what `-hitTest:withEvent:` does on iOS.
 * [CN] 根视图：页面在 TabBar 之上。落在 TabBar 上方 PlusButton 可点击矩形内的触摸（#91）交给 PlusButton，对应 iOS 的 `-hitTest:withEvent:`。
 */
class CYLTabBarControllerView(context: Context) : LinearLayout(context) {
    internal var controller: CYLTabBarController? = null
    private var routedToPlus = false

    private val overlaysPages: Boolean get() = controller?.tabBar?.styleRenderer?.drawsPagesUnderTabBar == true
    private val coveredByKeyboard: Boolean get() = controller?.isTabBarCoveredByKeyboard == true
    private val roomMadeForKeyboard: Boolean get() = controller?.isRoomMadeForKeyboard == true

    /**
     * [EN] FlatDesign and Liquid Glass: the pages fill the view and the bar floats over their bottom. Under a keyboard the
     *      pages of every style fill a view made shorter for it and the bar lies below; otherwise sizes stay. [CN] 扁平样式与液态玻璃：页面铺满视图，TabBar 浮在页面底部之上。视图为键盘缩短时，
     *      所有样式的页面都铺满视图，TabBar 位于其下方；否则尺寸不变。
     */
    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val controller = controller
        // [EN] An unspecified height (in a scroll view) is never short of a keyboard. [CN] 高度未指定（位于滚动视图中）时不视为为键盘缩短。
        controller?.updateRoomForKeyboard(if (MeasureSpec.getMode(heightMeasureSpec) == MeasureSpec.UNSPECIFIED) 0 else MeasureSpec.getSize(heightMeasureSpec))
        // [EN] A hidden bar takes no area: the pages keep the whole height, and a page that handles the keyboard pads by all of it.
        // [CN] 隐藏的 TabBar 不占区域：页面保持完整高度，自己处理键盘的页面按键盘全高留白。
        // [EN] With an unspecified height the views wrap their content, so no area is taken either.
        // [CN] 高度未指定时视图按内容取高，同样不扣除区域。
        val takesNoArea = overlaysPages || controller?.tabBar?.visibility == GONE || MeasureSpec.getMode(heightMeasureSpec) == MeasureSpec.UNSPECIFIED
        val keyboardArea = if (takesNoArea) 0 else controller?.keyboardInSafeArea() ?: 0
        if ((!overlaysPages && !roomMadeForKeyboard && keyboardArea == 0) || controller == null) return super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        val width = MeasureSpec.getSize(widthMeasureSpec)
        val height = MeasureSpec.getSize(heightMeasureSpec)
        val innerWidth = MeasureSpec.makeMeasureSpec(width - paddingLeft - paddingRight, MeasureSpec.EXACTLY)
        val bar = controller.tabBar
        bar.measure(innerWidth, MeasureSpec.makeMeasureSpec(height, MeasureSpec.AT_MOST))
        var pagesHeight = (height - paddingTop - keyboardArea).coerceAtLeast(0)
        val restingEnd = if (overlaysPages) null else controller.restingPagesEnd(width)
        if (restingEnd != null) {
            val barHeight = if (bar.visibility == GONE) 0 else maxOf(bar.measuredHeight, controller.restingBarHeight)
            pagesHeight = minOf(pagesHeight, restingEnd - paddingTop - paddingBottom - barHeight).coerceAtLeast(0)
        }
        pagesHeight += controller.insetUnderKeyboard(height)
        controller.pagesContainer.measure(innerWidth, MeasureSpec.makeMeasureSpec(pagesHeight, MeasureSpec.EXACTLY))
        setMeasuredDimension(width, height)
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val controller = controller
        if ((!overlaysPages && !roomMadeForKeyboard) || controller == null) return super.onLayout(changed, l, t, r, b)
        val pages = controller.pagesContainer
        pages.layout(paddingLeft, paddingTop, paddingLeft + pages.measuredWidth, paddingTop + pages.measuredHeight)
        val bar = controller.tabBar
        val barTop = if (roomMadeForKeyboard) height else height - bar.measuredHeight
        bar.layout(paddingLeft, barTop, paddingLeft + bar.measuredWidth, barTop + bar.measuredHeight)
    }

    init {
        orientation = VERTICAL
        // [EN] The tab bar's plus button draws above the bar, over the pages. [CN] TabBar 的 PlusButton 绘制在 TabBar 上方、页面之上。
        clipChildren = false
    }

    // [EN] Nothing of a covered bar is drawn, the plus button that rises over it included. [CN] 被盖住的 TabBar 完全不绘制，包括凸出的 PlusButton。
    override fun drawChild(canvas: android.graphics.Canvas, child: View, drawingTime: Long): Boolean =
        if (coveredByKeyboard && child === controller?.tabBar) false else super.drawChild(canvas, child, drawingTime)

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        val tabBar = controller?.tabBar ?: return super.dispatchTouchEvent(event)
        if (tabBar.visibility != View.VISIBLE || coveredByKeyboard) {
            // [EN] A press on the raised part ends here, not with a tap. [CN] 凸出部分上的按压到此取消，不算点击。
            if (routedToPlus) {
                val cancel = MotionEvent.obtain(event).apply { action = MotionEvent.ACTION_CANCEL }
                tabBar.cyl_dispatchTouchToPlusButton(cancel)
                cancel.recycle()
                routedToPlus = false
            }
            return super.dispatchTouchEvent(event)
        }
        val x = event.x - tabBar.left
        val y = event.y - tabBar.top
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            routedToPlus = y < 0 && tabBar.cyl_plusButtonTouchable(x, y)
        }
        if (routedToPlus) {
            val inBar = MotionEvent.obtain(event).apply { setLocation(x, y) }
            val handled = tabBar.cyl_dispatchTouchToPlusButton(inBar)
            inBar.recycle()
            if (event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL) routedToPlus = false
            return handled
        }
        return super.dispatchTouchEvent(event)
    }
}

/**
 * [EN] `NSObject (CYLTabBarControllerReferenceExtension)`: the tab bar controller of a Fragment. [CN] Fragment 所属的 TabBarController。
 */
val Fragment.cyl_tabBarController: CYLTabBarController?
    get() = CYLTabBarController.cyl_tabBarControllerOfFragment(this)

/**
 * [EN] `-cyl_owningTabBarController`: the controller this page (or a parent) is a tab of. [CN] 本页面（或其父页面）所属的控制器。
 */
fun Fragment.cyl_owningTabBarController(): CYLTabBarController? = CYLTabBarController.cyl_tabBarControllerOfFragment(this)

// MARK: - Block types (the iOS typedefs) 回调类型（iOS 的 typedef）

/**
 * [EN] `CYLViewDidLayoutSubViewsBlock`: the controller laid its tab bar out. [CN] 控制器完成 TabBar 布局。
 */
typealias CYLViewDidLayoutSubViewsBlock = (tabBarController: CYLTabBarController) -> Unit
/**
 * [EN] `CYLTabBarDidLayoutSubViewsBlock`: the tab bar laid its buttons out. [CN] TabBar 完成按钮布局。
 */
typealias CYLTabBarDidLayoutSubViewsBlock = (tabBar: CYLTabBar) -> Unit
/**
 * [EN] `CYLTabBarControllerDidLongPressControlBlock`: a long press on a tab button. [CN] 长按 Tab 按钮。
 */
typealias CYLTabBarControllerDidLongPressControlBlock = (tabBarController: CYLTabBarController, control: View) -> Unit
/**
 * [EN] `CYLTabBarLoginCompletion` (#19): call it with the result of the login. [CN] 用登录结果调用它（#19）。
 */
typealias CYLTabBarLoginCompletion = (loggedIn: Boolean) -> Unit
/**
 * [EN] `CYLTabBarItemGestureHandler` (#535): a gesture on a tab button. [CN] Tab 按钮上的手势（#535）。
 */
typealias CYLTabBarItemGestureHandler = (tabBarController: CYLTabBarController, gesture: CYLEnums.CYLTabBarItemGesture, control: View, viewController: Fragment?) -> Unit
/**
 * [EN] `CYLTabBarItemIconViewProvider`: the view shown in place of a tab's icon, for its selection. [CN] 按选中状态代替 Tab 图标显示的视图。
 */
typealias CYLTabBarItemIconViewProvider = (selected: Boolean) -> View?
/**
 * [EN] `CYLTabBarControllerConfigurationCompletion`: a controller from a configuration, or the error. [CN] 由配置创建的控制器，或错误。
 */
typealias CYLTabBarControllerConfigurationCompletion = (tabBarController: CYLTabBarController?, error: CYLTabBarConfiguration.CYLConfigurationException?) -> Unit
/**
 * [EN] `CYLTabBarConfigurationCompletion`: a loaded configuration, or the error. [CN] 加载的配置，或错误。
 */
typealias CYLTabBarConfigurationCompletion = (configuration: Map<String, Any?>?, error: CYLTabBarConfiguration.CYLConfigurationException?) -> Unit
