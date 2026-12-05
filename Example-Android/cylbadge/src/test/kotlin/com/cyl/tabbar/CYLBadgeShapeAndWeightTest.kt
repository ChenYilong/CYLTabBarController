package com.cyl.tabbar

import android.app.Activity
import android.view.View
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] The corner radius (iOS `cyl_badgeCornerRadius`) and the text weight (iOS `cyl_badgeFont`) of a badge: the defaults are a capsule
 *      (half the height) and bold text; a value set on a view is applied, and a view that is reused (cleared and shown again, or reset)
 *      gets the defaults back.
 * [CN] 角标的圆角（iOS `cyl_badgeCornerRadius`）与文字粗细（iOS `cyl_badgeFont`）：默认是胶囊形（高度的一半）和粗体；设置在视图上的值会生效，
 *      复用的视图（清除后再次显示，或重置）恢复默认值。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLBadgeShapeAndWeightTest {

    private fun hostView(): View {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val parent = FrameLayout(activity)
        val view = View(activity)
        parent.addView(view, FrameLayout.LayoutParams(100, 100))
        activity.setContentView(parent)
        return view
    }

    @Test
    fun theDefaultsAreACapsuleAndBoldText() {
        val view = hostView()
        view.cylShowBadgeValue("8", CYLEnums.CYLBadgeAnimationType.None)
        assertNull("no corner radius: half the height", view.cylBadge!!.badgeCornerRadius)
        assertTrue(view.cylBadge!!.badgeFont.bold)
    }

    @Test
    fun aCustomCornerRadiusAndARegularWeightAreApplied() {
        val view = hostView()
        view.cylBadgeCornerRadius = 3f
        view.cylBadgeFont = CYLFont(9f, bold = false)
        view.cylShowBadgeValue("8", CYLEnums.CYLBadgeAnimationType.None)
        assertEquals(3f, view.cylBadge!!.badgeCornerRadius)
        assertFalse(view.cylBadge!!.badgeFont.bold)
        view.cylBadgeCornerRadius = 5f
        assertEquals("a change after showing reaches the visible badge", 5f, view.cylBadge!!.badgeCornerRadius)
    }

    @Test
    fun aReusedViewGetsTheDefaultsBack() {
        val view = hostView()
        view.cylBadgeCornerRadius = 3f
        view.cylBadgeFont = CYLFont(9f, bold = false)
        view.cylShowBadgeValue("8", CYLEnums.CYLBadgeAnimationType.None)
        view.cylClearBadge()
        view.cylResetBadgeAppearance()
        view.cylShowBadgeValue("9", CYLEnums.CYLBadgeAnimationType.None)
        assertNull(view.cylBadge!!.badgeCornerRadius)
        assertTrue(view.cylBadge!!.badgeFont.bold)
    }
}
