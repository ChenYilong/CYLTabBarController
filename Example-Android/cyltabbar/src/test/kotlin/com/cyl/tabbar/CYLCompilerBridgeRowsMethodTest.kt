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
import java.io.ByteArrayOutputStream
import java.io.DataOutputStream

/**
 * [EN] A delegate that never wrote the rows method, compiled by Kotlin 2.2.20 or later with default flags: the compiler adds a bridge to the
 *      class (flags 0x41, public and bridge, not synthetic). It is no rows method: a hold on the plus button of a bar without the
 *      symmetric layout calls nothing and the lift clicks, as in the previous release.
 * [CN] 从未实现各行方法、由 Kotlin 2.2.20 或更高版本以默认选项编译的代理：编译器会在类中加入桥接方法（标志 0x41，public 与 bridge，非 synthetic）。
 *      它不算各行方法：在非对称 TabBar 上按住 PlusButton 不触发任何回调，抬起即点击，与上一个版本相同。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLCompilerBridgeRowsMethodTest {

    open class Listener : CYLTabBarControllerDelegate {
        var heard = 0
        override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard++ }
    }

    /**
     * [EN] A subclass of [Listener] with the bridge that Kotlin 2.2.20 writes (same flags, same code: a call of the interface's default
     *      body). It is written as a class file, because this module's Kotlin 2.0.21 does not generate it.
     * [CN] [Listener] 的子类，带有 Kotlin 2.2.20 写入的桥接方法（标志与代码相同：调用接口的默认方法体）。以 class 文件写出，因为本模块的 Kotlin 2.0.21 不会生成它。
     */
    private fun compiledByKotlin2220(): Listener {
        val delegate = CYLTabBarControllerDelegate::class.java
        val descriptor = "(L${CYLTabBarController::class.java.name.replace('.', '/')};Landroid/view/View;)Ljava/util/List;"
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).run {
            fun utf8(text: String) { writeByte(1); writeUTF(text) }
            fun type(name: Int) { writeByte(7); writeShort(name) }
            fun pair(tag: Int, first: Int, second: Int) { writeByte(tag); writeShort(first); writeShort(second) }
            fun method(flags: Int, name: Int, type: Int, locals: Int, code: ByteArray) {
                writeShort(flags); writeShort(name); writeShort(type); writeShort(1)
                writeShort(11); writeInt(12 + code.size); writeShort(locals); writeShort(locals)
                writeInt(code.size); write(code); writeShort(0); writeShort(0)
            }
            writeInt(0xCAFEBABE.toInt()); writeInt(52); writeShort(16)
            utf8("com/cyl/tabbar/CYLCompiledByKotlin2220"); type(1)
            utf8(Listener::class.java.name.replace('.', '/')); type(3)
            utf8(delegate.name.replace('.', '/')); type(5)
            utf8("<init>"); utf8("()V"); utf8("tabBarController_itemsForLongPressControl"); utf8(descriptor); utf8("Code")
            pair(12, 7, 8); pair(10, 4, 12); pair(12, 9, 10); pair(11, 6, 14)
            writeShort(0x21); writeShort(2); writeShort(4); writeShort(1); writeShort(6); writeShort(0); writeShort(2)
            method(0x1, 7, 8, 1, byteArrayOf(0x2A, 0xB7.toByte(), 0, 13, 0xB1.toByte()))
            method(0x41, 9, 10, 3, byteArrayOf(0x2A, 0x2B, 0x2C, 0xB7.toByte(), 0, 15, 0xB0.toByte()))
            writeShort(0)
        }
        val loader = object : ClassLoader(delegate.classLoader) {
            fun define(): Class<*> = defineClass("com.cyl.tabbar.CYLCompiledByKotlin2220", bytes.toByteArray(), 0, bytes.size())
        }
        return loader.define().getDeclaredConstructor().newInstance() as Listener
    }

    private fun holdPlus(delegate: Listener) = withActivity { activity ->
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
            assertEquals("without a rows method the hold is no long press", 0, delegate.heard)
        } finally {
            built.close()
        }
    }

    /** [EN] The same delegate as this module's compiler writes it. [CN] 由本模块的编译器生成的同一代理。 */
    @Test
    fun aDelegateWithoutTheRowsMethodHearsNothing() = holdPlus(Listener())

    @Test
    fun theBridgeOfKotlin2220IsNoRowsMethod() {
        val delegate = compiledByKotlin2220()
        val bridge = delegate.javaClass.getDeclaredMethod("tabBarController_itemsForLongPressControl", CYLTabBarController::class.java, View::class.java)
        assertTrue("the sample has the compiler's bridge", bridge.isBridge && !bridge.isSynthetic)
        holdPlus(delegate)
    }
}
