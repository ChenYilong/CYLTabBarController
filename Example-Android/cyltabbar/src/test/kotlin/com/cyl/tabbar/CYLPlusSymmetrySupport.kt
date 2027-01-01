package com.cyl.tabbar

import android.content.Context
import android.view.View
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.json.JSONObject

/**
 * [EN] Helpers of the PlusButton symmetry tests (docs/PlusButton-Symmetry.md): the shared case table, the input grid, and a real bar
 *      built from one row of the grid. The provider only overrides `keepsTabBarItemsSymmetric` when asked to, so a bar built here
 *      with `symmetric = null` shows the default.
 * [CN] PlusButton 对称测试的辅助内容（docs/PlusButton-Symmetry.md）：共享的用例表、输入网格，以及由网格中一行创建的真实 TabBar。
 *      只有被要求时 provider 才重写 `keepsTabBarItemsSymmetric`，所以以 `symmetric = null` 创建的 TabBar 展示默认值。
 */
internal object CYLPlusSymmetrySupport {
    class Page : Fragment()

    /**
     * [EN] The values of the case table's `requestedIndex` (null, 0, floor(n / 2), n, n + 1, -1). On Android `absent` and `negative` both
     *      reach the layout as `INDEX_NOT_SET` (-1): a code subclass returns it, and the configuration key drops a negative value
     *      (`takeIf { it >= 0 }`, checked by `anInvalidKeyValueGivesTrueAndANegativeIndexIsDropped`); `beyond` is above the items beside the plus button and is
     *      the middle in the previous release.
     * [CN] 用例表 `requestedIndex` 的取值（null、0、floor(n / 2)、n、n + 1、-1）。在 Android 上 `absent` 与 `negative` 都以 `INDEX_NOT_SET`（-1）
     *      到达布局：代码子类返回它，配置键丢弃负值（`takeIf { it >= 0 }`，由 `anInvalidKeyValueGivesTrueAndANegativeIndexIsDropped` 检查）；`beyond` 大于 PlusButton
     *      两侧的项数，在上一个版本中取中间。
     */
    fun requestedIndexes(n: Int): Map<String, Int> =
        linkedMapOf("absent" to CYLPlusButton.INDEX_NOT_SET, "first" to 0, "middle" to n / 2, "last" to n, "beyond" to n + 1, "negative" to -1)

    /** [EN] The values of the case table's `symmetric`: true, false, and not implemented (null here, the interface default). [CN] 用例表 `symmetric` 的取值：true、false 与未实现（这里为 null，即接口默认值）。 */
    val symmetricValues: List<Boolean?> = listOf(true, false, null)

    /** [EN] One expected row of the shared table. [CN] 共享用例表的一行期望值。 */
    data class Expected(val capacity: Int?, val n: Int, val visible: List<Int>, val more: List<Int>, val plusIndex: Int, val exemptFromSymmetry: Boolean)

    /** [EN] One Android style row of the shared table: its id, `styleType` names, `capacity`, and the plusPage values it allows. [CN] 共享用例表中的一行 Android 样式行：id、`styleType` 名称、`capacity` 与其允许的 plusPage 取值。 */
    data class Style(val id: String, val styleNames: List<String>, val capacity: Int?, val plusPages: List<Boolean>) {
        val row: CYLPlusButtonLayout.Row get() = CYLPlusButtonLayout.Row.of(id)
        val unlimited: Boolean get() = capacity == null
        val scroll: Boolean get() = id == "android-scroll"
        val styleTypes: List<CYLEnums.CYLTabBarStyleType> get() = styleNames.map { CYLEnums.CYLTabBarStyleType.fromName(it) }
    }

    private fun intList(array: org.json.JSONArray) = (0 until array.length()).map { array.getInt(it) }

    private fun sharedTable(): JSONObject {
        val path = requireNotNull(System.getProperty("cyl.symmetryCases")) { "cyl.symmetryCases is set by cyltabbar/build.gradle.kts" }
        return JSONObject(java.io.File(path).readText())
    }

    fun expectedRows(): List<Expected> {
        val rows = sharedTable().getJSONArray("expected")
        return (0 until rows.length()).map { index ->
            val row = rows.getJSONObject(index)
            Expected(
                if (row.isNull("capacity")) null else row.getInt("capacity"), row.getInt("n"), intList(row.getJSONArray("visible")), intList(row.getJSONArray("more")),
                row.getInt("plusIndex"), row.optBoolean("exemptFromSymmetry", false),
            )
        }
    }

    fun inputNumbers(): List<Int> = intList(sharedTable().getJSONObject("inputs").getJSONArray("n"))

    /** [EN] The `inputs` of the case file. [CN] 用例文件的 `inputs`。 */
    fun inputs(): JSONObject = sharedTable().getJSONObject("inputs")

    /** [EN] The version of the table this code was written for. [CN] 本代码所针对的用例表版本。 */
    fun version(): Int = sharedTable().getInt("version")

    /**
     * [EN] The Android rows of `styles` (`android-page`, `android-noPage`, `android-showsAllTabs`, `android-scroll`). `capacity` 4 is a
     *      plus button with a page, 5 one without, null lifts the limit (`cyl_showsAllTabs` or a scroll mode); a null `plusPage` runs both.
     * [CN] `styles` 中的 Android 行（`android-page`、`android-noPage`、`android-showsAllTabs`、`android-scroll`）。`capacity` 为 4 表示 PlusButton 有页面，
     *      5 表示没有，null 表示取消限制（`cyl_showsAllTabs` 或滚动模式）；`plusPage` 为 null 时两种都运行。
     */
    fun androidStyles(): List<Style> {
        val styles = sharedTable().getJSONArray("styles")
        return (0 until styles.length()).map { styles.getJSONObject(it) }.filter { it.getString("platform") == "android" }.map {
            val names = it.getJSONArray("styles")
            Style(
                it.getString("id"), (0 until names.length()).map { index -> names.getString(index) },
                if (it.isNull("capacity")) null else it.getInt("capacity"), if (it.isNull("plusPage")) listOf(false, true) else listOf(it.getBoolean("plusPage")),
            )
        }
    }

    /** [EN] The `sameAs` rows that run the Android rows (React Native and Flutter). [CN] 运行 Android 行的 `sameAs` 行（React Native 与 Flutter）。 */
    fun sameAsAndroidIds(): List<String> {
        val styles = sharedTable().getJSONArray("styles")
        return (0 until styles.length()).map { styles.getJSONObject(it) }.filter { it.optString("sameAs") == "android" }.map { it.getString("id") }
    }

    /** [EN] The expected row for a style and `n`. [CN] 某个样式与 `n` 的期望行。 */
    fun expected(rows: List<Expected>, style: Style, n: Int): Expected = rows.single { it.capacity == style.capacity && it.n == n }

    /** [EN] A provider whose answers come from the grid; `symmetric` null leaves the interface default. [CN] 答案来自网格的 provider；`symmetric` 为 null 时保持接口默认值。 */
    class GridProvider(private val context: String, private val requested: Int, private val page: Fragment?, private val symmetric: Boolean?) : CYLPlusButtonSubclassing {
        override fun plusButton(context: Context) = CYLPlusButton(context).apply { contentDescription = "Plus"; minimumWidth = 90; minimumHeight = 90 }
        override fun indexOfPlusButtonInTabBar() = requested
        override fun plusChildViewController() = page
        override fun tabBarContext() = context
        override fun keepsTabBarItemsSymmetric() = symmetric ?: super.keepsTabBarItemsSymmetric()
    }

    private var counter = 0

    /** [EN] What a real bar shows. [CN] 真实 TabBar 的显示结果。 */
    data class Probe(val visibleTabs: Int, val hasMore: Boolean, val plusIndex: Int, val slots: Int)

    class Built(val controller: CYLTabBarController, val context: String) {
        val bar get() = controller.tabBar
        fun probe() = Probe(bar.cyl_visibleTabCount, bar.cyl_moreButton != null, bar.plusButtonIndex(), bar.cyl_visibleControls().size)
        fun close() = CYLPlusButton.removePlusButtonForTabBarContext(context)
    }

    /**
     * [EN] A controller of `n` tabs with a registered plus button (with a page when `plusPage`), the limit lifted when `unlimited`. The
     *      caller closes it, as the registry of plus buttons is static.
     * [CN] 有 `n` 个 Tab、已注册 PlusButton（`plusPage` 时带页面）的控制器，`unlimited` 时取消限制。调用方负责关闭，因为 PlusButton 注册表是静态的。
     */
    fun build(activity: FragmentActivity, n: Int, plusPage: Boolean, unlimited: Boolean, symmetric: Boolean?, options: Options = Options()): Built {
        val (requested, style, scroll, customAttributes) = options
        val context = "symmetry-${counter++}"
        CYLPlusButton.registerPlusButton(GridProvider(context, requested, if (plusPage) Page() else null, symmetric))
        val titles = Array(n) { "Tab$it" }
        val controller = CYLTabBarController(activity, titles.map { Page() }, customAttributes ?: attributes(*titles), style, context)
        activity.setContentView(controller.view)
        if (unlimited && scroll) controller.tabBar.cyl_scrollMode = CYLTabBarScrollMode.Scrollable else if (unlimited) controller.cyl_showsAllTabs = true
        idle()
        return Built(controller, context)
    }

    /** [EN] What most tests leave as it is. [CN] 多数测试保持默认的选项。 */
    data class Options(
        val requested: Int = CYLPlusButton.INDEX_NOT_SET,
        val style: CYLEnums.CYLTabBarStyleType = CYLEnums.CYLTabBarStyleType.Default,
        val scroll: Boolean = false,
        val customAttributes: List<Map<String, Any?>>? = null,
    )

    /** [EN] Measures and lays the controller's view out at `width` px, which is not a multiple of the slot count on purpose. [CN] 以 `width` 像素测量并布局控制器的视图；宽度特意不是 slot 数的倍数。 */
    fun layout(controller: CYLTabBarController, width: Int = 1079, height: Int = 2400) {
        controller.view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        controller.view.layout(0, 0, width, height)
    }
}
