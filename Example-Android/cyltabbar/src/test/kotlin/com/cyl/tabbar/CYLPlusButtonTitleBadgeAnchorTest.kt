package com.cyl.tabbar

import android.graphics.drawable.ColorDrawable
import android.view.View
import android.view.View.MeasureSpec
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The one badge rule (`animation`): a plus button with a title and no icon takes its badge on the title's top right corner; with an icon, or
 *      with a background image that stands for one, the badge stays on that corner. Tolerance 2 px.
 * [CN] 单一角标规则（`animation`）：只有标题、没有图标的 PlusButton，角标位于标题右上角；有图标，或以背景图充当图标时，角标仍在原来的角上。容差 2 px。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPlusButtonTitleBadgeAnchorTest : CYLRobolectricTestCase() {

    private fun badgeCenterAfterLayout(configure: (CYLPlusButton) -> Unit): Pair<CYLPlusButton, Pair<Int, Int>> {
        lateinit var result: Pair<CYLPlusButton, Pair<Int, Int>>
        withActivity { activity ->
            val button = CYLPlusButton(activity)
            button.setTitle("Publish", null, null)
            configure(button)
            activity.setContentView(button)
            button.cylShowBadgeValue("7")
            idle()
            button.measure(MeasureSpec.makeMeasureSpec(300, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(150, MeasureSpec.EXACTLY))
            button.layout(0, 0, 300, 150)
            val badge: View = (0 until button.childCount).map { button.getChildAt(it) }.first { it is CYLBadgeView }
            result = button to ((badge.left + badge.right) / 2 to (badge.top + badge.bottom) / 2)
        }
        return result
    }

    @Test
    fun aTitleOnlyPlusButtonTakesTheBadgeOnItsTitle() {
        val (button, center) = badgeCenterAfterLayout { }
        val label = button.titleLabel
        val textWidth = label.paint.measureText(label.text.toString())
        assertEquals((label.width + textWidth) / 2 + label.left, center.first.toFloat(), 2f)
        assertEquals(label.top.toFloat(), center.second.toFloat(), 2f)
    }

    @Test
    fun aPlusButtonWithAnIconKeepsTheBadgeOnTheIcon() {
        val (button, center) = badgeCenterAfterLayout { it.setImageDrawable(object : ColorDrawable(-1) {
            override fun getIntrinsicWidth() = 60
            override fun getIntrinsicHeight() = 60
        }) }
        assertEquals(button.imageView.right.toFloat(), center.first.toFloat(), 2f)
        assertEquals(button.imageView.top.toFloat(), center.second.toFloat(), 2f)
    }

    @Test
    fun aBackgroundImageStandsForTheIcon() {
        val (button, center) = badgeCenterAfterLayout { it.background = ColorDrawable(-1) }
        assertEquals(button.imageView.right.toFloat(), center.first.toFloat(), 2f)
        assertEquals(button.imageView.top.toFloat(), center.second.toFloat(), 2f)
    }
}
