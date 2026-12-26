package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] The image of a static row of the tab card (`CYLTabBarItemLongPressItems`, docs/Tab-Card.md, "Item model"): a Drawable or a string is read
 *      the way a tab icon is read, a row without an image shows no icon, and a value of the wrong type gives no image.
 * [CN] Tab 卡片静态行的图片（`CYLTabBarItemLongPressItems`，docs/Tab-Card.md「Item model」）：Drawable 或字符串的读取方式与 Tab 图标相同；
 *      没有图片的行不显示图标；类型错误的值没有图片。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarHostViewCardImageTest {
    private fun hostView(activity: FragmentActivity): CYLTabBarHostView {
        val root = FrameLayout(activity)
        activity.setContentView(root)
        val host = CYLTabBarHostView(activity)
        root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
        root.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2000, View.MeasureSpec.EXACTLY))
        root.layout(0, 0, 1080, 2000)
        return host
    }

    private fun waitForController(host: CYLTabBarHostView): CYLTabBarController {
        repeat(150) {
            shadowOf(Looper.getMainLooper()).idle()
            host.tabBarController?.let { return it }
            Thread.sleep(20)
        }
        throw AssertionError("the tab bar controller was not built")
    }

    private fun tab(title: String, vararg more: Pair<String, Any?>): Map<String, Any?> =
        mapOf(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemIdentifier to title.lowercase()) + more

    private fun plus(activity: FragmentActivity): Map<String, Any?> = mapOf(
        CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemIdentifier to "plus",
        CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)),
    )

    private fun rows(vararg entries: Map<String, Any?>) = CYLConstants.CYLTabBarItemLongPressItems to entries.toList()

    private fun entry(identifier: String, title: String, vararg more: Pair<String, Any?>): Map<String, Any?> =
        mapOf<String, Any?>("identifier" to identifier, "title" to title) + more

    private fun configuration(tabs: List<Any?>, plus: Map<String, Any?>?) = buildMap<String, Any?> {
        put(CYLConstants.CYLTabBarControllerTabBarItemsAttributes, tabs)
        if (plus != null) put(CYLConstants.CYLTabBarControllerPlusButton, plus)
    }

    /**
     * [EN] A static row with an image shows it on its row: a Drawable as it is, and a file path read through `CYLTabBarConfiguration.drawable`.
     * [CN] 带图片的静态行在其行上显示图片：Drawable 原样使用，文件路径经 `CYLTabBarConfiguration.drawable` 读取。
     */
    @Test
    fun aStaticRowWithAnImageShowsIt() = withActivity { activity ->
        val file = java.io.File(activity.cacheDir, "cyl-row-" + java.util.UUID.randomUUID() + ".png").also { it.deleteOnExit() }
        file.outputStream().use { bitmap(4).compress(Bitmap.CompressFormat.PNG, 100, it) }
        val host = hostView(activity)
        host.configuration = configuration(
            listOf(
                tab(
                    "Home",
                    rows(
                        entry("a", "Drawable item", "image" to BitmapDrawable(activity.resources, bitmap(24))),
                        entry("b", "File item", "image" to file.absolutePath),
                    ),
                ),
                tab("Message"), tab("Me"),
            ),
            plus(activity),
        )
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals(listOf("Drawable item", "File item"), cardTitles(controller))
        val rows = cardRows(controller).map { it as CYLTabCardRowView }
        assertTrue("the Drawable is shown", rows[0].iconView?.drawable is BitmapDrawable)
        assertNotNull("the file is read and shown", rows[1].iconView?.drawable)
    }

    /**
     * [EN] A static row without an image has no icon.
     * [CN] 没有图片的静态行没有图标。
     */
    @Test
    fun aStaticRowWithoutAnImageShowsNoIcon() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(
            listOf(tab("Home", rows(entry("c", "Plain item"))), tab("Message"), tab("Me")),
            plus(activity),
        )
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals(listOf("Plain item"), cardTitles(controller))
        assertNull("no icon", (cardRows(controller)[0] as CYLTabCardRowView).iconView)
    }

    /**
     * [EN] A static row whose image value is of the wrong type (a number, a list) shows no icon, and the row is still shown.
     * [CN] 图片值类型错误（数字、列表）的静态行不显示图标，但该行仍然显示。
     */
    @Test
    fun aStaticRowWhoseImageIsOfTheWrongTypeShowsNoIcon() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(
            listOf(
                tab("Home", rows(entry("d", "Number item", "image" to 42), entry("e", "List item", "image" to listOf("x")))),
                tab("Message"), tab("Me"),
            ),
            plus(activity),
        )
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals(listOf("Number item", "List item"), cardTitles(controller))
        cardRows(controller).forEach { assertNull("no icon for a wrong type", (it as CYLTabCardRowView).iconView) }
    }

    /**
     * [EN] The host's image resolver maps a static row's image value, as it does for a tab icon.
     * [CN] 与 Tab 图标相同，宿主的图片解析器映射静态行的图片值。
     */
    @Test
    fun theHostsImageResolverMapsAStaticRowsImage() = withActivity { activity ->
        val host = hostView(activity)
        host.imageResolver = { value -> if (value == "custom:logo") BitmapDrawable(activity.resources, bitmap(16)) else null }
        host.configuration = configuration(
            listOf(tab("Home", rows(entry("f", "Resolved item", "image" to "custom:logo"))), tab("Message"), tab("Me")),
            plus(activity),
        )
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertNotNull("the resolver's drawable is shown", (cardRows(controller)[0] as CYLTabCardRowView).iconView?.drawable)
    }

    private fun bitmap(size: Int): Bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
}
