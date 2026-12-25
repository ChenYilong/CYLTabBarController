package com.cyl.tabbar.demo

import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.ScrollView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import com.cyl.tabbar.CYLConstants
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLPlusButton
import com.cyl.tabbar.CYLPlusButtonSubclassing
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.demokit.R

/**
 * [EN] The keyboard and the tab bar (docs/Android-Library.md): a scrolling list with a text field at the bottom of the page.
 *      The keyboard comes up over the tab bar in every window mode, edge to edge or not, in every style, with or without
 *      the plus button. The buttons switch these; their labels are the Android names. "push" adds a page later, scrolled to
 *      its last row, which stays above a floating bar. The extra `noActionBar` picks a theme without AppCompat's action bar
 *      layout, which passes insets on differently.
 * [CN] 键盘与 TabBar（docs/Android-Library.md）：滚动列表，页面底部是输入框。无论窗口模式、是否 edge-to-edge、何种样式、有无 PlusButton，键盘都盖住
 *      TabBar。按钮用于切换这些条件，按钮文字是 Android 的名称。“push” 在之后添加一个滚动到最后一行的页面，该行保持在浮动 TabBar 之上。启动参数
 *      `noActionBar` 使用不带 AppCompat ActionBar 布局的主题（它向下传递 insets 的方式不同）。
 */
class DemoKeyboardActivity : AppCompatActivity() {

    @Suppress("DEPRECATION") // [EN] adjustResize is a mode to show. [CN] adjustResize 是要演示的模式。
    private val modes = listOf(
        "adjustResize" to WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE,
        "adjustPan" to WindowManager.LayoutParams.SOFT_INPUT_ADJUST_PAN,
        "adjustUnspecified" to WindowManager.LayoutParams.SOFT_INPUT_ADJUST_UNSPECIFIED,
        "adjustNothing" to WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING,
    )

    private var mode = 0
    private var edgeToEdge = false
    private lateinit var controller: CYLTabBarController

    override fun onCreate(savedInstanceState: Bundle?) {
        if (intent.getBooleanExtra(NO_ACTION_BAR, false)) setTheme(androidx.appcompat.R.style.Theme_AppCompat_DayNight_NoActionBar)
        // [EN] So that edgeToEdge: false is true from Android 15; it ends with targetSdk 36. [CN] 使 Android 15 起 edgeToEdge: false 仍然成立；targetSdk 36 起失效。
        theme.applyStyle(R.style.CylKeyboardDemoNoEnforcedEdgeToEdge, true)
        super.onCreate(savedInstanceState)
        supportActionBar?.hide()
        mode = intent.getIntExtra(MODE, 0)
        edgeToEdge = intent.getBooleanExtra(EDGE, false)
        apply()
        val plus = intent.getBooleanExtra(PLUS, false)
        if (plus) CYLPlusButton.registerPlusButton(PlusButton)
        val attributes = listOf("Tab A", "Tab B").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to android.R.drawable.ic_menu_agenda)
        }
        controller = CYLTabBarController(this, listOf(Page(), Page()), attributes,
            CYLEnums.CYLTabBarStyleType.values()[intent.getIntExtra(STYLE, 0)], if (plus) PlusButton.tabBarContext() else null)
        setContentView(controller.view)
    }

    private fun apply() {
        window.setSoftInputMode(modes[mode].second)
        WindowCompat.setDecorFitsSystemWindows(window, !edgeToEdge)
    }

    // [EN] Kept in the intent: a rotation and a recreate read them again. [CN] 存入 intent：旋转与重建时重新读取。
    private fun keep() {
        intent.putExtra(MODE, mode).putExtra(EDGE, edgeToEdge).putExtra(STYLE, controller.tabBarStyleType.ordinal)
    }

    /** [EN] The page: the switches, the list and the text field. [CN] 页面：开关、列表与输入框。 */
    class Page : Fragment() {
        private val labels = ArrayList<() -> Unit>()

        // [EN] The other tab may have changed the settings. [CN] 另一个 Tab 可能改过设置。
        override fun onHiddenChanged(hidden: Boolean) {
            super.onHiddenChanged(hidden)
            if (!hidden) labels.forEach { it() }
        }

        override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
            val context = inflater.context
            val activity = requireActivity() as DemoKeyboardActivity
            labels.clear()
            fun button(text: () -> String, action: () -> Unit) = Button(context).apply {
                isAllCaps = false
                this.text = text()
                labels.add { this.text = text() }
                setOnClickListener {
                    action()
                    this.text = text()
                }
            }
            val switches = LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                addView(button({ activity.modes[activity.mode].first }) {
                    activity.mode = (activity.mode + 1) % activity.modes.size
                    activity.apply()
                    activity.keep()
                })
                addView(button({ if (activity.edgeToEdge) "edgeToEdge: true" else "edgeToEdge: false" }) {
                    activity.edgeToEdge = !activity.edgeToEdge
                    // [EN] Recreated: switched off, the window stops passing insets down and the old padding would stay. [CN] 重建：关闭后窗口不再向下传递 insets，旧内边距会残留。
                    activity.keep()
                    activity.recreate()
                })
                addView(button({ activity.controller.tabBarStyleType.name }) {
                    val styles = CYLEnums.CYLTabBarStyleType.values()
                    activity.controller.tabBarStyleType = styles[(activity.controller.tabBarStyleType.ordinal + 1) % styles.size]
                    activity.keep()
                })
                val plus = activity.intent.getBooleanExtra(PLUS, false)
                addView(button({ if (plus) "PlusButton: true" else "PlusButton: false" }) {
                    activity.keep()
                    activity.intent.putExtra(PLUS, !plus)
                    activity.recreate()
                })
            }
            val root = FrameLayout(context)
            switches.addView(button({ "push" }) {
                val pushed = pushedList(context)
                // [EN] A tap on a row takes the pushed page away. [CN] 点击任一行移除该页面。
                pushed.setOnItemClickListener { _, _, _, _ -> root.removeView(pushed) }
                root.addView(pushed)
            })
            val list = ListView(context).apply { adapter = ArrayAdapter(context, android.R.layout.simple_list_item_1, (1..40).map { "Row $it" }) }
            val field = EditText(context).apply {
                hint = "EditText"
                setSingleLine()
            }
            val page = LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                background = cylDemoPlate(context)
                addView(scrolling(switches))
                addView(list, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
                addView(field, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            }
            // [EN] Where the window is not resized the page keeps clear of the keyboard itself: by the keyboard's height less the room
            //      below the page (a classic bar). A floating tab bar is its bottom system bar inset.
            // [CN] 窗口未缩小时页面自己避开键盘：键盘高度减去页面下方的空间（经典 TabBar）。浮动 TabBar 是页面的底部系统栏 inset。
            // [EN] The keyboard is read from the window: below API 30 a floating bar's height reads as `ime()` in the given insets.
            // [CN] 键盘从窗口读取：API 30 以下浮动 TabBar 的高度在收到的 insets 中读作 `ime()`。
            // [EN] The bar's inset stays unless the keyboard reaches into the page: dropped, it returns below API 30 only after the
            //      list has grown, which leaves a list at its end short of it.
            // [CN] 除非键盘伸入页面，否则保留 TabBar 的 inset：一旦去掉，API 30 以下要在列表变高之后才补回，原本在底部的列表会停在底部之上。
            var bar = 0
            // [EN] The keyboard's height when it counts, 0 otherwise. [CN] 计入时返回键盘高度，否则返回 0。
            fun countedKeyboard(): Int {
                val window = ViewCompat.getRootWindowInsets(page)
                val keyboard = window?.getInsets(WindowInsetsCompat.Type.ime())?.bottom ?: 0
                // [EN] As the tab bar does: a keyboard counts only if higher than the navigation bar and 48 dp.
                // [CN] 与 TabBar 一致：高于导航栏且高于 48 dp 的键盘才计入。
                val least = maxOf(window?.getInsetsIgnoringVisibility(WindowInsetsCompat.Type.navigationBars())?.bottom ?: 0,
                    (48 * page.resources.displayMetrics.density).toInt())
                return if (keyboard > least) keyboard else 0
            }
            fun pad() {
                val keyboard = countedKeyboard()
                // [EN] The page's place by the layout alone: `getLocationInWindow` moves with a panned window, and padding by it
                //      and the pan would chase each other.
                // [CN] 仅按布局计算页面位置：`getLocationInWindow` 会随平移的窗口移动，据此设内边距会与平移互相追逐。
                var end = page.height
                var child: View = page
                while (true) {
                    val parent = child.parent as? View ?: break
                    end += child.top - parent.scrollY
                    child = parent
                }
                val below = page.rootView.height - end
                val bottom = if (keyboard > 0 && keyboard > below) keyboard - below else bar
                if (bottom != page.paddingBottom) page.setPadding(0, 0, 0, bottom)
            }
            ViewCompat.setOnApplyWindowInsetsListener(page) { _, insets ->
                val types = WindowInsetsCompat.Type.systemBars() or
                    (if (android.os.Build.VERSION.SDK_INT < 30) WindowInsetsCompat.Type.ime() else 0)
                bar = insets.getInsets(types).bottom
                // [EN] With a keyboard up only after the layout: here the page has its old place, and padding by it can squeeze the
                //      field to nothing. [CN] 键盘弹出时只在布局之后计算：此时页面仍在原位置，按它设内边距可能把输入框压到零高度。
                if (countedKeyboard() > 0) page.post { pad() } else pad()
                insets
            }
            page.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> page.post { pad() } }
            page.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
                override fun onViewAttachedToWindow(v: View) = ViewCompat.requestApplyInsets(v)
                override fun onViewDetachedFromWindow(v: View) = Unit
            })
            root.addView(page)
            return root
        }

        // [EN] The switches scroll where the page is short (landscape, a keyboard): room stays for the field and a row or two of the list,
        //      which scrolls by itself. [CN] 页面较矮（横屏、键盘弹出）时开关区域可滚动：为输入框和一两行列表留出空间，列表自己滚动。
        private fun scrolling(switches: View) = object : ScrollView(switches.context) {
            override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
                if (MeasureSpec.getMode(heightMeasureSpec) == MeasureSpec.UNSPECIFIED) return super.onMeasure(widthMeasureSpec, heightMeasureSpec)
                val kept = (120 * resources.displayMetrics.density).toInt()
                val most = (MeasureSpec.getSize(heightMeasureSpec) - kept).coerceAtLeast(0)
                super.onMeasure(widthMeasureSpec, MeasureSpec.makeMeasureSpec(most, MeasureSpec.AT_MOST))
            }
        }.apply { addView(switches) }

        // [EN] A page added later: its bottom inset is what it gets then. [CN] 之后添加的页面：底部 inset 以它当时收到的为准。
        private fun pushedList(context: android.content.Context) = ListView(context).apply {
            adapter = ArrayAdapter(context, android.R.layout.simple_list_item_1, (1..40).map { "Row $it" })
            background = cylDemoPlate(context)
            clipToPadding = false
            ViewCompat.setOnApplyWindowInsetsListener(this) { view, insets ->
                // [EN] Both types: on API 23 to 29 a floating bar's whole height is in `ime()`. [CN] 两种类型一起取：API 23 至 29 上浮动 TabBar 的完整高度在 `ime()` 中。
                view.setPadding(0, 0, 0, insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.ime()).bottom)
                (view as ListView).post { view.setSelection(view.count - 1) }
                insets
            }
            addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
                override fun onViewAttachedToWindow(v: View) {
                    setSelection(count - 1)
                    ViewCompat.requestApplyInsets(v)
                }
                override fun onViewDetachedFromWindow(v: View) = Unit
            })
        }
    }

    /** [EN] A plus button that rises over the bar. [CN] 高出 TabBar 的 PlusButton。 */
    object PlusButton : CYLPlusButtonSubclassing {
        override fun plusButton(context: android.content.Context) =
            CYLPlusButton.cyl_plusButtonWithImage(context, GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0xFF007AFF.toInt())
                setSize(120, 120)
            }, "Plus", null, null).apply {
                minimumWidth = (64 * resources.displayMetrics.density).toInt()
                minimumHeight = (96 * resources.displayMetrics.density).toInt()
            }
        override fun tabBarContext() = "cyl-keyboard-demo"
        override fun indexOfPlusButtonInTabBar() = 1
    }

    companion object {
        private const val MODE = "mode"
        private const val EDGE = "edge"
        private const val PLUS = "plus"
        private const val STYLE = "style"
        private const val NO_ACTION_BAR = "noActionBar"
    }
}
