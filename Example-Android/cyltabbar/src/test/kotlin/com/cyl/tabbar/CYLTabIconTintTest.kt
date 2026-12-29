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
     * [EN] A tab given `name` and a tab given the helper's image of the same name, loaded in both orders, day and night: each keeps its
     *      own source rule (named images stay original; drawable objects are tinted on Default and Liquid Glass), and "original" keeps both.
     * [CN] 一个 Tab 给名称、另一个给辅助方法取到的同名图片，两种加载顺序、深浅色：各自遵循来源规则（具名图片保持原图；drawable 对象在 Default 与液态玻璃样式着色），
     *      "original" 模式下两者都是原图。
     */
    private fun assertHelperImageTinting(expectAutomaticTint: Boolean = true, helper: (androidx.fragment.app.FragmentActivity) -> android.graphics.drawable.Drawable?) {
        val styles = listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign)
        for (night in listOf("notnight", "night")) for (style in styles) for (helperFirst in listOf(true, false)) for (mode in listOf("automatic", "original")) {
            withActivity("+$night") { activity ->
                val early = if (helperFirst) helper(activity) else null
                val name = CYLTabBarConfiguration.drawable(activity, "cyl_tab_more")!!
                val images = listOf<Any>((early ?: helper(activity))!!, name)
                val tabs = images.map { mapOf(CYLConstants.CYLTabBarItemTitle to "T", CYLConstants.CYLTabBarItemImage to it,
                    CYLConstants.CYLTabBarItemIconRenderingMode to mode) }
                val controller = CYLTabBarController(activity, images.map { Page() }, tabs, style, null)
                activity.setContentView(controller.view)
                idle()
                val buttons = controller.tabBar.tabBarButtonArray
                val label = "$night $style helperFirst=$helperFirst $mode"
                if (mode == "original" || style == CYLEnums.CYLTabBarStyleType.FlatDesign || !expectAutomaticTint) assertNull(label, buttons[0].iconView.colorFilter)
                else assertNotNull(label, buttons[0].iconView.colorFilter)
                assertNull("$label: the name", buttons[1].iconView.colorFilter)
            }
        }
    }

    @Test
    fun oneNameGivenToLightOrDarkModeImageFollowsTheDrawableRule() =
        assertHelperImageTinting { CYLImages.cyl_lightOrDarkModeImageWithOwner(android.view.View(it), "cyl_tab_more", null) }

    @Test
    fun twoNamesGivenToLightOrDarkModeImageStayOriginal() =
        assertHelperImageTinting(expectAutomaticTint = false) { CYLImages.cyl_lightOrDarkModeImageWithOwner(android.view.View(it), "cyl_tab_more", "cyl_badge_sample_icon") }

    @Test
    fun anAssetImageNameFollowsTheDrawableRule() = assertHelperImageTinting { CYLImages.cyl_assetImageName(it, "cyl_tab_more", null) }

    @Test
    fun aPlainNameGivenToAThemesImageForNameFollowsTheDrawableRule() = assertHelperImageTinting {
        CYLTabBarConfigurationTheme("t", mapOf("icon" to "cyl_tab_more"), emptyMap()).imageForName(it, "icon")
    }

    /** [EN] A resolver that hands out one instance per name: the tab's name is listed, `imageForName`'s copy is not. [CN] 解析器对同一名称返回同一实例时：Tab 的名称被记录，`imageForName` 的副本不被记录。 */
    @Test
    fun aSharedResolverInstanceDoesNotLeakItsRecordToImageForName() {
        val resolver = CYLTabBarConfiguration.imageResolver
        val shared = asset(255)
        CYLTabBarConfiguration.imageResolver = CYLTabBarConfiguration.CYLTabBarImageResolver { _, _ -> shared }
        try {
            assertHelperImageTinting { CYLTabBarConfigurationTheme("t", mapOf("icon" to "shared"), emptyMap()).imageForName(it, "icon") }
        } finally {
            CYLTabBarConfiguration.imageResolver = resolver
        }
    }

    /**
     * [EN] One name, day and night: the light part and the dark-suffix part are both unlisted. A borrowed suffix makes "cyl_badge" resolve only
     *      through its dark variant, the library's "cyl_badge_sample_icon".
     * [CN] 单个名称的深浅色：浅色图片与带深色后缀的图片都不记录。借用后缀使 "cyl_badge" 只能通过其深色版本（库内的 "cyl_badge_sample_icon"）找到。
     */
    @Test
    fun theDarkSuffixPartOfOneNameIsUnlistedInDayAndNight() {
        val suffix = CYLImages.cyl_darkImageNameSuffix
        CYLImages.cyl_darkImageNameSuffix = "_sample_icon"
        try {
            for ((night, name) in listOf("notnight" to "cyl_tab_more", "night" to "cyl_badge")) withActivity("+$night") { activity ->
                val image = CYLImages.cyl_lightOrDarkModeImageWithOwner(android.view.View(activity), name, null)
                assertNotNull("$night: resolves", image)
                assertNull("$night: a drawable object", CYLIconSource.kindOf(image!!))
            }
        } finally {
            CYLImages.cyl_darkImageNameSuffix = suffix
        }
    }

    /** [EN] `cyl_assetImageName` when it resolves the dark-suffix name (day by `isDark = true`, night by the appearance): unlisted, so the drawable rule. [CN] `cyl_assetImageName` 取到带深色后缀的图片时（浅色下传 `isDark = true`，深色下按外观）：不记录，按 drawable 规则。 */
    @Test
    fun theDarkSuffixBranchOfAssetImageNameFollowsTheDrawableRule() {
        val suffix = CYLImages.cyl_darkImageNameSuffix
        CYLImages.cyl_darkImageNameSuffix = "_sample_icon"
        try {
            assertHelperImageTinting {
                val image = CYLImages.cyl_assetImageName(it, "cyl_badge", if (CYLUserInterface.isDark(it)) null else true)
                assertTrue("the suffixed PNG, not a plain name", image is BitmapDrawable)
                assertNull("unlisted", CYLIconSource.kindOf(image!!))
                image
            }
        } finally {
            CYLImages.cyl_darkImageNameSuffix = suffix
        }
    }

    /** [EN] One button per image, with and without an icon color; `check` sees each button's filter. [CN] 每张图片一个按钮，分别带与不带图标颜色。 */
    private fun forEachBar(activity: androidx.fragment.app.FragmentActivity, images: List<Any>, check: (CYLEnums.CYLTabBarStyleType, String, List<android.graphics.ColorFilter?>) -> Unit) {
        val styles = listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign)
        for (style in styles) for (color in listOf(null, "#007AFF")) {
            val tabs = images.map { mapOf(CYLConstants.CYLTabBarItemTitle to "T", CYLConstants.CYLTabBarItemImage to it) +
                (color?.let { value -> mapOf<String, Any>(CYLConstants.CYLTabBarItemIconColor to value) } ?: emptyMap()) }
            val controller = CYLTabBarController(activity, images.map { Page() }, tabs, style, null)
            activity.setContentView(controller.view)
            idle()
            check(style, "$style iconColor=$color", controller.tabBar.tabBarButtonArray.map { it.iconView.colorFilter })
        }
    }

    /** [EN] `cyl_imageWithColor` stays original under "automatic", wrapped by the library or by the app. [CN] `cyl_imageWithColor` 在 "automatic" 下保持原图，无论由库还是 App 包装。 */
    @Test
    fun aColorImageStaysOriginalUnderAutomatic() = withActivity { activity ->
        val bitmap = CYLImages.cyl_imageWithColor(Color.RED, 24, 24)!!
        val images = listOf<Any>(CYLImages.cyl_getImageFromImageInfo(activity, bitmap)!!, BitmapDrawable(activity.resources, bitmap))
        forEachBar(activity, images) { _, label, filters -> assertEquals(label, listOf(null, null), filters) }
    }

    /** [EN] The app's own bitmap of the same size and color is still a drawable object. [CN] App 自己的同尺寸同颜色位图仍按 drawable 对象处理。 */
    @Test
    fun anAppBitmapStillFollowsTheDrawableRule() = withActivity { activity ->
        val bitmap = Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.RED) }
        val images = listOf<Any>(CYLImages.cyl_getImageFromImageInfo(activity, bitmap)!!, BitmapDrawable(activity.resources, bitmap))
        val recorded = CYLImages.cyl_imageWithColor(Color.RED, 24, 24)!!
        forEachBar(activity, images) { style, label, filters ->
            if (style == CYLEnums.CYLTabBarStyleType.FlatDesign) assertEquals(label, listOf(null, null), filters)
            else filters.forEach { assertNotNull(label, it) }
        }
        // [EN] The library's bitmap of the same size and color stays recorded until here. [CN] 同尺寸同颜色的库内位图在此之前一直有记录。
        java.lang.ref.Reference.reachabilityFence(recorded)
    }

    /** [EN] An animation that cannot play, with no image: the placeholder is a template, FlatDesign too. [CN] 无法播放且没有图片的动画：占位图为模板，扁平样式也一样。 */
    // [EN] "original" mode too: iOS returns the placeholder `alwaysTemplate`. [CN] "original" 模式也一样：iOS 以 `alwaysTemplate` 返回占位图。
    @Test
    fun thePlaceholderOfAnUnplayableAnimationIsATemplate() = withActivity { activity ->
        val styles = listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign)
        val iconColors = mapOf<String, Any?>(CYLConstants.CYLTabBarItemIconColor to "#FF3B30", CYLConstants.CYLTabBarItemSelectedIconColor to "#007AFF")
        // [EN] `[selected, unselected]`: the icon color when one is set, else the bar tint. [CN] `[选中, 未选中]`：设置了图标颜色时用图标颜色，否则用 TabBar 着色。
        val cases = listOf(emptyMap<String, Any?>() to listOf(selectedTint, unselectedTint), iconColors to listOf(0xFF007AFF.toInt(), 0xFFFF3B30.toInt()))
        for (style in styles) for (mode in listOf(null, "template", "original")) for ((colors, expected) in cases) {
            val tabs = listOf("A", "B").map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarPAGURL to "file:///android_asset/home.pag",
                CYLConstants.CYLTabBarItemIconRenderingMode to mode) + colors }
            val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
            activity.setContentView(controller.view)
            idle()
            controller.tabBar.selectedTintColor = selectedTint
            controller.tabBar.unselectedTintColor = unselectedTint
            idle()
            controller.tabBar.tabBarButtonArray.forEachIndexed { index, button ->
                assertNotNull("$style $mode: the placeholder", button.iconView.drawable)
                assertEquals("$style $mode $colors tab $index", tint(expected[index]), button.iconView.colorFilter)
            }
        }
    }

    private fun themeOf(vararg items: Map<String, Any?>) = object : CYLTabBarTheme {
        override fun cyl_tabBarItemsAttributesForTabBarController(tabBarController: CYLTabBarController) = items.toList()
    }

    /** [EN] A theme's drawable icons are never tinted, whatever the mode or icon color; without the theme the app's drawables are tinted again. [CN] 主题的 drawable 图标在任何模式、任何图标颜色下都不着色；去掉主题后 App 的 drawable 恢复着色。 */
    @Test
    fun aThemeDrawableIsNeverTinted() = withActivity { activity ->
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass)) {
            for ((color, mode) in listOf<Pair<String?, String?>>(null to null, "#007AFF" to null, null to "template")) {
                val tabs = listOf("A", "B").map { title ->
                    mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemImage to asset(255),
                        CYLConstants.CYLTabBarItemIconColor to color, CYLConstants.CYLTabBarItemSelectedIconColor to color,
                        CYLConstants.CYLTabBarItemIconRenderingMode to mode).filterValues { it != null }.mapValues { it.value!! }
                }
                val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
                activity.setContentView(controller.view)
                idle()
                val theme = themeOf(mapOf(CYLConstants.CYLTabBarItemImage to asset(255)),
                    mapOf(CYLConstants.CYLTabBarItemImage to CYLImages.cyl_imageWithLightImage(activity, asset(255), asset(255))))
                val label = "$style color=$color mode=$mode"
                val filters = { controller.tabBar.tabBarButtonArray.map { it.iconView.colorFilter } }
                if (mode != null || color != null) filters().forEach { assertNotNull("$label: before the theme", it) }
                controller.cyl_applyTabBarTheme(theme)
                idle()
                assertEquals(label, listOf(null, null), filters())
                assertTrue("$label: nothing added to the public attributes", controller.tabBarItemsAttributes.all { it.keys.all { key -> key.startsWith("CYL") } })
                controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "C"))
                idle()
                assertEquals("$label: after an update", listOf(null, null), filters())
                controller.cyl_applyTabBarTheme(null)
                idle()
                filters().forEach { assertNotNull("$label: after the theme", it) }
            }
        }
    }

    /** [EN] A file theme's "system:" name is not tinted; the same kind of name in a tab's own attributes still is. [CN] 文件主题的 "system:" 名称不着色；Tab 自身属性中的同类名称仍着色。 */
    @Test
    fun aFileThemeSystemNameIsNotTintedAndAnAttributeOneIs() = withActivity { activity ->
        val tabs = listOf("A", "B").map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to "system:cyl_tab_more") }
        for (style in listOf(CYLEnums.CYLTabBarStyleType.Default, CYLEnums.CYLTabBarStyleType.LiquidGlass, CYLEnums.CYLTabBarStyleType.FlatDesign)) {
            val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
            activity.setContentView(controller.view)
            idle()
            controller.tabBar.tabBarButtonArray.forEach { assertNotNull("$style: an attribute name", it.iconView.colorFilter) }
            controller.cyl_applyTabBarTheme(CYLTabBarConfigurationTheme("t", mapOf("icon" to "system:cyl_tab_more"),
                mapOf<Any, Map<String, String>>(0 to mapOf(CYLConstants.CYLTabBarItemImage to "icon"))))
            idle()
            val buttons = controller.tabBar.tabBarButtonArray
            assertNull("$style: a file theme name", buttons[0].iconView.colorFilter)
            assertNotNull("$style: the other tab's own name", buttons[1].iconView.colorFilter)
        }
    }

    /** [EN] A theme icon that does not load leaves the tab its own icon, tinted as before. [CN] 主题图标加载失败时 Tab 保留自身图标，着色与之前相同。 */
    @Test
    fun aThemeIconThatDoesNotLoadKeepsTheTabsOwn() = withActivity { activity ->
        val tabs = listOf("A", "B").map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to asset(255)) }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(controller.view)
        idle()
        controller.cyl_applyTabBarTheme(themeOf(mapOf(CYLConstants.CYLTabBarItemImage to "system:no_such_image")))
        idle()
        val button = controller.tabBar.tabBarButtonArray[0]
        assertNotNull("its own icon", button.iconView.drawable)
        assertNotNull("tinted as its own", button.iconView.colorFilter)
    }

    /** [EN] A "system:" name in a code theme that the resolver knows shows that image, as on master, untinted (iOS keeps the tab's own icon). [CN] 代码主题中解析器认识的 "system:" 名称显示该图片（与 master 一致），不着色（iOS 保留 Tab 自身图标）。 */
    @Test
    fun aResolvedCodeThemeSystemNameShowsThatImageUntinted() = withActivity { activity ->
        val own = asset(255)
        val tabs = listOf("A", "B").map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemImage to own) }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(controller.view)
        idle()
        controller.cyl_applyTabBarTheme(themeOf(mapOf(CYLConstants.CYLTabBarItemImage to "system:cyl_tab_more")))
        idle()
        val image = controller.tabBarItems[0].image
        assertTrue("the resolved image", image != null && image !== own)
        assertNull("untinted", controller.tabBar.tabBarButtonArray[0].iconView.colorFilter)
    }

    /** [EN] As iOS: a normal theme icon that does not load restores both states; a selected one that does not load shows the theme's normal one. [CN] 与 iOS 一致：普通状态主题图标加载失败时两种状态都恢复；选中图标加载失败时显示主题的普通图标。 */
    @Test
    fun aFailedThemeIconFallsBackAsOnIos() = withActivity { activity ->
        val own = listOf(asset(255), asset(255))
        val tabs = listOf("A", "B").mapIndexed { index, title ->
            mapOf(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemImage to own[index], CYLConstants.CYLTabBarItemSelectedImage to own[index])
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(controller.view)
        idle()
        val theme = asset(255)
        controller.cyl_applyTabBarTheme(themeOf(
            mapOf(CYLConstants.CYLTabBarItemImage to "no_such_image", CYLConstants.CYLTabBarItemSelectedImage to asset(255)),
            mapOf(CYLConstants.CYLTabBarItemImage to theme, CYLConstants.CYLTabBarItemSelectedImage to "no_such_image")))
        idle()
        val (first, second) = controller.tabBarItems
        assertTrue("normal failed: own in both states", first.image === own[0] && first.selectedImage === own[0])
        assertTrue("selected failed: the theme's normal one", second.image === theme && second.selectedImage === theme)
    }

    @Test
    fun aPathGivenToLightOrDarkModeImageIsLoadedAndAUrlIsNot() = withActivity("night") { activity ->
        fun png(name: String, size: Int) = java.io.File(activity.cacheDir, name).apply {
            outputStream().use { Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888).compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
        val light = png("cyl_helper.png", 8)
        png("cyl_helper_dark.png", 12)
        val view = android.view.View(activity)
        val image = CYLImages.cyl_lightOrDarkModeImageWithOwner(view, light.absolutePath, null) as BitmapDrawable
        assertEquals("the dark file in night mode", 12, image.bitmap.width)
        assertNull("listed nowhere: a drawable object", CYLIconSource.kindOf(image))
        assertNull(CYLImages.cyl_lightOrDarkModeImageWithOwner(view, "https://example.com/a.png", null))
    }

    /**
     * [EN] The "More" button's own glyph takes the bar's tints: selected while its list shows, unselected otherwise (it stayed black before).
     * [CN] 「更多」按钮自带的图标使用 TabBar 的着色：其列表显示时为选中色，否则为未选中色（以前一直是黑色）。
     */
    private val frameIcons = listOf(android.graphics.drawable.ColorDrawable(Color.RED), android.graphics.drawable.ColorDrawable(Color.BLUE))

    /** [EN] A Default bar (an object icon is a template there) with a frame tap animation. [CN] 带帧点击动画的 Default 样式 TabBar（对象图标在此为模板）。 */
    private fun framed(activity: androidx.fragment.app.FragmentActivity, style: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default,
                       extra: Map<String, Any?> = mapOf(CYLConstants.CYLTabBarItemImage to asset(255))): CYLTabBarController {
        val tabs = listOf("A", "B").map { mapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to it) + extra }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, style, null)
        activity.setContentView(controller.view)
        idle()
        controller.tabBar.selectedTintColor = selectedTint
        controller.tabBar.unselectedTintColor = unselectedTint
        controller.cyl_defaultTabButtonAnimation = CYLTabButtonFrameAnimation().apply { images = frameIcons }
        idle()
        return controller
    }

    private fun drawn(button: CYLTabBarItemButton): android.graphics.ColorFilter? {
        button.iconView.viewTreeObserver.dispatchOnPreDraw()
        return button.iconView.colorFilter
    }

    private fun finishAnimations() = org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idleFor(java.time.Duration.ofSeconds(2))

    @Test
    fun aShownTapFrameIsUntintedAndTheTabsIconIsTintedAgainAfterIt() = withActivity { activity ->
        val buttons = framed(activity).tabBar.tabBarButtonArray
        val own = buttons[1].iconView.drawable
        buttons[1].performClick()
        idle()
        assertTrue("a frame is shown", buttons[1].iconView.drawable in frameIcons)
        assertNull(drawn(buttons[1]))
        finishAnimations()
        buttons[0].performClick()
        finishAnimations()
        org.junit.Assert.assertSame("the icon is back", own, buttons[1].iconView.drawable)
        assertEquals(tint(unselectedTint), drawn(buttons[1]))
    }

    @Test
    fun aSelectionChangedDuringAFrameAnimationLeavesNoStaleTint() = withActivity { activity ->
        val buttons = framed(activity).tabBar.tabBarButtonArray
        buttons[1].performClick()
        idle()
        assertNull(drawn(buttons[1]))
        buttons[0].performClick()
        assertEquals("the left tab at once", tint(unselectedTint), drawn(buttons[1]))
        idle()
        assertTrue(buttons[0].iconView.drawable in frameIcons)
        assertNull(drawn(buttons[0]))
        finishAnimations()
        assertTrue(buttons[1].iconView.drawable !in frameIcons)
        assertEquals(tint(unselectedTint), drawn(buttons[1]))
        assertNull("the selected tab still shows the last frame", drawn(buttons[0]))
    }

    @Test
    fun aThemeSrcOnTheIconViewIsUntintedUntilTheTabImageIsBack() = withActivity { activity ->
        val buttons = framed(activity).tabBar.tabBarButtonArray
        assertEquals(tint(selectedTint), drawn(buttons[0]))
        val manager = CYLThemeManagerCenter.themeManagerWithName(java.util.UUID.randomUUID().toString())
        manager.addThemeIdentifier("a", mapOf("pic" to android.graphics.drawable.ColorDrawable(Color.GREEN)))
        manager.currentThemeIdentifier = "a"
        val own = buttons[0].iconView.drawable
        buttons[0].iconView.cyl_themeValueManager = manager
        buttons[0].iconView.cyl_themeValue = "src:pic"
        assertTrue("the theme image is shown", buttons[0].iconView.drawable !== own)
        assertNull(drawn(buttons[0]))
        buttons[1].performClick()
        finishAnimations()
        assertEquals(tint(unselectedTint), drawn(buttons[0]))
    }

    @Test
    fun aTapFrameKeepsTheMasterTintWhenAnIconColorIsSet() = withActivity { activity ->
        val buttons = framed(activity, CYLEnums.CYLTabBarStyleType.FlatDesign,
            mapOf(CYLConstants.CYLTabBarItemImage to asset(255), CYLConstants.CYLTabBarItemSelectedIconColor to "#FF3B30")).tabBar.tabBarButtonArray
        assertNull("the object itself is original in FlatDesign", drawn(buttons[0]))
        buttons[1].performClick()
        buttons[0].performClick()
        idle()
        assertTrue(buttons[0].iconView.drawable in frameIcons)
        assertEquals(tint(0xFFFF3B30.toInt()), drawn(buttons[0]))
    }

    /** [EN] A tap frame that is an icon set with `setTabBarItemIcon` is not tinted, under "template" too, also while swiping. [CN] 点击动画帧是用 `setTabBarItemIcon` 设置过的图标时不着色，"template" 下与滑动时也一样。 */
    @Test
    fun aTapFrameThatIsAnIconSetInPlaceIsNeverTinted() = withActivity { activity ->
        val controller = framed(activity, extra = mapOf(CYLConstants.CYLTabBarItemImage to asset(255), CYLConstants.CYLTabBarItemIconRenderingMode to "template"))
        // [EN] The frame is set in place and replaced before it is ever shown, so it is not one of the tab's own images. [CN] 该帧在显示之前就被替换，因此不属于本 Tab 自身的图片。
        controller.setTabBarItemIcon(null, frameIcons[0], null, 1)
        controller.setTabBarItemIcon(asset(255), null, null, 1)
        idle()
        val button = controller.tabBar.tabBarButtonArray[1]
        button.performClick()
        idle()
        org.junit.Assert.assertSame("the frame is shown", frameIcons[0], button.iconView.drawable)
        assertNull(drawn(button))
        button.cyl_setSelectionFraction(0.5f, controller.tabBar)
        assertNull("while swiping", button.iconView.colorFilter)
    }

    @Test
    fun aForeignImageOnATabWithNoImageFollowsTheMasterRule() = withActivity { activity ->
        val buttons = framed(activity, extra = emptyMap()).tabBar.tabBarButtonArray
        buttons.forEach {
            it.iconView.setImageDrawable(android.graphics.drawable.ColorDrawable(Color.GREEN))
            assertNull(drawn(it))
        }
    }

    /** [EN] `setTabBarItemIcon` on one tab leaves the same drawable tinted on another. [CN] 在一个 Tab 上 `setTabBarItemIcon`，另一个 Tab 上的同一 drawable 仍着色。 */
    @Test
    fun setTabBarItemIconOnOneTabKeepsTheSharedDrawableTintedOnAnother() = withActivity { activity ->
        val shared = asset(255)
        val tabs = listOf(shared, asset(255)).map {
            mapOf(CYLConstants.CYLTabBarItemTitle to "T", CYLConstants.CYLTabBarItemImage to it, CYLConstants.CYLTabBarItemIconRenderingMode to "template")
        }
        val controller = CYLTabBarController(activity, listOf(Page(), Page()), tabs, CYLEnums.CYLTabBarStyleType.FlatDesign, null)
        activity.setContentView(controller.view)
        idle()
        controller.tabBar.selectedTintColor = selectedTint
        controller.tabBar.unselectedTintColor = unselectedTint
        controller.setTabBarItemIcon(shared, null, null, 1)
        idle()
        assertEquals("tab 0 keeps the bar tint", tint(selectedTint), controller.tabBar.tabBarButtonArray[0].iconView.colorFilter)
        assertNull("the icon set in place stays original", controller.tabBar.tabBarButtonArray[1].iconView.colorFilter)
    }

    /** [EN] A bar used on its own is flat: a drawable object stays original. [CN] 单独使用的 TabBar 为扁平样式：drawable 对象保持原图。 */
    @Test
    fun aStandaloneBarDrawsADrawableObjectOriginal() = withActivity { activity ->
        val bar = CYLTabBar(activity)
        bar.items = listOf("A", "B").map { CYLTabBarItem(mapOf(CYLConstants.CYLTabBarItemTitle to it)).apply { image = asset(255) } }
        activity.setContentView(bar)
        idle()
        assertEquals(2, bar.tabBarButtonArray.size)
        bar.tabBarButtonArray.forEach {
            assertNotNull(it.iconView.drawable)
            assertNull(it.iconView.colorFilter)
        }
    }

    /** [EN] The view of `setTabBarItemIconViewProvider` is never tinted, template mode too. [CN] `setTabBarItemIconViewProvider` 的视图从不着色，template 模式也一样。 */
    @Test
    fun theViewOfAnIconViewProviderIsNeverTinted() = withActivity { activity ->
        val controller = controller(activity, 255, mapOf(CYLConstants.CYLTabBarItemIconRenderingMode to "template"))
        val views = mutableListOf<android.widget.ImageView>()
        controller.setTabBarItemIconViewProvider({ _ -> android.widget.ImageView(activity).apply { setImageDrawable(asset(255)) }.also { views += it } }, 0)
        idle()
        controller.tabBar.tabBarButtonArray[1].performClick()
        idle()
        controller.tabBar.tabBarButtonArray[0].performClick()
        idle()
        assertTrue("asked for each selection state", views.size > 1)
        views.forEach {
            it.viewTreeObserver.dispatchOnPreDraw()
            assertNull(it.colorFilter)
        }
    }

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
