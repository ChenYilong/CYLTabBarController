package com.cyl.tabbar

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The two layout functions of the bar with a plus button (docs/PlusButton-Symmetry.md, "Rules"): the pure layout `N, C` and
 *      `resolvePlusLayout(n, style row, plusPage, requestedIndex, symmetric)`, against the shared case table
 *      `docs/PlusButton-Symmetry-Cases.json` (version 2) that every platform's unit test reads. For the Android rows of `styles`, every `n`,
 *      every requested index (absent, first, middle, last, beyond, negative), every plus page and symmetry true or not implemented give the
 *      table's row, whatever the requested index and the plus page are; false gives the answers recorded from the previous release
 *      (`plusbutton-symmetry-previous-release.tsv`).
 * [CN] 带 PlusButton 的 TabBar 的两个布局函数（docs/PlusButton-Symmetry.md「Rules」）：纯布局 `N, C` 与
 *      `resolvePlusLayout(n, 样式行, plusPage, requestedIndex, symmetric)`，对照每个平台的单元测试都读取的共享用例表
 *      `docs/PlusButton-Symmetry-Cases.json`（版本 2）。对 `styles` 中的 Android 行，每个 `n`、每个请求的下标（缺省、第一个、中间、最后一个、越界、负数）、
 *      每个 plusPage 以及 symmetric 为 true 或未实现，都得到表中的那一行，与请求的下标和 plusPage 无关；false 得到从上一个版本记录下来的答案
 *      （`plusbutton-symmetry-previous-release.tsv`）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPlusButtonLayoutTest {
    private val support = CYLPlusSymmetrySupport

    @Test
    fun theCaseTableIsVersionTwo() {
        assertEquals(2, support.version())
    }

    /** [EN] The pure layout `N, C` for every row of `expected`, `capacity 1` (every C below 2) and `null` (no limit) included. [CN] 对 `expected` 每一行的纯布局 `N, C`，包括 `capacity 1`（所有小于 2 的 C）与 `null`（没有限制）。 */
    @Test
    fun thePureLayoutFollowsEveryRowOfTheTable() {
        val rows = support.expectedRows()
        assertEquals(4 * 9, rows.size)
        for (row in rows) {
            val where = "capacity=${row.capacity} n=${row.n}"
            val layout = CYLPlusButtonLayout.symmetricLayout(row.n, row.capacity)
            assertEquals("visible, $where", row.visible, layout.visible)
            assertEquals("more, $where", row.more, layout.more)
            assertEquals("plus index, $where", row.plusIndex, layout.plusIndex)
            if (!row.exemptFromSymmetry) assertEquals("both sides hold the same number of items, $where", layout.plusIndex, layout.slotCount - layout.plusIndex)
        }
        // [EN] Every C below 2 is the same row: capacity 1 stands for 0, 1 and a negative C. [CN] 所有小于 2 的 C 都是同一行：capacity 1 代表 0、1 与负数。
        for (capacity in listOf(0, 1, -3)) for (n in 0..8) assertEquals("C=$capacity n=$n", CYLPlusButtonLayout.symmetricLayout(n, 1).copy(capacity = capacity), CYLPlusButtonLayout.symmetricLayout(n, capacity))
    }

    @Test
    fun resolvePlusLayoutFollowsTheTableForEveryAndroidRowAndInput() {
        val expected = support.expectedRows()
        var checked = 0
        for (style in support.androidStyles()) for (plusPage in style.plusPages) for (n in support.inputNumbers()) {
            checked += assertRowForEveryInput(support.expected(expected, style, n), style, plusPage, n)
        }
        // [EN] page 1 + noPage 1 + showsAllTabs 2 + scroll 2 plus pages, 9 tabs, 6 requested indexes, 2 symmetric values. [CN] 页面行 1 + 无页面行 1 + showsAllTabs 2 + 滚动 2 个 plusPage，9 个 Tab，6 种请求下标，2 种 symmetric 取值。
        assertEquals((1 + 1 + 2 + 2) * 9 * 6 * 2, checked)
    }

    // [EN] One row of the table for every requested index and both symmetric values; the count of checks. [CN] 表中一行对应每个请求下标与两种 symmetric 取值；返回检查次数。
    private fun assertRowForEveryInput(row: CYLPlusSymmetrySupport.Expected, style: CYLPlusSymmetrySupport.Style, plusPage: Boolean, n: Int): Int {
        var checked = 0
        for ((name, requested) in support.requestedIndexes(n)) for (symmetric in listOf(true, null)) {
            val where = "${style.id} plusPage=$plusPage n=$n requested=$name symmetric=$symmetric"
            val layout = CYLPlusButtonLayout.resolvePlusLayout(n, style.row, plusPage, requested.takeIf { name != "absent" && name != "negative" }, symmetric)
            assertEquals("visible, $where", row.visible, layout.visible)
            assertEquals("more, $where", row.more, layout.more)
            assertEquals("plus index, $where", row.plusIndex, layout.plusIndex)
            assertEquals("C, $where", style.capacity, layout.capacity)
            // [EN] A custom index passed as a number (also -1 and above the items) changes nothing. [CN] 以数字传入的自定义下标（包括 -1 与超出项数）不改变结果。
            assertEquals("a number does not move it, $where", layout, CYLPlusButtonLayout.resolvePlusLayout(n, style.row, plusPage, requested, symmetric))
            checked++
        }
        return checked
    }

    /** [EN] The two sameAs rows (React Native, Flutter) run the Android rows, so the Android rows are the ones listed. [CN] 两个 sameAs 行（React Native、Flutter）运行 Android 行，所以就是列出的 Android 行。 */
    @Test
    fun theSameAsRowsRunTheAndroidRows() {
        assertEquals(listOf("reactnative-android", "flutter-android"), support.sameAsAndroidIds())
        assertEquals(listOf("android-page", "android-noPage", "android-showsAllTabs", "android-scroll"), support.androidStyles().map { it.id })
    }

    /** [EN] `C` comes from the code the previous fold used, not from literals: 4 with a plus page, 5 without, none when lifted. [CN] `C` 来自上一个版本折叠所用的代码，而不是字面量：有页面为 4，没有为 5，取消限制时没有。 */
    @Test
    fun theCapacityOfTheFunctionIsTheRowsCapacity() {
        for (style in support.androidStyles()) for (plusPage in style.plusPages) {
            assertEquals("${style.id} plusPage=$plusPage", style.capacity, CYLPlusButtonLayout.capacity(plusPage, style.unlimited))
        }
        assertEquals(5, CYLPlusButtonLayout.UIKIT_VIEW_CONTROLLER_LIMIT)
    }

    @Test
    fun theSymmetricIndexIsHalfTheItemsBesideThePlusButtonWheneverItIsNotOneTab() {
        for (n in 2..8) for (capacity in listOf(2, 3, 4, 5, 6, null)) {
            val layout = CYLPlusButtonLayout.symmetricLayout(n, capacity)
            assertEquals("n=$n capacity=$capacity", layout.slotCount / 2, layout.plusIndex)
            assertEquals("n=$n capacity=$capacity: an even number of items", 0, layout.slotCount % 2)
            assertEquals("every tab once", (0 until n).toList(), layout.visible + layout.more)
            if (layout.hasMore) assertTrue("More is never a single tab: $n $capacity", layout.more.size >= 2)
            if (capacity != null) assertTrue("no more items than C: $n $capacity", layout.slotCount <= capacity)
        }
    }

    @Test
    fun withoutAPlusButtonTheFoldIsThePreviousOne() {
        for (n in 0..8) for (plusPage in listOf(false, true)) for (unlimited in listOf(false, true)) {
            val layout = CYLPlusButtonLayout.layout(n, hasPlus = false, plusHasPage = plusPage, unlimited = unlimited, symmetric = true, requestedIndex = 0)
            val previous = CYLPlusButtonLayout.layout(n, hasPlus = false, plusHasPage = plusPage, unlimited = unlimited, symmetric = false, requestedIndex = 0)
            assertEquals("n=$n page=$plusPage unlimited=$unlimited", previous, layout)
            assertEquals(-1, layout.plusIndex)
        }
    }

    /** [EN] With symmetry off the function gives what the previous release's bar showed for the same input (recorded, see the .tsv header). [CN] 关闭对称时，函数给出上一个版本的 TabBar 对同一输入的显示结果（已记录，见 .tsv 表头）。 */
    @Test
    fun withSymmetryOffTheFunctionIsThePreviousRelease() {
        val golden = CYLPreviousReleaseGolden.rows()
        assertEquals(2 * 2 * 9 * 6, golden.size)
        for (row in golden) {
            val layout = CYLPlusButtonLayout.layout(row.n, hasPlus = true, plusHasPage = row.plusPage, unlimited = row.unlimited, symmetric = false, requestedIndex = row.requested)
            assertEquals("visible, $row", row.visibleTabs, layout.visibleTabs)
            assertEquals("More, $row", row.hasMore, layout.hasMore)
            assertEquals("plus index, $row", row.plusIndex, layout.plusIndex)
        }
    }

    /** [EN] A request is never read while the bar is symmetric: the answer for any request is the answer for none. [CN] 对称时从不读取请求的下标：任何请求的答案都与没有请求相同。 */
    @Test
    fun aRequestedIndexNeverMovesASymmetricPlusButton() {
        for (n in 0..8) for (plusPage in listOf(false, true)) for (unlimited in listOf(false, true)) {
            val none = CYLPlusButtonLayout.layout(n, true, plusPage, unlimited, true, CYLPlusButton.INDEX_NOT_SET)
            for (requested in -3..12) assertEquals("n=$n requested=$requested", none, CYLPlusButtonLayout.layout(n, true, plusPage, unlimited, true, requested))
        }
    }
}
