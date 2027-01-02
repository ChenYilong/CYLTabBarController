package com.cyl.tabbar

import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The default key of the stored tab order (docs/More-Sheet.md, "API"): it names the class, also for an anonymous subclass, and a
 *      minified app keeps that name.
 * [CN] Tab 存储顺序的默认键（docs/More-Sheet.md「API」）：包含类名（匿名子类同样如此），混淆后的 App 保留该类名。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabOrderStorageKeyTest {

    private fun tabs() = listOf(CYLPlusSymmetrySupport.Page())

    @Test
    fun theDefaultKeyNamesTheClass() = withActivity { activity: FragmentActivity ->
        val library = CYLTabBarController(activity, tabs(), attributes("A"))
        val first = object : CYLTabBarController(activity, tabs(), attributes("A")) {}
        val second = object : CYLTabBarController(activity, tabs(), attributes("A")) {}
        assertEquals("cyl.tabOrder.CYLTabBarController", library.cyl_tabOrderStorageKey)
        assertNotEquals("cyl.tabOrder.", first.cyl_tabOrderStorageKey)
        assertNotEquals(first.cyl_tabOrderStorageKey, second.cyl_tabOrderStorageKey)
    }

    @Test
    fun aMinifiedAppKeepsTheNamesOfSubclasses() {
        val rules = java.io.File("consumer-rules.pro").readLines().map { it.trim() }
        assertTrue("the rule is not commented out", rules.any { it.startsWith("-keepnames class * extends com.cyl.tabbar.CYLTabBarController") })
        val build = java.io.File("build.gradle.kts").readLines().map { it.trim() }
        assertTrue("and apps get it", build.any { !it.startsWith("//") && it.contains("consumerProguardFiles(\"consumer-rules.pro\")") })
    }
}
