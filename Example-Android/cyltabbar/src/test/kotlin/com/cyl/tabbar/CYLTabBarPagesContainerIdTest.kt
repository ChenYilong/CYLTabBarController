package com.cyl.tabbar

import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The activity's FragmentManager finds the pages container with `findViewById` over the whole window, so a host view with the same id
 *      that comes first wins. A host such as React Native numbers its views with small integers.
 * [CN] Activity 的 FragmentManager 用 `findViewById` 在整个窗口中查找页面容器，因此排在前面的同 id 宿主视图会胜出。React Native 这类宿主
 *      用小整数给视图编号。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarPagesContainerIdTest {

    class Page : Fragment() {
        override fun onCreateView(inflater: android.view.LayoutInflater, container: ViewGroup?, savedInstanceState: android.os.Bundle?): View =
            View(inflater.context)
    }

    /** [EN] A window whose first views carry the small ids a host gives its own views. [CN] 窗口中靠前的视图带有宿主给自身视图分配的小 id。 */
    private fun hostRoot(activity: FragmentActivity): FrameLayout {
        val root = FrameLayout(activity)
        val highest = View.generateViewId() + HOST_VIEWS
        for (tag in 1..highest) root.addView(ImageView(activity).apply { id = tag })
        activity.setContentView(root)
        return root
    }

    @Test
    fun pagesGoIntoTheContainerWhenHostViewsUseSmallIds() = withActivity { activity ->
        val root = hostRoot(activity)
        val pages = listOf(Page(), Page())
        val controller = CYLTabBarController(activity, pages, attributes("Home", "Me"))
        root.addView(controller.view)
        idle()
        assertSame(controller.pagesContainer, pages[0].requireView().parent)
        controller.tabBar.tabBarButtonArray[1].performClick()
        idle()
        assertSame(controller.pagesContainer, pages[1].requireView().parent)
    }

    /** [EN] A host that remounts the bar can hold two controllers for a moment. [CN] 重新挂载 TabBar 的宿主可能短暂地同时持有两个控制器。 */
    @Test
    fun twoControllersKeepTheirOwnPages() = withActivity { activity ->
        val root = hostRoot(activity)
        val firstPages = listOf(Page(), Page())
        val secondPages = listOf(Page(), Page())
        val first = CYLTabBarController(activity, firstPages, attributes("Home", "Me"))
        root.addView(first.view)
        idle()
        val second = CYLTabBarController(activity, secondPages, attributes("Home", "Me"))
        root.addView(second.view)
        idle()
        assertNotEquals(first.pagesContainer.id, second.pagesContainer.id)
        assertSame(first.pagesContainer, firstPages[0].requireView().parent)
        assertSame(second.pagesContainer, secondPages[0].requireView().parent)
    }

    private companion object {
        const val HOST_VIEWS = 2000
    }
}
