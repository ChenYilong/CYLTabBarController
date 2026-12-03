package com.cyl.tabbar

import android.app.Activity
import android.text.TextPaint
import android.text.style.MetricAffectingSpan
import android.view.View
import android.widget.FrameLayout
import com.cyl.animateditem.CYLSize
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] The four badge options of docs/Animated-Item-Badge.md, "Badge options": unset keeps the old behaviour; a removed one leaves nothing behind.
 * [CN] docs/Animated-Item-Badge.md「角标选项」中的四个选项：未设置时行为不变；取消后不残留。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLBadgeOptionTest {

    private class WideText : MetricAffectingSpan() {
        override fun updateDrawState(paint: TextPaint) { paint.textScaleX = 20f }
        override fun updateMeasureState(paint: TextPaint) = updateDrawState(paint)
    }

    private fun hostView(): View {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val parent = FrameLayout(activity)
        val view = View(activity)
        parent.addView(view, FrameLayout.LayoutParams(100, 100))
        activity.setContentView(parent)
        return view
    }

    private fun View.shownSize(value: String): Pair<Int, Int> {
        cylShowBadgeValue(value, CYLEnums.CYLBadgeAnimationType.None)
        val badge = cylBadge!!
        badge.measure(View.MeasureSpec.UNSPECIFIED, View.MeasureSpec.UNSPECIFIED)
        return badge.measuredWidth to badge.measuredHeight
    }

    private fun View.dp(value: Float) = (value * resources.displayMetrics.density).toInt()

    @Test
    fun aMinimumSizeIsAFloorForTextBadgesOnly() {
        val view = hostView()
        val dot = view.shownSize("")
        val plain = view.shownSize("3")
        view.cylBadgeMinimumSize = CYLSize(60f, 40f)
        assertEquals(view.dp(60f) to view.dp(40f), view.shownSize("3"))
        assertEquals(dot, view.shownSize(""))
        view.cylBadgeMinimumSize = CYLSize.zero
        assertEquals(plain, view.shownSize("3"))
    }

    @Test
    fun theWidthStaysAtLeastTheHeight() {
        val view = hostView()
        view.cylBadgeMinimumSize = CYLSize(0f, 50f)
        val (width, height) = view.shownSize("3")
        assertEquals(view.dp(50f), height)
        assertEquals(height, width)
    }

    @Test
    fun contentInsetsReplaceTheMarginAndMoveTheText() {
        val view = hostView()
        val plain = view.shownSize("a long badge text")
        view.cylBadgeContentInsets = CYLEdgeInsets(0f, 0f, 0f, 0f)
        val bare = view.shownSize("a long badge text")
        assertEquals(plain.first - view.dp(8f), bare.first)
        assertEquals(plain.second - view.dp(8f), bare.second)
        view.cylBadgeContentInsets = CYLEdgeInsets(2f, 10f, 0f, 4f)
        val inset = view.shownSize("a long badge text")
        assertEquals(bare.first + view.dp(14f), inset.first)
        assertEquals(bare.second + view.dp(2f), inset.second)
        val badge = view.cylBadge!!
        badge.layout(0, 0, inset.first, inset.second)
        val density = view.resources.displayMetrics.density
        assertEquals(inset.first / 2f + 3f * density, badge.textOrigin().first, 0.5f)
        view.cylResetBadgeAttributes(listOf(CYLBadgeAttributeKey.CONTENT_INSETS))
        assertNull(view.cylBadgeContentInsets)
        assertEquals(plain, view.shownSize("a long badge text"))
    }

    @Test
    fun textAttributesSizeTheBadgeAndLeaveNothingWhenRemoved() {
        val view = hostView()
        val plain = view.shownSize("new text")
        view.cylBadgeTextAttributes = listOf(WideText())
        assertTrue(view.shownSize("new text").first > plain.first)
        view.cylBadgeTextAttributes = null
        assertEquals(plain, view.shownSize("new text"))
    }

    @Test
    fun theDescriptionReplacesTheBuiltInWordingAtOnceAndGivesItBack() {
        val view = hostView()
        view.cylShowBadgeValue("3", CYLEnums.CYLBadgeAnimationType.None)
        val badge = view.cylBadge!!
        val builtIn = badge.contentDescription
        view.cylBadgeAccessibilityDescription = "three offers"
        assertEquals("three offers", badge.contentDescription)
        view.cylBadgeAccessibilityDescription = ""
        assertNull(badge.contentDescription)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_NO, badge.importantForAccessibility)
        view.cylBadgeAccessibilityDescription = null
        assertEquals(builtIn, badge.contentDescription)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_AUTO, badge.importantForAccessibility)
    }

    @Test
    fun theThreeStyleKeysAreReadFromEveryForm() {
        for (size in listOf<Any>(listOf(30, 20), "{30, 20}", org.json.JSONArray("[30,20]"))) {
            val view = hostView()
            view.cylApplyBadgeAttributes(mapOf(CYLBadgeAttributeKey.MINIMUM_SIZE to size,
                CYLBadgeAttributeKey.CONTENT_INSETS to "{1, 2, 3, 4}", CYLBadgeAttributeKey.ACCESSIBILITY_DESCRIPTION to ""))
            assertEquals(CYLSize(30f, 20f), view.cylBadgeMinimumSize)
            assertEquals(CYLEdgeInsets(1f, 2f, 3f, 4f), view.cylBadgeContentInsets)
            assertEquals("", view.cylBadgeAccessibilityDescription)
        }
        val view = hostView()
        view.cylApplyBadgeAttributes(mapOf(CYLBadgeAttributeKey.MINIMUM_SIZE to listOf(1), CYLBadgeAttributeKey.CONTENT_INSETS to "1,2,3,4"))
        assertEquals(CYLSize.zero, view.cylBadgeMinimumSize)
        assertNull(view.cylBadgeContentInsets)
    }
}
