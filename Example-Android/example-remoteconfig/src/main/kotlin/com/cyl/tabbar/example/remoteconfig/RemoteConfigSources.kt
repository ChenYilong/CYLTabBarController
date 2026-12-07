package com.cyl.tabbar.example.remoteconfig

import android.content.Context
import com.cyl.tabbar.CYLRemoteConfigPayload
import com.cyl.tabbar.CYLRemoteConfigSource
import com.cyl.tabbar.CYLRemoteConfigValueType
import com.cyl.tabbar.CYLFirebaseRemoteConfigMapper
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID

/**
 * [EN] The three places this demo reads remote values from. Each is a `CYLRemoteConfigSource`; the library never links their SDKs, and its
 *      "firebase" mapper turns what they return into the tab bar configuration. Verified on the Android emulator (2026-12-08).
 * [CN] 本演示读取远程值的三个来源。每个都是 `CYLRemoteConfigSource`；本库从不链接它们的 SDK，由其 "firebase" 映射器把返回内容转换为 TabBar 配置。
 *      已在 Android 模拟器上验证（2026-12-08）。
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
        if (entries == null || entries.length() == 0) {
            throw IllegalStateException("Remote Config returned no values (state: ${state.ifEmpty { "none" }}).")
        }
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
                    completion(payloadFromTemplate(read(URL(url).openConnection() as HttpURLConnection)), null)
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
                    val connection = URL("https://firebaseremoteconfig.googleapis.com/v1/projects/$projectId/namespaces/firebase:fetch")
                        .openConnection() as HttpURLConnection
                    connection.requestMethod = "POST"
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

    private fun read(connection: HttpURLConnection): String {
        connection.connectTimeout = CONNECT_TIMEOUT
        connection.readTimeout = READ_TIMEOUT
        try {
            val code = connection.responseCode
            val text = (if (code in 200..299) connection.inputStream else connection.errorStream)?.bufferedReader()?.use { it.readText() } ?: ""
            if (code !in 200..299) throw IllegalStateException("HTTP $code: ${text.take(300)}")
            return text
        } finally {
            connection.disconnect()
        }
    }
}
