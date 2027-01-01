package com.cyl.tabbar

import android.os.Bundle
import android.os.Looper
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.robolectric.Shadows.shadowOf
import java.time.Duration

/** [EN] A page with a view, so swipes and pagers have something to show. [CN] 带视图的页面，滑动与翻页控件有内容可显示。 */
class CYLTestPage : Fragment() {
    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View = FrameLayout(inflater.context)
}

/**
 * [EN] What the Robolectric tests of the tab bar controller share besides CYLTestSupport.kt: the main looper run for a while, and a controller on screen.
 * [CN] 除 CYLTestSupport.kt 外，TabBarController 的 Robolectric 测试共用的部分：运行一段时间的主线程 looper，以及显示在屏幕上的控制器。
 */
abstract class CYLRobolectricTestCase {
    /** [EN] Runs the main looper for `seconds`, so animators end (`withActivity` and `attributes` come from CYLTestSupport.kt). [CN] 让主线程 Looper 运行 `seconds` 秒，使动画结束（`withActivity` 与 `attributes` 来自 CYLTestSupport.kt）。 */
    protected fun idle(seconds: Long = 1) {
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofSeconds(seconds))
    }

    /** [EN] A controller with one `CYLTestPage` per title, shown in the activity. [CN] 每个标题一个 `CYLTestPage` 的控制器，显示在 Activity 中。 */
    protected fun controllerWith(activity: FragmentActivity, vararg titles: String): CYLTabBarController {
        val controller = CYLTabBarController(activity, titles.map { CYLTestPage() }, attributes(*titles))
        activity.setContentView(controller.view)
        idle()
        return controller
    }

    private var framesAreSlow = false

    // [EN] No frame may stay pending: the next test would wait for it for ever. [CN] 不能留下待处理的帧：下一个测试会一直等待它。
    @org.junit.After
    fun runPendingFrames() {
        if (framesAreSlow) settle()
    }

    /**
     * [EN] One frame per 16 ms of the looper's clock, so a test can look at a scroll part way. By default Robolectric moves the clock on for
     *      every posted frame, and an animation is over at once.
     * [CN] looper 时钟每 16 ms 一帧，使测试能观察滚动中途的状态。默认情况下 Robolectric 为每个提交的帧推进时钟，动画瞬间结束。
     */
    protected fun slowFrames() {
        framesAreSlow = true
        // [EN] The clock starts again for every test, the animation clock of Android does not: go past what earlier tests reached.
        // [CN] 每个测试的时钟重新开始，Android 的动画时钟却不会：先越过之前测试到达的时间。
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofHours(1))
        org.robolectric.shadows.ShadowChoreographer.setPaused(true)
        org.robolectric.shadows.ShadowChoreographer.setFrameDelay(Duration.ofMillis(16))
    }

    // [EN] With `slowFrames`, one long idle does not run every frame: the clock moves on frame by frame. [CN] 使用 `slowFrames` 时一次长 idle 不会运行所有帧：逐帧推进时钟。
    protected fun settle() {
        repeat(100) { shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(16)) }
    }
}
