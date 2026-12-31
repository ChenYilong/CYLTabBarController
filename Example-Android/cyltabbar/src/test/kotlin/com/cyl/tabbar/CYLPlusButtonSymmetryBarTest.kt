package com.cyl.tabbar

import android.view.View
import android.view.ViewGroup
import android.widget.ScrollView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import kotlin.math.abs

/**
 * [EN] The real tab bar with a plus button that keeps the bar symmetric (docs/PlusButton-Symmetry.md): the shared case table on the bar,
 *      the previous release with symmetry off, the default when the method is not implemented, the custom plus index that no longer acts,
 *      "More" (its dot, its selection, its list), right to left, and the plus button's center against the bar's.
 * [CN] 带有保持 TabBar 对称的 PlusButton 的真实 TabBar（docs/PlusButton-Symmetry.md）：共享用例表在 TabBar 上的表现、关闭对称时的上一个版本、
 *      未实现该方法时的默认值、不再生效的自定义 PlusButton 下标、「更多」（圆点、选中、列表）、从右到左，以及 PlusButton 中心与 TabBar 中心的对比。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPlusButtonSymmetryBarTest {
    private val support = CYLPlusSymmetrySupport

    private fun moreRows(controller: CYLTabBarController): List<View> {
        val content = (controller.cyl_moreViewController.view as ScrollView).getChildAt(0) as ViewGroup
        return (1 until content.childCount).map { content.getChildAt(it) }
    }

    /** [EN] The rows of the open sheet: the views that carry a description, in order. [CN] 打开的面板中的各行：按顺序带描述的视图。 */
    private fun sheetRows(controller: CYLTabBarController): List<View> {
        fun collect(view: View): List<View> =
            if (view.contentDescription != null) listOf(view)
            else (view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { collect(group.getChildAt(it)) } }.orEmpty()
        return controller.cyl_moreSheet.layerView?.let(::collect).orEmpty()
    }

    /** [EN] The rows of the folded tabs: the sheet lists every tab, the folded ones last. [CN] 折叠 Tab 的行：面板列出全部 Tab，折叠的排在最后。 */
    private fun foldedSheetRows(controller: CYLTabBarController) = sheetRows(controller).drop(controller.tabBar.cyl_visibleTabCount)

    // MARK: - The shared table on the real bar 共享用例表在真实 TabBar 上

    /**
     * [EN] The real bar for every Android row of the table, every `n`, every requested index (absent, first, middle, last, beyond, negative)
     *      and symmetry true or not implemented, in the default style; the same bar reads the table's row through its public readers.
     * [CN] 对表中每个 Android 行、每个 `n`、每个请求的下标（缺省、第一个、中间、最后一个、越界、负数）以及 symmetric 为 true 或未实现，
     *      在默认样式下的真实 TabBar；同一个 TabBar 通过其公开的读取方法给出表中的那一行。
     */
    @Test
    fun theRealBarFollowsTheSharedTable() {
        val expected = support.expectedRows()
        var checked = 0
        for (style in support.androidStyles()) for (plusPage in style.plusPages) for (n in support.inputNumbers()) for ((name, requested) in support.requestedIndexes(n)) for (symmetric in listOf(true, null)) {
            val row = support.expected(expected, style, n)
            val where = "${style.id} plusPage=$plusPage n=$n requested=$name symmetric=$symmetric"
            withActivity { activity ->
                val built = support.build(activity, n, plusPage, style.unlimited, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = requested, scroll = style.scroll))
                try {
                    if (style.scroll) assertScrollRow(built, n, requested, where) else assertRow(built, row, n, where)
                    checked++
                } finally {
                    built.close()
                }
            }
        }
        assertEquals((1 + 1 + 2 + 2) * 9 * 6 * 2, checked)
    }

    /**
     * [EN] The grid the tests loop over is the case file's `inputs`: the same tab counts, requested indexes (named, in order), symmetric
     *      values and plus page values. A value added to the file without the loops fails here, instead of going unchecked.
     * [CN] 测试遍历的网格就是用例文件的 `inputs`：相同的 Tab 数、请求的下标（按名称与顺序）、symmetric 取值与 PlusButton 页面取值。
     *      只在文件中新增取值而测试不遍历时，这里会失败，而不是悄悄不被检查。
     */
    @Test
    fun theGridOfTheTestsIsTheInputsOfTheCaseFile() {
        val inputs = support.inputs()
        fun strings(name: String) = (0 until inputs.getJSONArray(name).length()).map { inputs.getJSONArray(name).get(it).toString() }
        assertEquals((0..8).map { it.toString() }, strings("n"))
        assertEquals(listOf("absent", "first", "middle", "last", "beyond", "negative"), strings("requestedIndex"))
        assertEquals(support.requestedIndexes(6).keys.toList(), strings("requestedIndex"))
        assertEquals(listOf("true", "false", "notImplemented"), strings("symmetric"))
        assertEquals(listOf(true, false, null), support.symmetricValues)
        assertEquals(listOf("false", "true"), strings("plusPage"))
    }

    /** [EN] The four style types share each row (`styles` of the table). [CN] 四种样式类型共用每一行（用例表的 `styles`）。 */
    @Test
    fun everyStyleTypeOfARowGivesTheSameLayout() {
        val expected = support.expectedRows()
        for (style in support.androidStyles()) for (type in style.styleTypes) for (plusPage in style.plusPages) for (n in support.inputNumbers()) {
            val row = support.expected(expected, style, n)
            val where = "${style.id} $type plusPage=$plusPage n=$n"
            withActivity { activity ->
                val built = support.build(activity, n, plusPage, style.unlimited, symmetric = true, options = CYLPlusSymmetrySupport.Options(style = type, scroll = style.scroll))
                try {
                    if (style.scroll) assertScrollRow(built, n, CYLPlusButton.INDEX_NOT_SET, where) else assertRow(built, row, n, where)
                } finally {
                    built.close()
                }
            }
        }
    }

    // [EN] A scroll mode does not use the symmetric layout (docs/Tab-Bar-Scroll.md, F1): every tab, no "More", the plus button at its own index.
    // [CN] 滚动模式不使用对称布局（docs/Tab-Bar-Scroll.md 的 F1）：显示全部 Tab，没有「更多」，PlusButton 位于自身下标。
    private fun assertScrollRow(built: CYLPlusSymmetrySupport.Built, n: Int, requested: Int, where: String) {
        val bar = built.bar
        assertEquals("visible tabs, $where", n, bar.cyl_visibleTabCount)
        assertNull("no More, $where", bar.cyl_moreButton)
        assertEquals("plus index, $where", if (requested in 0..n) requested else n / 2, bar.plusButtonIndex())
        assertEquals("every tab beside the plus button, $where", n, bar.cyl_visibleControls().size)
    }

    private fun assertRow(built: CYLPlusSymmetrySupport.Built, row: CYLPlusSymmetrySupport.Expected, n: Int, where: String) {
        val bar = built.bar
        assertEquals("visible tabs, $where", row.visible.size, bar.cyl_visibleTabCount)
        assertEquals("More, $where", row.more.isNotEmpty(), bar.cyl_moreButton != null)
        assertEquals("plus index, $where", row.plusIndex, bar.plusButtonIndex())
        assertEquals("items beside the plus button, $where", row.visible.size + (if (row.more.isEmpty()) 0 else 1), bar.cyl_visibleControls().size)
        assertEquals("every tab keeps its button, $where", n, bar.tabBarButtonArray.size)
        assertEquals("the folded tabs are the table's, $where", row.more, bar.tabBarButtonArray.filter { it.visibility == View.GONE }.map { it.index })
        if (!row.exemptFromSymmetry) assertEquals("the same number of items on both sides, $where", bar.plusButtonIndex(), bar.cyl_visibleControls().size - bar.plusButtonIndex())
    }

    /**
     * [EN] "Assert that the platform's own `C` for each style row equals the row's `capacity`": the `C` the bar computes (`cyl_layout()`), not
     *      a copy, for every row and every style type, with a plus button and with its page where the row says so.
     * [CN] “断言平台自身的 `C` 等于该样式行的 `capacity`”：TabBar 计算出的 `C`（`cyl_layout()`），不是副本，针对每个样式行与每种样式类型，
     *      有 PlusButton，且行要求有页面时带页面。
     */
    @Test
    fun theCapacityTheBarComputesIsTheRowsCapacity() {
        for (style in support.androidStyles()) for (type in style.styleTypes) for (plusPage in style.plusPages) withActivity { activity ->
            val built = support.build(activity, 5, plusPage, style.unlimited, symmetric = true, options = CYLPlusSymmetrySupport.Options(style = type, scroll = style.scroll))
            try {
                assertEquals("${style.id} $type plusPage=$plusPage", style.capacity, built.bar.cyl_layout().capacity)
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] Under true each public reader of the plus index returns the layout result, also when the subclass overrides
     *      `indexOfPlusButtonInTabBar()`: `cyl_plusButtonIndex`, the global `CYLPlusButtonIndex`, the plus button's own
     *      `cyl_tabBarChildViewControllerIndex` and `cyl_tabBarItemVisibleIndex`, and `indexForTabbarItemsCount`.
     * [CN] 为 true 时，PlusButton 下标的每个公开读取方法都返回布局结果，即使子类重写了 `indexOfPlusButtonInTabBar()`：`cyl_plusButtonIndex`、全局
     *      `CYLPlusButtonIndex`、PlusButton 自己的 `cyl_tabBarChildViewControllerIndex` 与 `cyl_tabBarItemVisibleIndex`，以及 `indexForTabbarItemsCount`。
     */
    @Test
    fun everyPublicReaderReturnsTheLayoutResultEvenWhenTheSubclassOverridesTheIndex() {
        for (n in listOf(4, 5, 6, 7)) for (requested in listOf(0, 1, n)) withActivity { activity ->
            val built = support.build(activity, n, plusPage = true, unlimited = false, symmetric = true, options = CYLPlusSymmetrySupport.Options(requested = requested))
            try {
                support.layout(built.controller)
                val bar = built.bar
                val plus = bar.plusButton!!
                val expected = CYLPlusButtonLayout.resolvePlusLayout(n, CYLPlusButtonLayout.Row.Page, true, requested, true).plusIndex
                val where = "n=$n requested=$requested"
                assertEquals("plusButtonIndex, $where", expected, bar.plusButtonIndex())
                assertEquals("cyl_plusButtonIndex, $where", expected, bar.cyl_plusButtonIndex)
                assertEquals("the global CYLPlusButtonIndex, $where", expected, CYLTabBar.CYLPlusButtonIndex)
                assertEquals("the plus button's cyl_tabBarChildViewControllerIndex, $where", expected, plus.cyl_tabBarChildViewControllerIndex)
                assertEquals("the plus button's cyl_tabBarItemVisibleIndex, $where", expected, plus.cyl_tabBarItemVisibleIndex)
                assertEquals("indexForTabbarItemsCount, $where", expected, CYLPlusButton.indexForTabbarItemsCount(bar.cyl_visibleControls().size, built.context))
                // [EN] The slots left of the plus button are the first `expected` visible controls. [CN] PlusButton 左侧的 slot 是前 `expected` 个可见控件。
                assertEquals("items on the left, $where", expected, bar.cyl_visibleControls().count { it.left < plus.left })
            } finally {
                built.close()
            }
        }
    }

    // MARK: - False is the previous release 关闭对称即上一个版本

    @Test
    fun withSymmetryOffTheRealBarIsThePreviousRelease() {
        val golden = CYLPreviousReleaseGolden.rows().associateBy { CYLPreviousReleaseGolden.key(it.plusPage, it.unlimited, it.n, it.requestedName) }
        var checked = 0
        for (plusPage in listOf(false, true)) for (unlimited in listOf(false, true)) for (n in 0..8) for ((name, requested) in support.requestedIndexes(n)) {
            val row = golden.getValue(CYLPreviousReleaseGolden.key(plusPage, unlimited, n, name))
            withActivity { activity ->
                val built = support.build(activity, n, plusPage, unlimited, symmetric = false, options = CYLPlusSymmetrySupport.Options(requested = requested))
                try {
                    val probe = built.probe()
                    assertEquals("visible tabs, $row", row.visibleTabs, probe.visibleTabs)
                    assertEquals("More, $row", row.hasMore, probe.hasMore)
                    assertEquals("plus index, $row", row.plusIndex, probe.plusIndex)
                    checked++
                } finally {
                    built.close()
                }
            }
        }
        assertEquals(216, checked)
    }

    @Test
    fun notImplementingTheMethodMeansTrue() = withActivity { activity ->
        val built = support.build(activity, 4, plusPage = false, unlimited = false, symmetric = null, options = CYLPlusSymmetrySupport.Options(requested = 0))
        try {
            assertTrue(built.bar.plusButton!!.cyl_keepsTabBarItemsSymmetric())
            assertEquals("the custom index 0 does not act", 2, built.bar.plusButtonIndex())
        } finally {
            built.close()
        }
    }

    // MARK: - The custom index no longer acts 自定义下标不再生效

    @Test
    fun theMethodActsOnlyWhenItReturnsFalse() {
        for (symmetric in listOf(true, false)) withActivity { activity ->
            val built = support.build(activity, 4, plusPage = true, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = 1))
            try {
                assertEquals("method, symmetric=$symmetric", if (symmetric) 2 else 1, built.bar.plusButtonIndex())
            } finally {
                built.close()
            }
        }
    }

    private fun configuration(n: Int, plus: Map<String, Any?>, context: String): Map<String, Any?> = mapOf(
        CYLConstants.CYLTabBarControllerTabBarItemsAttributes to attributes(*Array(n) { "Tab$it" }),
        CYLConstants.CYLTabBarControllerPageResolver to { _: String, _: Map<String, Any?> -> CYLPlusSymmetrySupport.Page() },
        CYLConstants.CYLTabBarControllerContext to context,
        CYLConstants.CYLTabBarControllerPlusButton to plus,
    )

    private fun plusAttributes(vararg extra: Pair<String, Any?>): Map<String, Any?> =
        mapOf(CYLConstants.CYLTabBarItemTitle to "Plus", CYLConstants.CYLTabBarItemImage to "system:ic_menu_add") + extra

    @Test
    fun theConfigurationKeyOfTheIndexActsOnlyWhenTheSymmetryKeyIsFalse() {
        for (symmetricKey in listOf(null, true, false)) withActivity { activity ->
            val context = "symmetry-key-$symmetricKey"
            val plus = plusAttributes(CYLConstants.CYLPlusButtonIndexInTabBar to 1) + (if (symmetricKey == null) emptyMap() else mapOf(CYLConstants.CYLPlusButtonKeepsItemsSymmetric to symmetricKey))
            val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, configuration(4, plus, context))
            activity.setContentView(controller.view)
            idle()
            try {
                assertEquals("key CYLPlusButtonIndexInTabBar, symmetry key=$symmetricKey", if (symmetricKey == false) 1 else 2, controller.tabBar.plusButtonIndex())
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext(context)
            }
        }
    }

    /** [EN] The `tabCount / 2` the configuration path injects for a plus button with a page: 6 tabs, index 3, 3|1 in the previous release. [CN] 配置路径为带页面的 PlusButton 注入的 `tabCount / 2`：6 个 Tab、下标 3，上一个版本为 3|1。 */
    @Test
    fun theIndexTheConfigurationPathInjectsActsOnlyWhenTheSymmetryKeyIsFalse() {
        for (symmetric in listOf(true, false)) withActivity { activity ->
            val context = "symmetry-injected-$symmetric"
            val plus = plusAttributes(CYLConstants.CYLTabBarItemPageIdentifier to "publish", CYLConstants.CYLPlusButtonKeepsItemsSymmetric to symmetric)
            val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, configuration(6, plus, context))
            activity.setContentView(controller.view)
            idle()
            try {
                assertTrue("a page", controller.tabBar.hasPlusChildViewController())
                assertEquals("injected index, symmetric=$symmetric", if (symmetric) 2 else 3, controller.tabBar.plusButtonIndex())
                assertEquals("three tabs and More either way", 3, controller.tabBar.cyl_visibleTabCount)
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext(context)
            }
        }
    }

    @Test
    fun theMissingIndexWarningIsLoggedOnlyWhenTheBarIsNotSymmetric() {
        for (symmetric in listOf(true, false)) withActivity { activity ->
            org.robolectric.shadows.ShadowLog.clear()
            val built = support.build(activity, 5, plusPage = true, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = CYLPlusButton.INDEX_NOT_SET))
            try {
                built.bar.plusButtonIndex()
                val warned = org.robolectric.shadows.ShadowLog.getLogs().any { it.tag == "CYLPlusButton" && it.msg.contains("indexOfPlusButtonInTabBar() is required") }
                assertEquals("the warning of an odd count, symmetric=$symmetric", !symmetric, warned)
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] The key's value is read like the model's: an invalid value is dropped and the default (true) applies; a string "no" is false. A
     *      negative index is dropped by the key's parser (`takeIf { it >= 0 }`), so the provider answers `INDEX_NOT_SET`.
     * [CN] 键的值与模型的读取方式相同：无效值被丢弃，使用默认值（true）；字符串 "no" 为 false。负的下标被键的解析丢弃（`takeIf { it >= 0 }`），
     *      因此 provider 返回 `INDEX_NOT_SET`。
     */
    @Test
    fun anInvalidKeyValueGivesTrueAndANegativeIndexIsDropped() {
        for ((value, expected) in listOf<Pair<Any?, Boolean>>("banana" to true, "" to true, listOf(1) to true, mapOf("a" to 1) to true, "no" to false, "false" to false, 0 to false, "yes" to true, 1 to true)) withActivity { activity ->
            val context = "symmetry-key-value-$value"
            val plus = plusAttributes(CYLConstants.CYLPlusButtonIndexInTabBar to 1, CYLConstants.CYLPlusButtonKeepsItemsSymmetric to value)
            val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, configuration(4, plus, context))
            activity.setContentView(controller.view)
            idle()
            try {
                assertEquals("key value <$value>", expected, controller.tabBar.plusButton!!.cyl_keepsTabBarItemsSymmetric())
                assertEquals("key value <$value>: the index acts only for false", if (expected) 2 else 1, controller.tabBar.plusButtonIndex())
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext(context)
            }
        }
        withActivity { activity ->
            val context = "symmetry-key-negative"
            val plus = plusAttributes(CYLConstants.CYLPlusButtonIndexInTabBar to -1, CYLConstants.CYLPlusButtonKeepsItemsSymmetric to false)
            val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, configuration(4, plus, context))
            activity.setContentView(controller.view)
            idle()
            try {
                assertEquals("a negative index is dropped", CYLPlusButton.INDEX_NOT_SET, controller.tabBar.plusButton!!.provider!!.indexOfPlusButtonInTabBar())
                assertEquals("so the previous release's middle", 2, controller.tabBar.plusButtonIndex())
            } finally {
                CYLPlusButton.removePlusButtonForTabBarContext(context)
            }
        }
    }

    // MARK: - More 更多

    /**
     * [EN] A "More" on a bar without a plus button, or with false, is the previous release's: no dot for a badge under it, and the same
     *      selection. 7 tabs fold to 4 + More without a plus button, and to 3 + More with a plus page.
     * [CN] 没有 PlusButton 或返回 false 的 TabBar 上的「更多」是上一个版本的：其下的 Tab 有角标时没有圆点，选中状态不变。7 个 Tab 在没有 PlusButton 时折叠为
     *      4 个加「更多」，有 PlusButton 页面时折叠为 3 个加「更多」。
     */
    @Test
    fun moreOnABarWithoutAPlusButtonOrWithFalseIsNotChanged() {
        withActivity { activity ->
            val titles = Array(7) { "Tab$it" }
            val controller = CYLTabBarController(activity, titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            activity.setContentView(controller.view)
            idle()
            val more = controller.tabBar.cyl_moreButton!!
            assertEquals(4, controller.tabBar.cyl_visibleTabCount)
            controller.tabBar.tabBarButtonArray[5].cylShowBadgeValue("3")
            idle()
            assertFalse("no plus button: no dot", more.cylIsShowBadge())
            controller.selectedIndex = 5
            idle()
            assertTrue("and More is selected while a folded tab is, as before", more.isSelected)
        }
        withActivity { activity ->
            val built = support.build(activity, 7, plusPage = true, unlimited = false, symmetric = false)
            try {
                val more = built.bar.cyl_moreButton!!
                assertEquals("false: the previous release's three tabs and More", 3, built.bar.cyl_visibleTabCount)
                built.bar.tabBarButtonArray[5].cylShowBadgeValue("3")
                idle()
                assertFalse("false: no dot", more.cylIsShowBadge())
                built.controller.selectedIndex = 5
                idle()
                assertTrue("and More is selected while a folded tab is, as before", more.isSelected)
            } finally {
                built.close()
            }
        }
    }

    @Test
    fun moreShowsADotWhileATabUnderItHasABadge() = withActivity { activity ->
        val built = support.build(activity, 5, plusPage = false, unlimited = false, symmetric = true)
        try {
            val bar = built.bar
            val more = bar.cyl_moreButton!!
            assertFalse("no badge, no dot", more.cylIsShowBadge())
            bar.tabBarButtonArray[0].cylShowBadgeValue("2")
            idle()
            assertFalse("a visible tab's badge is its own", more.cylIsShowBadge())
            bar.tabBarButtonArray[4].cylShowBadgeValue("7")
            idle()
            assertTrue("a badge under More shows a dot", more.cylIsShowBadge())
            assertTrue("a dot has no text", more.cylBadge!!.isDot)
            bar.tabBarButtonArray[4].cylClearBadge()
            idle()
            assertFalse("the badge is gone, the dot too", more.cylIsShowBadge())
        } finally {
            built.close()
        }
    }

    @Test
    fun theDotSurvivesARebuildOfTheButtonsAndFollowsAPausedBadge() = withActivity { activity ->
        val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = true)
        try {
            val controller = built.controller
            controller.tabBar.tabBarButtonArray[5].cylShowBadgeValue("1")
            idle()
            controller.tabBar.cyl_reloadTabButtons()
            idle()
            assertTrue("More is a new button and still shows the dot", controller.tabBar.cyl_moreButton!!.cylIsShowBadge())
            controller.cyl_hidesBadgeOfSelectedTab = true
            controller.selectedIndex = 5
            idle()
            assertFalse("the selected tab's badge is paused, so it does not count", controller.tabBar.cyl_moreButton!!.cylIsShowBadge())
            controller.selectedIndex = 0
            idle()
            assertTrue("and is back with the next selection", controller.tabBar.cyl_moreButton!!.cylIsShowBadge())
        } finally {
            built.close()
        }
    }

    @Test
    fun moreIsSelectedWhileAFoldedTabIsAndItsPageShows() = withActivity { activity ->
        val built = support.build(activity, 6, plusPage = false, unlimited = false, symmetric = true)
        try {
            val controller = built.controller
            controller.selectedIndex = 4
            idle()
            assertEquals(4, controller.cyl_selectedIndexIgnoringPlusButton)
            assertFalse("its own page", controller.viewControllers[4].isHidden)
            assertTrue(controller.tabBar.cyl_moreButton!!.isSelected)
            assertEquals(controller.tabBar.cyl_moreButton, controller.tabBar.cyl_selectedControl)
            assertFalse(controller.tabBar.tabBarButtonArray[0].isSelected)
            controller.selectedIndex = 1
            idle()
            assertFalse(controller.tabBar.cyl_moreButton!!.isSelected)
        } finally {
            built.close()
        }
    }

    @Test
    fun everyFoldedTabIsReachableAndReportsItsAppIndex() {
        for (n in listOf(3, 5, 6, 7, 8)) {
            val rowCount = CYLPlusButtonLayout.symmetricLayout(n, CYLPlusButtonLayout.capacity(plusHasPage = false, unlimited = false)).more.size
            for (row in 0 until rowCount) withActivity { activity ->
                val built = support.build(activity, n, plusPage = false, unlimited = false, symmetric = true)
                try {
                    val controller = built.controller
                    val reported = ArrayList<Int>()
                    controller.delegate = object : CYLTabBarControllerDelegate {
                        override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: androidx.fragment.app.Fragment) {
                            reported += tabBarController.viewControllers.indexOf(viewController)
                        }
                    }
                    controller.tabBar.cyl_moreButton!!.performClick()
                    idle()
                    val rows = foldedSheetRows(controller)
                    assertEquals("one row per folded tab, n=$n", built.probe().let { n - it.visibleTabs }, rows.size)
                    rows[row].performClick()
                    idle()
                    val expected = built.bar.cyl_visibleTabCount + row
                    assertEquals("n=$n row=$row", expected, controller.selectedIndex)
                    assertEquals("the delegate hears the app index, n=$n", expected, reported.last())
                    assertTrue("More stays selected", built.bar.cyl_moreButton!!.isSelected)
                } finally {
                    built.close()
                }
            }
        }
    }

    // [EN] The list of "More" (the previous release's, and still the only one before the card) is closed and reloaded by a change of the tabs on the false path: the
    //      two tests below stay on it at every head, and the two after them are the same behavior while the bar is symmetric.
    // [CN] 「更多」的列表（上一个版本的，在有卡片之前也是唯一的）在 false 路径上随 Tab 的变化关闭与重新加载：下面两个测试在每个提交上都停留在该路径，
    //      其后的两个是 TabBar 对称时的同一行为。
    @Test
    fun theListOfMoreGoesWhenAChangeOfTheTabCountRemovesMoreWhileNotSymmetric() = withActivity { activity ->
        val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = false)
        try {
            val controller = built.controller
            controller.tabBar.cyl_moreButton!!.performClick()
            idle()
            assertTrue(controller.cyl_isMoreSelected)
            assertTrue(controller.cyl_moreViewController.isAdded && !controller.cyl_moreViewController.isHidden)
            val titles = arrayOf("A", "B", "C", "D")
            controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            idle()
            assertNull("four tabs and a plus button need no More, as before", controller.tabBar.cyl_moreButton)
            assertFalse("so its list is not selected", controller.cyl_isMoreSelected)
            assertTrue("and not on screen", !controller.cyl_moreViewController.isAdded || controller.cyl_moreViewController.isHidden)
            assertFalse("the selected tab's page is back", controller.viewControllers[controller.selectedIndex].isHidden)
        } finally {
            built.close()
        }
    }

    @Test
    fun theListOfMoreIsReloadedWhenTheFoldChangesButMoreStaysWhileNotSymmetric() = withActivity { activity ->
        val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = false)
        try {
            val controller = built.controller
            controller.tabBar.cyl_moreButton!!.performClick()
            idle()
            assertEquals("seven tabs: four and More(3)", 3, moreRows(controller).size)
            val titles = arrayOf("A", "B", "C", "D", "E", "F")
            controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            idle()
            assertEquals("six tabs: four and More(2)", 2, moreRows(controller).size)
            assertTrue(controller.cyl_isMoreSelected)
        } finally {
            built.close()
        }
    }

    @Test
    fun theSheetOfMoreGoesWhenAChangeOfTheTabCountRemovesMoreWhileSymmetric() = withActivity { activity ->
        val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = true)
        try {
            val controller = built.controller
            controller.tabBar.cyl_moreButton!!.performClick()
            idle()
            assertTrue(controller.cyl_moreSheet.isShowing)
            val titles = arrayOf("A", "B", "C", "D")
            controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            idle()
            assertNull("four tabs and a plus button need no More", controller.tabBar.cyl_moreButton)
            assertFalse("tabs set again close the sheet", controller.cyl_moreSheet.isShowing)
            assertFalse("the selected tab's page is shown", controller.viewControllers[controller.selectedIndex].isHidden)
        } finally {
            built.close()
        }
    }

    @Test
    fun theSheetOfMoreClosesWhenTheFoldChangesAndListsTheNewFoldWhenOpenedAgain() = withActivity { activity ->
        val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = true)
        try {
            val controller = built.controller
            controller.tabBar.cyl_moreButton!!.performClick()
            idle()
            assertEquals(4, foldedSheetRows(controller).size)
            val titles = arrayOf("A", "B", "C", "D", "E")
            controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
            idle()
            assertFalse(controller.cyl_moreSheet.isShowing)
            controller.tabBar.cyl_moreButton!!.performClick()
            idle()
            assertEquals("five tabs: three and More(2)", 2, foldedSheetRows(controller).size)
        } finally {
            built.close()
        }
    }

    @Test
    fun showsAllTabsDoesNotOptOutOfSymmetry() = withActivity { activity ->
        val built = support.build(activity, 5, plusPage = false, unlimited = true, symmetric = true)
        try {
            assertNotNull("an odd count still folds two tabs", built.bar.cyl_moreButton)
            assertEquals(3, built.bar.cyl_visibleTabCount)
            built.controller.cyl_showsAllTabs = false
            idle()
            assertEquals("the same without the lifted limit", 3, built.bar.cyl_visibleTabCount)
        } finally {
            built.close()
        }
    }

    // MARK: - Centring 居中

    private fun centerOffset(controller: CYLTabBarController): Float {
        val bar = controller.tabBar
        val plus = bar.plusButton!!
        return abs((plus.left + plus.right) / 2f - bar.width / 2f)
    }

    /**
     * [EN] 1079 px does not divide into 3 to 9 slots: the remainder is what moves the plus button off the center. The fixed bar only: in a
     *      scroll mode the plus button is one of the scrolling slots (`CYLTabBar.computeSlotWidths`, docs/PlusButton-Symmetry.md E3), so
     *      it moves with the items once they overflow and no centring is asserted there (the fold and the plus index are, by the table).
     * [CN] 1079 px 不能被 3 到 9 个 slot 整除：余数会使 PlusButton 偏离中心。仅固定 TabBar：滚动模式下 PlusButton 是滚动的 slot 之一
     *      （`CYLTabBar.computeSlotWidths`，docs/PlusButton-Symmetry.md E3），内容溢出后会随之移动，所以这里不断言居中（折叠与 PlusButton 下标由用例表检查）。
     */
    @Test
    fun thePlusButtonIsAtTheCenterOfTheBarInEveryStyle() {
        for (style in CYLEnums.CYLTabBarStyleType.values()) for (n in 2..7) withActivity { activity ->
            val built = support.build(activity, n, plusPage = false, unlimited = false, symmetric = true, options = CYLPlusSymmetrySupport.Options(style = style))
            try {
                support.layout(built.controller)
                assertTrue("$style n=$n: the bar is ${built.bar.width} px wide", built.bar.width == 1079)
                assertEquals("$style n=$n: the plus button's center against the bar's", 0f, centerOffset(built.controller), 1f)
            } finally {
                built.close()
            }
        }
    }

    @Test
    fun theCenterHoldsWithWeightsAndOneSidedInsets() {
        val weights = listOf(1f, 3f, 1f, 2f, 5f, 1f)
        for (n in listOf(3, 4, 5, 6, 7)) withActivity { activity ->
            val built = support.build(activity, n, plusPage = true, unlimited = false, symmetric = true)
            try {
                built.bar.cyl_itemWidthWeights = weights
                built.bar.cyl_itemEdgeInsets = CYLEdgeInsets(0f, 12f, 0f, 2f)
                support.layout(built.controller)
                assertEquals("n=$n: weights and insets, center", 0f, centerOffset(built.controller), 1f)
                val shown = built.bar.cyl_visibleControls()
                val plusIndex = built.bar.plusButtonIndex()
                for (i in 0 until plusIndex) {
                    val left = shown[i]
                    val right = shown[shown.size - 1 - i]
                    assertEquals("n=$n: tab $i and its mirror have the same width", left.width.toFloat(), right.width.toFloat(), 1f)
                    assertEquals("n=$n: tab $i mirrors around the bar's center", built.bar.width.toFloat(), (left.left + left.right + right.left + right.right) / 2f, 1f)
                }
            } finally {
                built.close()
            }
        }
    }

    @Test
    fun withSymmetryOffTheSlotsAreNotMirrored() = withActivity { activity ->
        val built = support.build(activity, 3, plusPage = false, unlimited = false, symmetric = false)
        try {
            support.layout(built.controller)
            assertTrue("three tabs, the plus button at 1: one tab on its left, two on its right", centerOffset(built.controller) > 1f)
        } finally {
            built.close()
        }
    }

    @Test
    fun aDetachedBarHearsNoBadgeEventAndAnAttachedOneFollowsAgain() = withActivity { activity ->
        val built = support.build(activity, 5, plusPage = false, unlimited = false, symmetric = true)
        try {
            val bar = built.bar
            val more = bar.cyl_moreButton!!
            val root = built.controller.view.parent as ViewGroup
            root.removeView(built.controller.view)
            idle()
            bar.tabBarButtonArray[4].cylShowBadgeValue("7")
            idle()
            assertFalse("the listeners left with the window: the detached bar is not called", more.cylIsShowBadge())
            root.addView(built.controller.view)
            idle()
            assertTrue("attached again, the dot follows the badge that is there", more.cylIsShowBadge())
            bar.tabBarButtonArray[4].cylClearBadge()
            idle()
            assertFalse("and the listeners work again", more.cylIsShowBadge())
        } finally {
            built.close()
        }
    }

    private fun lastTabGap(leftInset: Float): Int = withActivity { activity ->
        val built = support.build(activity, 4, plusPage = false, unlimited = false, symmetric = false, options = CYLPlusSymmetrySupport.Options(requested = 2))
        try {
            built.bar.cyl_itemEdgeInsets = CYLEdgeInsets(0f, leftInset, 0f, 2f)
            support.layout(built.controller)
            built.bar.width - built.bar.tabBarButtonArray[3].right
        } finally {
            built.close()
        }
    }

    @Test
    fun withSymmetryOffAnEvenNumberOfItemsWithThePlusInTheMiddleKeepsThePerSideInsets() {
        assertEquals("the right gap of the last tab does not depend on the left inset", lastTabGap(2f), lastTabGap(12f))
        // [EN] 1079 px in 5 slots of 215: the 4 px left over stay at the right edge as before (the plus slot does not take them), so the last tab ends at 1075 - 2 and the gap is 6.
        // [CN] 1079 px 分成 5 个 215 的 slot：剩下的 4 px 像以前一样留在右边缘（PlusButton 的 slot 不拿走它们），所以最后一个 Tab 止于 1075 - 2，空隙为 6。
        assertEquals("the pixels left over stay at the right edge", 6, lastTabGap(2f))
        assertEquals(6, lastTabGap(12f))
    }

    private fun edges(built: CYLPlusSymmetrySupport.Built, tabs: Int): List<Pair<Int, Int>> = (0 until tabs).map { built.bar.tabBarButtonArray[it].let { button -> button.left to button.right } }

    /**
     * [EN] Not symmetric: the weights are the tabs' own (no larger-of-two mirroring) and no leftover pixel moves an edge. 4 tabs and the plus
     *      button at 2 in 1079 px: five slots of 215, the plus slot keeps 215, the tabs share 860 by 1:3:1:2 as 122, 368, 122 and 245.
     * [CN] 不对称时：权重就是各 Tab 自己的（不取镜像两者中较大的），也没有剩余像素移动边缘。4 个 Tab、PlusButton 在 2，宽 1079 px：五个 215 的 slot，
     *      PlusButton 的 slot 保持 215，各 Tab 按 1:3:1:2 分 860，即 122、368、122 与 245。
     */
    @Test
    fun withSymmetryOffTheWeightsAreTheTabsOwnAndNoLeftoverMovesAnEdge() = withActivity { activity ->
        val built = support.build(activity, 4, plusPage = false, unlimited = false, symmetric = false, options = CYLPlusSymmetrySupport.Options(requested = 2))
        try {
            built.bar.cyl_itemWidthWeights = listOf(1f, 3f, 1f, 2f)
            built.bar.cyl_itemEdgeInsets = CYLEdgeInsets(0f, 0f, 0f, 0f)
            support.layout(built.controller)
            assertEquals(2, built.bar.plusButtonIndex())
            assertEquals(listOf(0 to 122, 122 to 490, 705 to 827, 827 to 1072), edges(built, 4))
        } finally {
            built.close()
        }
    }

    /**
     * [EN] Symmetric: tab `i` and tab `n - 1 - i` take the larger of their two weights (1:3:1:2 becomes 2:3:3:2: 172, 258, 258, 172) and the
     *      larger of the two side insets (12 and 2: 12) on both sides; the 4 px left over go to the plus slot (219).
     * [CN] 对称时：第 `i` 个与第 `n - 1 - i` 个 Tab 取两者中较大的权重（1:3:1:2 变成 2:3:3:2，即 172、258、258、172），两侧都取较大的边距（12 与 2 取 12）；
     *      剩余的 4 px 给 PlusButton 的 slot（219）。
     */
    @Test
    fun withSymmetryOnTheLargerWeightAndTheLargerInsetWinOnBothSides() = withActivity { activity ->
        val built = support.build(activity, 4, plusPage = false, unlimited = false, symmetric = true)
        try {
            built.bar.cyl_itemWidthWeights = listOf(1f, 3f, 1f, 2f)
            built.bar.cyl_itemEdgeInsets = CYLEdgeInsets(0f, 12f, 0f, 2f)
            support.layout(built.controller)
            assertEquals(2, built.bar.plusButtonIndex())
            assertEquals(listOf(12 to 160, 184 to 418, 661 to 895, 919 to 1067), edges(built, 4))
        } finally {
            built.close()
        }
    }

    /**
     * [EN] The dot at the fold boundary: the last visible tab's badge is its own, the first folded tab's badge shows the dot.
     * [CN] 折叠边界上的圆点：最后一个可见 Tab 的角标属于它自己，第一个折叠 Tab 的角标使「更多」显示圆点。
     */
    @Test
    fun theDotFollowsTheFirstFoldedTabAndNotTheLastVisibleOne() = withActivity { activity ->
        val built = support.build(activity, 5, plusPage = false, unlimited = false, symmetric = true)
        try {
            val bar = built.bar
            val more = bar.cyl_moreButton!!
            assertEquals(3, bar.cyl_visibleTabCount)
            bar.tabBarButtonArray[2].cylShowBadgeValue("1")
            idle()
            assertFalse("the last visible tab", more.cylIsShowBadge())
            bar.tabBarButtonArray[2].cylClearBadge()
            bar.tabBarButtonArray[3].cylShowBadgeValue("1")
            idle()
            assertTrue("the first folded tab", more.cylIsShowBadge())
        } finally {
            built.close()
        }
    }

    /**
     * [EN] `indexForTabbarItemsCount` follows the provider: true is the middle of the items, false is the requested index (the middle when
     *      it is beyond the items); a plus button without a provider keeps the bar symmetric.
     * [CN] `indexForTabbarItemsCount` 跟随提供者：true 为各项的中间，false 为请求的下标（超出项数时取中间）；没有提供者的 PlusButton 保持 TabBar 对称。
     */
    @Test
    fun theStaticIndexFollowsTheProviderAndAPlusButtonWithoutOneIsSymmetric() {
        for (symmetric in listOf(true, false)) withActivity { activity ->
            val built = support.build(activity, 4, plusPage = false, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = 1))
            try {
                assertEquals("requested 1 of 4 items, symmetric=$symmetric", if (symmetric) 2 else 1, CYLPlusButton.indexForTabbarItemsCount(4, built.context))
            } finally {
                built.close()
            }
            val beyond = support.build(activity, 4, plusPage = false, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = 9))
            try {
                assertEquals("requested 9 of 4 items is the middle, symmetric=$symmetric", 2, CYLPlusButton.indexForTabbarItemsCount(4, beyond.context))
            } finally {
                beyond.close()
            }
        }
        withActivity { activity -> assertTrue("no provider means true", CYLPlusButton(activity).cyl_keepsTabBarItemsSymmetric()) }
    }

    /**
     * [EN] The missing-index warning of the previous release needs an odd count of items (or a plus page), and only when the bar is not
     *      symmetric: 4 tabs and no page (even) are silent, 5 tabs (odd) warn.
     * [CN] 上一个版本缺少下标的警告需要奇数个项（或有 PlusButton 页面），且只在 TabBar 不对称时打印：4 个 Tab 且没有页面（偶数）不警告，5 个 Tab（奇数）警告。
     */
    @Test
    fun theMissingIndexWarningNeedsAnOddCountWhenThereIsNoPage() {
        for ((n, symmetric, expected) in listOf(Triple(4, false, false), Triple(5, false, true), Triple(5, true, false))) withActivity { activity ->
            org.robolectric.shadows.ShadowLog.clear()
            val built = support.build(activity, n, plusPage = false, unlimited = false, symmetric = symmetric, options = CYLPlusSymmetrySupport.Options(requested = CYLPlusButton.INDEX_NOT_SET))
            try {
                built.bar.plusButtonIndex()
                val warned = org.robolectric.shadows.ShadowLog.getLogs().any { it.tag == "CYLPlusButton" && it.msg.contains("indexOfPlusButtonInTabBar() is required") }
                assertEquals("n=$n symmetric=$symmetric", expected, warned)
            } finally {
                built.close()
            }
        }
    }

    /**
     * [EN] A host (React Native, Flutter) sends the key as the literal string: it is the constant's value, and false acts.
     * [CN] 宿主（React Native、Flutter）以字面字符串发送该键：它就是常量的值，且 false 生效。
     */
    @Test
    fun theLiteralKeyOfTheHostsSendsFalse() = withActivity { activity ->
        assertEquals("CYLPlusButtonKeepsItemsSymmetric", CYLConstants.CYLPlusButtonKeepsItemsSymmetric)
        val context = "symmetry-literal-key"
        val plus = plusAttributes("CYLPlusButtonKeepsItemsSymmetric" to false, "CYLPlusButtonIndexInTabBar" to 1)
        val controller = CYLTabBarController.tabBarControllerWithConfiguration(activity, configuration(4, plus, context))
        activity.setContentView(controller.view)
        idle()
        try {
            assertFalse(controller.tabBar.plusButton!!.cyl_keepsTabBarItemsSymmetric())
            assertEquals("false: the index 1 acts", 1, controller.tabBar.plusButtonIndex())
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext(context)
        }
    }

    /**
     * [EN] A requested index below -1 is the middle too (a code subclass can answer any value): the same bar as for -1, in every row.
     * [CN] 小于 -1 的请求下标同样取中间（代码子类可以返回任意值）：每一行的 TabBar 都与 -1 时相同。
     */
    @Test
    fun aRequestedIndexBelowMinusOneIsTheMiddleToo() {
        for (plusPage in listOf(false, true)) for (unlimited in listOf(false, true)) for (n in 0..8) {
            fun probe(requested: Int) = withActivity { activity ->
                val built = support.build(activity, n, plusPage, unlimited, symmetric = false, options = CYLPlusSymmetrySupport.Options(requested = requested))
                try { built.probe() } finally { built.close() }
            }
            assertEquals("plusPage=$plusPage unlimited=$unlimited n=$n", probe(-1), probe(-2))
        }
    }

    /**
     * [EN] With no plus button at all (the base's bar) the list of "More" goes and the page comes back when a change of the tab count
     *      removes "More".
     * [CN] 完全没有 PlusButton 时（基线的 TabBar），Tab 数变化使「更多」消失后，其列表消失且页面回到前台。
     */
    @Test
    fun theListOfMoreGoesWhenAChangeOfTheTabCountRemovesMoreWithNoPlusButton() = withActivity { activity ->
        val seven = Array(7) { "Tab$it" }
        val controller = CYLTabBarController(activity, seven.map { CYLPlusSymmetrySupport.Page() }, attributes(*seven))
        activity.setContentView(controller.view)
        idle()
        assertNull("no plus button", controller.tabBar.plusButton)
        controller.tabBar.cyl_moreButton!!.performClick()
        idle()
        assertTrue(controller.cyl_isMoreSelected)
        val titles = arrayOf("A", "B", "C")
        controller.setViewControllers(titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles))
        idle()
        assertNull("three tabs need no More", controller.tabBar.cyl_moreButton)
        assertFalse("so its list is not selected", controller.cyl_isMoreSelected)
        assertTrue("and not on screen", !controller.cyl_moreViewController.isAdded || controller.cyl_moreViewController.isHidden)
        assertFalse("the selected tab's page is back", controller.viewControllers[controller.selectedIndex].isHidden)
    }

    /**
     * [EN] A badge on a tab under "More" is still on its row after the buttons are rebuilt (`cyl_reloadTabButtons`): the list reloads once
     *      the new buttons carry the badges, not before. Without a plus button (the previous release's bar, 4 + More); the sheet of a
     *      symmetric bar has its own test below.
     * [CN] 「更多」下 Tab 的角标，在按钮重建（`cyl_reloadTabButtons`）后仍显示在其行上：列表在新按钮带上角标之后才重新加载，而不是之前。
     *      没有 PlusButton（上一个版本的 TabBar，4 + 「更多」）；对称 TabBar 的面板见下面单独的测试。
     */
    private fun assertTheBadgeStaysOnItsRowAfterAReload(controller: CYLTabBarController, where: String) {
        val bar = controller.tabBar
        val row = 5 - bar.cyl_visibleTabCount
        bar.tabBarButtonArray[5].cylShowBadgeValue("3")
        bar.cyl_moreButton!!.performClick()
        idle()
        assertTrue("$where: the row shows the badge", moreRows(controller)[row].contentDescription.toString().contains("3"))
        bar.cyl_reloadTabButtons()
        idle()
        assertTrue("$where: the folded tab keeps its badge", bar.tabBarButtonArray[5].cylIsShowBadge())
        assertTrue("$where: so does its row", moreRows(controller)[row].contentDescription.toString().contains("3"))
    }

    @Test
    fun theListOfMoreKeepsTheBadgeOfAFoldedTabWhenTheButtonsReloadWithNoPlusButton() = withActivity { activity ->
        val seven = Array(7) { "Tab$it" }
        val controller = CYLTabBarController(activity, seven.map { CYLPlusSymmetrySupport.Page() }, attributes(*seven))
        activity.setContentView(controller.view)
        idle()
        assertNull("no plus button", controller.tabBar.plusButton)
        assertTheBadgeStaysOnItsRowAfterAReload(controller, "no plus button")
    }

    @Test
    fun theSheetOfMoreKeepsTheBadgeOfAFoldedTabWhenTheButtonsReloadOnASymmetricBar() = withActivity { activity ->
        val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = true)
        try {
            val controller = built.controller
            val bar = controller.tabBar
            fun row() = sheetRows(controller).first { it.contentDescription.toString().startsWith("Tab5") }.contentDescription.toString()
            bar.tabBarButtonArray[5].cylShowBadgeValue("3")
            bar.cyl_moreButton!!.performClick()
            idle()
            assertTrue("the row shows the badge", row().contains("3"))
            controller.cyl_moreSheet.dismiss()
            bar.cyl_reloadTabButtons()
            idle()
            assertTrue("the folded tab keeps its badge", bar.tabBarButtonArray[5].cylIsShowBadge())
            bar.cyl_moreButton!!.performClick()
            idle()
            assertTrue("so does its row", row().contains("3"))
        } finally {
            built.close()
        }
    }

    /**
     * [EN] Each bar listens to the badge events with a key of its own: a second bar that attaches does not take the listener of the first one
     *      away, so a badge on a folded tab of either bar moves its dot.
     * [CN] 每个 TabBar 用自己的键监听角标事件：后附加的第二个 TabBar 不会拿走第一个的监听，因此任一 TabBar 上折叠 Tab 的角标都会使它的圆点变化。
     */
    @Test
    fun twoBarsEachKeepTheirListenerOfTheBadgeEvents() = withActivity { activity ->
        val first = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = true)
        val second = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = true)
        try {
            activity.addContentView(first.controller.view, android.view.ViewGroup.LayoutParams(android.view.ViewGroup.LayoutParams.MATCH_PARENT, 300))
            idle()
            assertTrue("both bars are attached", first.bar.isAttachedToWindow && second.bar.isAttachedToWindow)
            second.bar.tabBarButtonArray[5].cylShowBadgeValue("2")
            first.bar.tabBarButtonArray[5].cylShowBadgeValue("3")
            idle()
            assertTrue("the second bar's dot", second.bar.cyl_moreButton!!.cylIsShowBadge())
            assertTrue("the first bar's dot", first.bar.cyl_moreButton!!.cylIsShowBadge())
        } finally {
            first.close()
            second.close()
        }
    }

    @Test
    fun aTabTitledMoreIsATabForTheSlotPathToo() = withActivity { activity ->
        val titles = listOf("Tab0", "More", "Tab2", "Tab3", "Tab4")
        val built = support.build(activity, 5, plusPage = false, unlimited = false, symmetric = true, options = CYLPlusSymmetrySupport.Options(customAttributes = titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) }))
        try {
            built.bar.cyl_selectSlot(1)
            idle()
            assertEquals("the tab titled More is selected", 1, built.controller.selectedIndex)
            assertFalse("and it opens no list", built.controller.cyl_isMoreSelected)
        } finally {
            built.close()
        }
    }

    @Test
    fun rightToLeftMirrorsTheOrderAndKeepsTheCenter() {
        CYLLocalization.language = "ar"
        try {
            withActivity { activity ->
                val built = support.build(activity, 5, plusPage = false, unlimited = false, symmetric = true)
                try {
                    support.layout(built.controller)
                    val bar = built.bar
                    val controls = bar.cyl_visibleControls()
                    assertEquals(4, controls.size)
                    assertTrue("the first tab is at the right", controls[0].left > bar.plusButton!!.right - 1)
                    assertTrue("More, the last item, is at the far left", controls.last().right <= bar.plusButton!!.left + 1)
                    assertEquals(0f, centerOffset(built.controller), 1f)
                } finally {
                    built.close()
                }
            }
        } finally {
            CYLLocalization.language = null
        }
    }
}
