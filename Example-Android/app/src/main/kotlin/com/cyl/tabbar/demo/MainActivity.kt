package com.cyl.tabbar.demo

import android.content.res.Configuration
import android.graphics.drawable.Drawable
import android.os.Bundle
import android.view.Menu
import android.view.MenuItem
import android.view.View
import android.view.ViewTreeObserver
import android.widget.ImageView
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.app.AppCompatActivity
import com.cyl.tabbar.CYLConstants
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLPlusButton
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarIndicator
import com.cyl.tabbar.CYLTabBarScrollMode
import com.cyl.tabbar.cyl_navigationTitleFollowsTabBarItemTitle
import com.cyl.tabbar.cylShowBadgeValue

/**
 * [EN] The iOS library's own sample file (shared as an asset) creates a `CYLTabBarController`: the tabs for Android and
 *      this app version, each page found by its page ID (`DemoPages`), a plus button (`DemoPlusButton`), a badge, the
 *      tap animation and the double tap. The four tabs are the demo lists of the iOS Example (`DemoListFragment`), and
 *      the action bar has its buttons: FlatDesign, Liquid Glass and the skins.
 * [CN] iOS 库自带的示例文件（作为 asset 共用）创建 `CYLTabBarController`：适用于 Android 与本 App 版本的 Tab、按页面 ID 找到的页面
 *      （`DemoPages`）、PlusButton（`DemoPlusButton`）、角标、点击动画与双击。四个 Tab 是 iOS Example 的演示列表（`DemoListFragment`），
 *      ActionBar 上有对应的按钮：扁平样式、液态玻璃与皮肤。
 */
class MainActivity : AppCompatActivity() {

    private var controller: CYLTabBarController? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // [EN] The launch theme showed the launch picture; the app's own theme from here on. [CN] 启动主题显示启动图；此后使用应用自身主题。
        setTheme(R.style.Theme_CYLTabBarPages)
        super.onCreate(savedInstanceState)
        DemoText.attach(this)
        DemoPages.registerOnce()
        // [EN] Image names come from the iOS example's asset catalog first. [CN] 图片名称先在 iOS 示例的资源目录中查找。
        DemoAssets.install()
        DemoTheme.registerOnce()
        CYLPlusButton.registerPlusButton(DemoPlusButton.Provider)
        // [EN] A light / dark switch recreates the activity; the style chosen from the action bar stays, as on iOS. [CN] 切换深浅色会重建 Activity；ActionBar 中选择的样式保持不变，与 iOS 一致。
        showTabBar(savedInstanceState?.getString(STATE_STYLE)?.let { CYLEnums.CYLTabBarStyleType.valueOf(it) } ?: CYLEnums.CYLTabBarStyleType.Default)
        // [EN] Back pops the pages pushed on the selected tab first (`cyl_pushViewController`). [CN] 返回键先弹出选中 Tab 上 push 的页面（`cyl_pushViewController`）。
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                val page = controller?.selectedViewController
                if (page != null && page.isAdded && page.childFragmentManager.backStackEntryCount > 0) page.childFragmentManager.popBackStack() else finish()
            }
        })
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        controller?.let { outState.putString(STATE_STYLE, it.tabBarStyleType.name) }
    }

    /** [EN] Creates the tab bar controller from the shared file, in `style` (the iOS "FlatDesign" / "LiquidGlass" buttons). [CN] 由共用文件以 `style` 样式创建 TabBarController（对应 iOS 的 "FlatDesign" / "LiquidGlass" 按钮）。 */
    private fun showTabBar(style: CYLEnums.CYLTabBarStyleType) {
        controller?.let { old -> supportFragmentManager.beginTransaction().apply { old.viewControllers.forEach { if (it.isAdded) remove(it) } }.commitNowAllowingStateLoss() }
        val controller = CYLTabBarController.tabBarControllerWithConfigurationFile(this, "cyl_tabbar_configuration.json")
        controller.tabBarStyleType = style
        controller.cyl_tabButtonTapAnimationType = CYLEnums.CYLTabButtonTapAnimationType.Scale
        controller.cyl_hidesBadgeOfSelectedTab = true
        controller.cyl_tabBarItemGestureHandler = { tabBarController, gesture, _, page ->
            if (gesture == CYLEnums.CYLTabBarItemGesture.DoubleTap) {
                val index = page?.let { tabBarController.viewControllers.indexOf(it) } ?: -1
                tabBarController.updateTabBarItemAtIndex(index, mapOf(CYLConstants.CYLTabBarItemTitle to getString(R.string.double_tapped)))
            }
        }
        this.controller = controller
        setContentView(controller.view)
        // [EN] As in the iOS example: the action bar shows the selected page's tab title, also after it changes in place
        //      ("Change every title", skins, the plus button's title). The plus button's page follows the plus button's title.
        // [CN] 与 iOS 示例相同：ActionBar 显示选中页面的 Tab 标题，原地修改后（「Change every title」、皮肤、PlusButton 的标题）也会同步。
        //      PlusButton 的页面跟随 PlusButton 的标题。
        controller.viewControllers.forEach { it.cyl_navigationTitleFollowsTabBarItemTitle = true }
        DemoPlusButton.Provider.plusChildViewController().cyl_navigationTitleFollowsTabBarItemTitle = true
        controller.tabBar.tabBarButtonArray.getOrNull(1)?.cylShowBadgeValue("12")
        controller.tabBar.tabBarButtonArray.getOrNull(3)?.cylShowBadgeValue("")
        applyAndroidExtras(controller)
        controller.view.postDelayed({
            showFirstTabCover(controller)
            keepFirstTabCover(controller)
        }, COVER_DELAY_MS)
    }

    /** [EN] The cover's image for night mode or not: the iOS example's (tests replace it). [CN] 按是否夜间模式返回封面图：iOS 示例的图片（测试会替换）。 */
    internal var coverImage: (Boolean) -> Drawable? = { night ->
        (if (night) DemoAssets.drawable(this, "home_select_cover_dark") else null) ?: DemoAssets.drawable(this, "home_select_cover")
    }

    /** [EN] A skin or new pages rebuild the tab buttons; the new first button is covered again, as on iOS. [CN] 换肤或更换页面会重建 Tab 按钮；与 iOS 一样为新的第一个按钮重新加上封面。 */
    private fun keepFirstTabCover(controller: CYLTabBarController) {
        val observer = controller.view.viewTreeObserver
        observer.addOnGlobalLayoutListener(object : ViewTreeObserver.OnGlobalLayoutListener {
            override fun onGlobalLayout() {
                // [EN] The observer is the window's: a replaced controller's listener removes itself. [CN] 该监听属于窗口：控制器被替换后监听器自行移除。
                if (this@MainActivity.controller !== controller) {
                    controller.view.viewTreeObserver.takeIf { it.isAlive }?.removeOnGlobalLayoutListener(this)
                    if (observer.isAlive) observer.removeOnGlobalLayoutListener(this)
                    return
                }
                if (controller.tabBar.tabBarButtonArray.getOrNull(0)?.let { it.cyl_coverView == null } == true) {
                    controller.view.post { if (controller.tabBar.tabBarButtonArray.getOrNull(0)?.cyl_coverView == null) showFirstTabCover(controller) }
                }
            }
        })
    }

    /**
     * [EN] The first tab's cover, as the iOS example shows it (`MainTabBarController.setSelectedCoverShow`): 1.5 s after the tab bar
     *      is created, over the whole button in both states, the app's own icon from the iOS example's assets, its dark image in
     *      night mode. The library clears the covered tab's badge. Without Liquid Glass it lands with a short scale. A light/dark
     *      switch recreates the activity, which shows the matching image again.
     * [CN] 第一个 Tab 的封面，与 iOS 示例一致（`MainTabBarController.setSelectedCoverShow`）：创建 TabBar 1.5 秒后覆盖整个按钮（两种状态），
     *      使用 iOS 示例资源中的本应用图标，夜间模式用深色图。库会清除被覆盖 Tab 的角标。非液态玻璃样式带一次短缩放动画。
     *      切换深浅色会重建 Activity，从而显示对应的图片。
     */
    private fun showFirstTabCover(controller: CYLTabBarController) {
        if (this.controller !== controller) return
        val button = controller.tabBar.tabBarButtonArray.getOrNull(0) ?: return
        val night = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val image = coverImage(night) ?: return
        val cover = ImageView(this).apply {
            setImageDrawable(image)
            // [EN] Decorative: a screen reader reads the tab. [CN] 装饰性图片：屏幕阅读器朗读 Tab。
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        }
        button.cyl_coverView = cover
        if (controller.tabBarStyleType != CYLEnums.CYLTabBarStyleType.LiquidGlass) {
            cover.scaleX = 1.5f
            cover.scaleY = 1.5f
            cover.animate().scaleX(1f).scaleY(1f).setDuration(100).start()
        }
    }

    private var androidExtras = false

    /**
     * [EN] The Android-only extras adapted from QMUI_Android: a selection indicator, swiping between the pages, and the
     *      scrollable mode (it scrolls once the tabs are wider than the bar). Off by default, as on iOS.
     * [CN] 改编自 QMUI_Android 的仅 Android 功能：选中指示条、滑动翻页与可滚动模式（Tab 总宽超过 TabBar 时可滚动）。默认关闭，与 iOS 一致。
     */
    private fun applyAndroidExtras(controller: CYLTabBarController) {
        controller.tabBar.cyl_indicator = if (androidExtras) CYLTabBarIndicator(height = 3f, top = true, cornerRadius = 1.5f) else null
        controller.cyl_swipesBetweenPages = androidExtras
        controller.tabBar.cyl_scrollMode = if (androidExtras) CYLTabBarScrollMode.Scrollable else CYLTabBarScrollMode.Fixed
    }

    override fun onCreateOptionsMenu(menu: Menu): Boolean {
        menu.add(Menu.NONE, MENU_FLAT, Menu.NONE, "FlatDesign")
        menu.add(Menu.NONE, MENU_GLASS, Menu.NONE, "LiquidGlass")
        menu.add(Menu.NONE, MENU_EXTRAS, Menu.NONE, R.string.android_extras).isCheckable = true
        DemoTheme.all.forEachIndexed { index, theme -> menu.add(MENU_SKINS, MENU_SKIN + index, index, getString(R.string.skin_prefix) + theme.name) }
        return true
    }

    override fun onOptionsItemSelected(item: MenuItem): Boolean {
        when {
            item.itemId == MENU_FLAT -> showTabBar(CYLEnums.CYLTabBarStyleType.FlatDesign)
            item.itemId == MENU_GLASS -> showTabBar(CYLEnums.CYLTabBarStyleType.LiquidGlass)
            item.itemId == MENU_EXTRAS -> {
                androidExtras = !androidExtras
                item.isChecked = androidExtras
                controller?.let { applyAndroidExtras(it) }
            }
            item.itemId >= MENU_SKIN -> DemoTheme.apply(DemoTheme.all[item.itemId - MENU_SKIN].name)
            else -> return super.onOptionsItemSelected(item)
        }
        return true
    }

    private companion object {
        const val MENU_FLAT = 1
        const val MENU_GLASS = 2
        const val MENU_SKINS = 3
        const val MENU_EXTRAS = 4
        const val MENU_SKIN = 100
        const val COVER_DELAY_MS = 1500L
        const val STATE_STYLE = "com.cyl.tabbar.demo.tabBarStyle"
    }
}
