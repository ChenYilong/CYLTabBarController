package com.cyl.animateditem

import android.app.Activity
import android.content.Context
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.PixelFormat
import android.graphics.drawable.Drawable
import android.os.Looper
import android.util.Base64
import android.view.View
import android.widget.FrameLayout
import android.widget.ImageView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import java.time.Duration

/**
 * [EN] `supportsSpeed` of each engine's player says whether `animationSpeed` changes its playback rate. SVGAPlayer-Android is
 *      not on this classpath: a view with the same method names stands for `SVGAImageView` (the player calls it by name).
 * [CN] 每个引擎播放器的 `supportsSpeed` 表示 `animationSpeed` 是否改变其播放速率。本 classpath 中没有 SVGAPlayer-Android：
 *      用同名方法的视图代替 `SVGAImageView`（播放器按名称调用）。
 */
@RunWith(RobolectricTestRunner::class)
class CYLSupportsSpeedMatchesRateTest {
    class FakeVideo {
        val fps = 10
        fun getFPS() = fps
        fun getFrames() = 20
    }

    class FakeSVGADrawable : Drawable() {
        var currentFrame = 0
        fun getVideoItem() = FakeVideo()
        override fun draw(canvas: Canvas) { /* [EN] Nothing to draw. [CN] 无需绘制。 */ }
        override fun setAlpha(alpha: Int) { /* [EN] Not used. [CN] 未使用。 */ }
        override fun setColorFilter(colorFilter: ColorFilter?) { /* [EN] Not used. [CN] 未使用。 */ }
        @Deprecated("Deprecated in Java")
        override fun getOpacity() = PixelFormat.TRANSLUCENT
    }

    /** [EN] `andPlay` hands the playback to the library's own animator, which this fake does not run. [CN] `andPlay` 表示交给库自身的 animator，本替身不运行它。 */
    class FakeSVGAView(context: Context) : ImageView(context) {
        var frame = 0
            private set(value) { field = value; (drawable as? FakeSVGADrawable)?.currentFrame = value }
        var isAnimating = false
            private set
        fun stepToFrame(frame: Int, andPlay: Boolean) { pauseAnimation(); this.frame = frame; isAnimating = andPlay }
        fun stepToPercentage(percentage: Double, andPlay: Boolean) { stepToFrame((percentage * 20).toInt().coerceIn(0, 19), andPlay) }
        fun setLoops(loops: Int) { /* [EN] The library's own animator, not modelled. [CN] 库自身的 animator，未模拟。 */ }
        /** [EN] As SVGAPlayer 2.6.1: cancelling a running animator ends it, which moves to the end frame. [CN] 与 SVGAPlayer 2.6.1 相同：取消运行中的 animator 会触发结束回调，跳到末帧。 */
        fun pauseAnimation() { if (isAnimating) frame = 19; isAnimating = false }
    }

    private val activity: Activity by lazy { Robolectric.buildActivity(Activity::class.java).setup().get() }

    private fun <V : View> attached(view: V): V {
        activity.setContentView(FrameLayout(activity).apply { addView(view, FrameLayout.LayoutParams(40, 40)) })
        shadowOf(Looper.getMainLooper()).idle()
        return view
    }

    private fun advance(ms: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(ms))

    private fun player(className: String, view: View): CYLTabBarItemAnimationPlayer {
        val constructor = Class.forName("com.cyl.animateditem.$className").getDeclaredConstructor(View::class.java)
        constructor.isAccessible = true
        return constructor.newInstance(view) as CYLTabBarItemAnimationPlayer
    }

    private fun svga(): Pair<FakeSVGAView, CYLTabBarItemAnimationPlayer> {
        val view = attached(FakeSVGAView(activity).apply { setImageDrawable(FakeSVGADrawable()) })
        return view to player("CYLSVGATabBarItemAnimator\$SVGAPlayer", view)
    }

    @Test
    fun pagHasNoSpeed() {
        assertFalse(player("CYLPAGTabBarItemAnimator\$PAGImagePlayer", View(activity)).supportsSpeed)
        assertFalse(player("CYLPAGTabBarItemAnimator\$PAGPlayer", View(activity)).supportsSpeed)
    }

    @Test
    fun riveHasNoSpeed() {
        val view = object : View(activity), CYLTabBarItemAnimationPlayableView {
            override fun cyl_playAnimationView() { /* [EN] Not played. [CN] 不播放。 */ }
            override fun cylShowAnimationViewLastFrame() { /* [EN] Not used. [CN] 未使用。 */ }
            override fun cyl_stopAnimationView() { /* [EN] Not used. [CN] 未使用。 */ }
        }
        assertFalse(CYLRiveTabBarItemAnimator.animator.playerForAnimationView(view)!!.supportsSpeed)
    }

    @Test
    fun gifSaysItHasSpeedAndThePassLengthFollowsIt() {
        // [EN] The GIF lasts 600 ms. [CN] GIF 时长 600 毫秒。
        for ((speed, length) in listOf(2f to 300L, 0.5f to 1200L)) {
            val view = attached(CYLGIFTabBarItemAnimationView(activity, ImageView.ScaleType.FIT_CENTER))
            view.setData(Base64.decode(CYLGIFDecoderTestData.THREE_FRAMES, Base64.DEFAULT))
            val player = CYLGIFTabBarItemAnimator.animator.playerForAnimationView(view)!!
            assertTrue(player.supportsSpeed)
            player.animationSpeed = speed
            player.play()
            advance(length - 50)
            assertTrue("$speed x: still playing before $length ms", view.isPlaying)
            advance(100)
            assertFalse("$speed x: ended after $length ms", view.isPlaying)
        }
    }

    @Test
    fun svgaSaysItHasSpeedAndThePassLengthFollowsIt() {
        // [EN] 20 frames at 10 fps: 2000 ms. [CN] 10 fps 的 20 帧：2000 毫秒。
        for ((speed, length) in listOf(2f to 1000L, 0.25f to 8000L, 2.95f to 678L)) {
            val (view, player) = svga()
            assertTrue(player.supportsSpeed)
            player.animationSpeed = speed
            player.play()
            advance(length / 2)
            assertTrue("$speed x: the middle frame half way, was ${view.frame}", view.frame in 9..10)
            assertEquals(true, player.isPlaying)
            advance(length / 2 + 50)
            assertEquals("$speed x: the last frame after $length ms", 19, view.frame)
            assertEquals(false, player.isPlaying)
        }
    }

    @Test
    fun svgaAtTheFilesOwnSpeedPlaysOnTheLibrarysAnimator() {
        val (view, player) = svga()
        player.play()
        assertTrue(view.isAnimating)
        assertEquals(true, player.isPlaying)
    }

    @Test
    fun svgaAtTheFilesOwnSpeedResumesFromThePausedFrame() {
        val (view, player) = svga()
        player.play()
        view.stepToFrame(7, true)
        player.pause()
        assertEquals("paused on its frame", 7, view.frame)
        assertEquals(false, player.isPlaying)
        player.resume()
        assertEquals(7, view.frame)
        assertTrue(view.isAnimating)
        // [EN] Resume on a playing view keeps the frame too. [CN] 在播放中的视图上恢复也保留当前帧。
        view.stepToFrame(12, true)
        player.resume()
        assertEquals(12, view.frame)
        assertTrue(view.isAnimating)
    }

    @Test
    fun svgaTakesANewSpeedFromWhereItIs() {
        val (view, player) = svga()
        player.play()
        view.stepToFrame(10, true)
        player.animationSpeed = 2f
        assertFalse("the library's animator is paused", view.isAnimating)
        assertEquals(10, view.frame)
        advance(450)
        assertEquals(true, player.isPlaying)
        advance(100)
        assertEquals(false, player.isPlaying)
        assertEquals(19, view.frame)
        // [EN] Back to 1x while playing: the library goes on from the frame shown. [CN] 播放中回到 1 倍速：库从当前帧继续。
        player.play()
        advance(250)
        val frame = view.frame
        player.animationSpeed = 1f
        assertTrue(view.isAnimating)
        assertEquals(frame, view.frame)
    }

    @Test
    fun svgaPausesResumesLoopsAndStopsAtAnotherSpeed() {
        val (view, player) = svga()
        player.animationSpeed = 2f
        player.play()
        advance(250)
        player.pause()
        val paused = view.frame
        advance(3000)
        assertEquals(paused, view.frame)
        assertEquals(false, player.isPlaying)
        player.resume()
        advance(250)
        assertTrue("goes on from frame $paused, was ${view.frame}", view.frame in paused + 4..paused + 5)
        player.loops = true
        advance(2000)
        assertEquals(true, player.isPlaying)
        player.loops = false
        advance(1100)
        assertEquals(false, player.isPlaying)
        assertEquals(19, view.frame)
        player.play()
        advance(250)
        player.stop()
        advance(250)
        assertEquals(0, view.frame)
        assertEquals(false, player.isPlaying)
    }
}
