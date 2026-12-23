package com.cyl.tabbar

import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The answers of the previous release (before `keepsTabBarItemsSymmetric`), recorded from its real tab bar, so that "false restores the
 *      previous release exactly" is checked against what that bar did and not against a re-reading of its rules. One row per
 *      (plus page, limit lifted, tabs `n` = 0 to 8, requested index: absent, first, middle, last): the tabs the bar shows, whether "More"
 *      exists, and the plus button's index. `plusbutton-symmetry-previous-release.tsv` (a test resource) was written by
 *      [CYLPreviousReleaseGoldenGenerator.generate] from a real bar built on the main sources of the previous release's behavior (the commit
 *      that added only the method, the key and the unused layout function, without the wiring; `git diff 10d47c539 <that commit> --stat`
 *      shows no behavior change). To record it again, set `CYL_GENERATE_GOLDEN=<path>` in the environment (a `-D` option is not forwarded
 *      to the test JVM) and run `./gradlew :cyltabbar:testDebugUnitTest --tests '*CYLPreviousReleaseGoldenGenerator*'` on that commit.
 * [CN] 上一个版本（`keepsTabBarItemsSymmetric` 之前）的答案，从其真实 TabBar 记录而来，使“false 完全恢复上一个版本”对照的是那个 TabBar 的实际表现，
 *      而不是对其规则的重新解读。每行对应（有无页面、是否取消限制、Tab 数 `n` = 0 至 8、请求的下标：缺省、第一个、中间、最后一个）：TabBar 显示的 Tab、
 *      「更多」是否存在、PlusButton 的下标。`plusbutton-symmetry-previous-release.tsv`（测试资源）由 [CYLPreviousReleaseGoldenGenerator.generate] 在上一个版本行为的
 *      主代码上（只加了方法、键与未使用的布局函数、没有接入布局的那个提交）用真实 TabBar 写成。重新记录：在环境变量中设置 `CYL_GENERATE_GOLDEN=<路径>`
 *      （Gradle 不会把 `-D` 转发给测试 JVM），在该提交上运行 `--tests '*CYLPreviousReleaseGoldenGenerator*'`。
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

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPreviousReleaseGoldenGenerator {
    /**
     * [EN] Writes the golden table from the bar, only when `CYL_GENERATE_GOLDEN` names a file. Run it on the main sources of the previous
     *      release; the table is committed, this test does nothing in a normal run.
     * [CN] 仅当 `CYL_GENERATE_GOLDEN` 指定了文件时，从 TabBar 写出金标准表。应在上一个版本的主代码上运行；表已提交，正常运行时此测试什么也不做。
     */
    @Test
    fun generate() {
        val path = System.getenv("CYL_GENERATE_GOLDEN")
        assumeTrue("CYL_GENERATE_GOLDEN names the file to write", !path.isNullOrBlank())
        val out = StringBuilder("# Recorded from the previous release's real tab bar (docs/PlusButton-Symmetry.md); see CYLPreviousReleaseGolden.\n")
        out.append("# plusPage\tlimitLifted\tn\trequested\trequestedIndex\tvisibleTabs\thasMore\tplusIndex\n")
        for (plusPage in listOf(false, true)) for (unlimited in listOf(false, true)) for (n in 0..8) {
            for ((name, requested) in CYLPlusSymmetrySupport.requestedIndexes(n)) {
                withActivity { activity ->
                    // [EN] `symmetric = null`: the previous release has no such method, so the provider must not override it.
                    // [CN] `symmetric = null`：上一个版本没有这个方法，所以 provider 不能重写它。
                    val built = CYLPlusSymmetrySupport.build(activity, n, plusPage, unlimited, symmetric = null, requested = requested)
                    try {
                        val probe = built.probe()
                        out.append("$plusPage\t$unlimited\t$n\t$name\t$requested\t${probe.visibleTabs}\t${probe.hasMore}\t${probe.plusIndex}\n")
                    } finally {
                        built.close()
                    }
                }
            }
        }
        java.io.File(path!!).writeText(out.toString())
    }
}
