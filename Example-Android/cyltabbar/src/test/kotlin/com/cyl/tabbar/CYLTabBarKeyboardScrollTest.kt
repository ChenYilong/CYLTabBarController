package com.cyl.tabbar

import android.content.Context
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.FrameLayout
import android.widget.ListView
import android.widget.ScrollView
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] After the keyboard closes a page is as before: a ScrollView or a ListView at its end stays there, with the same size and
 *      padding, whether the window is resized for the keyboard, panned, left alone or edge to edge (docs/Android-Library.md).
 * [CN] 键盘收起后页面与之前一致：滚动到底部的 ScrollView 或 ListView 仍在底部，尺寸与内边距不变，无论窗口为键盘缩小、平移、不处理还是
 *      edge-to-edge（docs/Android-Library.md）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [23, 29, 30, 34], qualifiers = "w1080dp-h2400dp-mdpi")
class CYLTabBarKeyboardScrollTest : CYLRobolectricTestCase() {

    private val width = 1000
    private val height = 2000
    private val keyboard = 900

    // [EN] PASSED: as RESIZED, but the insets (bottom consumed) still come down, before the view changes. KEPT: panned or left alone, nothing reaches the pages. EDGE: the insets come down and the page pads itself.
    // [CN] PASSED：同 RESIZED，但（底部已消费的）insets 仍在视图变化前向下传递。KEPT：平移或不处理，页面收不到任何分发。EDGE：insets 向下传递，页面自己加内边距。
    private enum class Window { RESIZED, PASSED, KEPT, EDGE }

    @Suppress("DEPRECATION")
    private fun window(ime: Int): WindowInsetsCompat {
        val builder = WindowInsetsCompat.Builder()
        if (Build.VERSION.SDK_INT >= 30) {
            builder.setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, ime)).setVisible(WindowInsetsCompat.Type.ime(), ime > 0)
        } else builder.setSystemWindowInsets(Insets.of(0, 1, 0, ime))
        return builder.build()
    }

    private fun scrollView(context: Context) = ScrollView(context).apply {
        addView(View(context).apply { minimumHeight = 5000 }, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, 5000))
    }

    private fun listView(context: Context) = ListView(context).apply {
        adapter = ArrayAdapter(context, android.R.layout.simple_list_item_1, (1..200).map { "Row $it" })
    }

    private fun state(list: ViewGroup): String = when (list) {
        is ListView -> "last ${list.lastVisiblePosition} at ${list.getChildAt(list.childCount - 1)?.bottom}"
        else -> "scrollY ${list.scrollY}"
    } + ", height ${list.height}, padding ${list.paddingBottom}"

    private fun keepsItsPlace(makeList: (Context) -> ViewGroup) = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.FlatDesign)) for (kind in Window.values()) {
            // [EN] Below API 30 the keyboard of an edge to edge window cannot be told apart in built insets. [CN] API 30 以下构造的 insets 无法区分。
            if (kind == Window.EDGE && Build.VERSION.SDK_INT < 30) continue
            val controller = CYLTabBarController(activity, listOf(CYLTestPage()), attributes("Home"), style, null)
            var insets = window(0)
            controller.windowInsets = { insets }
            val parent = FrameLayout(activity)
            if (kind != Window.EDGE && kind != Window.PASSED) ViewCompat.setOnApplyWindowInsetsListener(parent) { _, _ -> WindowInsetsCompat.CONSUMED }
            parent.addView(controller.view, FrameLayout.LayoutParams(width, height))
            activity.setContentView(parent)
            idle()
            val list = makeList(activity)
            list.clipToPadding = false
            ViewCompat.setOnApplyWindowInsetsListener(list) { view, delivered ->
                view.setPadding(0, 0, 0, delivered.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.ime()).bottom)
                delivered
            }
            (controller.viewControllers[0].view as FrameLayout).addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
            ViewCompat.requestApplyInsets(list)
            idle()
            fun frame() {
                controller.view.viewTreeObserver.dispatchOnPreDraw()
                idle()
            }
            fun toEnd() {
                if (list is ListView) list.setSelection(list.adapter.count - 1) else list.scrollTo(0, 100000)
                list.requestLayout()
                idle()
                if (list is ScrollView) list.fullScroll(View.FOCUS_DOWN)
                idle()
            }
            if (kind == Window.PASSED) ViewCompat.dispatchApplyWindowInsets(controller.view, window(0))
            idle()
            frame()
            toEnd()
            val before = state(list)
            assertTrue("$style $kind: scrolled, $before", list is ListView || list.scrollY > 0)
            for (ime in listOf(keyboard, 0)) {
                insets = window(ime)
                if (kind == Window.EDGE) ViewCompat.dispatchApplyWindowInsets(controller.view, insets)
                if (kind == Window.PASSED) ViewCompat.dispatchApplyWindowInsets(controller.view, window(0))
                if (kind == Window.RESIZED || kind == Window.PASSED) controller.view.layoutParams = FrameLayout.LayoutParams(width, height - ime)
                idle()
                frame()
                frame()
            }
            assertEquals("$style $kind: as before the keyboard", before, state(list))
        }
    }

    @Test
    fun aScrollViewAtItsEndStaysThere() = keepsItsPlace { scrollView(it) }

    @Test
    fun aListViewAtItsEndStaysThere() = keepsItsPlace { listView(it) }
}
