package com.cyl.tabbar

import android.graphics.drawable.ColorDrawable
import android.os.Looper
import android.view.View
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * [EN] The tab bar styles (`CYLTabBarStyle.kt`): FlatDesign, translated from iOS `CYLFlatDesignTabBar`, and Liquid Glass,
 *      after Kyant's `LiquidBottomTabs`: where the bar and its items go, the pages under a floating bar, the flat button
 *      layout, appearances, the glass bubble's slots, and switching styles at runtime.
 * [CN] TabBar 样式（`CYLTabBarStyle.kt`）：由 iOS `CYLFlatDesignTabBar` 翻译的扁平样式，以及参考 Kyant `LiquidBottomTabs` 的液态玻璃：TabBar
 *      与各 Item 的位置、浮动 TabBar 下方的页面、扁平按钮布局、外观、玻璃气泡的 slot，以及运行时切换样式。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarStyleTest {

    class Page : Fragment()

    private val statusBar = 63
    private val navigationBar = 48

    /** [EN] Shows a controller in `style` with a status bar and a navigation bar, laid out on a 1080 × 2400 screen. [CN] 以 `style` 显示控制器，带状态栏与导航栏，在 1080 × 2400 的屏幕上布局。 */
    private fun show(activity: FragmentActivity, style: CYLEnums.CYLTabBarStyleType, vararg titles: String = arrayOf("Home", "Message", "Me")): CYLTabBarController {
        val controller = CYLTabBarController(activity, titles.map { Page() }, attributes(*titles), style, null)
        activity.setContentView(controller.view)
        idle()
        val insets = WindowInsetsCompat.Builder()
            .setInsets(WindowInsetsCompat.Type.statusBars(), Insets.of(0, statusBar, 0, 0))
            .setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, navigationBar))
            .build()
        ViewCompat.dispatchApplyWindowInsets(controller.view, insets)
        layout(controller)
        return controller
    }

    private fun layout(controller: CYLTabBarController) {
        controller.view.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2400, View.MeasureSpec.EXACTLY))
        controller.view.layout(0, 0, 1080, 2400)
    }

    private fun dp(activity: FragmentActivity, value: Float) = (value * activity.resources.displayMetrics.density).toInt()

    @Test
    fun flatDesignFloatsOverThePagesWithItsItemsAboveTheNavigationBar() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign)
        val itemsHeight = dp(activity, controller.tabBarHeight)
        assertTrue(controller.tabBar.styleRenderer is CYLFlatDesignTabBarStyle)
        assertEquals("the pages reach the bottom, under the bar", 2400 - statusBar, controller.pagesContainer.height)
        assertEquals(2400, controller.tabBar.bottom)
        assertEquals(itemsHeight + navigationBar, controller.tabBar.height)
        for (button in controller.tabBar.tabBarButtonArray) {
            assertEquals(0, button.top)
            assertEquals(itemsHeight, button.height)
        }
        assertNull("the blur is drawn by the style, not a background drawable", controller.tabBar.background)
        assertEquals("iOS FlatDesign: blue when selected", 0xFF007AFF.toInt(), controller.tabBar.tintColor)
        assertEquals("gray otherwise", 0xFF8E8E93.toInt(), controller.tabBar.unselectedTintColor)
    }

    @Test
    fun flatDesignButtonPutsItsTitleTwoDpAboveTheBottom() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign)
        val button = controller.tabBar.tabBarButtonArray[0]
        assertEquals((button.height - dp(activity, 2f)).toFloat(), button.titleLabel.bottom.toFloat(), 1f)
        assertTrue("the icon sits above the title", button.iconView.bottom <= button.titleLabel.top)
    }

    @Test
    fun flatDesignCentersStackedItemsAndTheSelectedItemsAppearanceWins() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign)
        val bar = CYLTabBarAppearance(backgroundColor = 0xFF112233.toInt(), stackedItemPositioningCentered = true, stackedItemWidth = 60f, stackedItemSpacing = 10f)
        controller.tabBar.standardAppearance = bar
        layout(controller)
        val buttons = controller.tabBar.tabBarButtonArray
        val width = dp(activity, 60f)
        val total = 3 * width + 2 * dp(activity, 10f)
        assertEquals(width.toFloat(), buttons[0].width.toFloat(), 1f)
        assertEquals("centered", (1080 - total) / 2f, buttons[0].left.toFloat(), 2f)
        assertSame(bar, controller.tabBar.cyl_effectiveAppearance())
        val own = CYLTabBarAppearance(backgroundColor = 0xFF445566.toInt())
        controller.tabBarItems[1].standardAppearance = own
        controller.selectedIndex = 1
        assertSame("the selected item's own appearance styles the bar", own, controller.tabBar.cyl_effectiveAppearance())
    }

    @Test
    fun liquidGlassDockFloatsAboveTheNavigationBar() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        val dock = dp(activity, CYLLiquidGlassTabBarStyle.PANEL_HEIGHT)
        val padding = dp(activity, CYLLiquidGlassTabBarStyle.PANEL_PADDING)
        val side = dp(activity, CYLLiquidGlassTabBarStyle.SIDE_MARGIN)
        assertTrue(controller.tabBar.styleRenderer is CYLLiquidGlassTabBarStyle)
        assertEquals("the dock and the navigation bar below it", dock + navigationBar, controller.tabBar.height)
        val frame = controller.tabBar.cyl_itemsFrame
        assertEquals(side + padding, frame.left)
        assertEquals(1080 - side - padding, frame.right)
        assertEquals("the items fill the dock inside its padding", dock - 2 * padding, frame.height())
        val button = controller.tabBar.tabBarButtonArray[0]
        assertEquals(padding, button.top)
        assertTrue("above the navigation bar", controller.tabBar.top + button.bottom <= 2400 - navigationBar)
        assertEquals("the LiquidBottomTabs accent", 0xFF0088FF.toInt(), controller.tabBar.tintColor)
    }

    @Test
    fun liquidGlassBubbleSnapsToTabSlotsAndSkipsAPlusButtonWithoutAPage() = withActivity { activity ->
        CYLPlusButton.registerPlusButton(object : CYLPlusButtonSubclassing {
            override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply { minimumWidth = 100; minimumHeight = 100 }
            override fun indexOfPlusButtonInTabBar() = 1
            override fun tabBarContext() = "glass-plus"
        })
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), attributes("Home", "Me"), CYLEnums.CYLTabBarStyleType.LiquidGlass, "glass-plus")
        activity.setContentView(controller.view)
        idle()
        layout(controller)
        val bar = controller.tabBar
        assertEquals(3, bar.cyl_slotCount())
        assertEquals(0, bar.cyl_selectedSlot())
        assertEquals("a drag that ends on the plus button goes to a tab", 2, bar.cyl_nearestTabSlot(1.4f))
        bar.cyl_selectSlot(2)
        idle()
        assertEquals("slot 2 is the tab after the plus button", 1, controller.selectedIndex)
        assertEquals(2, bar.cyl_selectedSlot())
        CYLPlusButton.removePlusButtonForTabBarContext("glass-plus")
    }

    @Test
    fun aFloatingBarGivesItsHeightToThePagesAsTheirBottomInset() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        var pagesBottom = -1
        ViewCompat.setOnApplyWindowInsetsListener(controller.pagesContainer) { _, insets ->
            pagesBottom = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
            insets
        }
        val insets = WindowInsetsCompat.Builder().setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, navigationBar)).build()
        ViewCompat.dispatchApplyWindowInsets(controller.view, insets)
        assertEquals(controller.cyl_overlayTabBarHeight(), pagesBottom)
        assertTrue(pagesBottom > navigationBar)
    }

    @Test
    fun theStyleCanChangeAtRuntime() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.Default)
        assertSame(CYLClassicTabBarStyle, controller.tabBar.styleRenderer)
        assertEquals(0xFFF9F9F9.toInt(), (controller.tabBar.background as ColorDrawable).color)
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        layout(controller)
        assertTrue(controller.tabBar.styleRenderer is CYLLiquidGlassTabBarStyle)
        assertNull(controller.tabBar.background)
        controller.cyl_tabBarBackgroundColor = 0x80FF0000.toInt()
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.Default
        layout(controller)
        assertEquals("back to the classic bar, with the app's background color", 0x80FF0000.toInt(), (controller.tabBar.background as ColorDrawable).color)
        assertEquals("below the pages again", controller.pagesContainer.bottom, controller.tabBar.top)
    }

    /** [EN] The Liquid Glass surface tint: 0.4 by default (`LiquidBottomTabs`), kept between 0 and 1. [CN] 液态玻璃表面着色：默认 0.4（`LiquidBottomTabs`），限制在 0 到 1 之间。 */
    @Test
    fun theLiquidGlassSurfaceTintCanBeCustomized() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.LiquidGlass)
        val bar = controller.tabBar
        assertEquals(0.4f, bar.cyl_liquidGlassSurfaceOpacity, 0f)
        assertNull(bar.cyl_liquidGlassSurfaceColor)
        bar.cyl_liquidGlassSurfaceOpacity = 2f
        assertEquals(1f, bar.cyl_liquidGlassSurfaceOpacity, 0f)
        bar.cyl_liquidGlassSurfaceOpacity = -1f
        assertEquals(0f, bar.cyl_liquidGlassSurfaceOpacity, 0f)
        bar.cyl_liquidGlassSurfaceColor = 0xFF336699.toInt()
        assertEquals(0xFF336699.toInt(), bar.cyl_liquidGlassSurfaceColor)
    }

    /**
     * [EN] FlatDesign with the default height, as the system's navigation bar on the API 37 emulator (64 dp above the bottom safe area): the title
     *      stays 2 dp above the safe area (the iOS rule), the icon is close to it, and neither depends on how large the safe area is.
     * [CN] 默认高度的扁平样式与 API 37 模拟器的系统导航栏一致（底部安全区之上 64 dp）：标题位于安全区上方 2 dp（iOS 规则），图标紧邻标题，两者都与安全区大小无关。
     */
    @Test
    fun flatDesignKeepsTheIconCloseToTheTitleAboveAnySafeArea() = withActivity { activity ->
        val gaps = listOf(24f, 48f).map { inset ->
            val bottom = dp(activity, inset)
            val items = listOf("Home", "Me").map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to android.R.drawable.ic_menu_view) }
            val controller = CYLTabBarController(activity, listOf(Page(), Page()), items, CYLEnums.CYLTabBarStyleType.FlatDesign, null)
            activity.setContentView(controller.view)
            idle()
            ViewCompat.dispatchApplyWindowInsets(controller.view, WindowInsetsCompat.Builder()
                .setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, bottom)).build())
            layout(controller)
            assertEquals(64f, controller.tabBarHeight, 0f)
            assertEquals(dp(activity, 64f) + bottom, controller.tabBar.height)
            val button = controller.tabBar.tabBarButtonArray.first()
            assertEquals(dp(activity, 64f), button.height)
            assertEquals("the title, 2 dp above the safe area", button.height - dp(activity, 2f), button.titleLabel.bottom)
            val gap = button.titleLabel.top - button.cylBadgeIconView.bottom
            assertTrue("icon to title: $gap px", gap >= 0 && gap <= dp(activity, 12f))
            gap
        }
        assertEquals("the safe area does not move the icon against the title", gaps[0], gaps[1])
    }

    /** [EN] A cover stays on its tab when the buttons are rebuilt (a skin, new attributes), as iOS puts it back: the app does nothing. [CN] 按钮重建（换肤、更新属性）后封面仍在原 Tab 上，与 iOS 一样由库放回，App 无需处理。 */
    @Test
    fun aCoverStaysOnItsTabWhenTheButtonsAreRebuilt() = withActivity { activity ->
        val controller = show(activity, CYLEnums.CYLTabBarStyleType.FlatDesign)
        val cover = View(activity)
        val old = controller.tabBar.tabBarButtonArray[0]
        old.cyl_coverView = cover
        controller.tabBar.cyl_reloadTabButtons()
        val button = controller.tabBar.tabBarButtonArray[0]
        assertTrue("rebuilt", button !== old)
        assertSame(cover, button.cyl_coverView)
        assertSame(button, cover.parent)
        assertNull(controller.tabBar.tabBarButtonArray[1].cyl_coverView)
        button.cyl_coverView = null
        controller.tabBar.cyl_reloadTabButtons()
        assertNull("a removed cover stays removed", controller.tabBar.tabBarButtonArray[0].cyl_coverView)
    }
}
