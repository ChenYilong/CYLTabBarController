package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.graphics.drawable.BitmapDrawable
import androidx.fragment.app.Fragment
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] Which tab icons are tinted, and with what: a plain `SRC_IN` filter, so the icon keeps its alpha as an iOS template image does
 *      (`CYLTabIconTintPixelTest` reads the pixels); the original mode stays untinted.
 * [CN] 哪些 Tab 图标会着色、用什么着色：普通的 `SRC_IN` 滤镜，图标保留自身 alpha，与 iOS 模板图片一致（像素由 `CYLTabIconTintPixelTest`
 *      读取）；original 模式仍不着色。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabIconTintTest {
    class Page : Fragment()

    private val selectedTint = 0xFFFF9500.toInt()
    private val unselectedTint = 0xFF34C759.toInt()

    private fun asset(alpha: Int) = BitmapDrawable(Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.argb(alpha, 40, 40, 40)) })

    private fun controller(activity: androidx.fragment.app.FragmentActivity, alpha: Int, extra: Map<String, Any?>): CYLTabBarController {
        val tabs = listOf("A", "B").map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to asset(alpha)) + extra }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.FlatDesign, null)
        activity.setContentView(controller.view)
        idle()
        controller.tabBar.selectedTintColor = selectedTint
        controller.tabBar.unselectedTintColor = unselectedTint
        idle()
        return controller
    }

    private fun tint(color: Int) = PorterDuffColorFilter(color, PorterDuff.Mode.SRC_IN)

    @Test
    fun aTranslucentTemplateIconKeepsItsAlphaUnderTheBarTints() = withActivity { activity ->
        val controller = controller(activity, 158, mapOf(CYLConstants.CYLTabBarItemIconRenderingMode to "template"))
        val buttons = controller.tabBar.tabBarButtonArray
        assertEquals(tint(selectedTint), buttons[0].iconView.colorFilter)
        assertEquals(tint(unselectedTint), buttons[1].iconView.colorFilter)
        buttons[1].performClick()
        idle()
        assertEquals(tint(selectedTint), buttons[1].iconView.colorFilter)
        assertEquals(tint(unselectedTint), buttons[0].iconView.colorFilter)
    }

    @Test
    fun aTranslucentIconWithAnExplicitIconColorKeepsItsAlpha() = withActivity { activity ->
        val controller = controller(activity, 153, mapOf(CYLConstants.CYLTabBarItemIconRenderingMode to "template", CYLConstants.CYLTabBarItemSelectedIconColor to "#FF3B30"))
        assertEquals(tint(0xFFFF3B30.toInt()), controller.tabBar.tabBarButtonArray[0].iconView.colorFilter)
        val unset = controller(activity, 153, mapOf(CYLConstants.CYLTabBarItemSelectedIconColor to "#FF3B30"))
        assertEquals(tint(0xFFFF3B30.toInt()), unset.tabBar.tabBarButtonArray[0].iconView.colorFilter)
        // [EN] Owner decision D2 (2026-11-27): in FlatDesign the unset mode tints an unselected icon without an icon color with `unselectedTintColor`. [CN] 负责人决定 D2：扁平样式下未设置模式时，没有图标颜色的未选中图标以 `unselectedTintColor` 着色。
        assertEquals(tint(unselectedTint), unset.tabBar.tabBarButtonArray[1].iconView.colorFilter)
    }

    @Test
    fun flatUnsetModeTintsOnlyTheUnselectedIconWithoutAColor() = withActivity { activity ->
        val unset = controller(activity, 255, emptyMap())
        val buttons = unset.tabBar.tabBarButtonArray
        assertNull("the selected icon keeps its own colors", buttons[0].iconView.colorFilter)
        assertEquals(PorterDuffColorFilter(unselectedTint, PorterDuff.Mode.SRC_IN), buttons[1].iconView.colorFilter)
        buttons[1].performClick()
        idle()
        assertNull(buttons[1].iconView.colorFilter)
        assertEquals(PorterDuffColorFilter(unselectedTint, PorterDuff.Mode.SRC_IN), buttons[0].iconView.colorFilter)
        val iconColor = controller(activity, 255, mapOf(CYLConstants.CYLTabBarItemIconColor to "#007AFF"))
        assertEquals("an icon color wins", PorterDuffColorFilter(0xFF007AFF.toInt(), PorterDuff.Mode.SRC_IN), iconColor.tabBar.tabBarButtonArray[1].iconView.colorFilter)
    }

    @Test
    fun anOpaqueAssetTakesTheTintAndOriginalStaysUntinted() = withActivity { activity ->
        val opaque = controller(activity, 255, mapOf(CYLConstants.CYLTabBarItemIconRenderingMode to "template"))
        assertEquals(PorterDuffColorFilter(selectedTint, PorterDuff.Mode.SRC_IN), opaque.tabBar.tabBarButtonArray[0].iconView.colorFilter)
        assertEquals(PorterDuffColorFilter(unselectedTint, PorterDuff.Mode.SRC_IN), opaque.tabBar.tabBarButtonArray[1].iconView.colorFilter)
        val original = controller(activity, 158, mapOf(CYLConstants.CYLTabBarItemIconRenderingMode to "original"))
        original.tabBar.tabBarButtonArray.forEach { assertNull(it.iconView.colorFilter) }
    }

    /**
     * [EN] The "More" button's own glyph takes the bar's tints: selected while its list shows, unselected otherwise (it stayed black before).
     * [CN] 「更多」按钮自带的图标使用 TabBar 的着色：其列表显示时为选中色，否则为未选中色（以前一直是黑色）。
     */
    @Test
    fun theMoreIconTakesTheBarTints() = withActivity { activity ->
        val titles = listOf("A", "B", "C", "D", "E", "F", "G")
        val tabs = titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to asset(255)) }
        val controller = CYLTabBarController(activity, titles.map { Page() }, tabs, CYLEnums.CYLTabBarStyleType.FlatDesign, null)
        activity.setContentView(controller.view)
        idle()
        controller.tabBar.selectedTintColor = selectedTint
        controller.tabBar.unselectedTintColor = unselectedTint
        idle()
        val more = controller.tabBar.cyl_moreButton!!
        assertEquals("unselected More", tint(unselectedTint), more.iconView.colorFilter)
        more.performClick()
        idle()
        assertTrue(controller.cyl_isMoreSelected)
        assertEquals("selected More", tint(selectedTint), more.iconView.colorFilter)
    }
}
