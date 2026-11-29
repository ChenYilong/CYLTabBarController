package com.cyl.tabbar

import android.content.Context
import android.view.View
import android.widget.ImageView
import androidx.fragment.app.Fragment
import com.cyl.animateditem.CYLAnimatedItemView
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] `pauseAllAnimations()` (what `CYLTabBarHostView.animationsPaused` calls) reaches a playing tab icon, which the tab bar starts on the player
 *      itself; an icon whose play-once run ended, or that was stopped, is left alone.
 * [CN] `pauseAllAnimations()`（`CYLTabBarHostView.animationsPaused` 调用的方法）能作用到正在播放的 Tab 图标（TabBar 直接在播放器上启动它）；
 *      单次播放已结束或已停止的图标不受影响。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarPauseAnimationTest {

    class Page : Fragment()

    private class PausablePlayer(view: View) : CYLTabBarItemAnimationBasePlayer(view) {
        var running = false
        var pauses = 0
        var resumes = 0
        override val isPlaying: Boolean get() = running
        override fun play() { running = true }
        override fun showLastFrame() { running = false }
        override fun stop() { running = false }
        override fun pause() { pauses++; running = false }
        override fun resume() { resumes++; running = true }
    }

    private class PausableAnimator : CYLTabBarItemAnimator {
        override val identifier = "TestPausable"
        override val fileExtensions = listOf("pse")
        val players = HashMap<View, PausablePlayer>()
        override fun canAnimateFileAtURL(url: String) = CYLTabBarAnimationFileExtension(url) == "pse"
        override fun animationViewWithURL(context: Context, url: String, size: CYLSize, contentMode: ImageView.ScaleType): View =
            View(context).also { players[it] = PausablePlayer(it) }
        override fun playerForAnimationView(view: View): CYLTabBarItemAnimationPlayer? = players[view]
    }

    @Test
    fun pauseAllReachesThePlayingTabIconOnly() = withActivity { activity ->
        val animator = PausableAnimator()
        CYLTabBarItemAnimatorRegistry.registerAnimator(animator)
        try {
            val items = listOf("Home", "Near").map {
                mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarAnimationURL to "file:///android_asset/$it.pse")
            }
            val controller = CYLTabBarController(activity, items.map { Page() }, items)
            activity.setContentView(controller.view)
            idle()
            val near = controller.tabBar.tabBarButtonArray[1]
            near.performClick()
            idle()
            val player = animator.players.getValue(near.cyl_tabBarItemAnimationView!!)
            CYLAnimatedItemView.pauseAllAnimations()
            assertEquals("the playing tab icon is paused", 1, player.pauses)
            CYLAnimatedItemView.resumeAllAnimations()
            assertEquals(1, player.resumes)

            player.running = false
            CYLAnimatedItemView.pauseAllAnimations()
            CYLAnimatedItemView.resumeAllAnimations()
            assertEquals("an ended run is not paused", 1, player.pauses)
            assertEquals("so it is not replayed", 1, player.resumes)

            near.cyl_restartTabBarItemAnimation()
            near.cyl_stopTabBarItemAnimation()
            player.running = true
            CYLAnimatedItemView.pauseAllAnimations()
            assertEquals("a stopped icon is not paused", 1, player.pauses)
        } finally {
            CYLTabBarItemAnimatorRegistry.unregisterAnimatorWithIdentifier("TestPausable")
        }
    }
}
