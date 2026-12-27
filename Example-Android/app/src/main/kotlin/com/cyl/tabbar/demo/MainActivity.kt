package com.cyl.tabbar.demo

import android.graphics.drawable.Drawable
import android.os.Bundle
import android.view.Menu
import android.view.MenuItem
import android.view.View
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.app.AppCompatActivity
import com.cyl.tabbar.CYLColors
import com.cyl.tabbar.CYLConstants
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLImageLoadOptions
import com.cyl.tabbar.CYLImages
import com.cyl.tabbar.CYLNotificationCenter
import com.cyl.tabbar.CYLPlusButton
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarCoverImageView
import com.cyl.tabbar.CYLTabBarIndicator
import com.cyl.tabbar.CYLTabBarScrollMode
import com.cyl.tabbar.CYLThemeManager
import com.cyl.animateditem.CYLOffset
import com.cyl.tabbar.CYLLocalizedString
import com.cyl.tabbar.cyl_coverTabImageViewOrTabButton
import com.cyl.tabbar.cyl_isChildViewControllerPlusButton
import com.cyl.tabbar.cyl_replaceTabImageViewWithNewView
import com.cyl.tabbar.cyl_tabBackgroundView
import com.cyl.tabbar.cyl_tabBadgeView
import com.cyl.tabbar.cyl_tabButtonCoverView
import com.cyl.tabbar.cyl_tabShadowImageView
import com.cyl.tabbar.cyl_isPlusControl
import com.cyl.tabbar.cyl_isSelected
import com.cyl.tabbar.cyl_navigationTitleFollowsTabBarItemTitle
import com.cyl.tabbar.cyl_tabBarChildViewControllerIndex
import com.cyl.tabbar.cyl_tabBarItemDisplayName
import com.cyl.tabbar.cyl_tabBarItemVisibleIndex
import com.cyl.tabbar.cyl_tabLabel
import com.cyl.tabbar.cyl_takeSnapshot
import com.cyl.tabbar.cyl_topmostViewController
import com.cyl.tabbar.cylShowBadgeValue

private var notificationToken: CYLNotificationCenter.Token? = null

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

    /**
     * [EN] Logs what the extension helpers answer on this device (`CYLColors`, `CYLImages`, the control helpers, the snapshot and the
     *      topmost page) under the tag `CYLDemoParity`: `adb logcat -s CYLDemoParity`. [CN] 以 `CYLDemoParity` 为标签记录扩展方法在本设备上的结果。
     */
    private fun logParityValues(controller: CYLTabBarController) {
        val bar = controller.tabBar
        val tag = "CYLDemoParity"
        val blue = CYLColors.cyl_systemBlueColor
        android.util.Log.i(tag, "systemBlue light=%08X dark=%08X resolved=%08X".format(blue.resolve(false), blue.resolve(true), blue.resolve(bar)))
        val buttons = bar.tabBarButtonArray
        android.util.Log.i(tag, "tabs=%d plusIndex=%d plusWidth=%.1f itemWidth=%.1f".format(bar.cyl_tabbarItemsCount, bar.cyl_plusButtonIndex, bar.cyl_plusButtonWidth, bar.cyl_tabBarItemWidth))
        android.util.Log.i(tag, buttons.joinToString(" ") { "[%s child=%d visible=%d selected=%s]".format(it.cyl_tabBarItemDisplayName, it.cyl_tabBarChildViewControllerIndex, it.cyl_tabBarItemVisibleIndex, it.cyl_isSelected) })
        android.util.Log.i(tag, "plus isPlusControl=%s childPlus=%s label=%s".format(bar.plusButton?.cyl_isPlusControl, bar.plusButton?.cyl_isChildViewControllerPlusButton, buttons.firstOrNull()?.cyl_tabLabel()?.text))
        android.util.Log.i(tag, "snapshot=%s topmost=%s".format(bar.cyl_takeSnapshot()?.let { "${it.width}x${it.height}" }, cyl_topmostViewController()?.javaClass?.simpleName))
        CYLImages.cyl_loadImageWithURL(this, "https://cdn-icons-png.flaticon.com/512/3132/3132732.png", CYLImageLoadOptions.RefreshCached) { bitmap ->
            android.util.Log.i(tag, "loadImage refreshCached=%s".format(bitmap?.let { "${it.width}x${it.height}" }))
            CYLImages.cyl_loadImageWithURL(this, "https://cdn-icons-png.flaticon.com/512/3132/3132732.png", CYLImageLoadOptions.FromCacheOnly) { cached ->
                android.util.Log.i(tag, "loadImage fromCacheOnly=%s".format(cached?.let { "${it.width}x${it.height}" }))
            }
        }
    }

    /**
     * [EN] Device check of the parity members (`adb shell am start -n com.cyl.tabbar.demo/.MainActivity --ez cylParityDemo true`): the
     *      `supports…` flags of the players the tabs have, the badge and background finders, a replaced icon, a covered tab and
     *      `CYLLocalizedString`, written under the tag `CYLDemoParity` and shown as a readout over the page. Off unless the extra is set.
     * [CN] 对照表成员的真机检查（`adb shell am start -n com.cyl.tabbar.demo/.MainActivity --ez cylParityDemo true`）：Tab 播放器的 `supports…`
     *      标志、角标与背景视图查找、被替换的图标、被覆盖的 Tab 与 `CYLLocalizedString`，以 `CYLDemoParity` 为标签记录，并作为读数显示在页面上。未设置该
     *      extra 时关闭。
     */
    private fun showParityReadout(controller: CYLTabBarController) {
        val bar = controller.tabBar
        fun marker(text: String, color: Int) = android.widget.TextView(this).apply {
            this.text = text; setTextColor(android.graphics.Color.WHITE); setBackgroundColor(color); textSize = 11f; setPadding(8, 2, 8, 2)
        }
        // [EN] The plus button's icon is replaced, then the buttons are rebuilt: the replacement must come along. [CN] 先替换 PlusButton 的图标再重建按钮：替换视图必须保留。
        val plusMarker = marker("PLUS", 0xFF1E8449.toInt())
        bar.plusButton?.cyl_replaceTabImageViewWithNewView(plusMarker, true)
        bar.cyl_reloadTabButtons()
        val buttons = bar.tabBarButtonArray
        buttons.getOrNull(0)?.cylShowBadgeValue("3")
        buttons.getOrNull(1)?.cyl_coverTabImageViewOrTabButton(false, marker("COVER", 0xFFC0392B.toInt()), CYLOffset.zero, true, 0f) { replaced, _, view ->
            android.util.Log.i("CYLDemoParity", "cover replaced=%s isCoverView=%s".format(replaced, view.cyl_tabButtonCoverView))
        }
        buttons.getOrNull(2)?.cyl_replaceTabImageViewWithNewView(marker("NEW", 0xFF2874A6.toInt()), CYLOffset(0f, 0f), true) { replaced, _, _ ->
            android.util.Log.i("CYLDemoParity", "replaceImageView replaced=%s".format(replaced))
        }
        // [EN] The tabs of this demo are static images: two items playing a GIF and a Lottie file give the players whose flags are read. [CN] 本 Demo 的 Tab 是静态图片：两个分别播放 GIF 与 Lottie 文件的 item 提供要读取标志的播放器。
        val items = listOf("GIF" to "file:///android_asset/cyl_tab_sample_animated.gif", "Lottie" to "file:///android_asset/green_lottie_tab_discover.json").map { (name, url) ->
            name to com.cyl.animateditem.CYLAnimatedItemView(this).apply { animationURL = url; title = name }
        }
        val readout = android.widget.TextView(this).apply {
            textSize = 10f; setTextColor(android.graphics.Color.WHITE); setPadding(12, 8, 12, 8); contentDescription = "Parity readout"
        }
        fun refresh() {
            val flags = items.map { (name, item) ->
                item.animationPlayer?.let { "%s player %s: speed=%s loops=%s progress=%s colors=%s".format(name, it.javaClass.simpleName, it.supportsSpeed, it.supportsLoops, it.supportsProgress, it.supportsColors) } ?: "$name: no player"
            }
            val lines = flags + listOf(
                "plus replacement after the rebuild: parent is the plus button=%s".format(plusMarker.parent === bar.plusButton),
                "badgeView=%s".format(bar.cyl_tabBadgeView()?.javaClass?.simpleName),
                "tabBackgroundView=%s shadow=%s".format(bar.cyl_tabBackgroundView(), bar.cyl_tabShadowImageView()?.javaClass?.simpleName),
                "CYLLocalizedString(plus)=%s / more=%s".format(CYLLocalizedString(this, "加号按钮"), CYLLocalizedString(this, "更多")),
            )
            lines.forEach { android.util.Log.i("CYLDemoParity", it) }
            readout.text = lines.joinToString("\n")
        }
        // [EN] Below the action bar (96 dp). [CN] 位于 ActionBar 下方（96 dp）。
        val panel = android.widget.LinearLayout(this).apply {
            orientation = android.widget.LinearLayout.VERTICAL; setBackgroundColor(0xCC000000.toInt())
            addView(android.widget.LinearLayout(context).apply { items.forEach { (_, item) -> addView(item, android.widget.LinearLayout.LayoutParams(160, 160)) } })
            addView(readout)
        }
        addContentView(panel, android.widget.FrameLayout.LayoutParams(android.widget.FrameLayout.LayoutParams.MATCH_PARENT, android.widget.FrameLayout.LayoutParams.WRAP_CONTENT, android.view.Gravity.TOP)
            .apply { topMargin = (96 * resources.displayMetrics.density).toInt() })
        panel.postDelayed({ refresh() }, 2500)
    }

    /**
     * [EN] Logs the tab bar notifications (`CYLTabBarLoginStateDidChangeNotification`, `CYLTabBarStyleTypeDidChangeNotification`,
     *      `CYLTabBarItemWidthDidChangeNotification`, ...) under the tag `CYLDemoNotification`, once per process: `adb logcat -s CYLDemoNotification`.
     * [CN] 以 `CYLDemoNotification` 为标签记录 TabBar 的通知，每个进程只注册一次：`adb logcat -s CYLDemoNotification`。
     */
    private fun logNotificationsOnce() {
        if (notificationToken != null) return
        notificationToken = CYLNotificationCenter.addObserver(null) { notification ->
            if (notification.name.startsWith("CYLTabBar")) android.util.Log.i("CYLDemoNotification", notification.name)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // [EN] The launch theme showed the launch picture; the app's own theme from here on. [CN] 启动主题显示启动图；此后使用应用自身主题。
        setTheme(R.style.Theme_CYLTabBarPages)
        super.onCreate(savedInstanceState)
        DemoText.attach(this)
        DemoPages.registerOnce()
        // [EN] Image names come from the iOS example's asset catalog first. [CN] 图片名称先在 iOS 示例的资源目录中查找。
        DemoAssets.install()
        DemoTheme.registerOnce()
        logNotificationsOnce()
        CYLPlusButton.registerPlusButton(DemoPlusButton.Provider)
        // [EN] Liquid Glass until another style is chosen from the action bar; the choice is kept, as on iOS. [CN] 默认液态玻璃，直到在 ActionBar 中选择其他样式；选择会保存，与 iOS 一致。
        showTabBar(DemoTabBarStyle.styleType(this))
        CYLThemeManager.defaultManager.addListener(skinListener)
        // [EN] Back pops the pages pushed on the selected tab first (`cyl_pushViewController`). [CN] 返回键先弹出选中 Tab 上 push 的页面（`cyl_pushViewController`）。
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                val page = controller?.selectedViewController
                if (page != null && page.isAdded && page.childFragmentManager.backStackEntryCount > 0) page.childFragmentManager.popBackStack() else finish()
            }
        })
    }

    /**
     * [EN] A new skin replaces the tab icons, so the cover is added again once they are in (docs/instructions/examples.md). The listener
     *      covers both ways to a skin, the action bar menu and the list rows.
     * [CN] 换肤会替换 Tab 图标，因此在新图标到位后重新添加封面（docs/instructions/examples.md）。监听器覆盖两种换肤途径：ActionBar 菜单与列表行。
     */
    private val skinListener = CYLThemeManager.Listener { _, _, _ ->
        controller?.let { it.view.postDelayed({ showFirstTabCover(it) }, COVER_DELAY_MS) }
    }

    override fun onDestroy() {
        CYLThemeManager.defaultManager.removeListener(skinListener)
        super.onDestroy()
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
        controller.tabBar.post { logParityValues(controller) }
        // [EN] After the tab animations loaded, so the players are there. [CN] 等 Tab 动画加载后，播放器才存在。
        if (intent.getBooleanExtra("cylParityDemo", false)) controller.tabBar.postDelayed({ showParityReadout(controller) }, 4000)
        // [EN] As in the iOS example: the action bar shows the selected page's tab title, also after it changes in place
        //      ("Change every title", skins, the plus button's title). The plus button's page follows the plus button's title.
        // [CN] 与 iOS 示例相同：ActionBar 显示选中页面的 Tab 标题，原地修改后（「Change every title」、皮肤、PlusButton 的标题）也会同步。
        //      PlusButton 的页面跟随 PlusButton 的标题。
        controller.viewControllers.forEach { it.cyl_navigationTitleFollowsTabBarItemTitle = true }
        DemoPlusButton.Provider.plusChildViewController().cyl_navigationTitleFollowsTabBarItemTitle = true
        controller.tabBar.tabBarButtonArray.getOrNull(1)?.cylShowBadgeValue("12")
        controller.tabBar.tabBarButtonArray.getOrNull(3)?.cylShowBadgeValue("")
        applyAndroidExtras(controller)
        controller.view.postDelayed({ showFirstTabCover(controller) }, COVER_DELAY_MS)
    }

    /** [EN] The cover's image for night mode or not: the iOS example's (tests replace it). [CN] 按是否夜间模式返回封面图：iOS 示例的图片（测试会替换）。 */
    internal var coverImage: (Boolean) -> Drawable? = { night ->
        (if (night) DemoAssets.drawable(this, "home_select_cover_dark") else null) ?: DemoAssets.drawable(this, "home_select_cover")
    }

    /**
     * [EN] The first tab's cover, as the iOS example shows it (`MainTabBarController.setSelectedCoverShow`): 1.5 s after the tab bar
     *      is created, over the whole button in both states, the app's own icon from the iOS example's assets, its dark image in
     *      while the bar is dark (system or skin). The library clears the covered tab's badge. Without Liquid Glass it lands with
     *      a short scale.
     * [CN] 第一个 Tab 的封面，与 iOS 示例一致（`MainTabBarController.setSelectedCoverShow`）：创建 TabBar 1.5 秒后覆盖整个按钮（两种状态），
     *      使用 iOS 示例资源中的本应用图标，TabBar 为深色时（系统或皮肤）用深色图。库会清除被覆盖 Tab 的角标。非液态玻璃样式带一次短缩放动画。
     */
    private fun showFirstTabCover(controller: CYLTabBarController) {
        if (this.controller !== controller) return
        val button = controller.tabBar.tabBarButtonArray.getOrNull(0) ?: return
        val cover = CYLTabBarCoverImageView(this, coverImage(false) ?: return, coverImage(true))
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
            item.itemId == MENU_FLAT -> chooseStyle(CYLEnums.CYLTabBarStyleType.FlatDesign)
            item.itemId == MENU_GLASS -> chooseStyle(CYLEnums.CYLTabBarStyleType.LiquidGlass)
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

    /** [EN] Keeps the style (the tag lists read it too), then creates the tab bar in it. [CN] 保存样式（TagList 也读取它），再以该样式创建 TabBar。 */
    private fun chooseStyle(style: CYLEnums.CYLTabBarStyleType) {
        DemoTabBarStyle.save(this, style)
        showTabBar(style)
    }

    private companion object {
        const val MENU_FLAT = 1
        const val MENU_GLASS = 2
        const val MENU_SKINS = 3
        const val MENU_EXTRAS = 4
        const val MENU_SKIN = 100
        const val COVER_DELAY_MS = 1500L
    }
}
