/* [EN] The press motion of the glass button of https://github.com/bilalgursen/liquid-glass (commit 2107a389, `glass-button.tsx`,
   `glass-layer.tsx`, `engine.ts`; MIT, Copyright (c) 2026 Bilal Abdullah Gürşen), ported to views: the swell under a press, the
   light where the press landed, and the pull. The numbers of the light and the pull are credited there to Glass-HQ/liquid-glass
   0.0.2 (MIT, Copyright (c) 2026 Glass HQ). Both notices: `resources/META-INF/cylanimateditem/UPSTREAM-LICENSE`.
   [CN] https://github.com/bilalgursen/liquid-glass 玻璃按钮的按压动效（提交 2107a389；MIT，版权归 Bilal Abdullah Gürşen），移植到
   View：按压时鼓起、按压点的光、拖拽拉伸。光与拉动的数值在上游注明来自 Glass-HQ/liquid-glass 0.0.2（MIT，版权归 Glass HQ）。
   两份协议：`resources/META-INF/cylanimateditem/UPSTREAM-LICENSE`。 */

package com.cyl.animateditem

import android.animation.ValueAnimator
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.os.Build
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sign
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * [EN] A damped spring, upstream `stepSpring`: `omega` is the speed (rad/s), `zeta` the damping ratio (below 1 it bounces).
 * [CN] 阻尼弹簧，即上游 `stepSpring`：`omega` 为速度（弧度/秒），`zeta` 为阻尼比（小于 1 时回弹）。
 */
internal class CYLGlassSpring {
    var x = 0.0
    var v = 0.0

    /** [EN] Advances by `dt` seconds; true while still moving. [CN] 推进 `dt` 秒；仍在运动时返回 true。 */
    fun step(target: Double, omega: Double, zeta: Double, dt: Double): Boolean {
        val d = x - target
        if (zeta > 0.9995) {
            val b = v + omega * d
            val e = exp(-omega * dt)
            x = target + (d + b * dt) * e
            v = (v - omega * b * dt) * e
        } else {
            val wd = omega * sqrt(1 - zeta * zeta)
            val b = (v + zeta * omega * d) / wd
            val e = exp(-zeta * omega * dt)
            val c = cos(wd * dt)
            val s = sin(wd * dt)
            val moved = (d * c + b * s) * e
            x = target + moved
            v = e * wd * (b * c - d * s) - zeta * omega * moved
        }
        val scale = max(1.0, abs(target))
        val settled = abs(x - target) < 5e-4 * scale && abs(v) < 0.005 * scale
        if (settled) {
            x = target
            v = 0.0
        }
        return !settled
    }

    fun rest(at: Double) {
        x = at
        v = 0.0
    }
}

/**
 * [EN] The numbers of the press motion, in dp and seconds (upstream's CSS px are dp).
 * [CN] 按压动效的数值，单位 dp 与秒（上游的 CSS px 即 dp）。
 */
internal object CYLGlassPressModel {
    const val PRESS_SCALE = 1.08
    const val MAX_GROW = 6.0
    const val PRESS_OMEGA = 16.0
    const val PRESS_ZETA = 0.6

    const val LIGHT_STRENGTH = 0.3f
    const val LIGHT_STRENGTH_DARK = 0.16f
    const val LIGHT_RISE = 0.24
    const val LIGHT_RISE_BOUNCE = 0.2
    const val LIGHT_FADE = 0.42

    const val PULL_SMALL_UNTIL = 72.0
    const val PULL_RESISTANCE = 0.55
    const val PULL_FOLLOW = 0.18
    const val PULL_FOLLOW_PER_DP = 5e-4
    const val PULL_RELEASE = 0.5
    const val PULL_RELEASE_BOUNCE = 0.42

    /** [EN] 1.08, but never more than 6 dp further each side. [CN] 1.08，但每侧最多再多 6 dp。 */
    fun pressScale(width: Double): Double = min(PRESS_SCALE, 1 + 2 * MAX_GROW / max(width, 1.0))

    /** [EN] 0.9 × the longer side, 36 to 180 dp. [CN] 较长边的 0.9 倍，36 到 180 dp。 */
    fun lightRadius(width: Double, height: Double): Double = (0.9 * max(width, height)).coerceIn(36.0, 180.0)

    fun rubberBand(offset: Double, limit: Double): Double =
        if (limit > 0) sign(offset) * limit * (1 - 1 / (abs(offset) * PULL_RESISTANCE / limit + 1)) else 0.0

    /** [EN] The furthest the glass moves; `size` is its longer side. [CN] 玻璃最远移动距离；`size` 为较长边。 */
    fun pullLimit(size: Double): Double = if (size <= PULL_SMALL_UNTIL) 4 + 0.15 * size else min(10.0, 3 + 0.04 * size)

    /** [EN] The stretch along one axis: `pull` and `speed` that way, over the glass's `length`; `size` is its longer side. [CN] 单轴拉伸量。 */
    fun stretch(pull: Double, speed: Double, length: Double, size: Double): Double =
        min(if (size <= PULL_SMALL_UNTIL) 0.2 else 0.12, 0.5 * abs(pull) / length + 7e-5 * abs(speed))
}

/**
 * [EN] The motion of one view: the swell and the pull go to `View.setAnimationMatrix` (drawing only: `scaleX`, `translationX`
 *      and hit testing stay the host's), the light is drawn by the view over its glass. `isLive` says whether the view is still a
 *      pressable glass; `isPullable` whether a held pointer may pull it.
 * [CN] 单个视图的动效：鼓起与拉动写入 `View.setAnimationMatrix`（只影响绘制：`scaleX`、`translationX` 与命中测试仍归宿主），光由视图
 *      绘制在玻璃之上。`isLive` 表示视图当前是否仍是可按压的玻璃；`isPullable` 表示按住的指针能否拉动它。
 */
internal class CYLGlassPress(private val view: View, private val isLive: () -> Boolean, private val isPullable: () -> Boolean) {

    private val grow = CYLGlassSpring().apply { x = 1.0 }
    private val light = CYLGlassSpring()
    private val pullX = CYLGlassSpring()
    private val pullY = CYLGlassSpring()
    private val matrix = Matrix()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

    private var held = false
    private var running = false
    private var lastFrame = 0L
    private var downRawX = 0f
    private var downRawY = 0f
    private var localX = 0f
    private var localY = 0f
    private var lightX = 0f
    private var lightY = 0f
    private var movedX = 0f
    private var movedY = 0f

    private val frame = object : Runnable {
        override fun run() {
            if (!running) return
            val now = SystemClock.uptimeMillis()
            val dt = min((now - lastFrame) / 1000.0, 0.064)
            lastFrame = now
            if (!isLive()) {
                stop()
                return
            }
            if (step(dt)) view.postOnAnimation(this) else running = false
        }
    }

    private val density get() = view.resources.displayMetrics.density.toDouble()

    fun onTouch(event: MotionEvent) {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                if (!isLive()) return
                held = true
                downRawX = event.rawX
                downRawY = event.rawY
                movedX = 0f
                movedY = 0f
                localX = event.x
                localY = event.y
                lightX = event.x
                lightY = event.y
                start()
            }
            MotionEvent.ACTION_MOVE -> if (held) {
                movedX = event.rawX - downRawX
                movedY = event.rawY - downRawY
                localX = event.x
                localY = event.y
                start()
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> release()
        }
    }

    private fun release() {
        if (!held) return
        held = false
        start()
    }

    private fun start() {
        if (running) return
        running = true
        lastFrame = SystemClock.uptimeMillis()
        view.postOnAnimation(frame)
    }

    /** [EN] Back to rest at once (detached, disabled, no longer glass). [CN] 立即回到静止（移出窗口、禁用、不再是玻璃）。 */
    fun stop() {
        view.removeCallbacks(frame)
        running = false
        held = false
        grow.rest(1.0)
        light.rest(0.0)
        pullX.rest(0.0)
        pullY.rest(0.0)
        applyMatrix(1.0, 1.0)
        view.invalidate()
    }

    private fun step(dt: Double): Boolean {
        val width = view.width / density
        val height = view.height / density
        if (width <= 0 || height <= 0) return held
        // [EN] With the system animations off nothing moves; the light still says the press landed. [CN] 系统动画关闭时不做运动；光仍表示按压生效。
        val still = Build.VERSION.SDK_INT >= 26 && !ValueAnimator.areAnimatorsEnabled()
        var moving = false
        var sx = 1.0
        var sy = 1.0
        if (still) {
            grow.rest(1.0)
            pullX.rest(0.0)
            pullY.rest(0.0)
            light.rest(if (held) 1.0 else 0.0)
        } else {
            moving = grow.step(if (held) CYLGlassPressModel.pressScale(width) else 1.0, CYLGlassPressModel.PRESS_OMEGA, CYLGlassPressModel.PRESS_ZETA, dt)
            moving = light.step(
                if (held) 1.0 else 0.0,
                2 * PI / if (held) CYLGlassPressModel.LIGHT_RISE else CYLGlassPressModel.LIGHT_FADE,
                if (held) 1 - CYLGlassPressModel.LIGHT_RISE_BOUNCE else 1.0,
                dt,
            ) || moving
            val size = max(width, height)
            var tx = 0.0
            var ty = 0.0
            if (held && isPullable()) {
                // [EN] Small glass follows how far the pointer has gone; larger glass, how far past its edge it is. [CN] 小玻璃跟随指针移动量；大玻璃跟随指针超出边缘的距离。
                val small = size <= CYLGlassPressModel.PULL_SMALL_UNTIL
                val dx = if (small) movedX.toDouble() else (localX - localX.coerceIn(0f, view.width.toFloat())).toDouble()
                val dy = if (small) movedY.toDouble() else (localY - localY.coerceIn(0f, view.height.toFloat())).toDouble()
                tx = CYLGlassPressModel.rubberBand(dx / density, CYLGlassPressModel.pullLimit(size))
                ty = CYLGlassPressModel.rubberBand(dy / density, CYLGlassPressModel.pullLimit(size))
            }
            val omega = 2 * PI / if (held) CYLGlassPressModel.PULL_FOLLOW + CYLGlassPressModel.PULL_FOLLOW_PER_DP * size else CYLGlassPressModel.PULL_RELEASE
            val zeta = if (held) 1.0 else 1 - CYLGlassPressModel.PULL_RELEASE_BOUNCE
            moving = pullX.step(tx, omega, zeta, dt) || moving
            moving = pullY.step(ty, omega, zeta, dt) || moving
            val kx = CYLGlassPressModel.stretch(pullX.x, pullX.v, width, size)
            val ky = CYLGlassPressModel.stretch(pullY.x, pullY.v, height, size)
            sx = grow.x * (1 + kx) / sqrt(1 + ky)
            sy = grow.x * (1 + ky) / sqrt(1 + kx)
        }
        applyMatrix(sx, sy)
        view.invalidate()
        // [EN] A held pointer that rests needs no frames: a move starts them again. [CN] 按住不动不需要帧：移动会重新启动。
        return moving
    }

    private fun applyMatrix(sx: Double, sy: Double) {
        if (Build.VERSION.SDK_INT < 29) return
        val x = (pullX.x * density).toFloat()
        val y = (pullY.x * density).toFloat()
        if (abs(sx - 1) < 1e-4 && abs(sy - 1) < 1e-4 && abs(x) < 0.01f && abs(y) < 0.01f) {
            view.animationMatrix = null
            return
        }
        matrix.setScale(sx.toFloat(), sy.toFloat(), view.width / 2f, view.height / 2f)
        matrix.postTranslate(x, y)
        view.animationMatrix = matrix
    }

    /** [EN] The light of the press: white, strongest where it landed, inside the rounded shape. [CN] 按压的光：白色，在按压点最亮，限于圆角形状内。 */
    fun drawLight(canvas: Canvas, cornerRadius: Float, dark: Boolean) {
        val glow = light.x.coerceIn(0.0, 1.0).toFloat()
        if (glow <= 0f) return
        val strength = if (dark) CYLGlassPressModel.LIGHT_STRENGTH_DARK else CYLGlassPressModel.LIGHT_STRENGTH
        val radius = (CYLGlassPressModel.lightRadius(view.width / density, view.height / density) * density).toFloat()
        if (radius <= 0f) return
        paint.shader = RadialGradient(lightX, lightY, radius, Color.argb((255 * strength * glow).roundToInt(), 255, 255, 255), Color.TRANSPARENT, Shader.TileMode.CLAMP)
        canvas.drawRoundRect(0f, 0f, view.width.toFloat(), view.height.toFloat(), cornerRadius, cornerRadius, paint)
    }
}
