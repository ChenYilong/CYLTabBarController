//
//  CYLTabBarPlusSymmetry.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import Foundation

/**
 [EN] Where the tabs, "More" and the plus button go when the tab bar keeps both sides equal. `visible` and `more` hold tab
      indexes without the plus button; `plusIndex` is the number of items left of the plus button, tabs and "More" counted.
 [CN] 左右两侧保持相等时 Tab、「更多」与 PlusButton 的位置。`visible` 与 `more` 是不含 PlusButton 的 Tab 下标；`plusIndex` 是
      PlusButton 左侧的项目数（Tab 与「更多」都计入）。
 */
struct CYLPlusLayout: Equatable {
    let visible: [Int]
    let more: [Int]
    let plusIndex: Int

    var hasMore: Bool { !more.isEmpty }
    /// [EN] The tab items beside the plus button, "More" counted. [CN] PlusButton 两侧的项目数（含「更多」）。
    var itemCount: Int { visible.count + (hasMore ? 1 : 0) }
}

/**
 [EN] The layout rules of docs/PlusButton-Symmetry.md (rules 0 to 3), as pure functions without UIKit; the cases are in
      docs/PlusButton-Symmetry-Cases.json.
 [CN] docs/PlusButton-Symmetry.md 的布局规则（规则 0 至 3），不依赖 UIKit 的纯函数；用例见 docs/PlusButton-Symmetry-Cases.json。
 */
enum CYLPlusSymmetry {

    /// [EN] The most items UIKit shows on an iPhone; with more view controllers the last item is "More".
    /// [CN] UIKit 在 iPhone 上最多显示的项目数；视图控制器更多时，最后一项为「More」。
    static let maximumSystemItemCount = 5

    /// [EN] Rules 0 to 3 for `tabCount` tabs when `capacity` items fit beside the plus button (nil: no limit).
    /// [CN] `tabCount` 个 Tab、PlusButton 之外可显示 `capacity` 个项目（nil 表示无限制）时的规则 0 至 3。
    static func layout(tabCount: Int, capacity: Int?) -> CYLPlusLayout {
        let count = max(tabCount, 0)
        let all = Array(0..<count)
        if count < 2 || (capacity.map { $0 < 2 } ?? false) {
            return CYLPlusLayout(visible: all, more: [], plusIndex: count / 2)
        }
        let limit = capacity.map { min(count, $0) } ?? count
        if count % 2 == 0 && limit == count {
            return CYLPlusLayout(visible: all, more: [], plusIndex: count / 2)
        }
        let items = limit - limit % 2
        return CYLPlusLayout(visible: Array(0..<(items - 1)), more: Array((items - 1)..<count), plusIndex: items / 2)
    }

    /// [EN] Whether the style has a slot also without a plus page (a placeholder): FlatDesign with its tab bar, or Liquid Glass
    ///      with a CYLTabBar. [CN] 没有 PlusButton 页面时该样式是否也有 slot（占位）：带扁平样式 TabBar 的扁平样式，或使用 CYLTabBar 的液态玻璃。
    static func alwaysHasSlot(isFlatDesign: Bool, hasFlatDesignTabBar: Bool, isLiquidGlassActive: Bool, isCYLTabBar: Bool) -> Bool {
        isFlatDesign ? hasFlatDesignTabBar : isLiquidGlassActive && isCYLTabBar
    }

    /// [EN] `C` on iOS: UIKit's five items, less the slot when there is one before folding.
    /// [CN] iOS 上的 `C`：UIKit 的五个项目；折叠前已有 slot 时减去它。
    static func capacity(alwaysHasSlot: Bool, hasPlusPage: Bool) -> Int {
        maximumSystemItemCount - ((alwaysHasSlot || hasPlusPage) ? 1 : 0)
    }

    /// [EN] The previous release's slot index: the middle on Liquid Glass; else the requested index when it is in 0...tabCount.
    /// [CN] 以前版本的 slot 下标：液态玻璃下为中间；其他样式为请求的下标（在 0...tabCount 内时），否则为中间。
    static func previousSlotIndex(tabCount: Int, requestedIndex: Int?, isLiquidGlassSlot: Bool) -> Int {
        let middle = tabCount / 2
        guard !isLiquidGlassSlot, let requestedIndex, requestedIndex >= 0, requestedIndex <= tabCount else { return middle }
        return requestedIndex
    }

    /// [EN] The whole choice: `symmetric` true follows the rules and ignores `requestedIndex`; false is the previous release.
    /// [CN] 完整选择：`symmetric` 为 true 时按规则布局并忽略 `requestedIndex`；为 false 时与以前版本相同。
    static func resolve(tabCount: Int, capacity: Int?, requestedIndex: Int?, isLiquidGlassSlot: Bool, symmetric: Bool) -> CYLPlusLayout {
        guard !symmetric else { return layout(tabCount: tabCount, capacity: capacity) }
        return CYLPlusLayout(visible: Array(0..<max(tabCount, 0)), more: [],
                             plusIndex: previousSlotIndex(tabCount: tabCount, requestedIndex: requestedIndex,
                                                          isLiquidGlassSlot: isLiquidGlassSlot))
    }
}
