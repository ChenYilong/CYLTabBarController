package com.cyl.tabbar.demo

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.content.res.Configuration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.Shader
import android.graphics.drawable.Drawable
import android.os.SystemClock
import android.provider.Settings

/**
 * [EN] The gradient page background of the examples, top left to bottom right: light in light mode, dark in dark mode
 *      (docs/instructions/examples.md; the colors of the owner's reference screenshot, 2026-11-30). One place for every page.
 *      It moves in a wave (the geometry moves, never the colors). It stands still with animations turned off in the system
 *      settings, and once an activity was launched with the boolean extra `CYLDemoStaticGradient` (screenshots, UI tests): it then
 *      stands still on every page, the ones opened from it too, until the process ends.
 * [CN] 示例的渐变页面背景（左上到右下）：白天模式为浅色，暗黑模式为深色（docs/instructions/examples.md；颜色取自负责人 2026-11-30 的参考截图）。
 *      所有页面共用这一处。渐变以波浪方式移动（移动几何位置，颜色不变）。系统设置中关闭动画时静止；Activity 带布尔 extra
 *      `CYLDemoStaticGradient` 启动过任一 Activity 后（截图、UI 测试）所有页面都静止（包括从它打开的页面），直到进程结束。
 */
fun cylDemoPlate(context: Context): Drawable {
    val dark = (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
    val colors = if (dark) listOf("#00033F", "#002F55", "#005B6B") else listOf("#A6FFE8", "#AFDCD9", "#B8B8C9")
    var owner: Context? = context
    while (owner is ContextWrapper && owner !is Activity) owner = owner.baseContext
    if ((owner as? Activity)?.intent?.getBooleanExtra("CYLDemoStaticGradient", false) == true) staticGradient = true
    return DemoPlate(context.applicationContext, colors.map(Color::parseColor).toIntArray(), staticGradient)
}

/** [EN] Set by the launch extra, for the pages opened afterwards. [CN] 由启动 extra 设置，供之后打开的页面使用。 */
private var staticGradient = false

private const val WAVE_PERIOD_MS = 16_000L
/** [EN] 10 frames a second: enough for a slow wave, and the glass over it is drawn again with each one. [CN] 每秒 10 帧：对缓慢的波浪足够，其上的玻璃随每帧重绘。 */
private const val FRAME_MS = 100L
private const val STILL_CHECK_MS = 1_000L

private class DemoPlate(private val context: Context, private val colors: IntArray, private val still: Boolean) : Drawable() {
    private val paint = Paint()
    private val matrix = Matrix()
    private var shader: LinearGradient? = null
    /** [EN] Whether the system setting allows animations. [CN] 系统设置是否允许动画。 */
    private var moves = !still && readMoves()
    // [EN] The system setting is read again with each scheduled frame, so a change of it is followed without a lookup in `draw`.
    // [CN] 每个排定的帧重新读取系统设置，因此无需在 `draw` 中查询也能跟随其变化。
    private val frame = Runnable { moves = readMoves(); invalidateSelf() }

    private fun readMoves() = Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) != 0f

    override fun onBoundsChange(bounds: Rect) {
        // [EN] Mirrored, so a shift by twice the gradient's vector looks the same as none. [CN] 镜像平铺，因此平移两倍渐变向量与不平移看起来相同。
        shader = LinearGradient(bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat(), colors, null, Shader.TileMode.MIRROR)
        paint.shader = shader
    }

    override fun draw(canvas: Canvas) {
        if (!still) {
            val now = SystemClock.uptimeMillis()
            val phase = if (moves) (now % WAVE_PERIOD_MS) / WAVE_PERIOD_MS.toFloat() else 0f
            matrix.setTranslate(2 * bounds.width() * phase, 2 * bounds.height() * phase)
            shader?.setLocalMatrix(matrix)
            unscheduleSelf(frame)
            // [EN] On a fixed time grid: other redraws do not push the frame (and its read of the setting) further away.
            // [CN] 按固定时间网格排定：其他重绘不会把该帧（及其对设置的读取）一再推迟。
            val interval = if (moves) FRAME_MS else STILL_CHECK_MS
            scheduleSelf(frame, now - now % interval + interval)
        }
        canvas.drawRect(bounds, paint)
    }

    override fun setAlpha(alpha: Int) { paint.alpha = alpha }
    override fun setColorFilter(colorFilter: ColorFilter?) { paint.colorFilter = colorFilter }
    @Deprecated("Deprecated in Java")
    override fun getOpacity() = PixelFormat.OPAQUE
}
