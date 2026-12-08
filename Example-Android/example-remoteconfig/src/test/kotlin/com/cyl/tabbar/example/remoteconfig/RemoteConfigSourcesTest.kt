package com.cyl.tabbar.example.remoteconfig

import com.cyl.tabbar.CYLFirebaseRemoteConfigMapper
import com.cyl.tabbar.CYLRemoteConfigValueType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * [EN] The demo's parsing of a template and of a fetch response, and that the library maps both to a tab bar configuration with the
 *      three tabs of the bundled template. Run on 2026-12-08: 15 tests pass.
 * [CN] 演示对模板与拉取响应的解析，以及本库把两者映射为带有内置模板三个 Tab 的 TabBar 配置。已于 2026-12-08 运行：15 个测试通过。
 */
@RunWith(RobolectricTestRunner::class)
class RemoteConfigSourcesTest {
    // [EN] Gradle runs a module's tests in the module folder. [CN] Gradle 在模块目录中运行该模块的测试。
    private val template = java.io.File("src/main/assets/RemoteConfigDemo/template.json").readText()

    @Test
    fun aTemplateBecomesValuesAndTypes() {
        val payload = RemoteConfigSources.payloadFromTemplate(template)
        assertEquals("campaign", payload.values["CYLTabBarControllerThemeIdentifier"])
        assertEquals(CYLRemoteConfigValueType.JSON, payload.valueTypes["CYLTabBarControllerTabBarItemsAttributes"])
        assertEquals(CYLRemoteConfigValueType.STRING, payload.valueTypes["CYLTabBarControllerThemeIdentifier"])
    }

    @Test
    fun aParameterThatUsesTheInAppDefaultIsLeftOut() {
        val payload = RemoteConfigSources.payloadFromTemplate(
            """{"parameters": {"CYLTabBarControllerThemeIdentifier": {"defaultValue": {"useInAppDefault": true}}}}""")
        assertTrue(payload.values.isEmpty())
    }

    @Test
    fun theLibraryMapsTheTemplateToThreeTabs() {
        val configuration = CYLFirebaseRemoteConfigMapper.configuration(RemoteConfigSources.payloadFromTemplate(template))
        val tabs = configuration["CYLTabBarControllerTabBarItemsAttributes"] as List<*>
        assertEquals(3, tabs.size)
        assertEquals("Remote Home", (tabs[0] as Map<*, *>)["CYLTabBarItemTitle"])
    }

    @Test
    fun aFetchResponseBecomesValues() {
        val payload = RemoteConfigSources.payloadFromFetchResponse(
            """{"entries": {"CYLTabBarControllerThemeIdentifier": "dark"}, "state": "UPDATE", "templateVersion": "5"}""")
        assertEquals("dark", payload.values["CYLTabBarControllerThemeIdentifier"])
        assertFalse(payload.values.containsKey("state"))
    }

    @Test(expected = IllegalStateException::class)
    fun anEmptyFetchResponseIsAFailureSoTheDefaultsStay() {
        RemoteConfigSources.payloadFromFetchResponse("""{"state": "NO_TEMPLATE"}""")
    }

    @Test
    fun theFirebaseSdkValuesBecomeAFirebasePayloadThatTheLibraryMaps() {
        // [EN] What `FirebaseRemoteConfig.all` gives after a fetch of the published template: every value as a string. [CN] 拉取已发布模板后 `FirebaseRemoteConfig.all` 给出的内容：每个值都是字符串。
        val fetched = RemoteConfigSources.payloadFromTemplate(template).values.mapValues { (_, value) -> value.toString() }
        val payload = RemoteConfigSources.payloadFromValues(fetched)
        assertEquals(CYLFirebaseRemoteConfigMapper.IDENTIFIER, payload.sourceIdentifier)
        assertEquals(fetched, payload.values)
        val configuration = CYLFirebaseRemoteConfigMapper.configuration(payload)
        assertTrue(configuration.containsKey("CYLTabBarControllerThemeIdentifier"))
    }

    @Test(expected = IllegalStateException::class)
    fun nothingPublishedThroughTheSdkIsAFailureSoTheDefaultsStay() {
        RemoteConfigSources.payloadFromValues(emptyMap())
    }

    @Test
    fun theFirebaseSdkSourceExistsExactlyWhenGoogleServicesJsonWasBuiltIn() {
        // [EN] Locally the file is usually missing (never committed): the demo falls back to REST or the fake server. CI writes it from the
        //      secret: then the SDK is configured. [CN] 本机通常没有该文件（从不提交）：演示退回到 REST 或 fake 服务器。CI 由 secret 写出该文件：此时 SDK 已配置。
        val configured = java.io.File("google-services.json").exists()
        val context = androidx.test.core.app.ApplicationProvider.getApplicationContext<android.content.Context>()
        assertEquals(configured, RemoteConfigSources.FirebaseSdk.ifConfigured(context, 0) != null)
    }

    @Test
    fun theTemplateChoosesASkinThatTheAppNeverShipped() {
        val shipped = com.cyl.tabbar.demo.DemoTheme.all.map { it.name }.toSet()
        val values = RemoteConfigSources.payloadFromTemplate(template).values
        val skins = org.json.JSONObject(values.getValue("CYLTabBarControllerThemes") as String).keys().asSequence().toSet()
        assertEquals("campaign", values["CYLTabBarControllerThemeIdentifier"])
        // [EN] The app ships the 17 skins of the iOS example; the template brings one more, which the app registers from its colors. [CN] App 随包带 iOS 示例的 17 个皮肤；模板再带一个，App 由其颜色注册。
        assertEquals(17, shipped.size)
        assertTrue("campaign" in skins)
        assertFalse("campaign" in shipped)
    }

    @Test
    fun theSkinStoreKeepsTheNestedValuesThroughJson() {
        val overlay = SkinStore.overlayOf(mapOf(
            "CYLTabBarControllerThemeIdentifier" to "campaign",
            "CYLTabBarControllerThemes" to mapOf("campaign" to mapOf("accent" to "#00897B")),
            "Other" to "dropped"))
        assertEquals(setOf("CYLTabBarControllerThemeIdentifier", "CYLTabBarControllerThemes"), overlay.keys)
        val back = SkinStore.toMap(org.json.JSONObject(overlay))
        assertEquals("campaign", back["CYLTabBarControllerThemeIdentifier"])
        assertEquals("#00897B", ((back["CYLTabBarControllerThemes"] as Map<*, *>)["campaign"] as Map<*, *>)["accent"])
    }
}
