package com.cyl.animateditem

import android.animation.ValueAnimator
import android.app.Activity
import android.graphics.Matrix
import android.os.Looper
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/**
 * [EN] The glass button's press motion (`CYLGlassPress`): the numbers against values computed by the upstream TypeScript
 *      (bilalgursen/liquid-glass `engine.ts`, commit 2107a389), and what a touch does to a glass, a flat and a disabled item.
 * [CN] 玻璃按钮的按压动效（`CYLGlassPress`）：数值与上游 TypeScript（bilalgursen/liquid-glass 的 `engine.ts`，提交 2107a389）算出的结果
 *      对照；以及触摸对玻璃、扁平与禁用条目的作用。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)  // the draw matrix and pixels are empty in legacy mode
class CYLAnimatedItemGlassPressTest {

    @Before
    fun drawGlass() {
        CYLLiquidGlass.activeOverride = true
    }

    @After
    fun reset() {
        CYLLiquidGlass.activeOverride = null
        setDurationScale(1f)
    }

    private fun setDurationScale(scale: Float) {
        ValueAnimator::class.java.getDeclaredMethod("setDurationScale", Float::class.javaPrimitiveType).invoke(null, scale)
    }

    // MARK: - The model 模型

    private fun run(target: Double, omega: Double, zeta: Double, frames: Int): CYLGlassSpring {
        val spring = CYLGlassSpring()
        repeat(frames) { spring.step(target, omega, zeta, 1.0 / 60) }
        return spring
    }

    @Test
    fun springMatchesUpstream() {
        fun check(x: Double, v: Double, spring: CYLGlassSpring) {
            assertEquals(x, spring.x, 1e-9)
            assertEquals(v, spring.v, 1e-9)
        }
        check(0.615105692764008, 7.336349151121422, run(1.0, 16.0, 0.6, 6))
        check(1.0620986334571696, 1.6107866332874754, run(1.0, 16.0, 0.6, 12))
        check(0.44083375492109933, 5.01369753349928, run(1.0, 2 * Math.PI / 0.42, 1.0, 6))
        check(0.8358070519064893, 5.373201661477329, run(1.0, 2 * Math.PI / 0.24, 0.8, 6))
        check(7.497270719569397, 51.66344506250825, run(10.0, 2 * Math.PI / 0.5, 1 - 0.42, 9))
    }

    @Test
    fun rubberBandScaleCapAndLightRadiusMatchUpstream() {
        assertEquals(6.875, CYLGlassPressModel.rubberBand(40.0, 10.0), 1e-9)
        assertEquals(-3.103274559193956, CYLGlassPressModel.rubberBand(-7.0, 16.0), 1e-9)
        assertEquals(0.0, CYLGlassPressModel.rubberBand(5.0, 0.0), 0.0)
        // [EN] 1.08, but at most 6 dp more each side. [CN] 1.08，但每侧最多多 6 dp。
        assertEquals(1.08, CYLGlassPressModel.pressScale(120.0), 1e-9)
        assertEquals(1.04, CYLGlassPressModel.pressScale(300.0), 1e-9)
        // [EN] 0.9 × the longer side, between 36 and 180 dp. [CN] 较长边的 0.9 倍，限制在 36 到 180 dp。
        assertEquals(36.0, CYLGlassPressModel.lightRadius(30.0, 20.0), 1e-9)
        assertEquals(90.0, CYLGlassPressModel.lightRadius(100.0, 40.0), 1e-9)
        assertEquals(180.0, CYLGlassPressModel.lightRadius(400.0, 40.0), 1e-9)
    }

    @Test
    fun pullFollowsThroughTheRubberBandAndStretchesAlongIt() {
        // [EN] Small glass (longer side up to 72 dp): 4 + 0.15 × side. Larger: 3 + 0.04 × side, 10 at most. [CN] 小玻璃与大玻璃的拉动上限。
        assertEquals(10.0, CYLGlassPressModel.pullLimit(40.0), 1e-9)
        assertEquals(7.0, CYLGlassPressModel.pullLimit(100.0), 1e-9)
        assertEquals(10.0, CYLGlassPressModel.pullLimit(400.0), 1e-9)
        assertEquals(0.05, CYLGlassPressModel.stretch(4.0, 0.0, 40.0, 40.0), 1e-9)
        assertEquals(0.2, CYLGlassPressModel.stretch(40.0, 0.0, 40.0, 40.0), 1e-9)
        assertEquals(0.12, CYLGlassPressModel.stretch(40.0, 0.0, 100.0, 100.0), 1e-9)
    }

    // MARK: - The item 条目

    private fun item(style: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.LiquidGlass): CYLAnimatedItemView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().visible().get()
        val view = CYLAnimatedItemView(activity, style).apply { title = "Get started" }
        activity.addContentView(view, ViewGroup.LayoutParams(200, 60))
        idle(50)
        return view
    }

    private fun idle(millis: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(millis))

    private fun View.touch(action: Int, x: Float = 100f, y: Float = 30f) {
        val event = MotionEvent.obtain(0, 0, action, x, y, 0)
        onTouchEvent(event)
        event.recycle()
    }

    /** [EN] The draw-only transform: scale x, scale y, translate x. [CN] 仅绘制的变换：x 缩放、y 缩放、x 平移。 */
    private fun View.drawn(): Triple<Float, Float, Float> {
        val values = FloatArray(9)
        (animationMatrix ?: Matrix()).getValues(values)
        return Triple(values[Matrix.MSCALE_X], values[Matrix.MSCALE_Y], values[Matrix.MTRANS_X])
    }

    @Test
    fun aPressedGlassItemGrowsAndSettlesBack() {
        val view = item()
        view.touch(MotionEvent.ACTION_DOWN)
        idle(600)
        val width = view.width / view.resources.displayMetrics.density
        val cap = CYLGlassPressModel.pressScale(width.toDouble()).toFloat()
        assertEquals(cap, view.drawn().first, 0.005f)
        assertEquals(cap, view.drawn().second, 0.005f)
        // [EN] The host's own properties are left alone. [CN] 宿主自己的属性不受影响。
        assertEquals(1f, view.scaleX, 0f)
        view.touch(MotionEvent.ACTION_UP)
        idle(2000)
        assertNull(view.animationMatrix)
    }

    @Test
    fun aHeldPointerPullsTheGlassAfterIt() {
        val view = item()
        view.touch(MotionEvent.ACTION_DOWN)
        view.touch(MotionEvent.ACTION_MOVE, x = 600f)
        idle(800)
        val (sx, sy, tx) = view.drawn()
        assertTrue("moved toward the pointer: $tx, $sx", tx > 0f)
        assertTrue("stretched along the pull: $sx > $sy", sx > sy)
        view.touch(MotionEvent.ACTION_CANCEL, x = 600f)
        idle(3000)
        assertNull(view.animationMatrix)
    }

    @Test
    fun aDraggableGlassItemIsNotPulled() {
        val view = item().apply { isDragEnabled = true }
        view.touch(MotionEvent.ACTION_DOWN)
        view.touch(MotionEvent.ACTION_MOVE, x = 600f)
        idle(800)
        val (sx, sy, _) = view.drawn()
        assertEquals("no stretch", sx, sy, 0.0001f)
    }

    @Test
    fun flatAndDisabledItemsDoNotMove() {
        for (view in listOf(item(CYLAnimatedItemBackgroundStyle.Flat), item().apply { isEnabled = false })) {
            view.touch(MotionEvent.ACTION_DOWN)
            idle(400)
            assertNull(view.animationMatrix)
        }
    }

    @Test
    fun disablingAPressedItemPutsItBack() {
        val view = item()
        view.touch(MotionEvent.ACTION_DOWN)
        idle(400)
        view.isEnabled = false
        idle(50)
        assertNull(view.animationMatrix)
    }

    @Test
    fun withSystemAnimationsOffAPressDoesNotMoveTheItem() {
        val view = item()
        setDurationScale(0f)
        assertTrue(!ValueAnimator.areAnimatorsEnabled())
        view.touch(MotionEvent.ACTION_DOWN)
        idle(400)
        assertNull(view.animationMatrix)
    }
}
