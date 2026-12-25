package com.cyl.tabbar

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.StateListDrawable
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The look of a selected plus button with a page, on every style, Liquid Glass included: the selected image and the selected
 *      title color, as on HarmonyOS. Only the iOS Liquid Glass style keeps the normal image (docs/PlusButton.md).
 * [CN] 带页面的 PlusButton 选中时的外观，适用于所有样式（包括液态玻璃）：显示选中图片与选中标题颜色，与鸿蒙相同。只有 iOS 液态玻璃样式保留
 *      普通图片（docs/PlusButton.md）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPlusButtonSelectedLookTest : CYLRobolectricTestCase() {

    private class Provider(private val aligns: Boolean, private val selectedTitleColor: Int?) : CYLPlusButtonSubclassing {
        val normal: Drawable = ColorDrawable(Color.GRAY)
        val selected: Drawable = ColorDrawable(Color.YELLOW)
        private val page = CYLTestPage()
        override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply {
            setImageDrawable(normal)
            setSelectedImageDrawable(selected)
            setTitle("Plus", null, selectedTitleColor)
        }
        override fun plusChildViewController() = page
        override fun alignsTitleWithTabBarItemTitles() = aligns
        override fun tabBarContext() = CONTEXT
    }

    private fun withPlus(
        style: CYLEnums.CYLTabBarStyleType, aligns: Boolean = false, selectedTitleColor: Int? = null,
        block: (CYLTabBarController, CYLPlusButton, Provider) -> Unit,
    ) = withActivity { activity: FragmentActivity ->
        val provider = Provider(aligns, selectedTitleColor)
        CYLPlusButton.registerPlusButton(provider)
        try {
            val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("Home", "Me"), style, CONTEXT)
            activity.setContentView(controller.view)
            idle()
            block(controller, controller.tabBar.plusButton!!, provider)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(CONTEXT)
        }
    }

    private fun select(plus: CYLPlusButton) {
        plus.performClick()
        idle()
    }

    private fun selectTab(controller: CYLTabBarController) {
        controller.tabBar.tabBarButtonArray[0].performClick()
        idle()
    }

    @Test
    fun everyStyleShowsTheSelectedImageOfASelectedPlusButton() {
        for (style in CYLEnums.CYLTabBarStyleType.values()) withPlus(style) { controller, plus, provider ->
            assertSame("$style, before", provider.normal, plus.currentImage)
            select(plus)
            assertSame("$style, selected", provider.selected, plus.currentImage)
            selectTab(controller)
            assertSame("$style, back on a tab", provider.normal, plus.currentImage)
        }
    }

    @Test
    fun removingTheSelectedImageWhileSelectedShowsTheNormalOne() = withPlus(CYLEnums.CYLTabBarStyleType.Default) { _, plus, provider ->
        select(plus)
        plus.setSelectedImageDrawable(null)
        assertSame(provider.normal, plus.currentImage)
        controllerRefresh(plus)
        assertSame(provider.normal, plus.currentImage)
    }

    @Test
    fun aStyleSwitchedWhileSelectedKeepsTheSelectedImage() = withPlus(CYLEnums.CYLTabBarStyleType.Default) { controller, plus, provider ->
        select(plus)
        controller.tabBarStyleType = CYLEnums.CYLTabBarStyleType.LiquidGlass
        idle()
        assertSame(provider.selected, controller.tabBar.plusButton!!.currentImage)
    }

    @Test
    fun imagesUpdatedWhileSelectedStayTheSelectedOnesAfterARefresh() = withPlus(CYLEnums.CYLTabBarStyleType.LiquidGlass) { _, plus, _ ->
        select(plus)
        val normal = ColorDrawable(Color.RED)
        val selected = ColorDrawable(Color.GREEN)
        // [EN] The path a theme takes for the images, then the refresh a theme color causes. [CN] 主题设置图片走的路径，之后是主题颜色引起的刷新。
        plus.cyl_updateTitle(null, normal, selected)
        controllerRefresh(plus)
        assertSame(selected, plus.currentImage)
    }

    @Test
    fun aStateListImageWithoutASelectedImageShowsItsSelectedState() {
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            withPlus(style) { controller, plus, _ ->
                fun stateList(normal: Drawable, selected: Drawable) = StateListDrawable().apply {
                    addState(intArrayOf(android.R.attr.state_selected), selected)
                    addState(intArrayOf(), normal)
                }
                fun shown() = (plus.currentImage as StateListDrawable).current
                val normal = ColorDrawable(Color.BLUE)
                val selected = ColorDrawable(Color.CYAN)
                plus.setSelectedImageDrawable(null)
                plus.setImageDrawable(stateList(normal, selected))
                assertSame("$style, before", normal, shown())
                select(plus)
                assertSame("$style, selected", selected, shown())
                // [EN] Images set later, as by a theme, while selected. [CN] 选中时（如主题）之后设置的图片。
                val laterNormal = ColorDrawable(Color.RED)
                val laterSelected = ColorDrawable(Color.GREEN)
                plus.cyl_updateTitle(null, stateList(laterNormal, laterSelected), null)
                controllerRefresh(plus)
                assertSame("$style, updated", laterSelected, shown())
                selectTab(controller)
                assertSame("$style, back on a tab", laterNormal, shown())
            }
        }
    }

    @Test
    fun aFreeTitleWithoutItsOwnSelectedColorTakesTheTint() {
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            withPlus(style) { controller, plus, _ ->
                select(plus)
                assertEquals("$style", controller.tabBar.selectedTintColor, plus.titleLabel.currentTextColor)
                controller.cyl_tabBarItemSelectedTitleColor = Color.MAGENTA
                assertEquals("$style, themed", Color.MAGENTA, plus.titleLabel.currentTextColor)
                selectTab(controller)
                assertEquals("$style, back on a tab", controller.tabBar.unselectedTintColor, plus.titleLabel.currentTextColor)
            }
        }
    }

    @Test
    fun anAlignedTitleTakesItsOwnSelectedColorBeforeTheTabs() =
        withPlus(CYLEnums.CYLTabBarStyleType.Default, aligns = true, selectedTitleColor = Color.RED) { controller, plus, _ ->
            controller.cyl_tabBarItemSelectedTitleColor = Color.MAGENTA
            select(plus)
            assertEquals(Color.RED, plus.titleLabel.currentTextColor)
        }

    @Test
    fun aConfiguredTitleColorWithoutASelectedOneGivesWayToTheTint() = withActivity { activity ->
        val context = "selected-look-configured"
        CYLPlusButton.cyl_registerPlusButtonWithAttributes(activity, mapOf(CYLConstants.CYLTabBarItemTitle to "Plus",
            CYLConstants.CYLTabBarItemImage to ColorDrawable(Color.GRAY), CYLConstants.CYLTabBarItemTitleColor to "#FFFFFF"), null, context)
        try {
            val plus = CYLPlusButton.plusButtonForTabBarContext(context, activity) as CYLConfigurationPlusButton
            assertEquals(Color.WHITE, plus.cyl_titleDrawColor)
            plus.isSelected = true
            assertEquals(null, plus.cyl_titleDrawColor)
            assertEquals(0, (plus.titleLabel.text as android.text.Spanned)
                .getSpans(0, plus.titleLabel.text.length, android.text.style.ForegroundColorSpan::class.java).size)
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    private fun controllerRefresh(plus: CYLPlusButton) {
        (plus.parent as CYLTabBar).refreshSelection()
        idle()
    }

    private companion object {
        const val CONTEXT = "selected-look"
    }
}
