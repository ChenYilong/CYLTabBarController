package com.cyl.tabbar.example.rive

import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.content.Context
import androidx.core.content.ContextCompat
import androidx.fragment.app.Fragment
import com.cyl.tabbar.CYLConstants
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLPlusButton
import com.cyl.tabbar.CYLPlusButtonSubclassing
import com.cyl.tabbar.CYLTabBarAnimationURLWithOptions
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLThemeManager
import com.cyl.tabbar.demo.DemoTabBarActivity

/**
 * [EN] The tabs of Example-Rive (iOS `Tab` in TabItems.swift): each icon is an artboard of the course's icons.riv, given as
 *      `CYLTabBarRiveURL` with its state machine and its "active" input, like a Lottie or PAG file. Timer is not a tab: the
 *      plus button takes its place, as a phone tab bar shows at most 5 items.
 * [CN] Example-Rive 的 Tab（iOS TabItems.swift 中的 `Tab`）：每个图标是课程 icons.riv 中的一个画板，以 `CYLTabBarRiveURL` 传入，带状态机与
 *      "active" 输入，与 Lottie、PAG 文件一样。Timer 不是 Tab：手机 TabBar 最多显示 5 项，PlusButton 占用它的位置。
 */
enum class CourseTab(val artboard: String, val stateMachine: String, val icon: Int) {
    Chat("CHAT", "CHAT_Interactivity", android.R.drawable.ic_dialog_email),
    Search("SEARCH", "SEARCH_Interactivity", android.R.drawable.ic_menu_search),
    Timer("TIMER", "TIMER_Interactivity", android.R.drawable.ic_menu_recent_history),
    Bell("BELL", "BELL_Interactivity", android.R.drawable.ic_popup_reminder),
    User("USER", "USER_Interactivity", android.R.drawable.ic_menu_myplaces);

    /** [EN] The Rive keys of the tab's icon. [CN] Tab 图标的 Rive key。 */
    val animationAttributes: Map<String, Any?>
        get() = mapOf(
            CYLConstants.CYLTabBarRiveURL to CYLTabBarAnimationURLWithOptions("icons.riv", mapOf(
                CYLConstants.CYLTabBarAnimationOptionRiveArtboard to artboard,
                CYLConstants.CYLTabBarAnimationOptionRiveStateMachine to stateMachine,
                CYLConstants.CYLTabBarAnimationOptionRiveInput to "active",
            ) + CourseAppearance.tintOptions(this)),
            CYLConstants.CYLTabBarRiveSize to "{32, 32}",
        )

    fun attributes(context: Context): Map<String, Any?> {
        val image = ContextCompat.getDrawable(context, icon)
        return mapOf(CYLConstants.CYLTabBarItemTitle to name, CYLConstants.CYLTabBarItemImage to image, CYLConstants.CYLTabBarItemSelectedImage to image) + animationAttributes
    }

    fun page(): Fragment = when (this) {
        Chat -> CoursesPage()
        Search -> SideMenuPage()
        Timer -> OnboardingPage()
        Bell -> BellPage()
        User -> SignInPage()
    }
}

/** [EN] The course's accent color (iOS `RivePlusButton.courseColor`). [CN] 课程的强调色（iOS `RivePlusButton.courseColor`）。 */
object CourseColors {
    val accent = Color.rgb(0x78, 0x50, 0xF0)
}

/**
 * [EN] As iOS Example-Rive (9a64feea): the course follows the system light / dark mode by default, every Rive icon takes its
 *      title color (`tint` "title"): label colors when unselected, system blue when selected. `CYLDemoRiveForcesDark`
 *      restores the dark bar; `CYLDemoRiveFixedTint` gives Search a fixed tint, drawn only while it is unselected.
 * [CN] 与 iOS Example-Rive（9a64feea）相同：课程默认跟随系统浅色 / 深色，每个 Rive 图标使用其标题颜色（`tint` "title"）：未选中为 label 颜色，
 *      选中为系统蓝。`CYLDemoRiveForcesDark` 恢复深色 TabBar；`CYLDemoRiveFixedTint` 为 Search 设置固定着色，只在未选中时绘制。
 */
object CourseAppearance {
    var followsSystem = true
    /** [EN] iOS `-CYLDemoRiveFixedTint YES`: Search gets the fixed tint #1C1C1E + darkTint #FFFFFF. [CN] iOS `-CYLDemoRiveFixedTint YES`：Search 使用固定着色 #1C1C1E + darkTint #FFFFFF。 */
    var fixedTintOnSearch = false

    /** [EN] The tint options of a tab when following the system. [CN] 跟随系统时 Tab 的着色选项。 */
    fun tintOptions(tab: CourseTab): Map<String, String> = when {
        !followsSystem -> emptyMap()
        fixedTintOnSearch && tab == CourseTab.Search -> mapOf(CYLConstants.CYLTabBarAnimationOptionTint to "#1C1C1E", CYLConstants.CYLTabBarAnimationOptionDarkTint to "#FFFFFF")
        else -> mapOf(CYLConstants.CYLTabBarAnimationOptionTint to "title")
    }
}

/**
 * [EN] The Android port of Example-Rive (iOS `SceneDelegate` + `RiveTabBarController` + `CourseTabBarController`): a dark
 *      tab bar with white tints, Rive tab icons, the "Start" plus button, the shared plus button badge, and the Grapefruit
 *      skin swapping the icons of "Chat" and "User" in place (#216). With the Rive icons and the SVGA keys the tab items are
 *      built in code; only the SVGA configuration mode reads a configuration file (SVGATabIcons.kt).
 * [CN] Example-Rive 的 Android 版（iOS `SceneDelegate` + `RiveTabBarController` + `CourseTabBarController`）：白色强调色的深色 TabBar、Rive Tab
 *      图标、"Start" PlusButton、共用的 PlusButton 角标，以及西柚皮肤原地互换 "Chat" 与 "User" 的图标（#216）。使用 Rive 图标与 SVGA key 时
 *      Tab item 在代码中创建；只有 SVGA 配置文件模式读取配置文件（SVGATabIcons.kt）。
 */
class MainActivity : DemoTabBarActivity() {

    private val themeListener = CYLThemeManager.Listener { _, _, _ -> applySkinAnimations() }

    override fun onCreate(savedInstanceState: Bundle?) {
        // [EN] The launch theme showed the launch picture; the app's own theme from here on. [CN] 启动主题显示启动图；此后使用应用自身主题。
        setTheme(R.style.Theme_CYLTabBarExample)
        // [EN] `CourseTabBarController`: `overrideUserInterfaceStyle = .dark`, the course is dark. [CN] `CourseTabBarController`：`overrideUserInterfaceStyle = .dark`，课程为深色。
        // [EN] iOS 9a64feea: the course follows the system light / dark mode by default; `CYLDemoRiveForcesDark` restores the dark
        //      bar with white tints. [CN] iOS 9a64feea：课程默认跟随系统浅色 / 深色；`CYLDemoRiveForcesDark` 恢复白色着色的深色 TabBar。
        CourseAppearance.followsSystem = !intent.getBooleanExtra("CYLDemoRiveForcesDark", false)
        CourseAppearance.fixedTintOnSearch = intent.getBooleanExtra("CYLDemoRiveFixedTint", false)
        delegate.localNightMode = if (CourseAppearance.followsSystem) androidx.appcompat.app.AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM
            else androidx.appcompat.app.AppCompatDelegate.MODE_NIGHT_YES
        super.onCreate(savedInstanceState)
        CYLThemeManager.defaultManager.addListener(themeListener)
    }

    /** [EN] A live light / dark switch (the manifest handles uiMode): the tints follow it. [CN] 运行中切换浅色 / 深色（清单处理 uiMode）：着色随之变化。 */
    override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
        super.onConfigurationChanged(newConfig)
        if (CourseAppearance.followsSystem) tabBarController?.applyCourseAppearance()
    }

    override fun onDestroy() {
        CYLThemeManager.defaultManager.removeListener(themeListener)
        super.onDestroy()
    }

    override fun makeTabBarController(style: CYLEnums.CYLTabBarStyleType): CYLTabBarController {
        val source = CYLDemoTabIconSource.current(this)
        // [EN] Issue #415: the same tab bar with SVGA icons from a configuration file (SVGATabIcons.kt). [CN] Issue #415：同一个 TabBar，SVGA 图标来自配置文件（SVGATabIcons.kt）。
        if (source == CYLDemoTabIconSource.SVGAConfigurationFile) {
            CYLDemoSVGAConfiguration.makeTabBarController(this)?.let { return it.apply { tabBarStyleType = style; applyCourseAppearance() } }
        }
        CYLPlusButton.registerPlusButton(StartPlusButton)
        val tabs = CourseTab.entries.filter { it != CourseTab.Timer }
        // [EN] Issue #415: SVGA icons given with the SVGA initialization keys, one for one with the Rive ones. [CN] Issue #415：用 SVGA 初始化 key 提供的 SVGA 图标，与 Rive 图标一一对应。
        // [EN] With the boolean extra `CYLDemoAnimationTint`, the SVGA icons follow their title colors (the `tint` option "title"), as
        //      on iOS. [CN] 带布尔 extra `CYLDemoAnimationTint` 时，SVGA 图标跟随标题颜色（`tint` 选项 "title"），与 iOS 相同。
        val tinted = intent.getBooleanExtra("CYLDemoAnimationTint", false)
        val attributes = tabs.map { tab -> if (source == CYLDemoTabIconSource.SVGAKeys) tab.attributes(this).filterKeys { !it.startsWith("CYLTabBarRive") } + tab.svgaAttributes(tinted) else tab.attributes(this) }
        return CYLTabBarController(this, tabs.map { it.page() }, attributes, style, StartPlusButton.CONTEXT).apply { applyCourseAppearance() }
    }

    /** [EN] `applyCourseTabBarAppearance()`: dark, translucent, white tints. [CN] 深色、半透明、白色强调色。 */
    private fun CYLTabBarController.applyCourseAppearance() {
        if (CourseAppearance.followsSystem) {
            // [EN] iOS: normal icon and title `.label`, selected `.systemBlue` (dynamic colors). [CN] iOS：未选中为 `.label`，选中为 `.systemBlue`（动态颜色）。
            val night = (resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) == android.content.res.Configuration.UI_MODE_NIGHT_YES
            val label = if (night) Color.WHITE else Color.BLACK
            cyl_tabBarBackgroundColor = if (night) Color.argb(204, 0x17, 0x20, 0x3A) else Color.argb(235, 0xF9, 0xF9, 0xF9)
            cyl_tabBarItemTitleColor = label
            cyl_tabBarItemImageColor = label
            setTintColor(if (night) Color.rgb(0x0A, 0x84, 0xFF) else Color.rgb(0x00, 0x7A, 0xFF))
            return
        }
        cyl_tabBarBackgroundColor = Color.argb(204, 0x17, 0x20, 0x3A)
        cyl_tabBarItemTitleColor = Color.argb(153, 255, 255, 255)
        cyl_tabBarItemImageColor = Color.argb(153, 255, 255, 255)
        setTintColor(Color.WHITE)
    }

    /** [EN] #216: the Grapefruit skin swaps the icons of "Chat" and "User". [CN] #216：西柚皮肤互换 "Chat" 与 "User" 的图标。 */
    private fun applySkinAnimations() {
        val controller = tabBarController ?: return
        if (CYLDemoTabIconSource.current(this) != CYLDemoTabIconSource.Rive) return
        val swaps = CYLThemeManager.defaultManager.currentThemeIdentifier == "Grapefruit"
        controller.updateTabBarItemAtIndex(0, (if (swaps) CourseTab.User else CourseTab.Chat).animationAttributes)
        controller.updateTabBarItemAtIndex(controller.viewControllers.lastIndex, (if (swaps) CourseTab.Chat else CourseTab.User).animationAttributes)
    }
}

/**
 * [EN] Example-Rive's plus button (iOS `RivePlusButton`): a purple circle with a plus, the title "Start" aligned with the tab
 *      titles (#636), between Search and Bell, whose page is the course's onboarding. Example-PAG shows the other layout.
 * [CN] Example-Rive 的 PlusButton（iOS `RivePlusButton`）：带加号的紫色圆形，标题 "Start" 与 Tab 标题对齐（#636），位于 Search 与 Bell 之间，
 *      其页面是课程的引导页。Example-PAG 演示另一种布局。
 */
object StartPlusButton : CYLPlusButtonSubclassing {
    const val CONTEXT = "ExampleRive"

    override fun plusButton(context: Context): CYLPlusButton = CYLPlusButton(context).apply {
        val density = resources.displayMetrics.density
        fun circle(fill: Int, plus: Int) = android.graphics.drawable.LayerDrawable(arrayOf(
            GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(fill) },
            ContextCompat.getDrawable(context, android.R.drawable.ic_input_add)?.mutate()?.apply { setTint(plus) },
        )).apply {
            setLayerInset(1, (10 * density).toInt(), (10 * density).toInt(), (10 * density).toInt(), (10 * density).toInt())
            // [EN] An aligned title places the image right above it, whatever the height methods say, so the image's size raises the
            //      button above the bar (docs/instructions/examples.md). [CN] 标题对齐时图片紧贴在标题上方（高度方法不起作用），因此由图片尺寸让按钮凸出 TabBar。
            setLayerSize(0, (60 * density).toInt(), (60 * density).toInt())
        }
        setImageDrawable(circle(CourseColors.accent, Color.WHITE))
        setSelectedImageDrawable(circle(Color.rgb(255, 214, 10), Color.BLACK))
        // [EN] No title colors of its own, as iOS: the tab bar's title colors apply, on a light and on a dark bar.
        // [CN] 与 iOS 相同，不设置自己的标题颜色：浅色与深色 TabBar 都使用 TabBar 的标题颜色。
        setTitle("Start")
        minimumWidth = (44 * density).toInt()
        minimumHeight = (44 * density).toInt()
    }

    override fun indexOfPlusButtonInTabBar() = 2
    override fun alignsTitleWithTabBarItemTitles() = true
    override fun plusChildViewController(): Fragment = CourseTab.Timer.page()
    override fun tabBarContext() = CONTEXT
}
