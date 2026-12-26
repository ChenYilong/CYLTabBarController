//
//  CYLTabBarController+CYLScrollMode.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

/**
 * [EN] The numbers of the scrollable tab bar (docs/Tab-Bar-Scroll.md, cases in docs/Tab-Bar-Scroll-Cases.json). No views here.
 * [CN] 可滚动 TabBar 的数值计算（docs/Tab-Bar-Scroll.md，用例见 docs/Tab-Bar-Scroll-Cases.json）。不涉及视图。
 */
enum CYLTabBarScrollLayout {

    /// [EN] One slot: the content width of a tab, or the PlusButton with its own width. [CN] 一个 slot：Tab 的内容宽度，或 PlusButton 自身的宽度。
    struct Slot: Equatable {
        var width: CGFloat
        var isPlusButton = false
    }

    /// [EN] W2 to W4: the width of every slot in a bar `barWidth` wide. [CN] W2 至 W4：宽度为 `barWidth` 的 TabBar 中每个 slot 的宽度。
    static func widths(of slots: [Slot], barWidth: CGFloat, space: CGFloat) -> [CGFloat] {
        guard !slots.isEmpty else { return [] }
        let half = barWidth / CGFloat(slots.count) / 2
        let needs = slots.map { $0.isPlusButton ? max($0.width, half) : $0.width + space }
        // [EN] W4: wider than the bar: every slot as wide as it needs. [CN] W4：超过 TabBar：各 slot 恰为所需宽度。
        guard needs.reduce(0, +) <= barWidth else { return needs }
        // [EN] W3: equal widths; a slot that needs more keeps it, the others share the rest. [CN] W3：等宽；需求更大的保持需求，其余均分剩余。
        var widths = needs
        var sharing = Array(needs.indices)
        var rest = barWidth
        while !sharing.isEmpty {
            let share = rest / CGFloat(sharing.count)
            let wider = sharing.filter { needs[$0] > share }
            if wider.isEmpty {
                for index in sharing {
                    widths[index] = share
                }
                break
            }
            rest -= wider.reduce(0) { $0 + needs[$1] }
            sharing.removeAll { wider.contains($0) }
        }
        return widths
    }

    /// [EN] S1: how far the row is scrolled from its start so that slot `index` is in the middle, as far as the ends allow.
    /// [CN] S1：为使第 `index` 个 slot 居中（以两端为限），整行从起始端滚动的距离。
    static func scrolled(toShow index: Int, of widths: [CGFloat], barWidth: CGFloat) -> CGFloat {
        guard widths.indices.contains(index) else { return 0 }
        let middle = widths[..<index].reduce(0, +) + widths[index] / 2
        return min(max(middle - barWidth / 2, 0), max(widths.reduce(0, +) - barWidth, 0))
    }
}

/// [EN] The scroll mode of one controller. [CN] 单个控制器的滚动模式状态。
final class CYLTabBarScrollSettings {
    var mode = CYLTabBarScrollMode.fixed
    var itemSpace: CGFloat = 24
    /// [EN] Set in code: a configuration does not override it (V2). [CN] 已在代码中设置：配置不覆盖（V2）。
    var modeSetInCode = false
    var itemSpaceSetInCode = false
    var loggedUnsupportedStyle = false
    /// [EN] The mode was changed at least once: with the default `.fixed` untouched, the bar behaves as before the scroll mode.
    /// [CN] 模式至少改变过一次：默认的 `.fixed` 未被改动时，TabBar 的行为与没有滚动模式时相同。
    var modeWasChanged = false
}

private var cylScrollSettingsKey: UInt8 = 0

extension CYLTabBarController {

    var cylScrollSettings: CYLTabBarScrollSettings {
        if let settings = objc_getAssociatedObject(self, &cylScrollSettingsKey) as? CYLTabBarScrollSettings { return settings }
        let settings = CYLTabBarScrollSettings()
        objc_setAssociatedObject(self, &cylScrollSettingsKey, settings, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return settings
    }

    /**
     * [EN] `.scrollable`: tabs that do not fit scroll sideways and every tab is in the bar, with no "More" (configuration key
     *      `CYLTabBarControllerScrollMode`, default `.fixed`). Only the FlatDesign bar scrolls: the other styles use UIKit's
     *      `UITabBar`, which does not scroll, and stay as with `.fixed` (docs/Tab-Bar-Scroll.md).
     * [CN] `.scrollable`：放不下的 Tab 横向滚动，所有 Tab 都在栏中，没有「更多」（配置键 `CYLTabBarControllerScrollMode`，默认 `.fixed`）。
     *      只有扁平样式 TabBar 会滚动：其他样式使用不能滚动的系统 `UITabBar`，表现与 `.fixed` 相同（docs/Tab-Bar-Scroll.md）。
     */
    @objc(cyl_scrollMode)
    open var cyl_scrollMode: CYLTabBarScrollMode {
        get { cylScrollSettings.mode }
        @objc(cyl_setScrollMode:) set {
            cylScrollSettings.modeSetInCode = true
            cylApplyScrollMode(newValue)
        }
    }

    /**
     * [EN] In the scrollable mode, the space of each tab beside its content, half on each side (configuration key
     *      `CYLTabBarControllerItemSpaceInScrollMode`, default 24). A negative or not finite value is ignored.
     * [CN] 滚动模式下每个 Tab 在内容之外的间距，两侧各半（配置键 `CYLTabBarControllerItemSpaceInScrollMode`，默认 24）。负数或非有限值被忽略。
     */
    @objc(cyl_itemSpaceInScrollMode)
    open var cyl_itemSpaceInScrollMode: CGFloat {
        get { cylScrollSettings.itemSpace }
        @objc(cyl_setItemSpaceInScrollMode:) set {
            guard newValue.isFinite, newValue >= 0 else { return }
            cylScrollSettings.itemSpaceSetInCode = true
            cylApplyItemSpaceInScrollMode(newValue)
        }
    }

    func cylApplyItemSpaceInScrollMode(_ space: CGFloat) {
        guard cylScrollSettings.itemSpace != space else { return }
        cylScrollSettings.itemSpace = space
        cyl_tabBar?.setNeedsLayout()
    }

    /// [EN] The new mode; with tabs on screen they are set again, so folding follows at once (F1) and the selection stays.
    /// [CN] 应用新模式；已有 Tab 时重新设置一遍，使折叠立即随之变化（F1），选中项保持不变。
    func cylApplyScrollMode(_ mode: CYLTabBarScrollMode) {
        guard cylScrollSettings.mode != mode else { return }
        cylScrollSettings.mode = mode
        cylScrollSettings.modeWasChanged = true
        cylLogUnsupportedScrollModeIfNeeded()
        let tabs = cylViewControllersByRemovingPlusSlot(viewControllers)
        guard cylIsFlatDesignBar, !tabs.isEmpty else { return }
        let selected = selectedViewController
        viewControllers = tabs
        if let selected, tabs.contains(where: { $0 === selected }) {
            selectedViewController = selected
        }
    }

    /// [EN] Whether this controller shows the library's FlatDesign bar. [CN] 本控制器是否显示库自己的扁平样式 TabBar。
    var cylIsFlatDesignBar: Bool {
        guard tabBarStyleType == .flatDesign, let barClass = NSClassFromString("CYLFlatDesignTabBar"),
              let bar = cylPrivate.cylStoredTabBar() else { return false }
        return bar.isKind(of: barClass)
    }

    /// [EN] Whether the bar scrolls: the mode is `.scrollable` and the style can. [CN] TabBar 是否按滚动模式工作：模式为 `.scrollable` 且样式支持。
    var cylIsScrollModeActive: Bool {
        cylScrollSettings.mode == .scrollable && cylIsFlatDesignBar
    }

    /// [EN] Said once: the scrollable mode in a style whose bar is UIKit's changes nothing. [CN] 只记录一次：系统 TabBar 样式下滚动模式不起作用。
    func cylLogUnsupportedScrollModeIfNeeded() {
        let settings = cylScrollSettings
        guard settings.mode == .scrollable, !settings.loggedUnsupportedStyle, cylPrivate.cylStoredTabBar() != nil, !cylIsFlatDesignBar else { return }
        settings.loggedUnsupportedStyle = true
        NSLog("🔴 CYLTabBarController: the scrollable tab bar needs the FlatDesign style (CYLTabBarStyleTypeFlatDesign). "
              + "This tab bar is UIKit's, which does not scroll: it stays as in the fixed mode.")
    }
}
