package com.cyl.tabbar

import android.graphics.drawable.ColorDrawable
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] `CYLLocalizedString()`, `CYLLocalizedStringForLanguage()` and `CYLLocalizedTabBarItemsAttributes()`.
 * [CN] `CYLLocalizedString()`、`CYLLocalizedStringForLanguage()` 与 `CYLLocalizedTabBarItemsAttributes()`。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLLocalizedStringTest {
    @After
    fun tearDown() {
        CYLLocalization.language = null
    }

    @Test
    fun aKeyOfTheLibraryComesBackInTheChosenLanguage() = withActivity { activity ->
        assertEquals("Plus button", CYLLocalizedString(activity, "加号按钮"))
        CYLLocalization.language = "es"
        assertEquals("Botón más", CYLLocalizedString(activity, "加号按钮"))
        CYLLocalization.language = "zh-Hans"
        assertEquals("加号按钮", CYLLocalizedString(activity, "加号按钮"))
    }

    @Test
    fun aPlaceholderStaysForTheCallerToFormat() = withActivity { activity ->
        assertEquals("3 new messages", String.format(CYLLocalizedString(activity, "%@ 条新消息"), 3))
    }

    @Test
    fun anUnknownOrEmptyKeyIsReturnedAsItIs() = withActivity { activity ->
        assertEquals("首页", CYLLocalizedString(activity, "首页"))
        assertEquals("", CYLLocalizedString(activity, ""))
        assertEquals("", CYLLocalizedString(activity, null))
    }

    @Test
    fun theLanguageArgumentWinsAndNullIsTheDevice() = withActivity { activity ->
        CYLLocalization.language = "es"
        assertEquals("Botón más", CYLLocalizedStringForLanguage(activity, "加号按钮", "es"))
        assertEquals("加号按钮", CYLLocalizedStringForLanguage(activity, "加号按钮", "zh-Hans"))
        // [EN] null is the device language, not the language the app chose, as on iOS. [CN] null 为设备语言，而不是 App 选择的语言，与 iOS 相同。
        assertEquals("Plus button", CYLLocalizedStringForLanguage(activity, "加号按钮", null))
    }

    @Test
    fun localizeTextsTranslatesTheTextsOfAViewTree() = withActivity { activity ->
        CYLLocalization.language = "es"
        val root = android.widget.LinearLayout(activity)
        val label = android.widget.TextView(activity).apply { text = "加号按钮" }
        val button = android.widget.Button(activity).apply { text = "更多" }
        val input = android.widget.EditText(activity).apply { hint = "加号按钮" }
        val other = android.widget.TextView(activity).apply { text = "首页" }
        listOf(label, button, input, other).forEach { root.addView(it) }
        root.cyl_localizeTexts()
        assertEquals("Botón más", label.text.toString())
        assertEquals("Más", button.text.toString())
        assertEquals("Botón más", input.hint.toString())
        assertEquals("首页", other.text.toString())
    }

    @Test
    fun itemAttributesLocalizeTheTitlesAndKeepTheImagesByIndex() = withActivity { activity ->
        val image = ColorDrawable(1)
        val selected = ColorDrawable(2)
        val dark = ColorDrawable(3)
        CYLLocalization.language = "es"
        val items = CYLLocalizedTabBarItemsAttributes(activity, listOf("加号按钮", "首页"), listOf(image), listOf(image, selected), mapOf(1 to dark))
        assertEquals("Botón más", items[0][CYLConstants.CYLTabBarItemTitle])
        assertEquals("首页", items[1][CYLConstants.CYLTabBarItemTitle])
        assertEquals(image, items[0][CYLConstants.CYLTabBarItemImage])
        assertNull(items[1][CYLConstants.CYLTabBarItemImage])
        assertEquals(selected, items[1][CYLConstants.CYLTabBarItemSelectedImage])
        assertNull(items[0][CYLConstants.CYLTabBarItemDarkImage])
        assertEquals(dark, items[1][CYLConstants.CYLTabBarItemDarkImage])
    }
}
