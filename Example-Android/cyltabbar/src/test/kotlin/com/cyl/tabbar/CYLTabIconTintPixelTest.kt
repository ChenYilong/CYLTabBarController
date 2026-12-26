package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.View
import android.widget.ImageView
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File
import java.time.Duration
import kotlin.math.abs

/**
 * [EN] A tinted tab icon has the iOS pixels: a template icon is the tint composited through the icon's own alpha (source-in: a transparent pixel
 *      stays transparent, a half transparent one stays half transparent), an original icon keeps its own colors. The fixtures F1 to F6 are drawn
 *      here on a 48 x 48 canvas (scale 1 and 3), and the pixels are read from what the tab button's icon view draws.
 * [CN] 着色的 Tab 图标像素与 iOS 一致：模板图标是按图标自身 alpha 合成的着色（source-in：透明像素仍透明，半透明仍半透明），原图图标保持自身颜色。
 *      测试图 F1 到 F6 在此按 48 x 48 画布绘制（1 倍与 3 倍），像素取自 Tab 按钮图标视图实际绘制的结果。
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class CYLTabIconTintPixelTest {
    class Page : Fragment()

    // [EN] Sample points on the 48 canvas; F6 also reads left and right. [CN] 48 画布上的取样点；F6 另取左右两点。
    private val points = linkedMapOf("centre" to (24 to 24), "inside" to (24 to 13), "ring" to (24 to 6), "outside" to (6 to 6),
        "corner" to (1 to 1), "left" to (14 to 24), "right" to (34 to 24))

    // [EN] The expected ORIGINAL colors per point, in the order above: K black, W white, H half black, R red, G green, . transparent.
    // [CN] 各取样点的原图颜色（顺序同上）：K 黑、W 白、H 半透明黑、R 红、G 绿、. 透明。
    private val originals = linkedMapOf(
        "F1" to "..K....",
        "F2" to "KKK..KK",
        "F3" to ".KK..KK",
        "F4" to "KKWWWKK",
        "F5" to "HHH..HH",
        "F6" to "GGG..RG")

    private fun original(code: Char): Int = when (code) {
        'K' -> Color.BLACK
        'W' -> Color.WHITE
        'H' -> Color.argb(128, 0, 0, 0)
        'R' -> Color.RED
        'G' -> Color.GREEN
        else -> Color.TRANSPARENT
    }

    /** [EN] A template keeps the original's alpha and takes the tint's RGB. [CN] 模板图标保留原图 alpha，使用着色的 RGB。 */
    private fun template(code: Char, tint: Int): Int =
        Color.argb(Color.alpha(original(code)), Color.red(tint), Color.green(tint), Color.blue(tint))

    private fun fixture(name: String, scale: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(48 * scale, 48 * scale, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.scale(scale.toFloat(), scale.toFloat())
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK }
        val clear = Paint(Paint.ANTI_ALIAS_FLAG).apply { xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR) }
        fun disc(radius: Float, with: Paint = paint) = canvas.drawCircle(24f, 24f, radius, with)
        when (name) {
            "F1" -> { disc(20f); disc(16f, clear) }
            "F2" -> disc(20f)
            "F3" -> { disc(20f); disc(8f, clear) }
            "F4" -> { canvas.drawColor(Color.WHITE); disc(12f) }
            "F5" -> { paint.alpha = 128; disc(20f) }
            "F6" -> {
                canvas.save()
                canvas.clipRect(0f, 0f, 24f, 48f)
                paint.color = Color.RED
                disc(20f)
                canvas.restore()
                canvas.save()
                canvas.clipRect(24f, 0f, 48f, 48f)
                paint.color = Color.GREEN
                disc(20f)
                canvas.restore()
            }
        }
        return bitmap
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofSeconds(1))

    private fun controller(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType, mode: String, tint: Int?): CYLTabBarController {
        val tabs = listOf("A", "B").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIconRenderingMode to mode) +
                (if (tint == null) emptyMap() else mapOf(CYLConstants.CYLTabBarItemIconColor to tint, CYLConstants.CYLTabBarItemSelectedIconColor to tint))
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
        activity.setContentView(controller.view)
        idle()
        return controller
    }

    /** [EN] What the icon view draws at its own pixel size. [CN] 图标视图按自身像素尺寸绘制的结果。 */
    private fun render(view: ImageView, size: Int): Bitmap {
        val exact = View.MeasureSpec.makeMeasureSpec(size, View.MeasureSpec.EXACTLY)
        view.measure(exact, exact)
        view.layout(0, 0, size, size)
        return Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
    }

    private fun matches(expected: Int, actual: Int): Boolean {
        if (abs(Color.alpha(expected) - Color.alpha(actual)) > 2) return false
        return Color.alpha(expected) == 0 || (abs(Color.red(expected) - Color.red(actual)) <= 2 &&
            abs(Color.green(expected) - Color.green(actual)) <= 2 && abs(Color.blue(expected) - Color.blue(actual)) <= 2)
    }

    private fun rgba(color: Int) = "(${Color.red(color)},${Color.green(color)},${Color.blue(color)},${Color.alpha(color)})"

    /** [EN] Every wrong pixel of one rendering mode, over styles, tints, light and dark, sizes and selection. [CN] 某一渲染方式下所有错误像素。 */
    private fun failures(mode: String): List<String> {
        val failures = mutableListOf<String>()
        val styles = listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        for (night in listOf("notnight", "night")) for (style in styles) for (tint in listOf(Color.RED, Color.BLUE)) {
            withActivity("+$night") { activity ->
                val controller = controller(activity, style, mode, tint)
                for ((name, codes) in originals) for (scale in listOf(1, 3)) {
                    val size = 48 * scale
                    controller.tabBar.tabBarButtonArray.forEach { button ->
                        val icon = BitmapDrawable(activity.resources, fixture(name, scale).apply { density = activity.resources.displayMetrics.densityDpi })
                        button.item.image = icon
                        button.item.selectedImage = icon
                    }
                    controller.tabBar.refreshSelection()
                    checkIcons(failures, controller, size, scale, name, codes, tint.takeIf { mode == CYLTabBarConfiguration.ICON_RENDERING_TEMPLATE },
                        "$mode $style $night tint=${rgba(tint)}")
                }
            }
        }
        return failures
    }

    private fun withTestResolver(activity: FragmentActivity, block: () -> Unit) {
        val previous = CYLTabBarConfiguration.imageResolver
        CYLTabBarConfiguration.imageResolver = CYLTabBarConfiguration.CYLTabBarImageResolver { context, name ->
            // [EN] "fixture_F2_1" and "system:F2_1" name a fixture and a scale. [CN] 名称中给出测试图与倍数。
            val match = Regex("(?:fixture_|system:)(F\\d)_(\\d)").matchEntire(name)
            if (match == null) previous.drawable(context, name)
            else drawable(activity, match.groupValues[1], match.groupValues[2].toInt())
        }
        try { block() } finally { CYLTabBarConfiguration.imageResolver = previous }
    }

    private fun drawable(activity: FragmentActivity, name: String, scale: Int) =
        BitmapDrawable(activity.resources, fixture(name, scale).apply { density = activity.resources.displayMetrics.densityDpi })

    private fun file(activity: FragmentActivity, name: String, scale: Int): File =
        File(activity.cacheDir, "cyl_tint_${name}_$scale.png").apply {
            outputStream().use { fixture(name, scale).compress(Bitmap.CompressFormat.PNG, 100, it) }
        }

    /**
     * [EN] The "automatic" mode: an image named by a name or a file path stays original; a "system:" name (iOS SF Symbol) is a template; a
     *      drawable object is a template on the Default and Liquid Glass styles (iOS `UIImage` on the system bar) and original in FlatDesign. A
     *      template takes the tab's icon color, else the bar's tint.
     * [CN] "automatic" 模式：按名称或文件路径给出的图片保持原图；"system:" 名称（iOS 的 SF Symbol）为模板；drawable 对象在 Default 与液态玻璃样式
     *      为模板（iOS 系统 TabBar 上的 `UIImage`），在扁平样式为原图。模板取 Tab 的图标颜色，否则取 TabBar 的着色。
     */
    @Test
    fun automaticModeFollowsWhereTheImageCameFrom() {
        val failures = mutableListOf<String>()
        val styles = listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.FlatDesign, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        for (night in listOf("notnight", "night")) for (style in styles) for (tint in listOf(Color.RED, Color.BLUE)) for (colored in listOf(true, false)) {
            withActivity("+$night") { activity ->
                withTestResolver(activity) {
                    val controller = controller(activity, style, "automatic", if (colored) tint else null)
                    controller.tabBar.selectedTintColor = tint
                    controller.tabBar.unselectedTintColor = tint
                    idle()
                    for (source in listOf("name", "path", "system", "object")) for ((name, codes) in originals) for (scale in listOf(1, 3)) {
                        val size = 48 * scale
                        controller.tabBar.tabBarButtonArray.forEach { button ->
                            val icon = when (source) {
                                "name" -> CYLTabBarConfiguration.drawable(activity, "fixture_${name}_$scale")!!
                                "path" -> CYLTabBarConfiguration.drawable(activity, file(activity, name, scale).absolutePath)!!
                                "system" -> CYLTabBarConfiguration.drawable(activity, "system:${name}_$scale")!!
                                else -> drawable(activity, name, scale)
                            }
                            button.item.image = icon
                            button.item.selectedImage = icon
                        }
                        controller.tabBar.refreshSelection()
                        val tinted = source == "system" || (source == "object" && style != CYLEnums.CYLTabBarStyleType.FlatDesign)
                        checkIcons(failures, controller, size, scale, name, codes, if (tinted) tint else null,
                            "$source colored=$colored $style $night")
                    }
                }
            }
        }
        assertNoFailures(failures)
    }

    /** [EN] The same rule through the tab attributes, with a URL icon. [CN] 同一规则经由 Tab 属性，含网络图标。 */
    @Test
    fun automaticModeThroughTheTabAttributes() = withActivity { activity ->
        withTestResolver(activity) {
            fun tinted(style: CYLEnums.CYLTabBarStyleType, image: Any): Boolean {
                val tabs = listOf("A", "B").map {
                    mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to image,
                        CYLConstants.CYLTabBarItemIconColor to Color.RED, CYLConstants.CYLTabBarItemSelectedIconColor to Color.RED)
                }
                val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
                activity.setContentView(controller.view)
                idle()
                return controller.tabBar.tabBarButtonArray.any { it.iconView.colorFilter != null }
            }
            val path = file(activity, "F2", 1).absolutePath
            assertFalse("a name", tinted(CYLEnums.CYLTabBarStyleType.Default, "fixture_F2_1"))
            assertFalse("a path", tinted(CYLEnums.CYLTabBarStyleType.Default, path))
            assertTrue("a system: name", tinted(CYLEnums.CYLTabBarStyleType.FlatDesign, "system:F2_1"))
            assertTrue("an object on Default", tinted(CYLEnums.CYLTabBarStyleType.Default, drawable(activity, "F2", 1)))
            assertTrue("an object on Liquid Glass", tinted(CYLEnums.CYLTabBarStyleType.LiquidGlass, drawable(activity, "F2", 1)))
            assertFalse("an object in FlatDesign", tinted(CYLEnums.CYLTabBarStyleType.FlatDesign, drawable(activity, "F2", 1)))

            val tabs = listOf("A", "B").map {
                mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImageURL to path,
                    CYLConstants.CYLTabBarItemIconColor to Color.RED, CYLConstants.CYLTabBarItemSelectedIconColor to Color.RED)
            }
            val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
            activity.setContentView(controller.view)
            var waited = 0
            while (controller.tabBar.tabBarButtonArray.any { it.item.image == null } && waited++ < 100) {
                Thread.sleep(50)
                idle()
            }
            controller.tabBar.tabBarButtonArray.forEach {
                assertTrue("the URL icon arrived", it.iconView.drawable is BitmapDrawable)
                assertNull("a URL icon", it.iconView.colorFilter)
            }
        }
    }

    /** [EN] A theme hands out copies of its drawables; the copy of a named image is still a named one. [CN] 主题返回 drawable 的副本，按名称得到的图片的副本仍视为按名称给出。 */
    @Test
    fun aThemeCopyOfANamedImageStaysOriginal() = withActivity { activity ->
        withTestResolver(activity) {
            val named = CYLTabBarConfiguration.drawable(activity, "fixture_F2_1")!!
            val copy = CYLThemeValue("icon", named, activity, activity.theme).drawable!!
            val controller = controller(activity, CYLEnums.CYLTabBarStyleType.Default, "automatic", Color.RED)
            controller.tabBar.tabBarButtonArray.forEach { it.item.image = copy; it.item.selectedImage = copy }
            controller.tabBar.refreshSelection()
            controller.tabBar.tabBarButtonArray.forEach { assertNull(it.iconView.colorFilter) }
        }
    }

    /** [EN] A URL icon is never tinted, also under "template", as on iOS. [CN] 网络图标从不着色，"template" 下也一样，与 iOS 相同。 */
    @Test
    fun aUrlIconStaysOriginalUnderTemplate() = withActivity { activity ->
        val path = file(activity, "F6", 1).absolutePath
        val tabs = listOf("A", "B").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImageURL to path,
                CYLConstants.CYLTabBarItemIconRenderingMode to "template", CYLConstants.CYLTabBarItemIconColor to Color.RED,
                CYLConstants.CYLTabBarItemSelectedIconColor to Color.RED)
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(controller.view)
        var waited = 0
        while (controller.tabBar.tabBarButtonArray.any { it.item.image == null } && waited++ < 100) {
            Thread.sleep(50)
            idle()
        }
        controller.tabBar.tabBarButtonArray.forEach {
            assertTrue("the URL icon arrived", it.item.image != null)
            assertNull("a URL icon under template", it.iconView.colorFilter)
        }
    }

    /** [EN] `setTabBarItemIcon` draws its icons as they are, as on iOS. [CN] `setTabBarItemIcon` 按原图绘制图标，与 iOS 相同。 */
    @Test
    fun anIconSetInPlaceStaysOriginalUnderTemplate() = withActivity { activity ->
        val controller = controller(activity, CYLEnums.CYLTabBarStyleType.Default, "template", Color.RED)
        val icon = drawable(activity, "F6", 1)
        controller.setTabBarItemIcon(icon, null, null, 0)
        idle()
        assertNull(controller.tabBar.tabBarButtonArray[0].iconView.colorFilter)
    }

    /**
     * [EN] Item 100, rule 1: a template tab without a selected image draws the same outline in both states and changes only the color; with
     *      only the icon color set, the selected state takes the bar tint. [CN] 第 100 项规则 1：没有选中图片的模板 Tab 两种状态绘制同一轮廓，
     *      只改变颜色；只设置了图标颜色时，选中状态取 TabBar 着色。
     */
    @Test
    fun aTemplateTabWithoutASelectedImageChangesOnlyItsColor() = withActivity { activity ->
        val tabs = listOf("A", "B").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to drawable(activity, "F1", 1),
                CYLConstants.CYLTabBarItemIconRenderingMode to "template", CYLConstants.CYLTabBarItemIconColor to Color.RED)
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(controller.view)
        controller.tabBar.selectedTintColor = Color.BLUE
        idle()
        val failures = mutableListOf<String>()
        controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
            val drawn = render(button.iconView, 48)
            points.keys.forEachIndexed { i, point ->
                val (x, y) = points.getValue(point)
                val expected = template(originals.getValue("F1")[i], if (index == 0) Color.BLUE else Color.RED)
                if (!matches(expected, drawn.getPixel(x, y))) failures += "button $index $point: expected ${rgba(expected)}, got ${rgba(drawn.getPixel(x, y))}"
            }
        }
        assertNoFailures(failures)
    }

    /**
     * [EN] Two tabs given one `Drawable` object each draw their own color, also after the selection moves; the object itself gets
     *      no color. [CN] 两个 Tab 使用同一个 `Drawable` 对象时各自绘制自己的颜色，切换选中后也是如此；该对象本身不被着色。
     */
    @Test
    fun twoTabsSharingOneDrawableEachDrawTheirOwnColor() = withActivity { activity ->
        val shared = drawable(activity, "F1", 1)
        val tabs = listOf("A" to Color.RED, "B" to Color.GREEN).map { (title, color) ->
            mapOf(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemImage to shared,
                CYLConstants.CYLTabBarItemIconRenderingMode to "template", CYLConstants.CYLTabBarItemIconColor to color,
                CYLConstants.CYLTabBarItemSelectedIconColor to color)
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(controller.view)
        idle()
        val failures = mutableListOf<String>()
        fun check(label: String) = controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
            val expected = if (index == 0) Color.RED else Color.GREEN
            val (x, y) = points.getValue("ring")
            val drawn = render(button.iconView, 48).getPixel(x, y)
            if (!matches(expected, drawn)) failures += "$label button $index: expected ${rgba(expected)}, got ${rgba(drawn)}"
        }
        check("first")
        controller.tabBar.tabBarButtonArray[1].performClick()
        idle()
        check("after selecting B")
        assertNull("the shared object is not tinted", shared.colorFilter)
        assertNoFailures(failures)
    }

    /** [EN] Item 100, rule 2: the plus button's image is never tinted. [CN] 第 100 项规则 2：PlusButton 的图片从不着色。 */
    @Test
    fun thePlusButtonImageIsNeverTinted() = withActivity { activity ->
        val art = drawable(activity, "F6", 1)
        CYLPlusButton.registerPlusButton(object : CYLPlusButtonSubclassing {
            override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply { setImageDrawable(art) }
            override fun indexOfPlusButtonInTabBar() = 1
            override fun tabBarContext() = "tint-table"
        })
        val tabs = listOf("A", "B").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIconRenderingMode to "template",
                CYLConstants.CYLTabBarItemIconColor to Color.RED)
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, "tint-table")
        activity.setContentView(controller.view)
        idle()
        try {
            assertNull(controller.tabBar.plusButton!!.imageView.colorFilter)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext("tint-table")
        }
    }

    /** [EN] Compares both buttons' icons with the table; `tint` null means original. [CN] 对照表检查两个按钮的图标；`tint` 为 null 表示原图。 */
    private fun checkIcons(failures: MutableList<String>, controller: CYLTabBarController, size: Int, scale: Int, name: String, codes: String,
                      tint: Int?, label: String) {
        controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
            val drawn = render(button.iconView, size)
            points.keys.forEachIndexed { i, point ->
                if ((point == "left" || point == "right") && name == "F4") return@forEachIndexed
                val (x, y) = points.getValue(point)
                val expected = if (tint != null) template(codes[i], tint) else original(codes[i])
                val actual = drawn.getPixel(x * scale, y * scale)
                if (!matches(expected, actual)) {
                    failures += "$name $label ${size}px ${if (index == 0) "selected" else "unselected"} $point: expected ${rgba(expected)}, got ${rgba(actual)}"
                }
            }
        }
    }

    private fun assertNoFailures(failures: List<String>) {
        val fixtures = failures.map { it.substringBefore(' ') }.distinct()
        assertTrue("${failures.size} wrong pixels in $fixtures; first 24:\n" + failures.take(24).joinToString("\n"), failures.isEmpty())
    }

    @Test
    fun aTemplateIconIsTheTintThroughTheIconsAlpha() = assertNoFailures(failures(CYLTabBarConfiguration.ICON_RENDERING_TEMPLATE))

    @Test
    fun anOriginalIconKeepsItsColors() = assertNoFailures(failures(CYLTabBarConfiguration.ICON_RENDERING_ORIGINAL))
}
