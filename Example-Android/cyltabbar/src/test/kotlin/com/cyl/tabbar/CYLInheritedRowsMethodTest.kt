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
 * [EN] A delegate that inherits the rows method through a synthetic method has it: javac adds such a method to a public class whose
 *      package-private base class has the method, and D8 adds one below API 24 for a default method of an interface of the app.
 * [CN] 通过合成方法继承各行方法的代理同样具有该方法：公开类的包级私有父类实现该方法时，javac 会在公开类中添加这样的方法；API 24 以下，
 *      D8 会为 App 自己接口的默认方法添加这样的方法。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLInheritedRowsMethodTest {

    private open class RowsBase : CYLTabBarControllerDelegate {
        var heard = 0
        var asked = 0
        var rows: List<CYLTabCardItem>? = null
        override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
        override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? {
            asked++
            return rows
        }
    }

    /** [EN] What the compilers generate: a synthetic method that calls the inherited one. [CN] 编译器生成的内容：调用继承方法的合成方法。 */
    private class Inherits : RowsBase() {
        @JvmSynthetic
        override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? =
            super.tabBarController_itemsForLongPressControl(tabBarController, control)
    }

    @Test
    fun aNullFromAnInheritedRowsMethodIsNoLongPress() = withActivity { activity ->
        val built = CYLPlusSymmetrySupport.build(activity, 5, plusPage = true, unlimited = false, symmetric = null)
        try {
            val delegate = Inherits()
            built.controller.delegate = delegate
            val plus = built.bar.plusButton!!
            touch(plus, MotionEvent.ACTION_DOWN)
            idleFor(700)
            touch(plus, MotionEvent.ACTION_UP)
            settle()
            assertEquals("the delegate is asked once", 1, delegate.asked)
            assertEquals("null: no callback", 0, delegate.heard)
            assertTrue("the lift clicks", built.bar.plusButtonActive)
        } finally {
            built.close()
        }
    }

    @Test
    fun aHoldOnThePlusButtonOpensTheCardOfAnInheritedRowsMethod() = withActivity { activity ->
        val built = CYLPlusSymmetrySupport.build(activity, 5, plusPage = true, unlimited = false, symmetric = null)
        try {
            val delegate = Inherits()
            delegate.rows = listOf(CYLTabCardItem("first", "First item"))
            built.controller.delegate = delegate
            val plus = built.bar.plusButton!!
            touch(plus, MotionEvent.ACTION_DOWN)
            idleFor(700)
            touch(plus, MotionEvent.ACTION_UP)
            settle()
            assertEquals("the callback fires", 1, delegate.heard)
            assertEquals("the rows are asked for once", 1, delegate.asked)
            assertTrue("the card opens", built.controller.cyl_isTabCardShowing)
            assertFalse("the lift does not click", built.bar.plusButtonActive)
        } finally {
            built.controller.cyl_dismissTabCard(animated = false)
            built.close()
        }
    }
}
