package com.cyl.tabbar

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
 * [EN] A delegate whose class only forwards to the default rows method gives no rows: a hold on the plus button is no long press and the
 *      lift clicks, as in the previous release, on a bar without the symmetric layout. Kotlin 2.2 and later write such a forwarder into
 *      every class that implements the delegate without the method (2.2.0 and 2.2.10 as a plain public method); `by` writes one too.
 * [CN] 类中只有转发到默认各行方法的代理不给出各行：在非对称 TabBar 上，按住 PlusButton 不算长按，抬起即点击，与上一个版本相同。Kotlin 2.2 及以后
 *      会在每个实现该代理但未实现此方法的类中写入这样的转发方法（2.2.0 与 2.2.10 中是普通的 public 方法）；`by` 同样会写入。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLForwardedRowsMethodTest {

    private open class Listener : CYLTabBarControllerDelegate {
        var heard = 0
        override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
    }

    /** [EN] Stands in for the forwarder that Kotlin 2.2.0 and 2.2.10 generate. [CN] 代替 Kotlin 2.2.0 与 2.2.10 生成的转发方法。 */
    private class CompiledByNewerKotlin : CYLTabBarControllerDelegate {
        var heard = 0
        override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
        override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? =
            super.tabBarController_itemsForLongPressControl(tabBarController, control)
    }

    private class Forwarding(delegate: CYLTabBarControllerDelegate) : CYLTabBarControllerDelegate by delegate

    private fun holdClicks(delegate: CYLTabBarControllerDelegate, heard: () -> Int) = withActivity { activity ->
        val built = CYLPlusSymmetrySupport.build(activity, 4, plusPage = true, unlimited = false, symmetric = false)
        try {
            built.controller.delegate = delegate
            val plus = built.bar.plusButton!!
            touch(plus, MotionEvent.ACTION_DOWN)
            idleFor(700)
            touch(plus, MotionEvent.ACTION_UP)
            settle()
            assertFalse("no rows: no card", built.controller.cyl_isTabCardShowing)
            assertTrue("the lift clicks the plus button", built.bar.plusButtonActive)
            assertEquals("the hold is no long press", 0, heard())
        } finally {
            built.close()
        }
    }

    @Test
    fun aDelegateCompiledByANewerKotlinLeavesTheLiftAClick() {
        val delegate = CompiledByNewerKotlin()
        holdClicks(delegate) { delegate.heard }
    }

    @Test
    fun aForwardingDelegateLeavesTheLiftAClick() {
        val inner = Listener()
        holdClicks(Forwarding(inner)) { inner.heard }
    }
}
