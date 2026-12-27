package com.cyl.animateditem

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.view.ViewGroup
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] The pressed look as on iOS (`CYLAnimatedItemView.swift`): the highlighted colour replaces the background while pressed,
 *      on glass as its tint at 0.75 of the colour's alpha; a countdown item dims its icon and title to 0.5.
 * [CN] 与 iOS 一致的按下外观：按下时按下颜色替换背景，玻璃上以颜色透明度的 0.75 着色；倒计时条目的图标与标题变为 0.5 透明度。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)  // the draw matrix and pixels are empty in legacy mode
class CYLAnimatedItemPressLookTest {

    @After
    fun reset() {
        CYLLiquidGlass.activeOverride = null
    }

    private fun attached(setUp: CYLAnimatedItemView.() -> Unit): CYLAnimatedItemView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val item = CYLAnimatedItemView(activity).apply(setUp)
        activity.addContentView(item, ViewGroup.LayoutParams(100, 40))
        item.layout(0, 0, 100, 40)
        return item
    }

    private fun pixel(item: CYLAnimatedItemView): Int {
        val bitmap = Bitmap.createBitmap(100, 40, Bitmap.Config.ARGB_8888)
        item.draw(Canvas(bitmap))
        return bitmap.getPixel(50, 20)
    }

    private fun glassTint(item: CYLAnimatedItemView): Int =
        (0 until item.childCount).map { item.getChildAt(it) }.filterIsInstance<CYLLiquidGlassView>().single().glassTintColor!!

    @Test
    fun onGlassTheHighlightedColourReplacesTheTint() {
        CYLLiquidGlass.activeOverride = true
        val item = attached {
            itemBackgroundStyle = CYLAnimatedItemBackgroundStyle.LiquidGlass
            itemBackgroundColor = Color.BLUE
            itemHighlightedBackgroundColor = Color.RED
        }
        val resting = Color.argb(191, 0, 0, 255)
        assertEquals(resting, glassTint(item))
        item.isPressed = true
        assertEquals(Color.argb(191, 255, 0, 0), glassTint(item))
        item.isPressed = false
        assertEquals(resting, glassTint(item))
        item.itemHighlightedBackgroundColor = 0x80FF0000.toInt()
        item.isPressed = true
        assertEquals("0.75 of a translucent colour keeps its own alpha", Color.argb(96, 255, 0, 0), glassTint(item))
    }

    @Test
    fun onFlatTheHighlightedColourReplacesTheFill() {
        val translucentRed = 0x80FF0000.toInt()
        val item = attached {
            itemBackgroundColor = Color.BLUE
            itemHighlightedBackgroundColor = translucentRed
        }
        assertEquals(Color.BLUE, pixel(item))
        item.isPressed = true
        assertEquals("over nothing, not over the resting blue", 0x80, Color.alpha(pixel(item)))
        assertEquals(0, Color.blue(pixel(item)))
        item.isPressed = false
        assertEquals(Color.BLUE, pixel(item))
    }

    @Test
    fun aPressedCountdownItemDimsItsIconAndTitle() {
        val item = attached { itemStyle = CYLAnimatedItemStyle.Countdown }
        item.isPressed = true
        assertEquals(0.5f, item.titleView.alpha, 0f)
        assertEquals(0.5f, item.iconView.alpha, 0f)
        item.isPressed = false
        assertEquals(1f, item.titleView.alpha, 0f)
        assertEquals(1f, item.iconView.alpha, 0f)
    }

    @Test
    @Config(sdk = [34], qualifiers = "night")
    fun onDarkGlassTheTitleContrastFollowsTheHighlightedColour() {
        CYLLiquidGlass.activeOverride = true
        val grey = 0xFF3C3C43.toInt()
        val bright = 0xFFFFE066.toInt()
        val item = attached {
            title = "Title"
            titleColor = grey
            itemBackgroundStyle = CYLAnimatedItemBackgroundStyle.LiquidGlass
            itemHighlightedBackgroundColor = bright
        }
        val resting = item.titleView.currentTextColor
        assertEquals(CYLAnimatedItemContrast.adjustedTitle(grey, null, null), resting)
        item.isPressed = true
        assertEquals(CYLAnimatedItemContrast.adjustedTitle(grey, bright, null), item.titleView.currentTextColor)
        assertNotEquals(resting, item.titleView.currentTextColor)
        item.isPressed = false
        assertEquals(resting, item.titleView.currentTextColor)
    }

    @Test
    fun aPressedNormalItemIsNotDimmed() {
        val item = attached {}
        item.isPressed = true
        assertEquals(1f, item.titleView.alpha, 0f)
    }
}
