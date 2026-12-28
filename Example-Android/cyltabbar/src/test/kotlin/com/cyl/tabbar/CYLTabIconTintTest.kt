package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.graphics.drawable.BitmapDrawable
import androidx.fragment.app.Fragment
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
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
        // [EN] Item 58 (2026-12-27): a drawable object is original in FlatDesign in the unset mode (this reverses D2). [CN] 第 58 项：扁平样式下未设置模式时 drawable 对象保持原图（推翻 D2）。
        unset.tabBar.tabBarButtonArray.forEach { assertNull(it.iconView.colorFilter) }
    }

    @Test
    fun flatUnsetModeLeavesADrawableObjectOriginal() = withActivity { activity ->
        val unset = controller(activity, 255, emptyMap())
        unset.tabBar.tabBarButtonArray.forEach { assertNull(it.iconView.colorFilter) }
        val iconColor = controller(activity, 255, mapOf(CYLConstants.CYLTabBarItemIconColor to "#007AFF"))
        iconColor.tabBar.tabBarButtonArray.forEach { assertNull(it.iconView.colorFilter) }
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
     * [EN] A light / dark pair of two named images stays original, as each of them does (iOS loads names `alwaysOriginal`); a drawable
     *      object alone is still a template on Default and Liquid Glass; a pair with an object follows the part shown (here the named one).
     * [CN] 两张具名图片组成的浅色 / 深色组合与单张一样保持原图（iOS 按 `alwaysOriginal` 加载名称图片）；单独的 drawable 对象在 Default 与液态玻璃
     *      样式仍为模板；含对象的组合按显示的那一张判定（此处为具名图片）。
     */
    @Test
    fun aPairOfNamedImagesStaysOriginalAndAnObjectIsStillTinted() = withActivity { activity ->
        val resolver = CYLTabBarConfiguration.imageResolver
        CYLTabBarConfiguration.imageResolver = CYLTabBarConfiguration.CYLTabBarImageResolver { _, _ -> asset(255) }
        try {
            for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
                val named = { name: String -> CYLTabBarConfiguration.drawable(activity, name)!! }
                val images = listOf(
                    CYLImages.cyl_imageWithLightImage(activity, named("light"), named("dark"))!!,
                    asset(255),
                    CYLImages.cyl_imageWithLightImage(activity, named("light"), asset(255))!!)
                val tabs = images.map { mapOf(CYLConstants.CYLTabBarItemTitle to "T", CYLConstants.CYLTabBarItemImage to it) }
                val controller = CYLTabBarController(activity, images.map { Page() }, tabs, style, null)
                activity.setContentView(controller.view)
                idle()
                val buttons = controller.tabBar.tabBarButtonArray
                assertNull("$style: two named images stay original", buttons[0].iconView.colorFilter)
                assertNotNull("$style: a drawable object is tinted", buttons[1].iconView.colorFilter)
                assertNull("$style: a named part shown from a pair with an object stays original", buttons[2].iconView.colorFilter)
            }
        } finally {
            CYLTabBarConfiguration.imageResolver = resolver
        }
    }

    /**
     * [EN] In night mode the dark part is the one shown, so it alone decides: a named dark part stays original, a dark object is tinted.
     * [CN] 深色模式显示深色那一张，只由它决定：深色为具名图片时保持原图，深色为对象时着色。
     */
    @Test
    fun inNightModeTheDarkPartOfAPairDecides() = withActivity("night") { activity ->
        val resolver = CYLTabBarConfiguration.imageResolver
        CYLTabBarConfiguration.imageResolver = CYLTabBarConfiguration.CYLTabBarImageResolver { _, _ -> asset(255) }
        try {
            for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
                val named = { name: String -> CYLTabBarConfiguration.drawable(activity, name)!! }
                val images = listOf(
                    CYLImages.cyl_imageWithLightImage(activity, asset(255), named("dark"))!!,
                    CYLImages.cyl_imageWithLightImage(activity, named("light"), asset(255))!!)
                val tabs = images.map { mapOf(CYLConstants.CYLTabBarItemTitle to "T", CYLConstants.CYLTabBarItemImage to it) }
                val controller = CYLTabBarController(activity, images.map { Page() }, tabs, style, null)
                activity.setContentView(controller.view)
                idle()
                val buttons = controller.tabBar.tabBarButtonArray
                assertNull("$style: a named dark part stays original", buttons[0].iconView.colorFilter)
                assertNotNull("$style: a dark object is tinted", buttons[1].iconView.colorFilter)
            }
        } finally {
            CYLTabBarConfiguration.imageResolver = resolver
        }
    }

    /**
     * [EN] Two names given to `cyl_imageWithImageInfo` (library drawables) make a pair that stays original on Default and Liquid Glass.
     * [CN] 传给 `cyl_imageWithImageInfo` 的两个名称（库内 drawable）组成的组合在 Default 与液态玻璃样式保持原图。
     */
    @Test
    fun twoNamesGivenToImageWithImageInfoStayOriginal() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            val pair = CYLImages.cyl_imageWithImageInfo(activity, "cyl_tab_more", "cyl_badge_sample_icon")
            assertNotNull("both names resolve", pair as? CYLDynamicDrawable)
            val tabs = listOf("A", "B").map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to pair!!) }
            val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
            activity.setContentView(controller.view)
            idle()
            controller.tabBar.tabBarButtonArray.forEach { assertNull("$style: a pair of names stays original", it.iconView.colorFilter) }
        }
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
