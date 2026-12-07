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
        assertEquals("dark", payload.values["CYLTabBarControllerThemeIdentifier"])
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
}
