package com.cyl.tabbar.example.remoteconfig

import androidx.test.core.app.ApplicationProvider
import android.content.Context
import com.cyl.tabbar.CYLThemeManager
import com.cyl.tabbar.demo.DemoTheme
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * [EN] The fake Remote Config server (publish, version, offline, reset), the skin catalog and the page colors.
 * [CN] fake Remote Config 服务器（发布、版本、离线、重置）、皮肤目录与页面颜色。
 */
@RunWith(RobolectricTestRunner::class)
class FakeRemoteConfigTest {
    private val context: Context get() = ApplicationProvider.getApplicationContext()

    @Before
    fun freshServer() = FakeRemoteConfigBackend.reset(context)

    @Test
    fun theServerStartsWithTheTemplateOfTheApp() {
        assertEquals(1, FakeRemoteConfigBackend.version(context))
        assertEquals("campaign", FakeRemoteConfigBackend.skin(context))
    }

    @Test
    fun aPublishRaisesTheVersionAndChangesTheSkinOnly() {
        val before = FakeRemoteConfigBackend.template(context)
        assertEquals(2, FakeRemoteConfigBackend.publish(context, "Christmas"))
        assertEquals("Christmas", FakeRemoteConfigBackend.skin(context))
        assertEquals(2, FakeRemoteConfigBackend.version(context))
        // [EN] The other parameters stay. [CN] 其他参数不变。
        assertEquals(FakeRemoteConfigBackend.publishedValue(before, "CYLTabBarControllerTabBarItemsAttributes"),
            FakeRemoteConfigBackend.publishedValue(FakeRemoteConfigBackend.template(context), "CYLTabBarControllerTabBarItemsAttributes"))
    }

    @Test
    fun theFollowSystemParameterIsABooleanThatTheLibraryMapsToText() {
        FakeRemoteConfigBackend.publish(context, "Ocean", followsSystem = true)
        val payload = RemoteConfigSources.payloadFromTemplate(FakeRemoteConfigBackend.template(context))
        assertEquals("true", payload.values[FakeRemoteConfigBackend.FOLLOWS_SYSTEM_KEY])
        assertEquals("Ocean", payload.values[FakeRemoteConfigBackend.SKIN_KEY])
    }

    @Test
    fun anOfflineServerFailsTheFetchAndKeepsItsVersion() {
        FakeRemoteConfigBackend.setOffline(context, true)
        try {
            FakeRemoteConfigBackend.fetchNow(context)
            fail("offline")
        } catch (expected: java.io.IOException) {
            assertTrue(expected.message!!.contains("offline"))
        }
        FakeRemoteConfigBackend.setOffline(context, false)
        assertEquals(1 to FakeRemoteConfigBackend.template(context), FakeRemoteConfigBackend.fetchNow(context))
    }

    @Test
    fun theConsoleOffersTheSeventeenSkinsOfTheIosExampleAndTheRemoteOnlyOne() {
        assertEquals(18, Skins.consoleSkins.size)
        assertEquals("Default", Skins.consoleSkins.first())
        assertTrue(Skins.consoleSkins.containsAll(listOf("Grapefruit", "Dark", "Spring Festival", "Ocean", "Network", "campaign")))
    }

    @Test
    fun aSkinTheAppNeverShippedIsRegisteredFromItsColors() {
        val manager = CYLThemeManager()
        val themes = mapOf("campaign" to mapOf("CYLTabBarBackgroundColor" to "#004D40", "CYLTabBarItemTitleColor" to "#B2DFDB", "CYLTabBarItemSelectedTitleColor" to "#FFFFFF"))
        Skins.register(manager, themes)
        val campaign = manager.themeForIdentifier("campaign") as DemoTheme
        assertEquals(0xFF004D40.toInt(), campaign.bar)
        assertEquals(0xFFFFFFFF.toInt(), campaign.tint)
        assertTrue(manager.themeIdentifiers.containsAll(Skins.consoleSkins - "campaign"))
    }

    @Test
    fun followingTheSystemChoosesDarkInDarkModeAndTheChosenSkinOtherwise() {
        val manager = CYLThemeManager()
        Skins.register(manager, null)
        Skins.apply(manager, "Christmas", followsSystem = true, dark = true)
        assertEquals("Dark", manager.currentThemeIdentifier)
        assertEquals("Christmas", manager.identifierForTrait!!(false))
        Skins.apply(manager, "Christmas", followsSystem = false, dark = true)
        assertEquals("Christmas", manager.currentThemeIdentifier)
        assertEquals(null, manager.identifierForTrait)
        Skins.apply(manager, "NoSuchSkin", followsSystem = false, dark = false)
        assertEquals("Default", manager.currentThemeIdentifier)
    }

    @Test
    fun thePageColorsFollowTheBarOfTheSkin() {
        val plain = Skins.pageColors(null)
        val christmas = Skins.pageColors(DemoTheme.all.first { it.name == "Christmas" })
        assertEquals(0xFFFFFFFF.toInt(), plain.background)
        assertNotEquals(plain.background, christmas.background)
        assertEquals(DemoTheme.all.first { it.name == "Christmas" }.bar, christmas.accent)
    }

    @Test
    fun theTemplateCarriesTheBadgesAndAPublishChangesOneTabOnly() {
        assertEquals("NEW", FakeRemoteConfigBackend.badge(context, "message"))
        assertEquals("dot", FakeRemoteConfigBackend.badge(context, "me"))
        assertEquals(2, FakeRemoteConfigBackend.publishBadge(context, "message", "12"))
        assertEquals("12", FakeRemoteConfigBackend.badge(context, "message"))
        assertEquals("the other tab keeps its badge", "dot", FakeRemoteConfigBackend.badge(context, "me"))
        assertEquals("the skin stays", "campaign", FakeRemoteConfigBackend.skin(context))
        FakeRemoteConfigBackend.publishBadge(context, "message", "")
        assertEquals("\"\" clears it", "", FakeRemoteConfigBackend.badge(context, "message"))
    }

    @Test
    fun theOverlayKeepsTheBadgeKeysOfTheRemoteTabsByIdentifier() {
        val overlay = SkinStore.overlayOf(mapOf("CYLTabBarControllerTabBarItemsAttributes" to listOf(
            mapOf("CYLTabBarItemIdentifier" to "home", "CYLTabBarItemTitle" to "Remote Home"),
            mapOf("CYLTabBarItemIdentifier" to "message", "CYLTabBarItemTitle" to "Remote Message", "CYLTabBarItemBadgeValue" to "NEW"),
        )))
        assertEquals(mapOf("message" to mapOf("CYLTabBarItemBadgeValue" to "NEW")), overlay[SkinStore.BADGES])
    }
}
