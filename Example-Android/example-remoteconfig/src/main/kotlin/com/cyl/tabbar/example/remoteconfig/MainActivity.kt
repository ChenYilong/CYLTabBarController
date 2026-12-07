package com.cyl.tabbar.example.remoteconfig

import android.os.Bundle
import android.util.Log
import android.widget.Toast
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLRemoteConfigLoader
import com.cyl.tabbar.CYLRemoteConfigSource
import com.cyl.tabbar.CYLTabBarConfiguration
import com.cyl.tabbar.CYLTabBarController
import com.cyl.tabbar.demo.DemoPages
import com.cyl.tabbar.demo.DemoTabBarActivity

/**
 * [EN] The standalone Remote Config demo (docs/Configuration-File.md, "Firebase Remote Config"). The tab bar starts from the configuration
 *      file shipped in the app (`cyl_tabbar_configuration.json`, the one the iOS demos read), which is also what stays when anything
 *      fails. Then a remote source is asked for its values: when they are valid they replace the defaults key by key and the tab bar is
 *      built again; a result is also written to logcat (tag `CYLRemoteConfigDemo`: `remote`, `defaults` and the error), for the test.
 *      The source, first match: the string extra `CYLRemoteConfigTemplateURL` (an https template), `BuildConfig.TEMPLATE_URL`, the Firebase
 *      project of `BuildConfig` (REST), else the template in assets (no network). UNVERIFIED: written statically, never built.
 * [CN] 独立的 Remote Config 演示（docs/Configuration-File.md，“Firebase Remote Config”）。TabBar 先使用随 App 打包的配置文件（`cyl_tabbar_configuration.json`，
 *      即 iOS 演示读取的文件），任何环节失败时保留的也是它。随后向远程来源请求值：值有效时按 key 覆盖默认值，并重新创建 TabBar；结果同时写入 logcat
 *      （tag `CYLRemoteConfigDemo`：`remote`、`defaults` 及错误），供测试使用。来源按顺序取第一个可用的：字符串 extra `CYLRemoteConfigTemplateURL`（https 模板）、
 *      `BuildConfig.TEMPLATE_URL`、`BuildConfig` 中的 Firebase 项目（REST）、否则使用 assets 中的模板（无需网络）。未验证：静态编写，从未编译。
 */
class MainActivity : DemoTabBarActivity() {
    private var applied: Map<String, Any?>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // [EN] The launch theme showed the launch picture; the app's own theme from here on. [CN] 启动主题显示启动图；此后使用应用自身主题。
        setTheme(R.style.Theme_CYLTabBarExample)
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) fetchRemoteValues()
    }

    override fun makeTabBarController(style: CYLEnums.CYLTabBarStyleType): CYLTabBarController {
        DemoPages.registerOnce()
        return CYLTabBarController.tabBarControllerWithConfiguration(this, applied ?: defaults())
    }

    private fun defaults(): Map<String, Any?> = CYLTabBarConfiguration.configurationWithContentsOfFile(this, DEFAULT_FILE)

    private fun source(): CYLRemoteConfigSource {
        val url = intent.getStringExtra("CYLRemoteConfigTemplateURL")?.takeIf { it.isNotBlank() } ?: BuildConfig.TEMPLATE_URL
        return when {
            url.isNotBlank() -> RemoteConfigSources.TemplateUrl(url)
            BuildConfig.FIREBASE_PROJECT_ID.isNotBlank() && BuildConfig.FIREBASE_API_KEY.isNotBlank() && BuildConfig.FIREBASE_APP_ID.isNotBlank() ->
                RemoteConfigSources.FirebaseRest(BuildConfig.FIREBASE_PROJECT_ID, BuildConfig.FIREBASE_API_KEY, BuildConfig.FIREBASE_APP_ID, packageName)
            else -> RemoteConfigSources.BundledTemplate(applicationContext)
        }
    }

    private fun fetchRemoteValues() {
        val defaults = defaults()
        val source = source()
        CYLRemoteConfigLoader(source, context = applicationContext).load(defaults) { result ->
            runOnUiThread {
                Log.i(TAG, "source=${source.javaClass.simpleName} remote=${result.isRemote} error=${result.error?.message}")
                if (isFinishing || isDestroyed) return@runOnUiThread
                if (result.isRemote) {
                    applied = result.configuration
                    showTabBarController()
                    Toast.makeText(this, "Remote Config applied", Toast.LENGTH_SHORT).show()
                } else {
                    Toast.makeText(this, "Defaults kept: ${result.error?.message ?: "no remote values"}", Toast.LENGTH_LONG).show()
                }
            }
        }
    }

    private companion object {
        const val DEFAULT_FILE = "cyl_tabbar_configuration.json"
        const val TAG = "CYLRemoteConfigDemo"
    }
}
