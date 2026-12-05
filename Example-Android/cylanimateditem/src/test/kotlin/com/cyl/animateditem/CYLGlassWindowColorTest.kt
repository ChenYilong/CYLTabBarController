package com.cyl.animateditem

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.view.View
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The color the glass puts behind the pages. An activity that handles `uiMode` itself (Flutter, React Native) keeps the
 *      window background it was created with, so after a live light-to-dark switch the glass stayed white (seen on the emulator).
 * [CN] 玻璃在页面后面铺的颜色。自行处理 `uiMode` 的 Activity（Flutter、React Native）保留创建时的窗口背景，因此运行中由浅色切到深色后玻璃仍为白色（模拟器实测）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLGlassWindowColorTest {

    private fun activity(): Activity {
        val controller = Robolectric.buildActivity(Activity::class.java)
        controller.get().setTheme(android.R.style.Theme_Material_Light_NoActionBar)
        return controller.setup().get()
    }

    private fun themeColor(activity: Activity): Int {
        val value = android.util.TypedValue()
        activity.theme.resolveAttribute(android.R.attr.colorBackground, value, true)
        return value.data
    }

    private fun content(activity: Activity) = View(activity).also { activity.setContentView(it) }

    @Test
    fun aBackgroundFromTheThemeFollowsTheThemeAfterItChanges() {
        val activity = activity()
        val view = content(activity)
        val light = themeColor(activity)
        activity.window.setBackgroundDrawable(ColorDrawable(light))
        cyl_noteWindowBackground(view)
        assertEquals(light, cyl_colorBehindPages(view))

        activity.setTheme(android.R.style.Theme_Material_NoActionBar)
        assertNotEquals("the theme changed", light, themeColor(activity))
        assertEquals(themeColor(activity), cyl_colorBehindPages(view))
    }

    @Test
    fun aColorTheAppSetItselfStays() {
        val activity = activity()
        val view = content(activity)
        activity.window.setBackgroundDrawable(ColorDrawable(Color.RED))
        cyl_noteWindowBackground(view)
        activity.setTheme(android.R.style.Theme_Material_NoActionBar)
        assertEquals(Color.RED, cyl_colorBehindPages(view))
    }

    /** [EN] A background the app sets later is a new one: it is judged again. [CN] App 之后设置的背景是新的背景：重新判断。 */
    @Test
    fun aBackgroundSetLaterIsJudgedAgain() {
        val activity = activity()
        val view = content(activity)
        activity.window.setBackgroundDrawable(ColorDrawable(themeColor(activity)))
        cyl_noteWindowBackground(view)
        activity.window.setBackgroundDrawable(ColorDrawable(Color.BLUE))
        assertEquals(Color.BLUE, cyl_colorBehindPages(view))
    }
}
