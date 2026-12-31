package com.cyl.tabbar.demo

import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] The keyboard demo in landscape: its switches are taller than the page, so they scroll and the text field stays on it.
 * [CN] 横屏下的键盘演示页：开关总高超过页面，因此可滚动，输入框保持在页面内。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w740dp-h320dp-land")
class DemoKeyboardFieldTest {
    private fun field(view: View): EditText? = view as? EditText
        ?: (view as? ViewGroup)?.let { group -> (0 until group.childCount).firstNotNullOfOrNull { field(group.getChildAt(it)) } }

    @Test
    fun inLandscapeTheTextFieldStaysOnThePage() {
        val activity = Robolectric.buildActivity(DemoKeyboardActivity::class.java).setup().visible().get()
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))
        val field = field(activity.window.decorView) ?: error("no text field")
        val page = field.parent as View
        assertTrue("the field has its height, not ${field.height}", field.height > 0 && field.height >= field.measuredHeight)
        assertTrue("the field ends at ${field.bottom}, the page at ${page.height - page.paddingBottom}",
            page.height > 0 && field.bottom <= page.height - page.paddingBottom)
    }
}
