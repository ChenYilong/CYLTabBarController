package com.cyl.tabbar

import android.app.Activity
import android.content.Context
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] `CYLBadgeHosting.cylBadgeHostDescribesBadge` (iOS has the same member; asked for by CollectionViewClassifyMenu's `CYLTagListCell`):
 *      a host that describes its badge itself gets no description on the badge view, a host that does not keeps it, the default is
 *      false, and the host is found from the view the badge is shown on (itself, its parent, or a cell further up).
 * [CN] `CYLBadgeHosting.cylBadgeHostDescribesBadge`（iOS 有同名成员；应 CollectionViewClassifyMenu 的 `CYLTagListCell` 的要求）：自行描述角标的
 *      宿主，其角标视图上不写描述；不描述的宿主保留描述；默认 false；宿主从显示角标的视图找到（它自己、它的父视图或更上层的 cell）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLBadgeHostDescribesBadgeTest {

    /** [EN] A host with its anchor as a child, as an animated item. [CN] 以子视图为锚点的宿主，如动效 item。 */
    private class Host(context: Context) : FrameLayout(context), CYLBadgeHosting {
        val anchor = FrameLayout(context)
        var describes: Boolean? = null
        init { addView(anchor, LayoutParams(40, 40)) }
        override val cylBadgeAnchorView: ViewGroup get() = anchor
        override val cylBadgeHostDescribesBadge: Boolean get() = describes ?: super.cylBadgeHostDescribesBadge
    }

    /** [EN] A cell around a host that names the host's anchor, as CYLTagListCell. [CN] 包着宿主并给出宿主锚点的 cell，如 CYLTagListCell。 */
    private class Cell(context: Context, val item: Host) : FrameLayout(context), CYLBadgeHosting {
        var describes = false
        init { addView(item, LayoutParams(100, 100)) }
        override val cylBadgeAnchorView: ViewGroup get() = item.anchor
        override val cylBadgeHostDescribesBadge: Boolean get() = describes
    }

    private fun activity(): Activity = Robolectric.buildActivity(Activity::class.java).setup().get()

    private fun host(): Host {
        val activity = activity()
        val host = Host(activity)
        activity.setContentView(host, ViewGroup.LayoutParams(200, 200))
        return host
    }

    private fun show(anchor: View): CYLBadgeView {
        anchor.cylShowBadgeValue("3", CYLEnums.CYLBadgeAnimationType.None)
        return anchor.cylBadge!!
    }

    @Test
    fun theDefaultIsFalseAndTheBadgeKeepsItsDescription() {
        val host = host()
        assertFalse(host.cylBadgeHostDescribesBadge)
        val badge = show(host.anchor)
        assertNotNull(badge.contentDescription)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_AUTO, badge.importantForAccessibility)
        assertFalse(host.anchor.cylBadgeIsDescribedByHost())
    }

    @Test
    fun aHostThatDescribesItsBadgeGetsNoneOnTheBadgeView() {
        val host = host()
        host.describes = true
        val badge = show(host.anchor)
        assertTrue(host.anchor.cylBadgeIsDescribedByHost())
        assertNull(badge.contentDescription)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_NO, badge.importantForAccessibility)
    }

    @Test
    fun anAppsOwnWordingIsNotWrittenEitherWhileTheHostDescribes() {
        val host = host()
        host.describes = true
        val badge = show(host.anchor)
        host.anchor.cylBadgeAccessibilityDescription = "three offers"
        assertNull(badge.contentDescription)
        assertEquals("the wording stays for the host to read", "three offers", host.anchor.cylBadgeAccessibilityDescription)
    }

    @Test
    fun theDescriptionComesBackWhenTheHostStopsDescribing() {
        val host = host()
        host.describes = true
        val badge = show(host.anchor)
        assertNull(badge.contentDescription)
        host.describes = false
        show(host.anchor)
        val shown = host.anchor.cylBadge!!
        assertNotNull(shown.contentDescription)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_AUTO, shown.importantForAccessibility)
        host.describes = true
        host.anchor.cylBadgeAccessibilityDescription = null
        assertNull("read again when the description changes", shown.contentDescription)
        assertNotNull(badge)
    }

    @Test
    fun aCellAroundTheItemIsFoundThroughTheItemsAnchor() {
        val activity = activity()
        val item = Host(activity)
        val cell = Cell(activity, item)
        activity.setContentView(cell, ViewGroup.LayoutParams(200, 200))
        val badge = show(item.anchor)
        assertNotNull("neither the item nor the cell describes it", badge.contentDescription)
        cell.describes = true
        show(item.anchor)
        assertTrue(item.anchor.cylBadgeIsDescribedByHost())
        assertNull(item.anchor.cylBadge!!.contentDescription)
    }

    @Test
    fun aHostOfAnotherAnchorDoesNotSpeakForThisBadge() {
        val activity = activity()
        val item = Host(activity)
        val cell = Cell(activity, item)
        activity.setContentView(cell, ViewGroup.LayoutParams(200, 200))
        cell.describes = true
        item.describes = true
        val other = FrameLayout(activity)
        item.addView(other, FrameLayout.LayoutParams(20, 20))
        val badge = show(other)
        assertFalse(other.cylBadgeIsDescribedByHost())
        assertNotNull("a badge on a view that is no host's anchor keeps its description", badge.contentDescription)
    }

    @Test
    fun aPlainViewWithoutAHostKeepsItsDescription() {
        val activity = activity()
        val parent = FrameLayout(activity)
        val view = View(activity)
        parent.addView(view, FrameLayout.LayoutParams(100, 100))
        activity.setContentView(parent)
        assertNotNull(show(view).contentDescription)
    }
}
