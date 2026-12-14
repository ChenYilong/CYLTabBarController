package com.cyl.tabbar

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] A `CYLTabBar` used on its own (`CYLTabBar.items`, `CYLFlatDesignTabBarDelegate`, `CYLTabBarItem.cyl_tapBlock`), as the
 *      back, forward and new page bar of a browser page: each item has its own click action, a disabled item ignores taps,
 *      and an item without an action is selected and reported to the delegate.
 * [CN] 单独使用的 `CYLTabBar`（`CYLTabBar.items`、`CYLFlatDesignTabBarDelegate`、`CYLTabBarItem.cyl_tapBlock`），用作浏览器页面的
 *      后退、前进、新建页面栏：每个 item 有自己的点击动作，不可用的 item 忽略点击，没有动作的 item 被选中并上报给代理。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLStandaloneTabBarTest {

    private fun item(title: String) = CYLTabBarItem(mapOf(CYLConstants.CYLTabBarItemTitle to title))

    private class Recorder : CYLFlatDesignTabBarDelegate {
        val selected = ArrayList<CYLTabBarItem>()
        override fun tabBar_didSelectItem(tabBar: CYLTabBar, item: CYLTabBarItem) { selected.add(item) }
    }

    @Test
    fun anItemWithATapBlockActsAndIsNotSelectedNorReported() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val recorder = Recorder()
        val back = item("Back")
        val calls = ArrayList<String?>()
        back.cyl_tapBlock = { tapped -> calls.add(tapped.title) }
        bar.delegate = recorder
        bar.items = listOf(item("Other"), back)

        bar.tabBarButtonArray[1].performClick()

        assertEquals(listOf<String?>("Back"), calls)
        assertNull(bar.selectedItem)
        assertTrue(recorder.selected.isEmpty())
    }

    @Test
    fun anItemWithoutATapBlockIsSelectedAndReported() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val recorder = Recorder()
        val page = item("Pages")
        bar.delegate = recorder
        bar.items = listOf(item("Back"), page)

        bar.tabBarButtonArray[1].performClick()

        assertSame(page, bar.selectedItem)
        assertEquals(listOf(page), recorder.selected)
        assertTrue(bar.tabBarButtonArray[1].isSelected)
        assertFalse(bar.tabBarButtonArray[0].isSelected)
    }

    @Test
    fun aDisabledItemIgnoresTapsAndAnEnabledOneActsAgain() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val recorder = Recorder()
        val back = item("Back")
        var calls = 0
        back.cyl_tapBlock = { calls++ }
        bar.delegate = recorder
        bar.items = listOf(back, item("Pages"))

        back.isEnabled = false
        bar.tabBarButtonArray[0].performClick()
        assertEquals(0, calls)

        back.isEnabled = true
        bar.tabBarButtonArray[0].performClick()
        assertEquals(1, calls)
        assertTrue(recorder.selected.isEmpty())
    }

    @Test
    fun theBarIsDrawnInTheFlatDesignStyleAndSettingItemsAgainReplacesTheButtons() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        bar.items = listOf(item("A"), item("B"), item("C"))
        assertEquals(3, bar.tabBarButtonArray.size)
        assertTrue(bar.styleRenderer is CYLFlatDesignTabBarStyle)

        bar.items = listOf(item("D"))
        assertEquals(1, bar.tabBarButtonArray.size)
        assertEquals(1, bar.childCount - 1) // [EN] the shadow line is the other child. [CN] 另一个子视图是阴影线。
    }

    @Test
    fun aBarOwnedByAControllerIgnoresItems() = withActivity { activity ->
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("One", "Two"))
        val bar = controller.tabBar
        val before = bar.tabBarButtonArray.size

        bar.items = listOf(item("X"))

        assertEquals(before, bar.tabBarButtonArray.size)
        assertTrue(bar.items.isEmpty())
    }

    @Test
    fun theTapBlockReceivesTheSameItemInstanceThatWasTapped() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val back = item("Back")
        val forward = item("Forward")
        val received = ArrayList<CYLTabBarItem>()
        back.cyl_tapBlock = { received.add(it) }
        forward.cyl_tapBlock = { received.add(it) }
        bar.items = listOf(back, forward)

        bar.tabBarButtonArray[1].performClick()
        bar.tabBarButtonArray[0].performClick()

        assertEquals(2, received.size)
        assertSame(forward, received[0])
        assertSame(back, received[1])
    }

    @Test
    fun theSelectedItemIsClearedWhenItemsNoLongerHoldItAndKeptWhenTheyDo() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val pages = item("Pages")
        val other = item("Other")
        bar.items = listOf(item("Back"), pages)
        bar.tabBarButtonArray[1].performClick()
        assertSame(pages, bar.selectedItem)

        bar.items = listOf(other, pages)
        assertSame(pages, bar.selectedItem)

        bar.items = listOf(other)
        assertNull(bar.selectedItem)
    }

    @Test
    fun anItemTappedAgainAfterAnotherWasSelectedIsReportedAgain() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val recorder = Recorder()
        val first = item("First")
        val second = item("Second")
        bar.delegate = recorder
        bar.items = listOf(first, second)

        bar.tabBarButtonArray[0].performClick()
        bar.tabBarButtonArray[1].performClick()
        bar.tabBarButtonArray[0].performClick()

        assertEquals(listOf(first, second, first), recorder.selected)
        assertSame(first, bar.selectedItem)
        assertTrue(bar.tabBarButtonArray[0].isSelected)
        assertFalse(bar.tabBarButtonArray[1].isSelected)
    }

    @Test
    fun aTapWithoutADelegateSelectsTheItemAndDoesNotCrash() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        val page = item("Pages")
        bar.items = listOf(page)

        bar.tabBarButtonArray[0].performClick()

        assertNull(bar.delegate)
        assertSame(page, bar.selectedItem)
    }
}
