package com.cyl.animateditem

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.SurfaceView
import android.view.View
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] What the glass samples when the bar is hosted over someone else's content (React Native, Flutter): the views drawn before
 *      the host at every level, never the host, what covers it, or a `SurfaceView` (its drawing clears the sample).
 * [CN] TabBar 嵌在他人内容之上时（React Native、Flutter）玻璃取样的对象：各层中在宿主之前绘制的视图，不包括宿主、遮在其上的视图，也不包括
 *      `SurfaceView`（绘制它会清空取样）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLViewsBehindTest {

    private val drawn = mutableListOf<String>()

    private inner class Named(activity: Activity, val name: String) : View(activity) {
        override fun draw(canvas: Canvas) {
            drawn += name
        }
    }

    @Test
    fun onlyTheViewsDrawnBeforeTheHostAreBehindIt() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val root = FrameLayout(activity)
        val page = Named(activity, "page")
        val surface = SurfaceView(activity)
        val hidden = Named(activity, "hidden").apply { visibility = View.GONE }
        val wrapper = FrameLayout(activity)
        val sibling = Named(activity, "sibling")
        val host = FrameLayout(activity)
        val above = Named(activity, "above")
        host.addView(Named(activity, "in host"))
        wrapper.addView(sibling)
        wrapper.addView(host)
        listOf(page, surface, hidden, wrapper, above).forEach { root.addView(it) }
        activity.setContentView(root)

        val mine = setOf<View>(page, surface, hidden, wrapper, sibling, host, above)
        assertEquals(listOf<View>(page, sibling), cyl_viewsBehind(host).filter { it in mine })

        drawn.clear()
        cyl_drawViewsBehind(Canvas(Bitmap.createBitmap(10, 10, Bitmap.Config.ARGB_8888)), host, root)
        assertEquals(listOf("page", "sibling"), drawn)
    }
}
