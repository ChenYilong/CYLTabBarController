package com.cyl.animateditem

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Looper
import android.view.View
import com.cyl.tabbar.CYLBadgeAttributeKey
import com.cyl.tabbar.cylBadge
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] A reused item must not keep another badge's style: a key that is gone from `badgeAttributes` goes back to its default, as on iOS.
 * [CN] 复用的 item 不能保留另一个角标的样式：从 `badgeAttributes` 中消失的键恢复默认值，与 iOS 相同。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLAnimatedItemBadgeReuseTest {

    private fun item() = CYLAnimatedItemView(Robolectric.buildActivity(Activity::class.java).setup().get()).apply { title = "Home" }

    @Test
    fun aRemovedStyleKeyGoesBackToItsDefault() {
        val item = item()
        item.badgeAttributes = mapOf(CYLBadgeAttributeKey.COLOR to "#0000FF", CYLBadgeAttributeKey.TEXT_COLOR to "#00FF00",
            CYLBadgeAttributeKey.BORDER_COLOR to "#112233", CYLBadgeAttributeKey.BORDER_WIDTH to 2, CYLBadgeAttributeKey.MAXIMUM_NUMBER to 9)
        item.badgeValue = "50"
        val badge = { item.badgeAnchorView.cylBadge!! }
        assertEquals(Color.BLUE, badge().badgeBackgroundColor)
        assertEquals("9+", badge().text)

        item.badgeAttributes = null

        assertEquals(Color.RED, badge().badgeBackgroundColor)
        assertEquals(Color.WHITE, badge().badgeTextColor)
        assertNull(badge().badgeBorderColor)
        assertEquals(0f, badge().badgeBorderWidth, 0f)
        assertEquals("50", badge().text)
    }

    @Test
    fun theItemSaysTheAppsOwnDescriptionAndNothingForAnEmptyOne() {
        val item = item()
        item.badgeAttributes = mapOf(CYLBadgeAttributeKey.ACCESSIBILITY_DESCRIPTION to "three offers")
        item.badgeValue = "3"
        assertTrue(item.contentDescription.toString().contains("three offers"))
        item.badgeAttributes = mapOf(CYLBadgeAttributeKey.ACCESSIBILITY_DESCRIPTION to "")
        assertEquals("Home", item.contentDescription.toString())
        item.badgeAttributes = null
        assertTrue(item.contentDescription.toString().contains("3 new messages"))
    }

    @Test
    fun aBadgeSetWithNoIconAndNoTitleShowsOnceTheItemHasAnIcon() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val item = CYLAnimatedItemView(activity)
        activity.setContentView(item)
        item.badgeValue = "3"
        item.image = GradientDrawable().apply { setSize(24, 24) }
        shadowOf(Looper.getMainLooper()).idle()
        item.measure(View.MeasureSpec.makeMeasureSpec(300, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(300, View.MeasureSpec.EXACTLY))
        item.layout(0, 0, 300, 300)
        assertEquals(View.VISIBLE, item.badgeAnchorView.visibility)
        val badge = item.badgeAnchorView.cylBadge!!
        assertTrue("laid out on the icon", badge.width > 0 && badge.height > 0)
    }
}
