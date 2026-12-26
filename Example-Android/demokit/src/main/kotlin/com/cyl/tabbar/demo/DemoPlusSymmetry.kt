package com.cyl.tabbar.demo

import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.util.TypedValue
import android.view.Menu
import android.view.MenuItem
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLPlusButton
import com.cyl.tabbar.CYLPlusButtonSubclassing
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarItemButton
import com.cyl.tabbar.CYLTabCardItem
import com.cyl.tabbar.demokit.R

/**
 * [EN] `keepsTabBarItemsSymmetric` (docs/PlusButton-Symmetry.md): a tab bar with the PlusButton and a chosen number of tabs, a chosen
 *      `indexOfPlusButtonInTabBar` (none, first, middle, last), the symmetry switched on or off, and the PlusButton's own page on or off.
 *      With the symmetry on (the default) the PlusButton is always the middle of the visible items, the requested index is not read, and
 *      the tabs that do not fit fold into "More", and the two sides of the bar keep the same number of items; off, the earlier behavior
 *      comes back. The style (classic, Flat Design, Liquid Glass) is the action bar switch of the other demos. The overflow menu's "Show all tabs" (off by default) sets `cyl_showsAllTabs`, which lifts the tab limit. With the symmetry on (the default), an even number of tabs keeps every tab in the bar with no "More", and an odd number still folds two tabs into "More" so the two sides keep the same count (at five tabs the bar looks the same either way); with the symmetry off every tab stays in the bar. Every control has a view
 *      tag (`symmetry-tabs-minus`, `symmetry-tabs-plus`, `symmetry-index`, `symmetry-switch`, `symmetry-page`, `symmetry-summary`) for
 *      UI tests; the two tab count buttons also have a spoken label ("Remove a tab", "Add a tab"), the other controls are spoken by
 *      their text.
 * [CN] `keepsTabBarItemsSymmetric`（docs/PlusButton-Symmetry.md）：带 PlusButton 的 TabBar，可选 Tab 个数、`indexOfPlusButtonInTabBar`
 *      （无、第一个、中间、最后）、开关对称、PlusButton 自己的页面。对称开启（默认）时 PlusButton 始终是可见项的中间，不读取请求的下标，放不下的
 *      Tab 折叠进“更多”，TabBar 两侧的项数保持相同；关闭则恢复之前的行为。样式（经典、扁平、液态玻璃）使用其他演示的 ActionBar 开关。溢出菜单中的 “Show all tabs”（默认关闭）设置 `cyl_showsAllTabs`，取消 Tab 数的限制。对称开启（默认）时，偶数个 Tab 让所有 Tab 都留在 TabBar 中且不显示「更多」，奇数个时仍有两个 Tab 折叠进「更多」，两侧项数相同（5 个 Tab 时两种设置显示相同）；对称关闭时所有 Tab 都留在 TabBar 中。每个控件都有 view tag
 *      （`symmetry-tabs-minus`、`symmetry-tabs-plus`、`symmetry-index`、`symmetry-switch`、`symmetry-page`、`symmetry-summary`），供 UI 测试使用；
 *      两个 Tab 数按钮另有朗读标签（“Remove a tab”“Add a tab”），其他控件由其文字朗读。
 */
class DemoPlusSymmetryActivity : AppCompatActivity() {

    /** [EN] What `indexOfPlusButtonInTabBar()` answers. [CN] `indexOfPlusButtonInTabBar()` 的返回值。 */
    private enum class Requested(val label: String) {
        None("None"), First("First"), Middle("Middle"), Last("Last");

        fun index(tabs: Int) = when (this) {
            None -> CYLPlusButton.INDEX_NOT_SET
            First -> 0
            Middle -> tabs / 2
            Last -> tabs
        }

        fun next() = values()[(ordinal + 1) % values().size]
    }

    private var tabs = 5
    private var requested = Requested.None
    private var symmetric = true
    private var plusPage = true
    private var showsAllTabs = false
    private var controller: CYLTabBarController? = null
    private lateinit var barHost: LinearLayout
    private lateinit var summary: TextView
    private lateinit var indexButton: Button
    private lateinit var switchButton: Button
    private lateinit var pageButton: Button

    private fun dp(value: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics).toInt()

    private val isNight: Boolean
        get() = resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK == android.content.res.Configuration.UI_MODE_NIGHT_YES

    /**
     * [EN] A button found by its view tag in UI tests; `spoken` is the label a screen reader says, left null where the button's text is
     *      read already (a content description would replace the text).
     * [CN] UI 测试按 view tag 找到的按钮；`spoken` 是读屏器朗读的标签，按钮文字已会被朗读时为 null（content description 会取代文字）。
     */
    private fun control(identifier: String, spoken: String? = null, onTap: (Button) -> Unit) = Button(this).apply {
        isAllCaps = false
        tag = identifier
        if (spoken != null) contentDescription = spoken
        setOnClickListener { onTap(this) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        DemoText.attach(this)
        DemoAssets.install()
        // [EN] The words are those of the iOS PlusSymmetryDemoViewController ("Symmetric PlusButton", "Tabs", "Index", "Symmetric", "PlusButton page"), in plain English: the shared example bundle has no entry for them, so they skip `cylDemoText` (scripts/android-demo-strings.py reads only those calls), and each text is one string in one language.
        // [CN] 用词与 iOS 的 PlusSymmetryDemoViewController 相同（“Symmetric PlusButton”“Tabs”“Index”“Symmetric”“PlusButton page”），为纯英文：共享示例 bundle 中没有它们的条目，所以不经过 `cylDemoText`（scripts/android-demo-strings.py 只读取这些调用），每段文字都是一种语言的一个字符串。
        title = "Symmetric PlusButton"
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cylDemoPlate(context)
        }
        // [EN] The window is edge to edge and the action bar overlays the page: the top inset the page gets (measured on API 37: 231 px at
        //      420 dpi, the status bar's 63 plus the action bar's 168) already reaches the bottom of the action bar, so it alone is the top
        //      padding. Other API levels were not measured. [CN] 窗口是边到边的，操作栏覆盖在页面之上：页面得到的顶部 inset（在 API 37 上实测：420 dpi 下为
        //      231 px，即状态栏的 63 加操作栏的 168）已经到达操作栏的底部，所以只用它作为顶部内边距。其他 API 级别没有实测。
        val actionBar = TypedValue().let { if (theme.resolveAttribute(androidx.appcompat.R.attr.actionBarSize, it, true)) TypedValue.complexToDimensionPixelSize(it.data, resources.displayMetrics) else dp(56f) }
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12f), actionBar, dp(12f), dp(8f))
            // [EN] The top padding comes from the window insets, not from a private resource. [CN] 顶部内边距取自窗口 inset，而不是系统私有资源。
            ViewCompat.setOnApplyWindowInsetsListener(this) { view, insets ->
                view.setPadding(dp(12f), insets.getInsets(WindowInsetsCompat.Type.systemBars()).top, dp(12f), dp(8f))
                insets
            }
        }
        summary = TextView(this).apply {
            // [EN] Dark text on the light page, light text on the dark one. [CN] 浅色页面用深色文字，深色页面用浅色文字。
            setTextColor(Color.parseColor(if (isNight) "#EBEBF5" else "#3C3C43"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            tag = "symmetry-summary"
        }
        panel.addView(summary)
        val tabsRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        tabsRow.addView(control("symmetry-tabs-minus", "Remove a tab") { if (tabs > 0) { tabs--; rebuild() } }.apply { text = "−" }, LinearLayout.LayoutParams(0, -2, 1f))
        tabsRow.addView(control("symmetry-tabs-plus", "Add a tab") { if (tabs < MAX_TABS) { tabs++; rebuild() } }.apply { text = "+" }, LinearLayout.LayoutParams(0, -2, 1f))
        indexButton = control("symmetry-index") { requested = requested.next(); rebuild() }
        switchButton = control("symmetry-switch") { symmetric = !symmetric; rebuild() }
        pageButton = control("symmetry-page") { plusPage = !plusPage; rebuild() }
        tabsRow.addView(indexButton, LinearLayout.LayoutParams(0, -2, 2f))
        panel.addView(tabsRow)
        val switchRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        switchRow.addView(switchButton, LinearLayout.LayoutParams(0, -2, 1f))
        switchRow.addView(pageButton, LinearLayout.LayoutParams(0, -2, 1f))
        panel.addView(switchRow)
        column.addView(panel, LinearLayout.LayoutParams(-1, -2))
        barHost = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        column.addView(barHost, LinearLayout.LayoutParams(-1, 0, 1f))
        setContentView(column)
        rebuild()
    }

    /**
     * [EN] Creates the tab bar controller again with the chosen values (the plus button provider is registered again first).
     * [CN] 以所选的值重新创建 TabBarController（先重新注册 PlusButton 提供者）。
     */
    private fun rebuild() {
        controller?.let { old ->
            supportFragmentManager.beginTransaction().apply { old.viewControllers.forEach { if (it.isAdded) remove(it) } }.commitNowAllowingStateLoss()
            barHost.removeAllViews()
        }
        CYLPlusButton.registerPlusButton(Provider(requested.index(tabs), symmetric, if (plusPage) TextPageFragment.newInstance("PlusButton\nplusChildViewController") else null))
        val pages = (0 until tabs).map { TextPageFragment.newInstance(DemoTabs.titles[it % 4] + " ${it + 1}") }
        val made = CYLTabBarController(this, pages, DemoTabs.attributes(this, tabs), DemoTabBarStyle.styleType(this), CONTEXT)
        controller = made
        // [EN] A tap on "More" opens the sheet to reorder the tabs; this page keeps its own stored order. [CN] 点击“更多”弹出排序 Tab 的面板；本页面单独保存顺序。
        made.cyl_tabOrderStorageKey = "cyl.tabOrder.symmetryDemo"
        // [EN] Android only: true lifts the tab limit (the overflow menu's "Show all tabs"): with the symmetry on, an even count shows every tab with no "More" and an odd count still folds two tabs into "More"; with it off every tab shows. The default false is the earlier behavior. [CN] 仅 Android：为 true 时取消 Tab 数限制（溢出菜单的 "Show all tabs"）：对称开启时，偶数个 Tab 显示所有 Tab 且没有「更多」，奇数个时仍有两个 Tab 折叠进「更多」；对称关闭时显示所有 Tab。默认的 false 为之前的行为。
        made.cyl_showsAllTabs = showsAllTabs
        // [EN] A long press opens the tab card (docs/Tab-Card.md) with the shared demo rows: tab 1 `row1`; tab 2 `row1` (with an unread dot) and `row2`;
        //      tab 3 `row1`, `row2` (no icon), `row3` (with a dot), `row4` and `create` ("New item", kind create); the plus button `row1` and `create`.
        //      A chosen row shows in the summary.
        // [CN] 长按打开 Tab 卡片（docs/Tab-Card.md），使用共用的演示行：第 1 个 Tab 为 `row1`；第 2 个 Tab 为 `row1`（带未读圆点）与 `row2`；第 3 个 Tab 为
        //      `row1`、`row2`（无图标）、`row3`（带圆点）、`row4` 与 `create`（“New item”，类型 create）；PlusButton 为 `row1` 与 `create`。所选的行显示在摘要中。
        made.cyl_itemsForLongPressControlBlock = { _, control ->
            fun icon(id: Int) = ContextCompat.getDrawable(this, id)
            fun row(identifier: String, title: String, image: Int? = null, dot: Boolean = false, kind: CYLEnums.CYLTabCardItemKind = CYLEnums.CYLTabCardItemKind.Normal) =
                CYLTabCardItem(identifier, title, image?.let { icon(it) }, showsUnreadDot = dot, kind = kind, action = { summary.text = getString(R.string.symmetry_demo_chosen, title) })
            val info = android.R.drawable.ic_menu_info_details
            val edit = android.R.drawable.ic_menu_edit
            val create = row("create", "New item", kind = CYLEnums.CYLTabCardItemKind.Create)
            when ((control as? CYLTabBarItemButton)?.index ?: -1) {
                0 -> listOf(row("row1", "Row 1", info))
                1 -> listOf(row("row1", "Row 1", info, dot = true), row("row2", "Row 2", edit))
                2 -> listOf(row("row1", "Row 1", info), row("row2", "Row 2"), row("row3", "Row 3", info, dot = true), row("row4", "Row 4", edit), create)
                else -> if (control is CYLPlusButton) listOf(row("row1", "Row 1", info), create) else null
            }
        }
        barHost.addView(made.view, LinearLayout.LayoutParams(-1, -1))
        indexButton.text = "Index: ${requested.label}"
        switchButton.text = "Symmetric: ${if (symmetric) "on" else "off"}"
        pageButton.text = "PlusButton page: ${if (plusPage) "on" else "off"}"
        summary.text = "Tabs: $tabs"
    }

    override fun onCreateOptionsMenu(menu: Menu): Boolean {
        DemoTabBarStyle.addMenuItem(this, menu)
        // [EN] A checkable item, so a screen reader says whether it is on. [CN] 可勾选的项，读屏器会朗读是否开启。
        menu.add(Menu.NONE, MENU_SHOWS_ALL_TABS, Menu.NONE, getString(R.string.symmetry_show_all_tabs)).apply {
            isCheckable = true
            isChecked = showsAllTabs
        }
        return true
    }

    override fun onOptionsItemSelected(item: MenuItem): Boolean {
        if (item.itemId == MENU_SHOWS_ALL_TABS) {
            showsAllTabs = !showsAllTabs
            invalidateOptionsMenu()
            rebuild()
            return true
        }
        return DemoTabBarStyle.onMenuItemSelected(this, item) { invalidateOptionsMenu(); rebuild() } || super.onOptionsItemSelected(item)
    }

    override fun onDestroy() {
        CYLPlusButton.removePlusButtonForTabBarContext(CONTEXT)
        super.onDestroy()
    }

    /**
     * [EN] The demo's plus button: `requested` is what `indexOfPlusButtonInTabBar()` answers (read only when `symmetric` is false).
     * [CN] 演示的 PlusButton：`requested` 是 `indexOfPlusButtonInTabBar()` 的返回值（仅在 `symmetric` 为 false 时被读取）。
     */
    private class Provider(private val requested: Int, private val symmetric: Boolean, private val page: Fragment?) : CYLPlusButtonSubclassing {
        override fun plusButton(context: Context): CYLPlusButton = DemoPlusButton(context)
        override fun indexOfPlusButtonInTabBar() = requested
        override fun plusChildViewController() = page
        override fun keepsTabBarItemsSymmetric() = symmetric
        override fun tabBarContext() = CONTEXT
    }

    private companion object {
        const val CONTEXT = "CYLPlusSymmetryDemo"
        const val MAX_TABS = 8
        // [EN] The overflow menu item "Show all tabs" (the style items use 0x5716 and 0x5717). [CN] 溢出菜单的 "Show all tabs" 项（样式项使用 0x5716 与 0x5717）。
        const val MENU_SHOWS_ALL_TABS = 0x5718
    }
}
