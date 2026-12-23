package com.cyl.tabbar

/**
 * [EN] Which old tab each new tab continues, when the tabs of a bar are built again. One result moves everything that belongs to a tab.
 *      The rules are those of iOS `cylPairing` (CYLTabBarController+CYLTabSetup.swift): first the same page object, then a unique
 *      identifier, then the same page ID in the app's own order, then the position when the count is equal and nothing else speaks.
 *      Android differs: the app gives each page with its attributes in one call, so no list is ever given up as unknown; and a bar
 *      that was not reordered pairs by position, as in the previous release (see the caller).
 * [CN] 重新构建栏上 Tab 时，每个新 Tab 接替哪个旧 Tab。属于某个 Tab 的全部内容按同一结果移动。规则与 iOS `cylPairing`
 *      （CYLTabBarController+CYLTabSetup.swift）相同：先按同一页面对象，再按唯一标识，再按 App 自身顺序中的同一页面 ID，最后在数量相同且无其他依据时按位置。
 *      Android 的差异：App 在一次调用中给出页面与其属性，因此不会把列表判为无法识别；未重排过的栏按位置对应，与上一个版本相同（见调用方）。
 */
internal object CYLTabPairing {

    /**
     * [EN] For every place of `pages`, the place in `oldPages` it continues, or -1. A null page is one that is not made yet.
     *      `appOrder` holds the old places in the app's own order.
     * [CN] `pages` 的每个位置对应 `oldPages` 中的哪个位置，没有则为 -1。页面为 null 表示尚未创建。`appOrder` 是按 App 自身顺序排列的旧位置。
     */
    fun <P : Any> places(oldPages: List<P>, oldIdentifiers: List<String?>, oldPageIdentifiers: List<String?>, appOrder: List<Int>,
                         pages: List<P?>, identifiers: List<String?>, pageIdentifiers: List<String?>): IntArray {
        val places = IntArray(pages.size) { -1 }
        val taken = BooleanArray(oldPages.size)
        fun pair(new: Int, old: Int) {
            places[new] = old
            taken[old] = true
        }
        fun open(old: Int) = old in oldPages.indices && !taken[old]
        pages.forEachIndexed { new, page ->
            if (page == null) return@forEachIndexed
            val old = oldPages.indexOfFirst { it === page }
            if (open(old)) pair(new, old)
        }
        fun isUnique(list: List<String?>, value: String) = list.count { it == value } == 1
        identifiers.forEachIndexed { new, identifier ->
            if (places[new] >= 0 || identifier == null || !isUnique(identifiers, identifier) || !isUnique(oldIdentifiers, identifier)) return@forEachIndexed
            val old = oldIdentifiers.indexOf(identifier)
            if (open(old)) pair(new, old)
        }
        pageIdentifiers.forEachIndexed { new, identifier ->
            if (places[new] >= 0 || identifier == null) return@forEachIndexed
            appOrder.firstOrNull { open(it) && oldPageIdentifiers.getOrNull(it) == identifier }?.let { pair(new, it) }
        }
        if (pages.size == oldPages.size) {
            for (new in places.indices) if (places[new] < 0 && open(new)) pair(new, new)
            for (new in places.indices) if (places[new] < 0) oldPages.indices.firstOrNull { !taken[it] }?.let { pair(new, it) }
        }
        return places
    }
}
