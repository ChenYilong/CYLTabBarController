package com.cyl.tabbar

import android.util.JsonReader
import android.util.JsonToken
import org.json.JSONArray
import java.io.IOException
import java.io.StringReader

/**
 * [EN] One row of the list of the "More" sheet; [Split] is the divider between the bar's tabs and the folded ones.
 * [CN] 「更多」面板列表中的一行；[Split] 是栏上 Tab 与折叠 Tab 之间的分隔行。
 */
internal sealed class CYLMoreSheetRow {
    data class Locked(val identifier: String) : CYLMoreSheetRow()
    data class Bar(val identifier: String) : CYLMoreSheetRow()
    object Split : CYLMoreSheetRow()
    data class Folded(val identifier: String) : CYLMoreSheetRow()
}

/**
 * [EN] The tab order rules of docs/More-Sheet.md ("Order model") as pure functions over tab identifiers; the cases are in
 *      docs/More-Sheet-Cases.json. `slots` is the number of tabs with a bar slot, `locked` the number of first tabs that do not
 *      move. Positions are row positions of [rows], the divider counted.
 * [CN] docs/More-Sheet.md「Order model」的 Tab 顺序规则：只处理 Tab 标识的纯函数；用例见 docs/More-Sheet-Cases.json。
 *      `slots` 是占有栏位的 Tab 数，`locked` 是固定不动的前若干个 Tab。位置是 [rows] 中的行位置，分隔行计入。
 */
internal object CYLMoreSheetOrder {

    /**
     * [EN] The tabs with a bar slot: the visible tabs of the symmetric layout. [CN] 占有栏位的 Tab 数：对称布局的可见 Tab 数。
     */
    fun slotsFor(layout: CYLPlusButtonLayout.Result): Int = layout.visibleTabs

    fun effectiveLocked(locked: Int, slots: Int, count: Int): Int = locked.coerceIn(0, minOf(maxOf(slots, 0), count))

    /**
     * [EN] Whether every tab has a non-empty identifier and no identifier repeats. [CN] 是否每个 Tab 都有非空且不重复的标识。
     */
    fun eligible(current: List<String?>): Boolean = current.none { it.isNullOrEmpty() } && current.toSet().size == current.size

    /**
     * [EN] The order to show: the locked tabs of `current`, then the entries of `saved` that are still tabs, then every other tab.
     *      `saved` is null when nothing usable was stored; entries that are not strings are dropped.
     * [CN] 要显示的顺序：`current` 中固定的 Tab，然后是 `saved` 中仍然存在的项，最后是其余 Tab。没有可用的存储内容时 `saved` 为 null；
     *      非字符串项被丢弃。
     */
    fun decode(saved: List<Any?>?, current: List<String>, locked: Int): List<String> {
        val result = LinkedHashSet(current.take(locked.coerceIn(0, current.size)))
        val known = current.toSet()
        saved?.forEach { if (it is String && it in known) result.add(it) }
        result.addAll(current)
        return result.toList()
    }

    /**
     * [EN] [decode] of a stored text. [CN] 对存储文本的 [decode]。
     */
    fun decodeRaw(raw: String?, current: List<String>, locked: Int): List<String> = decode(parse(raw), current, locked)

    /**
     * [EN] The entries of a stored array, or null when Android's strict `JsonReader` cannot read it. It is stricter than
     *      `org.json` (no unquoted words, single quotes or comments) but not a full JSON validator: some texts that are not JSON,
     *      such as `NULL` or an unknown escape, are still read.
     * [CN] 存储数组的各项；Android 严格模式的 `JsonReader` 无法读取时返回 null。它比 `org.json` 严格（不接受无引号单词、单引号与注释），
     *      但并非完整的 JSON 校验器：某些不是 JSON 的文本（如 `NULL` 或未知转义）仍会被读取。
     */
    fun parse(raw: String?): List<Any?>? {
        if (raw == null) return null
        return try {
            JsonReader(StringReader(raw)).use { reader ->
                if (reader.peek() != JsonToken.BEGIN_ARRAY) return null
                val entries = mutableListOf<Any?>()
                reader.beginArray()
                while (reader.hasNext()) {
                    if (reader.peek() == JsonToken.STRING) {
                        entries.add(reader.nextString())
                    } else {
                        reader.skipValue()
                        entries.add(null)
                    }
                }
                reader.endArray()
                if (reader.peek() == JsonToken.END_DOCUMENT) entries else null
            }
        } catch (ignored: IOException) {
            null
        } catch (ignored: RuntimeException) {
            // [EN] The reader also throws NumberFormatException (a bad \u escape) and index errors (a trailing "/").
            // [CN] 读取器还会抛出 NumberFormatException（错误的 \u 转义）与下标越界（末尾的 "/"）。
            null
        }
    }

    fun rows(order: List<String>, slots: Int, locked: Int): List<CYLMoreSheetRow> {
        val barCount = slots.coerceIn(0, order.size)
        val lockedCount = locked.coerceIn(0, barCount)
        val rows = mutableListOf<CYLMoreSheetRow>()
        order.forEachIndexed { index, identifier ->
            if (index == barCount) rows.add(CYLMoreSheetRow.Split)
            rows.add(
                when {
                    index < lockedCount -> CYLMoreSheetRow.Locked(identifier)
                    index < barCount -> CYLMoreSheetRow.Bar(identifier)
                    else -> CYLMoreSheetRow.Folded(identifier)
                },
            )
        }
        return rows
    }

    /**
     * [EN] The order after the row at `from` takes the place of the row at `to`; null when that move is not allowed. [CN] `from` 行取得 `to` 行的位置后的顺序；不允许该移动时返回 null。
     */
    fun move(order: List<String>, from: Int, to: Int, slots: Int, locked: Int): List<String>? {
        val barCount = slots.coerceIn(0, order.size)
        val lockedCount = locked.coerceIn(0, barCount)
        val hasSplit = barCount < order.size
        val positions = 0 until order.size + if (hasSplit) 1 else 0
        if (from !in positions || to !in positions || (hasSplit && (from == barCount || to == barCount))) return null
        fun orderIndex(position: Int) = if (hasSplit && position > barCount) position - 1 else position
        val source = orderIndex(from)
        if (source < lockedCount) return null
        val next = order.toMutableList()
        next.add(maxOf(orderIndex(to), lockedCount), next.removeAt(source))
        return next
    }

    /**
     * [EN] One place earlier (-1) or later (1), across the divider too: the step action of accessibility. [CN] 前移（-1）或后移（1）一位，可越过分隔行：无障碍的单步操作。
     */
    fun moveStep(order: List<String>, index: Int, delta: Int, locked: Int): List<String>? {
        val lockedCount = locked.coerceIn(0, order.size)
        val target = index + delta
        if (index < lockedCount || index >= order.size || (delta != 1 && delta != -1) || target < lockedCount || target >= order.size) return null
        val next = order.toMutableList()
        next[index] = order[target]
        next[target] = order[index]
        return next
    }

    /**
     * [EN] [move] for a system reorder, which shifts the divider; used by the shared cases only, the Android drag is hand-written. [CN] 供系统拖动排序使用的 [move]（分隔行会移位）；仅共享用例使用，Android 的拖动为手写。
     */
    fun moveNative(order: List<String>, from: Int, to: Int, slots: Int, locked: Int): List<String>? {
        val barCount = slots.coerceIn(0, order.size)
        val target = if (barCount < order.size && to == barCount && from != barCount) barCount + (if (from < barCount) 1 else -1) else to
        return move(order, from, target, slots, locked)
    }

    /**
     * [EN] The row a dragged row (its top at `top`) takes, from the row heights. `splitIndex` is null without a divider. [CN] 按行高计算被拖动行（顶部在 `top`）应占的行。没有分隔行时 `splitIndex` 为 null。
     */
    fun target(heights: List<Double>, splitIndex: Int?, locked: Int, from: Int, top: Double): Int {
        var edge = 0.0
        var best = from
        heights.forEachIndexed { index, height ->
            val middle = edge + height / 2
            edge += height
            if (index != from && index != splitIndex && index >= locked) {
                if (index < from && top < middle) best = minOf(best, index)
                if (index > from && top + heights[from] > middle) best = maxOf(best, index)
            }
        }
        return best
    }

    /**
     * [EN] Whether `order` is the app's own order. [CN] `order` 是否就是 App 自己的顺序。
     */
    fun isDefault(order: List<String>, current: List<String>): Boolean = order == current

    /**
     * [EN] Whether `identifier` has no bar slot. [CN] `identifier` 是否没有栏位。
     */
    fun isFolded(order: List<String>, identifier: String, slots: Int): Boolean {
        val index = order.indexOf(identifier)
        return index >= 0 && index >= slots.coerceIn(0, order.size)
    }

    /**
     * [EN] `kind` is "none", "dot" or "number". [CN] `kind` 为 "none"、"dot" 或 "number"。
     */
    data class Badge(val kind: String, val value: Int? = null)

    /**
     * [EN] The `moreBadge` group of the shared cases. The bar does not use it: as on iOS, "More" keeps a dot for any folded badge.
     * [CN] 共享用例的 `moreBadge` 组。栏本身不使用它：与 iOS 一致，任一折叠 Tab 有角标时「更多」显示圆点。
     */
    fun moreBadge(order: List<String>, slots: Int, badges: Map<String, String>): Badge {
        var sum = 0
        var dot = false
        var any = false
        for (identifier in order.drop(slots.coerceIn(0, order.size))) {
            val badge = badges[identifier] ?: continue
            if (badge.isNotEmpty() && badge.all { it in '0'..'9' }) {
                val count = badge.toInt()
                if (count > 0) {
                    sum += count
                    any = true
                }
            } else {
                dot = true
                any = true
            }
        }
        return if (!any) Badge("none") else if (dot) Badge("dot") else Badge("number", sum)
    }
}

/**
 * [EN] The stored order: a JSON text of identifiers under a key. A null or empty key stores and reads nothing; the app's own
 *      order is stored as nothing (`write` gets null); reading never writes.
 * [CN] 存储的顺序：某个键下的标识 JSON 文本。键为 null 或空时不读不写；App 自己的顺序按「无」存储（`write` 收到 null）；读取从不写入。
 */
internal class CYLTabOrderStore(
    private val read: (key: String) -> String?,
    private val write: (key: String, text: String?) -> Unit,
) {
    fun savedOrder(key: String?): List<Any?>? = if (key.isNullOrEmpty()) null else CYLMoreSheetOrder.parse(read(key))

    fun save(order: List<String>, current: List<String>, key: String?) {
        if (key.isNullOrEmpty()) return
        write(key, if (CYLMoreSheetOrder.isDefault(order, current)) null else JSONArray(order).toString())
    }
}
