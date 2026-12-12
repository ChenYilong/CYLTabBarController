package com.cyl.tabbar.example.remoteconfig

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * [EN] What the skin demo remembers between launches, in its own SharedPreferences: the remote values that were ACTIVATED (the tab bar of the
 *      next launch starts from them, so it never shows the bundled skin first) and the ones FETCHED for the next launch (pending). Only the
 *      two parameters are kept: the skin to use and the skins themselves; the tab titles stay the bundled ones.
 * [CN] 皮肤演示在两次启动之间记住的内容，保存在自己的 SharedPreferences 中：已「激活」的远程值（下次启动的 TabBar 从它开始，因此不会先显示内置皮肤），
 *      以及为下次启动「已拉取」的值（待生效）。只保存两个参数：使用哪个皮肤、皮肤本身；Tab 标题保持内置的。
 */
class SkinStore(context: Context) {
    private val preferences = context.applicationContext.getSharedPreferences("CYLRemoteConfigSkinDemo", Context.MODE_PRIVATE)

    fun active(): Map<String, Any?>? = read(ACTIVE)
    fun pending(): Map<String, Any?>? = read(PENDING)
    fun saveActive(overlay: Map<String, Any?>) = write(ACTIVE, overlay)
    fun savePending(overlay: Map<String, Any?>) = write(PENDING, overlay)

    /** [EN] Makes the pending values the active ones (next launch). Returns whether there were any. [CN] 把待生效的值变为已激活的值（下次启动）。返回是否存在。 */
    fun promotePending(): Boolean {
        val pending = pending() ?: return false
        saveActive(pending)
        preferences.edit().remove(PENDING).apply()
        return true
    }

    /** [EN] The console's "follow system" switch: whether a publish also carries `CYLDemoThemeFollowsSystem`. [CN] 控制台的“跟随系统”开关：发布时是否同时带上 `CYLDemoThemeFollowsSystem`。 */
    var publishFollows: Boolean
        get() = preferences.getBoolean("publishFollows", false)
        set(value) { preferences.edit().putBoolean("publishFollows", value).commit() }

    /** [EN] The real-time switch: whether a published version is fetched and activated at once. Default on. [CN] 实时开关：发布的版本是否立即拉取并激活。默认开启。 */
    var realtime: Boolean
        get() = preferences.getBoolean("realtime", true)
        set(value) { preferences.edit().putBoolean("realtime", value).commit() }

    fun clear() = preferences.edit().remove(ACTIVE).remove(PENDING).commit()

    private fun read(key: String): Map<String, Any?>? {
        val text = preferences.getString(key, null) ?: return null
        return try { toMap(JSONObject(text)) } catch (_: Exception) { null }
    }

    // [EN] `commit`, not `apply`: the demo is force-stopped in the test right after, and the next launch must find the value. [CN] 用 `commit` 而非 `apply`：测试中紧接着强制停止，下次启动必须读到该值。
    private fun write(key: String, overlay: Map<String, Any?>) {
        preferences.edit().putString(key, JSONObject(overlay).toString()).commit()
    }

    companion object {
        private const val ACTIVE = "active"
        private const val PENDING = "pending"
        const val THEME_IDENTIFIER = "CYLTabBarControllerThemeIdentifier"
        const val THEMES = "CYLTabBarControllerThemes"
        /** [EN] Parameter of the follow-system switch (a BOOLEAN). [CN] 跟随系统开关的参数（BOOLEAN）。 */
        const val FOLLOWS_SYSTEM = "CYLDemoThemeFollowsSystem"
        /** [EN] Not a parameter: the server version the values came from, kept with them. [CN] 不是参数：值所属的服务器版本，与值一起保存。 */
        const val FETCHED_VERSION = "CYLDemoFetchedVersion"
        val KEYS = listOf(
            THEME_IDENTIFIER,
            THEMES,
            FOLLOWS_SYSTEM,
        )

        /**
         * [EN] Not a parameter: the badges of the remote tabs, by tab identifier (`CYLTabBarItemBadgeValue` and `CYLTabBarItemBadgeAttributes`
         *      only; the remote titles are not used, the tabs stay the bundled ones).
         * [CN] 不是参数：远程 Tab 的角标，按 Tab 标识保存（只取 `CYLTabBarItemBadgeValue` 与 `CYLTabBarItemBadgeAttributes`；不使用远程标题，Tab 保持内置的）。
         */
        const val BADGES = "CYLDemoTabBadges"
        val BADGE_KEYS = listOf("CYLTabBarItemBadgeValue", "CYLTabBarItemBadgeAttributes")

        /** [EN] The skin parameters and the tab badges of a loaded configuration. [CN] 已加载配置中的皮肤参数与 Tab 角标。 */
        fun overlayOf(configuration: Map<String, Any?>): Map<String, Any?> =
            KEYS.mapNotNull { key -> configuration[key]?.let { key to it } }.toMap() +
                (badgesOf(configuration).takeIf { it.isNotEmpty() }?.let { mapOf(BADGES to it) } ?: emptyMap())

        /** [EN] Tab identifier -> its badge keys, for the tabs that have one. [CN] Tab 标识 -> 其角标键，只含有角标的 Tab。 */
        fun badgesOf(configuration: Map<String, Any?>): Map<String, Map<String, Any?>> =
            (configuration["CYLTabBarControllerTabBarItemsAttributes"] as? List<*>).orEmpty().filterIsInstance<Map<*, *>>().mapNotNull { item ->
                val identifier = item["CYLTabBarItemIdentifier"] as? String ?: return@mapNotNull null
                val badge = BADGE_KEYS.mapNotNull { key -> item[key]?.let { key to it } }.toMap()
                if (badge.isEmpty()) null else identifier to badge
            }.toMap()

        fun toMap(json: JSONObject): Map<String, Any?> = json.keys().asSequence().associateWith { toValue(json.get(it)) }
        private fun toList(json: JSONArray): List<Any?> = (0 until json.length()).map { toValue(json.get(it)) }
        private fun toValue(value: Any?): Any? = when (value) {
            is JSONObject -> toMap(value)
            is JSONArray -> toList(value)
            JSONObject.NULL -> null
            else -> value
        }
    }
}
