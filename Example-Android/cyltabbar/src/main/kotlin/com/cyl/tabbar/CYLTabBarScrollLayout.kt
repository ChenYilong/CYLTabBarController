package com.cyl.tabbar

/**
 * [EN] The rules of docs/Tab-Bar-Scroll.md that need no view: slot widths (W3, W4), where the selected slot goes (S1), the next tab
 *      of a swipe (P1 to P5) and the values of the configuration keys (V1). The unit tests run them against the shared case file
 *      `docs/Tab-Bar-Scroll-Cases.json`.
 * [CN] docs/Tab-Bar-Scroll.md 中不需要视图的规则：slot 宽度（W3、W4）、选中 slot 的目标位置（S1）、滑动时的下一个 Tab（P1 至 P5）以及
 *      配置键的取值（V1）。单元测试用共享用例文件 `docs/Tab-Bar-Scroll-Cases.json` 检查它们。
 */
internal object CYLTabBarScrollLayout {

    /**
     * [EN] The PlusButton in the order of the stops; tabs are their index. A value no arithmetic on indexes reaches.
     * [CN] 停靠点顺序中的 PlusButton；Tab 用其下标表示。下标运算无法得到该值。
     */
    const val PLUS_STOP = Int.MIN_VALUE

    /**
     * [EN] W3 and W4: the widths of the slots from what each one needs. A row that needs more than `rowWidth` keeps every need and
     *      scrolls. A row that fits fills `rowWidth`: every slot gets the same share, and a slot that needs more keeps what it needs
     *      while the others share the rest.
     * [CN] W3 与 W4：由各 slot 的需求得出宽度。需求总和大于 `rowWidth` 时各自保持需求宽度并滚动。放得下时填满 `rowWidth`：各 slot 均分，需求
     *      大于均分值的 slot 保持其需求，其余 slot 均分剩余部分。
     */
    fun widths(rowWidth: Double, need: DoubleArray): DoubleArray {
        val result = need.copyOf()
        if (need.sum() > rowWidth) return result
        val open = need.indices.toMutableSet()
        while (open.isNotEmpty()) {
            val kept = need.indices.filter { it !in open }.sumOf { need[it] }
            val share = (rowWidth - kept) / open.size
            val wide = open.filter { need[it] > share }
            if (wide.isEmpty()) {
                open.forEach { result[it] = share }
                break
            }
            open.removeAll(wide.toSet())
        }
        return result
    }

    /**
     * [EN] S1: how far from the leading edge the row is scrolled to put `slot` in the middle, as far as the ends allow.
     * [CN] S1：为把 `slot` 放到中间，从起始端滚动的距离（以两端为限）。
     */
    fun offset(widths: DoubleArray, rowWidth: Double, slot: Int): Double {
        var lead = 0.0
        for (index in 0 until slot) lead += widths[index]
        return (lead + widths[slot] / 2 - rowWidth / 2).coerceIn(0.0, maxOf(0.0, widths.sum() - rowWidth))
    }

    /**
     * [EN] V1: "fixed" or "scrollable" in any case, with or without the prefix `CYLTabBarScrollMode`, or 0 or 1 (also as text);
     *      null for anything else.
     * [CN] V1：不区分大小写的 "fixed" 或 "scrollable"，可带或不带前缀 `CYLTabBarScrollMode`，或数字 0、1（也可为文本）；其他值返回 null。
     */
    fun scrollModeValue(value: Any?): CYLTabBarScrollMode? {
        val index = when (value) {
            is CYLTabBarScrollMode -> return value
            is Number -> value.toDouble().takeIf { it == 0.0 || it == 1.0 }?.toInt()
            is String -> when (value.trim().lowercase().removePrefix("cyltabbarscrollmode")) {
                "fixed", "0" -> 0
                "scrollable", "1" -> 1
                else -> null
            }
            else -> null
        }
        return index?.let { CYLTabBarScrollMode.values()[it] }
    }

    /**
     * [EN] V1: a finite number of 0 or more, also as text; null for anything else. [CN] V1：不小于 0 的有限数值，也可为文本；其他值返回 null。
     */
    fun itemSpaceValue(value: Any?): Float? {
        val number = when (value) {
            is Number -> value.toFloat()
            is String -> value.trim().toFloatOrNull()
            else -> null
        }
        return number?.takeIf { it.isFinite() && it >= 0f }
    }
}
