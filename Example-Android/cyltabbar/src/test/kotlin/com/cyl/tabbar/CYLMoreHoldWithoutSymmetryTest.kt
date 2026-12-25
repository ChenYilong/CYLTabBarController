package com.cyl.tabbar

import android.view.MotionEvent
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] Without a plus button "More" is the previous release's: its hold time is 0.5 s, whatever the long press duration of the tabs is.
 * [CN] 没有 PlusButton 时「更多」与上一个版本相同：无论 Tab 的长按时长是多少，它的按住时长都是 0.5 秒。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLMoreHoldWithoutSymmetryTest {

    private fun moreIsSelectedAfterAHold(duration: Double, millis: Long, tabsAtTheStart: Int = 6): Boolean = withActivity { activity ->
        val titles = arrayOf("A", "B", "C", "D", "E", "F")
        val controller = CYLTabBarController(
            activity, titles.take(tabsAtTheStart).map { CYLPlusSymmetrySupport.Page() }, attributes(*titles.take(tabsAtTheStart).toTypedArray()),
            CYLEnums.CYLTabBarStyleType.Default, "more-hold-without-symmetry",
        )
        activity.setContentView(controller.view)
        idle()
        assertNull("no plus button on this bar", controller.tabBar.plusButton)
        controller.cyl_tabBarItemLongPressDuration = duration
        if (tabsAtTheStart < titles.size) {
            controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            idle()
        }
        // [EN] Past the double tap interval, so the lift is a first tap. [CN] 超过双击间隔，使抬起算作第一次点击。
        idleFor(1000)
        val more = requireNotNull(controller.tabBar.cyl_moreButton) { "six tabs have a More" }
        touch(more, MotionEvent.ACTION_DOWN)
        idleFor(millis)
        touch(more, MotionEvent.ACTION_UP)
        settle()
        controller.cyl_isMoreSelected
    }

    @Test
    fun aShorterDurationOfTheTabsLeavesA300MsPressOnMoreATap() {
        assertTrue("300 ms is a tap on More, as in the previous release", moreIsSelectedAfterAHold(0.2, 300))
    }

    @Test
    fun aMoreMadeAfterTheDurationIsSetKeepsItsOwn() {
        assertTrue("300 ms is a tap on a new More", moreIsSelectedAfterAHold(0.2, 300, tabsAtTheStart = 5))
    }

    @Test
    fun aLongerDurationOfTheTabsLeavesA700MsPressOnMoreAHold() {
        assertFalse("700 ms is no tap on More, as in the previous release", moreIsSelectedAfterAHold(1.0, 700))
    }
}
