package com.cyl.tabbar.example.remoteconfig

import android.content.Context
import com.cyl.tabbar.CYLRemoteConfigPayload
import com.cyl.tabbar.CYLRemoteConfigSource
import com.cyl.tabbar.CYLRemoteConfigValueType
import com.cyl.tabbar.CYLFirebaseRemoteConfigMapper
import com.google.firebase.FirebaseApp
import com.google.firebase.remoteconfig.ConfigUpdate
import com.google.firebase.remoteconfig.ConfigUpdateListener
import com.google.firebase.remoteconfig.ConfigUpdateListenerRegistration
import com.google.firebase.remoteconfig.FirebaseRemoteConfig
import com.google.firebase.remoteconfig.FirebaseRemoteConfigException
import com.google.firebase.remoteconfig.FirebaseRemoteConfigSettings
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URI
import java.util.UUID

/**
 * [EN] The places this demo reads remote values from (the fake server is in FakeRemoteConfig.kt). Each is a `CYLRemoteConfigSource`; the
 *      library never links their SDKs (only this example links the Firebase SDK), and its "firebase" mapper turns what they return into the
 *      tab bar configuration. Verified on the Android emulator (2026-12-08); the Firebase SDK source is not run yet (no google-services.json here).
 * [CN] 本演示读取远程值的来源（fake 服务器在 FakeRemoteConfig.kt 中）。每个都是 `CYLRemoteConfigSource`；本库从不链接它们的 SDK（只有本示例链接
 *      Firebase SDK），由其 "firebase" 映射器把返回内容转换为 TabBar 配置。已在 Android 模拟器上验证（2026-12-08）；Firebase SDK 来源尚未运行（本机没有 google-services.json）。
 */
object RemoteConfigSources {
    private const val CONNECT_TIMEOUT = 15_000
    private const val READ_TIMEOUT = 30_000

    /**
     * [EN] A Remote Config template (`{"parameters": {...}}`, what `scripts/remote-config.py to-template` writes and the console's
     *      "Publish from a file" takes) as values and value types. A parameter that uses the in-app default is left out.
     * [CN] 把 Remote Config 模板（`{"parameters": {...}}`，即 `scripts/remote-config.py to-template` 的输出、控制台“从文件发布”的输入）转换为值与值类型。
     *      使用 App 内默认值的参数会被忽略。
     */
    fun payloadFromTemplate(text: String): CYLRemoteConfigPayload {
        val parameters = JSONObject(text).getJSONObject("parameters")
        val values = LinkedHashMap<String, Any?>()
        val types = LinkedHashMap<String, CYLRemoteConfigValueType>()
        for (key in parameters.keys()) {
            val parameter = parameters.getJSONObject(key)
            val defaultValue = parameter.optJSONObject("defaultValue") ?: continue
            if (defaultValue.optBoolean("useInAppDefault") || !defaultValue.has("value")) continue
            values[key] = defaultValue.get("value")
            CYLRemoteConfigValueType.of(parameter.optString("valueType"))?.let { types[key] = it }
        }
        return CYLRemoteConfigPayload(CYLFirebaseRemoteConfigMapper.IDENTIFIER, values, types)
    }

    /**
     * [EN] The `entries` of a Remote Config fetch response (`{"entries": {"key": "value"}, "state": "UPDATE"}`); the state "NO_TEMPLATE" or
     *      "EMPTY_CONFIG" means the project has nothing published, which is a failure here so that the defaults stay.
     * [CN] Remote Config 拉取响应中的 `entries`（`{"entries": {"key": "value"}, "state": "UPDATE"}`）；状态为 "NO_TEMPLATE" 或 "EMPTY_CONFIG"
     *      表示项目没有发布内容，这里按失败处理，使默认值保持不变。
     */
    fun payloadFromFetchResponse(text: String): CYLRemoteConfigPayload {
        val response = JSONObject(text)
        val state = response.optString("state")
        val entries = response.optJSONObject("entries")
        check(entries != null && entries.length() > 0) { "Remote Config returned no values (state: ${state.ifEmpty { "none" }})." }
        val values = LinkedHashMap<String, Any?>()
        for (key in entries.keys()) values[key] = entries.get(key)
        return CYLRemoteConfigPayload(CYLFirebaseRemoteConfigMapper.IDENTIFIER, values)
    }

    /** [EN] The template shipped in the app (assets/RemoteConfigDemo/template.json): no network. [CN] 随 App 打包的模板：无需网络。 */
    class BundledTemplate(private val context: Context, private val asset: String = "RemoteConfigDemo/template.json") : CYLRemoteConfigSource {
        override val identifier: String = CYLFirebaseRemoteConfigMapper.IDENTIFIER

        override fun fetch(completion: (CYLRemoteConfigPayload?, Throwable?) -> Unit) {
            Thread {
                try {
                    completion(payloadFromTemplate(context.assets.open(asset).bufferedReader().use { it.readText() }), null)
                } catch (error: Exception) {
                    completion(null, error)
                }
            }.start()
        }
    }

    /** [EN] A template published at an https URL (Firebase Hosting, Cloud Storage, any CDN). [CN] 发布在 https URL 上的模板（Firebase Hosting、Cloud Storage 或任意 CDN）。 */
    class TemplateUrl(private val url: String) : CYLRemoteConfigSource {
        override val identifier: String = CYLFirebaseRemoteConfigMapper.IDENTIFIER

        override fun fetch(completion: (CYLRemoteConfigPayload?, Throwable?) -> Unit) {
            Thread {
                try {
                    require(url.startsWith("https://")) { "The template URL must be https." }
                    completion(payloadFromTemplate(read(URI(url).toURL().openConnection() as HttpURLConnection)), null)
                } catch (error: Exception) {
                    completion(null, error)
                }
            }.start()
        }
    }

    /**
     * [EN] Firebase Remote Config's client REST endpoint (`projects/<id>/namespaces/firebase:fetch`), the call the SDKs make, without the SDK.
     *      Verified against a live project only through CI (run 47758639010); not against another project: the SDK also sends a Firebase installation token, which this does not; if the server refuses
     *      the request, use the Firebase SDK in the app and hand `remoteConfig.all` to `CYLTabBarConfiguration.configurationWithRemoteConfigValues`.
     * [CN] Firebase Remote Config 的客户端 REST 接口（`projects/<id>/namespaces/firebase:fetch`），即各 SDK 所调用的接口，但不使用 SDK。
     *      未对真实项目验证：SDK 还会发送 Firebase installation token，这里没有；如果服务器拒绝请求，请在 App 中使用 Firebase SDK，并把
     *      `remoteConfig.all` 交给 `CYLTabBarConfiguration.configurationWithRemoteConfigValues`。
     */
    class FirebaseRest(
        private val projectId: String,
        private val apiKey: String,
        private val appId: String,
        private val packageName: String,
    ) : CYLRemoteConfigSource {
        override val identifier: String = CYLFirebaseRemoteConfigMapper.IDENTIFIER

        override fun fetch(completion: (CYLRemoteConfigPayload?, Throwable?) -> Unit) {
            Thread {
                try {
                    val connection = URI("https://firebaseremoteconfig.googleapis.com/v1/projects/$projectId/namespaces/firebase:fetch").toURL()
                        .openConnection() as HttpURLConnection
                    connection.requestMethod = "POST"
                    // [EN] Before the body is written: opening the output stream connects. [CN] 在写入请求体之前：打开输出流就会建立连接。
                    connection.connectTimeout = CONNECT_TIMEOUT
                    connection.readTimeout = READ_TIMEOUT
                    connection.doOutput = true
                    connection.setRequestProperty("Content-Type", "application/json")
                    connection.setRequestProperty("X-Goog-Api-Key", apiKey)
                    // [EN] Needed when the API key is restricted to this Android app. [CN] API key 限制为本 Android 应用时需要。
                    connection.setRequestProperty("X-Android-Package", packageName)
                    val body = JSONObject()
                        .put("appId", appId)
                        .put("appInstanceId", UUID.randomUUID().toString().replace("-", "").take(22))
                        .put("packageName", packageName)
                        .put("sdkVersion", "cyl-remote-config-demo")
                    connection.outputStream.use { it.write(body.toString().toByteArray(Charsets.UTF_8)) }
                    completion(payloadFromFetchResponse(read(connection)), null)
                } catch (error: Exception) {
                    completion(null, error)
                }
            }.start()
        }
    }

    /**
     * [EN] Firebase Remote Config through the Firebase SDK (`firebase-config`): `fetchAndActivate`, then the values the server sent
     *      (`FirebaseRemoteConfig.all`, remote values only) go to the library as a "firebase" payload. The SDK keeps the throttling, the
     *      installation token and the cache. Available only when `google-services.json` was built in (`FirebaseApp` exists).
     * [CN] 通过 Firebase SDK（`firebase-config`）访问 Firebase Remote Config：`fetchAndActivate` 后，把服务器下发的值（`FirebaseRemoteConfig.all`，
     *      只取远程值）作为 "firebase" 内容交给本库。限流、installation token 与缓存由 SDK 负责。只有构建时带有 `google-services.json`（存在 `FirebaseApp`）时可用。
     */
    class FirebaseSdk(private val remoteConfig: FirebaseRemoteConfig) : CYLRemoteConfigSource {
        override val identifier: String = CYLFirebaseRemoteConfigMapper.IDENTIFIER

        override fun fetch(completion: (CYLRemoteConfigPayload?, Throwable?) -> Unit) {
            remoteConfig.fetchAndActivate().addOnCompleteListener { task ->
                if (!task.isSuccessful) {
                    completion(null, task.exception ?: IllegalStateException("Remote Config fetch failed."))
                    return@addOnCompleteListener
                }
                try {
                    completion(payloadFromValues(remoteConfig.all.filterValues { it.source == FirebaseRemoteConfig.VALUE_SOURCE_REMOTE }.mapValues { it.value.asString() }), null)
                } catch (error: Exception) {
                    completion(null, error)
                }
            }
        }

        /**
         * [EN] Calls `onUpdate` when the console publishes a new version (Remote Config real-time); remove the registration when done.
         * [CN] 控制台发布新版本时调用 `onUpdate`（Remote Config 实时更新）；用完后移除注册。
         */
        fun listen(onUpdate: () -> Unit, onError: (Throwable) -> Unit): ConfigUpdateListenerRegistration =
            remoteConfig.addOnConfigUpdateListener(object : ConfigUpdateListener {
                override fun onUpdate(configUpdate: ConfigUpdate) = onUpdate()
                override fun onError(error: FirebaseRemoteConfigException) = onError(error)
            })

        companion object {
            /**
             * [EN] The source when Firebase is configured (google-services.json was built in), else null. `minimumFetchSeconds`: 0 lets the demo's
             *      buttons fetch at once (debug builds); Firebase recommends 3600 or more in a released app.
             * [CN] 已配置 Firebase（构建时带有 google-services.json）时返回该来源，否则为 null。`minimumFetchSeconds`：0 让演示的按钮立即拉取（debug 构建）；
             *      Firebase 建议正式 App 使用 3600 或以上。
             */
            fun ifConfigured(context: Context, minimumFetchSeconds: Long): FirebaseSdk? {
                val app = FirebaseApp.getApps(context).firstOrNull() ?: FirebaseApp.initializeApp(context) ?: return null
                val remoteConfig = FirebaseRemoteConfig.getInstance(app)
                remoteConfig.setConfigSettingsAsync(FirebaseRemoteConfigSettings.Builder().setMinimumFetchIntervalInSeconds(minimumFetchSeconds).build())
                return FirebaseSdk(remoteConfig)
            }
        }
    }

    /**
     * [EN] Values as the Firebase SDK hands them (key -> string), as a "firebase" payload; nothing published is a failure, so the defaults stay.
     * [CN] Firebase SDK 交出的值（key -> 字符串），转换为 "firebase" 内容；没有发布任何内容时按失败处理，使默认值保持不变。
     */
    fun payloadFromValues(values: Map<String, String>): CYLRemoteConfigPayload {
        check(values.isNotEmpty()) { "Remote Config returned no values (nothing published)." }
        return CYLRemoteConfigPayload(CYLFirebaseRemoteConfigMapper.IDENTIFIER, LinkedHashMap<String, Any?>(values))
    }

    private fun read(connection: HttpURLConnection): String {
        connection.connectTimeout = CONNECT_TIMEOUT
        connection.readTimeout = READ_TIMEOUT
        try {
            val code = connection.responseCode
            val text = (if (code in 200..299) connection.inputStream else connection.errorStream)?.bufferedReader()?.use { it.readText() } ?: ""
            check(code in 200..299) { "HTTP $code: ${text.take(300)}" }
            return text
        } finally {
            connection.disconnect()
        }
    }
}
