package com.cyl.tabbar

import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.view.View
import androidx.fragment.app.Fragment
import androidx.test.core.app.ApplicationProvider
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
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * [EN] The `UIColor`, `UIImage`, `UIControl` and `UIView(CYLTabBarMetrics)` extensions of the Android API map.
 * [CN] Android API 对照表中 `UIColor`、`UIImage`、`UIControl` 与 `UIView(CYLTabBarMetrics)` 扩展的测试。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabBarControllerExtentionTest {

    class Page : Fragment()

    private fun contextIn(night: Boolean) = ApplicationProvider.getApplicationContext<android.app.Application>().let {
        val configuration = Configuration(it.resources.configuration)
        configuration.uiMode = (configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
            (if (night) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO)
        it.createConfigurationContext(configuration)
    }

    @Test
    fun dynamicColorFollowsTheAppearance() {
        val color = CYLColors.cyl_colorWithLightColor(Color.WHITE, Color.BLACK)
        assertEquals(Color.WHITE, color.resolve(contextIn(false)))
        assertEquals(Color.BLACK, color.resolve(contextIn(true)))
        assertEquals("no dark value: light for both", Color.RED, CYLColors.cyl_colorWithLightColor(Color.RED, null).resolve(true))
    }

    @Test
    fun systemColorsHoldTheIOSValues() {
        assertEquals(0xFF007AFF.toInt(), CYLColors.cyl_systemBlueColor.resolve(false))
        assertEquals(0xFF0A84FF.toInt(), CYLColors.cyl_systemBlueColor.resolve(true))
        assertEquals(0xFFFFFFFF.toInt(), CYLColors.cyl_labelColor.resolve(true))
        assertEquals(0x99EBEBF5.toInt(), CYLColors.cyl_secondaryLabelColor.resolve(true))
        assertEquals(0xFF1C1C1E.toInt(), CYLColors.cyl_secondarySystemGroupedBackgroundColor.resolve(true))
        val random = CYLColors.cyl_randomColor(java.util.Random(7))
        assertEquals(255, Color.alpha(random))
    }

    @Test
    fun colorImagesAndThePlaceholder() {
        assertNull(CYLImages.cyl_imageWithColor(null, 4, 4))
        assertNull(CYLImages.cyl_imageWithColor(Color.RED, 0, 4))
        val red = CYLImages.cyl_imageWithColor(Color.RED, 4, 3)!!
        assertEquals(4, red.width)
        assertEquals(3, red.height)
        assertNotNull(CYLImages.cyl_imageWithColor(Color.RED, 20, 20, 10f))
        assertNotNull("a null color is a clear image", CYLImages.cyl_imageWithColor(null, 20, 20, 0f))
        val placeholder = CYLImages.cyl_tabItemPlaceholderImage()
        assertEquals(1, placeholder.width)
        assertEquals(1, placeholder.height)
    }

    @Test
    fun lightAndDarkImagesSwitchWithTheAppearance() {
        val light = ColorDrawable(Color.WHITE)
        val dark = ColorDrawable(Color.BLACK)
        val night = contextIn(true)
        assertSame(light, CYLImages.cyl_imageWithLightImage(night, light, null))
        assertSame(dark, CYLImages.cyl_imageWithLightImage(night, null, dark))
        val dynamic = CYLImages.cyl_imageWithLightImage(night, light, dark) as CYLDynamicDrawable
        assertSame(dark, dynamic.resolved)
        assertSame(light, (CYLImages.cyl_imageWithLightImage(contextIn(false), light, dark) as CYLDynamicDrawable).resolved)
        assertSame(dark, CYLImages.cyl_lightOrDarkModeImageWithOwner(null, light, dark, night))
        assertSame(light, CYLImages.cyl_lightOrDarkModeImageWithOwner(View(contextIn(false)), light, dark))
        assertSame(light, CYLImages.cyl_lightOrDarkModeImageWithLightImage(contextIn(false), light, dark).let { (it as CYLDynamicDrawable).resolved })
    }

    @Test
    fun imageInfoAcceptsDrawablesAndNamesAndTheSuffixCanBeChanged() {
        val context = contextIn(false)
        val drawable = ColorDrawable(Color.GREEN)
        assertSame(drawable, CYLImages.cyl_getImageFromImageInfo(context, drawable))
        assertNull(CYLImages.cyl_getImageFromImageInfo(context, "no_such_image"))
        assertNull(CYLImages.cyl_getImageFromImageInfo(context, 42))
        assertNotNull("a null info is the placeholder", CYLImages.cyl_imageNamed(context, null))
        assertSame(drawable, CYLImages.cyl_imageWithImageInfo(context, drawable, null))
        assertEquals("_dark", CYLImages.cyl_darkImageNameSuffix)
        CYLImages.cyl_darkImageNameSuffix = ""
        assertNull("an empty suffix means none", CYLImages.cyl_darkImageNameSuffix)
        CYLImages.cyl_darkImageNameSuffix = "_dark"
    }

    @Test
    fun loadImageCallsBackOnTheMainThread() {
        val context = contextIn(false)
        val file = java.io.File.createTempFile("cyl", ".png")
        val bitmap = android.graphics.Bitmap.createBitmap(2, 2, android.graphics.Bitmap.Config.ARGB_8888)
        file.outputStream().use { bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
        val done = CountDownLatch(1)
        var loaded: android.graphics.Bitmap? = null
        CYLImages.cyl_loadImageWithURL(context, file.toURI().toString(), CYLImageLoadOptions.MemoryCacheOnly) { loaded = it; done.countDown() }
        val deadline = System.currentTimeMillis() + 5000
        while (done.count > 0 && System.currentTimeMillis() < deadline) {
            org.robolectric.shadows.ShadowLooper.idleMainLooper()
            if (done.await(20, TimeUnit.MILLISECONDS)) break
        }
        assertNotNull(loaded)
        var missing: android.graphics.Bitmap? = bitmap
        CYLImages.cyl_loadImageWithURL(context, null) { missing = it }
        org.robolectric.shadows.ShadowLooper.idleMainLooper()
        assertNull(missing)
        assertTrue(file.delete())
    }

    private fun controller(activity: androidx.fragment.app.FragmentActivity, vararg titles: String): CYLTabBarController {
        val controller = CYLTabBarController(activity, titles.map { Page() }, attributes(*titles))
        activity.setContentView(controller.view)
        idle()
        return controller
    }

    @Test
    fun controlHelpersDescribeTheTabs() = withActivity { activity ->
        val controller = controller(activity, "Home", "Message", "Me")
        val bar = controller.tabBar
        val buttons = bar.tabBarButtonArray
        assertTrue(buttons[0].cyl_isTabButton)
        assertFalse(buttons[0].cyl_isPlusControl)
        assertFalse(buttons[0].cyl_isPlusButton)
        assertTrue(buttons[0].cyl_isSelected)
        assertFalse(buttons[1].cyl_isSelected)
        assertEquals(1, buttons[1].cyl_tabBarChildViewControllerIndex)
        assertEquals(1, buttons[1].cyl_tabBarItemVisibleIndex)
        assertEquals("Message", buttons[1].cyl_tabBarItemDisplayName)
        assertEquals(buttons[1].item.cyl_tabBarItemIdentifier, buttons[1].cyl_tabBarItemIdentifier)
        assertNull(View(activity).cyl_tabBarItemIdentifier)
        assertEquals(-1, View(activity).cyl_tabBarItemVisibleIndex)
        assertFalse(buttons[0].cyl_isChildViewControllerPlusButton)
        buttons[2].cyl_hideControl()
        assertEquals(View.INVISIBLE, buttons[2].visibility)
        assertFalse(buttons[2].isEnabled)
        assertFalse("not a plus button: no lock", buttons[0].cyl_shouldNotSelect)
    }

    @Test
    fun barMetricsAreThoseOfTheBar() = withActivity { activity ->
        val bar = controller(activity, "Home", "Message", "Me").tabBar
        assertEquals(3, bar.cyl_tabbarItemsCount)
        assertEquals(-1, bar.cyl_plusButtonIndex)
        assertEquals(0f, bar.cyl_plusButtonWidth, 0f)
        assertEquals(bar.tabBarItemWidth, bar.cyl_tabBarItemWidth, 0f)
    }

    @Test
    fun hierarchyHelpersFindTheTabParts() = withActivity { activity ->
        val bar = controller(activity, "Home", "Message", "Me").tabBar
        val button = bar.tabBarButtonArray[1]
        assertTrue(bar.cyl_allSubviews().contains(button))
        assertEquals(bar, bar.cyl_allSubviews().first())
        assertEquals("Message", bar.tabBarButtonArray[1].cyl_tabLabel()?.text?.toString())
        assertTrue(button.cyl_tabLabel()!!.cyl_isTabLabel)
        assertTrue(button.cyl_tabLabel()!!.cyl_isButtonLabel)
        assertFalse(button.cyl_isTabLabel)
        assertNotNull(button.cyl_tabImageView())
        assertTrue(button.cyl_tabImageView()!!.cyl_isTabImageView)
        assertNotNull(button.cyl_imageViewInTabBarButton())
        assertNull(View(activity).cyl_tabLabel())
    }

    @Test
    fun snapshotRestoresTheHiddenViewsAndNeedsASize() = withActivity { activity ->
        val bar = controller(activity, "Home", "Me").tabBar
        val first = bar.tabBarButtonArray[0]
        val second = bar.tabBarButtonArray[1].also { it.visibility = View.GONE }
        val snapshot = bar.cyl_takeSnapshotWithoutViews(listOf(first, second))
        assertNotNull(snapshot)
        assertEquals(bar.width, snapshot!!.width)
        assertEquals(View.VISIBLE, first.visibility)
        assertEquals("a view hidden already stays hidden", View.GONE, second.visibility)
        assertNotNull(bar.cyl_takeSnapshot())
        assertNull(View(activity).cyl_takeSnapshot())
    }

    @Test
    fun topmostViewControllerIsTheDeepestVisiblePage() = withActivity { activity ->
        assertNull(activity.cyl_topmostViewController())
        val controller = controller(activity, "Home", "Me")
        assertSame(controller.selectedViewController, activity.cyl_topmostViewController())
    }
}
