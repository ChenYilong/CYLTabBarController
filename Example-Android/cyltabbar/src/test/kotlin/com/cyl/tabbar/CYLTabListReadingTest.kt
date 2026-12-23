package com.cyl.tabbar

import com.cyl.tabbar.CYLTabPairing.Reading
import org.junit.Assert.assertEquals
import org.junit.Assert.assertArrayEquals
import org.junit.Test

/**
 * [EN] How a list from the app is read on a reordered bar, row by row, and which tabs are the same tab.
 * [CN] 已重排的栏如何解读 App 给出的列表（逐行），以及哪些 Tab 是同一个 Tab。
 */
class CYLTabListReadingTest {

    private val a = "a"
    private val b = "b"
    private val c = "c"
    private val d = "d"

    /** [EN] The app's order, and the order shown after the user swapped `b` and `c`. [CN] App 顺序，以及用户交换 `b` 与 `c` 之后的显示顺序。 */
    private val app = listOf(a, b, c, d)
    private val shown = listOf(a, c, b, d)

    private fun read(pages: List<String?>, sameIdentifiers: Boolean = true, keyed: Boolean = true) =
        CYLTabPairing.reading(shown, app, pages, sameIdentifiers, keyed)

    @Test
    fun knownPagesAreANewOrderOrARemoval() {
        assertEquals(Reading.SAME_PAGES, read(listOf(d, c, b, a), sameIdentifiers = false))
        assertEquals(Reading.REMOVAL, read(listOf(d, a, b)))
        assertEquals(Reading.AS_GIVEN, read(listOf(a, b, c, d, a)))
    }

    @Test
    fun oneNewPage() {
        assertEquals("kept pages at their shown places", Reading.AS_SHOWN, read(listOf(a, c, "x", d), sameIdentifiers = false, keyed = false))
        assertEquals("the app's own page list", Reading.APP_PAGES, read(listOf(a, b, c, "x")))
        assertEquals("the app's list with other identifiers", Reading.AS_GIVEN, read(listOf(a, b, c, "x"), sameIdentifiers = false))
        assertEquals("neither", Reading.AS_GIVEN, read(listOf(c, a, b, "x")))
    }

    @Test
    fun severalNewPages() {
        assertEquals(Reading.AS_SHOWN, read(listOf(a, c, "x", "y")))
        assertEquals("all new", Reading.AS_SHOWN, read(listOf("w", "x", "y", "z")))
        assertEquals("without a key the list is the new order", Reading.AS_GIVEN, read(listOf(a, c, "x", "y"), keyed = false))
        assertEquals("a kept page whose two places differ", Reading.APP_PAGES, read(listOf(a, b, "x", "y")))
        assertEquals("only the locked first tab is kept", Reading.AS_GIVEN, read(listOf(a, "x", "y", "z"), sameIdentifiers = false))
        assertEquals("other identifiers", Reading.AS_GIVEN, read(listOf(a, c, "x", "y"), sameIdentifiers = false))
    }

    @Test
    fun anotherCountIsTakenAsGiven() {
        assertEquals(Reading.AS_GIVEN, read(listOf(a, c, "x")))
        assertEquals(Reading.AS_GIVEN, read(listOf(a, c, b, d, "x")))
    }

    private fun places(pages: List<String>, identifiers: List<String?>, pageIdentifiers: List<String?> = List(pages.size) { null }) =
        CYLTabPairing.places(shown, listOf("A", "C", "B", null), listOf(null, "web", null, null), listOf(0, 2, 1, 3), pages, identifiers, pageIdentifiers)

    @Test
    fun tabsWithDifferentIdentifiersAreDifferentTabs() {
        assertArrayEquals("a new identifier continues nothing", intArrayOf(0, -1, 2, 3), places(listOf(a, "x", b, d), listOf("A", "G", "B", null)))
        assertArrayEquals("nor by its page ID", intArrayOf(0, -1, 2, 3), places(listOf(a, "x", b, d), listOf("A", "G", "B", null), listOf(null, "web", null, null)))
    }

    @Test
    fun aTabWithoutAnIdentifierIsFoundByPageIdOrPosition() {
        assertArrayEquals(intArrayOf(0, 1, 2, 3), places(listOf(a, "x", b, d), listOf("A", null, "B", null)))
        assertArrayEquals("the same page is the same tab whatever it is called", intArrayOf(0, 1, 2, 3), places(listOf(a, c, b, d), listOf("A", "Z", "B", null)))
    }
}
