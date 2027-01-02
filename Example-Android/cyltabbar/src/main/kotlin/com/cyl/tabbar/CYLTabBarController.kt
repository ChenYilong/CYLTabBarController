// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
// [EN] kotlin:S1133: the deprecated members are the twins of deprecated iOS API, kept until iOS removes them. [CN] kotlin:S1133：已废弃的成员与 iOS 已废弃的 API 对应，在 iOS 移除前保留。
@file:Suppress("FunctionName", "kotlin:S100", "kotlin:S1133")

package com.cyl.tabbar

import com.cyl.animateditem.cyl_userInterfaceStyle
import com.cyl.animateditem.cyl_setUserInterfaceStyle
import com.cyl.animateditem.cyl_styleConfiguration
import android.annotation.SuppressLint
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

    private var receivedInsetsSinceAttach = false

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
    private fun pagesBottomInset(): Int =
        if (tabBar.styleRenderer.drawsPagesUnderTabBar) maxOf(cyl_overlayTabBarHeight(), tabBar.height) else 0

    /**
     * [EN] UNVERIFIED (written without a compiler or a device). The bottom inset the pages last got: the bar's height is known only after it
     *      is laid out, and changes with the style, the plus button, the font scale and the navigation bar, but the insets were dispatched
     *      only when the window's insets changed, so a page could keep a smaller (or zero) inset and its last rows stayed under the bar.
     * [CN] 未验证（没有编译器和设备）。页面上一次收到的底部 inset：TabBar 的高度要等布局后才知道，并随样式、加号按钮、字体缩放与导航栏变化，
     *      但 insets 只在窗口 insets 变化时分发，页面可能保留较小（或为零）的 inset，最后几行就留在 TabBar 下面。
     */
    private var lastPagesBottomInset = -1

    /**
     * [EN] The part of the window's system bars, and of a visible AppCompat action bar, that overlaps this view on screen. [CN] 窗口系统栏与可见的 AppCompat ActionBar 在屏幕上与本视图重叠的部分。
     */
    private fun applySafeAreaFromWindow() {
        val window = ViewCompat.getRootWindowInsets(view) ?: return
        val raw = window.getInsets(SYSTEM_BAR_TYPES)
        val location = IntArray(2)
        view.getLocationInWindow(location)
        val root = view.rootView
        val bars = Insets.of(
            maxOf(0, raw.left - location[0]),
            maxOf(0, raw.top - location[1], cyl_actionBarBottomInWindow() - location[1]),
            maxOf(0, location[0] + view.width - (root.width - raw.right)),
            maxOf(0, location[1] + view.height - (root.height - raw.bottom)),
        )
        applySafeArea(bars)
        ViewCompat.dispatchApplyWindowInsets(pagesContainer, WindowInsetsCompat.Builder(window).setInsets(SYSTEM_BAR_TYPES, Insets.of(0, 0, 0, pagesBottomInset())).build())
    }

    /**
     * [EN] The bottom of the AppCompat action bar in this view's window, 0 without a visible one. Edge-to-edge, the bar lies over the
     *      content and is given to it as a top inset, which the window's system bars do not include.
     * [CN] 本视图所在窗口中 AppCompat ActionBar 的底边位置，没有可见的 ActionBar 时为 0。edge-to-edge 下 ActionBar 覆盖在内容之上，并以顶部
     *      inset 传给内容，而窗口系统栏的 insets 不包含它。
     *
     * [EN] Known limits: the position includes the bar's `translationY`, so a partly scrolled-away overlay bar (hide on content scroll) gives less
     *      than its full height, which AppCompat keeps as the content's inset. Below API 30, with stable layout (`setDecorFitsSystemWindows(false)`),
     *      AppCompat also keeps that inset for a hidden bar, while this returns 0.
     * [CN] 已知限制：位置包含 ActionBar 的 `translationY`，因此部分滚出的覆盖式 ActionBar（内容滚动时隐藏）返回值小于其完整高度，而 AppCompat
     *      仍以完整高度作为内容的 inset。API 30 以下且使用稳定布局（`setDecorFitsSystemWindows(false)`）时，AppCompat 对隐藏的 ActionBar 也保留该
     *      inset，而此处返回 0。
     */
    private fun cyl_actionBarBottomInWindow(): Int {
        val bar = view.rootView.findViewById<View>(androidx.appcompat.R.id.action_bar_container) ?: return 0
        if (!bar.isShown) return 0
        val location = IntArray(2)
        bar.getLocationInWindow(location)
        return location[1] + bar.height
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
            if (inset != lastPagesBottomInset) ViewCompat.requestApplyInsets(view)
        }
        // [EN] Edge-to-edge windows (forced from Android 15) draw under the system bars, as iOS does: the pages keep clear of
        //      the status bar and the sides, and the tab bar grows by the navigation bar like iOS's bottom safe area, so the
        //      system bar no longer covers or cuts the items. The bars' insets stop here; the keyboard's go on to the pages.
        // [CN] edge-to-edge 窗口（Android 15 起强制）绘制到系统栏下方，与 iOS 相同：页面避开状态栏与两侧，TabBar 像 iOS 的底部安全区一样
        //      增高导航栏的高度，系统栏不再遮挡或切割各 Item。系统栏的 insets 在此消费，键盘的 insets 继续传给页面。
        ViewCompat.setOnApplyWindowInsetsListener(view) { _, insets ->
            receivedInsetsSinceAttach = true
            applySafeArea(insets.getInsets(SYSTEM_BAR_TYPES))
            lastPagesBottomInset = pagesBottomInset()
            WindowInsetsCompat.Builder(insets).setInsets(SYSTEM_BAR_TYPES, Insets.of(0, 0, 0, lastPagesBottomInset)).build()
        }
        // [EN] A controller shown in place of another (`setContentView` again, e.g. to switch styles) may get no insets: AppCompat's
        //      action bar layout passes them to its content only when they change. Then the safe area is worked out from the
        //      window's insets and where this view is on screen, as iOS does, or the system bars would cover the tabs.
        // [CN] 替换另一个控制器显示时（再次 `setContentView`，例如切换样式）可能收不到 insets：AppCompat 的 ActionBar 布局只在 insets 变化时
        //      才传给内容。此时按窗口的 insets 与本视图在屏幕上的位置计算安全区，与 iOS 相同，否则系统栏会遮挡各 Tab。
        view.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) {
                receivedInsetsSinceAttach = false
                ViewCompat.requestApplyInsets(v)
                v.post { if (!receivedInsetsSinceAttach) applySafeAreaFromWindow() }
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
            }
            override fun onViewDetachedFromWindow(v: View) {
                v.viewTreeObserver.removeOnWindowFocusChangeListener(windowFocusListener)
                v.viewTreeObserver.removeOnGlobalLayoutListener(keyboardListener)
                v.viewTreeObserver.removeOnPreDrawListener(backdropListener)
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
                }
                else -> Unit
            }
        })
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
        /** [EN] The same pages in another order; `index` is the selected page's new place. [CN] 页面相同、顺序改变；`index` 为选中页面的新位置。 */
        fun cyl_pagesDidMove(index: Int)
    }

    internal var cyl_pagesHost: CYLPagesHost? = null

    /**
     * [EN] The host's pages come back after the plus button's page hid them; the plus button's page leaves; the host shows the selected page. [CN] PlusButton 的页面隐藏过的宿主页面重新显示；PlusButton 的页面离开；宿主显示选中的页面。
     */
    private fun commitPagesToHost(host: CYLPagesHost) {
        val transaction = fragmentManager.beginTransaction()
        for (page in viewControllers) if (page.isAdded && page.isHidden) transaction.show(page)
        if (!tabBar.plusButtonActive) for (plus in cyl_plusPages()) if (!plus.isHidden) transaction.hide(plus)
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
        if (!tabBar.plusButtonActive) for (plus in cyl_plusPages()) if (!plus.isHidden) transaction.hide(plus)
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
            view.requestLayout()
            if (changed) CYLNotificationCenter.post(CYLConstants.CYLTabBarStyleTypeDidChangeNotification, this)
        }
    /**
     * [EN] `context`: selects the plus button (`CYLPlusButtonSubclassing.tabBarContext`). [CN] 选择 PlusButton 的 context。
     */
    var context: String? = null
        set(value) { field = value; tabBar.context_ = value }
    var delegate: CYLTabBarControllerDelegate? = null
        set(value) { field = value; tabBar.cyl_syncPlusLongPress() }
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
            if (cyl_movingSelection) {
                field = value
                return
            }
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
            if (previous != value || fromPlusPage) cyl_restoreTabBarHiddenByScroll()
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
    }

    // [EN] The bar is hidden or on its way out; during the animation it is still VISIBLE. [CN] TabBar 已隐藏或正在隐藏；动画期间仍为 VISIBLE。
    internal var cyl_isHidingTabBar = false
        private set

    private fun applyTabBarHidden(hidden: Boolean, animated: Boolean) {
        val wasHidden = tabBar.visibility != View.VISIBLE
        // [EN] While a hide is still animating the bar is VISIBLE: a request to show it must not be lost. [CN] 隐藏动画进行中 TabBar 仍为 VISIBLE：显示请求不能丢失。
        if (wasHidden == hidden && !(cyl_isHidingTabBar && !hidden)) return
        // [EN] The end of an earlier animation would set the bar GONE again. [CN] 否则之前动画的结束回调会再次把 TabBar 设为 GONE。
        tabBar.animate().cancel()
        cyl_tabCard?.dismiss(animated = false)
        cyl_isHidingTabBar = hidden
        // [EN] S5 of docs/Tab-Bar-Scroll.md: the row of a hidden bar does not move. [CN] docs/Tab-Bar-Scroll.md 的 S5：隐藏的 TabBar 不移动整行。
        if (hidden) tabBar.cyl_stopScrolling() else tabBar.cyl_resumeScrolling()
        if (animated) {
            tabBar.animate().translationY(if (hidden) tabBar.height.toFloat() else 0f).setDuration(250).withEndAction {
                tabBar.visibility = if (hidden) View.GONE else View.VISIBLE
            }.start()
            if (!hidden) tabBar.visibility = View.VISIBLE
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
        if (normalized[KEEPS_APP_TAB_ORDER_KEY] == true) cyl_keepsAppTabOrder = true
        // [EN] Before the tabs are set: the tab bar looks up the plus button of its context. [CN] 在设置 Tab 之前：TabBar 会查找其 context 的 PlusButton。
        // [EN] A plus button page (`CYLTabBarItemPageIdentifier`) is found like a tab's page. [CN] PlusButton 的页面按 Tab 页面的方式查找。
        CYLConfigurationPlusButton.registerIfNeeded(activity, normalized, context, items.size) { identifier ->
            CYLTabBarPageRegistry.pagesOfTabs(listOf(mapOf(CYLConstants.CYLTabBarItemPageIdentifier to identifier)), cyl_pageRegistry, cyl_pageResolver,
                cyl_pageLookupOrder, ArrayList(), ArrayList()).firstOrNull()
        }
        // [EN] Android only: every tab in the bar, no "More". [CN] 仅 Android：所有 Tab 都显示在 TabBar 中，没有「更多」。
        CYLTabBarConfiguration.boolValue(normalized[CYLConstants.CYLTabBarControllerShowsAllTabs])?.let { cyl_showsAllTabs = it }
        // [EN] Before the tabs too: the scrollable mode keeps every tab in the bar. A property set in code afterwards wins.
        // [CN] 同样在设置 Tab 之前：滚动模式下所有 Tab 都留在 TabBar 中。之后在代码中设置的属性优先。
        readScrollValue(normalized, CYLConstants.CYLTabBarControllerScrollMode, CYLTabBarScrollLayout::scrollModeValue)?.let { tabBar.cyl_scrollMode = it }
        readScrollValue(normalized, CYLConstants.CYLTabBarControllerItemSpaceInScrollMode, CYLTabBarScrollLayout::itemSpaceValue)?.let { tabBar.cyl_itemSpaceInScrollMode = it }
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
        cyl_configurationPlusBadgeStyle = plusBadge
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

    /** [EN] The plus button's badge style from the configuration, or null. [CN] 配置中 PlusButton 的角标样式，没有时为 null。 */
    private var cyl_configurationPlusBadgeStyle: Map<String, Any?>? = null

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
            // [EN] Read now: a new order since the request moved the badges with their tabs. [CN] 此时读取：请求之后的新顺序已让角标随 Tab 移动。
            controller.tabBarItems.forEachIndexed { index, item ->
                controller.cyl_configurationBadgeStyles.getOrNull(index)?.let { style -> cyl_applyConfigurationBadge(item, style, fallback) }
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

    /**
     * [EN] The configured badge look of `button` for `keys`, without value and animation. A tab: its own configuration style, then the
     *      skin's, as `cyl_applyBadgeLook` gives it. The plus button: its own configuration style only, as it never takes the skin's look.
     * [CN] `button` 在 `keys` 上的配置角标外观，不含值与动画。Tab：先取自身的配置样式，再取皮肤的，与 `cyl_applyBadgeLook` 一致。
     *      PlusButton：只取自身的配置样式，它从不使用皮肤的角标外观。
     */
    internal fun cyl_badgeDefaults(button: View, keys: Set<String>): Map<String, Any?> {
        val index = tabBar.tabBarButtonArray.indexOfFirst { it === button }
        val look = when {
            index >= 0 -> cyl_themeBadgeStyle + cyl_configurationBadgeStyles.getOrNull(index).orEmpty()
            button === tabBar.plusButton -> cyl_configurationPlusBadgeStyle.orEmpty()
            else -> return emptyMap()
        }
        return look.filterKeys { it in keys && it != CYLBadgeAttributeKey.VALUE && it != CYLBadgeAttributeKey.ANIMATION }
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

    // MARK: - The order of the tabs (docs/More-Sheet.md) Tab 顺序

    /**
     * [EN] Whether the user may reorder the tabs behind the library's "More". Default true. False: the bar shows the app's order, and
     *      the stored order is neither read nor written.
     * [CN] 用户是否可以调整库的「更多」背后的 Tab 顺序。默认 true。false：栏上显示 App 自己的顺序，不读写存储的顺序。
     */
    var cyl_moreSheetReorderingEnabled: Boolean = true
        set(value) {
            if (field == value) return
            field = value
            cyl_refreshTabOrder()
        }

    /**
     * [EN] The key of the stored order, by default `cyl.tabOrder.` and the class name; a minified app keeps the names of its subclasses
     *      (the library's consumer rule). Controllers of one class need their own keys, and an anonymous subclass should set a fixed
     *      one. Null or empty: the library stores nothing and the app saves what the callback gives.
     * [CN] 存储顺序的键，默认为 `cyl.tabOrder.` 加类名；混淆后的 App 保留其子类的类名（库自带 consumer 规则）。同一类的多个控制器需要各自的键，
     *      匿名子类应设置固定的键。null 或空：库不存储，由 App 保存回调给出的顺序。
     */
    var cyl_tabOrderStorageKey: String? = "cyl.tabOrder." +
        // [EN] The library's own class is spelled out, as R8 may rename it. [CN] 库自身的类名直接写出，因为 R8 可能重命名它。
        if (javaClass == CYLTabBarController::class.java) "CYLTabBarController" else javaClass.simpleName.ifEmpty { javaClass.name.substringAfterLast('.') }
        set(value) {
            if (field == value) return
            field = value
            if (value.isNullOrEmpty()) cyl_moreSheetInstance?.discard() else cyl_refreshTabOrder()
        }

    /**
     * [EN] Called once after each change of the order, with the identifiers of the tabs in the new order.
     * [CN] 每次顺序改变后调用一次，参数为新顺序下各 Tab 的标识。
     */
    var cyl_didReorderTabsBlock: ((tabBarController: CYLTabBarController, identifiers: List<String>) -> Unit)? = null

    private val cyl_tabOrderStore by lazy {
        val preferences = activity.getSharedPreferences("cyl_tab_order", android.content.Context.MODE_PRIVATE)
        // [EN] A value of another type under the key is no saved order, as on iOS. [CN] 键下是其他类型的值时视为没有存储的顺序，与 iOS 一致。
        val read = { key: String -> try { preferences.getString(key, null) } catch (ignored: ClassCastException) { null } }
        CYLTabOrderStore(read, { key, text -> preferences.edit().putString(key, text).apply() })
    }

    /**
     * [EN] The tabs in the order the app set them. [CN] App 设置时的 Tab 顺序。
     */
    private var cyl_appTabs: List<Fragment> = emptyList()

    /**
     * [EN] A host view's bar: always the app's order. [CN] 宿主视图的栏：始终使用 App 的顺序。
     */
    internal var cyl_keepsAppTabOrder = false
        set(value) {
            field = value
            cyl_refreshTabOrder()
        }

    /**
     * [EN] Set while the library moves the selected index with its tab: no other page is shown, nothing is reported. [CN] 库让选中下标随 Tab 移动时置位：不显示其他页面，不上报。
     */
    private var cyl_movingSelection = false

    /**
     * [EN] The explicit identifier of each tab: null without one, also when the configuration renamed a repeated one. [CN] 各 Tab 的显式标识：没有时为 null，配置重命名过的重复标识同样为 null。
     */
    private fun cyl_explicitIdentifiers(attributes: List<Map<String, Any?>>, count: Int): List<String?> = (0 until count).map {
        val tab = attributes.getOrNull(it)
        val identifier = tab?.get(CYLConstants.CYLTabBarItemIdentifier) as? String
        identifier.takeIf { it != tab?.get(CYLTabBarConfiguration.RENAMED_IDENTIFIER_KEY) }
    }

    /**
     * [EN] Whether a bar with `count` tabs gets the library's "More". Asked of the plus button's provider and the layout rule, not of
     *      the bar: at the first set of tabs there are no buttons yet.
     * [CN] 有 `count` 个 Tab 的栏是否会有库的「更多」。向 PlusButton 的提供者与布局规则询问，而不是向栏询问：首次设置 Tab 时还没有按钮。
     */
    private fun cyl_foldsTabs(count: Int): Boolean {
        val provider = CYLPlusButton.providerForTabBarContext(context) ?: return false
        if (!provider.keepsTabBarItemsSymmetric()) return false
        val rule = tabBar.cyl_foldRule(true)
        return CYLPlusButtonLayout.layout(count, true, provider.plusChildViewController() != null, rule.liftsTheFold, rule.symmetric, CYLPlusButton.INDEX_NOT_SET).visibleTabs < count
    }

    /**
     * [EN] The order the bar should show, for `tabs` with their `attributes`: the stored one when the tabs allow it, else the app's.
     * [CN] 栏应显示的顺序（`tabs` 与其 `attributes`）：Tab 满足条件时为存储的顺序，否则为 App 的顺序。
     */
    private fun cyl_orderedTabs(tabs: List<Fragment>, attributes: List<Map<String, Any?>>): List<Fragment> {
        val app = cyl_appTabs
        if (app.size != tabs.size || app.toSet() != tabs.toSet() || app.toSet().size != app.size) return tabs
        if (!cyl_moreSheetReorderingEnabled || cyl_keepsAppTabOrder || !cyl_foldsTabs(tabs.size)) return app
        val identifiers = cyl_explicitIdentifiers(attributes, tabs.size)
        if (!CYLMoreSheetOrder.eligible(identifiers)) return app
        val saved = cyl_tabOrderStore.savedOrder(cyl_tabOrderStorageKey) ?: return app
        val byIdentifier = identifiers.filterNotNull().zip(tabs).toMap()
        val current = app.map { identifiers[tabs.indexOf(it)]!! }
        return CYLMoreSheetOrder.decode(saved, current, minOf(1, tabs.size)).map { byIdentifier.getValue(it) }
    }

    /**
     * [EN] `list`, which is in the order of `from`, in the order of `to`. [CN] 把按 `from` 排列的 `list` 改为按 `to` 排列。
     */
    private fun <T> cyl_aligned(list: List<T>, from: List<Fragment>, to: List<Fragment>): List<T> =
        if (list.size != from.size || from.size != to.size) list else to.map { list[from.indexOf(it)] }

    /**
     * [EN] One entry per tab, new at each tab's first set: what waits for the layout finds its tab by it.
     * [CN] 每个 Tab 一个条目，在其首次设置时创建：等待布局的操作据此找到自己的 Tab。
     */
    private var cyl_tabTokens: List<Any> = emptyList()

    /**
     * [EN] Raised each time the tabs are matched other than by position: a move, or a new set on a reordered bar. A bar never reordered
     *      keeps it at 0. [CN] 每当 Tab 不按位置对应时加一：移动，或已重排的栏上设置新一组 Tab。从未重排的栏保持为 0。
     */
    private var cyl_reorders = 0

    /**
     * [EN] What is matched to the tabs by position moves to `places` (the old place of each new one, or -1): the tokens, and with
     *      `moves` the skin's launch attributes and the configuration's badges. A tab without an old place starts from `attributes`.
     * [CN] 按位置对应 Tab 的数据移到 `places`（每个新位置对应的旧位置，-1 表示没有）：条目，以及 `moves` 时的皮肤应用前属性与配置角标。没有旧位置的 Tab 以 `attributes` 起始。
     */
    private fun cyl_carry(places: IntArray, attributes: List<Map<String, Any?>>, moves: Boolean) {
        cyl_tabTokens = places.map { cyl_tabTokens.getOrNull(it) ?: Any() }
        if (!moves) return
        originalAttributes = originalAttributes?.let { saved -> places.indices.map { saved.getOrNull(places[it]) ?: attributes.getOrNull(it) ?: emptyMap() } }
        cyl_configurationBadgeStyles = places.map { cyl_configurationBadgeStyles.getOrNull(it) }
    }

    /**
     * [EN] Rebuilds the buttons. With `places` what the app put on a button follows its tab; an icon view provider belongs to its
     *      tab, not to one button view.
     * [CN] 重建按钮。给出 `places` 时，App 放在按钮上的内容跟随其 Tab；图标视图 provider 属于 Tab 而非某个按钮视图。
     */
    private fun cyl_reloadTabButtons(places: IntArray?, iconViewProviders: List<CYLTabBarItemIconViewProvider?>) {
        tabBar.cyl_previousPlaces = places
        tabBar.cyl_reloadTabButtons()
        tabBar.cyl_previousPlaces = null
        tabBar.tabBarButtonArray.forEachIndexed { index, button ->
            val provider = iconViewProviders.getOrNull(places?.getOrNull(index) ?: -1) ?: return@forEachIndexed
            button.cyl_iconViewProvider = provider
            button.cyl_applyIconViewProvider()
        }
    }

    /**
     * [EN] Moves the tabs of the bar to `target`, keeping each tab's item and the selected tab. [CN] 将栏上的 Tab 移为 `target` 顺序，保留各 Tab 的 item 与选中项。
     */
    private fun cyl_moveTabs(target: List<Fragment>) {
        if (target == viewControllers) return
        cyl_tabCard?.dismiss(animated = false)
        val from = viewControllers
        if (target.size != from.size || target.toSet() != from.toSet()) return
        cyl_reorders++
        val selected = selectedViewController
        val attributes = List(from.size) { tabBarItemsAttributes.getOrNull(it) ?: emptyMap() }
        val places = IntArray(target.size) { from.indexOf(target[it]) }
        val iconViewProviders = tabBar.tabBarButtonArray.map { it.cyl_iconViewProvider }
        tabBarItemsAttributes = cyl_aligned(attributes, from, target)
        cyl_carry(places, tabBarItemsAttributes, true)
        tabBarItems = cyl_aligned(tabBarItems, from, target)
        viewControllers = target
        cyl_selectSilently(target.indexOf(selected))
        cyl_pagesHost?.cyl_pagesDidMove(selectedIndex)
        // [EN] The plus button's page stays alone on screen: a commit would show the selected tab's page under it.
        // [CN] PlusButton 的页面保持单独显示：提交会在其下显示选中 Tab 的页面。
        if (!tabBar.plusButtonActive) commitPages()
        cyl_reloadTabButtons(places, iconViewProviders)
        cyl_applyBadgeLook()
        cyl_addTabBarItemAnimations()
    }

    private fun cyl_selectSilently(index: Int) {
        cyl_movingSelection = true
        selectedIndex = index
        cyl_movingSelection = false
    }

    /**
     * [EN] The switch or the key changed, or "More" may have come or gone. [CN] 开关或键发生变化，或「更多」可能出现或消失。
     */
    internal fun cyl_refreshTabOrder() {
        cyl_tabCard?.dismiss(animated = false)
        if (viewControllers.isEmpty()) return
        cyl_moreSheetInstance?.discard()
        // [EN] Without a key nothing else holds the user's order: it stays while the bar still has "More" and may be reordered.
        // [CN] 没有键时用户顺序没有别处记录：只要栏仍有「更多」且可重排就保持。
        if (cyl_tabOrderStorageKey.isNullOrEmpty() && cyl_moreSheetReorderingEnabled && !cyl_keepsAppTabOrder && cyl_foldsTabs(viewControllers.size)) return
        cyl_moveTabs(cyl_orderedTabs(viewControllers, tabBarItemsAttributes))
    }

    /**
     * [EN] One move of the user: the order is stored and reported, only when it differs from the one before. The bar does not change
     *      (see [cyl_applyTabOrder]).
     * [CN] 用户的一次移动：仅当顺序与之前不同时存储并上报。栏不变化（见 [cyl_applyTabOrder]）。
     */
    internal fun cyl_didMoveTabs(before: List<String>, order: List<String>, appOrder: List<String>) {
        if (order == before) return
        cyl_tabOrderStore.save(order, appOrder, cyl_tabOrderStorageKey)
        cyl_reportTabOrder(order)
    }

    /**
     * [EN] Shows `identifiers`, a permutation of the bar's tabs, once the list is gone. [CN] 列表关闭后按 `identifiers`（栏上 Tab 的一个排列）显示。
     */
    internal fun cyl_applyTabOrder(identifiers: List<String>) {
        val shown = cyl_explicitIdentifiers(tabBarItemsAttributes, viewControllers.size)
        if (identifiers.size != shown.size || identifiers.toSet() != shown.toSet()) return
        cyl_moveTabs(identifiers.map { viewControllers[shown.indexOf(it)] })
    }

    private fun cyl_reportTabOrder(identifiers: List<String>) {
        cyl_didReorderTabsBlock?.invoke(this, identifiers)
        delegate?.tabBarController_didReorderTabsWithIdentifiers(this, identifiers)
    }

    /**
     * [EN] Clears the stored order and shows the app's own. Reports once, and only when an order was stored or the bar showed
     *      another one, and every tab has its own identifier. An open sheet closes first.
     * [CN] 清除存储的顺序并显示 App 自己的顺序。仅当曾存储过顺序或栏上显示其他顺序、且每个 Tab 都有自己的标识时上报一次。打开的面板会先关闭。
     */
    fun cyl_resetTabOrder() {
        // [EN] As iOS: an open sheet closes first, without applying its order. [CN] 与 iOS 相同：先关闭打开的面板，且不应用其顺序。
        val sheet = cyl_moreSheetInstance?.takeIf { it.isShowing }
        sheet?.discard()
        // [EN] The sheet gave the focus back to the view that had it. [CN] 面板已把焦点还给原先持有它的视图。
        val focused = if (sheet != null) activity.window.decorView.findFocus() else null
        cyl_showAppOrder()
        if (sheet != null) cyl_focusMoreButton(focused)
    }

    private fun cyl_showAppOrder() {
        cyl_tabCard?.dismiss(animated = false)
        val stored = cyl_tabOrderStore.savedOrder(cyl_tabOrderStorageKey) != null
        val moved = viewControllers != cyl_appTabs && cyl_appTabs.size == viewControllers.size
        if (!stored && !moved) return
        cyl_tabOrderStore.save(emptyList(), emptyList(), cyl_tabOrderStorageKey)
        if (moved) cyl_moveTabs(cyl_appTabs)
        // [EN] A report names every tab, or none is made. [CN] 上报须包含全部 Tab，否则不上报。
        val identifiers = cyl_explicitIdentifiers(tabBarItemsAttributes, viewControllers.size)
        if (identifiers.isNotEmpty() && CYLMoreSheetOrder.eligible(identifiers)) cyl_reportTabOrder(identifiers.filterNotNull())
    }

    /**
     * [EN] `-setViewControllers:` with the attributes: builds the items and the tab buttons. [CN] 设置页面与属性：创建 item 与 Tab 按钮。
     */
    fun setViewControllers(viewControllers: List<Fragment>, tabBarItemsAttributes: List<Map<String, Any?>>) {
        cyl_setTabs(viewControllers, tabBarItemsAttributes, byApp = true)
    }

    /**
     * [EN] [setViewControllers], also for the library's own setting of the same tabs (`byApp` false: the app's order stays). A stored
     *      order is applied before anything is built, so no other page shows on the way. `inPlace`: the library changes how tabs look
     *      (one tab, a skin); without a storage key the shown order then stays, as nothing else holds it.
     * [CN] [setViewControllers]，库重新设置相同 Tab 时也走这里（`byApp` 为 false：App 的顺序不变）。在构建任何内容之前应用存储的顺序，过程中不会显示其他页面。
     *      `inPlace`：库只改变 Tab 的外观（单个 Tab、皮肤）；没有存储键时保持显示顺序，因为没有别处记录它。
     */
    private fun cyl_setTabs(tabs: List<Fragment>, attributes: List<Map<String, Any?>>, byApp: Boolean, inPlace: Boolean = false, replaced: Int? = null,
                            paired: Boolean = false) {
        // [EN] A card belongs to the tabs as they are. It closes before anything is read: a choice still on its way is delivered here.
        // [CN] 卡片属于当前的 Tab。在读取任何内容之前关闭：尚未送达的选择在此送达。
        cyl_tabCard?.dismiss(animated = false)
        cyl_moreSheetInstance?.discard()
        val shown = this.viewControllers
        val selected = selectedViewController
        val appBefore = cyl_appTabs
        val wasReordered = shown != appBefore
        val oldAttributes = List(shown.size) { tabBarItemsAttributes.getOrNull(it) ?: emptyMap() }
        val oldIdentifiers = cyl_explicitIdentifiers(oldAttributes, shown.size)
        val asGiven = List(tabs.size) { attributes.getOrNull(it) ?: emptyMap() }
        val pageIdentifierOf = { entry: Map<String, Any?> -> CYLTabBarPageRegistry.pageIdentifierOfTab(entry) }
        val reading = readingOf(shown, appBefore, tabs, oldIdentifiers, asGiven, replaced)
        // [EN] Whether `given` differs from the app's list: else that list is stored as it came, whatever its length.
        // [CN] `given` 是否与 App 的列表不同：否则按原样（无论长度）保存该列表。
        val (given, rearranged) = givenEntries(shown, oldIdentifiers, appBefore, tabs, attributes, reading.takeUnless { paired }, byApp)
        val paired = CYLTabPairing.places(shown, oldIdentifiers, oldAttributes.map(pageIdentifierOf), appBefore.map { shown.indexOf(it) },
            tabs, cyl_explicitIdentifiers(given, tabs.size), given.map(pageIdentifierOf))
        cyl_appTabs = appTabsAfter(shown, appBefore, tabs, reading, replaced, byApp)
        val viewControllers = if (inPlace && cyl_tabOrderStorageKey.isNullOrEmpty()) tabs else cyl_orderedTabs(tabs, given)
        val tabBarItemsAttributes = if (viewControllers == tabs && !rearranged) attributes else cyl_aligned(given, tabs, viewControllers)
        // [EN] A bar that was never reordered keeps to positions, as in the previous release.
        // [CN] 未重排过的栏按位置对应，与上一个版本相同。
        val byIdentity = wasReordered || viewControllers != tabs
        if (byIdentity && shown.isNotEmpty()) cyl_reorders++
        val places = placesAfter(shown.size, tabs, viewControllers, paired, byIdentity)
        val iconViewProviders = if (byIdentity) tabBar.tabBarButtonArray.map { it.cyl_iconViewProvider } else emptyList()
        // [EN] The first set has nothing to continue: what came with it in the app's order moves to the order shown.
        // [CN] 首次设置没有可延续的内容：随之按 App 顺序给出的数据移到显示顺序。
        carryTabs(shown.isEmpty(), tabs, viewControllers, places, tabBarItemsAttributes, byIdentity)
        // [EN] The selected tab: its page, else the page that took its place in the order, else the tab that carries it on.
        // [CN] 选中的 Tab：其页面；否则接替其顺序位置的页面；否则延续它的 Tab。
        val selectedAt = shown.indexOf(selected)
        val successor = successorOf(selected, viewControllers, tabs, appBefore, reading, replaced, selectedAt)
        val wanted = wantedIndex(successor, viewControllers, places, selectedAt)
        removeFragmentsNotIn(viewControllers)
        this.viewControllers = viewControllers
        this.tabBarItemsAttributes = tabBarItemsAttributes
        tabBarItems = itemsAfter(shown, replaced, tabs, viewControllers)
        collectPagesByPageIdentifier()
        // [EN] When the order moved the tabs, the selected one stays selected by identity (a new page in its place takes over).
        // [CN] 顺序移动了 Tab 时，按对象保持选中项（接替它的新页面继承选中）。
        selectAfter(byIdentity, wanted, viewControllers.size)
        tellPagesHost(byIdentity, shown)
        commitPages()
        cyl_reloadTabButtons(if (byIdentity) places else null, iconViewProviders)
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

    // [EN] Only a list of the app on a reordered bar needs reading: a call of the library names its tab (`replaced`, or the same pages).
    // [CN] 仅当栏已重排且列表来自 App 时需要解读：库自身的调用指明了它的 Tab（`replaced`，或相同的页面）。
    private fun readingOf(shown: List<Fragment>, appBefore: List<Fragment>, tabs: List<Fragment>, oldIdentifiers: List<String?>,
                          given: List<Map<String, Any?>>, replaced: Int?): CYLTabPairing.Reading? =
        if (shown == appBefore || replaced != null) null else CYLTabPairing.reading(shown, appBefore, tabs,
            oldIdentifiers.all { it != null } && oldIdentifiers == cyl_explicitIdentifiers(given, tabs.size), !cyl_tabOrderStorageKey.isNullOrEmpty())

    // [EN] The entry of every tab in `tabs`' order, and whether it differs from the app's list. `reading` is null when the caller paired them already.
    // [CN] 按 `tabs` 顺序排列的各 Tab 条目，以及它是否与 App 的列表不同。调用方已配对时 `reading` 为 null。
    private fun givenEntries(shown: List<Fragment>, oldIdentifiers: List<String?>, appBefore: List<Fragment>, tabs: List<Fragment>,
                             attributes: List<Map<String, Any?>>, reading: CYLTabPairing.Reading?, byApp: Boolean): Pair<List<Map<String, Any?>>, Boolean> {
        val given = List(tabs.size) { attributes.getOrNull(it) ?: emptyMap() }
        if (byApp && (reading == CYLTabPairing.Reading.SAME_PAGES || reading == CYLTabPairing.Reading.REMOVAL)) {
            // [EN] Each page takes the entry that names it, from the whole list: after a removal that list may still hold the tab that went.
            // [CN] 每个页面从整个列表中取指向它的条目：移除之后该列表可能仍含有已离开的 Tab。
            val identifiers = cyl_explicitIdentifiers(attributes, attributes.size)
            val own = tabs.map { oldIdentifiers.getOrNull(shown.indexOf(it)) }
            if (own.all { identifier -> identifier != null && identifiers.count { it == identifier } == 1 } && own.toSet().size == own.size) {
                return own.map { attributes[identifiers.indexOf(it)] } to true
            }
        } else if (reading == CYLTabPairing.Reading.APP_PAGES) {
            return appBefore.map { given[shown.indexOf(it)] } to true
        }
        return given to false
    }

    private fun appTabsAfter(shown: List<Fragment>, appBefore: List<Fragment>, tabs: List<Fragment>, reading: CYLTabPairing.Reading?,
                             replaced: Int?, byApp: Boolean): List<Fragment> = when {
        shown == appBefore -> tabs.toList()
        replaced != null -> appBefore.map { if (it === shown[replaced]) tabs[replaced] else it }
        reading == CYLTabPairing.Reading.REMOVAL -> appBefore.filter { it in tabs }
        reading == CYLTabPairing.Reading.SAME_PAGES && !byApp -> appBefore
        reading == CYLTabPairing.Reading.AS_SHOWN -> appBefore.map { tabs[shown.indexOf(it)] }
        else -> tabs.toList()
    }

    // [EN] For every place shown, the old place of its tab, or -1. [CN] 每个显示位置上 Tab 的旧位置，没有则为 -1。
    private fun placesAfter(oldCount: Int, tabs: List<Fragment>, viewControllers: List<Fragment>, paired: IntArray, byIdentity: Boolean) =
        IntArray(viewControllers.size) {
            if (byIdentity) paired[tabs.indexOf(viewControllers[it])] else if (it < oldCount) it else -1
        }

    // [EN] The first set has nothing to continue: what came with it in the app's order moves to the order shown.
    // [CN] 首次设置没有可延续的内容：随之按 App 顺序给出的数据移到显示顺序。
    private fun carryTabs(first: Boolean, tabs: List<Fragment>, viewControllers: List<Fragment>, places: IntArray,
                          attributes: List<Map<String, Any?>>, byIdentity: Boolean) {
        cyl_carry(if (first) IntArray(viewControllers.size) { tabs.indexOf(viewControllers[it]) } else places, attributes, byIdentity || first)
    }

    private fun successorOf(selected: Fragment?, viewControllers: List<Fragment>, tabs: List<Fragment>, appBefore: List<Fragment>,
                            reading: CYLTabPairing.Reading?, replaced: Int?, selectedAt: Int): Fragment? = when {
        selected == null || selected in viewControllers -> selected
        replaced != null -> tabs.getOrNull(replaced).takeIf { selectedAt == replaced }
        reading == CYLTabPairing.Reading.AS_SHOWN -> tabs.getOrNull(selectedAt)
        reading == CYLTabPairing.Reading.APP_PAGES -> tabs.getOrNull(appBefore.indexOf(selected))
        else -> null
    }

    private fun wantedIndex(successor: Fragment?, viewControllers: List<Fragment>, places: IntArray, selectedAt: Int): Int =
        successor?.let { viewControllers.indexOf(it) }?.takeIf { it >= 0 } ?: if (selectedAt < 0) -1 else places.indexOf(selectedAt)

    private fun removeFragmentsNotIn(kept: List<Fragment>) {
        val removed = viewControllers.filter { it !in kept && it.isAdded }
        if (removed.isNotEmpty()) fragmentManager.beginTransaction().apply { removed.forEach { remove(it) } }.commitNowAllowingStateLoss()
    }

    // [EN] A tab stays disabled with its page, also with the page that replaces it; positions do not count. [CN] 禁用状态随页面保留（替换它的页面也一样），与位置无关。
    private fun itemsAfter(shown: List<Fragment>, replaced: Int?, tabs: List<Fragment>, pages: List<Fragment>): List<CYLTabBarItem> {
        val disabled = shown.filterIndexedTo(HashSet()) { index, _ -> tabBarItems.getOrNull(index)?.isEnabled == false }
        if (replaced != null && shown.getOrNull(replaced) in disabled) tabs.getOrNull(replaced)?.let { disabled.add(it) }
        return pages.indices.map { index ->
            makeItem(tabBarItemsAttributes.getOrNull(index) ?: emptyMap(), pages[index]).also { if (pages[index] in disabled) it.isEnabled = false }
        }
    }

    // [EN] In the app's order: tabs that share a page ID are given their pages in that order.
    // [CN] 按 App 顺序：共用页面 ID 的 Tab 按此顺序取回页面。
    private fun collectPagesByPageIdentifier() {
        pagesByPageIdentifier.clear()
        for (page in cyl_appTabs) {
            val entry = tabBarItemsAttributes.getOrNull(viewControllers.indexOf(page)) ?: emptyMap()
            CYLTabBarPageRegistry.pageIdentifierOfTab(entry)?.let { pagesByPageIdentifier.getOrPut(it) { ArrayList() } += page }
        }
    }

    private fun selectAfter(byIdentity: Boolean, wanted: Int, count: Int) {
        if (byIdentity && wanted >= 0) cyl_selectSilently(wanted) else if (selectedIndex >= count) selectedIndex = 0
    }

    private fun tellPagesHost(byIdentity: Boolean, shown: List<Fragment>) {
        if (byIdentity && viewControllers != shown && viewControllers.size == shown.size && viewControllers.toSet() == shown.toSet()) {
            cyl_pagesHost?.cyl_pagesDidMove(selectedIndex)
        } else {
            cyl_pagesHost?.cyl_pagesDidChange()
        }
    }

    private fun makeItem(attributes: Map<String, Any?>, page: Fragment?): CYLTabBarItem {
        val item = CYLTabBarItem(attributes)
        val styled = tabBar.cyl_styleConfiguration()
        // [EN] While a skin styles the bar, images are also looked up for its night mode (`drawable-night` resources). [CN] 皮肤设置 TabBar 样式时，图片也按其夜间模式查找（`drawable-night` 资源）。
        val imageContext = cyl_imageContext(styled)
        // [EN] `CYLTabBarItemDarkImage` / `CYLTabBarItemSelectedDarkImage` in night mode, as iOS picks them in Dark Mode. [CN] 夜间模式下使用 `CYLTabBarItemDarkImage` / `CYLTabBarItemSelectedDarkImage`，与 iOS 深色模式一致。
        val night = (styled.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) == android.content.res.Configuration.UI_MODE_NIGHT_YES
        val skin = page?.let { themedIcons[it] }
        // [EN] The value under `key` when the skin put it there. [CN] `key` 处由皮肤写入的值。
        fun skinValue(key: String): Any? = skin?.theme?.get(key)?.takeIf { attributes[key] === it }
        fun ownValue(key: String): Any? = if (skinValue(key) != null) skin?.own?.get(key) else attributes[key]
        imageValue(ownValue(CYLConstants.CYLTabBarItemImage), imageContext)?.let { item.image = it }
        imageValue(ownValue(CYLConstants.CYLTabBarItemSelectedImage), imageContext)?.let { item.selectedImage = it }
        if (night) {
            imageValue(ownValue(CYLConstants.CYLTabBarItemDarkImage), imageContext)?.let { item.image = it }
            imageValue(ownValue(CYLConstants.CYLTabBarItemSelectedDarkImage), imageContext)?.let { item.selectedImage = it }
        }
        // [EN] The skin's icons over the tab's own, as iOS sets them: without a normal icon that loads, the tab keeps its own in both
        //      states; a selected one that does not load shows the skin's normal one.
        // [CN] 皮肤图标覆盖 Tab 自身图标，与 iOS 的设置方式一致：普通状态图标加载失败时两种状态都保留自身图标；选中图标加载失败时显示皮肤的普通图标。
        fun skinImage(key: String, darkKey: String): android.graphics.drawable.Drawable? =
            (if (night) imageValue(skinValue(darkKey), imageContext) else null) ?: imageValue(skinValue(key), imageContext)
        val skinNormal = skinImage(CYLConstants.CYLTabBarItemImage, CYLConstants.CYLTabBarItemDarkImage)
        val normalGiven = skinValue(CYLConstants.CYLTabBarItemImage) != null
        if (skinNormal != null || !normalGiven) {
            val skinSelected = skinImage(CYLConstants.CYLTabBarItemSelectedImage, CYLConstants.CYLTabBarItemSelectedDarkImage)
                ?: skinNormal?.takeIf { skinValue(CYLConstants.CYLTabBarItemSelectedImage) != null }
            skinNormal?.let { item.image = it }
            skinSelected?.let { item.selectedImage = it }
            item.cyl_themeIcons = listOfNotNull(skinNormal, skinSelected)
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

    /**
     * [EN] A touch while the card or the sheet is up only closes it (a finger that rested on a tab while another opened the sheet too). A call
     *      from code does not ask this. [CN] 卡片或面板打开时的触摸只关闭它（包括一根手指停在 Tab 上时另一根手指打开面板）。代码调用不经过这里。
     */
    internal fun cyl_closesOnly(): Boolean {
        if (cyl_tabCard?.isShowing == true) { cyl_tabCard?.dismiss(); return true }
        if (cyl_moreSheetInstance?.isShowing == true) { cyl_moreSheetInstance?.dismiss(); return true }
        return false
    }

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
        if (cyl_interceptLoginIfNeededForViewController(page) { loggedIn ->
                // [EN] The login may have changed the order: the tapped page is selected where it is now. [CN] 登录可能改变了顺序：按所点页面现在的位置选中。
                val at = viewControllers.indexOf(page).takeIf { it >= 0 } ?: index
                if (loggedIn) selectIndexFromTap(at, tabBar.cyl_tabBarButtonWithTabIndex(at) ?: button, page)
            }) return
        val at = viewControllers.indexOf(page).takeIf { it >= 0 } ?: index
        selectIndexFromTap(at, tabBar.cyl_tabBarButtonWithTabIndex(at) ?: button, page)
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

    /**
     * [EN] The long press callbacks, as before. For "More" the control is the "More" button: its `index` is -1 and the view controller is null.
     * [CN] 长按回调，与之前相同。对「更多」来说，控件是「更多」按钮：其 `index` 为 -1，view controller 为 null。
     */
    private fun cyl_fireLongPressCallbacks(control: View, page: Fragment?) {
        // [EN] The library "More" is no tab item: the item gesture receivers hear nothing from it (docs/Tab-Card.md).
        // [CN] 库的「更多」不是 Tab 项：item 手势接收者不会收到它的任何回调（docs/Tab-Card.md）。
        val isItem = control !== tabBar.cyl_moreButton
        cyl_didLongPressControlBlock?.invoke(this, control)
        if (isItem) cyl_tabBarItemGestureHandler?.invoke(this, CYLEnums.CYLTabBarItemGesture.LongPress, control, page)
        delegate?.tabBarController_didLongPressControl(this, control)
        if (isItem) delegate?.tabBarController_didRecognizeTabBarItemGesture(this, CYLEnums.CYLTabBarItemGesture.LongPress, control, page)
    }

    /**
     * [EN] Whether the app listens for a long press: a callback, the gesture handler, a rows supplier, or a delegate (a delegate counts as
     *      listening for its callbacks). Without a listener the hold on a tab, or on the "More" of a bar
     *      without the symmetric layout, works as in the previous release: no callback and no card, the lift in place is no tap, and a slide of more than 48 dp swipes.
     * [CN] App 是否在监听长按：回调、手势处理器、行的提供者或代理（代理视为在监听其回调）。没有监听者时，按住 Tab，或非对称 TabBar 的「更多」，表现
     *      与上一个版本相同：没有回调与卡片，原地抬起不是点击，滑动超过 48 dp 则为滑动。
     */
    internal fun cyl_hasLongPressListener(): Boolean =
        cyl_didLongPressControlBlock != null || cyl_tabBarItemGestureHandler != null || cyl_itemsForLongPressControlBlock != null || delegate != null

    /**
     * [EN] A long press on the library "More": the callbacks fire, then the card of the folded tabs opens (docs/Tab-Card.md). Nothing
     *      is selected by the hold or its lift, and no sheet opens.
     * [CN] 长按库的「更多」：回调照常触发，然后打开折叠 Tab 的卡片（docs/Tab-Card.md）。按住与抬起都不选中任何项，也不弹出面板。
     */
    internal fun cyl_moreButtonLongPressed(button: CYLTabBarItemButton) {
        cyl_fireLongPressCallbacks(button, null)
        if (!tabBar.cyl_keepsItemsSymmetric() || cyl_moreSheetInstance?.isShowing == true) return
        if (cyl_card.isShowing) { cyl_card.dismiss(); return }
        val folded = tabBar.tabBarButtonArray.drop(tabBar.cyl_visibleTabCount)
        if (folded.isEmpty()) return
        val identifiers = cyl_tabBarItemIdentifiers
        val pages = folded.map { viewControllers.getOrNull(it.index) }
        val rows = folded.map { tab ->
            val item = tab.item
            CYLTabCardRow(
                CYLTabCardItem(identifiers.getOrNull(tab.index) ?: tab.index.toString(), cyl_rowTitle(item), item.image,
                    showsUnreadDot = tab.cylIsShowBadge(), isEnabled = item.isEnabled),
                checked = tab.index == selectedIndex && !tabBar.plusButtonActive,
                label = item.accessibilityLabel,
            )
        }
        val shown = cyl_card.show(
            rows, button, cyl_cardHoles(), tabBar.cyl_cardColors(), tabBar.cyl_isRightToLeftLayout,
            { position -> pages.getOrNull(position)?.let { cyl_selectFoldedTab(it) } },
            {
                tabBar.cyl_moreCardOpen = false
                cyl_overlayDidChange()
            },
        )
        cyl_overlayDidChange()
        // [EN] "More" looks selected while its card is open. [CN] 卡片打开期间「更多」显示为选中。
        tabBar.cyl_moreCardOpen = shown
        if (shown) cyl_playCardOpenHaptic()
    }

    /**
     * [EN] A long press on the plus button. With a rows block the callbacks fire with the plus button as the control (no view controller),
     *      then the block is asked once, and the lift that follows is swallowed. With a delegate and no block the delegate is asked first,
     *      once: null means this is no long press, as in the previous release (no callback, the lift clicks); a list, also an empty one,
     *      fires the callbacks, shows its rows if it has any and swallows the lift (docs/Tab-Card.md). Returns whether the lift is swallowed.
     * [CN] 长按 PlusButton。设置了 rows block 时，先以 PlusButton 为控件触发回调（没有 view controller），再询问 block 一次，随后的抬起被吞掉。
     *      只有代理、没有 block 时，先询问代理一次：null 表示这不是长按，与上一个版本相同（没有回调，抬起即点击）；返回列表（空列表也算）则触发回调、
     *      有行就显示并吞掉抬起（docs/Tab-Card.md）。返回值表示抬起是否被吞掉。
     */
    internal fun cyl_plusButtonLongPressed(plus: CYLPlusButton): Boolean {
        val block = cyl_itemsForLongPressControlBlock
        val answered = if (block != null) null else delegate?.tabBarController_itemsForLongPressControl(this, plus) ?: return false
        cyl_fireLongPressCallbacks(plus, null)
        if (cyl_card.isShowing) { cyl_card.dismiss(); return true }
        val items = if (block != null) block(this, plus) else answered
        if (!items.isNullOrEmpty()) cyl_showLongPressCard(items, plus)
        return true
    }

    // [EN] The text of a folded tab's row. Never the generated identifier, which is a class name.
    // [CN] 折叠 Tab 所在行的文字。绝不使用自动生成的标识（它是类名）。
    private fun cyl_rowTitle(item: CYLTabBarItem): String = item.title ?: item.accessibilityLabel ?: item.cyl_tabBarItemIdentifier ?: ""

    /**
     * [EN] The rows for a long press on `control`: the block when one is set (it wins even when it returns null), else the delegate. [CN] 长按 `control` 时的各行：设置了 block 时用它（即使返回 null 也以它为准），否则问代理。
     */
    private fun cyl_itemsFor(control: View): List<CYLTabCardItem>? {
        val block = cyl_itemsForLongPressControlBlock
        return if (block != null) block(this, control) else delegate?.tabBarController_itemsForLongPressControl(this, control)
    }

    internal fun cyl_tabButtonLongPressed(button: CYLTabBarItemButton) {
        cyl_fireLongPressCallbacks(button, viewControllers.getOrNull(button.index))
        // [EN] The callbacks above fire first and as before; then the items are asked for. A second long press closes the card. [CN] 以上回调先触发且与之前相同；然后才询问 items。再次长按会关闭卡片。
        if (cyl_card.isShowing) { cyl_card.dismiss(); return }
        val items = cyl_itemsFor(button)
        if (!items.isNullOrEmpty()) cyl_showLongPressCard(items, button)
    }

    internal fun cyl_tabButtonSwiped(button: CYLTabBarItemButton, toLeft: Boolean) {
        val gesture = if (toLeft) CYLEnums.CYLTabBarItemGesture.SwipeLeft else CYLEnums.CYLTabBarItemGesture.SwipeRight
        cyl_tabBarItemGestureHandler?.invoke(this, gesture, button, viewControllers.getOrNull(button.index))
        delegate?.tabBarController_didRecognizeTabBarItemGesture(this, gesture, button, viewControllers.getOrNull(button.index))
        // [EN] Reported only: a swipe on the bar never switches the tab (docs/Tab-Bar-Scroll.md, P0). [CN] 仅上报：在 TabBar 上滑动从不切换 Tab（docs/Tab-Bar-Scroll.md 的 P0）。
    }

    // MARK: - Swiping between pages (Android only) 滑动翻页（仅 Android）

    /**
     * [EN] Android only (no iOS counterpart; adapted from QMUITabSegment with ViewPager): a horizontal drag on the pages moves
     *      to the neighbor tab, with the pages, the indicator (`CYLTabBar.cyl_indicator`) and the titles following the finger.
     *      Default false. Selecting this way tells the delegate as a tap does (`didSelectViewController`, `didSelectControl`),
     *      without the tap animation. `cyl_swipeToSwitchTabEnabled` turns the same swipe on; either switch is enough. Which page
     *      a swipe reaches follows docs/Tab-Bar-Scroll.md, Part 2: a tab that cannot be selected is passed over, and a tab that
     *      needs a login asks for it when the finger lifts after a real swipe, while the page stays. See docs/Android-Library.md.
     * [CN] 仅 Android（iOS 无对应 API；改编自 QMUITabSegment 配合 ViewPager）：在页面上横向拖动切换到相邻 Tab，页面、指示条（`CYLTabBar.cyl_indicator`）
     *      与标题跟随手指。默认 false。以此方式选中时与点击一样通知代理（`didSelectViewController`、`didSelectControl`），但没有点击动画。
     *      `cyl_swipeToSwitchTabEnabled` 开启的是同一个滑动，任一开关即可。滑动到达哪个页面按 docs/Tab-Bar-Scroll.md 第 2 部分：不能选中的 Tab 被跳过；
     *      需要登录的 Tab 在真正滑动后抬起手指时请求登录，页面保持不动。见 docs/Android-Library.md。
     */
    var cyl_swipesBetweenPages: Boolean = false

    /**
     * [EN] The page at `index` when a gesture may select it (as a tap would), added or not. [CN] 手势可以选中（与点击一样）时返回第 `index` 个页面，无论是否已添加。
     */
    internal fun cyl_gestureSelectablePage(index: Int): Fragment? {
        val page = viewControllers.getOrNull(index) ?: return null
        if (tabBar.plusButtonActive || tabBarItems.getOrNull(index)?.isEnabled == false) return null
        val delegate = delegate
        if (delegate?.tabBarController_shouldPerformCustomActionForViewController(this, page) ?: cyl_isCustomActionTabViewController(page)) return null
        if (!cyl_loggedIn && (delegate?.tabBarController_requiresLoginToSelectViewController(this, page) ?: cyl_isLoginRequiredForViewController(page))) return null
        if (delegate?.tabBarController_shouldSelectViewController(this, page) == false) return null
        return page
    }

    // MARK: - The stops of a swipe (docs/Tab-Bar-Scroll.md, Part 2) 滑动的停靠点

    /**
     * [EN] What is selected now: a tab's index, or the plus button while its page shows. [CN] 当前选中项：Tab 下标，PlusButton 页面显示时为 PlusButton。
     */
    internal val cyl_currentStop: Int get() = if (tabBar.plusButtonActive && tabBar.plusButton != null) CYLTabBarScrollLayout.PLUS_STOP else selectedIndex

    /**
     * [EN] Where a swipe or a step goes: a tab, a tab that needs a login first, or the plus button's page. [CN] 滑动或步进的目标：Tab、需要先登录的 Tab，或 PlusButton 页面。
     */
    internal sealed class CYLSwipeTarget {
        data class Tab(val index: Int, val page: Fragment) : CYLSwipeTarget()
        data class Login(val index: Int, val page: Fragment) : CYLSwipeTarget()
        object Plus : CYLSwipeTarget()
    }

    /**
     * [EN] The target `step` places from `from` in the bar's order (docs/Tab-Bar-Scroll.md, P1 to P6). Passed over, by stepping
     *      again: a disabled tab or plus button, a plus button without a page, a placeholder, a tab with a custom action and a tab
     *      that `shouldSelect` refuses. A tab that needs a login ends the search. Null at the ends.
     *      `answers` keeps what was answered for a tab, so one swipe asks the app once; null in it: passed over.
     * [CN] 按 TabBar 顺序从 `from` 起走 `step` 个位置的目标（docs/Tab-Bar-Scroll.md 的 P1 至 P6）。以下项被跳过（再走一步）：禁用的 Tab 或 PlusButton、
     *      没有页面的 PlusButton、占位页、有自定义动作的 Tab、`shouldSelect` 拒绝的 Tab。需要登录的 Tab 结束查找。到头时为 null。
     *      `answers` 保存对每个 Tab 的回答，使一次滑动只询问 App 一次；其中的 null 表示跳过。
     */
    internal fun cyl_swipeTarget(
        step: Int,
        from: Int = cyl_currentStop,
        answers: MutableMap<Fragment, CYLSwipeTarget?> = HashMap(),
        plusHasPage: () -> Boolean = ::cyl_plusButtonHasSelectablePage,
    ): CYLSwipeTarget? {
        if (step == 0) return null
        val order = tabBar.cyl_swipeOrder(viewControllers.size).filter {
            it != CYLTabBarScrollLayout.PLUS_STOP || it == from || (tabBar.plusButton?.isEnabled == true && plusHasPage())
        }
        var at = order.indexOf(from).takeIf { it >= 0 } ?: return null
        while (true) {
            at += step
            val stop = order.getOrNull(at) ?: return null
            if (stop == CYLTabBarScrollLayout.PLUS_STOP) return CYLSwipeTarget.Plus
            val page = viewControllers.getOrNull(stop) ?: continue
            if (tabBarItems.getOrNull(stop)?.isEnabled == false) continue
            if (!answers.containsKey(page)) answers[page] = cyl_swipeAnswer(stop, page)
            answers[page]?.let { return it }
        }
    }

    private fun cyl_swipeAnswer(index: Int, page: Fragment): CYLSwipeTarget? {
        if (page is CYLTabBarPagePlaceholder || page.cyl_isPendingPage) return null
        val delegate = delegate
        if (delegate?.tabBarController_shouldPerformCustomActionForViewController(this, page) ?: cyl_isCustomActionTabViewController(page)) return null
        if (!cyl_loggedIn && (delegate?.tabBarController_requiresLoginToSelectViewController(this, page) ?: cyl_isLoginRequiredForViewController(page))) {
            return CYLSwipeTarget.Login(index, page)
        }
        if (delegate?.tabBarController_shouldSelectViewController(this, page) == false) return null
        return CYLSwipeTarget.Tab(index, page)
    }

    /**
     * [EN] A swipe reached a tab that needs a login: it is asked for as after a tap, and the tab is selected if it succeeds. [CN] 滑动到达需要登录的 Tab：像点击后一样请求登录，成功后选中该 Tab。
     */
    internal fun cyl_loginAfterSwipe(index: Int, page: Fragment) {
        // [EN] The login may have changed the order or removed the page: it is selected where it is now, or not at all.
        // [CN] 登录可能改变了顺序或移除了页面：按页面现在的位置选中，页面已移除时不选中。
        val select = { cyl_selectIndexFromSwipe(viewControllers.indexOf(page)) }
        if (!cyl_interceptLoginIfNeededForViewController(page) { loggedIn -> if (loggedIn) select() }) select()
    }

    internal fun cyl_plusButtonHasSelectablePage(): Boolean {
        val provider = tabBar.plusButton?.provider ?: CYLPlusButton.providerForTabBarContext(context) ?: return false
        return provider.shouldSelectPlusChildViewController() && provider.plusChildViewController() != null
    }

    private fun cyl_plusPages(): List<Fragment> = fragmentManager.fragments.filter { it.tag == "$fragmentTag-plus" }

    /**
     * [EN] The page on screen: the plus button's or the selected tab's. [CN] 屏幕上的页面：PlusButton 的或选中 Tab 的。
     */
    internal fun cyl_shownPage(): Fragment? = if (tabBar.plusButtonActive) cyl_plusPages().lastOrNull { !it.isHidden } else selectedViewController

    /**
     * [EN] The page the plus button's provider gives now, as a tap takes it, or null. [CN] PlusButton 提供者当前给出的页面（与点击取用的相同），没有时为 null。
     */
    internal fun cyl_swipePlusPage(): Fragment? {
        val provider = tabBar.plusButton?.provider ?: CYLPlusButton.providerForTabBarContext(context) ?: return null
        return if (provider.shouldSelectPlusChildViewController()) provider.plusChildViewController() else null
    }

    /**
     * [EN] A cancelled swipe takes away a plus page it added. [CN] 取消的滑动移除它添加的 PlusButton 页面。
     */
    internal fun cyl_removePageAfterSwipe(page: Fragment) {
        cyl_commitAfterSwipe { remove(page) }
    }

    // [EN] After the state is saved nothing may run at once: the change is queued, not dropped. [CN] 状态保存后不能立即执行事务：改为排队，而不是丢弃。
    private fun cyl_commitAfterSwipe(change: androidx.fragment.app.FragmentTransaction.() -> Unit) {
        if (fragmentManager.isDestroyed) return
        val transaction = fragmentManager.beginTransaction().apply(change)
        if (fragmentManager.isStateSaved) transaction.commitAllowingStateLoss() else transaction.commitNowAllowingStateLoss()
    }

    /**
     * [EN] A swipe ended on the plus button's page: selected as by a tap, without the tap animation. [CN] 滑动停在 PlusButton 页面：与点击一样选中，但没有点击动画。
     */
    internal fun cyl_selectPlusPageFromSwipe(page: Fragment) {
        val plusButton = tabBar.plusButton ?: return
        cyl_selectPlusPage(plusButton, page)
        if (plusButton.reportsTapsToDelegate) delegate?.tabBarController_didSelectControl(this, plusButton)
    }

    /**
     * [EN] Shows a page that has no view yet (a detached tab) under the selected one, for a swipe. [CN] 为滑动显示一个还没有视图的页面（被分离的 Tab）。
     */
    internal fun cyl_showPageForSwipe(page: Fragment): View? {
        if (!pagesContainer.isAttachedToWindow || fragmentManager.isDestroyed || fragmentManager.isStateSaved) return null
        val transaction = fragmentManager.beginTransaction()
        // [EN] A tab unloaded by a memory warning is detached; the only page never added is the plus button's. [CN] 内存警告卸载的 Tab 处于分离状态；从未添加过的页面只会是 PlusButton 的页面。
        if (page.isDetached) transaction.attach(page)
        else if (!page.isAdded) transaction.add(pagesContainer.id, page, "$fragmentTag-plus")
        transaction.show(page).commitNowAllowingStateLoss()
        return page.view
    }

    internal fun cyl_hidePageAfterSwipe(page: Fragment) {
        cyl_commitAfterSwipe { hide(page) }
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
     * [EN] Android only (no iOS counterpart; UIKit always adds "More" on iOS): true lifts the limit on the tabs the bar shows, so
     *      there is no "More" for a count that does not fit. Default false, as on iOS: with more than five tabs (a plus button with
     *      its own page counts as one, as it is one of UIKit's view controllers), the bar shows the first four (three with such a plus
     *      button) and "More", whose page (`cyl_moreViewController`) lists the others. That is the rule of the previous release, and it
     *      still holds with no plus button and with `keepsTabBarItemsSymmetric()` false. With a plus button that keeps the bar
     *      symmetric (the default) and no plus page, six or more tabs show three tabs and "More"; five tabs fold too; the two sides of
     *      the bar always show the same number of items, whether the count of tabs is odd or even. The scrollable mode
     *      (`CYLTabBar.cyl_scrollMode`) shows every tab without the symmetric layout; in the fixed mode this setting does not opt out of it: only
     *      `keepsTabBarItemsSymmetric()` false does. Configuration key: `CYLTabBarControllerShowsAllTabs`. See docs/Android-Library.md
     *      and docs/PlusButton-Symmetry.md, "What changes for existing apps".
     * [CN] 仅 Android（iOS 无对应 API；iOS 上 UIKit 总会加入「更多」）：true 时取消 TabBar 显示 Tab 数的限制，放不下时不再出现「更多」。默认 false，
     *      与 iOS 一致：超过 5 个 Tab（有自己页面的 PlusButton 算一个，因为它是 UIKit 的一个视图控制器）时，TabBar 显示前四个（有这种 PlusButton 时为三个）
     *      与「更多」，其页面（`cyl_moreViewController`）列出其余 Tab。这是上一个版本的规则，没有 PlusButton 或 `keepsTabBarItemsSymmetric()`
     *      返回 false 时仍然如此。有保持 TabBar 对称的 PlusButton（默认）且没有 PlusButton 页面时，6 个及以上的 Tab 显示三个 Tab 与「更多」，
     *      5 个 Tab 同样折叠；无论 Tab 数为奇数还是偶数，TabBar 两侧显示的项数总是相同。滚动模式（`CYLTabBar.cyl_scrollMode`）显示全部 Tab 且不使用对称布局；
     *      固定模式下此设置不会关闭对称，只有 `keepsTabBarItemsSymmetric()` 返回 false 才会。配置键：`CYLTabBarControllerShowsAllTabs`。见 docs/Android-Library.md 与
     *      docs/PlusButton-Symmetry.md 的「What changes for existing apps」。
     */
    var cyl_showsAllTabs: Boolean = false
        set(value) {
            if (field == value) return
            field = value
            tabBar.cyl_updateMoreButton()
            commitPages()
            cyl_refreshTabOrder()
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
     * [EN] The tab bar worked out whether "More" exists and which tabs are under it (`CYLTabBar.cyl_updateMoreButton`, from the
     *      layout function `CYLPlusButtonLayout`). When "More" is gone while its list shows (a change of the tab count or of the fold),
     *      the list goes and the selected tab's page comes back; while it stays, its list shows the tabs under it now.
     * [CN] TabBar 已确定「更多」是否存在以及其下是哪些 Tab（`CYLTabBar.cyl_updateMoreButton`，来自布局函数 `CYLPlusButtonLayout`）。
     *      「更多」消失而其列表仍显示时（Tab 数或折叠变化），列表随之关闭，选中 Tab 的页面重新显示；「更多」仍在时，其列表显示当前其下的 Tab。
     */
    internal fun cyl_moreDidChange(hasMore: Boolean) {
        // [EN] A card lists the tabs (or sits above a tab) as they were: it closes when the tabs change. [CN] 卡片列出的是之前的 Tab（或位于某个 Tab 之上）：Tab 变化时卡片关闭。
        cyl_tabCard?.dismiss(animated = false)
        if (!hasMore) {
            if (cyl_isMoreSelected) {
                cyl_isMoreSelected = false
                commitPages()
            }
        } else {
            (moreList)?.cyl_reloadRows()
        }
    }

    internal fun cyl_reloadMoreList() { moreList?.cyl_reloadRows() }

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

    // MARK: - The More sheet (docs/More-Sheet.md) 「更多」面板

    private var cyl_moreSheetInstance: CYLMoreSheet? = null

    /**
     * [EN] The sheet, for tests. [CN] 面板，供测试使用。
     */
    internal val cyl_moreSheet: CYLMoreSheet get() = cyl_moreSheetInstance ?: CYLMoreSheet(activity).also { cyl_moreSheetInstance = it }

    /**
     * [EN] The bar left the window: the sheet goes without applying anything. [CN] 栏离开了窗口：直接移除面板，不应用任何内容。
     */
    internal fun cyl_discardMoreSheet() {
        cyl_moreSheetInstance?.discard(restoreFocus = false)
    }

    // [EN] The sheet ended: the page of the chosen row, else of `position` among the folded tabs. [CN] 面板结束：所选行的页面，否则为折叠 Tab 中第 `position` 个。
    private fun moreSheetDidFinish(order: List<String>?, chosen: Fragment?, position: Int?, folded: List<Fragment>, focusedBefore: View?) {
        val page = chosen ?: position?.let { folded.getOrNull(it) }
        // [EN] The new order first, also when no row was chosen. [CN] 先应用新顺序，未选行时也一样。
        if (order != null) cyl_applyTabOrder(order)
        cyl_focusMoreButton(focusedBefore)
        if (page != null && (page !== selectedViewController || cyl_isMoreSelected || tabBar.plusButtonActive)) cyl_selectFoldedTab(page)
    }

    /**
     * [EN] The sheet of a tap on the library "More". It selects and reports nothing. Nothing opens while the card or the sheet is
     *      up (the lift after a long press on "More" arrives with the card shown).
     * [CN] 点击库的「更多」弹出的面板。不选中、不上报任何内容。卡片或面板显示时不打开（长按「更多」后的抬起发生在卡片显示时）。
     */
    internal fun cyl_presentMoreSheet(): Boolean {
        if (cyl_tabCard?.isShowing == true || cyl_moreSheetInstance?.isShowing == true) return false
        // [EN] A card still fading out is ended first, so the sheet does not record what the card has blocked. [CN] 先结束仍在淡出的卡片，避免面板把卡片的屏蔽状态当作原值记录。
        cyl_tabCard?.dismiss(animated = false)
        if (!tabBar.cyl_keepsItemsSymmetric()) return false
        // [EN] Another bar with this key may have saved a newer order: show it first, so a move here does not overwrite it.
        // [CN] 使用同一键的另一个栏可能保存了更新的顺序：先显示它，避免在此的移动将其覆盖。
        if (!cyl_tabOrderStorageKey.isNullOrEmpty()) cyl_moveTabs(cyl_orderedTabs(viewControllers, tabBarItemsAttributes))
        val tabs = viewControllers
        val slots = tabBar.cyl_visibleTabCount
        val identifiers = cyl_explicitIdentifiers(tabBarItemsAttributes, tabs.size)
        val reorderable = cyl_moreSheetReorderingEnabled && !cyl_keepsAppTabOrder && CYLMoreSheetOrder.eligible(identifiers) &&
            cyl_appTabs.size == tabs.size && cyl_appTabs.toSet() == tabs.toSet()
        if (!reorderable) android.util.Log.d("CYLTabBarController", "The More sheet cannot reorder: reordering is off or a tab lacks its own identifier.")
        fun entry(index: Int): CYLMoreSheetEntry {
            val button = tabBar.cyl_tabBarButtonWithTabIndex(index)
            val item = tabBarItems[index]
            val badge = button?.cylBadgeState?.badge?.takeIf { button.cylIsShowBadge() }
            val title = cyl_rowTitle(item)
            return CYLMoreSheetEntry(title, item.image, badge != null, badge?.contentDescription, index == selectedIndex && !tabBar.plusButtonActive,
                item.accessibilityLabel ?: title, item.isEnabled)
        }
        val folded = tabs.drop(slots)
        val content = if (!reorderable) {
            CYLMoreSheetContent((slots until tabs.size).map(::entry))
        } else {
            val byTab = identifiers.filterNotNull()
            CYLMoreSheetContent(tabs.indices.map(::entry), byTab, cyl_appTabs.map { byTab[tabs.indexOf(it)] }, slots, CYLMoreSheetOrder.effectiveLocked(1, slots, tabs.size))
        }
        val rtl = tabBar.cyl_isRightToLeftLayout
        val focusedBefore = activity.window.decorView.findFocus()
        val sheet = cyl_moreSheet
        sheet.onClosed = { cyl_overlayDidChange() }
        val opened = sheet.show(content, rtl, CYLUserInterface.isDark(activity), { before, order -> cyl_didMoveTabs(before, order, content.current) }, onFinish = { order, chosen, position ->
            moreSheetDidFinish(order, chosen?.let { tabs.getOrNull(identifiers.indexOf(it)) }, position.takeIf { chosen == null }, folded, focusedBefore)
        })
        cyl_overlayDidChange()
        return opened
    }

    /**
     * [EN] The sheet or the card opened or went: while one is up, a swipe between the pages (the library's or a pager's) does not move them.
     * [CN] 面板或卡片打开或消失：打开期间，页面间的滑动（库自带的或翻页控件的）不移动页面。
     */
    private fun cyl_overlayDidChange() {
        val up = cyl_tabCard?.isShowing == true || cyl_moreSheetInstance?.isShowing == true
        if (up) (pagesContainer as? CYLTabBarPagesContainer)?.cylCancelSwipe()
        if (up) tabBar.cyl_stopScrolling() else tabBar.cyl_resumeScrolling()
        (cyl_pagesHost as? CYLViewPager2Host)?.cyl_setOverlayShowing(up)
    }

    // [EN] A wrong value is logged and the default stays. [CN] 错误的值记录日志并保持默认值。
    private fun <T> readScrollValue(configuration: Map<*, *>, key: String, read: (Any?) -> T?): T? {
        val value = configuration[key] ?: return null
        return read(value) ?: null.also { android.util.Log.w("CYLTabBarController", "$key: \"$value\" is not a valid value; the default is used.") }
    }

    internal val cyl_isOverlayShowing: Boolean get() = cyl_tabCard?.isShowing == true || cyl_moreSheetInstance?.isShowing == true

    /**
     * [EN] The focus of a screen reader and of the keyboard returns to "More", as after the card; it would otherwise start from the
     *      top of the window.
     * [CN] 读屏与键盘焦点回到「更多」，与卡片相同；否则会从窗口顶部重新开始。
     */
    @SuppressLint("AccessibilityFocus")
    private fun cyl_focusMoreButton(focusedBefore: View? = null) {
        val more = tabBar.cyl_moreButton ?: return
        // [EN] A view outside the bar that had the input focus before the sheet keeps it. [CN] 面板打开前持有输入焦点的 TabBar 之外的视图保留焦点。
        val keeps = focusedBefore != null && focusedBefore.isAttachedToWindow && generateSequence(focusedBefore.parent) { it.parent }.none { it === tabBar }
        if (!keeps) more.requestFocus()
        more.performAccessibilityAction(android.view.accessibility.AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
    }

    /**
     * [EN] A row of the sheet: login, custom action, `shouldSelect`, selection, `didSelect`; no `didSelectControl`. [CN] 面板中的一行：登录检查、自定义动作、`shouldSelect`、选中、`didSelect`；不回调 `didSelectControl`。
     */
    private fun cyl_selectFoldedTab(page: Fragment) {
        val at = viewControllers.indexOf(page)
        // [EN] A disabled tab is refused first: no login, custom action or `shouldSelect` runs, and nothing is reported. [CN] 首先拒绝禁用的 Tab：不执行登录、自定义动作与 `shouldSelect`，也不上报任何内容。
        if (at < 0 || tabBarItems.getOrNull(at)?.isEnabled == false) return
        val delegate = delegate
        // [EN] In the order of docs/More-Sheet.md, "Choosing a row": login first. [CN] 按 docs/More-Sheet.md「Choosing a row」的顺序：先检查登录。
        val select = select@{
            if (delegate?.tabBarController_shouldPerformCustomActionForViewController(this, page) ?: cyl_isCustomActionTabViewController(page)) {
                cyl_customActionBlock?.invoke(this, page) ?: delegate?.tabBarController_performCustomActionForViewController(this, page)
                return@select
            }
            if (delegate?.tabBarController_shouldSelectViewController(this, page) == false) return@select
            val index = viewControllers.indexOf(page)
            if (index >= 0) {
                selectedIndex = index
                cyl_playTabButtonTapFeedback()
                delegate?.tabBarController_didSelectViewController(this, page)
            }
        }
        if (cyl_interceptLoginIfNeededForViewController(page) { loggedIn -> if (loggedIn) select() }) return
        select()
    }

    /**
     * [EN] A tap on "More": its list, as UIKit's More tab. [CN] 点击「更多」：显示其列表，与 UIKit 的 More Tab 一致。
     */
    internal fun cyl_moreButtonTapped(button: CYLTabBarItemButton) {
        // [EN] A tap on "More" while a card is open only closes the card. [CN] 卡片打开时点击「更多」只会关闭卡片。
        if (cyl_tabCard?.isShowing == true) { cyl_tabCard?.dismiss(); return }
        // [EN] The library's own "More" (symmetric bar with a plus button) shows the sheet and selects nothing. [CN] 库自己的「更多」（带 PlusButton 的对称栏）弹出面板，不选中任何项。
        if (tabBar.cyl_keepsItemsSymmetric()) { cyl_presentMoreSheet(); return }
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

    /**
     * [EN] The tab card in use (docs/Tab-Card.md): created with the first card, one per controller. [CN] 使用中的 Tab 卡片（docs/Tab-Card.md）：第一次使用时创建，每个控制器一个。
     */
    internal val cyl_card: CYLTabCard get() = cyl_tabCard ?: CYLTabCard(activity).also { cyl_tabCard = it }
    private var cyl_tabCard: CYLTabCard? = null

    /**
     * [EN] Closes the tab card if one is open. [CN] 如果有 Tab 卡片打开则关闭。
     */
    internal fun cyl_dismissTabCard(animated: Boolean = true) { cyl_tabCard?.dismiss(animated) }

    /**
     * [EN] Whether a tab card is open now. [CN] 当前是否有 Tab 卡片打开。
     */
    val cyl_isTabCardShowing: Boolean get() = cyl_tabCard?.isShowing == true

    /**
     * [EN] The haptic when a card opens: only when the app turned the library's tab haptics on. [CN] 卡片打开时的触觉反馈：仅当应用开启了库的 Tab 触觉反馈。
     */
    private fun cyl_playCardOpenHaptic() {
        if (cyl_tabButtonHapticFeedbackEnabled) cyl_cardHaptic(tabBar, cyl_hapticConstant())
    }

    /**
     * [EN] The haptic of the tab taps: the light style is a key tap, the others a long press. The card uses the same one. [CN] Tab 点击的触感：轻触样式为按键点按，其余为长按。卡片使用相同的触感。
     */
    private fun cyl_hapticConstant(): Int =
        if (cyl_tabButtonHapticFeedbackStyle == CYLEnums.CYLImpactFeedbackStyle.Light) HapticFeedbackConstants.KEYBOARD_TAP else HapticFeedbackConstants.LONG_PRESS

    /**
     * [EN] Plays the haptic of an opening card (a test replaces it to see when and which). [CN] 播放卡片打开时的触觉反馈（测试会替换它以观察何时、何种）。
     */
    internal var cyl_cardHaptic: (View, Int) -> Unit = { view, type -> view.performHapticFeedback(type) }

    /**
     * [EN] The views that stay above the card's veil: the bar and the plus button (which rises above it). [CN] 保持在卡片蒙层之上的视图：TabBar 与 PlusButton（它凸出于 TabBar 之上）。
     */
    private fun cyl_cardHoles(): List<View> = listOfNotNull(tabBar, tabBar.plusButton)

    /**
     * [EN] The card of a long press: the rows the app supplied, above the pressed control; a row's action runs after the card is gone.
     * [CN] 长按的卡片：App 提供的各行，位于被按住的控件之上；某一行的 action 在卡片消失之后执行。
     */
    private fun cyl_showLongPressCard(items: List<CYLTabCardItem>, control: View) {
        // [EN] A control still held when the sheet opened gets no card over it. [CN] 面板打开时仍被按住的控件，不在面板上弹出卡片。
        if (cyl_moreSheetInstance?.isShowing == true) return
        // [EN] The choice is read from the rows that were drawn: the app's list may have changed since. [CN] 从绘制出的行中读取选择：App 的列表之后可能已改变。
        val rows = items.map { CYLTabCardRow(it) }
        val shown = cyl_card.show(
            rows, control, cyl_cardHoles(), tabBar.cyl_cardColors(), tabBar.cyl_isRightToLeftLayout,
            { position -> rows.getOrNull(position)?.item?.takeIf { it.isEnabled }?.let { chosen -> chosen.action?.invoke(chosen) } },
            { cyl_overlayDidChange() },
        )
        cyl_overlayDidChange()
        if (shown) cyl_playCardOpenHaptic()
    }

    internal fun cyl_plusButtonTapped(plusButton: CYLPlusButton) {
        val provider = plusButton.provider ?: CYLPlusButton.providerForTabBarContext(context) ?: return
        val child = provider.plusChildViewController()
        if (child != null && provider.shouldSelectPlusChildViewController() && pagesContainer.isAttachedToWindow) cyl_selectPlusPage(plusButton, child)
        cyl_playTabButtonAnimationForControl(plusButton)
        cyl_playTabButtonTapFeedback()
        // [EN] `reportsTapsToDelegate` false keeps the plus button out of `didSelectControl`, as on iOS.
        // [CN] `reportsTapsToDelegate` 为 false 时 PlusButton 不进入 `didSelectControl`，与 iOS 相同。
        if (plusButton.reportsTapsToDelegate) delegate?.tabBarController_didSelectControl(this, plusButton)
    }

    private fun cyl_selectPlusPage(plusButton: CYLPlusButton, child: Fragment) {
        val transaction = fragmentManager.beginTransaction()
        if (!child.isAdded) transaction.add(pagesContainer.id, child, "$fragmentTag-plus")
        for (page in viewControllers) if (page.isAdded) transaction.hide(page)
        // [EN] A provider may give another page than before: the earlier one leaves the screen. [CN] 提供者给出的页面可能与之前不同：之前的页面离开屏幕。
        for (other in cyl_plusPages()) if (other !== child && !other.isHidden) transaction.hide(other)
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
        cyl_restoreTabBarHiddenByScroll()
        delegate?.tabBarController_didSelectViewController(this, child)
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
        cyl_tabCard?.dismiss(animated = false)
        if (pagesFromPageIdentifiers) {
            val normalized = CYLTabBarConfiguration.cyl_normalizedConfiguration(mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to tabBarItemsAttributes))
            @Suppress("UNCHECKED_CAST")
            val given = (normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as? List<Map<String, Any?>>)?.filter { it.isNotEmpty() && it[CYLTabBarConfiguration.EXCLUDED_KEY] != true } ?: emptyList()
            val items = cyl_attributesInAppOrder(given)
            val skipped = ArrayList<CYLTabBarSkippedTab>()
            val kept = ArrayList<Map<String, Any?>>()
            val pages = cyl_pagesOfReload(items, kept, skipped)
            cyl_skippedTabs = skipped
            cyl_setTabs(pages, kept, byApp = true, paired = true)
            cyl_adoptPendingPages()
            return
        }
        val pages = if (cyl_appTabs.size == viewControllers.size && cyl_appTabs.toSet() == viewControllers.toSet()) cyl_appTabs else viewControllers
        cyl_setTabs(pages, cyl_attributesInAppOrder(tabBarItemsAttributes), byApp = false)
    }

    /**
     * [EN] The pages of a reload by page ID. On a bar never reordered, as before: the pages of an ID go to its tabs in order. On a reordered one
     *      each tab first gets the page it had, told by its identifier: the tabs that have one are looked up first, so a new tab cannot take it.
     * [CN] 按页面 ID 重新加载的页面。未重排过的栏与之前相同：同一 ID 的页面按顺序分给其 Tab。已重排的栏中，每个 Tab 先取回它原有的页面（按标识判断）：
     *      有原页面的 Tab 先查找，新 Tab 因而拿不走。
     */
    private fun cyl_pagesOfReload(items: List<Map<String, Any?>>, kept: MutableList<Map<String, Any?>>, skipped: MutableList<CYLTabBarSkippedTab>): List<Fragment> {
        fun lookUp(tabs: List<Map<String, Any?>>, into: MutableList<Map<String, Any?>>, reuse: Map<String, List<Fragment>>) =
            CYLTabBarPageRegistry.pagesOfTabs(tabs, cyl_pageRegistry, cyl_pageResolver, cyl_pageLookupOrder, into, skipped, reuse)
        if (viewControllers == cyl_appTabs) return lookUp(items, kept, pagesByPageIdentifier)
        val identifiers = cyl_explicitIdentifiers(tabBarItemsAttributes, viewControllers.size)
        val own = items.map { item ->
            val pool = CYLTabBarPageRegistry.pageIdentifierOfTab(item)?.let { pagesByPageIdentifier[it] }
            val identifier = item[CYLConstants.CYLTabBarItemIdentifier] as? String
            identifier?.let { viewControllers.getOrNull(identifiers.indexOf(it)) }?.takeIf { page -> pool?.any { it === page } == true }
        }
        val order = items.indices.sortedBy { own[it] == null }
        val reuse = pagesByPageIdentifier.mapValues { (pageIdentifier, pages) ->
            val had = order.filter { CYLTabBarPageRegistry.pageIdentifierOfTab(items[it]) == pageIdentifier }.mapNotNull { own[it] }
            had + pages.filter { page -> had.none { it === page } }
        }
        val found = ArrayList<Map<String, Any?>>()
        val pages = lookUp(order.map { items[it] }, found, reuse)
        // [EN] Back to the order of `items`. [CN] 恢复 `items` 的顺序。
        val open = items.indices.toMutableList()
        val at = found.map { entry -> open.firstOrNull { items[it] === entry } ?: open.first { items[it] == entry } }.onEach { open.remove(it) }
        val back = pages.indices.sortedBy { at[it] }
        kept.addAll(back.map { found[it] })
        return back.map { pages[it] }
    }

    /**
     * [EN] A reload's attributes in the app's order. A list that names the tabs as a reordered bar shows them is put back into that
     *      order; any other list is taken as it is.
     * [CN] 按 App 顺序给出重新加载的属性。按已重排的栏的显示顺序列出 Tab 的列表会恢复为 App 顺序；其他列表原样使用。
     */
    private fun cyl_attributesInAppOrder(attributes: List<Map<String, Any?>>): List<Map<String, Any?>> {
        val shown = viewControllers
        if (shown == cyl_appTabs || shown.size != cyl_appTabs.size || attributes.size != shown.size) return attributes
        val identifiers = cyl_explicitIdentifiers(tabBarItemsAttributes, shown.size)
        if (identifiers.any { it == null } || identifiers != attributes.map { it[CYLConstants.CYLTabBarItemIdentifier] }) return attributes
        return cyl_appTabs.map { attributes[shown.indexOf(it)] }
    }

    /**
     * [EN] `-updateTabBarItemAtIndex:attributes:` (#601): one tab's title / icons in place. [CN] 原地更新一个 Tab（#601）。
     */
    fun updateTabBarItemAtIndex(index: Int, attributes: Map<String, Any?>) {
        // [EN] A choice delivered while the card closes may move the tabs: `index` means the page that stood there before.
        // [CN] 卡片关闭时送达的选择可能移动 Tab：`index` 指关闭前位于该处的页面。
        val target = viewControllers.getOrNull(index)
        cyl_tabCard?.dismiss(animated = false)
        val at = if (target == null) index else viewControllers.indexOf(target)
        val current = tabBarItemsAttributes.getOrNull(at) ?: return
        val previous = tabBarItemsAttributes
        val merged = ArrayList(tabBarItemsAttributes)
        merged[at] = current + attributes
        val page = viewControllers.getOrNull(at)
        val tokens = cyl_tabTokens
        cyl_setTabs(viewControllers, merged, byApp = false, inPlace = true)
        val token = cyl_tabTokens.getOrNull(viewControllers.indexOf(page))
        // [EN] Badge keys given to this update are an explicit change: shown now (an update without them keeps the tab's current badge).
        // [CN] 本次更新中给出的角标键是明确的修改：立即显示（不含这些键的更新保留 Tab 当前的角标）。
        CYLConfigurationBadges.style(attributes)?.let { style ->
            val fallback = cyl_badgeAnimationTypeOfConfiguration ?: CYLEnums.CYLBadgeAnimationType.None
            performWhenTabBarItemsReady { controller ->
                controller.tabBarItems.getOrNull(controller.cyl_tabTokens.indexOf(token))?.cyl_visiableTabButton?.let { CYLConfigurationBadges.show(it, cyl_themeBadgeStyle + style, fallback) }
            }
        }
        cyl_postTabBarItemChanges(cyl_previousByToken(previous, tokens), tabBarItemsAttributes)
    }

    /**
     * [EN] The old value of each tab, where the tab is now; `tokens` as they were then. [CN] 每个 Tab 的旧值，按它现在的位置排列；`tokens` 为当时的条目。
     */
    private fun cyl_previousByToken(previous: List<Map<String, Any?>>, tokens: List<Any>): List<Map<String, Any?>> =
        if (tokens == cyl_tabTokens) previous
        else tabBarItemsAttributes.indices.map { previous.getOrNull(tokens.indexOf(cyl_tabTokens.getOrNull(it))) ?: tabBarItemsAttributes[it] }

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
        // [EN] iOS draws these `alwaysOriginal` (`-setTabBarItemIcon:selectedIcon:size:atIndex:`). [CN] iOS 按 `alwaysOriginal` 绘制。
        listOfNotNull(icon, selectedIcon).forEach { item.cyl_setInPlaceIcons.add(it) }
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
        // [EN] The icon is for the tab, wherever it is when the download ends. A tab that is gone after a reorder takes no icon; without one the
        //      index is used, as in the previous release.
        // [CN] 图标属于该 Tab，无论下载结束时它位于何处。重排之后已离开的 Tab 不再取得图标；没有重排时按下标，与上一个版本相同。
        val token = cyl_tabTokens.getOrNull(index)
        val reorders = cyl_reorders
        iconLoader.execute {
            val icon = loadDrawable(url)
            val selected = selectedURL?.let { loadDrawable(it) }
            Handler(Looper.getMainLooper()).post {
                val at = if (token == null) -1 else cyl_tabTokens.indexOf(token)
                if (at >= 0) setTabBarItemIcon(icon, selected, size, at)
                else if (token == null || reorders == cyl_reorders) setTabBarItemIcon(icon, selected, size, index)
            }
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
        val target = viewControllers.getOrNull(index) ?: return
        cyl_tabCard?.dismiss(animated = false)
        val at = viewControllers.indexOf(target)
        if (at < 0) return
        val pages = ArrayList(viewControllers); pages[at] = viewController
        val items = ArrayList(tabBarItemsAttributes); if (attributes != null && at < items.size) items[at] = attributes
        cyl_setTabs(pages, items, byApp = false, replaced = at)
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
        set(value) { field = value; tabBar.cyl_syncPlusLongPress() }
    var cyl_tabBarItemDoubleTapInterval: Double = 0.3
        set(value) { field = value; tabBar.tabBarButtonArray.forEach { it.doubleTapInterval = value } }
    var cyl_tabBarItemLongPressDuration: Double = 0.5
        set(value) { field = value; tabBar.tabBarButtonArray.forEach { it.longPressDuration = value }; tabBar.cyl_moreButton?.longPressDuration = cyl_moreLongPressDuration() }

    // [EN] Only the "More" of a symmetric bar follows the tabs' duration; any other keeps 0.5 s, as in the previous release.
    // [CN] 只有对称 TabBar 的「更多」跟随各 Tab 的时长；其他的保持 0.5 秒，与上一个版本相同。
    internal fun cyl_moreLongPressDuration(): Double =
        if (tabBar.plusButton?.cyl_keepsTabBarItemsSymmetric() == true) cyl_tabBarItemLongPressDuration else 0.5

    // MARK: - CYLSelectedIndexIgnoringPlusButton (#515)

    /**
     * [EN] [viewControllers] (Android's list never holds the plus button's page), in the order shown: after the user reorders the tabs
     *      this is that order, not the order of the app's list (docs/More-Sheet.md, E13).
     * [CN] 即 [viewControllers]（Android 的列表从不含 PlusButton 的页面），按显示顺序排列：用户重排 Tab 之后即该顺序，而不是 App 列表的顺序
     *      （docs/More-Sheet.md，E13）。
     */
    val cyl_viewControllersIgnoringPlusButton: List<Fragment> get() = viewControllers

    /**
     * [EN] [selectedIndex], a place in [cyl_viewControllersIgnoringPlusButton] as shown: after a reorder it is the selected tab's new place,
     *      not its place in the app's list, and setting it selects the tab shown there. To keep a selection across launches or reorders save
     *      `cyl_selectedTabBarItemIdentifier` and restore it with `cyl_indexOfTabBarItemIdentifier`. The selected plus button keeps the
     *      previous tab here.
     * [CN] 即 [selectedIndex]，是显示顺序的 [cyl_viewControllersIgnoringPlusButton] 中的位置：重排之后为选中 Tab 的新位置，而不是它在 App 列表中的位置，
     *      设置它会选中显示在该位置的 Tab。要跨启动或重排保存选中项，请保存 `cyl_selectedTabBarItemIdentifier`，并用 `cyl_indexOfTabBarItemIdentifier`
     *      恢复。选中 PlusButton 时这里保持之前的 Tab。
     */
    var cyl_selectedIndexIgnoringPlusButton: Int
        get() = selectedIndex
        set(value) { selectedIndex = value }

    /**
     * [EN] `index` unchanged: Android's indexes never count the plus button. It does not translate between the app's order and the order shown.
     * [CN] 原样返回 `index`：Android 的下标从不计入 PlusButton。它不在 App 顺序与显示顺序之间转换。
     */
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
    /**
     * [EN] Called for a long press on a tab button, on the plus button (the control, no view controller) when a rows block is set or the
     *      delegate returns a list of rows, and, on a symmetric bar, on "More" (the control is the "More" button). Setting it counts as
     *      listening for a long press on a tab and on "More".
     * [CN] 长按 Tab 按钮时、设置了 rows block 或代理返回了各行列表时长按 PlusButton（控件为 PlusButton，没有 view controller），以及长按对称 TabBar 上的
     *      「更多」（控件为「更多」按钮）时调用。设置它即表示在监听 Tab 与「更多」的长按。
     */
    var cyl_didLongPressControlBlock: CYLTabBarControllerDidLongPressControlBlock? = null
        set(value) { field = value; tabBar.cyl_syncPlusLongPress() }
    /**
     * [EN] `cyl_itemsForLongPressControlBlock`: the rows of the tab card a long press on a tab opens (docs/Tab-Card.md). Asked after the long
     *      press callbacks; nothing or an empty list means no card, as before. A tab is not selected on lift: Android never did after a long press.
     * [CN] 长按某个 Tab 时打开的 Tab 卡片的各行（docs/Tab-Card.md）。在长按回调之后询问；返回 null 或空列表表示没有卡片，与之前相同。抬起时不选中该 Tab：Android 长按之后一直如此。
     */
    var cyl_itemsForLongPressControlBlock: CYLTabBarControllerItemsForLongPressControlBlock? = null
        set(value) { field = value; tabBar.cyl_syncPlusLongPress() }

    /**
     * [EN] Whether the plus button's long press is installed: while a rows block or a delegate is set. A delegate is asked on the hold and
     *      decides there (null: no long press). Without either, the library installs nothing, the plus button's touch handling is the base's,
     *      and a touch listener of the app is left alone.
     * [CN] 是否安装 PlusButton 的长按：设置了 rows block 或代理时安装。代理在按住时被询问并决定（null：不算长按）。两者都没有时，库不安装任何东西，
     *      PlusButton 的触摸处理与基线相同，App 自己的触摸监听器保持不变。
     */
    internal fun cyl_plusLongPressWired(): Boolean = cyl_itemsForLongPressControlBlock != null || delegate != null
    var cyl_tabButtonLongPressMinimumDuration: Double
        get() = cyl_tabBarItemLongPressDuration
        set(value) { cyl_tabBarItemLongPressDuration = value }
    /**
     * [EN] `cyl_swipeToSwitchTabEnabled` (configuration key `CYLTabBarControllerSwipeToSwitchTab`): as on iOS, a swipe on the
     *      pages switches the tab (docs/Tab-Bar-Scroll.md, Part 2). It is the swipe of `cyl_swipesBetweenPages`; either switch
     *      turns it on. A swipe on the tab bar never switches the tab. Default false.
     * [CN] `cyl_swipeToSwitchTabEnabled`（配置键 `CYLTabBarControllerSwipeToSwitchTab`）：与 iOS 一致，在页面上滑动切换 Tab（docs/Tab-Bar-Scroll.md 第
     *      2 部分）。即 `cyl_swipesBetweenPages` 的滑动，任一开关即可开启。在 TabBar 上滑动从不切换 Tab。默认 false。
     */
    var cyl_swipeToSwitchTabEnabled: Boolean = false

    // [EN] True inside `CYLTabBarHostView`, whose pages are empty: a swipe has nothing to move. [CN] 在页面为空的 `CYLTabBarHostView` 中为 true：滑动没有可移动的内容。
    internal var cyl_hasNoPages: Boolean = false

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
        if (cyl_tabButtonHapticFeedbackEnabled) tabBar.performHapticFeedback(cyl_hapticConstant())
    }

    /**
     * [EN] `-cyl_switchToAdjacentTabWithStep:animated:`: true when a tab was selected. The target follows the rules of a swipe
     *      (docs/Tab-Bar-Scroll.md, P1 to P6): a tab that cannot be selected is passed over by stepping again, and a tab that
     *      needs a login asks for it and returns false. Step 0 taps the selected tab again.
     * [CN] 切换到相邻 Tab；选中了则返回 true。目标遵循滑动的规则（docs/Tab-Bar-Scroll.md 的 P1 至 P6）：不能选中的 Tab 被跳过（再走一步），需要登录的
     *      Tab 会请求登录并返回 false。step 为 0 时再次点击选中 Tab。
     */
    fun cyl_switchToAdjacentTabWithStep(step: Int, animated: Boolean): Boolean {
        if (step == 0) {
            val button = tabBar.cyl_tabBarButtonWithTabIndex(selectedIndex) ?: return false
            cyl_tabButtonTapped(button)
            return true
        }
        return when (val target = cyl_swipeTarget(step)) {
            null -> false
            CYLSwipeTarget.Plus -> {
                // [EN] The button's own action, as a tap; a call from code does not close an open card or sheet. [CN] 执行按钮自身的动作（与点击相同）；代码调用不关闭打开的卡片或面板。
                tabBar.plusButton?.plusChildViewControllerButtonClicked()
                tabBar.plusButtonActive
            }
            is CYLSwipeTarget.Login -> {
                cyl_interceptLoginIfNeededForViewController(target.page) { loggedIn ->
                    // [EN] A page the login removed is not selected, nor the tab now in its place. [CN] 登录过程中被移除的页面不再选中，也不选中现在位于其位置的 Tab。
                    val at = viewControllers.indexOf(target.page)
                    if (loggedIn && at >= 0) tabBar.cyl_tabBarButtonWithTabIndex(at)?.let { selectIndexFromTap(at, it, target.page) }
                }
                false
            }
            is CYLSwipeTarget.Tab -> {
                val button = tabBar.cyl_tabBarButtonWithTabIndex(target.index) ?: return false
                selectIndexFromTap(target.index, button, target.page)
                true
            }
        }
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

    // [EN] Per page, what the current skin gave as icons and what the tab had itself; kept off the public `tabBarItemsAttributes`.
    // [CN] 按页面记录当前皮肤给出的图标内容与 Tab 原有内容；不写入公开的 `tabBarItemsAttributes`。
    private class CYLThemedIcons(val theme: Map<String, Any?>, val own: Map<String, Any?>)
    private val themedIcons = java.util.WeakHashMap<Fragment, CYLThemedIcons>()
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
        cyl_tabCard?.dismiss(animated = false)
        if (viewControllers.isNotEmpty()) cyl_setTabs(viewControllers, tabBarItemsAttributes, byApp = false, inPlace = true)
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
     * [EN] The skin's title and images of the plus button. Each part it changed gets the plus button's own back with the next skin,
     *      unless it was changed since. [CN] 皮肤给 PlusButton 的标题与图片。它改动的每一部分在换下一套皮肤时恢复 PlusButton 自己的值，期间被改过的除外。
     */
    private fun cyl_applyThemePlusButtonAttributes(attributes: Map<String, Any?>) {
        val plus = tabBar.plusButton ?: return
        val title = plus.cyl_title
        val image = plus.cyl_normalImage
        val selectedImage = plus.cyl_selectedImage
        updatePlusButtonWithAttributes(attributes)
        val themedTitle = plus.cyl_title
        val themedImage = plus.cyl_normalImage
        val themedSelectedImage = plus.cyl_selectedImage
        if (themedTitle != title) themeRestores += {
            if (tabBar.plusButton === plus && plus.cyl_title == themedTitle) {
                plus.setTitle(title, plus.cyl_selectedTitle, plus.cyl_selectedTitleColor)
                cyl_applyNavigationTitleOfSelectedPage()
            }
        }
        if (themedImage !== image) themeRestores += { if (tabBar.plusButton === plus && plus.cyl_normalImage === themedImage) plus.setImageDrawable(image) }
        if (themedSelectedImage !== selectedImage) themeRestores += {
            if (tabBar.plusButton === plus && plus.cyl_selectedImage === themedSelectedImage) plus.setSelectedImageDrawable(selectedImage)
        }
    }

    /**
     * [EN] `-cyl_applyTabBarTheme:`: a `CYLTabBarTheme` (null restores the launch attributes). [CN] 应用主题（null 恢复启动时的属性）。
     */
    fun cyl_applyTabBarTheme(theme: Any?) {
        cyl_tabCard?.dismiss(animated = false)
        if (originalAttributes == null) originalAttributes = tabBarItemsAttributes
        val previous = tabBarItemsAttributes
        val tabBarTheme = theme as? CYLTabBarTheme
        // [EN] A new skin starts from what was there before the previous one: what it does not set must not keep the old skin's value. [CN] 新皮肤从上一套皮肤之前的状态开始：它未设置的值不能保留旧皮肤的值。
        themeRestores.forEach { it() }
        // [EN] Which tab each old value belongs to. [CN] 每个旧值属于哪个 Tab。
        val tokens = cyl_tabTokens
        themeRestores.clear()
        // [EN] The skin's interface style styles the bar and its views only, never what follows the system (`identifierForTrait`). It is set before the items are made, which pick their dark images with it.
        // [CN] 皮肤的界面样式只作用于 TabBar 及其视图，从不影响跟随系统的部分（`identifierForTrait`）。在创建 item 之前设置，item 据此选择深色图片。
        themeRequestedStyle = tabBarTheme?.cyl_userInterfaceStyleForTabBarController(this) ?: android.content.res.Configuration.UI_MODE_NIGHT_UNDEFINED
        val style = cylEffectiveThemeStyle()
        val styleChanged = style != tabBar.cyl_userInterfaceStyle
        if (styleChanged) tabBar.cyl_setUserInterfaceStyle(style)
        if (tabBarTheme == null) {
            themedIcons.clear()
            originalAttributes?.let { cyl_setTabs(viewControllers, it, byApp = false, inPlace = true) }
            if (styleChanged) tabBar.cyl_refreshForStyle()
            cyl_setThemeBadgeStyle(emptyMap())
            cyl_postThemeDidApply(cyl_previousByToken(previous, tokens), null)
            return
        }
        val themedAttributes = tabBarTheme.cyl_tabBarItemsAttributesForTabBarController(this)
        if (themedAttributes != null) {
            themedIcons.clear()
            val merged = (originalAttributes ?: tabBarItemsAttributes).mapIndexed { index, original ->
                val theme = themedAttributes.getOrNull(index) ?: emptyMap()
                val page = viewControllers.getOrNull(index)
                // [EN] Recorded: the skin's icons are never tinted, and one that does not load falls back to the tab's own.
                // [CN] 记录：皮肤给出的图标从不着色，加载失败时回退到 Tab 自身的图标。
                if (page != null && CYL_THEMED_ICON_KEYS.any { theme[it] != null }) themedIcons[page] = CYLThemedIcons(theme, original)
                original + theme
            }
            cyl_setTabs(viewControllers, merged, byApp = false, inPlace = true)
        } else if (styleChanged) {
            cyl_setTabs(viewControllers, tabBarItemsAttributes, byApp = false, inPlace = true)
        }
        tabBarTheme.cyl_plusButtonAttributesForTabBarController(this)?.let { cyl_applyThemePlusButtonAttributes(it) }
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
        cyl_postThemeDidApply(cyl_previousByToken(previous, tokens), tabBarTheme)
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
        cyl_tabCard?.dismiss(animated = false)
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
        cyl_setTabs(pages, items, byApp = false, replaced = index.takeIf { problem == null })
        // [EN] A stored order may show the loaded page elsewhere. [CN] 存储的顺序可能把加载出的页面显示在别处。
        val at = if (problem == null) viewControllers.indexOf(page).takeIf { it >= 0 } ?: index else index
        if (wasSelected && pages.isNotEmpty()) selectedIndex = minOf(at, pages.size - 1)
        delegate?.cyl_tabBarController_didLoadPage(this, if (problem == null) page else null, placeholder, at)
    }

    // MARK: - CYLActiveTabBarController

    val cyl_isActive: Boolean get() = active[this] != null

    companion object {
        private const val TAG = "CYLTabBarController"
        private val CYL_THEMED_ICON_KEYS = listOf(CYLConstants.CYLTabBarItemImage, CYLConstants.CYLTabBarItemSelectedImage,
            CYLConstants.CYLTabBarItemDarkImage, CYLConstants.CYLTabBarItemSelectedDarkImage)
        /**
         * [EN] A host view's configuration: known before the tabs are set, so the stored order is never read.
         * [CN] 宿主视图的配置项：在设置 Tab 之前已知，因此从不读取存储的顺序。
         */
        internal const val KEEPS_APP_TAB_ORDER_KEY = "CYLTabBarHostKeepsAppTabOrder"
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
            active.entries.filter { (it.key.context ?: CYLPlusButton.DEFAULT_TAB_BAR_CONTEXT) == (context ?: CYLPlusButton.DEFAULT_TAB_BAR_CONTEXT) }.maxByOrNull { it.value }?.key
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

    /**
     * [EN] FlatDesign and Liquid Glass: the pages fill the view and the bar floats over their bottom. [CN] 扁平样式与液态玻璃：页面铺满视图，TabBar 浮在页面底部之上。
     */
    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val controller = controller
        if (!overlaysPages || controller == null) return super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        val width = MeasureSpec.getSize(widthMeasureSpec)
        val height = MeasureSpec.getSize(heightMeasureSpec)
        val innerWidth = MeasureSpec.makeMeasureSpec(width - paddingLeft - paddingRight, MeasureSpec.EXACTLY)
        controller.pagesContainer.measure(innerWidth, MeasureSpec.makeMeasureSpec(height - paddingTop, MeasureSpec.EXACTLY))
        controller.tabBar.measure(innerWidth, MeasureSpec.makeMeasureSpec(height, MeasureSpec.AT_MOST))
        setMeasuredDimension(width, height)
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val controller = controller
        if (!overlaysPages || controller == null) return super.onLayout(changed, l, t, r, b)
        val pages = controller.pagesContainer
        pages.layout(paddingLeft, paddingTop, paddingLeft + pages.measuredWidth, paddingTop + pages.measuredHeight)
        val bar = controller.tabBar
        bar.layout(paddingLeft, height - bar.measuredHeight, paddingLeft + bar.measuredWidth, height)
    }

    init {
        orientation = VERTICAL
        // [EN] The tab bar's plus button draws above the bar, over the pages. [CN] TabBar 的 PlusButton 绘制在 TabBar 上方、页面之上。
        clipChildren = false
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        val tabBar = controller?.tabBar ?: return super.dispatchTouchEvent(event)
        if (tabBar.visibility != View.VISIBLE) return super.dispatchTouchEvent(event)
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
 * [EN] `CYLTabBarControllerDidLongPressControlBlock`: a long press on a tab button, on the plus button when a rows block is set or the
 *      delegate returns a list of rows (the control is the plus button) or on the library's "More" (the control is the "More" button,
 *      index -1).
 * [CN] 长按 Tab 按钮、设置了 rows block 或代理返回了各行列表时的 PlusButton（控件为 PlusButton）或库自带的「更多」（控件为「更多」按钮，下标 -1）。
 */
typealias CYLTabBarControllerDidLongPressControlBlock = (tabBarController: CYLTabBarController, control: View) -> Unit

/**
 * [EN] `cyl_itemsForLongPressControlBlock`: the card rows for a long press on `control`, or null for none. [CN] 长按 `control` 时的卡片各行；没有则返回 null。
 */
typealias CYLTabBarControllerItemsForLongPressControlBlock = (tabBarController: CYLTabBarController, control: View) -> List<CYLTabCardItem>?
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
