package com.cyl.tabbar.example.remoteconfig

import android.graphics.Color
import com.cyl.tabbar.CYLThemeManager
import com.cyl.tabbar.demo.DemoTheme

/**
 * [EN] The skins of this demo: the 17 of the iOS example (`DemoTheme.all`: five color skins, eleven holiday skins with their icons, the network
 *      skin) that the app ships, plus the skins a remote `CYLTabBarControllerThemes` brings (`campaign`), which the app never shipped: they are
 *      made here from their colors and registered on the theme manager, so even a skin nobody built into the app switches without a new tab bar.
 *      The remote parameter `CYLTabBarControllerThemeIdentifier` names one; `CYLDemoThemeFollowsSystem` makes dark mode choose "Dark" (as the
 *      iOS example's "follow system" row) and brings the skin back when it ends.
 * [CN] 本演示的皮肤：App 随包带的 iOS 示例的 17 个皮肤（`DemoTheme.all`：五个配色皮肤、十一个带图标的节日皮肤、网络皮肤），以及远程
 *      `CYLTabBarControllerThemes` 带来的皮肤（`campaign`），后者 App 从未随包：它们在这里由颜色生成并注册到主题管理器，因此连没有人内置到
 *      App 中的皮肤也能切换，不需要新的 TabBar。远程参数 `CYLTabBarControllerThemeIdentifier` 指定其一；`CYLDemoThemeFollowsSystem` 使深色模式选用
 *      "Dark"（即 iOS 示例的“跟随系统”行），深色模式结束时恢复原皮肤。
 */
object Skins {
    const val DEFAULT = "Default"
    const val DARK = "Dark"

    /** [EN] The skins the fake console offers: the app's own 17 and the remote-only one. [CN] fake 控制台提供的皮肤：App 自己的 17 个与仅远程的一个。 */
    val consoleSkins: List<String> by lazy { DemoTheme.all.map { it.name } + REMOTE_ONLY }
    const val REMOTE_ONLY = "campaign"

    /** [EN] Registers the app's skins, and the ones a remote `CYLTabBarControllerThemes` (a map id -> named values) brings. [CN] 注册 App 的皮肤，以及远程 `CYLTabBarControllerThemes`（id -> 命名值）带来的皮肤。 */
    fun register(manager: CYLThemeManager, remoteThemes: Map<*, *>?) {
        DemoTheme.all.forEach { if (it.name !in manager.themeIdentifiers) manager.addThemeIdentifier(it.name, it) }
        remoteThemes?.forEach { (id, values) ->
            val name = id?.toString() ?: return@forEach
            if (name in DemoTheme.all.map { it.name }) return@forEach
            val map = values as? Map<*, *> ?: return@forEach
            manager.addThemeIdentifier(name, DemoTheme(name, color(map["CYLTabBarItemSelectedTitleColor"]), color(map["CYLTabBarBackgroundColor"]), color(map["CYLTabBarItemTitleColor"])))
        }
    }

    /**
     * [EN] Switches to [name]. With [followsSystem], dark mode chooses "Dark" and light mode the skin that was chosen (as `setFollowsSystem` of
     *      the iOS example); without it the choice is final. [dark]: whether the system is in dark mode now.
     * [CN] 切换到 [name]。[followsSystem] 时，深色模式选用 "Dark"，浅色模式选用所选皮肤（与 iOS 示例的 `setFollowsSystem` 相同）；否则选择即最终结果。
     *      [dark]：系统当前是否为深色模式。
     */
    fun apply(manager: CYLThemeManager, name: String, followsSystem: Boolean, dark: Boolean) {
        val chosen = if (name in manager.themeIdentifiers) name else DEFAULT
        manager.identifierForTrait = if (followsSystem) { isDark -> if (isDark) DARK else chosen } else null
        manager.currentThemeIdentifier = if (followsSystem && dark) DARK else chosen
    }

    /**
     * [EN] The colors of the page plate behind the glass (docs/instructions/examples.md: the glass needs colors to bend and blur): from the skin's bar
     *      color toward its tint, light enough to read dark text on a light bar and dark on a dark one; a skin without colors gets the demo's own
     *      mint-gray gradient. [CN] 玻璃背后页面背板的颜色（玻璃需要有颜色可折射、可模糊）：由皮肤的 TabBar 色向强调色渐变；没有颜色的皮肤使用演示自己的薄荷灰渐变。
     */
    fun plateColors(theme: DemoTheme?): IntArray {
        val bar = theme?.bar ?: return intArrayOf(0xFFA6FFE8.toInt(), 0xFFAFDCD9.toInt(), 0xFFB8B8C9.toInt())
        val tint = theme.tint ?: bar
        return intArrayOf(bar, mix(bar, tint, 0.45f), mix(bar, tint, 0.8f))
    }

    /** [EN] Black or white text, whichever reads better on the plate. [CN] 在背板上更易读的黑色或白色文字。 */
    fun textOn(plate: IntArray): Int {
        val luminance = plate.map { (0.299 * ((it shr 16) and 0xFF) + 0.587 * ((it shr 8) and 0xFF) + 0.114 * (it and 0xFF)) / 255 }.average()
        return if (luminance < 0.55) WHITE else DEFAULT_TEXT
    }

    /** [EN] The colors of a skin's page (background, text, accent), derived from the skin's bar and tint. [CN] 皮肤页面的颜色（背景、文字、强调色），由皮肤的 TabBar 色与强调色推导。 */
    class PageColors(val background: Int, val text: Int, val accent: Int)

    fun pageColors(theme: DemoTheme?): PageColors {
        val bar = theme?.bar
        val accent = bar ?: theme?.tint ?: DEFAULT_ACCENT
        return PageColors(
            background = bar?.let { mix(it, WHITE, 0.88f) } ?: WHITE,
            text = bar?.let { mix(it, BLACK, 0.55f) } ?: DEFAULT_TEXT,
            accent = accent,
        )
    }

    // [EN] Plain ARGB arithmetic, no android.graphics, so a unit test runs it. [CN] 纯 ARGB 运算，不用 android.graphics，单元测试可以直接运行。
    private fun mix(color: Int, other: Int, amount: Float): Int {
        fun channel(shift: Int) = ((((color shr shift) and 0xFF) * (1 - amount)) + (((other shr shift) and 0xFF) * amount)).toInt()
        return (0xFF shl 24) or (channel(16) shl 16) or (channel(8) shl 8) or channel(0)
    }

    private fun color(value: Any?): Int? = (value as? String)?.let { runCatching { Color.parseColor(it) }.getOrNull() }

    private const val WHITE = -0x1
    private const val BLACK = -0x1000000
    private const val DEFAULT_TEXT = -0xe3e3e2 // #1C1C1E
    private const val DEFAULT_ACCENT = -0xff8001 // #007FFF-ish blue
}
