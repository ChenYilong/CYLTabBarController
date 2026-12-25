package com.cyl.tabbar

/**
 * [EN] The answers of the previous release (before `keepsTabBarItemsSymmetric`), recorded from its real tab bar, so that "false restores the
 *      previous release exactly" is checked against what that bar did and not against a re-reading of its rules. It is the only proof of
 *      the previous release's fold and plus index that the tests hold (the 11 `previousReleaseOracle.android` tests run under the default,
 *      true). One row per (plus page, limit lifted, tabs `n` = 0 to 8, requested index: absent, first, middle, last, beyond, negative):
 *      the tabs the bar shows, whether "More" exists, and the plus button's index. The table is the test resource
 *      `plusbutton-symmetry-previous-release.tsv` (git blob 707673a2d7746981f18f55a9bdc93ff2bd7f98c5, LF line ends; sha256 of that
 *      text c4bc812ed29268fc33e6f26f80fca37f3dc4429a7058aad2b22a95b50c265bee). It was written from a real bar built on the commit
 *      "feat: add the plus button layout function", whose behavior is that of the series' base (it adds only the method, the key and the
 *      unused layout function). The rule that all 216 rows follow: a bar with a limit of 5 tabs (4 with the plus button's page) shows all
 *      `n` tabs when `n` is within the limit, else limit - 1 tabs and "More"; no limit when the limit is lifted. The items are the shown
 *      tabs plus "More" when it exists, and the plus button sits at the requested index when that is within 0 to the number of items,
 *      else in the middle, `items / 2` ("More" counted: `index > count` goes to `count / 2` in the base's `indexForTabbarItemsCount`).
 *      The table has no generator: a permanent skipped test would hide in every run, and writing it again at a later commit would
 *      record the new behavior.
 * [CN] 上一个版本（`keepsTabBarItemsSymmetric` 之前）的答案，从其真实 TabBar 记录而来，使“false 完全恢复上一个版本”对照的是那个 TabBar 实际的行为，
 *      而不是对其规则的重新解读。测试里只有它能证明上一个版本的折叠与 PlusButton 下标（11 个 `previousReleaseOracle.android` 测试在默认值 true 下运行）。
 *      每行对应（有无页面、是否取消限制、Tab 数 `n` = 0 至 8、请求的下标：缺省、第一个、中间、最后一个、超出、负数）：TabBar 显示的 Tab、是否有「更多」，以及
 *      PlusButton 的下标。该表是测试资源 `plusbutton-symmetry-previous-release.tsv`（git blob 707673a2d7746981f18f55a9bdc93ff2bd7f98c5，换行为 LF；
 *      该文本的 sha256 为 c4bc812ed29268fc33e6f26f80fca37f3dc4429a7058aad2b22a95b50c265bee）。它由标题为“feat: add the plus button layout function”的提交上的真实
 *      TabBar 写成，其行为即本系列基线的行为（该提交只加入方法、键与未使用的布局函数）。216 行都遵循的规则：限制为 5 个 Tab（有 PlusButton 页面时为 4 个）的
 *      TabBar 在 `n` 不超过限制时显示全部 `n` 个 Tab，否则显示 限制 - 1 个 Tab 加「更多」；取消限制时没有上限。项数为显示的 Tab 加上存在时的「更多」；
 *      请求的下标在 0 到项数之间时 PlusButton 就在该下标，否则在中间 `项数 / 2`（计入「更多」：基线 `indexForTabbarItemsCount` 中 `index > count` 取 `count / 2`）。
 *      该表没有生成器：永久跳过的测试每次运行都会躲在那里，而在之后的提交上重新写入会记录新的行为。
 */
internal object CYLPreviousReleaseGolden {
    data class Row(val plusPage: Boolean, val unlimited: Boolean, val n: Int, val requestedName: String, val requested: Int, val visibleTabs: Int, val hasMore: Boolean, val plusIndex: Int)

    fun rows(): List<Row> {
        val text = requireNotNull(CYLPreviousReleaseGolden::class.java.classLoader!!.getResource("plusbutton-symmetry-previous-release.tsv")) { "the recorded golden table" }.readText()
        return text.lineSequence().filter { it.isNotBlank() && !it.startsWith("#") }.map { line ->
            val cells = line.split('\t')
            Row(cells[0].toBoolean(), cells[1].toBoolean(), cells[2].toInt(), cells[3], cells[4].toInt(), cells[5].toInt(), cells[6].toBoolean(), cells[7].toInt())
        }.toList()
    }

    /** [EN] The key of a row, for matching. [CN] 行的键，用于匹配。 */
    fun key(plusPage: Boolean, unlimited: Boolean, n: Int, requestedName: String) = "$plusPage $unlimited $n $requestedName"
}
