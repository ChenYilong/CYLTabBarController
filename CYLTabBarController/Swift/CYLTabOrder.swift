//
//  CYLTabOrder.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import Foundation

/**
 [EN] One row of the list of the "More" sheet; `split` is the divider between the bar's tabs and the folded ones.
 [CN] 「更多」面板列表中的一行；`split` 是栏上 Tab 与折叠 Tab 之间的分隔行。
 */
enum CYLMoreSheetRow: Equatable {
    case locked(String)
    case bar(String)
    case split
    case folded(String)
}

/**
 [EN] The tab order rules of docs/More-Sheet.md ("Order model") as pure functions over tab identifiers, without UIKit; the cases
      are in docs/More-Sheet-Cases.json. `slots` is the number of tabs with a bar slot, `locked` the number of first tabs that
      do not move. Positions are row positions of `rows`, the divider counted.
 [CN] docs/More-Sheet.md「Order model」的 Tab 顺序规则：只处理 Tab 标识的纯函数，不依赖 UIKit；用例见 docs/More-Sheet-Cases.json。
      `slots` 是占有栏位的 Tab 数，`locked` 是固定不动的前若干个 Tab。位置是 `rows` 中的行位置，分隔行计入。
 */
enum CYLTabOrder {

    /// [EN] The tabs with a bar slot: the visible tabs of the symmetric layout. [CN] 占有栏位的 Tab 数：对称布局的可见 Tab 数。
    static func slotsFor(layout: CYLPlusLayout) -> Int {
        layout.visible.count
    }

    static func effectiveLocked(_ locked: Int, slots: Int, count: Int) -> Int {
        clamp(locked, 0, min(max(slots, 0), count))
    }

    /// [EN] Whether every tab has a non-empty identifier and no identifier repeats. [CN] 是否每个 Tab 都有非空且不重复的标识。
    static func eligible(_ current: [String?]) -> Bool {
        let identifiers = current.compactMap { $0 }.filter { !$0.isEmpty }
        return identifiers.count == current.count && Set(identifiers).count == identifiers.count
    }

    /**
     [EN] The order to show: the locked tabs of `current`, then the entries of `saved` that are still tabs, then every other tab.
          `saved` is whatever was stored: anything but an array gives `current`, entries that are not strings are dropped.
     [CN] 要显示的顺序：`current` 中固定的 Tab，然后是 `saved` 中仍然存在的项，最后是其余 Tab。`saved` 是存储的任意内容：不是数组时得到
          `current`，非字符串项被丢弃。
     */
    static func decode(saved: Any?, current: [String], locked: Int) -> [String] {
        var result = Array(current.prefix(clamp(locked, 0, current.count)))
        var seen = Set(result)
        let known = Set(current)
        let entries = (saved as? [Any])?.compactMap { $0 as? String } ?? []
        for identifier in entries + current where known.contains(identifier) && !seen.contains(identifier) {
            result.append(identifier)
            seen.insert(identifier)
        }
        return result
    }

    static func rows(_ order: [String], slots: Int, locked: Int) -> [CYLMoreSheetRow] {
        let barCount = clamp(slots, 0, order.count)
        let lockedCount = clamp(locked, 0, barCount)
        var rows: [CYLMoreSheetRow] = []
        for (index, identifier) in order.enumerated() {
            if index == barCount {
                rows.append(.split)
            }
            if index < lockedCount {
                rows.append(.locked(identifier))
            } else {
                rows.append(index < barCount ? .bar(identifier) : .folded(identifier))
            }
        }
        return rows
    }

    /// [EN] The order after the row at `from` takes the place of the row at `to`; nil when that move is not allowed.
    /// [CN] `from` 行取得 `to` 行的位置后的顺序；不允许该移动时返回 nil。
    static func move(_ order: [String], from: Int, to: Int, slots: Int, locked: Int) -> [String]? {
        let barCount = clamp(slots, 0, order.count)
        let lockedCount = clamp(locked, 0, barCount)
        let hasSplit = barCount < order.count
        let positions = 0..<(order.count + (hasSplit ? 1 : 0))
        guard positions.contains(from), positions.contains(to), !(hasSplit && (from == barCount || to == barCount)) else { return nil }
        let orderIndex = { (position: Int) in hasSplit && position > barCount ? position - 1 : position }
        let source = orderIndex(from)
        guard source >= lockedCount else { return nil }
        var next = order
        next.insert(next.remove(at: source), at: max(orderIndex(to), lockedCount))
        return next
    }

    // [EN] `moveStep` and `target` are reference only: the sheet uses UIKit's reorder control, only the case tests call them.
    // [CN] `moveStep` 与 `target` 仅作参考：面板使用系统排序控件，只有用例测试调用它们。

    /// [EN] One place earlier (-1) or later (1), across the divider too. [CN] 前移（-1）或后移（1）一位，可越过分隔行。
    static func moveStep(_ order: [String], index: Int, delta: Int, locked: Int) -> [String]? {
        let lockedCount = clamp(locked, 0, order.count)
        let target = index + delta
        guard index >= lockedCount, index < order.count, abs(delta) == 1, target >= lockedCount, target < order.count else { return nil }
        var next = order
        next.swapAt(index, target)
        return next
    }

    /// [EN] `move` for the system's reorder control, which shifts the divider: a drop on the divider's own place is the move across it.
    /// [CN] 供系统拖动排序使用的 `move`（系统拖动时分隔行会移位）：落在分隔行原位置即表示越过分隔行。
    static func moveNative(_ order: [String], from: Int, to: Int, slots: Int, locked: Int) -> [String]? {
        let barCount = clamp(slots, 0, order.count)
        var target = to
        if barCount < order.count && to == barCount && from != barCount {
            target = from < barCount ? barCount + 1 : barCount - 1
        }
        return move(order, from: from, to: target, slots: slots, locked: locked)
    }

    /// [EN] The row a dragged row (its top at `top`) takes, from the row heights; for a hand-written drag. `splitIndex` is nil without a divider.
    /// [CN] 按行高计算被拖动行（顶部在 `top`）应占的行；供手写拖动使用。没有分隔行时 `splitIndex` 为 nil。
    static func target(heights: [Double], splitIndex: Int?, locked: Int, from: Int, top: Double) -> Int {
        var edge = 0.0
        var best = from
        for (index, height) in heights.enumerated() {
            let middle = edge + height / 2
            edge += height
            if index == from || index == splitIndex || index < locked {
                continue
            }
            if index < from && top < middle {
                best = min(best, index)
            }
            if index > from && top + heights[from] > middle {
                best = max(best, index)
            }
        }
        return best
    }

    /// [EN] Whether `order` is the app's own order. [CN] `order` 是否就是 App 自己的顺序。
    static func isDefault(_ order: [String], current: [String]) -> Bool {
        order == current
    }

    /// [EN] Whether `identifier` has no bar slot. [CN] `identifier` 是否没有栏位。
    static func isFolded(_ order: [String], identifier: String, slots: Int) -> Bool {
        guard let index = order.firstIndex(of: identifier) else { return false }
        return index >= clamp(slots, 0, order.count)
    }

    private static func clamp(_ value: Int, _ low: Int, _ high: Int) -> Int {
        min(max(value, low), high)
    }
}
