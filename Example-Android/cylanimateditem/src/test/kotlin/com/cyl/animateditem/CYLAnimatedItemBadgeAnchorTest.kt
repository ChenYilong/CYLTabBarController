package com.cyl.animateditem

import android.app.Activity
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import com.cyl.tabbar.CYLBadgeView
import com.cyl.tabbar.cylBadge
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor

/**
 * [EN] The three badge edge rules of docs/Animated-Item-Badge-CrossPlatform.md: with no icon the badge anchors on the title's visible
 *      text; with several icons it anchors on the icon slot; a replaced icon keeps the same badge.
 * [CN] docs/Animated-Item-Badge-CrossPlatform.md 的三条角标边界准则：没有图标时锚定在标题可见文字上；多个图标时锚定在图标位；替换图标后仍是同一个角标。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLAnimatedItemBadgeAnchorTest {

    private val activity: Activity = Robolectric.buildActivity(Activity::class.java).setup().get()

    private fun item(title: String? = "Home"): CYLAnimatedItemView {
        val view = CYLAnimatedItemView(activity)
        view.title = title
        FrameLayout(activity).addView(view, ViewGroup.LayoutParams(400, 200))
        relayout(view)
        return view
    }

    private fun relayout(view: CYLAnimatedItemView) {
        view.measure(View.MeasureSpec.makeMeasureSpec(400, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(200, View.MeasureSpec.EXACTLY))
        view.layout(0, 0, 400, 200)
    }

    private fun icon() = GradientDrawable().apply { setSize(40, 40) }

    private fun textRect(title: TextView): Rect {
        val layout = title.layout
        val origin = title.left + title.totalPaddingLeft - title.scrollX
        return Rect(origin + floor(layout.getLineLeft(0)).toInt(), title.top, origin + ceil(layout.getLineRight(0)).toInt(), title.bottom)
    }

    private fun assertAnchorOnTitle(view: CYLAnimatedItemView) {
        val anchor = view.badgeAnchorView
        val text = textRect(view.titleView)
        assertEquals(View.VISIBLE, anchor.visibility)
        assertTrue("anchor ${anchor.left}..${anchor.right}, text ${text.left}..${text.right}", abs(anchor.left - text.left) <= 1 && abs(anchor.right - text.right) <= 1)
        assertEquals(text.top, anchor.top)
        assertEquals(text.bottom, anchor.bottom)
    }

    /** [EN] The badge's centre is 2 dp right of the anchor's right edge, at its top. [CN] 角标中心在锚点右边缘右侧 2 dp、锚点顶部。 */
    private fun assertBadgeAtTopRightOfAnchor(view: CYLAnimatedItemView) {
        val anchor = view.badgeAnchorView
        val badge: CYLBadgeView = anchor.cylBadge!!
        val density = view.resources.displayMetrics.density
        // [EN] The badge is in the item's overlay: its bounds are in the item's coordinates. [CN] 角标在 item 的 overlay 中：边界使用 item 坐标。
        val centerX = (badge.left + badge.right) / 2f
        val centerY = (badge.top + badge.bottom) / 2f
        assertTrue("badge centre x $centerX, anchor right ${anchor.right}", abs(centerX - (anchor.right + 2 * density)) <= 1.5f)
        assertTrue("badge centre y $centerY, anchor top ${anchor.top}", abs(centerY - anchor.top) <= 1.5f)
    }

    @Test
    fun withNoIconADotANumberAndATextAnchorOnTheTitle() {
        for (value in listOf("", "3", "new")) {
            val view = item()
            view.badgeValue = value
            relayout(view)
            assertAnchorOnTitle(view)
            assertTrue(view.isShowingBadge)
            assertBadgeAtTopRightOfAnchor(view)
        }
    }

    @Test
    fun theBadgeMovesToAnIconThatAppearsAndBackWithoutBeingMadeAgain() {
        val view = item()
        view.badgeValue = "3"
        relayout(view)
        val badge = view.badgeAnchorView.cylBadge
        view.image = icon()
        relayout(view)
        assertEquals(view.iconView.left, view.badgeAnchorView.left)
        assertEquals(view.iconView.width, view.badgeAnchorView.width)
        assertSame(badge, view.badgeAnchorView.cylBadge)
        assertBadgeAtTopRightOfAnchor(view)
        view.image = null
        relayout(view)
        assertAnchorOnTitle(view)
        assertSame(badge, view.badgeAnchorView.cylBadge)
        assertBadgeAtTopRightOfAnchor(view)
    }

    @Test
    fun theTitleAnchorFollowsTheTextRightToLeft() {
        val view = item()
        view.layoutDirection = View.LAYOUT_DIRECTION_RTL
        view.alignment = CYLAnimatedItemAlignment.Leading
        view.badgeValue = "3"
        relayout(view)
        assertAnchorOnTitle(view)
    }

    @Test
    fun withNeitherIconNorTitleThereIsNoVisibleAnchor() {
        val view = item(title = null)
        view.badgeValue = "3"
        relayout(view)
        assertNotEquals(View.VISIBLE, view.badgeAnchorView.visibility)
    }

    @Test
    fun withAnIconAndATopTrailingAccessoryTheBadgeStaysOnTheIconAndAboveTheAccessory() {
        val view = item()
        view.image = icon()
        view.accessoryPlacement = CYLAnimatedItemAccessoryPlacement.TopTrailing
        view.accessoryView = ImageView(activity).apply { setImageDrawable(icon()) }
        view.badgeValue = "3"
        relayout(view)
        val anchor = view.badgeAnchorView
        assertEquals(Rect(view.iconView.left, view.iconView.top, view.iconView.right, view.iconView.bottom), Rect(anchor.left, anchor.top, anchor.right, anchor.bottom))
        assertTrue(view.indexOfChild(anchor) > view.indexOfChild(view.accessoryView))
    }

    @Test
    fun replacingTheIconKeepsTheSameBadgeOnTheNewOne() {
        val view = item()
        view.image = icon()
        view.badgeValue = "3"
        relayout(view)
        val badge = view.badgeAnchorView.cylBadge
        view.image = GradientDrawable().apply { setSize(60, 60) }
        view.iconSizeDp = CYLSize(40f, 40f)
        relayout(view)
        assertSame(badge, view.badgeAnchorView.cylBadge)
        assertTrue(view.isShowingBadge)
        assertEquals(view.iconView.width, view.badgeAnchorView.width)
        assertEquals(view.iconView.left, view.badgeAnchorView.left)
        assertBadgeAtTopRightOfAnchor(view)
    }
}
