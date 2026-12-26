package com.cyl.tabbar

import android.os.Bundle
import android.os.Looper
import android.widget.LinearLayout
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import androidx.fragment.app.FragmentManager
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] Two tab bars whose plus button gives them the same page: in one activity and in two.
 * [CN] PlusButton 给两个 TabBar 同一个页面：同一个 Activity 与两个 Activity。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [23, 34])
class CYLPlusButtonSharedTest {

    private val context = "CYLPlusButtonSharedTest"

    private val provider = object : CYLPlusButtonSubclassing {
        val page = CYLTestPage()
        override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply { setTitle("Add") }
        override fun plusChildViewController(): Fragment = page
        override fun tabBarContext() = this@CYLPlusButtonSharedTest.context
    }

    @After
    fun removePlusButton() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))

    private fun bar(activity: FragmentActivity) = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()),
        attributes("A", "B"), CYLEnums.CYLTabBarStyleType.Default, context)

    private fun tapPlus(controller: CYLTabBarController) {
        controller.tabBar.plusButton!!.plusChildViewControllerButtonClicked()
        idle()
    }

    private fun assertShows(controller: CYLTabBarController, page: Fragment) {
        assertTrue("on the plus page", controller.tabBar.plusButtonActive)
        assertTrue("shown", page.isAdded && !page.isHidden)
        assertSame("in this bar", controller.pagesContainer, page.requireView().parent)
    }

    class PagerHost : FragmentActivity() {
        lateinit var controller: CYLTabBarController

        override fun onCreate(savedInstanceState: Bundle?) {
            super.onCreate(savedInstanceState)
            controller = CYLTabBarController(this, listOf(CYLTestPage(), CYLTestPage()), attributes("A", "B"),
                CYLEnums.CYLTabBarStyleType.Default, "CYLPlusButtonSharedTest")
            controller.cyl_setupWithViewPager2(androidx.viewpager2.widget.ViewPager2(this))
            setContentView(controller.view)
        }
    }

    // [EN] A plus page on screen when the activity is recreated is restored: the pager path takes it away too.
    // [CN] Activity 重建时屏幕上的 PlusButton 页面会被恢复：翻页控件路径同样移除它。
    @Test
    fun withAPagerARestoredPlusPageIsRemoved() {
        CYLPlusButton.registerPlusButton(object : CYLPlusButtonSubclassing {
            override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply { setTitle("Add") }
            override fun plusChildViewController(): Fragment = CYLTestPage()
            override fun tabBarContext() = this@CYLPlusButtonSharedTest.context
        })
        val host = Robolectric.buildActivity(PagerHost::class.java).setup().visible()
        idle()
        tapPlus(host.get().controller)
        assertTrue("the plus page is up before the recreation", host.get().controller.tabBar.plusButtonActive &&
            host.get().supportFragmentManager.fragments.any { it.tag?.endsWith("-plus") == true && !it.isHidden })
        host.recreate().visible()
        idle()
        val restored = host.get().supportFragmentManager.fragments.filter { it.tag?.endsWith("-plus") == true }
        assertEquals("no plus page of the destroyed controller", 0, restored.size)
    }

    @Test
    fun aPageSharedInOneActivityLeavesTheOtherBarAndItsTabs() {
        CYLPlusButton.registerPlusButton(provider)
        val activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().visible().get()
        val first = bar(activity)
        // [EN] One button view per context: the first bar takes it, then the second. [CN] 每个 context 一个按钮视图：先给第一个，再给第二个。
        val column = LinearLayout(activity).apply { orientation = LinearLayout.VERTICAL }
        activity.setContentView(column)
        column.addView(first.view, LinearLayout.LayoutParams(1000, 800))
        idle()
        tapPlus(first)
        assertShows(first, provider.page)
        val second = bar(activity)
        column.addView(second.view, LinearLayout.LayoutParams(1000, 800))
        idle()
        tapPlus(second)
        assertShows(second, provider.page)
        assertFalse("the first bar went back to its tab", first.tabBar.plusButtonActive)
        assertFalse(first.viewControllers[0].isHidden)
        second.selectedIndex = 1
        idle()
        assertTrue("another tab: the plus page leaves", provider.page.isHidden)
    }

    @Test
    fun aPageSharedByTwoActivitiesMovesInsteadOfThrowing() {
        CYLPlusButton.registerPlusButton(provider)
        fun show(): CYLTabBarController {
            val activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().visible().get()
            val controller = bar(activity)
            activity.setContentView(controller.view)
            idle()
            return controller
        }
        val first = show()
        tapPlus(first)
        assertShows(first, provider.page)
        val second = show()
        tapPlus(second)
        assertShows(second, provider.page)
        assertFalse(first.tabBar.plusButtonActive)
        // [EN] And back again. [CN] 再回到第一个。
        // [EN] One button view per context, now on the second bar: a reload brings it to the first, which is then tapped.
        // [CN] 每个 context 只有一个按钮视图，现在在第二个 TabBar 上：重新加载后回到第一个，再点击。
        first.tabBar.cyl_reloadTabButtons()
        idle()
        tapPlus(first)
        assertShows(first, provider.page)
        assertFalse(second.tabBar.plusButtonActive)
    }

    // [EN] While an activity is torn down its page is still added to a destroyed manager: the bar it belongs to is left as it is.
    // [CN] Activity 销毁过程中，页面仍添加在已销毁的 manager 上：它所属的 TabBar 保持原状。
    @Test
    fun aPageOfAScreenBeingTornDownLeavesItsBarAlone() {
        CYLPlusButton.registerPlusButton(provider)
        fun show() = Robolectric.buildActivity(FragmentActivity::class.java).setup().visible().let { host ->
            val controller = bar(host.get())
            host.get().setContentView(controller.view)
            idle()
            host to controller
        }
        val (firstHost, first) = show()
        tapPlus(first)
        assertShows(first, provider.page)
        val second = show().second
        val take = CYLTabBarController::class.java.getDeclaredMethod("cyl_takePlusPage", Fragment::class.java).apply { isAccessible = true }
        var reached = false
        var stillOnThePlusPage = false
        firstHost.get().supportFragmentManager.registerFragmentLifecycleCallbacks(object : FragmentManager.FragmentLifecycleCallbacks() {
            override fun onFragmentViewDestroyed(fm: FragmentManager, f: Fragment) {
                if (f !== provider.page || !f.isAdded || !fm.isDestroyed || !first.tabBar.plusButtonActive) return
                reached = true
                take.invoke(second, f)
                stillOnThePlusPage = first.tabBar.plusButtonActive
            }
        }, false)
        firstHost.pause().stop().destroy()
        assertTrue("the page was taken during the teardown", reached)
        assertTrue("the bar being torn down is not switched to a tab", stillOnThePlusPage)
    }
}
