package com.cyl.tabbar.example.remoteconfig

import android.os.Bundle
import android.util.Log
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLRemoteConfigLoader
import com.cyl.tabbar.CYLRemoteConfigSource
import com.cyl.tabbar.CYLTabBarConfiguration
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.CYLTabBarPageRegistry
import com.cyl.tabbar.demo.DemoPages
import com.cyl.tabbar.demo.DemoTabBarActivity

/**
 * [EN] The skin demo: what Remote Config is for is changing how the app looks without a release. The app ships three skins (classic, festival,
 *      night; `RemoteConfigDemo/default_configuration.json`). The published template (`RemoteConfigDemo/template.json`) names the skin to use
 *      (`CYLTabBarControllerThemeIdentifier`) and carries a fourth skin the app never shipped (`campaign`, in `CYLTabBarControllerThemes`).
 *      Three ways it reaches the screen:
 *      A. At launch: the tab bar is built from the last ACTIVATED values (and the pending ones are activated first), so the chosen skin is there
 *         from the first frame; nothing is fetched unless the launch intent has `CYLRemoteConfigMode` ("live" or "pending", for the test).
 *      B. "Fetch & apply now" (mode live): the values are activated at once. A skin the manager already has only switches (no new tab bar); a skin it
 *         does not have yet builds the tab bar controller again once, because a public API to register a skin built at run time does not exist.
 *      C. "Fetch, apply at next launch" (mode pending): the values are stored and activated at the next cold start; the screen does not change now.
 *      The skin is always set on the theme manager explicitly after the tab bar is built, because a skin chosen before is otherwise kept. Remote
 *      `CYLTabBarControllerThemes` replaces the bundled set as a whole, so the template carries all four. Firebase REST has no push: "live" means
 *      the app asked, not that the server pushed. The result line (logcat tag `CYLRemoteConfigDemo`, also on the page):
 *      `source=<name> remote=<true|false> skin=<id> applied=<launch|live|pending|reset|none> error=<message|null>`.
 *      The source, first match: the string extra `CYLRemoteConfigTemplateURL`, `BuildConfig.TEMPLATE_URL`, the Firebase project of `BuildConfig`
 *      (REST), else the template in assets (no network).
 * [CN] 皮肤演示：Remote Config 的用途是不发版就改变 App 的外观。App 随包带三个皮肤（classic、festival、night；`RemoteConfigDemo/default_configuration.json`）。
 *      发布的模板（`RemoteConfigDemo/template.json`）指定使用哪个皮肤（`CYLTabBarControllerThemeIdentifier`），并带有 App 从未随包的第四个皮肤（`campaign`，
 *      在 `CYLTabBarControllerThemes` 中）。到达屏幕的三种方式：
 *      A. 启动时：TabBar 由最近一次「已激活」的值构建（待生效的值先被激活），所以第一帧就是选定的皮肤；除非启动 intent 带有 `CYLRemoteConfigMode`
 *         （"live" 或 "pending"，供测试使用），否则不拉取。
 *      B. 「Fetch & apply now」（live）：值立即激活。管理器已有的皮肤只做切换（不创建新的 TabBar）；还没有的皮肤会让 TabBarController 重新创建一次，
 *         因为没有注册运行时生成的皮肤的公开 API。
 *      C. 「Fetch, apply at next launch」（pending）：值被保存，在下次冷启动时激活；当前屏幕不变。
 *      TabBar 创建后总是显式设置主题管理器的皮肤，否则之前选择过的皮肤会被保留。远程 `CYLTabBarControllerThemes` 整体替换内置集合，因此模板包含全部四个。
 *      Firebase REST 没有推送：「live」的意思是 App 去请求，而不是服务器推送。结果行（logcat tag `CYLRemoteConfigDemo`，页面上也显示）：
 *      `source=<名称> remote=<true|false> skin=<标识> applied=<launch|live|pending|reset|none> error=<信息|null>`。
 *      来源按顺序取第一个可用的：字符串 extra `CYLRemoteConfigTemplateURL`、`BuildConfig.TEMPLATE_URL`、`BuildConfig` 中的 Firebase 项目（REST），否则使用 assets 中的模板（无需网络）。
 */
class MainActivity : DemoTabBarActivity() {
    enum class Mode { LIVE, PENDING }

    private lateinit var store: SkinStore
    private var applied: Map<String, Any?> = emptyMap()

    /** [EN] The skin on screen and the last result line; the pages show them. [CN] 屏幕上的皮肤与最近一行结果；页面显示它们。 */
    var skin: String = ""
        private set
    var statusLine: String = ""
        private set
    val listeners = mutableListOf<() -> Unit>()

    override fun onCreate(savedInstanceState: Bundle?) {
        // [EN] The launch theme showed the launch picture; the app's own theme from here on. [CN] 启动主题显示启动图；此后使用应用自身主题。
        setTheme(R.style.Theme_CYLTabBarExample)
        store = SkinStore(this)
        // [EN] Only a cold start activates what an earlier session fetched for it. [CN] 只有冷启动才会激活之前会话为它拉取的内容。
        if (savedInstanceState == null) store.promotePending()
        val active = store.active()
        applied = if (active == null) defaults() else defaults() + active
        skin = skinOf(applied)
        report(if (active == null) "Bundled" else "Activated", remote = active != null, applied = "launch", error = null)
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) intent.getStringExtra("CYLRemoteConfigMode")?.let { name ->
            Mode.values().firstOrNull { it.name.equals(name, ignoreCase = true) }?.let { fetch(it) }
        }
    }

    override fun makeTabBarController(style: CYLEnums.CYLTabBarStyleType): CYLTabBarController {
        DemoPages.registerOnce()
        // [EN] Every tab shows the skin page. [CN] 每个 Tab 都显示皮肤页面。
        CYLTabBarPageRegistry.sharedRegistry.registerPageProvider({ id, _ -> SkinPageFragment.newInstance(id) }, listOf("home", "message", "me"))
        val controller = CYLTabBarController.tabBarControllerWithConfiguration(this, applied)
        // [EN] The skin of the values is authoritative: set it after the build, so a skin chosen earlier in this process does not win. [CN] 值中的皮肤为准：创建后再设置，使本进程中更早选择的皮肤不会胜出。
        controller.cyl_themeManager.currentThemeIdentifier = skinOf(applied)
        return controller
    }

    private fun defaults(): Map<String, Any?> = CYLTabBarConfiguration.configurationWithContentsOfFile(this, DEFAULT_FILE)

    private fun skinOf(configuration: Map<String, Any?>): String = configuration[SkinStore.THEME_IDENTIFIER]?.toString().orEmpty()

    private fun source(): CYLRemoteConfigSource {
        val url = intent.getStringExtra("CYLRemoteConfigTemplateURL")?.takeIf { it.isNotBlank() } ?: BuildConfig.TEMPLATE_URL
        return when {
            url.isNotBlank() -> RemoteConfigSources.TemplateUrl(url)
            BuildConfig.FIREBASE_PROJECT_ID.isNotBlank() && BuildConfig.FIREBASE_API_KEY.isNotBlank() && BuildConfig.FIREBASE_APP_ID.isNotBlank() ->
                RemoteConfigSources.FirebaseRest(BuildConfig.FIREBASE_PROJECT_ID, BuildConfig.FIREBASE_API_KEY, BuildConfig.FIREBASE_APP_ID, packageName)
            else -> RemoteConfigSources.BundledTemplate(applicationContext)
        }
    }

    /** [EN] Asks the source for its values and activates them now (live) or at the next launch (pending). [CN] 向来源请求值，并立即（live）或在下次启动时（pending）激活。 */
    fun fetch(mode: Mode) {
        val source = source()
        val name = source.javaClass.simpleName
        CYLRemoteConfigLoader(source, context = applicationContext).load(defaults()) { result ->
            runOnUiThread {
                if (isFinishing || isDestroyed) return@runOnUiThread
                if (!result.isRemote) {
                    report(name, remote = false, applied = "none", error = result.error?.message)
                    return@runOnUiThread
                }
                val overlay = SkinStore.overlayOf(result.configuration)
                val fetchedSkin = skinOf(overlay)
                if (mode == Mode.PENDING) {
                    store.savePending(overlay)
                    // [EN] The skin on screen stays; the line names the skin that waits. [CN] 屏幕上的皮肤不变；该行写出等待生效的皮肤。
                    report(name, remote = true, applied = "pending", error = null, skin = fetchedSkin)
                } else {
                    store.saveActive(overlay)
                    applyLive(defaults() + overlay)
                    report(name, remote = true, applied = "live", error = null)
                }
            }
        }
    }

    private fun applyLive(configuration: Map<String, Any?>) {
        applied = configuration
        val identifier = skinOf(configuration)
        val manager = tabBarController?.cyl_themeManager
        val known = manager != null && ((configuration[SkinStore.THEMES] as? Map<*, *>)?.keys ?: emptySet<Any?>()).all { it in manager.themeIdentifiers }
        if (known) {
            manager!!.currentThemeIdentifier = identifier
        } else {
            showTabBarController()
        }
        Log.i(TAG, "rebuilt=${!known}")
        skin = identifier
    }

    /** [EN] Forgets everything fetched and goes back to the bundled skins. [CN] 忘记所有已拉取的内容，回到内置皮肤。 */
    fun reset() {
        store.clear()
        applied = defaults()
        showTabBarController()
        skin = skinOf(applied)
        report("Bundled", remote = false, applied = "reset", error = null)
    }

    private fun report(source: String, remote: Boolean, applied: String, error: String?, skin: String = this.skin) {
        statusLine = "source=$source remote=$remote skin=$skin applied=$applied error=$error"
        Log.i(TAG, statusLine)
        listeners.toList().forEach { it() }
    }

    private companion object {
        const val DEFAULT_FILE = "RemoteConfigDemo/default_configuration.json"
        const val TAG = "CYLRemoteConfigDemo"
    }
}
