package com.cyl.tabbar

import android.view.View
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import com.cyl.animateditem.CYLOffset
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
 * [EN] The replace and cover methods of `UIControl (CYLTabBarControllerExtention)`, the badge and background finders of `UIView
 *      (CYLTabBarControllerExtention)` and `cyl_isPlusViewControllerAdded:` of `NSObject (CYLTabBarControllerExtention)`.
 * [CN] `UIControl (CYLTabBarControllerExtention)` 的替换与覆盖方法、`UIView (CYLTabBarControllerExtention)` 的角标与背景视图查找方法，
 *      以及 `NSObject (CYLTabBarControllerExtention)` 的 `cyl_isPlusViewControllerAdded:`。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabButtonReplaceTest : CYLRobolectricTestCase() {

    private fun bar(activity: FragmentActivity) = controllerWith(activity, "Home", "Message", "Me").tabBar

    @Test
    fun replacingTheImageViewHidesTheIconAndKeepsTheTitle() = withActivity { activity ->
        val button = bar(activity).tabBarButtonArray[1]
        val replacement = View(activity)
        var result: Triple<Boolean, View, View>? = null
        button.cyl_replaceTabImageViewWithNewView(replacement, CYLOffset(4f, -2f), true) { replaced, tab, view -> result = Triple(replaced, tab, view) }
        idle()
        assertEquals(Triple(true, button as View, replacement), result)
        assertSame(button, replacement.parent)
        assertEquals(0f, button.iconView.alpha, 0f)
        assertEquals(1f, button.titleLabel.alpha, 0f)
        assertFalse(replacement.cyl_tabButtonCoverView)
        // [EN] Centered on the icon, moved by the offset (dp). [CN] 居中于图标，再按偏移（dp）移动。
        val density = activity.resources.displayMetrics.density
        assertEquals(4f * density, replacement.translationX, 0.01f)
        assertEquals(-2f * density, replacement.translationY, 0.01f)
        button.cyl_replaceTabImageViewWithNewView(replacement, false)
        assertNull(replacement.parent)
        assertEquals(1f, button.iconView.alpha, 0f)
    }

    @Test
    fun replacingTheWholeButtonAlsoHidesTheTitle() = withActivity { activity ->
        val button = bar(activity).tabBarButtonArray[0]
        val replacement = View(activity)
        button.cyl_replaceTabButtonWithNewView(replacement, true)
        assertEquals(0f, button.iconView.alpha, 0f)
        assertEquals(0f, button.titleLabel.alpha, 0f)
        // [EN] Another view takes the place of the first. [CN] 另一个视图取代第一个视图。
        val second = View(activity)
        button.cyl_replaceTabButtonWithNewView(second, CYLOffset.zero, true, null)
        assertNull(replacement.parent)
        assertSame(button, second.parent)
        button.cyl_replaceTabButtonWithNewView(second, false)
        assertEquals(1f, button.titleLabel.alpha, 0f)
        assertEquals(1f, button.iconView.alpha, 0f)
    }

    @Test
    fun aCoverHidesEverythingClearsTheBadgeAndComesOff() = withActivity { activity ->
        val button = bar(activity).tabBarButtonArray[2]
        button.cylShowBadgeValue("3")
        assertNotNull(button.cylBadge)
        val cover = View(activity)
        var replaced: Boolean? = null
        button.cyl_coverTabImageViewOrTabButton(false, cover, CYLOffset.zero, true, 0f) { isReplaced, _, _ -> replaced = isReplaced }
        idle()
        assertEquals(true, replaced)
        assertTrue(cover.cyl_tabButtonCoverView)
        assertEquals(0f, button.iconView.alpha, 0f)
        assertEquals(0f, button.titleLabel.alpha, 0f)
        assertNull(button.cylBadge)
        assertEquals(1000f, cover.translationZ, 0f)
        button.cyl_coverTabImageViewOrTabButton(false, cover, CYLOffset.zero, false, 0f, null)
        idle()
        assertFalse(cover.cyl_tabButtonCoverView)
        assertNull(cover.parent)
        assertEquals(1f, button.titleLabel.alpha, 0f)
    }

    @Test
    fun theVisibleAndSelectedCoverVariantsForwardToTheControl() = withActivity { activity ->
        val buttons = bar(activity).tabBarButtonArray
        val first = View(activity)
        val content = View(activity)
        val second = View(activity)
        buttons[0].cyl_coverVisiableTabImageViewOrTabButton(true, first, CYLOffset.zero, true, 0f, null)
        buttons[1].cyl_coverVisiableTabImageViewOrTabButton(true, content, second, CYLOffset.zero, true, 0f, null)
        buttons[2].cyl_coverSeclectContentTabImageViewOrTabButton(true, View(activity), CYLOffset.zero, true, 0f, null)
        idle()
        assertSame(buttons[0], first.parent)
        assertSame(buttons[1], content.parent)
        assertNull("one control per tab: the selected-state view is not used", second.parent)
        assertTrue(buttons[2].cyl_tabButtonReplacement()!!.isCover)
    }

    @Test
    fun aCoverWaitsWhileTheAnimationIsNotLoaded() = withActivity { activity ->
        val button = bar(activity).tabBarButtonArray[0]
        button.item.cyl_tabBarItemAnimationURL = "never-loaded.json"
        val cover = View(activity)
        button.cyl_coverTabImageViewOrTabButton(false, cover, CYLOffset.zero, true, 0.5f, null)
        idle(0)
        assertNull("the animation is not ready: the cover waits", cover.parent)
        idle(1)
        assertSame(button, cover.parent)
    }

    @Test
    fun otherViewsAnswerNotReplaced() = withActivity { activity ->
        var replaced: Boolean? = true
        View(activity).cyl_replaceTabButtonWithNewView(View(activity), CYLOffset.zero, true) { isReplaced, _, _ -> replaced = isReplaced }
        assertEquals(false, replaced)
        FrameLayout(activity).cyl_coverTabImageViewOrTabButton(true, View(activity), CYLOffset.zero, true, 0f) { isReplaced, _, _ -> replaced = isReplaced }
        assertEquals(false, replaced)
    }

    @Test
    fun aReplacementSurvivesTheButtonsBeingRebuilt() = withActivity { activity ->
        val bar = bar(activity)
        val replacement = View(activity)
        bar.tabBarButtonArray[1].cyl_replaceTabImageViewWithNewView(replacement, true)
        bar.cyl_reloadTabButtons()
        idle()
        val rebuilt = bar.tabBarButtonArray[1]
        assertSame(rebuilt, replacement.parent)
        assertEquals(0f, rebuilt.iconView.alpha, 0f)
    }

    @Test
    fun thePlusButtonIsReplacedToo() = withActivity { activity ->
        val plus = CYLPlusButton(activity)
        val cover = View(activity)
        plus.cyl_coverTabImageViewOrTabButton(true, cover, CYLOffset.zero, true, 0f, null)
        assertSame(plus, cover.parent)
        assertEquals(0f, plus.imageView.alpha, 0f)
        plus.cyl_coverTabImageViewOrTabButton(true, cover, CYLOffset.zero, false, 0f, null)
        assertEquals(1f, plus.imageView.alpha, 0f)
    }

    @Test
    fun theReplacementIsLaidOutOnTheIconAndTheButton() = withActivity { activity ->
        val button = bar(activity).tabBarButtonArray[1]
        val onIcon = View(activity).apply { minimumWidth = 20; minimumHeight = 10 }
        val onButton = View(activity).apply { minimumWidth = 30; minimumHeight = 12 }
        button.cyl_replaceTabImageViewWithNewView(onIcon, true)
        idle()
        assertTrue("the view has a size", onIcon.width > 0 && onIcon.height > 0)
        assertEquals((button.iconView.left + button.iconView.right) / 2, (onIcon.left + onIcon.right) / 2)
        assertEquals((button.iconView.top + button.iconView.bottom) / 2, (onIcon.top + onIcon.bottom) / 2)
        button.cyl_replaceTabButtonWithNewView(onButton, true)
        idle()
        assertEquals(button.width / 2, (onButton.left + onButton.right) / 2)
        assertEquals(button.height / 2, (onButton.top + onButton.bottom) / 2)
    }

    @Test
    fun thePlusButtonLaysTheReplacementOut() = withActivity { activity ->
        val plus = CYLPlusButton(activity)
        val cover = View(activity).apply { minimumWidth = 40; minimumHeight = 16 }
        plus.cyl_coverTabImageViewOrTabButton(true, cover, CYLOffset.zero, true, 0f, null)
        plus.measure(View.MeasureSpec.makeMeasureSpec(200, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(120, View.MeasureSpec.EXACTLY))
        plus.layout(0, 0, 200, 120)
        assertEquals(40, cover.width)
        assertEquals(16, cover.height)
        assertEquals(100, (cover.left + cover.right) / 2)
        assertEquals(60, (cover.top + cover.bottom) / 2)
    }

    object RebuildPlusButton : CYLPlusButtonSubclassing {
        override fun plusButton(context: android.content.Context) = CYLPlusButton(context)
        override fun indexOfPlusButtonInTabBar() = 1
        override fun tabBarContext() = "replace-rebuild-test"
    }

    @Test
    fun aPlusButtonReplacementSurvivesTheButtonsBeingRebuilt() = withActivity { activity ->
        CYLPlusButton.registerPlusButton(RebuildPlusButton)
        try {
            val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("Home", "Me"), CYLEnums.CYLTabBarStyleType.Default, "replace-rebuild-test")
            activity.setContentView(controller.view)
            idle()
            val cover = View(activity)
            controller.tabBar.plusButton!!.cyl_coverTabImageViewOrTabButton(true, cover, CYLOffset.zero, true, 0f, null)
            controller.tabBar.cyl_reloadTabButtons()
            idle()
            assertSame(controller.tabBar.plusButton, cover.parent)
            assertEquals(0f, controller.tabBar.plusButton!!.imageView.alpha, 0f)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext("replace-rebuild-test")
        }
    }

    @Test
    fun theBadgeViewIsFoundInTheTree() = withActivity { activity ->
        val bar = bar(activity)
        assertNull(bar.cyl_tabBadgeView())
        val button = bar.tabBarButtonArray[1]
        button.cylShowBadgeValue("9")
        val badge = bar.cyl_tabBadgeView()
        assertNotNull(badge)
        assertTrue(badge!!.cyl_isTabBadgeView)
        assertSame(button.cylBadge, badge)
        assertFalse(button.cyl_isTabBadgeView)
        assertNull(button.titleLabel.cyl_tabBadgeView())
    }

    @Test
    fun theBackgroundFindersDoNotCreateTheBackgroundView() = withActivity { activity ->
        val bar = bar(activity)
        val children = bar.childCount
        assertNull(bar.cyl_tabBackgroundView())
        assertFalse(bar.tabBarButtonArray[0].cyl_isTabBackgroundView)
        assertEquals("asking does not add a view", children, bar.childCount)
        val background = bar.cyl_backgroundView
        assertSame(background, bar.cyl_tabBackgroundView())
        assertTrue(background.cyl_isTabBackgroundView)
        @Suppress("DEPRECATION")
        assertSame(background, bar.cyl_tabBadgeBackgroundView())
        assertSame(bar.cyl_shadowImageView, bar.cyl_tabShadowImageView())
        @Suppress("DEPRECATION")
        assertSame(bar.cyl_shadowImageView, bar.cyl_tabBadgeBackgroundSeparator())
        assertNull(bar.cyl_tabEffectView())
        assertNull(View(activity).cyl_tabShadowImageView())
    }

    @Test
    @Suppress("DEPRECATION")
    fun theBadgePointViewIsAHiddenRoundView() = withActivity { activity ->
        val dot = cyl_tabBadgePointViewWithClolor(activity, 0xFFFF0000.toInt(), 4f)
        val side = (8 * activity.resources.displayMetrics.density).toInt()
        assertEquals(side, dot.layoutParams.width)
        assertEquals(side, dot.layoutParams.height)
        assertEquals(View.INVISIBLE, dot.visibility)
    }

    @Test
    fun plusViewControllerAddedAsksTheContextsPlusPage() = withActivity { activity ->
        val controller = controllerWith(activity, "Home", "Me")
        assertFalse("no plus page: false", controller.cyl_isPlusViewControllerAdded(controller.viewControllers))
        assertFalse(controller.cyl_isPlusViewControllerAdded(null))
    }

    object PlusWithPage : CYLPlusButtonSubclassing {
        val page = CYLTestPage()
        override fun plusButton(context: android.content.Context) = CYLPlusButton(context)
        override fun indexOfPlusButtonInTabBar() = 1
        override fun plusChildViewController() = page
        override fun tabBarContext() = "plus-added-test"
    }

    @Test
    fun plusViewControllerAddedIsTrueWhenThePlusPageIsInTheList() = withActivity { activity ->
        CYLPlusButton.registerPlusButton(PlusWithPage)
        try {
            val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("Home", "Me"), CYLEnums.CYLTabBarStyleType.Default, "plus-added-test")
            assertTrue(controller.cyl_isPlusViewControllerAdded(listOf(CYLTestPage(), PlusWithPage.page)))
            assertFalse(controller.cyl_isPlusViewControllerAdded(controller.viewControllers))
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext("plus-added-test")
        }
    }
}
