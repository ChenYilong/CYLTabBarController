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
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.widget.ImageView
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import java.io.File
import java.util.Locale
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

    private companion object {
        const val TINT_CONTEXT = "tint-device"
    }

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
            for (name in fixtures.keys) for (flutter in listOf(false, true)) {
                // [EN] Proxy rows: the RN (`flutter` false) and Flutter (true) image loaders' output, a BitmapDrawable through CYLTabBarHostView.
                // [CN] 代理行：RN（`flutter` 为 false）与 Flutter（true）图片加载器的输出（BitmapDrawable），经 CYLTabBarHostView 显示。
                val who = if (flutter) "flutter" else "rn"
                hostCase("$who-template-red", name, flutter, "template", Color.RED) { Color.RED }
                hostCase("$who-original", name, flutter, "original", null) { null }
                hostCase("$who-automatic", name, flutter, "automatic", null) { null }
            }
            // [EN] The on-screen size of one 144 px PNG (the same bytes in a file, a nodpi folder, an xxhdpi folder and an @3x asset) loaded by the
            //      library's own loaders, in a real tab bar; `icon60` asks the tab bar for a 60 dp icon. Informational `SIZE` lines, not pixel rows.
            // [CN] 同一张 144 px PNG（字节相同：文件、nodpi 目录、xxhdpi 目录与 @3x asset）经库自带的加载器加载后，在真实 TabBar 中的屏幕尺寸；
            //      `icon60` 为请求 60 dp 的图标。仅作信息输出的 `SIZE` 行，不是像素行。
            // [EN] The size probe reads the file first (on this thread), so a missing asset becomes a SIZE line, not a crash on the main looper.
            // [CN] 先在本线程读出测试图文件（缺失时输出 SIZE 行，而不会在主线程崩溃）。
            val probePath: String? = try { context.probeFile() } catch (error: Throwable) { report.append("SIZE probe-file ERROR $error\n"); null }
            if (probePath != null) {
                sizeCase("path", null) { activity -> CYLTabBarConfiguration.drawable(activity, probePath) }
                sizeCase("path-icon60", 60f) { activity -> CYLTabBarConfiguration.drawable(activity, probePath) }
            }
            sizeCase("name-nodpi", null) { activity -> CYLTabBarConfiguration.drawable(activity, "cyl_size_probe_nodpi") }
            sizeCase("name-xxhdpi", null) { activity -> CYLTabBarConfiguration.drawable(activity, "cyl_size_probe_xxhdpi") }
            sizeCase("asset-3x", null) { activity -> CYLTabBarConfiguration.drawable(activity, "asset:cyl_size_probe@3x.png") }
            sizeCase("name-nodpi-icon60", 60f) { activity -> CYLTabBarConfiguration.drawable(activity, "cyl_size_probe_nodpi") }
        } catch (error: Throwable) {
            report.append("ERROR ${android.util.Log.getStackTraceString(error)}\n")
            code = Activity.RESULT_CANCELED
        }
        report.append("TOTAL rows=$rows failed=$failed\n")
        if (failed > 0) code = Activity.RESULT_CANCELED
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
        val drawable = view.drawable ?: return "no drawable"
        // [EN] Each icon at its own bitmap pixel size: the Mac table is defined at source pixels, so no resampling to the drawable's intrinsic
        //      size (expected for a 144 px file-path icon at density 420: 55 px; the SIZE path line measures it). The colour filter set on the icon is kept.
        // [CN] 每个图标按自身的位图像素尺寸绘制：Mac 表以源像素定义，因此不按 drawable 的固有尺寸重采样（密度 420 的 144 px 文件路径图标预期固有尺寸为 55 px；SIZE 的 path 行负责测量）。
        //      图标上设置的颜色滤镜保持不变。
        val size = (drawable as? BitmapDrawable)?.bitmap?.width ?: drawable.intrinsicWidth
        if (size <= 0) return "no size"
        drawable.setBounds(0, 0, size, size)
        val drawn = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888).also { drawable.draw(Canvas(it)) }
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
                override fun tabBarContext() = TINT_CONTEXT
            })
            val tabs = listOf("A", "B").map {
                mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIconRenderingMode to "template",
                    CYLConstants.CYLTabBarItemIconColor to Color.RED)
            }
            controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, TINT_CONTEXT)
            activity.setContentView(controller.view)
        }
        waitForIdleSync()
        runOnMainSync {
            val view = controller.tabBar.plusButton?.imageView
            problem = if (view == null) "no plus button" else check(view, fixtures.getValue("F6"), null)
            CYLPlusButton.removePlusButtonForTabBarContext(TINT_CONTEXT)
        }
        row("plus-button", "F6", problem)
        close(activity)
    }

    /** [EN] The loaders' output: a PNG decoded from bytes, as both wrappers return it. [CN] 加载器的输出：与两个封装相同，从字节解码的 PNG。 */
    private fun wrapperImage(name: String, flutter: Boolean): BitmapDrawable {
        val bytes = java.io.ByteArrayOutputStream().also { bitmap(name).compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
        val decoded = android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        // [EN] The Flutter loader sets the density of a 3x image (3 x 160). [CN] Flutter 加载器为 3 倍图片设置 density（3 x 160）。
        if (flutter) decoded.density = 480
        return BitmapDrawable(targetContext.resources, decoded)
    }

    /** [EN] One host tab bar with two tabs, each with the wrapper's image; `tint` null means original. [CN] 宿主 TabBar（两个 Tab，各用封装的图片）；`tint` 为 null 表示原图。 */
    private fun hostCase(label: String, name: String, flutter: Boolean, mode: String, color: Int?, expected: (Int) -> Int?) {
        val activity = probe()
        lateinit var host: CYLTabBarHostView
        runOnMainSync {
            host = CYLTabBarHostView(activity)
            host.imageResolver = { value -> (value as? String)?.takeIf { it.startsWith("asset:") }?.let { wrapperImage(name, flutter) } }
            val items = listOf("A", "B").map {
                buildMap<String, Any> {
                    put(CYLConstants.CYLTabBarItemTitle, it)
                    put(CYLConstants.CYLTabBarItemImage, "asset:$name.png")
                    put(CYLConstants.CYLTabBarItemIconRenderingMode, mode)
                    if (color != null) { put(CYLConstants.CYLTabBarItemIconColor, color); put(CYLConstants.CYLTabBarItemSelectedIconColor, color) }
                }
            }
            host.configuration = mapOf(CYLConstants.CYLTabBarControllerTabBarItemsAttributes to items)
            activity.setContentView(host)
        }
        // [EN] The host builds its tab bar on the main thread after its images load; wait up to 15 s. [CN] 宿主在图片加载后于主线程创建 TabBar；最多等 15 秒。
        val deadline = System.currentTimeMillis() + 15_000
        while (System.currentTimeMillis() < deadline) {
            var built = false
            runOnMainSync { built = host.tabBarController != null }
            if (built) break
            Thread.sleep(100)
        }
        var problem: String? = null
        runOnMainSync {
            val controller = host.tabBarController
            if (controller == null) problem = "the host tab bar was not built"
            else controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
                if (problem == null) problem = check(button.iconView, fixtures.getValue(name), expected(index))?.let { "button$index $it" }
            }
        }
        row("$label", name, problem)
        close(activity)
    }

    /**
     * [EN] One tab bar with two tabs showing the loader's drawable, and one `SIZE` line: the icon box, the drawable and the drawn pixels.
     *      `iconSizeDp` asks for an icon size (`setTabBarItemIcon`); the box is clamped to the tab height minus the title (CYLTabBar.kt:251-252),
     *      so it can be smaller than the request. `drawn` is the bounding box of the pixels with alpha above 0 inside the box: for the 144 px
     *      fixture that is the disc (about 120 px), not the bitmap bounds. Informational only; the pixel rows above are the check.
     * [CN] 两个 Tab 显示加载器的 drawable，并输出一行 `SIZE`：图标区域、drawable 与绘制出的像素。`iconSizeDp` 请求图标尺寸（`setTabBarItemIcon`）；
     *      图标区域会被限制为 Tab 高度减去标题高度（CYLTabBar.kt:251-252），因此可能小于请求值。`drawn` 为区域内 alpha 大于 0 的像素包围盒：对 144 px
     *      测试图即圆盘（约 120 px），不是位图边界。仅作信息输出；检查以上面的像素行为准。
     */
    private fun sizeCase(label: String, iconSizeDp: Float?, load: (CYLTintProbeActivity) -> Drawable?) {
        var host: CYLTintProbeActivity? = null
        try {
            val activity = probe()
            host = activity
            var controller: CYLTabBarController? = null
            var image: Drawable? = null
            onMain(label) {
                val drawable = load(activity)
                image = drawable
                if (drawable != null) {
                    val tabs = listOf("A", "B").map { mapOf<String, Any>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to drawable) }
                    controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
                    activity.setContentView(controller!!.view)
                }
            }
            waitForIdleSync()
            onMain(label) {
                val drawable = image ?: return@onMain
                if (iconSizeDp != null) controller?.setTabBarItemIcon(drawable, drawable, CYLSize(iconSizeDp, iconSizeDp), 0)
            }
            waitForIdleSync()
            var line = "SIZE $label no drawable"
            onMain(label) {
                val c = controller ?: return@onMain
                val view = c.tabBar.tabBarButtonArray.first().iconView
                val drawable = view.drawable ?: return@onMain
                val density = activity.resources.displayMetrics.densityDpi
                fun dp(px: Int) = String.format(Locale.ROOT, "%.1f", px * 160f / density)
                // [EN] The drawn pixels of the icon box (alpha above 0), as the ImageView draws them. [CN] 图标区域内绘制出的像素（alpha 大于 0）。
                val box = Bitmap.createBitmap(maxOf(view.width, 1), maxOf(view.height, 1), Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
                var left = Int.MAX_VALUE; var top = Int.MAX_VALUE; var right = -1; var bottom = -1
                for (y in 0 until box.height) for (x in 0 until box.width) if (Color.alpha(box.getPixel(x, y)) > 0) {
                    left = minOf(left, x); top = minOf(top, y); right = maxOf(right, x); bottom = maxOf(bottom, y)
                }
                val drawnWidth = if (right < 0) 0 else right - left + 1
                val drawnHeight = if (bottom < 0) 0 else bottom - top + 1
                val bitmap = (drawable as? BitmapDrawable)?.bitmap
                line = "SIZE $label box=${view.width}x${view.height}px (${dp(view.width)}dp) intrinsic=${drawable.intrinsicWidth}x${drawable.intrinsicHeight}px " +
                    "bitmap=${bitmap?.width}x${bitmap?.height}px@${bitmap?.density}dpi drawn=${drawnWidth}x${drawnHeight}px (${dp(drawnWidth)}x${dp(drawnHeight)}dp) " +
                    "screen=${density}dpi tabBarHeight=${c.tabBar.height}px"
            }
            report.append(line + "\n")
            Log.i("CYLTintSize", "HOLD $label")
            Thread.sleep(3000)
        } catch (error: Throwable) {
            report.append("SIZE $label ERROR $error\n")
        } finally {
            host?.let { close(it) }
        }
    }

    /** [EN] Runs `block` on the main thread. An exception there would end the process and drop every row, so it becomes a `SIZE` error line. [CN] 在主线程运行 `block`。主线程上的异常会结束进程并丢弃全部行，因此改为 `SIZE` 错误行。 */
    private fun onMain(label: String, block: () -> Unit) = runOnMainSync {
        try {
            block()
        } catch (error: Throwable) {
            report.append("SIZE $label ERROR $error\n")
        }
    }

    /** [EN] The probe PNG's bytes as a file, for the file-path loader. Written before any main-thread work. [CN] 测试图的字节写成文件（先于任何主线程工作），供文件路径加载器使用。 */
    private fun Context.probeFile(): String = File(filesDir, "cyl_size_probe.png").also { out ->
        assets.open("cyl_size_probe@3x.png").use { input -> out.outputStream().use { input.copyTo(it) } }
    }.absolutePath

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
