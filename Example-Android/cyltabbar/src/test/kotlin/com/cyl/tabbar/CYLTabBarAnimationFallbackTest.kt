package com.cyl.tabbar

import android.content.Context
import android.view.View
import android.widget.ImageView
import androidx.fragment.app.Fragment
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] Tab attributes with an animation file whose library is not in the app (libpag is not on this classpath): no
 *      crash, and the placeholder with the animation alone; the static image shows when both are given.
 * [CN] Tab 属性中传入动画文件、但 App 中没有对应动画库（本 classpath 没有 libpag）：只传动画时不崩溃并显示占位图；同时传入时显示静态图片。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarAnimationFallbackTest {

    class Page : Fragment()

    // [EN] Lottie takes any file no other library plays, and fails it on its own thread: wait for the tab to drop the view.
    // [CN] 没有其他动画库播放的文件由 Lottie 接手，并在它自己的线程上失败：等待 Tab 移除该视图。
    private fun waitForTheAnimationToBeGivenUp(vararg tabs: View) {
        val deadline = System.currentTimeMillis() + 10_000
        while (tabs.any { it.cyl_tabBarItemAnimationView != null } && System.currentTimeMillis() < deadline) {
            Thread.sleep(10)
            idle()
        }
    }

    @Test
    fun animationOnlyAndBothWithoutTheLibrary() = withActivity { activity ->
        val items = listOf(
            mapOf(CYLConstants.CYLTabBarItemTitle to "Only", CYLConstants.CYLTabBarPAGURL to "file:///android_asset/home.pag"),
            mapOf(CYLConstants.CYLTabBarItemTitle to "Both", CYLConstants.CYLTabBarItemImage to androidx.core.content.ContextCompat.getDrawable(activity, android.R.drawable.ic_menu_add),
                CYLConstants.CYLTabBarPAGURL to "file:///android_asset/home.pag"),
            mapOf(CYLConstants.CYLTabBarItemTitle to "Image", CYLConstants.CYLTabBarItemImage to androidx.core.content.ContextCompat.getDrawable(activity, android.R.drawable.ic_menu_add)),
        )
        val controller = CYLTabBarController(activity, items.map { Page() }, items)
        activity.setContentView(controller.view)
        idle()
        val (only, both, image) = controller.tabBar.tabBarButtonArray
        waitForTheAnimationToBeGivenUp(only, both)
        assertNull(only.cyl_tabBarItemAnimationView)
        assertNotNull("only an animation that cannot play: the placeholder", only.iconView.drawable)
        assertEquals(View.VISIBLE, only.iconView.visibility)
        assertNull(both.cyl_tabBarItemAnimationView)
        assertTrue(only.titleLabel.width > 0)
        assertEquals("tabs keep equal widths", image.width, only.width)
        assertNotNull("the static image is the fallback", both.iconView.drawable)
        assertEquals(View.VISIBLE, both.iconView.visibility)
        assertEquals("the same icon box as the image-only tab", image.iconView.width, both.iconView.width)
        assertEquals("titles line up", image.titleLabel.top, both.titleLabel.top)
        assertFalse(only.cyl_isTabBarItemAnimationReady())
        only.performClick()
        idle()
        assertEquals(0, controller.selectedIndex)
    }

    /**
     * [EN] A type's own key (SVGA) without its library: the tab finds the file, shows the placeholder (no image) or its
     *      image, keeps the tab bar working, and a debuggable app logs which dependency to add.
     * [CN] 没有动画库却使用该类型自己的 key（SVGA）：Tab 能找到文件，显示占位图（没有图片时）或图片，TabBar 正常工作，可调试的 App 在日志中提示需要加入的依赖。
     */
    @Test
    fun aTypeKeyWithoutItsLibraryFallsBackAndWarns() = withActivity { activity ->
        activity.applicationInfo.flags = activity.applicationInfo.flags or android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE
        org.robolectric.shadows.ShadowLog.clear()
        val items = listOf(
            mapOf(CYLConstants.CYLTabBarItemTitle to "SVGA", CYLConstants.CYLTabBarSVGAURL to "file:///android_asset/home.svga"),
            mapOf(CYLConstants.CYLTabBarItemTitle to "Image", CYLConstants.CYLTabBarItemImage to androidx.core.content.ContextCompat.getDrawable(activity, android.R.drawable.ic_menu_add),
                CYLConstants.CYLTabBarSVGAURL to "file:///android_asset/home.svga"),
        )
        val controller = CYLTabBarController(activity, items.map { Page() }, items)
        activity.setContentView(controller.view)
        idle()
        val (svga, image) = controller.tabBar.tabBarButtonArray
        waitForTheAnimationToBeGivenUp(svga, image)
        assertNull(svga.cyl_tabBarItemAnimationView)
        assertNotNull("the placeholder", svga.iconView.drawable)
        assertNotNull("the static image", image.iconView.drawable)
        image.performClick()
        idle()
        assertEquals(1, controller.selectedIndex)
        assertTrue(org.robolectric.shadows.ShadowLog.getLogsForTag("CYLAnimatedItem").any { it.msg.contains("SVGAPlayer") })
    }

    /**
     * [EN] Task 4 of docs/Animated-Item.md: the tab button is the animated item component, keeps its tab look and its
     *      own label, and stays a frame for badges.
     * [CN] docs/Animated-Item.md 的任务 4：Tab 按钮即动效组件，保留 Tab 外观与自己的朗读文本，并仍是可承载角标的帧布局。
     */
    @Test
    fun theTabButtonIsTheAnimatedItemComponent() = withActivity { activity ->
        val items = listOf(
            mapOf(CYLConstants.CYLTabBarItemTitle to "Home", CYLConstants.CYLTabBarItemImage to androidx.core.content.ContextCompat.getDrawable(activity, android.R.drawable.ic_menu_add)),
            mapOf(CYLConstants.CYLTabBarItemTitle to "Me", CYLConstants.CYLTabBarItemImage to androidx.core.content.ContextCompat.getDrawable(activity, android.R.drawable.ic_menu_add)),
        )
        val controller = CYLTabBarController(activity, items.map { Page() }, items)
        activity.setContentView(controller.view)
        idle()
        val button = controller.tabBar.tabBarButtonArray[1]
        // [EN] Checked by the compiler: the component, and a frame for badges. [CN] 由编译器检查：即动效组件，并且是可承载角标的帧布局。
        val component: com.cyl.animateditem.CYLAnimatedItemView = button
        val frame: android.widget.FrameLayout = button
        assertSame(component, frame)
        // [EN] The tab bar plays its icons itself; the component must not restart them too. [CN] TabBar 自己播放图标，组件不能重复播放。
        assertFalse(button.drivesAnimationPlayback)
        assertSame(button.titleView, button.titleLabel)
        assertEquals("Me", button.titleLabel.text.toString())
        assertEquals(android.util.TypedValue.applyDimension(android.util.TypedValue.COMPLEX_UNIT_SP, 10f, activity.resources.displayMetrics), button.titleLabel.textSize, 0.01f)
        assertNotNull(button.iconView.drawable)
        assertTrue(button.iconView.width > 0)
        button.performClick()
        idle()
        assertEquals(1, controller.selectedIndex)
        assertEquals("Me", button.contentDescription.toString())
        button.item.isEnabled = false
        assertEquals("a disabled tab is not dimmed", 1f, button.alpha, 0f)
    }

    /**
     * [EN] An animator whose views wait for a download. [CN] 视图需要等待下载的 animator。
     */
    private class DownloadingAnimator : CYLTabBarItemAnimator {
        override val identifier = "TestDownloading"
        override val fileExtensions = listOf("slow")
        val views = ArrayList<View>()
        override fun canAnimateFileAtURL(url: String) = CYLTabBarAnimationFileExtension(url) == "slow"
        override fun animationViewWithURL(context: Context, url: String, size: CYLSize, contentMode: ImageView.ScaleType): View =
            View(context).also { views += it; CYLTabBarItemAnimationFailure.markLoading(it) }
        override fun playerForAnimationView(view: View): CYLTabBarItemAnimationPlayer? = null
    }

    @Test
    fun whileATabsRemoteFileDownloadsItsImageOrThePlaceholderShows() = withActivity { activity ->
        val animator = DownloadingAnimator()
        CYLTabBarItemAnimatorRegistry.registerAnimator(animator)
        try {
            val image = androidx.core.content.ContextCompat.getDrawable(activity, android.R.drawable.ic_menu_add)
            val items = listOf(
                mapOf(CYLConstants.CYLTabBarItemTitle to "Image", CYLConstants.CYLTabBarItemImage to image, CYLConstants.CYLTabBarAnimationURL to "https://example.com/a.slow"),
                mapOf(CYLConstants.CYLTabBarItemTitle to "None", CYLConstants.CYLTabBarAnimationURL to "https://example.com/b.slow"),
            )
            val controller = CYLTabBarController(activity, items.map { Page() }, items)
            activity.setContentView(controller.view)
            idle()
            val (withImage, withoutImage) = controller.tabBar.tabBarButtonArray
            assertTrue(withImage.cyl_isTabBarItemAnimationReady())
            assertEquals("downloading: the tab's image", View.VISIBLE, withImage.iconView.visibility)
            assertNotNull(withImage.iconView.drawable)
            assertEquals("downloading, no image: the placeholder", View.VISIBLE, withoutImage.iconView.visibility)
            assertNotNull(withoutImage.iconView.drawable)
            animator.views.forEach { CYLTabBarItemAnimationFailure.reportLoaded(it) }
            idle()
            assertEquals("downloaded: the animation", View.INVISIBLE, withImage.iconView.visibility)
            assertEquals(View.INVISIBLE, withoutImage.iconView.visibility)
        } finally {
            CYLTabBarItemAnimatorRegistry.unregisterAnimatorWithIdentifier("TestDownloading")
        }
    }
}
