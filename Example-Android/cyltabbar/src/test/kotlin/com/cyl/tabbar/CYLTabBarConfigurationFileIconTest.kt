package com.cyl.tabbar

import android.content.Context
import android.content.res.Configuration
import android.graphics.BitmapFactory
import android.graphics.drawable.Drawable
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File

/**
 * [EN] An icon loaded from a file path is scaled to the device density, from its @2x / @3x suffix, so it is as large as the same icon loaded by name.
 * [CN] 从文件路径加载的图标按 @2x / @3x 后缀缩放到设备密度，与按名称加载的同一图标一样大。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarConfigurationFileIconTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    // [EN] A PNG of appcompat with one file per density, so loading it by name scales like an app's icon. [CN] appcompat 的 PNG，每种密度一个文件。
    private val name = "abc_ic_commit_search_api_mtrl_alpha"

    @Test
    @Config(qualifiers = "xhdpi")
    fun aFileIconIsAsLargeAsTheNamedIconAtDensity2() = assertSameSize(2, "file_icon@3x.png", 480)

    @Test
    @Config(qualifiers = "xxhdpi")
    fun aFileIconIsAsLargeAsTheNamedIconAtDensity3() = assertSameSize(3, "file_icon@3x.png", 480)

    @Test
    @Config(qualifiers = "xhdpi")
    fun aFileIconWithoutASuffixCountsAs1x() = assertSameSize(2, "file_icon.png", 160)

    // [EN] `fileDpi` picks the appcompat file that is copied to `fileName`. [CN] `fileDpi` 决定复制到 `fileName` 的是哪个密度的文件。
    private fun assertSameSize(scale: Int, fileName: String, fileDpi: Int) {
        @Suppress("DiscouragedApi")
        val id = context.resources.getIdentifier(name, "drawable", context.packageName)
        val configuration = Configuration(context.resources.configuration).apply { densityDpi = fileDpi }
        val file = File(context.cacheDir, fileName)
        context.createConfigurationContext(configuration).resources.openRawResource(id).use { input -> file.outputStream().use { input.copyTo(it) } }
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        assertEquals(32 * fileDpi / 160, bounds.outWidth)
        assertEquals(scale.toFloat(), context.resources.displayMetrics.density, 0f)

        val named = CYLTabBarConfiguration.drawable(context, name)!!
        val fromFile = CYLTabBarConfiguration.drawable(context, file.absolutePath)!!

        assertEquals(size(named), size(fromFile))
    }

    private fun size(drawable: Drawable) = drawable.intrinsicWidth to drawable.intrinsicHeight
}
