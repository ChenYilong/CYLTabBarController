package com.cyl.animateditem

import android.app.Activity
import android.widget.ImageView
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * [EN] `supportsSpeed` / `supportsLoops` / `supportsProgress` / `supportsColors` of `CYLTabBarItemAnimationPlayer`: false unless
 *      the engine's player says otherwise (GIF: speed and loops, as `CYLAnimatedItemPlayer` documents).
 * [CN] `CYLTabBarItemAnimationPlayer` 的 `supports…` 标志：除非引擎的播放器另有说明，否则为 false（GIF：只有 speed 与 loops，与 `CYLAnimatedItemPlayer` 的说明一致）。
 */
@RunWith(RobolectricTestRunner::class)
class CYLPlayerSupportsFlagsTest {
    @Test
    fun aPlayerThatSaysNothingSupportsNothing() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val player = object : CYLTabBarItemAnimationBasePlayer(android.view.View(activity)) {
            override fun play() { /* [EN] Not played in this test. [CN] 本测试不播放。 */ }
            override fun showLastFrame() { /* [EN] Not used. [CN] 未使用。 */ }
            override fun stop() { /* [EN] Not used. [CN] 未使用。 */ }
        }
        assertFalse(player.supportsSpeed)
        assertFalse(player.supportsLoops)
        assertFalse(player.supportsProgress)
        assertFalse(player.supportsColors)
    }

    @Test
    fun theGifPlayerSupportsSpeedAndLoopsOnly() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val view = CYLGIFTabBarItemAnimationView(activity, ImageView.ScaleType.FIT_CENTER)
        val player = CYLGIFTabBarItemAnimator.animator.playerForAnimationView(view)!!
        assertTrue(player.supportsLoops)
        assertTrue(player.supportsSpeed)
        assertFalse(player.supportsProgress)
        assertFalse(player.supportsColors)
    }

    @Test
    fun notifyPlaybackEndedCallsOnEndedUnlessThePlayerLoops() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val player = object : CYLTabBarItemAnimationBasePlayer(android.view.View(activity)) {
            override var loops: Boolean = false
            override fun play() { /* [EN] Not played in this test. [CN] 本测试不播放。 */ }
            override fun showLastFrame() { /* [EN] Not used. [CN] 未使用。 */ }
            override fun stop() { /* [EN] Not used. [CN] 未使用。 */ }
        }
        var ended = 0
        player.onEnded = { ended++ }
        player.notifyPlaybackEnded()
        assertTrue(ended == 1)
        player.loops = true
        player.notifyPlaybackEnded()
        assertTrue("a looping player never ends", ended == 1)
        player.onEnded = null
        player.loops = false
        player.notifyPlaybackEnded()
        assertTrue(ended == 1)
    }
}
