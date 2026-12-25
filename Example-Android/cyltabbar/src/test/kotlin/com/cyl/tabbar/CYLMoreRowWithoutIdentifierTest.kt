package com.cyl.tabbar

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] A folded icon-only tab with a spoken label and no identifier: its row shows the label, never the class name of its page.
 * [CN] 折叠的、只有图标、有朗读标签但没有标识的 Tab：其行显示该标签，绝不显示页面的类名。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLMoreRowWithoutIdentifierTest {

    private val className = CYLPlusSymmetrySupport.Page::class.java.name

    private fun open(activity: FragmentActivity): CYLPlusSymmetrySupport.Built {
        val iconOnly = mapOf<String, Any?>(
            CYLConstants.CYLTabBarItemImage to ColorDrawable(Color.GRAY),
            CYLConstants.CYLTabBarItemAccessibilityLabel to "Inbox",
        )
        val tabs: List<Map<String, Any?>> = attributes("Tab0", "Tab1", "Tab2", "Tab3", "Tab4") + listOf(iconOnly)
        val built = CYLPlusSymmetrySupport.build(activity, 6, plusPage = false, unlimited = false, symmetric = true, options = CYLPlusSymmetrySupport.Options(customAttributes = tabs))
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 360, 800)
        settle()
        return built
    }

    private fun all(view: View): List<View> =
        listOf(view) + ((view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { all(group.getChildAt(it)) } }.orEmpty())

    @Test
    fun theSheetShowsTheLabelAndNotTheClassName() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_moreButtonTapped(controller.tabBar.cyl_moreButton!!)
            idle()
            val shown = all(controller.cyl_moreSheet.layerView!!).filterIsInstance<TextView>().map { it.text.toString() }
            assertFalse("the sheet shows a class name: $shown", className in shown)
            assertTrue("the sheet shows the label: $shown", "Inbox" in shown)
        } finally {
            built.close()
        }
    }

    @Test
    fun theCardOfMoreShowsTheLabelAndNotTheClassName() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_moreButtonLongPressed(controller.tabBar.cyl_moreButton!!)
            settle()
            val shown = cardTitles(controller)
            assertFalse("the card shows a class name: $shown", className in shown)
            assertTrue("the card shows the label: $shown", "Inbox" in shown)
        } finally {
            built.close()
        }
    }
}
