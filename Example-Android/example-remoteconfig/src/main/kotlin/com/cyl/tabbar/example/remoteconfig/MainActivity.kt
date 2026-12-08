package com.cyl.tabbar.example.remoteconfig

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.os.Bundle
import android.util.Log
import androidx.core.content.ContextCompat
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLRemoteConfigLoader
import com.cyl.tabbar.CYLRemoteConfigSource
import com.cyl.tabbar.CYLRemoteConfigResult
import com.cyl.tabbar.CYLTabBarConfiguration
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarPageRegistry
import com.cyl.tabbar.CYLThemeManager
import com.cyl.tabbar.demo.DemoPages
import com.cyl.tabbar.demo.DemoTabBarActivity
import com.cyl.tabbar.demo.DemoTheme
import com.google.firebase.remoteconfig.ConfigUpdateListenerRegistration

/**
 * [EN] The skin demo: what Remote Config is for is changing how the app looks without a release. The skins are the iOS example's (`DemoTheme.all`,
 *      17 of them, see [Skins]); WHICH one is shown, and whether dark mode picks "Dark", is decided by two remote parameters
 *      (`CYLTabBarControllerThemeIdentifier`, `CYLDemoThemeFollowsSystem`). There is no skin picker in the app: the picker is the FAKE CONSOLE
 *      (the page's lower half) that publishes to a fake Remote Config server on the device ([FakeRemoteConfigBackend]), and the app changes only
 *      when it FETCHES and ACTIVATES what the server published, exactly as with Firebase. Three ways the new skin reaches the screen:
 *      A. At launch: the last ACTIVATED values (the pending ones are activated first) decide the skin before the first frame; nothing is fetched
 *         unless the launch intent has `CYLRemoteConfigMode` ("live" or "pending", for the test).
 *      B. Live: "Fetch & apply now", or a real-time update (the server tells the app a new version exists, as Firebase's real-time Remote Config
 *         does; the switch is on the page): fetched, activated at once, the screen changes without a restart and without a new tab bar.
 *      C. "Fetch, apply at next launch": stored, activated at the next cold start; the screen does not change now.
 *      The server can also be driven from outside: launch extras `CYLFakePublish=<skin>` and `CYLFakeOffline=true`, and the broadcast
 *      `FakeRemoteConfigBackend.ACTION_PUBLISH` (extras `skin`, `follows`, `offline`). Source, first match: extra `CYLRemoteConfigTemplateURL`,
 *      `BuildConfig.TEMPLATE_URL`, the Firebase SDK (when google-services.json was built in; real-time updates too), the Firebase project of
 *      `BuildConfig` (REST), else the fake server. The result line (logcat tag
 *      `CYLRemoteConfigDemo`, also on the page):
 *      `source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>`.
 * [CN] 皮肤演示：Remote Config 的用途是不发版就改变 App 的外观。皮肤就是 iOS 示例的（`DemoTheme.all`，共 17 个，见 [Skins]）；显示「哪一个」，以及深色模式是否选用
 *      "Dark"，由两个远程参数决定（`CYLTabBarControllerThemeIdentifier`、`CYLDemoThemeFollowsSystem`）。App 里没有换肤选择器：选择器是 fake 控制台（页面下半部分），
 *      它向设备上的 fake Remote Config 服务器发布（[FakeRemoteConfigBackend]），App 只有在「拉取」并「激活」服务器发布的内容后才会变化，与 Firebase 完全一样。
 *      新皮肤到达屏幕的三种方式：
 *      A. 启动时：最近一次「已激活」的值（待生效的先被激活）在第一帧之前决定皮肤；除非启动 intent 带有 `CYLRemoteConfigMode`（"live" 或 "pending"，供测试使用），否则不拉取。
 *      B. 实时：「Fetch & apply now」，或实时更新（服务器通知 App 有新版本，与 Firebase 的实时 Remote Config 相同；开关在页面上）：拉取后立即激活，
 *         屏幕无需重启、也无需新的 TabBar 即可变化。
 *      C. 「Fetch, apply at next launch」：保存，在下次冷启动时激活；当前屏幕不变。
 *      服务器也可以从外部驱动：启动 extra `CYLFakePublish=<皮肤>` 与 `CYLFakeOffline=true`，以及广播 `FakeRemoteConfigBackend.ACTION_PUBLISH`
 *      （extra `skin`、`follows`、`offline`）。来源按顺序取第一个可用的：extra `CYLRemoteConfigTemplateURL`、`BuildConfig.TEMPLATE_URL`、Firebase SDK（构建时带有 google-services.json；也接收实时更新）、`BuildConfig` 中的 Firebase 项目（REST），
 *      否则使用 fake 服务器。结果行（logcat tag `CYLRemoteConfigDemo`，页面上也显示）：
 *      `source=<名称> remote=<true|false> skin=<标识> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<信息|null>`。
 */
class MainActivity : DemoTabBarActivity() {
    enum class Mode { LIVE, PENDING }

    private lateinit var store: SkinStore
    private var activeOverlay: Map<String, Any?> = emptyMap()
    private var lastFetchMillis = 0L
    private var receiver: BroadcastReceiver? = null
    /** [EN] The Firebase SDK source, or null without google-services.json. [CN] Firebase SDK 来源；没有 google-services.json 时为 null。 */
    private val firebaseSdk: RemoteConfigSources.FirebaseSdk? by lazy {
        RemoteConfigSources.FirebaseSdk.ifConfigured(applicationContext, if (BuildConfig.DEBUG) 0L else 3600L)
    }
    private var firebaseUpdates: ConfigUpdateListenerRegistration? = null
    private val realtimeListener: (Int) -> Unit = { _ ->
        if (store.realtime && source() is FakeServer) fetch(Mode.LIVE, viaRealtime = true)
    }
    private val themeListener = CYLThemeManager.Listener { _, _, _ -> runOnUiThread { notifyPages() } }

    /** [EN] The skin on screen (the manager's), the version it came from, and the last result line; the pages show them. [CN] 屏幕上的皮肤（管理器的）、它所属的版本与最近一行结果；页面显示它们。 */
    val skin: String get() = CYLThemeManager.defaultManager.currentThemeIdentifier as? String ?: Skins.DEFAULT
    var activeVersion: Int = 0
        private set
    var statusLine: String = ""
        private set
    val listeners = mutableListOf<() -> Unit>()

    val followsSystem: Boolean get() = activeOverlay[SkinStore.FOLLOWS_SYSTEM]?.toString() == "true"

    /** [EN] What the fake server publishes now (the console shows it next to what the app has). [CN] fake 服务器当前发布的内容（控制台把它与 App 已有的内容并排显示）。 */
    fun serverLine(): String {
        val offline = if (FakeRemoteConfigBackend.isOffline(this)) " (offline)" else ""
        return "server v${FakeRemoteConfigBackend.version(this)} skin=${FakeRemoteConfigBackend.skin(this)}$offline | app v$activeVersion skin=$skin"
    }

    /** [EN] The skin on screen as a `DemoTheme`. [CN] 屏幕上的皮肤（`DemoTheme`）。 */
    fun currentTheme(): DemoTheme? = CYLThemeManager.defaultManager.currentTheme as? DemoTheme

    override fun onCreate(savedInstanceState: Bundle?) {
        // [EN] The launch theme showed the launch picture; the app's own theme from here on. [CN] 启动主题显示启动图；此后使用应用自身主题。
        setTheme(R.style.Theme_CYLTabBarExample)
        store = SkinStore(this)
        if (savedInstanceState == null) {
            applyLaunchExtras()
            // [EN] Only a cold start activates what an earlier session fetched for it. [CN] 只有冷启动才会激活之前会话为它拉取的内容。
            store.promotePending()
        }
        val active = store.active()
        activeOverlay = active ?: emptyMap()
        activeVersion = (activeOverlay[SkinStore.FETCHED_VERSION] as? Number)?.toInt() ?: 0
        super.onCreate(savedInstanceState)
        report(if (active == null) "Bundled" else "Activated", remote = active != null, applied = "launch", error = null)
        Log.i(TAG, badgesLine())
        CYLThemeManager.defaultManager.addListener(themeListener)
        FakeRemoteConfigBackend.subscribe(realtimeListener)
        // [EN] Firebase real-time Remote Config: a version published in the console is fetched and applied live when the switch is on. [CN] Firebase 实时 Remote Config：开关开启时，控制台发布的版本被拉取并立即应用。
        firebaseUpdates = (source() as? RemoteConfigSources.FirebaseSdk)?.listen(
            onUpdate = { runOnUiThread { if (!isFinishing && store.realtime) fetch(Mode.LIVE, viaRealtime = true) } },
            onError = { error -> Log.w(TAG, "Firebase real-time updates: $error") },
        )
        receiver = registerPublishReceiver()
        if (savedInstanceState == null) intent.getStringExtra("CYLRemoteConfigMode")?.let { name ->
            Mode.values().firstOrNull { it.name.equals(name, ignoreCase = true) }?.let { fetch(it) }
        }
    }

    /** [EN] The scripts' hand on the fake server, before anything reads it (launch extras). [CN] 脚本对 fake 服务器的操作，在任何读取之前（启动 extra）。 */
    private fun applyLaunchExtras() {
        if (intent.hasExtra("CYLFakeOffline")) FakeRemoteConfigBackend.setOffline(this, intent.getStringExtra("CYLFakeOffline") == "true")
        intent.getStringExtra("CYLFakePublish")?.takeIf { it.isNotBlank() }?.let { FakeRemoteConfigBackend.publish(this, it) }
        intent.getStringExtra("CYLFakeBadge")?.let { FakeRemoteConfigBackend.publishBadge(this, "message", if (it == "none") "" else it) }
    }

    /** [EN] The broadcast `FakeRemoteConfigBackend.ACTION_PUBLISH`: the scripts publish on the fake server while the app runs. [CN] 广播 `FakeRemoteConfigBackend.ACTION_PUBLISH`：App 运行时脚本向 fake 服务器发布。 */
    private fun registerPublishReceiver(): BroadcastReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.hasExtra("offline")) FakeRemoteConfigBackend.setOffline(context, intent.getStringExtra("offline") == "true")
            intent.getStringExtra("skin")?.takeIf { it.isNotBlank() }?.let {
                FakeRemoteConfigBackend.publish(context, it, intent.getStringExtra("follows")?.let { value -> value == "true" })
            }
            // [EN] `--es badge NEW|dot|12|none`: the Message tab's badge. [CN] `--es badge NEW|dot|12|none`：Message Tab 的角标。
            intent.getStringExtra("badge")?.let { FakeRemoteConfigBackend.publishBadge(context, "message", if (it == "none") "" else it) }
            notifyPages()
        }
    }.also { ContextCompat.registerReceiver(this, it, IntentFilter(FakeRemoteConfigBackend.ACTION_PUBLISH), ContextCompat.RECEIVER_EXPORTED) }

    override fun onDestroy() {
        CYLThemeManager.defaultManager.removeListener(themeListener)
        FakeRemoteConfigBackend.unsubscribe(realtimeListener)
        firebaseUpdates?.remove()
        receiver?.let { unregisterReceiver(it) }
        super.onDestroy()
    }

    override fun makeTabBarController(style: CYLEnums.CYLTabBarStyleType): CYLTabBarController {
        DemoPages.registerOnce()
        // [EN] Every tab shows the skin page. [CN] 每个 Tab 都显示皮肤页面。
        CYLTabBarPageRegistry.sharedRegistry.registerPageProvider({ id, _ -> SkinPageFragment.newInstance(id) }, listOf("home", "message", "me"))
        // [EN] A. at launch: the activated badges are in the configuration itself (`CYLTabBarItemBadgeValue`), so the library shows them with the tabs.
        // [CN] A. 启动时：已激活的角标就写在配置中（`CYLTabBarItemBadgeValue`），由库与 Tab 一起显示。
        val controller = CYLTabBarController.tabBarControllerWithConfiguration(this, withBadges(defaults(), badgesOf(activeOverlay)))
        appliedBadges = badgesOf(activeOverlay)
        // [EN] Liquid Glass first (docs/instructions/examples.md); the "Flat Design" button of the bar chooses the flat one. [CN] 液态玻璃优先；顶栏的 "Flat Design" 按钮可切换为扁平样式。
        controller.tabBarStyleType = if (style == CYLEnums.CYLTabBarStyleType.Default) CYLEnums.CYLTabBarStyleType.LiquidGlass else style
        applySkin(controller.cyl_themeManager, activeOverlay)
        return controller
    }

    /** [EN] The bundled values: the tabs, no skin of their own ("Default" is the app's look). [CN] 内置的值：Tab，没有自己的皮肤（"Default" 即 App 的外观）。 */
    private fun defaults(): Map<String, Any?> = CYLTabBarConfiguration.configurationWithContentsOfFile(this, DEFAULT_FILE)

    /** [EN] The badges on screen, by tab identifier. [CN] 屏幕上的角标，按 Tab 标识。 */
    private var appliedBadges: Map<String, Map<String, Any?>> = emptyMap()

    @Suppress("UNCHECKED_CAST")
    private fun badgesOf(overlay: Map<String, Any?>): Map<String, Map<String, Any?>> =
        (overlay[SkinStore.BADGES] as? Map<String, Map<String, Any?>>).orEmpty()

    /** [EN] The configuration with each tab's badge keys added (the bundled titles stay). [CN] 为每个 Tab 加上角标键的配置（保留内置标题）。 */
    private fun withBadges(configuration: Map<String, Any?>, badges: Map<String, Map<String, Any?>>): Map<String, Any?> {
        if (badges.isEmpty()) return configuration
        val items = (configuration["CYLTabBarControllerTabBarItemsAttributes"] as? List<*>).orEmpty().filterIsInstance<Map<String, Any?>>().map { item ->
            item + badges[item["CYLTabBarItemIdentifier"]].orEmpty()
        }
        return configuration + ("CYLTabBarControllerTabBarItemsAttributes" to items)
    }

    /**
     * [EN] B. live: each tab whose badge changed gets it through `updateTabBarItemAtIndex` with the badge keys (an explicit change; a tab whose badge
     *      did not change keeps the badge it shows, even one the app set). A badge that went away is cleared with "".
     * [CN] B. 实时：角标有变化的 Tab 通过带角标键的 `updateTabBarItemAtIndex` 得到新角标（明确的修改；角标未变化的 Tab 保留当前显示的角标，即使是 App 设置的）。
     *      消失的角标用 "" 清除。
     */
    private fun applyBadges(badges: Map<String, Map<String, Any?>>) {
        val controller = tabBarController ?: return
        for (identifier in appliedBadges.keys + badges.keys) {
            val badge = badges[identifier] ?: mapOf("CYLTabBarItemBadgeValue" to "")
            if (badge == appliedBadges[identifier]) continue
            val index = controller.cyl_indexOfTabBarItemIdentifier(identifier).takeIf { it >= 0 } ?: continue
            controller.updateTabBarItemAtIndex(index, mapOf("CYLTabBarItemBadgeValue" to "") + badge)
        }
        appliedBadges = badges
        Log.i(TAG, badgesLine())
    }

    /** [EN] `badges=<tab>:<value> ...` (`none` when there is none), logged after every apply; the page shows it too. [CN] `badges=<Tab>:<值> ...`（没有时为 `none`），每次应用后记录；页面也显示。 */
    fun badgesLine(): String {
        val shown = appliedBadges.mapNotNull { (tab, badge) -> badge["CYLTabBarItemBadgeValue"]?.toString()?.takeIf { it.isNotEmpty() }?.let { "$tab:$it" } }
        return "badges=" + (shown.joinToString(" ").ifEmpty { "none" })
    }

    private fun applySkin(manager: CYLThemeManager, overlay: Map<String, Any?>) {
        Skins.register(manager, overlay[SkinStore.THEMES] as? Map<*, *>)
        val dark = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        Skins.apply(manager, overlay[SkinStore.THEME_IDENTIFIER]?.toString() ?: Skins.DEFAULT, overlay[SkinStore.FOLLOWS_SYSTEM]?.toString() == "true", dark)
    }

    private fun source(): CYLRemoteConfigSource {
        val url = intent.getStringExtra("CYLRemoteConfigTemplateURL")?.takeIf { it.isNotBlank() } ?: BuildConfig.TEMPLATE_URL
        return when {
            url.isNotBlank() -> RemoteConfigSources.TemplateUrl(url)
            firebaseSdk != null -> firebaseSdk!!
            BuildConfig.FIREBASE_PROJECT_ID.isNotBlank() && BuildConfig.FIREBASE_API_KEY.isNotBlank() && BuildConfig.FIREBASE_APP_ID.isNotBlank() ->
                RemoteConfigSources.FirebaseRest(BuildConfig.FIREBASE_PROJECT_ID, BuildConfig.FIREBASE_API_KEY, BuildConfig.FIREBASE_APP_ID, packageName)
            else -> FakeServer(applicationContext)
        }
    }

    /** [EN] Asks the source for its values and activates them now (live) or at the next launch (pending). [CN] 向来源请求值，并立即（live）或在下次启动时（pending）激活。 */
    fun fetch(mode: Mode, viaRealtime: Boolean = false) {
        val source = source()
        val name = source.javaClass.simpleName
        // [EN] Firebase's minimum fetch interval: a button pressed again at once is refused; a real-time update is not a fetch the app asked for. [CN] Firebase 的最小拉取间隔：紧接着再按按钮会被拒绝；实时更新不是 App 主动发起的拉取。
        val now = System.currentTimeMillis()
        if (source is FakeServer && !viaRealtime && now - lastFetchMillis < MIN_FETCH_MILLIS) {
            report(name, remote = false, applied = "throttled", error = "Throttled: the minimum fetch interval is ${MIN_FETCH_MILLIS / 1000}s.")
            return
        }
        lastFetchMillis = now
        CYLRemoteConfigLoader(source, context = applicationContext).load(defaults()) { result ->
            runOnUiThread { if (!isFinishing && !isDestroyed) onFetched(source, name, mode, result) }
        }
    }

    /** [EN] Stores and (for live) applies what a fetch returned, then reports it. [CN] 保存拉取到的内容（live 时同时应用），然后报告结果。 */
    private fun onFetched(source: CYLRemoteConfigSource, name: String, mode: Mode, result: CYLRemoteConfigResult) {
        if (!result.isRemote) {
            report(name, remote = false, applied = "none", error = result.error?.message)
            return
        }
        val version = if (source is FakeServer) FakeRemoteConfigBackend.lastFetchedVersion else 0
        val overlay = SkinStore.overlayOf(result.configuration) + (SkinStore.FETCHED_VERSION to version)
        if (mode == Mode.PENDING) {
            store.savePending(overlay)
            // [EN] The skin on screen stays; the line names the skin that waits. [CN] 屏幕上的皮肤不变；该行写出等待生效的皮肤。
            report(name, remote = true, applied = "pending", error = null, skin = overlay[SkinStore.THEME_IDENTIFIER]?.toString() ?: Skins.DEFAULT, version = version)
            return
        }
        store.saveActive(overlay)
        activeOverlay = overlay
        activeVersion = version
        applySkin(CYLThemeManager.defaultManager, overlay)
        applyBadges(badgesOf(overlay))
        Log.i(TAG, "rebuilt=false")
        report(name, remote = true, applied = "live", error = null)
    }

    /** [EN] Forgets everything fetched and goes back to the app's own look. The server keeps what it published. [CN] 忘记所有已拉取的内容，回到 App 自己的外观。服务器保留它已发布的内容。 */
    fun reset() {
        store.clear()
        activeOverlay = emptyMap()
        activeVersion = 0
        applySkin(CYLThemeManager.defaultManager, activeOverlay)
        applyBadges(emptyMap())
        report("Bundled", remote = false, applied = "reset", error = null)
    }

    private fun notifyPages() = listeners.toList().forEach { it() }

    private fun report(source: String, remote: Boolean, applied: String, error: String?, skin: String = this.skin, version: Int = activeVersion) {
        statusLine = "source=$source remote=$remote skin=$skin version=$version applied=$applied error=$error"
        Log.i(TAG, statusLine)
        notifyPages()
    }

    private companion object {
        const val DEFAULT_FILE = "RemoteConfigDemo/default_configuration.json"
        const val TAG = "CYLRemoteConfigDemo"
        const val MIN_FETCH_MILLIS = 3_000L
    }
}
