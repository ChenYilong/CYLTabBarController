package com.cyl.tabbar

/**
 * [EN] What a new set of tabs means on a reordered bar, and which old tab each new tab is. The rules for known pages (the same object, each
 *      page with the entry that names it, the app's order after a removal) follow iOS (`cylPairing` in CYLMoreSheet.swift). Pairing a new
 *      page by unique identifier, by page ID and by position, and reading a list with several new pages, are Android's own; for the latter
 *      iOS drops the reorder when the identifiers are the ones the library wrote.
 * [CN] 在已重排的栏上，一组新 Tab 表示什么，以及每个新 Tab 是哪个旧 Tab。已知页面的规则（同一对象、每个页面取指向它的条目、移除后保持 App 顺序）
 *      与 iOS 一致（CYLMoreSheet.swift 中的 `cylPairing`）。按唯一标识、页面 ID 与位置给新页面配对，以及含多个新页面的列表的解读，是 Android
 *      自己的；后者在标识由库写入时 iOS 放弃重排。
 */
internal object CYLTabPairing {

    /**
     * [EN] How a list from the app is read. [CN] App 给出的列表的解读方式。
     */
    enum class Reading {
        /**
         * [EN] The list is the app's new order. [CN] 列表即 App 的新顺序。
         */
        AS_GIVEN,
        /**
         * [EN] The same pages: the list is the app's new order, each page with the attributes that name it. [CN] 相同的页面：列表是 App 的新顺序，每个页面取指向它的属性。
         */
        SAME_PAGES,
        /**
         * [EN] Pages were removed: the app's old order stays. [CN] 移除了页面：保持 App 原顺序。
         */
        REMOVAL,
        /**
         * [EN] The list is in the order the bar shows: a new page takes the free place in the app's order. [CN] 列表按栏上显示顺序给出：新页面接替 App 顺序中的空位。
         */
        AS_SHOWN,
        /**
         * [EN] The app's own page list with the bar's attributes: each entry goes under its page. [CN] App 自己的页面列表配栏上的属性：每个条目归到其页面。
         */
        APP_PAGES,
    }

    /**
     * [EN] The reading of `pages` for a bar that shows `shown` while the app's order is `app`. A null page is one that is not made yet.
     *      `sameIdentifiers`: the given identifiers are the shown ones, in order. `keyed`: a storage key is set.
     * [CN] 栏显示 `shown`、App 顺序为 `app` 时对 `pages` 的解读。页面为 null 表示尚未创建。`sameIdentifiers`：给出的标识与栏上显示的一致且同序。`keyed`：设置了存储键。
     */
    fun <P : Any> reading(shown: List<P>, app: List<P>, pages: List<P?>, sameIdentifiers: Boolean, keyed: Boolean): Reading {
        val kept = pages.indices.filter { index -> shown.any { it === pages[index] } }
        if (kept.size == pages.size) {
            return when {
                pages.size == shown.size -> Reading.SAME_PAGES
                pages.size < shown.size -> Reading.REMOVAL
                else -> Reading.AS_GIVEN
            }
        }
        if (pages.size != shown.size || app.size != shown.size) return Reading.AS_GIVEN
        val inShown = kept.all { pages[it] === shown[it] }
        val inApp = kept.all { pages[it] === app[it] }
        if (pages.size - kept.size == 1) {
            return when {
                inShown -> Reading.AS_SHOWN
                inApp && sameIdentifiers -> Reading.APP_PAGES
                else -> Reading.AS_GIVEN
            }
        }
        return when {
            !sameIdentifiers -> Reading.AS_GIVEN
            inShown && keyed -> Reading.AS_SHOWN
            inApp && kept.any { app[it] !== shown[it] } -> Reading.APP_PAGES
            else -> Reading.AS_GIVEN
        }
    }

    /**
     * [EN] For every place of `pages`, the place in `oldPages` whose tab it is, or -1: the same page object or unique identifier; else, only for
     *      a tab where the old or the new side has no identifier, the same page ID in the app's order, then the position when the count is equal.
     *      Two tabs with different identifiers are different tabs. `appOrder` holds the old places in the app's order.
     * [CN] `pages` 的每个位置对应 `oldPages` 中哪个位置的 Tab，没有则为 -1：同一页面对象或唯一标识；否则仅当新旧一方没有标识时，按 App 顺序中的同一页面 ID，
     *      再在数量相同时按位置。标识不同的两个 Tab 是不同的 Tab。`appOrder` 是按 App 顺序排列的旧位置。
     */
    fun <P : Any> places(oldPages: List<P>, oldIdentifiers: List<String?>, oldPageIdentifiers: List<String?>, appOrder: List<Int>,
                         pages: List<P?>, identifiers: List<String?>, pageIdentifiers: List<String?>): IntArray {
        val pairs = Places(oldPages.size, pages.size, oldIdentifiers, identifiers)
        pairs.byPage(oldPages, pages)
        pairs.byIdentifier()
        pairs.byPageIdentifier(appOrder, oldPageIdentifiers, pageIdentifiers)
        if (pages.size == oldPages.size) pairs.byPosition()
        return pairs.places
    }

    /**
     * [EN] The pairs found so far, one method per way of pairing, run in this order. [CN] 已找到的配对，每种配对方式一个方法，按此顺序执行。
     */
    private class Places(private val oldCount: Int, count: Int, private val oldIdentifiers: List<String?>, private val identifiers: List<String?>) {
        val places = IntArray(count) { -1 }
        private val taken = BooleanArray(oldCount)

        private fun pair(new: Int, old: Int) {
            places[new] = old
            taken[old] = true
        }

        private fun open(old: Int) = old in 0 until oldCount && !taken[old]

        private fun mayBeSame(new: Int, old: Int) = identifiers[new] == null || oldIdentifiers.getOrNull(old) == null || identifiers[new] == oldIdentifiers[old]

        fun <P : Any> byPage(oldPages: List<P>, pages: List<P?>) {
            pages.forEachIndexed { new, page ->
                if (page == null) return@forEachIndexed
                val old = oldPages.indexOfFirst { it === page }
                if (open(old)) pair(new, old)
            }
        }

        fun byIdentifier() {
            identifiers.forEachIndexed { new, identifier ->
                if (places[new] >= 0 || identifier == null || !isUnique(identifiers, identifier) || !isUnique(oldIdentifiers, identifier)) return@forEachIndexed
                val old = oldIdentifiers.indexOf(identifier)
                if (open(old)) pair(new, old)
            }
        }

        private fun isUnique(list: List<String?>, value: String) = list.count { it == value } == 1

        fun byPageIdentifier(appOrder: List<Int>, oldPageIdentifiers: List<String?>, pageIdentifiers: List<String?>) {
            pageIdentifiers.forEachIndexed { new, identifier ->
                if (places[new] >= 0 || identifier == null) return@forEachIndexed
                appOrder.firstOrNull { open(it) && mayBeSame(new, it) && oldPageIdentifiers.getOrNull(it) == identifier }?.let { pair(new, it) }
            }
        }

        fun byPosition() {
            for (new in places.indices) if (places[new] < 0 && open(new) && mayBeSame(new, new)) pair(new, new)
            for (new in places.indices) if (places[new] < 0) (0 until oldCount).firstOrNull { !taken[it] && mayBeSame(new, it) }?.let { pair(new, it) }
        }
    }
}
