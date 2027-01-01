package com.cyl.tabbar.demo

import android.content.Context
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import com.cyl.tabbar.CYLConstants
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLPlusButton
import com.cyl.tabbar.CYLPlusButtonSubclassing
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarScrollMode

/**
 * [EN] The scrollable mode and swiping between tabs (docs/Tab-Bar-Scroll.md): eight tabs, a style switch (Liquid Glass, Flat Design,
 *      default), a raised PlusButton with its own page, one without a page or none, right to left, and the fixed mode to compare.
 *      Swiping the pages is on, from the configuration; Tab D needs a login. The controls have the view tags `scroll-style`, `scroll-plus`, `scroll-direction` and
 *      `scroll-mode`; a screen reader reads their text.
 * [CN] 滚动模式与滑动切换 Tab（docs/Tab-Bar-Scroll.md）：8 个 Tab、样式开关（液态玻璃、扁平、默认）、带自己页面的凸起 PlusButton、无页面的
 *      PlusButton 或没有 PlusButton、从右到左，以及用于对比的固定模式。页面滑动由配置开启；Tab D 需要登录。控件的 view tag 为 `scroll-style`、
 *      `scroll-plus`、`scroll-direction` 与 `scroll-mode`；读屏器朗读其文字。
 */
class DemoScrollableActivity : AppCompatActivity() {

    private enum class Plus(val label: String) { Page("with a page"), NoPage("without a page"), None("none") }

    private val styles = listOf(CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.Default)
    private var style = 0
    private var plus = Plus.Page
    private var rightToLeft = false
    private var scrollable = true
    private var loggedOut = false
    private var controller: CYLTabBarController? = null
    private lateinit var barHost: LinearLayout
    private val buttons = mutableListOf<Pair<Button, () -> String>>()

    private fun dp(value: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics).toInt()

    private fun control(identifier: String, label: () -> String, onTap: () -> Unit) = Button(this).apply {
        isAllCaps = false
        tag = identifier
        setOnClickListener { onTap(); rebuild() }
        buttons += this to label
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        DemoText.attach(this)
        DemoAssets.install()
        // [EN] Plain English, as the other pages of single features: the shared example bundle has no entry for these words. [CN] 与其他单一功能页面一样使用纯英文：共享示例 bundle 中没有这些词条。
        title = "Scrollable tab bar"
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cylDemoPlate(context)
        }
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            // [EN] Below the status bar and the action bar, which overlay the page. [CN] 位于覆盖页面的状态栏与操作栏下方。
            ViewCompat.setOnApplyWindowInsetsListener(this) { view, insets ->
                view.setPadding(dp(12f), insets.getInsets(WindowInsetsCompat.Type.systemBars()).top, dp(12f), dp(8f))
                insets
            }
        }
        panel.addView(control("scroll-style", { "Style: ${styles[style].name}" }) { style = (style + 1) % styles.size })
        panel.addView(control("scroll-plus", { "PlusButton: ${plus.label}" }) { plus = Plus.values()[(plus.ordinal + 1) % Plus.values().size] })
        panel.addView(control("scroll-direction", { if (rightToLeft) "Direction: right to left" else "Direction: left to right" }) { rightToLeft = !rightToLeft })
        panel.addView(control("scroll-mode", { if (scrollable) "Mode: scrollable" else "Mode: fixed" }) { scrollable = !scrollable })
        column.addView(panel, LinearLayout.LayoutParams(-1, -2))
        barHost = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        column.addView(barHost, LinearLayout.LayoutParams(-1, 0, 1f))
        setContentView(column)
        loggedOut = true
        rebuild()
    }

    private fun rebuild() {
        controller?.let { old ->
            supportFragmentManager.beginTransaction().apply { supportFragmentManager.fragments.forEach { remove(it) } }.commitNowAllowingStateLoss()
            old.view.visibility = View.GONE
            barHost.removeAllViews()
        }
        CYLPlusButton.removePlusButtonForTabBarContext(CONTEXT)
        if (plus != Plus.None) {
            CYLPlusButton.registerPlusButton(Provider(if (plus == Plus.Page) TextPageFragment.newInstance("PlusButton\nplusChildViewController") else null))
        }
        val names = ('A' until 'A' + TABS).map { "Tab $it" }
        val pages = names.map { TextPageFragment.newInstance(it) }
        val attributes = DemoTabs.attributes(this, TABS).mapIndexed { index, tab ->
            tab + (CYLConstants.CYLTabBarItemTitle to names[index]) + (CYLConstants.CYLTabBarItemIdentifier to names[index])
        }
        val made = CYLTabBarController.tabBarControllerWithConfiguration(this, mapOf(
            CYLConstants.CYLTabBarControllerViewControllers to pages,
            CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes,
            CYLConstants.CYLTabBarControllerStyleType to styles[style],
            CYLConstants.CYLTabBarControllerContext to CONTEXT,
            CYLConstants.CYLTabBarControllerSwipeToSwitchTab to true,
            CYLConstants.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers to listOf(names[LOGIN_TAB]),
        ))
        // [EN] The login state is kept by the library: this page starts logged out. [CN] 登录状态由库保存：本页面以未登录开始。
        if (loggedOut) made.cyl_loggedIn = false
        loggedOut = false
        made.cyl_loginHandler = { _, _, completion ->
            AlertDialog.Builder(this).setTitle("Tab D needs a login")
                .setPositiveButton("Log in") { _, _ -> completion(true) }
                .setNegativeButton(android.R.string.cancel) { _, _ -> completion(false) }
                .setOnCancelListener { completion(false) }
                .show()
        }
        controller = made
        val direction = if (rightToLeft) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
        made.view.layoutDirection = direction
        made.tabBar.layoutDirection = direction
        if (scrollable) made.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable else made.cyl_showsAllTabs = true
        barHost.addView(made.view, LinearLayout.LayoutParams(-1, -1))
        for ((button, label) in buttons) button.text = label()
    }

    override fun onDestroy() {
        CYLPlusButton.removePlusButtonForTabBarContext(CONTEXT)
        super.onDestroy()
    }

    /** [EN] A raised PlusButton, with `page` as its own page when given. [CN] 凸起的 PlusButton，给出 `page` 时为其页面。 */
    private class Provider(private val page: Fragment?) : CYLPlusButtonSubclassing {
        override fun plusButton(context: Context): CYLPlusButton = DemoPlusButton(context)
        // [EN] The center 14.7 dp below the bar's top, as the demo's other raised PlusButton. [CN] 中心位于 TabBar 顶部下方 14.7 dp，与演示中其他凸起 PlusButton 相同。
        override fun multiplierOfTabBarHeight(tabBarHeight: Float) = if (tabBarHeight > 0) 0.3f * 49f / tabBarHeight else 0.3f
        override fun plusChildViewController() = page
        override fun tabBarContext() = CONTEXT
    }

    private companion object {
        const val CONTEXT = "CYLScrollableDemo"
        const val TABS = 8
        const val LOGIN_TAB = 3
    }
}
