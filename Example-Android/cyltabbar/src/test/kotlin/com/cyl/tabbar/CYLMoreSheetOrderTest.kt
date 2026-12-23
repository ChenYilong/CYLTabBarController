package com.cyl.tabbar

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The tab order model against docs/More-Sheet-Cases.json, read by path (every group, the same checks as
 *      docs/More-Sheet-Cases.check.js; an object or a number as `saved` reaches `decode` as null), and the store with a fake reader and writer.
 * [CN] 按 docs/More-Sheet-Cases.json（按路径读取）检查 Tab 顺序模型（每一组，与 docs/More-Sheet-Cases.check.js 的检查相同；对象或数字形式的 `saved` 以 null 传给 `decode`），
 *      并用假读写检查存储。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLMoreSheetOrderTest {

    private fun json(property: String): JSONObject =
        JSONObject(java.io.File(requireNotNull(System.getProperty(property)) { "$property is set by cyltabbar/build.gradle.kts" }).readText())

    private val cases by lazy { json("cyl.moreSheetCases") }
    private val checks = linkedMapOf<String, Int>()

    private fun same(group: String, where: String, expected: Any?, actual: Any?) {
        assertEquals("$group $where", expected, actual)
        checks[group] = (checks[group] ?: 0) + 1
    }

    private fun objects(array: JSONArray) = (0 until array.length()).map { array.getJSONObject(it) }
    private fun group(name: String) = objects(cases.getJSONArray(name))
    private fun values(array: JSONArray): List<Any?> = (0 until array.length()).map { if (array.isNull(it)) null else array.get(it) }
    private fun JSONObject.strings(key: String): List<String> = getJSONArray(key).let { array -> (0 until array.length()).map { array.getString(it) } }
    private fun JSONObject.stringsOrNull(key: String): List<String>? = if (isNull(key)) null else strings(key)

    private fun text(rows: List<CYLMoreSheetRow>): List<String> = rows.map {
        when (it) {
            is CYLMoreSheetRow.Locked -> "locked:${it.identifier}"
            is CYLMoreSheetRow.Bar -> "bar:${it.identifier}"
            CYLMoreSheetRow.Split -> "split"
            is CYLMoreSheetRow.Folded -> "folded:${it.identifier}"
        }
    }

    private fun slotsAndCounts() {
        for (item in group("slotsFor")) {
            val capacity = if (item.isNull("capacity")) null else item.getInt("capacity")
            val slots = item.getJSONArray("slotsByN")
            for (n in 0 until slots.length()) {
                val layout = CYLPlusButtonLayout.symmetricLayout(n, capacity)
                same("slotsFor", "c$capacity n$n", slots.getInt(n) to item.getJSONArray("hasMoreByN").getBoolean(n), CYLMoreSheetOrder.slotsFor(layout) to layout.hasMore)
            }
        }
        for (item in group("effectiveLocked")) {
            same("effectiveLocked", item.getString("id"), item.getInt("expected"), CYLMoreSheetOrder.effectiveLocked(item.getInt("locked"), item.getInt("slots"), item.getInt("n")))
        }
        // [EN] The layout table of the other shared file, and where the default order puts the divider. [CN] 另一个共享文件的布局表，以及默认顺序下分隔行的位置。
        for (row in objects(json("cyl.symmetryCases").getJSONArray("expected"))) {
            val n = row.getInt("n")
            val capacity = if (row.isNull("capacity")) null else row.getInt("capacity")
            val layout = CYLPlusButtonLayout.symmetricLayout(n, capacity)
            val slots = CYLMoreSheetOrder.slotsFor(layout)
            val more = row.getJSONArray("more").length()
            same("table", "c$capacity n$n", row.getJSONArray("visible").length() to more, slots to layout.more.size)
            if (more == 0) continue
            val list = text(CYLMoreSheetOrder.rows((0 until n).map { "t$it" }, slots, 1))
            same("divider", "c$capacity n$n", slots to more, list.indexOf("split") to list.count { it.startsWith("folded") })
        }
    }

    private fun eligibleAndDecode() {
        for (item in group("eligible")) {
            val current = values(item.getJSONArray("current")).map { it as? String }
            same("eligible", item.getString("id"), item.getBoolean("expected"), CYLMoreSheetOrder.eligible(current))
        }
        for (item in group("decode")) {
            val saved = item.optJSONArray("saved")?.let(::values)
            same("decode", item.getString("id"), item.strings("expected"), CYLMoreSheetOrder.decode(saved, item.strings("current"), item.getInt("locked")))
        }
        for (item in group("decodeRaw")) {
            val raw = if (item.isNull("raw")) null else item.getString("raw")
            same("decodeRaw", item.getString("id"), item.strings("expected"), CYLMoreSheetOrder.decodeRaw(raw, item.strings("current"), item.getInt("locked")))
        }
    }

    private fun rowsAndMoves() {
        for (item in group("rows")) {
            same("rows", item.getString("id"), item.strings("expected"), text(CYLMoreSheetOrder.rows(item.strings("order"), item.getInt("slots"), item.getInt("locked"))))
        }
        for (name in listOf("move", "moveNative")) for (item in group(name)) {
            val move = if (name == "move") CYLMoreSheetOrder::move else CYLMoreSheetOrder::moveNative
            same(name, item.getString("id"), item.stringsOrNull("expected"), move(item.strings("order"), item.getInt("from"), item.getInt("to"), item.getInt("slots"), item.getInt("locked")))
        }
        for (item in group("moveStep")) {
            same("moveStep", item.getString("id"), item.stringsOrNull("expected"), CYLMoreSheetOrder.moveStep(item.strings("order"), item.getInt("index"), item.getInt("delta"), item.getInt("locked")))
        }
    }

    private fun targetDefaultResetFoldedAndBadge() {
        for (item in group("target")) {
            val heights = item.getJSONArray("heights").let { array -> (0 until array.length()).map { array.getDouble(it) } }
            val split = if (item.isNull("splitIndex")) null else item.getInt("splitIndex")
            val from = item.getInt("from")
            val to = CYLMoreSheetOrder.target(heights, split, item.getInt("locked"), from, item.getDouble("top"))
            same("target", item.getString("id"), item.getInt("expected"), to)
            same("target", "${item.getString("id")} order", item.stringsOrNull("expectedOrder"), CYLMoreSheetOrder.move(item.strings("order"), from, to, item.getInt("slots"), item.getInt("locked")))
        }
        for (item in group("isDefault")) {
            same("isDefault", item.getString("id"), item.getBoolean("expected"), CYLMoreSheetOrder.isDefault(item.strings("order"), item.strings("current")))
        }
        for (item in group("reset")) {
            val current = item.strings("current")
            val expected = item.strings("expected")
            val id = item.getString("id")
            same("reset", "$id before", item.getBoolean("showsResetBefore"), !CYLMoreSheetOrder.isDefault(item.strings("order"), current))
            same("reset", "$id reset", expected, CYLMoreSheetOrder.decode(null, current, item.getInt("locked")))
            same("reset", "$id after", item.getBoolean("showsResetAfter"), !CYLMoreSheetOrder.isDefault(expected, current))
        }
        for (item in group("isFolded")) {
            same("isFolded", item.getString("id"), item.getBoolean("expected"), CYLMoreSheetOrder.isFolded(item.strings("order"), item.getString("tab"), item.getInt("slots")))
        }
        for (item in group("moreBadge")) {
            val badges = item.getJSONObject("badges")
            val map = badges.keys().asSequence().filterNot { badges.isNull(it) }.associateWith { badges.getString(it) }
            val badge = CYLMoreSheetOrder.moreBadge(item.strings("order"), item.getInt("slots"), map)
            val expected = item.getJSONObject("expected")
            same("moreBadge", item.getString("id"), expected.getString("kind") to if (expected.has("value")) expected.getInt("value") else null, badge.kind to badge.value)
        }
    }

    private fun stories() {
        for (story in group("stories")) {
            var current = story.strings("current")
            var order = emptyList<String>()
            val locked = story.getInt("locked")
            val slots = story.getInt("slots")
            objects(story.getJSONArray("steps")).forEachIndexed { index, step ->
                val operation = step.getString("op")
                when (operation) {
                    "decode" -> order = CYLMoreSheetOrder.decode(step.optJSONArray("saved")?.let(::values), current, locked)
                    "move" -> order = requireNotNull(CYLMoreSheetOrder.move(order, step.getInt("from"), step.getInt("to"), slots, locked))
                    "tabSet" -> {
                        current = step.strings("current")
                        order = CYLMoreSheetOrder.decode(order, current, locked)
                    }
                    "reset" -> order = current
                }
                val (expected, actual) = when (operation) {
                    "rows" -> step.strings("expected") to text(CYLMoreSheetOrder.rows(order, slots, locked))
                    "isDefault" -> step.getBoolean("expected") to CYLMoreSheetOrder.isDefault(order, current)
                    "isFolded" -> step.getBoolean("expected") to CYLMoreSheetOrder.isFolded(order, story.getString("selected"), slots)
                    "decode", "move", "tabSet", "reset" -> step.strings("expected") to order
                    else -> throw AssertionError("unknown step $operation")
                }
                same("stories", "${story.getString("id")}.${index + 1} $operation", expected, actual)
            }
        }
    }

    /** [EN] All groups, and as many checks as `node docs/More-Sheet-Cases.check.js` counts. [CN] 全部分组，检查数与 `node docs/More-Sheet-Cases.check.js` 一致。 */
    @Test
    fun everyGroupOfTheSharedCaseFile() {
        slotsAndCounts()
        eligibleAndDecode()
        rowsAndMoves()
        targetDefaultResetFoldedAndBadge()
        stories()
        assertEquals(
            mapOf(
                "slotsFor" to 36, "effectiveLocked" to 9, "table" to 36, "divider" to 13, "eligible" to 5, "decode" to 18, "decodeRaw" to 10,
                "rows" to 10, "move" to 31, "moveNative" to 10, "moveStep" to 12, "target" to 22, "isDefault" to 4, "reset" to 9,
                "isFolded" to 6, "moreBadge" to 12, "stories" to 19,
            ),
            checks,
        )
        assertEquals(262, checks.values.sum())
    }

    @Test
    fun textThatOnlyALenientParserAcceptsGivesTheAppsOrder() {
        for (raw in listOf("[B,A]", "['B','A']", "[\"B\";\"A\"]", "[\"B\",\"A\"] x", "/* */[\"B\",\"A\"]")) {
            assertEquals(raw, listOf("A", "B"), CYLMoreSheetOrder.decodeRaw(raw, listOf("A", "B"), 0))
        }
    }

    @Test
    fun textTheReaderThrowsOnGivesTheAppsOrder() {
        for (raw in listOf("""["\uZZZZ","B"]""", """["B","A"]/""", """["B","A",/""")) {
            assertEquals(raw, listOf("A", "B"), CYLMoreSheetOrder.decodeRaw(raw, listOf("A", "B"), 0))
            assertNull(raw, CYLTabOrderStore(read = { raw }, write = { _, _ -> }).savedOrder("k"))
        }
    }

    @Test
    fun theStoreWritesAndReadsAndIsOffWithoutAKey() {
        val texts = mutableMapOf<String, String>()
        var reads = 0
        var writes = 0
        val store = CYLTabOrderStore(
            read = { reads++; texts[it] },
            write = { key, text -> writes++; if (text == null) texts.remove(key) else texts[key] = text },
        )
        for (key in listOf(null, "")) {
            store.save(listOf("B", "A"), listOf("A", "B"), key)
            assertNull(store.savedOrder(key))
        }
        assertEquals("no key, no storage", 0 to 0, reads to writes)
        store.save(listOf("B", "A"), listOf("A", "B"), "k")
        assertEquals(listOf("B", "A"), store.savedOrder("k"))
        assertEquals("reading writes nothing", 1, writes)
        store.save(listOf("A", "B"), listOf("A", "B"), "k")
        assertNull("the app's order is stored as nothing", texts["k"])
    }
}
