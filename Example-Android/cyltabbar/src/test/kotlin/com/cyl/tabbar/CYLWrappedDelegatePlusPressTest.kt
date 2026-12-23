package com.cyl.tabbar

import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] A delegate wrapped with Kotlin `by` around one that supplies no rows is no supplier: a slow press still clicks the plus button.
 * [CN] 用 Kotlin `by` 包装一个不提供各行的代理，不算提供者：缓慢的按压仍会点击 PlusButton。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLWrappedDelegatePlusPressTest {

    private class LoggingDelegate(inner: CYLTabBarControllerDelegate) : CYLTabBarControllerDelegate by inner

    private fun send(view: View, action: Int) {
        val time = SystemClock.uptimeMillis()
        val event = MotionEvent.obtain(time, time, action, 5f, 5f, 0)
        view.dispatchTouchEvent(event)
        event.recycle()
    }

    private fun slowPress(view: View) {
        send(view, MotionEvent.ACTION_DOWN)
        idleFor(700)
        send(view, MotionEvent.ACTION_UP)
        settle()
    }

    @Test
    fun aSlowPressClicksThePlusButtonWithAWrappedDelegate() {
        withActivity { activity ->
            val built = CYLPlusSymmetrySupport.build(activity, 5, plusPage = true, unlimited = false, symmetric = false)
            try {
                val controller = built.controller
                val plus = built.bar.plusButton!!
                var heard = 0
                val plain = object : CYLTabBarControllerDelegate {
                    override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
                }
                controller.delegate = plain
                slowPress(plus)
                assertTrue("without a wrapper the lift clicks", built.bar.plusButtonActive)
                controller.selectedIndex = 0
                assertFalse(built.bar.plusButtonActive)
                controller.delegate = LoggingDelegate(plain)
                slowPress(plus)
                assertTrue("with a wrapper the lift clicks too", built.bar.plusButtonActive)
                assertEquals("no callback either way", 0, heard)
            } finally {
                built.close()
            }
        }
    }
}
