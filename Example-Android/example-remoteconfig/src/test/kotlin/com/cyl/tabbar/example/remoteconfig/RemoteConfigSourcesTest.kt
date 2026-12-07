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
 *      three tabs of the bundled template. UNVERIFIED: written statically (2026-12-07), never run.
 * [CN] 演示对模板与拉取响应的解析，以及本库把两者映射为带有内置模板三个 Tab 的 TabBar 配置。未验证：静态编写（2026-12-07），从未运行。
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
    fun theTemplateChoosesASkinThatTheAppNeverShipped() {
        val shipped = org.json.JSONObject(java.io.File("src/main/assets/RemoteConfigDemo/default_configuration.json").readText())
            .getJSONObject("CYLTabBarControllerThemes").keys().asSequence().toSet()
        val values = RemoteConfigSources.payloadFromTemplate(template).values
        val skins = org.json.JSONObject(values.getValue("CYLTabBarControllerThemes") as String).keys().asSequence().toSet()
        assertEquals("campaign", values["CYLTabBarControllerThemeIdentifier"])
        assertEquals(setOf("classic", "festival", "night"), shipped)
        // [EN] The remote set replaces the bundled one as a whole, so it holds every shipped skin and the new one. [CN] 远程集合整体替换内置集合，因此包含所有随包皮肤和新皮肤。
        assertEquals(shipped + "campaign", skins)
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
