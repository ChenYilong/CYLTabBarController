package com.cyl.tabbar.example.remoteconfig

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.cyl.tabbar.CYLFirebaseRemoteConfigMapper
import com.cyl.tabbar.CYLRemoteConfigPayload
import com.cyl.tabbar.CYLRemoteConfigSource
import org.json.JSONObject
import java.util.concurrent.CopyOnWriteArrayList

/**
 * [EN] A fake Remote Config SERVER, local to the device, so the demo shows delivery without a Firebase project. It owns the "published"
 *      template (a Remote Config template, `{"parameters": {...}}`) in its own SharedPreferences, seeded from `RemoteConfigDemo/template.json`;
 *      the app never reads it directly, only through [FakeServer] (a `CYLRemoteConfigSource`), like a network. [publish] is the console's
 *      "Publish" button: it changes the skin parameter, raises the version and tells the subscribers (the real-time listener). It can be driven
 *      from outside the app (launch extras `CYLFakePublish`, `CYLFakeOffline`; broadcast `ACTION_PUBLISH`), so scripts can publish.
 * [CN] 本机上的 fake Remote Config「服务器」，使演示无需 Firebase 项目也能展示下发。它在自己的 SharedPreferences 中保存「已发布」的模板
 *      （Remote Config 模板，`{"parameters": {...}}`），以 `RemoteConfigDemo/template.json` 为初始内容；App 从不直接读取它，只通过 [FakeServer]
 *      （一个 `CYLRemoteConfigSource`）读取，就像走网络一样。[publish] 即控制台的“Publish”按钮：修改皮肤参数、版本加一并通知订阅者（实时监听）。
 *      也可以从 App 外部驱动（启动 extra `CYLFakePublish`、`CYLFakeOffline`；广播 `ACTION_PUBLISH`），脚本因此可以发布。
 */
object FakeRemoteConfigBackend {
    const val ACTION_PUBLISH = "com.cyl.tabbar.example.remoteconfig.FAKE_PUBLISH"
    const val SKIN_KEY = "CYLTabBarControllerThemeIdentifier"
    const val FOLLOWS_SYSTEM_KEY = "CYLDemoThemeFollowsSystem"
    /** [EN] The simulated network time of a fetch. [CN] 一次拉取模拟的网络耗时。 */
    const val LATENCY_MILLIS = 600L

    private const val TEMPLATE = "template"
    private const val VERSION = "version"
    private const val OFFLINE = "offline"

    private val subscribers = CopyOnWriteArrayList<(Int) -> Unit>()
    private val main = Handler(Looper.getMainLooper())

    /** [EN] The version the last successful fetch returned (the client shows it next to its active version). [CN] 最近一次成功拉取返回的版本。 */
    @Volatile var lastFetchedVersion: Int = 0
        private set

    private fun preferences(context: Context) = context.applicationContext.getSharedPreferences("CYLFakeRemoteConfigServer", Context.MODE_PRIVATE)

    private fun seed(context: Context) = context.assets.open("RemoteConfigDemo/template.json").bufferedReader().use { it.readText() }

    @Synchronized
    fun template(context: Context): String = preferences(context).getString(TEMPLATE, null) ?: seed(context)

    @Synchronized
    fun version(context: Context): Int = preferences(context).getInt(VERSION, 1)

    /** [EN] The skin the server currently publishes. [CN] 服务器当前发布的皮肤。 */
    fun skin(context: Context): String = publishedValue(template(context), SKIN_KEY).orEmpty()

    fun isOffline(context: Context): Boolean = preferences(context).getBoolean(OFFLINE, false)

    fun setOffline(context: Context, offline: Boolean) {
        preferences(context).edit().putBoolean(OFFLINE, offline).commit()
    }

    /** [EN] The console's Publish: a new template version with this skin (and, when given, the follow-system switch). [CN] 控制台的发布：带有该皮肤（以及给出时的跟随系统开关）的新模板版本。 */
    @Synchronized
    fun publish(context: Context, skin: String, followsSystem: Boolean? = null): Int {
        val next = version(context) + 1
        val template = withPublished(template(context), skin, followsSystem)
        // [EN] `commit`: a script force-stops the app right after publishing. [CN] 用 `commit`：脚本发布后会立即强制停止 App。
        preferences(context).edit().putString(TEMPLATE, template).putInt(VERSION, next).commit()
        main.post { subscribers.forEach { it(next) } }
        return next
    }

    /** [EN] Back to the template of the app, version 1. [CN] 回到 App 内的模板，版本 1。 */
    @Synchronized
    fun reset(context: Context) {
        preferences(context).edit().clear().commit()
    }

    fun subscribe(listener: (Int) -> Unit) { subscribers += listener }
    fun unsubscribe(listener: (Int) -> Unit) { subscribers -= listener }

    @Synchronized
    internal fun fetchNow(context: Context): Pair<Int, String> {
        if (isOffline(context)) throw java.io.IOException("The fake server is offline.")
        val version = version(context)
        lastFetchedVersion = version
        return version to template(context)
    }

    /** [EN] The template with the skin parameter set (and the follow-system one, a BOOLEAN, when given). Pure, so it can be tested. [CN] 设置了皮肤参数（以及给出时的跟随系统参数，BOOLEAN）的模板。纯函数，便于测试。 */
    fun withPublished(template: String, skin: String, followsSystem: Boolean? = null): String {
        val root = JSONObject(template)
        val parameters = root.getJSONObject("parameters")
        parameters.put(SKIN_KEY, JSONObject().put("defaultValue", JSONObject().put("value", skin)).put("valueType", "STRING"))
        if (followsSystem != null) {
            parameters.put(FOLLOWS_SYSTEM_KEY, JSONObject().put("defaultValue", JSONObject().put("value", followsSystem.toString())).put("valueType", "BOOLEAN"))
        }
        return root.toString(2)
    }

    /**
     * [EN] The console's "Publish a badge": a new template version whose tab `identifier` has `CYLTabBarItemBadgeValue` = `value` ("" none,
     *      "dot" a red dot, else the text) in the items parameter (`CYLTabBarControllerTabBarItemsAttributes`, a JSON string).
     * [CN] 控制台的“发布角标”：新的模板版本，其中条目参数（`CYLTabBarControllerTabBarItemsAttributes`，JSON 字符串）里标识为 `identifier` 的 Tab 的
     *      `CYLTabBarItemBadgeValue` 为 `value`（"" 无，"dot" 红点，其他为文字）。
     */
    @Synchronized
    fun publishBadge(context: Context, identifier: String, value: String): Int {
        val next = version(context) + 1
        preferences(context).edit().putString(TEMPLATE, withBadge(template(context), identifier, value)).putInt(VERSION, next).commit()
        main.post { subscribers.forEach { it(next) } }
        return next
    }

    /** [EN] The template with the badge of one tab set. Pure, so it can be tested. [CN] 设置了一个 Tab 角标的模板。纯函数，便于测试。 */
    fun withBadge(template: String, identifier: String, value: String): String {
        val root = JSONObject(template)
        val parameter = root.getJSONObject("parameters").optJSONObject(ITEMS_KEY) ?: return template
        val defaultValue = parameter.getJSONObject("defaultValue")
        val items = org.json.JSONArray(defaultValue.getString("value"))
        for (index in 0 until items.length()) {
            val item = items.getJSONObject(index)
            if (item.optString("CYLTabBarItemIdentifier") == identifier) item.put(BADGE_KEY, value)
        }
        defaultValue.put("value", items.toString())
        return root.toString(2)
    }

    /** [EN] The published badge of a tab, or null. [CN] 已发布的某个 Tab 的角标，没有时为 null。 */
    fun badge(context: Context, identifier: String): String? {
        val items = publishedValue(template(context), ITEMS_KEY) ?: return null
        val array = org.json.JSONArray(items)
        return (0 until array.length()).map { array.getJSONObject(it) }.firstOrNull { it.optString("CYLTabBarItemIdentifier") == identifier }?.optString(BADGE_KEY, null)
    }

    const val ITEMS_KEY = "CYLTabBarControllerTabBarItemsAttributes"
    const val BADGE_KEY = "CYLTabBarItemBadgeValue"

    /** [EN] One published parameter's value, or null. [CN] 一个已发布参数的值，没有时为 null。 */
    fun publishedValue(template: String, key: String): String? =
        JSONObject(template).optJSONObject("parameters")?.optJSONObject(key)?.optJSONObject("defaultValue")?.opt("value")?.toString()
}

/**
 * [EN] The client's way to the fake server: a `CYLRemoteConfigSource`, so the app reads it exactly as it would a Firebase project. The
 *      fetch takes [FakeRemoteConfigBackend.LATENCY_MILLIS] and fails while the server is offline.
 * [CN] 客户端通向 fake 服务器的途径：一个 `CYLRemoteConfigSource`，因此 App 读取它的方式与读取 Firebase 项目完全一致。拉取耗时
 *      [FakeRemoteConfigBackend.LATENCY_MILLIS]，服务器离线时失败。
 */
class FakeServer(private val context: Context) : CYLRemoteConfigSource {
    override val identifier: String = CYLFirebaseRemoteConfigMapper.IDENTIFIER

    override fun fetch(completion: (CYLRemoteConfigPayload?, Throwable?) -> Unit) {
        Thread {
            try {
                Thread.sleep(FakeRemoteConfigBackend.LATENCY_MILLIS)
                val (_, template) = FakeRemoteConfigBackend.fetchNow(context)
                completion(RemoteConfigSources.payloadFromTemplate(template), null)
            } catch (error: Exception) {
                completion(null, error)
            }
        }.start()
    }
}
