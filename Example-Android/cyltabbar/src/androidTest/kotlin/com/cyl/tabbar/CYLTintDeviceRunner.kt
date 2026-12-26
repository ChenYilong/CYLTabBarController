package com.cyl.tabbar

import android.app.Activity
import android.app.Instrumentation
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.drawable.BitmapDrawable
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.ImageView
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import java.io.File
import kotlin.math.abs

class CYLTintProbeActivity : FragmentActivity()

/**
 * [EN] The device twin of `CYLTabIconTintPixelTest`: the tab icon pixels on a real Android runtime, against the iOS rule. It uses only
 *      platform instrumentation (no test dependency) and only APIs the older library sources also have, so it runs on them too:
 *      `adb shell am instrument -w com.cyl.tabbar.test/com.cyl.tabbar.CYLTintDeviceRunner`. One `ROW` line per case and fixture.
 * [CN] `CYLTabIconTintPixelTest` 的设备版本：在真实 Android 运行时上按 iOS 规则检查 Tab 图标像素。只用平台自带的 instrumentation（不增加
 *      测试依赖），并且只用旧库源码也有的 API，因此也能对旧源码运行：
 *      `adb shell am instrument -w com.cyl.tabbar.test/com.cyl.tabbar.CYLTintDeviceRunner`。每个场景与测试图输出一行 `ROW`。
 */
class CYLTintDeviceRunner : Instrumentation() {
    class Page : Fragment()

    private val report = StringBuilder()
    private var failed = 0
    private var rows = 0

    private val points = listOf(24 to 24, 24 to 13, 24 to 6, 6 to 6, 1 to 1, 14 to 24, 34 to 24)
    // [EN] K black, W white, H half black, R red, G green, . transparent. [CN] K 黑、W 白、H 半透明黑、R 红、G 绿、. 透明。
    private val fixtures = linkedMapOf("F1" to "..K....", "F2" to "KKK..KK", "F3" to ".KK..KK", "F4" to "KKWWWKK", "F5" to "HHH..HH", "F6" to "GGG..RG")

    override fun onCreate(arguments: Bundle?) {
        super.onCreate(arguments)
        start()
    }

    override fun onStart() {
        var code = Activity.RESULT_OK
        try {
            report.append("\nDEVICE model=${Build.MODEL} api=${Build.VERSION.SDK_INT} density=${targetContext.resources.displayMetrics.densityDpi}\n")
            for (name in fixtures.keys) {
                // [EN] Rows 1a, 1b: template, no selected image, only the icon color. [CN] 规则 1：模板、无选中图、只设图标颜色。
                case("template-only-icon-color", name, "template", listOf(Color.RED, Color.RED), selectedColor = false, image = { drawable(name) }) { index ->
                    if (index == 0) Color.BLUE else Color.RED
                }
                case("original-mode", name, "original", listOf(Color.RED, Color.RED), image = { drawable(name) }) { null }
                case("path-no-mode", name, null, listOf(Color.RED, Color.RED), image = { file(name) }) { null }
                case("object-no-mode", name, null, listOf(Color.RED, Color.RED), image = { drawable(name) }) { Color.RED }
                val shared = targetContext.drawable(name)
                case("shared-drawable", name, "template", listOf(Color.RED, Color.GREEN), image = { shared }) { index ->
                    if (index == 0) Color.RED else Color.GREEN
                }
            }
            plusButton()
        } catch (error: Throwable) {
            report.append("ERROR ${android.util.Log.getStackTraceString(error)}\n")
            code = Activity.RESULT_CANCELED
        }
        report.append("TOTAL rows=$rows failed=$failed\n")
        finish(code, Bundle().apply { putString(REPORT_KEY_STREAMRESULT, report.toString()) })
    }

    private fun row(label: String, name: String, problem: String?) {
        rows++
        if (problem != null) failed++
        report.append("ROW $label $name ${if (problem == null) "pass" else "FAIL $problem"}\n")
    }

    private fun probe(): CYLTintProbeActivity {
        val intent = Intent().setClassName(targetContext, CYLTintProbeActivity::class.java.name).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return startActivitySync(intent) as CYLTintProbeActivity
    }

    private fun close(activity: Activity) {
        runOnMainSync { activity.finish() }
        waitForIdleSync()
    }

    /** [EN] Two tabs; `expected` gives a button's tint, null for original. [CN] 两个 Tab；`expected` 给出按钮的着色，null 表示原图。 */
    private fun case(label: String, name: String, mode: String?, colors: List<Int>, selectedColor: Boolean = true,
                     image: CYLTintProbeActivity.() -> Any, expected: (Int) -> Int?) {
        val activity = probe()
        lateinit var controller: CYLTabBarController
        runOnMainSync {
            val tabs = colors.mapIndexed { index, color ->
                buildMap<String, Any> {
                    put(CYLConstants.CYLTabBarItemTitle, "T$index")
                    put(CYLConstants.CYLTabBarItemImage, activity.image())
                    mode?.let { put(CYLConstants.CYLTabBarItemIconRenderingMode, it) }
                    put(CYLConstants.CYLTabBarItemIconColor, color)
                    if (selectedColor) put(CYLConstants.CYLTabBarItemSelectedIconColor, color)
                }
            }
            controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
            activity.setContentView(controller.view)
        }
        waitForIdleSync()
        var problem: String? = null
        runOnMainSync {
            controller.tabBar.selectedTintColor = Color.BLUE
            controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
                if (problem == null) problem = check(button.iconView, fixtures.getValue(name), expected(index))?.let { "button$index $it" }
            }
        }
        row(label, name, problem)
        close(activity)
    }

    private fun check(view: ImageView, codes: String, tint: Int?): String? {
        val size = view.drawable?.intrinsicWidth ?: return "no drawable"
        val exact = View.MeasureSpec.makeMeasureSpec(size, View.MeasureSpec.EXACTLY)
        view.measure(exact, exact)
        view.layout(0, 0, size, size)
        val drawn = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
        points.forEachIndexed { i, (x, y) ->
            val original = when (codes[i]) {
                'K' -> Color.BLACK
                'W' -> Color.WHITE
                'H' -> Color.argb(128, 0, 0, 0)
                'R' -> Color.RED
                'G' -> Color.GREEN
                else -> Color.TRANSPARENT
            }
            val wanted = if (tint == null) original else Color.argb(Color.alpha(original), Color.red(tint), Color.green(tint), Color.blue(tint))
            val got = drawn.getPixel(x * size / 48, y * size / 48)
            val same = abs(Color.alpha(wanted) - Color.alpha(got)) <= 2 && (Color.alpha(wanted) == 0 ||
                (abs(Color.red(wanted) - Color.red(got)) <= 3 && abs(Color.green(wanted) - Color.green(got)) <= 3 && abs(Color.blue(wanted) - Color.blue(got)) <= 3))
            if (!same) return "at($x,$y) expected=${rgba(wanted)} got=${rgba(got)}"
        }
        return null
    }

    private fun plusButton() {
        val activity = probe()
        var problem: String? = null
        lateinit var controller: CYLTabBarController
        runOnMainSync {
            CYLPlusButton.registerPlusButton(object : CYLPlusButtonSubclassing {
                override fun plusButton(context: Context) = CYLPlusButton(context).apply { setImageDrawable(activity.drawable("F6")) }
                override fun indexOfPlusButtonInTabBar() = 1
                override fun tabBarContext() = "tint-device"
            })
            val tabs = listOf("A", "B").map {
                mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIconRenderingMode to "template",
                    CYLConstants.CYLTabBarItemIconColor to Color.RED)
            }
            controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, "tint-device")
            activity.setContentView(controller.view)
        }
        waitForIdleSync()
        runOnMainSync {
            val view = controller.tabBar.plusButton?.imageView
            problem = if (view == null) "no plus button" else check(view, fixtures.getValue("F6"), null)
            CYLPlusButton.removePlusButtonForTabBarContext("tint-device")
        }
        row("plus-button", "F6", problem)
        close(activity)
    }

    private fun rgba(color: Int) = "(${Color.red(color)},${Color.green(color)},${Color.blue(color)},${Color.alpha(color)})"

    /** [EN] The fixture at 144 px, the size the icon is measured at. [CN] 144 px 的测试图，按此尺寸测量图标。 */
    private fun bitmap(name: String): Bitmap {
        val bitmap = Bitmap.createBitmap(144, 144, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.scale(3f, 3f)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK }
        val clear = Paint(Paint.ANTI_ALIAS_FLAG).apply { xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR) }
        fun disc(radius: Float, with: Paint = paint) = canvas.drawCircle(24f, 24f, radius, with)
        when (name) {
            "F1" -> { disc(20f); disc(16f, clear) }
            "F2" -> disc(20f)
            "F3" -> { disc(20f); disc(8f, clear) }
            "F4" -> { canvas.drawColor(Color.WHITE); disc(12f) }
            "F5" -> { paint.alpha = 128; disc(20f) }
            else -> for ((color, left) in listOf(Color.RED to 0f, Color.GREEN to 24f)) {
                canvas.save()
                canvas.clipRect(left, 0f, left + 24f, 48f)
                paint.color = color
                disc(20f)
                canvas.restore()
            }
        }
        return bitmap
    }

    private fun Context.drawable(name: String) =
        BitmapDrawable(resources, bitmap(name).apply { density = resources.displayMetrics.densityDpi })

    private fun Context.file(name: String): String = File(filesDir, "$name.png").also { file ->
        file.outputStream().use { bitmap(name).compress(Bitmap.CompressFormat.PNG, 100, it) }
    }.absolutePath
}
