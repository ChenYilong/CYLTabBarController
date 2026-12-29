package com.cyl.tabbar

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import android.util.LruCache
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * [EN] `CYLImageCacheExpireType`: which date of a cached file decides its age. [CN] 由缓存文件的哪个日期决定其存放时间。
 */
enum class CYLImageCacheExpireType {
    /** [EN] The last access. [CN] 最后访问时间。 */
    AccessDate,
    /** [EN] The last modification. [CN] 最后修改时间。 */
    ModificationDate,
}

/**
 * [EN] `CYLImageCache`: the memory and disk cache of images loaded by URL (tab icons from the network), as the iOS class: the
 *      same settings and the same behavior (memory, then disk; a file is named by the SHA-256 of its URL; expired files, then the
 *      oldest ones above `maxDiskSize`, go). Get it with [sharedImageCache]; a bitmap is decoded from the file's bytes.
 * [CN] 通过 URL 加载的图片（网络 Tab 图标）的内存与磁盘缓存，与 iOS 的同名类一致：相同的设置与行为（先内存后磁盘；文件名为 URL 的 SHA-256；
 *      先删除过期文件，再删除超出 `maxDiskSize` 的最旧文件）。用 [sharedImageCache] 获取；位图由文件的字节解码。
 */
class CYLImageCache(diskCachePath: String) {
    /** [EN] Whether images are kept in memory (default true). [CN] 是否在内存中缓存图片（默认 true）。 */
    @Volatile var shouldCacheImagesInMemory: Boolean = true
    /** [EN] Whether downloaded data is kept on disk (default true). [CN] 是否在磁盘上缓存下载的数据（默认 true）。 */
    @Volatile var shouldCacheImagesOnDisk: Boolean = true
    /** [EN] The largest number of images in memory (default 100). [CN] 内存中图片的最大数量（默认 100）。 */
    var maxMemoryCount: Long = 100
        set(value) { field = value; resizeMemory() }
    /** [EN] The largest memory cost in bytes (0: no limit). [CN] 内存占用的最大字节数（0：不限制）。 */
    var maxMemoryCost: Long = 0
        set(value) { field = value; resizeMemory() }
    /** [EN] The longest time a file stays on disk, in seconds (default one week; 0 or less: forever). [CN] 文件在磁盘上保存的最长时间（秒，默认一周；0 或负数：永久）。 */
    @Volatile var maxDiskAge: Double = 7.0 * 24 * 60 * 60
    /** [EN] Which date decides a file's age (default the last access). [CN] 由哪个日期决定文件的存放时间（默认最后访问时间）。 */
    @Volatile var diskCacheExpireType: CYLImageCacheExpireType = CYLImageCacheExpireType.AccessDate
    /** [EN] The largest disk size in bytes (0: no limit); above it, the oldest files go until half of it is left. [CN] 磁盘占用的最大字节数（0：不限制）；超过时删除最旧的文件，直到剩下一半。 */
    @Volatile var maxDiskSize: Long = 0
    /** [EN] The folder of the disk cache. [CN] 磁盘缓存的目录。 */
    @Volatile var diskCachePath: String = diskCachePath
    /** [EN] The download timeout in seconds (default 15). [CN] 下载超时时间，单位秒（默认 15）。 */
    @Volatile var downloadTimeout: Double = 15.0

    private val ioQueue = Executors.newSingleThreadExecutor()
    private val lock = Any()
    private var memory = newMemory()

    /** [EN] An LRU of `maxMemoryCost` bytes when set, otherwise of `maxMemoryCount` images. [CN] 设置了 `maxMemoryCost` 时按字节数，否则按 `maxMemoryCount` 张图片的 LRU。 */
    private fun newMemory(): LruCache<String, Bitmap> =
        if (maxMemoryCost > 0) object : LruCache<String, Bitmap>(maxMemoryCost.coerceAtMost(Int.MAX_VALUE.toLong()).toInt()) {
            override fun sizeOf(key: String, value: Bitmap) = value.byteCount
        } else object : LruCache<String, Bitmap>(if (maxMemoryCount <= 0) Int.MAX_VALUE else maxMemoryCount.coerceAtMost(Int.MAX_VALUE.toLong()).toInt()) {
            override fun sizeOf(key: String, value: Bitmap) = 1
        }

    /**
     * [EN] The iOS notifications: a memory warning empties the memory cache, and going to the background deletes the old files.
     * [CN] iOS 的通知：内存警告时清空内存缓存，进入后台时删除旧文件。
     */
    internal fun memoryCallbacks() = object : android.content.ComponentCallbacks2 {
        override fun onTrimMemory(level: Int) {
            if (level == android.content.ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN) deleteOldFilesWithCompletion(null)
        }
        override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {}
        override fun onLowMemory() = clearMemory()
    }

    private fun resizeMemory() = synchronized(lock) {
        val snapshot = memory.snapshot()
        memory = newMemory()
        snapshot.forEach { (key, bitmap) -> memory.put(key, bitmap) }
    }

    /** [EN] The cached image of `url` (memory, then disk), or null. [CN] `url` 对应的缓存图片（先内存后磁盘），没有时为 null。 */
    fun imageFromCacheForURL(url: String?): Bitmap? {
        if (url == null) return null
        val key = keyOf(url)
        synchronized(lock) { memory.get(key) }?.let { return it }
        val bitmap = diskData(key)?.let { BitmapFactory.decodeByteArray(it, 0, it.size) } ?: return null
        storeInMemory(bitmap, key)
        return bitmap
    }

    /** [EN] Removes the image of `url` from memory and disk; a failed delete that leaves the file is logged, unless `exists()` cannot see it (no search permission on a parent folder). [CN] 从内存与磁盘中移除 `url` 对应的图片；删除失败且文件仍在时记录日志，但 `exists()` 看不到文件时（父目录缺少搜索权限）除外。 */
    fun removeImageForURL(url: String?) {
        if (url == null) return
        val key = keyOf(url)
        synchronized(lock) { memory.remove(key) }
        val file = File(diskCachePath, key)
        // [EN] `delete()` is also false when there was no file, so log only when `exists()` still finds one. Limit: `exists()` is also false
        //      without search (execute) permission on a parent folder, so that failure is not logged.
        // [CN] 没有文件时 `delete()` 也返回 false，所以仅当 `exists()` 仍能找到文件时记录。限制：父目录缺少搜索（执行）权限时 `exists()` 也返回 false，该失败不会记录。
        // [EN] A benign race: `storeImageData` renaming its file here between `delete()` and `exists()` gives one spurious warning. [CN] 无害的竞态：`storeImageData` 在 `delete()` 与 `exists()` 之间重命名出该文件时，会多记录一次警告。
        if (!file.delete() && file.exists()) android.util.Log.w("CYLImageCache", "Cannot delete $file")
    }

    /** [EN] Empties the memory cache (also on a memory warning). [CN] 清空内存缓存（收到内存警告时也会清空）。 */
    fun clearMemory() = synchronized(lock) { memory.evictAll() }

    /** [EN] Empties the disk cache; `completion` runs on the main thread. [CN] 清空磁盘缓存；`completion` 在主线程执行。 */
    fun clearDiskOnCompletion(completion: (() -> Unit)?) {
        ioQueue.execute {
            File(diskCachePath).deleteRecursively()
            completion?.let { Handler(Looper.getMainLooper()).post(it) }
        }
    }

    /** [EN] Deletes expired files, then the oldest ones above `maxDiskSize`; `completion` runs on the main thread. [CN] 删除过期文件，再删除超出 `maxDiskSize` 的最旧文件；`completion` 在主线程执行。 */
    fun deleteOldFilesWithCompletion(completion: (() -> Unit)?) {
        ioQueue.execute {
            deleteOldFilesNow()
            completion?.let { Handler(Looper.getMainLooper()).post(it) }
        }
    }

    /** [EN] The size of the disk cache in bytes. [CN] 磁盘缓存的字节数。 */
    fun totalDiskSize(): Long = files().sumOf { it.length() }

    /** [EN] Keeps downloaded `data` of `url` (on disk when allowed, and its decoded image in memory). [CN] 保存 `url` 下载的 `data`（允许时写入磁盘，并把解码后的图片放入内存）。 */
    internal fun storeImageData(data: ByteArray, url: String, toMemory: Boolean = true, toDisk: Boolean = true) {
        val key = keyOf(url)
        if (toMemory) BitmapFactory.decodeByteArray(data, 0, data.size)?.let { storeInMemory(it, key) }
        if (!toDisk || !shouldCacheImagesOnDisk) return
        File(diskCachePath).mkdirs()
        // [EN] Written whole, then renamed, so a reader never sees half a file (iOS writes atomically). [CN] 先完整写入再重命名，读取方不会看到不完整的文件（iOS 为原子写入）。
        val target = File(diskCachePath, key)
        val temporary = File(diskCachePath, "$key.tmp")
        temporary.writeBytes(data)
        if (!temporary.renameTo(target)) throw java.io.IOException("Cannot move " + temporary + " to " + target)
    }

    /**
     * [EN] The bytes of the image at `url` (the loading path of the network tab icons): the disk cache first, otherwise a download
     *      with `downloadTimeout`, kept as the settings allow; null when the download fails or answers other than 2xx. Blocking:
     *      call it off the main thread.
     * [CN] `url` 处图片的字节（网络 Tab 图标的加载路径）：先查磁盘缓存，否则按 `downloadTimeout` 下载并按设置缓存；下载失败或状态不是 2xx 时为 null。会阻塞：请在主线程之外调用。
     */
    internal fun loadData(url: String): ByteArray? {
        diskData(keyOf(url))?.let { return it }
        val bytes = download(url) ?: return null
        // [EN] A failed disk write must not lose the downloaded bytes. [CN] 磁盘写入失败不应丢掉已下载的数据。
        runCatching { storeImageData(bytes, url) }
        return bytes
    }

    /**
     * [EN] `+[UIImage cyl_loadImageWithURL:options:completion:]` without the main-thread hop: memory, then disk, then the network,
     *      as `options` (`CYLImageLoadOptions`) ask; null when nothing is found. Blocking: call it off the main thread.
     * [CN] `+[UIImage cyl_loadImageWithURL:options:completion:]` 去掉切回主线程后的部分：按 `options`（`CYLImageLoadOptions`）依次查内存、磁盘、网络；找不到时为 null。会阻塞：请在主线程之外调用。
     */
    internal fun loadBitmap(url: String, options: Int): Bitmap? {
        if (options and CYLImageLoadOptions.RefreshCached == 0) imageFromCacheForURL(url)?.let { return it }
        if (options and CYLImageLoadOptions.FromCacheOnly != 0) return null
        val bytes = download(url) ?: return null
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        runCatching {
            storeImageData(bytes, url, toMemory = options and CYLImageLoadOptions.AvoidMemoryCache == 0,
                toDisk = options and CYLImageLoadOptions.MemoryCacheOnly == 0)
        }
        return bitmap
    }

    private fun download(url: String): ByteArray? {
        return runCatching {
            val connection = java.net.URI(url).toURL().openConnection()
            connection.connectTimeout = (downloadTimeout * 1000).toInt()
            connection.readTimeout = (downloadTimeout * 1000).toInt()
            val http = connection as? java.net.HttpURLConnection
            try {
                if (http != null && http.responseCode / 100 != 2) null else connection.getInputStream().use { it.readBytes() }
            } finally { http?.disconnect() }
        }.onFailure { android.util.Log.w("CYLImageCache", "Download of $url failed: $it") }.getOrNull()
    }

    private fun storeInMemory(bitmap: Bitmap, key: String) {
        if (!shouldCacheImagesInMemory) return
        synchronized(lock) {
            memory.put(key, bitmap)
            // [EN] As NSCache: the count limit and the cost limit apply together; the eldest go first. [CN] 与 NSCache 相同：数量上限与占用上限同时生效，最旧的先删除。
            val order = memory.snapshot().keys.toList()
            if (maxMemoryCount > 0) order.take((order.size - maxMemoryCount).coerceAtLeast(0).toInt()).forEach { memory.remove(it) }
        }
    }

    /** [EN] An expired file is not returned (and goes), as on iOS. [CN] 过期的文件不会返回（并被删除），与 iOS 相同。 */
    private fun diskData(key: String): ByteArray? = File(diskCachePath, key).takeIf { it.isFile }?.takeUnless { file ->
        (maxDiskAge > 0 && System.currentTimeMillis() - dateOf(file) > maxDiskAge * 1000).also { if (it) file.delete() }
    }?.let { file ->
        runCatching { file.readBytes().also { if (diskCacheExpireType == CYLImageCacheExpireType.AccessDate) file.setLastModified(System.currentTimeMillis()) } }.getOrNull()
    }

    private fun files(): List<File> = File(diskCachePath).listFiles()?.filter { it.isFile && !it.name.endsWith(".tmp") }.orEmpty()

    /** [EN] A file's age date: Android keeps no access date for plain files, so both types use the modification date; `AccessDate` refreshes it on every read. [CN] 文件的计时日期：Android 不为普通文件保存访问时间，两种类型都使用修改时间；`AccessDate` 在每次读取时刷新它。 */
    private fun dateOf(file: File): Long = file.lastModified()

    private fun deleteOldFilesNow() {
        val now = System.currentTimeMillis()
        val live = files().filter { file ->
            val expired = maxDiskAge > 0 && now - dateOf(file) > maxDiskAge * 1000
            if (expired) file.delete()
            !expired
        }.sortedBy { dateOf(it) }
        var size = live.sumOf { it.length() }
        if (maxDiskSize <= 0 || size <= maxDiskSize) return
        for (file in live) {
            if (size <= maxDiskSize / 2) break
            size -= file.length()
            file.delete()
        }
    }

    companion object {
        @Volatile private var shared: CYLImageCache? = null

        /**
         * [EN] `+sharedImageCache`: the cache shared by every tab bar; the first call (with a context) makes it, its folder is
         *      `<cache dir>/CYLTabBarController/RemoteImages`. [CN] 所有 TabBar 共用的缓存；第一次调用（带 context）创建，目录为 `<cache 目录>/CYLTabBarController/RemoteImages`。
         */
        @JvmStatic fun sharedImageCache(context: Context): CYLImageCache =
            shared ?: synchronized(this) {
                shared ?: CYLImageCache(File(context.applicationContext.cacheDir, "CYLTabBarController/RemoteImages").path).also { cache ->
                    shared = cache
                    context.applicationContext.registerComponentCallbacks(cache.memoryCallbacks())
                }
            }

        private fun keyOf(url: String): String =
            MessageDigest.getInstance("SHA-256").digest(url.toByteArray()).joinToString("") { "%02x".format(it) }
    }
}
