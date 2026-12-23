package com.cyl.tabbar

/**
 * [EN] The one layout function of the bar with a plus button (docs/PlusButton-Symmetry.md, Rules 1 to 3): the number of tabs `N` goes in; the
 *      tabs the bar shows, the tabs under "More" and the plus button's index come out. The plus index is an output of this function: no
 *      reader of the index computes it from all tabs. With `symmetric` false, or without a plus button, the previous release's rules
 *      run unchanged (`previousVisibleTabs`, `previousPlusIndex`).
 * [CN] 带 PlusButton 的 TabBar 的唯一布局函数（docs/PlusButton-Symmetry.md，规则 1 至 3）：输入 Tab 数 `N`，输出 TabBar 显示的 Tab、「更多」下的 Tab
 *      以及 PlusButton 的下标。PlusButton 的下标是该函数的输出：没有任何读取方从全部 Tab 计算它。`symmetric` 为 false 或没有 PlusButton 时，
 *      原样执行上一个版本的规则（`previousVisibleTabs`、`previousPlusIndex`）。
 */
internal object CYLPlusButtonLayout {
    /**
     * [EN] How many view controllers UIKit's tab bar shows before its "More": the number the previous release's fold counted (a plus
     *      button with its own page is one of them). `C` of the symmetric rules is this number minus that page.
     * [CN] UIKit 的 TabBar 在「更多」之前显示的视图控制器数：上一个版本的折叠所用的数（有自己页面的 PlusButton 算其中一个）。
     *      对称规则中的 `C` 为该数减去这个页面。
     */
    const val UIKIT_VIEW_CONTROLLER_LIMIT = 5

    /**
     * [EN] The result: the first [visibleTabs] tabs show in the bar, the rest are under "More" (never exactly one), and the plus button
     *      has [plusIndex] items on its left, "More" counted.
     * [CN] 结果：前 [visibleTabs] 个 Tab 显示在 TabBar 中，其余在「更多」之下（不会恰好只有一个），PlusButton 左侧有 [plusIndex] 个项（含「更多」）。
     */
    data class Result(val tabs: Int, val visibleTabs: Int, val plusIndex: Int, val capacity: Int? = null) {
        val visible: List<Int> get() = (0 until visibleTabs).toList()
        val more: List<Int> get() = (visibleTabs until tabs).toList()
        val hasMore: Boolean get() = visibleTabs < tabs

        /**
         * [EN] The items laid out beside the plus button: the visible tabs and "More". [CN] 排在 PlusButton 两侧的项：可见的 Tab 与「更多」。
         */
        val slotCount: Int get() = visibleTabs + if (hasMore) 1 else 0
    }

    /**
     * [EN] `C`: the number of items the bar shows beside the plus button, "More" counted; null for no limit (`cyl_showsAllTabs` or a
     *      scroll mode).
     * [CN] `C`：TabBar 在 PlusButton 两侧能显示的项数（含「更多」）；null 表示没有限制（`cyl_showsAllTabs` 或滚动模式）。
     */
    fun capacity(plusHasPage: Boolean, unlimited: Boolean): Int? =
        if (unlimited) null else UIKIT_VIEW_CONTROLLER_LIMIT - (if (plusHasPage) 1 else 0)

    /**
     * [EN] Rules 0 to 3 for `tabs` tabs and `capacity` items (null: no limit): the pure layout `N, C` to visible tabs, "More" and the plus
     *      index. Rule 0: a `capacity` below 2 means no symmetry and no folding. Independent of any requested plus index.
     * [CN] 规则 0 至 3：`tabs` 个 Tab、`capacity` 个项（null 为没有限制）：由 `N, C` 得出可见 Tab、「更多」与 PlusButton 下标的纯布局。
     *      规则 0：`capacity` 小于 2 时没有对称也没有折叠。与请求的 PlusButton 下标无关。
     */
    fun symmetricLayout(tabs: Int, capacity: Int?): Result {
        if (tabs < 2 || (capacity != null && capacity < 2)) return Result(tabs, tabs, tabs / 2, capacity)
        val limit = if (capacity == null) tabs else minOf(tabs, capacity)
        if (tabs % 2 == 0 && limit == tabs) return Result(tabs, tabs, tabs / 2, capacity)
        val even = limit - limit % 2
        return Result(tabs, even - 1, even / 2, capacity)
    }

    /**
     * [EN] The previous release's fold (the removed `cyl_visibleTabCount(tabs, plusHasPage)` of `CYLTabBarController`): every tab with
     *      no limit or five view controllers or fewer; else four, or three when the plus button has its own page.
     * [CN] 上一个版本的折叠（`CYLTabBarController` 中已移除的 `cyl_visibleTabCount(tabs, plusHasPage)`）：没有限制或视图控制器不超过 5 个时显示全部；否则为四个，
     *      PlusButton 有自己的页面时为三个。
     */
    private fun previousVisibleTabs(tabs: Int, plusHasPage: Boolean, unlimited: Boolean): Int {
        if (unlimited) return tabs
        val viewControllerCount = tabs + if (plusHasPage) 1 else 0
        if (viewControllerCount <= UIKIT_VIEW_CONTROLLER_LIMIT) return tabs
        return if (plusHasPage) 3 else 4
    }

    /**
     * [EN] The previous release's plus index (`CYLPlusButton.indexForTabbarItemsCount`, unchanged): the requested index when it is in
     *      0..count, else the middle. [count] is the number of items beside the plus button.
     * [CN] 上一个版本的 PlusButton 下标（`CYLPlusButton.indexForTabbarItemsCount`，保持不变）：请求的下标在 0..count 内时使用它，否则取中间。
     *      [count] 为 PlusButton 两侧的项数。
     */
    private fun previousPlusIndex(count: Int, requestedIndex: Int): Int =
        if (requestedIndex == CYLPlusButton.INDEX_NOT_SET || requestedIndex < 0 || requestedIndex > count) count / 2 else requestedIndex

    /**
     * [EN] The plus index for `count` items already beside the plus button (a caller that knows the slots, not the tabs): the symmetric one
     *      is the layout of `count` tabs with no limit, whose index is `count / 2`.
     * [CN] 项已确定为 `count` 个时的 PlusButton 下标（调用方只知道 slot，不知道 Tab）：对称时为 `count` 个 Tab 无限制的布局，其下标为 `count / 2`。
     */
    fun plusIndexOfSlots(count: Int, symmetric: Boolean, requestedIndex: Int): Int =
        if (symmetric) symmetricLayout(count, null).plusIndex else previousPlusIndex(count, requestedIndex)

    /**
     * [EN] The layout of a bar. `hasPlus` false: the previous fold and no plus index (-1). `symmetric` true: rules 1 to 3 and the requested
     *      index is not read. `symmetric` false: the previous release.
     * [CN] TabBar 的布局。`hasPlus` 为 false：沿用之前的折叠，PlusButton 下标为 -1。`symmetric` 为 true：规则 1 至 3，不读取请求的下标。
     *      `symmetric` 为 false：上一个版本。
     */
    fun layout(tabs: Int, hasPlus: Boolean, plusHasPage: Boolean, unlimited: Boolean, symmetric: Boolean, requestedIndex: Int): Result {
        val capacity = capacity(plusHasPage, unlimited)
        if (hasPlus && symmetric) return symmetricLayout(tabs, capacity)
        val visible = previousVisibleTabs(tabs, plusHasPage, unlimited)
        val shell = Result(tabs, visible, -1, capacity)
        return if (hasPlus) shell.copy(plusIndex = previousPlusIndex(shell.slotCount, requestedIndex)) else shell
    }

    /**
     * [EN] The style rows of the platform matrix that differ on Android (docs/PlusButton-Symmetry.md, "Platform matrix"): the fixed bar
     *      with or without a plus page (`android-page`, `android-noPage`), `cyl_showsAllTabs` and a scroll mode. The four style types
     *      (default, system, flatDesign, liquidGlass) share each row.
     * [CN] 平台矩阵（docs/PlusButton-Symmetry.md「Platform matrix」）中 Android 上不同的样式行：固定 TabBar 有或没有 PlusButton 页面
     *      （`android-page`、`android-noPage`）、`cyl_showsAllTabs` 与滚动模式。四种样式类型（default、system、flatDesign、liquidGlass）共用每一行。
     */
    enum class Row(val id: String, val unlimited: Boolean, val plusPage: Boolean?) {
        Page("android-page", false, true),
        NoPage("android-noPage", false, false),
        ShowsAllTabs("android-showsAllTabs", true, null),
        Scroll("android-scroll", true, null);

        companion object {
            fun of(id: String): Row = values().single { it.id == id }
        }
    }

    /**
     * [EN] `resolvePlusLayout(n, style row, plusPage, requestedIndex, symmetric)`: picks `C` from the style row and the previous behavior from
     *      `symmetric` (null: not implemented, the same as true), then runs [layout] for a bar with a plus button. `requestedIndex` null is no
     *      custom index; a value below 0 or above the items beside the plus button is the middle, as in the previous release (on Android a
     *      negative configuration value is dropped before it gets here). The style type (default, system, flatDesign, liquidGlass) does not
     *      change the result on Android. The real bar reaches the same function through `CYLTabBar.cyl_layout()`.
     * [CN] `resolvePlusLayout(n, 样式行, plusPage, requestedIndex, symmetric)`：由样式行确定 `C`，由 `symmetric` 确定沿用的行为（null 为未实现，
     *      与 true 相同），再对带 PlusButton 的 TabBar 运行 [layout]。`requestedIndex` 为 null 表示没有自定义下标；小于 0 或大于 PlusButton 两侧项数的值
     *      取中间，与上一个版本一致（Android 上负的配置值在到达这里之前已被丢弃）。样式类型不改变 Android 上的结果。真实的 TabBar 通过
     *      `CYLTabBar.cyl_layout()` 到达同一个函数。
     */
    fun resolvePlusLayout(n: Int, row: Row, plusPage: Boolean, requestedIndex: Int?, symmetric: Boolean?): Result {
        require(row.plusPage == null || row.plusPage == plusPage) { "${row.id} has plusPage ${row.plusPage}" }
        return layout(n, true, plusPage, row.unlimited, symmetric ?: true, requestedIndex ?: CYLPlusButton.INDEX_NOT_SET)
    }
}
