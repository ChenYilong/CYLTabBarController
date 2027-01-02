package com.cyl.tabbar

import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The public `setViewControllers` returns nothing, as in the previous release.
 * [CN] 公开的 `setViewControllers` 没有返回值，与上一个版本相同。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLSetViewControllersSignatureTest {

    @Test
    fun setViewControllersReturnsNothing() {
        val method = CYLTabBarController::class.java.getMethod("setViewControllers", List::class.java, List::class.java)
        assertEquals(Void.TYPE, method.returnType)
    }
}
