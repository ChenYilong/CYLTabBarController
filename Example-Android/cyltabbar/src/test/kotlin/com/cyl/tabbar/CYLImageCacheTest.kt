package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Color
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowLog
import java.io.ByteArrayOutputStream
import java.io.File

/**
 * [EN] `CYLImageCache`, the memory and disk cache of the images loaded by URL (the Android twin of the iOS class).
 * [CN] `CYLImageCache`：通过 URL 加载的图片的内存与磁盘缓存（iOS 同名类在 Android 上的对应）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLImageCacheTest {
    @get:Rule val folder = TemporaryFolder()

    private fun png(color: Int = Color.RED): ByteArray {
        val bitmap = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888).apply { eraseColor(color) }
        return ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
    }

    private fun cache() = CYLImageCache(File(folder.root, "images").path)

    @Test
    fun defaultsMatchIOS() {
        val cache = cache()
        assertTrue(cache.shouldCacheImagesInMemory && cache.shouldCacheImagesOnDisk)
        assertEquals(100L, cache.maxMemoryCount)
        assertEquals(0L, cache.maxMemoryCost)
        assertEquals(7.0 * 24 * 60 * 60, cache.maxDiskAge, 0.0)
        assertEquals(CYLImageCacheExpireType.AccessDate, cache.diskCacheExpireType)
        assertEquals(0L, cache.maxDiskSize)
        assertEquals(15.0, cache.downloadTimeout, 0.0)
    }

    @Test
    fun sharedCacheLivesInTheAppCacheFolder() {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val shared = CYLImageCache.sharedImageCache(context)
        assertSame(shared, CYLImageCache.sharedImageCache(context))
        assertTrue(shared.diskCachePath.replace(File.separatorChar, '/').endsWith("CYLTabBarController/RemoteImages"))
    }

    @Test
    fun memoryThenDiskThenGone() {
        val cache = cache()
        assertNull(cache.imageFromCacheForURL("https://example.com/a.png"))
        assertNull(cache.imageFromCacheForURL(null))
        cache.storeImageData(png(), "https://example.com/a.png")
        val fromMemory = cache.imageFromCacheForURL("https://example.com/a.png")
        assertNotNull(fromMemory)
        cache.clearMemory()
        assertNotNull("read back from disk", cache.imageFromCacheForURL("https://example.com/a.png"))
        assertTrue(cache.totalDiskSize() > 0)
        cache.removeImageForURL("https://example.com/a.png")
        assertEquals("a successful delete logs nothing", 0, warnings().size)
        assertNull(cache.imageFromCacheForURL("https://example.com/a.png"))
        assertEquals(0L, cache.totalDiskSize())
    }

    private fun warnings() = ShadowLog.getLogs().filter { it.tag == "CYLImageCache" && it.type == android.util.Log.WARN }

    @Test
    fun aFailedDiskDeleteIsLogged() {
        val cache = cache()
        cache.storeImageData(png(), "https://example.com/f.png")
        val file = File(cache.diskCachePath).listFiles()!!.single()
        // [EN] A non-empty folder in the file's place makes `delete()` fail on every system. [CN] 用非空目录占住文件位置，使 `delete()` 在任何系统上都失败。
        check(file.delete()) { "setup: cannot delete $file" }
        check(file.mkdir()) { "setup: cannot make the folder $file" }
        check(File(file, "child").createNewFile()) { "setup: cannot make a file in $file" }
        cache.removeImageForURL("https://example.com/f.png")
        val logged = ShadowLog.getLogs().filter { file.path in it.msg }
        assertEquals(1, logged.size)
        assertEquals("CYLImageCache", logged[0].tag)
        assertEquals(android.util.Log.WARN, logged[0].type)
        assertNull("the memory entry still goes", cache.imageFromCacheForURL("https://example.com/f.png"))
    }

    @Test
    fun removingAnImageThatWasNeverCachedLogsNothing() {
        cache().removeImageForURL("https://example.com/none.png")
        assertEquals(0, warnings().size)
    }

    @Test
    fun diskCachingCanBeTurnedOff() {
        val cache = cache().apply { shouldCacheImagesOnDisk = false }
        cache.storeImageData(png(), "https://example.com/b.png")
        assertEquals(0L, cache.totalDiskSize())
        assertNotNull(cache.imageFromCacheForURL("https://example.com/b.png"))
        cache.shouldCacheImagesInMemory = false
        cache.clearMemory()
        assertNull(cache.imageFromCacheForURL("https://example.com/b.png"))
    }

    @Test
    fun memoryCountEvictsTheOldest() {
        val cache = cache().apply { shouldCacheImagesOnDisk = false; maxMemoryCount = 2 }
        listOf("1", "2", "3").forEach { cache.storeImageData(png(), "https://example.com/$it.png") }
        assertNull("the oldest left", cache.imageFromCacheForURL("https://example.com/1.png"))
        assertNotNull(cache.imageFromCacheForURL("https://example.com/3.png"))
    }

    @Test
    fun oldAndOversizedFilesAreDeleted() {
        val cache = cache()
        cache.storeImageData(png(Color.RED), "https://example.com/old.png")
        cache.storeImageData(png(Color.BLUE), "https://example.com/new.png")
        val files = File(cache.diskCachePath).listFiles()!!
        files.first().setLastModified(System.currentTimeMillis() - 8L * 24 * 60 * 60 * 1000)
        var done = false
        cache.deleteOldFilesWithCompletion { done = true }
        org.robolectric.shadows.ShadowLooper.idleMainLooper()
        Thread.sleep(300)
        org.robolectric.shadows.ShadowLooper.idleMainLooper()
        assertTrue("completion ran on the main thread", done)
        assertEquals("the expired file went", 1, File(cache.diskCachePath).listFiles()!!.size)
        cache.maxDiskSize = 1
        cache.deleteOldFilesWithCompletion(null)
        Thread.sleep(300)
        assertEquals("above maxDiskSize the oldest go", 0, File(cache.diskCachePath).listFiles()!!.size)
        cache.storeImageData(png(), "https://example.com/c.png")
        var cleared = false
        cache.clearDiskOnCompletion { cleared = true }
        Thread.sleep(300)
        org.robolectric.shadows.ShadowLooper.idleMainLooper()
        assertTrue(cleared)
        assertEquals(0L, cache.totalDiskSize())
    }

    @Test
    fun anExpiredFileIsNotReadBack() {
        val cache = cache()
        cache.storeImageData(png(), "https://example.com/e.png")
        cache.clearMemory()
        File(cache.diskCachePath).listFiles()!!.single().setLastModified(System.currentTimeMillis() - 8L * 24 * 60 * 60 * 1000)
        assertNull(cache.imageFromCacheForURL("https://example.com/e.png"))
        assertEquals("the expired file went", 0, File(cache.diskCachePath).listFiles()!!.size)
    }

    @Test
    fun countAndCostLimitsApplyTogether() {
        val cache = cache().apply { shouldCacheImagesOnDisk = false; maxMemoryCost = 1_000_000; maxMemoryCount = 1 }
        cache.storeImageData(png(Color.RED), "https://example.com/1.png")
        cache.storeImageData(png(Color.BLUE), "https://example.com/2.png")
        assertNull("the count limit still holds with a cost limit", cache.imageFromCacheForURL("https://example.com/1.png"))
        assertNotNull(cache.imageFromCacheForURL("https://example.com/2.png"))
    }

    @Suppress("DEPRECATION")
    @Test
    fun aMemoryWarningEmptiesMemoryAndHidingTheUiDeletesOldFiles() {
        val cache = cache().apply { shouldCacheImagesOnDisk = false }
        cache.storeImageData(png(), "https://example.com/m.png")
        cache.memoryCallbacks().onLowMemory()
        assertNull(cache.imageFromCacheForURL("https://example.com/m.png"))
        val old = cache()
        old.storeImageData(png(), "https://example.com/o.png")
        File(old.diskCachePath).listFiles()!!.single().setLastModified(System.currentTimeMillis() - 8L * 24 * 60 * 60 * 1000)
        old.memoryCallbacks().onTrimMemory(android.content.ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN)
        Thread.sleep(300)
        assertEquals(0, File(old.diskCachePath).listFiles()!!.size)
    }

    @Test
    fun zeroCountMeansNoCountLimit() {
        val cache = cache().apply { shouldCacheImagesOnDisk = false; maxMemoryCount = 0 }
        (1..5).forEach { cache.storeImageData(png(), "https://example.com/$it.png") }
        assertNotNull(cache.imageFromCacheForURL("https://example.com/1.png"))
    }

    @Test
    fun loadDataDownloadsOnceThenReadsTheDisk() {
        val source = folder.newFile("remote.png").apply { writeBytes(png()) }
        val url = source.toURI().toString()
        val cache = cache()
        assertEquals(png().size, cache.loadData(url)!!.size)
        assertTrue("kept on disk", cache.totalDiskSize() > 0)
        source.delete()
        assertNotNull("the second read comes from the cache", cache.loadData(url))
        assertNull("a missing file is a failed download", cache().loadData(folder.root.toURI().toString() + "absent.png"))
    }

    @Test
    fun loadBitmapFollowsTheOptions() {
        val source = folder.newFile("options.png").apply { writeBytes(png()) }
        val url = source.toURI().toString()
        val cache = cache()
        assertNull("from cache only never downloads", cache.loadBitmap(url, CYLImageLoadOptions.FromCacheOnly))
        assertNotNull(cache.loadBitmap(url, CYLImageLoadOptions.Default))
        assertTrue("kept on disk", cache.totalDiskSize() > 0)
        assertNotNull("now cached", cache.loadBitmap(url, CYLImageLoadOptions.FromCacheOnly))
        source.writeBytes(png(Color.BLUE))
        val refreshed = cache.loadBitmap(url, CYLImageLoadOptions.RefreshCached)!!
        assertEquals(Color.BLUE, refreshed.getPixel(0, 0))
    }

    @Test
    fun memoryCacheOnlySkipsTheDiskAndAvoidMemoryCacheSkipsMemory() {
        val source = folder.newFile("flags.png").apply { writeBytes(png()) }
        val url = source.toURI().toString()
        val memoryOnly = cache()
        assertNotNull(memoryOnly.loadBitmap(url, CYLImageLoadOptions.MemoryCacheOnly))
        assertEquals(0L, memoryOnly.totalDiskSize())
        val diskOnly = CYLImageCache(File(folder.root, "disk-only").path)
        assertNotNull(diskOnly.loadBitmap(url, CYLImageLoadOptions.AvoidMemoryCache))
        assertTrue(diskOnly.totalDiskSize() > 0)
        diskOnly.clearMemory()
        assertNotNull("read back from the disk", diskOnly.imageFromCacheForURL(url))
    }
}
