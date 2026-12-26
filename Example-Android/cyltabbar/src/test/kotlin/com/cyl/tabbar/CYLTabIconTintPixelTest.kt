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
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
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

    private fun controller(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType, mode: String, tint: Int): CYLTabBarController {
        val tabs = listOf("A", "B").map {
            mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIconRenderingMode to mode,
                CYLConstants.CYLTabBarItemIconColor to tint, CYLConstants.CYLTabBarItemSelectedIconColor to tint)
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
                    controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
                        val drawn = render(button.iconView, size)
                        points.keys.forEachIndexed { i, point ->
                            if ((point == "left" || point == "right") && name == "F4") return@forEachIndexed
                            val (x, y) = points.getValue(point)
                            val expected = if (mode == CYLTabBarConfiguration.ICON_RENDERING_TEMPLATE) template(codes[i], tint) else original(codes[i])
                            val actual = drawn.getPixel(x * scale, y * scale)
                            if (!matches(expected, actual)) {
                                failures += "$name $mode $style $night tint=${rgba(tint)} ${size}px ${if (index == 0) "selected" else "unselected"} " +
                                    "$point: expected ${rgba(expected)}, got ${rgba(actual)}"
                            }
                        }
                    }
                }
            }
        }
        return failures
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
