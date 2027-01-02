// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100")

package com.cyl.tabbar

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.Drawable
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import com.cyl.tabbar.pages.TabConfiguration
import java.io.File
import java.net.HttpURLConnection

/**
 * [EN] `CYLTabBarController (CYLConfiguration)` on Android: `cyl_normalizedConfiguration`, the file and URL loaders,
 *      and the value conversions of a configuration file ("{a, b, c, d}" insets, "#RRGGBB" colors, "bold:15" fonts,
 *      "system:house" / drawable names through `CYLTabBarImageResolver`). Every iOS format is read by `CYLTabBarConfigurationParser`.
 * [CN] Android 版 `CYLTabBarController (CYLConfiguration)`：`cyl_normalizedConfiguration`、文件与 URL 加载，以及配置文件值的转换
 *      （"{a, b, c, d}" 边距、"#RRGGBB" 颜色、"bold:15" 字体、"system:house" / drawable 名称通过 `CYLTabBarImageResolver`）。格式为
 *      由 `CYLTabBarConfigurationParser` 读取 iOS 的全部格式。
 */
object CYLTabBarConfiguration {

    /**
     * [EN] `CYLTabBarConfigurationError` codes (the iOS values). [CN] 错误码（与 iOS 相同）。
     */
    enum class CYLTabBarConfigurationError(val code: Int) {
        FileNotFound(1), UnknownFormat(2), InvalidSyntax(3), NotADictionary(4), Network(5), Empty(6), TooLarge(7), TooDeep(8), NoTabs(9), MainThreadRequired(10), NoPages(11),
        // [EN] Manifests (docs/Configuration-Manifest.md), as on iOS. [CN] 配置清单（docs/Configuration-Manifest.md），与 iOS 相同。
        UnsupportedManifest(12), NotEligible(13), AssetInvalid(14);

        companion object {
            /**
             * [EN] The error of a parser error code (`UnsupportedFormat` is `UnknownFormat`). [CN] 解析器错误码对应的错误（`UnsupportedFormat` 即 `UnknownFormat`）。
             */
            @JvmStatic
            fun of(code: CYLTabBarConfigurationErrorCode): CYLTabBarConfigurationError = entries.first { it.code == code.rawValue }
        }
    }

    class CYLConfigurationException(val error: CYLTabBarConfigurationError, message: String) : Exception(message)

    /**
     * [EN] Resolves image names of a configuration ("system:house", a drawable name, a file path) to drawables. [CN] 把配置中的图片名称解析为 drawable。
     */
    fun interface CYLTabBarImageResolver {
        fun drawable(context: Context, name: String): Drawable?
    }

    /**
     * [EN] The default resolver: a drawable resource by name, or a file path. [CN] 默认解析器：按名称查找 drawable 资源，或文件路径。
     */
    @JvmStatic
    var imageResolver: CYLTabBarImageResolver = CYLTabBarImageResolver { context, name ->
        val resourceName = name.removePrefix("system:").substringBefore('.').replace('-', '_')
        // [EN] Configuration files name images, so the resource is looked up by name. [CN] 配置文件写的是图片名称，因此按名称查找资源。
        @android.annotation.SuppressLint("DiscouragedApi")
        val id = context.resources.getIdentifier(resourceName, "drawable", context.packageName)
        when {
            id != 0 -> ContextCompat.getDrawable(context, id)
            File(name).exists() -> fileDrawable(context, name)
            else -> null
        }
    }

    // [EN] Scaled to the device density from the @2x / @3x suffix, as an asset image. [CN] 与 asset 图片一样，按 @2x / @3x 后缀缩放到设备密度。
    private fun fileDrawable(context: Context, path: String): Drawable? = runCatching {
        val options = android.graphics.BitmapFactory.Options().apply {
            inDensity = densityOfImageName(path)
            inTargetDensity = context.resources.displayMetrics.densityDpi
            inScaled = true
        }
        android.graphics.BitmapFactory.decodeFile(path, options)?.let { android.graphics.drawable.BitmapDrawable(context.resources, it) }
    }.getOrNull()

    /**
     * [EN] An image of a configuration or manifest: an app asset ("asset:Skins/2.1.0/light/home@3x.png", or an asset name with a folder, the forms
     *      manifests and resource routes produce) is read by the library, at the density of its @2x / @3x suffix; any other name goes to
     *      `imageResolver`. So an app resolver (e.g. one that maps "system:" names) does not have to know asset paths.
     * [CN] 配置或清单中的图片：App asset（"asset:Skins/2.1.0/light/home@3x.png"，清单与资源路由生成的形式）由库读取，并按 @2x / @3x 后缀设置
     *      密度；其他名称交给 `imageResolver`。因此 App 的解析器（例如映射 "system:" 名称的解析器）无需了解 asset 路径。
     */
    @JvmStatic
    fun drawable(context: Context, name: String): Drawable? {
        val drawable = namedDrawable(context, name)
        CYLIconSource.mark(drawable, name)
        return drawable
    }

    /**
     * [EN] A plain name as a drawable object, for `-imageForName:` (iOS `UIImage(named:)`, `.automatic`): a copy that is not listed in
     *      `CYLIconSource`, so a resolver that hands out one instance per name does not share the record. "system:" names, paths, URLs and
     *      assets are loaded as by `drawable`.
     * [CN] 供 `-imageForName:` 使用（iOS `UIImage(named:)`，`.automatic`）：普通名称得到不记入 `CYLIconSource` 的副本，即使解析器对同一名称返回同一实例
     *      也不共享记录。"system:" 名称、路径、URL 与 asset 同 `drawable`。
     */
    internal fun automaticDrawable(context: Context, name: String): Drawable? {
        if (name.startsWith("system:") || name.startsWith(CYLResourceRoute.ASSET_PREFIX) || '/' in name) return drawable(context, name)
        val drawable = namedDrawable(context, name) ?: return null
        return drawable.constantState?.newDrawable(context.resources)?.mutate() ?: drawable
    }

    private fun namedDrawable(context: Context, name: String): Drawable? {
        if (name.startsWith(CYLResourceRoute.ASSET_PREFIX)) {
            assetDrawable(context, name.removePrefix(CYLResourceRoute.ASSET_PREFIX))?.let { return it }
        } else if ('/' in name && !name.contains("://") && !File(name).exists()) {
            // [EN] An asset name with a folder (what a manifest gives `CYLTabBarController`, e.g. "Skins/2.1.0/light/home@3x.png").
            // [CN] 带目录的 asset 名称（清单交给 `CYLTabBarController` 的形式，例如 "Skins/2.1.0/light/home@3x.png"）。
            assetDrawable(context, name)?.let { return it }
        }
        return imageResolver.drawable(context, name)
    }

    /**
     * [EN] The density (dpi) of an image file from its @2x / @3x suffix. [CN] 根据 @2x / @3x 后缀得到图片文件的密度（dpi）。
     */
    internal fun densityOfImageName(path: String): Int {
        val scale = Regex("@(\\d)x\\.[A-Za-z]+$").find(path)?.groupValues?.get(1)?.toIntOrNull() ?: 1
        return android.util.DisplayMetrics.DENSITY_MEDIUM * scale
    }

    private fun assetDrawable(context: Context, path: String): Drawable? = runCatching {
        context.assets.open(path).use { stream ->
            val options = android.graphics.BitmapFactory.Options().apply {
                inDensity = densityOfImageName(path)
                inTargetDensity = context.resources.displayMetrics.densityDpi
                inScaled = true
            }
            android.graphics.BitmapFactory.decodeStream(stream, null, options)?.let { android.graphics.drawable.BitmapDrawable(context.resources, it) }
        }
    }.getOrNull()

    const val maximumFileSize = 5 * 1024 * 1024

    /**
     * [EN] `+configurationWithContentsOfFile:error:`: a file path or an asset name. [CN] 文件路径或 asset 名称。
     */
    @JvmStatic
    @Throws(CYLConfigurationException::class)
    fun configurationWithContentsOfFile(context: Context, path: String): Map<String, Any?> {
        val file = File(path)
        val data = when {
            file.isFile -> {
                // [EN] The size is checked before reading, as on iOS. [CN] 与 iOS 一样，读取前先检查大小。
                if (file.length() > maximumFileSize) throw CYLConfigurationException(CYLTabBarConfigurationError.TooLarge, "$path is larger than 5 MB")
                file.readBytes()
            }
            else -> try {
                context.assets.open(path).use { readLimited(it, path) }
            } catch (error: java.io.IOException) {
                throw CYLConfigurationException(CYLTabBarConfigurationError.FileNotFound, "$path: ${error.message}")
            }
        }
        val configuration = parse(data, CYLTabBarConfigurationParser.formatForPathExtension(path.substringAfterLast('/').substringAfterLast('.', "")))
        if (CYLConstants.CYLTabBarControllerLocalization !in configuration) return configuration
        // [EN] A relative `CYLTabBarLocalizationPath` is resolved against this file (or asset). [CN] 相对的 `CYLTabBarLocalizationPath` 相对于本文件（或 asset）。
        val source = if (file.isFile) (file.absoluteFile.parent ?: "") else CYLResourceRoute.ASSET_PREFIX + path.substringBeforeLast('/', "")
        return configuration + (CYLTabBarConfigurationLocalization.FILE_DIRECTORY_KEY to source)
    }

    /**
     * [EN] `+configurationWithRemoteConfigValues:error:`: a configuration from Firebase Remote Config values, without Firebase
     *      (docs/Configuration-File.md, "Firebase Remote Config"), e.g.
     *      `CYLTabBarConfiguration.configurationWithRemoteConfigValues(remoteConfig.all.mapValues { it.value.asString() })`.
     *      Only "CYL…" parameters are read; a nested value is a JSON parameter; `CYLTabBarConfiguration` may hold a whole
     *      configuration file. Throws the parser's error for an invalid value, and `NoTabs` when no tab is left, so the app
     *      keeps the tab bar of its local file (the defaults).
     * [CN] 根据 Firebase Remote Config 的值生成配置，不依赖 Firebase（docs/Configuration-File.md，“Firebase Remote Config”），例如
     *      `CYLTabBarConfiguration.configurationWithRemoteConfigValues(remoteConfig.all.mapValues { it.value.asString() })`。只读取 "CYL…" 参数；
     *      嵌套的值为 JSON 参数；`CYLTabBarConfiguration` 可以存放完整的配置文件。值无效时抛出解析器的错误，没有 Tab 时抛出 `NoTabs`，App 因此保留
     *      本地文件（默认值）中的 TabBar。
     */
    @JvmStatic
    @Throws(CYLConfigurationException::class)
    fun configurationWithRemoteConfigValues(values: Map<String, Any?>): Map<String, Any?> {
        val configuration = try {
            CYLTabBarConfigurationParser.dictionaryWithRemoteConfigValues(values)
        } catch (error: CYLTabBarConfigurationException) {
            throw CYLConfigurationException(CYLTabBarConfigurationError.of(error.code), error.message ?: error.code.name)
        }
        requireTabs(configuration)
        return configuration
    }

    /**
     * [EN] The `versionNumber` of `CYLTabBarControllerConfigurationVersion` in `configuration` (a number, or a numeric string as the
     *      Remote Config REST API writes an int64), or null when it has none.
     * [CN] `configuration` 中 `CYLTabBarControllerConfigurationVersion` 的 `versionNumber`（数字，或 Remote Config REST API 写 int64 时使用的数字字符串），没有时为 null。
     */
    @JvmStatic
    fun versionNumber(configuration: Map<String, Any?>): Long? {
        val number = (configuration[CYLConstants.CYLTabBarControllerConfigurationVersion] as? Map<*, *>)?.get("versionNumber")
        return when (number) {
            is Number -> number.toLong()
            is String -> number.trim().toLongOrNull()
            else -> null
        }
    }

    /**
     * [EN] Throws `NoTabs` when `configuration` has no tab: no value, an empty one (`{}`, `[]`), or a list of empty items (`[{}]`), which
     *      normalization would turn into a tab bar without a tab. Whether a page exists for an item is decided later, by the page lookup. Shared by the Remote Config entry points: a value set alone must have
     *      tabs, and so must the remote values merged over the defaults (`CYLRemoteConfigLoader`).
     * [CN] `configuration` 没有 Tab 时抛出 `NoTabs`：没有值、空值（`{}`、`[]`），或只有空项的列表（`[{}]`），它们经规范化后会得到没有 Tab 的 TabBar。
     *      某一项是否有对应页面由之后的页面查找决定。Remote Config 的各入口共用：单独的一组值必须有 Tab，合并到默认值之上的远程值同样如此
     *      （`CYLRemoteConfigLoader`）。
     */
    @Throws(CYLConfigurationException::class)
    internal fun requireTabs(configuration: Map<String, Any?>) {
        val items = configuration[CYLConstants.CYLTabBarControllerTabBarItemsAttributes]
        val usable = when (items) {
            is Map<*, *> -> items.isNotEmpty()
            is List<*> -> items.any { (it as? Map<*, *>)?.isNotEmpty() == true }
            else -> false
        }
        if (!usable) {
            throw CYLConfigurationException(CYLTabBarConfigurationError.NoTabs,
                "The configuration has no tab: CYLTabBarControllerTabBarItemsAttributes is missing or empty.")
        }
    }

    /**
     * [EN] `+configurationWithRoute:error:`: the configuration file a resource route points to (`CYLResourceRoute`,
     *      docs/Resource-Routes.md), e.g. "bundle:Configurations?name=tabbar" or
     *      "sandbox:Caches/tabbar?name=tabbar&theme=dark&version=2.1&format=json"; `FileNotFound` when it matches no file.
     * [CN] 读取资源路由（`CYLResourceRoute`，docs/Resource-Routes.md）指向的配置文件，例如 "bundle:Configurations?name=tabbar" 或
     *      "sandbox:Caches/tabbar?name=tabbar&theme=dark&version=2.1&format=json"；没有匹配的文件时抛出 `FileNotFound`。
     */
    @JvmStatic
    @Throws(CYLConfigurationException::class)
    fun configurationWithRoute(context: Context, route: String): Map<String, Any?> {
        val path = CYLResourceRoute.pathForRoute(context, route)?.takeIf { it.isNotEmpty() }
            ?: throw CYLConfigurationException(CYLTabBarConfigurationError.FileNotFound, "No configuration file matches the route \"$route\".")
        return configurationWithContentsOfFile(context, path)
    }

    /**
     * [EN] The first of `routes` that leads to a configuration file, as that file's configuration: an ordered list, highest
     *      priority first, like the conditions of a Remote Config template. The usual list is the downloaded file first and the
     *      built-in one after it, `["sandbox:Caches/tabbar?name=tabbar", "bundle:Configurations?name=tabbar"]`: the app
     *      gets the built-in configuration until a download exists, and again when the download is removed. `FileNotFound`
     *      when no route matches a file; another error (a file that cannot be read) moves on to the next route, and when no route
     *      gives a configuration the first such error is thrown (a syntax error is not reported as a missing file).
     * [CN] `routes` 中第一个指向配置文件的路由，返回该文件的配置：有序列表，优先级从高到低，与 Remote Config 模板的条件相同。常见的列表是先下载的文件、
     *      后内置的文件：`["sandbox:Caches/tabbar?name=tabbar", "bundle:Configurations?name=tabbar"]`：下载文件出现之前使用内置配置，下载文件被删除后
     *      也回到内置配置。没有路由匹配文件时抛出 `FileNotFound`；其他错误（无法读取的文件）会继续尝试下一个路由，所有路由都没有给出配置时抛出其中第一个这样的错误（语法错误不会被报告为文件不存在）。
     */
    @JvmStatic
    @Throws(CYLConfigurationException::class)
    fun configurationWithRoutes(context: Context, routes: List<String>): Map<String, Any?> {
        var unreadable: Throwable? = null
        for (route in routes) {
            val result = runCatching { configurationWithRoute(context, route) }
            result.getOrNull()?.let { return it }
            val error = result.exceptionOrNull()
            if (unreadable == null && !(error is CYLConfigurationException && error.error == CYLTabBarConfigurationError.FileNotFound)) unreadable = error
        }
        unreadable?.let { throw it }
        throw CYLConfigurationException(CYLTabBarConfigurationError.FileNotFound, "No configuration file matches the routes $routes.")
    }

    /**
     * [EN] Where the configuration of `routes` comes from (`CYLResourceRoute.Source`): the source of the first route that
     *      leads to a readable configuration file, or null when none does. The same order as `configurationWithRoutes`.
     * [CN] `routes` 的配置来自哪里（`CYLResourceRoute.Source`）：第一个指向可读取配置文件的路由的来源，没有时为 null。顺序与 `configurationWithRoutes` 相同。
     */
    @JvmStatic
    fun sourceOfRoutes(context: Context, routes: List<String>): CYLResourceRoute.Source? = routes.firstOrNull { route ->
        runCatching { configurationWithRoute(context, route) }.isSuccess
    }?.let { CYLResourceRoute.locationForRoute(context, it)?.source }

    /**
     * [EN] `CYLTabBarControllerConfigurationRoute`: a route, or an ordered list of routes (`configurationWithRoutes`); the routed
     *      file's keys, then the other keys of `configuration` over them; a route that matches no file is logged and ignored,
     *      as on iOS.
     * [CN] `CYLTabBarControllerConfigurationRoute`：一个路由，或有序的路由列表（`configurationWithRoutes`）；先取路由指向文件中的键，再用 `configuration`
     *      中的其他键覆盖；没有匹配文件的路由会打印日志并被忽略，与 iOS 相同。
     */
    @JvmStatic
    fun withRoutedFile(context: Context, configuration: Map<String, Any?>): Map<String, Any?> {
        val withManifest = withManifest(context, configuration)
        if (withManifest !== configuration) return withRoutedFile(context, withManifest)
        val route = configuration[CYLConstants.CYLTabBarControllerConfigurationRoute] ?: return configuration
        val rest = configuration - CYLConstants.CYLTabBarControllerConfigurationRoute
        val routes = when (route) {
            is String -> listOf(route)
            is List<*> -> route.filterIsInstance<String>()
            else -> emptyList()
        }
        val file = runCatching { configurationWithRoutes(context, routes) }.getOrNull()
        if (file == null) {
            android.util.Log.w("CYLTabBarController", "configuration: invalid ${CYLConstants.CYLTabBarControllerConfigurationRoute}: $route")
            return rest
        }
        return file + rest
    }

    /**
     * [EN] `CYLTabBarControllerManifestRoute`: a manifest the app may use, as a configuration, under the other keys. [CN] 本 App 可以使用的清单，转换为配置，再由其他键覆盖。
     */
    private fun withManifest(context: Context, configuration: Map<String, Any?>): Map<String, Any?> {
        val route = configuration[CYLConstants.CYLTabBarControllerManifestRoute] ?: return configuration
        val rest = configuration - CYLConstants.CYLTabBarControllerManifestRoute
        val manifest = (route as? String)?.let { runCatching { CYLTabBarManifest.manifestWithRoute(context, it) }.getOrNull() }?.takeIf { it.isEligible() }
        if (manifest == null) {
            android.util.Log.w("CYLTabBarController", "configuration: invalid ${CYLConstants.CYLTabBarControllerManifestRoute}: $route")
            return rest
        }
        return manifest.configuration() + rest
    }

    /**
     * [EN] Reads at most 5 MB (API 23: no `readNBytes`). [CN] 最多读取 5 MB（API 23 没有 `readNBytes`）。
     */
    private fun readLimited(stream: java.io.InputStream, name: String): ByteArray {
        val output = java.io.ByteArrayOutputStream()
        val buffer = ByteArray(64 * 1024)
        while (true) {
            val count = stream.read(buffer)
            if (count < 0) break
            output.write(buffer, 0, count)
            if (output.size() > maximumFileSize) throw CYLConfigurationException(CYLTabBarConfigurationError.TooLarge, "$name is larger than 5 MB")
        }
        return output.toByteArray()
    }

    /**
     * [EN] Parses configuration data with `CYLTabBarConfigurationParser` (`Unknown`: detected from the content), then refuses
     *      what holds no tab (an HTML page, an empty dictionary), as the iOS category does.
     * [CN] 用 `CYLTabBarConfigurationParser` 解析配置数据（`Unknown` 时按内容判断），然后像 iOS 一样拒绝没有 Tab 的内容（HTML 页面、空字典）。
     */
    @JvmStatic
    @Throws(CYLConfigurationException::class)
    fun parse(data: ByteArray, format: CYLTabBarConfigurationFormat): Map<String, Any?> {
        val head = String(data, 0, minOf(data.size, 256), Charsets.UTF_8).trimStart('\uFEFF', ' ', '\n', '\r', '\t').lowercase()
        if (head.startsWith("<!doctype html") || head.startsWith("<html")) {
            throw CYLConfigurationException(CYLTabBarConfigurationError.NoTabs, "an HTML page, not a configuration")
        }
        val root = try {
            CYLTabBarConfigurationParser.dictionaryWithData(data, format)
        } catch (error: CYLTabBarConfigurationException) {
            throw CYLConfigurationException(CYLTabBarConfigurationError.of(error.code), error.message ?: error.code.name)
        }
        if (root.isEmpty()) throw CYLConfigurationException(CYLTabBarConfigurationError.NoTabs, "no tab in the configuration")
        return root
    }

    /**
     * [EN] Parses a configuration text in one of the `tabpages` formats. [CN] 按 `tabpages` 的格式解析配置文本。
     */
    @JvmStatic
    @Throws(CYLConfigurationException::class)
    fun parse(text: String, format: com.cyl.tabbar.pages.TabConfigurationFormat): Map<String, Any?> = parse(text.toByteArray(Charsets.UTF_8), when (format.name.lowercase()) {
        "json" -> CYLTabBarConfigurationFormat.JSON
        "plist", "propertylist" -> CYLTabBarConfigurationFormat.PropertyList
        "properties" -> CYLTabBarConfigurationFormat.Properties
        else -> CYLTabBarConfigurationFormat.Unknown
    })

    /**
     * [EN] `+loadConfigurationWithURL:completion:`: downloads on a background thread (15 s timeout), completes on the main thread. [CN] 后台线程下载（15 秒超时），主线程回调。
     */
    @JvmStatic
    fun loadConfigurationWithURL(url: String, completion: (Map<String, Any?>?, CYLConfigurationException?) -> Unit) =
        loadConfigurationWithURLRequest(CYLURLRequest(url), completion)

    /**
     * [EN] `NSURLRequest` for the configuration loaders: the URL, the timeout (seconds, default 15), the HTTP headers, the
     *      method and whether the HTTP cache may answer.
     * [CN] 配置加载使用的 `NSURLRequest`：URL、超时（秒，默认 15）、HTTP 头、方法，以及是否允许使用 HTTP 缓存。
     */
    data class CYLURLRequest @JvmOverloads constructor(
        val url: String,
        val timeoutInterval: Double = 15.0,
        val allHTTPHeaderFields: Map<String, String> = emptyMap(),
        val httpMethod: String = "GET",
        val allowsCache: Boolean = true,
    )

    /**
     * [EN] `+loadConfigurationWithURLRequest:completion:`: like `loadConfigurationWithURL` with your own request; the completion runs on the main thread. [CN] 使用自己的请求加载配置；回调在主线程执行。
     */
    fun loadConfigurationWithURLRequest(request: CYLURLRequest, completion: (Map<String, Any?>?, CYLConfigurationException?) -> Unit) {
        val main = Handler(Looper.getMainLooper())
        val url = request.url
        Thread {
            var result: Map<String, Any?>? = null
            var failure: CYLConfigurationException? = null
            try {
                val connection = java.net.URI(url).toURL().openConnection() as HttpURLConnection
                val timeout = (request.timeoutInterval.takeIf { it > 0 && it.isFinite() } ?: 15.0) * 1000
                connection.connectTimeout = timeout.toInt()
                connection.readTimeout = timeout.toInt()
                connection.requestMethod = request.httpMethod
                connection.useCaches = request.allowsCache
                request.allHTTPHeaderFields.forEach { (name, value) -> connection.setRequestProperty(name, value) }
                try {
                    if (connection.responseCode !in 200..299) throw CYLConfigurationException(CYLTabBarConfigurationError.Network, "HTTP ${connection.responseCode}")
                    val bytes = connection.inputStream.use { it.readBytes() }
                    if (bytes.size > maximumFileSize) throw CYLConfigurationException(CYLTabBarConfigurationError.TooLarge, "the response is larger than 5 MB")
                    // [EN] The format: the URL's extension, then the HTTP Content-Type, then the content (the parser sniffs it). [CN] 格式：URL 扩展名，然后 HTTP Content-Type，然后内容（由解析器判断）。
                    val byExtension = CYLTabBarConfigurationParser.formatForPathExtension(java.net.URI(url).path.orEmpty().substringAfterLast('/').substringAfterLast('.', ""))
                    val format = if (byExtension != CYLTabBarConfigurationFormat.Unknown) byExtension else CYLTabBarConfigurationParser.formatForMIMEType(connection.contentType)
                    result = parse(bytes, format)
                } finally {
                    connection.disconnect()
                }
            } catch (error: CYLConfigurationException) {
                failure = error
            } catch (error: Exception) {
                failure = CYLConfigurationException(CYLTabBarConfigurationError.Network, error.message ?: "network error")
            }
            main.post { completion(result, failure) }
        }.start()
    }

    // MARK: - Value conversions 值转换

    /**
     * [EN] "{a, b, c, d}", [a, b, c, d] or {top:, left:, bottom:, right:}. [CN] 边距的三种写法。
     */
    @JvmStatic
    fun edgeInsetsValue(value: Any?): CYLEdgeInsets? {
        val numbers = numbers(value, 4, listOf("top", "left", "bottom", "right")) ?: return null
        return CYLEdgeInsets(numbers[0], numbers[1], numbers[2], numbers[3])
    }

    @JvmStatic
    fun offsetValue(value: Any?): CYLOffset? = numbers(value, 2, listOf("horizontal", "vertical"))?.let { CYLOffset(it[0], it[1]) }

    @JvmStatic
    fun sizeValue(value: Any?): CYLSize? = numbers(value, 2, listOf("width", "height"))?.let { CYLSize(it[0], it[1]) }

    /**
     * [EN] A tap animation name ("none", "scale", "zoomIn", "bounce", "bounceWithFireworks", "rotation", "flip", "fume") or
     *      its number, as `CYLTabBarControllerTabButtonTapAnimation` on iOS; null when it is neither.
     * [CN] 点击动画名称（"none"、"scale"、"zoomIn"、"bounce"、"bounceWithFireworks"、"rotation"、"flip"、"fume"）或其数字，与 iOS 的
     *      `CYLTabBarControllerTabButtonTapAnimation` 相同；两者都不是时返回 null。
     */
    @JvmStatic
    fun tapAnimationValue(value: Any?): CYLEnums.CYLTabButtonTapAnimationType? {
        val names = listOf("none", "scale", "zoomin", "bounce", "bouncewithfireworks", "rotation", "flip", "fume")
        val index = when (value) {
            is String -> names.indexOf(value.trim().lowercase())
            is Number -> value.toInt().takeIf { it in names.indices } ?: -1
            else -> -1
        }
        return CYLEnums.CYLTabButtonTapAnimationType.values().firstOrNull { it.rawValue == index && index >= 0 }
    }

    /**
     * [EN] "#RGB", "#RRGGBB" or "#RRGGBBAA" (the iOS order). [CN] 三种十六进制写法（与 iOS 相同的顺序）。
     */
    @JvmStatic
    fun colorValue(value: Any?): Int? {
        val text = (value as? String)?.trim()?.removePrefix("#") ?: return value as? Int
        return try {
            when (text.length) {
                3 -> Color.parseColor("#" + text.map { "$it$it" }.joinToString(""))
                6 -> Color.parseColor("#$text")
                8 -> Color.parseColor("#" + text.substring(6, 8) + text.substring(0, 6))
                else -> null
            }
        } catch (error: IllegalArgumentException) {
            null
        }
    }

    private fun numbers(value: Any?, count: Int, keys: List<String>): List<Float>? {
        val parts: List<Any?> = when (value) {
            is String -> value.trim().removePrefix("{").removeSuffix("}").split(",", " ").filter { it.isNotBlank() }
            is List<*> -> value
            is Map<*, *> -> keys.map { key -> value.entries.firstOrNull { it.key.toString().equals(key, true) }?.value }
            else -> return null
        }
        if (parts.size != count) return null
        val numbers = parts.mapNotNull { part -> if (part is Number) part.toFloat() else part.toString().trim().toFloatOrNull() }
        return if (numbers.size == count && numbers.all { it.isFinite() }) numbers else null
    }

    /**
     * [EN] Icon rendering modes (#787). [CN] 图标渲染方式（#787）。
     */
    const val ICON_RENDERING_TEMPLATE = "template"
    const val ICON_RENDERING_ORIGINAL = "original"
    private val iconRenderingModes = setOf(ICON_RENDERING_TEMPLATE, ICON_RENDERING_ORIGINAL, "automatic")

    /**
     * [EN] `CYLTabBarItemIconRenderingMode` (#787), lowercased; null when not one of the three. [CN] 转为小写的渲染方式；不是三者之一时为 null。
     */
    @JvmStatic
    fun iconRenderingModeValue(value: Any?): String? = (value as? String)?.lowercase()?.takeIf { it in iconRenderingModes }

    /**
     * [EN] A BOOL: true / false, yes / no, 1 / 0. [CN] 布尔值。
     */
    @JvmStatic
    fun boolValue(value: Any?): Boolean? = when (value) {
        is Boolean -> value
        is Number -> value.toInt() != 0
        is String -> when (value.trim().lowercase()) { "true", "yes", "1" -> true; "false", "no", "0" -> false; else -> null }
        else -> null
    }

    /**
     * [EN] `+cyl_normalizedConfiguration:`: the iOS normalization that applies on Android: null values removed, a
     *      single tab dictionary wrapped in a list, non-dictionary tabs replaced by placeholders, platforms / minimum
     *      version exclusion (marked with `_CYLTabBarItemExcluded`), duplicate identifiers renamed, the style name,
     *      the lookup order and the automatic flag. Values stay as given; `CYLTabBarController` converts them.
     * [CN] Android 上适用的 iOS 规范化：去掉 null、单个 Tab 字典包装为数组、非字典 Tab 替换为占位、平台 / 最低版本排除（标记
     *      `_CYLTabBarItemExcluded`）、重复标识重命名、样式名称、查找顺序与自动注册开关。值原样保留，由 `CYLTabBarController` 转换。
     */
    @JvmStatic
    @JvmOverloads
    fun cyl_normalizedConfiguration(configuration: Map<String, Any?>, platform: String = "android", appVersion: String? = null, darkMode: Boolean = false): Map<String, Any?> {
        val normalized = LinkedHashMap<String, Any?>()
        for ((key, value) in configuration) if (value != null) normalized[key] = value
        // [EN] Skins: the "@name" values of the tabs take the first skin's values (`CYLTabBarConfigurationTheme`). [CN] 皮肤：Tab 中的 "@name" 值取首个皮肤的值（`CYLTabBarConfigurationTheme`）。
        val themes = if (normalized.containsKey(CYLConstants.CYLTabBarControllerThemes)) CYLConfigurationThemes.info(normalized, darkMode) else null
        val initialValues = themes?.values?.get(themes.initial)
        val itemReferences = ArrayList<Map<String, String>>()
        val items: List<Any?> = when (val value = normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes]) {
            is List<*> -> value
            is Map<*, *> -> listOf(value)
            null -> emptyList()
            else -> emptyList()
        }
        val seen = HashSet<String>()
        val iconDefaults = iconDefaults(normalized)
        normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] = items.map { item ->
            val references = LinkedHashMap<String, String>()
            itemReferences += references
            val raw = (item as? Map<*, *>)?.entries?.associate { it.key.toString() to it.value } ?: return@map emptyMap<String, Any?>()
            // [EN] FIX: issue #787 — the bar's icon defaults, for a tab without its own. [CN] TabBar 的图标默认值，用于没有单独设置的 Tab。
            val attributes = (if (initialValues != null) CYLConfigurationThemes.resolve(iconDefaults + raw, initialValues, references) else iconDefaults + raw).toMutableMap()
            normalizeIconRenderingMode(attributes)
            val tab = com.cyl.tabbar.pages.TabItem(attributes)
            val reason = TabConfiguration.exclusionReason(tab, platform, appVersion)
            if (reason != null) {
                return@map mapOf(EXCLUDED_KEY to true, EXCLUSION_REASON_KEY to reason,
                    CYLConstants.CYLTabBarItemTitle to attributes[CYLConstants.CYLTabBarItemTitle],
                    CYLConstants.CYLTabBarItemIdentifier to attributes[CYLConstants.CYLTabBarItemIdentifier],
                    CYLConstants.CYLTabBarItemPageIdentifier to attributes[CYLConstants.CYLTabBarItemPageIdentifier])
            }
            (attributes[CYLConstants.CYLTabBarItemIdentifier] as? String)?.let {
                val unique = uniqueIdentifier(it, seen)
                attributes[CYLConstants.CYLTabBarItemIdentifier] = unique
                // [EN] A renamed duplicate is not the app's own identifier: it does not allow reordering. [CN] 重命名的重复标识不是 App 自己给的标识：不允许排序。
                if (unique != it) attributes[RENAMED_IDENTIFIER_KEY] = unique
            }
            attributes
        }
        normalized[CYLConstants.CYLTabBarControllerPageLookupOrder] =
            TabConfiguration.lookupOrder(normalized[CYLConstants.CYLTabBarControllerPageLookupOrder], normalized[CYLConstants.CYLTabBarControllerAutomaticPageRegistration])
        (normalized[CYLConstants.CYLTabBarControllerStyleType] as? String)?.let { normalized[CYLConstants.CYLTabBarControllerStyleType] = CYLEnums.CYLTabBarStyleType.fromName(it) }
        if (themes != null) {
            @Suppress("UNCHECKED_CAST")
            CYLConfigurationThemes.finish(themes, normalized[CYLConstants.CYLTabBarControllerTabBarItemsAttributes] as List<Map<String, Any?>>, itemReferences)
            normalized[CYLConfigurationThemes.INFO_KEY] = themes
        }
        return normalized
    }

    /**
     * [EN] `CYLTabBarItemIconRenderingMode` lowercased, or removed with a warning when unknown (#787). [CN] 渲染方式转为小写；未知值输出警告并移除（#787）。
     */
    private fun normalizeIconRenderingMode(attributes: MutableMap<String, Any?>) {
        val mode = attributes[CYLConstants.CYLTabBarItemIconRenderingMode] ?: return
        val valid = iconRenderingModeValue(mode)
        if (valid != null) {
            attributes[CYLConstants.CYLTabBarItemIconRenderingMode] = valid
        } else {
            android.util.Log.w("CYLTabBarController", "configuration: invalid ${CYLConstants.CYLTabBarItemIconRenderingMode}: $mode")
            attributes.remove(CYLConstants.CYLTabBarItemIconRenderingMode)
        }
    }

    /**
     * [EN] `identifier`, or "identifier-2", "-3"... when `seen` has it; added to `seen`. [CN] `identifier`，已在 `seen` 中时为 "identifier-2"、"-3"……；并加入 `seen`。
     */
    private fun uniqueIdentifier(identifier: String, seen: MutableSet<String>): String {
        var unique = identifier
        var n = 2
        while (!seen.add(unique)) {
            unique = "$identifier-$n"
            n++
        }
        return unique
    }

    /**
     * [EN] The tab bar's icon keys (#787) as tab keys. [CN] TabBar 的图标键（#787），转为 Tab 的键。
     */
    private fun iconDefaults(configuration: Map<String, Any?>): Map<String, Any?> = listOf(
        CYLConstants.CYLTabBarControllerIconRenderingMode to CYLConstants.CYLTabBarItemIconRenderingMode,
        CYLConstants.CYLTabBarControllerIconColor to CYLConstants.CYLTabBarItemIconColor,
        CYLConstants.CYLTabBarControllerSelectedIconColor to CYLConstants.CYLTabBarItemSelectedIconColor,
    ).mapNotNull { (barKey, itemKey) -> configuration[barKey]?.let { itemKey to it } }.toMap()

    /**
     * [EN] Set on a tab whose repeated identifier was renamed, to the new one: it counts while the tab still has that identifier. [CN] 在重复标识被重命名的 Tab 上设为新标识：只在该 Tab 仍使用此标识时有效。
     */
    internal const val RENAMED_IDENTIFIER_KEY = "cyl_identifierRenamed"
    const val EXCLUDED_KEY = "_CYLTabBarItemExcluded"
    const val EXCLUSION_REASON_KEY = "_CYLTabBarItemExclusionReason"
}
