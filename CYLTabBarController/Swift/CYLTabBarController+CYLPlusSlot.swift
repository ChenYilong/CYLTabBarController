//
//  CYLTabBarController+CYLPlusSlot.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import ObjectiveC

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif
/// [EN] Marks the tab item attributes inserted for the slot (Liquid Glass, FlatDesign), so a re-assignment can remove them.
/// [CN] 标记为 slot 插入的 TabBarItem 属性（液态玻璃、扁平样式），重新赋值时据此移除。
private let cylTabBarItemPlusSlotPlaceholderKey = "CYLTabBarItemPlusSlotPlaceholder"

/**
 [EN] The plus slot: the plus button's tab in `viewControllers`, the plus child view controller, or a placeholder for a plus
      button without one (Liquid Glass, FlatDesign). It is derived state: `-setViewControllers:` removes any slot the array
      carries and inserts exactly one, at `-cyl_plusSlotIndexForTabCount:`; everything else reads the slot's index from
      `viewControllers`. Translated from Objective-C (docs/Swift-Migration.md, step 124); the tab setup
      (CYLTabBarController+CYLTabSetup.swift, step 126) stores the result in `_viewControllers`.
      Internal members with the Objective-C selectors, declared in CYLTabBarController+CYLPrivate.h.

      FIX: placeholder count mismatch. The slot used to be inserted by three methods with different conditions and indexes,
      and not removed first, so re-assigning `viewControllers` dropped the plus child view controller or added a second slot,
      FlatDesign indexed its buttons out of bounds, `cyl_tabbarItemsCount` counted a carried slot, and Liquid Glass placed the
      slot in the middle while `-[UIView cyl_plusButtonIndex]` returned the custom index.
 [CN] 加号 slot：PlusButton 在 `viewControllers` 中对应的 Tab，即 PlusButton 子控制器，或没有子控制器时的占位控制器（液态玻璃、扁平样式）。
      它是派生状态：`-setViewControllers:` 先移除数组中已有的 slot，再在 `-cyl_plusSlotIndexForTabCount:` 处插入且只插入一个；其他地方都从
      `viewControllers` 读取 slot 的下标。已从 Objective-C 翻译（第 124 步）；Tab 设置（第 126 步）把结果存入 `_viewControllers`。以 Objective-C selector 实现的内部
      成员，声明于 CYLTabBarController+CYLPrivate.h。

      FIX：占位导致的数量不匹配。以前 slot 由三个方法以不同的条件与下标插入，且不先移除，因此重新赋值 `viewControllers` 时会丢失 PlusButton 子控制器
      或多出第二个 slot，扁平样式按越界的下标访问按钮，`cyl_tabbarItemsCount` 计入数组自带的 slot，液态玻璃把 slot 放在中间而
      `-[UIView cyl_plusButtonIndex]` 返回自定义下标。
 */
extension CYLTabBarController {

    @objc(cyl_isPlusSlotViewController:)
    func cylIsPlusSlotViewController(_ viewController: UIViewController?) -> Bool {
        guard let viewController else { return false }
        let content = viewController.cylGetViewControllerInsteadOfNavigation()
        if viewController.cyl_isPlaceholder || content.cyl_isPlaceholder {
            return true
        }
        // [EN] Also the plus child view controller seen through a navigation controller. [CN] 也包括被导航控制器包裹的 PlusButton 子控制器。
        guard let plusChild = cylPrivate.cylContextPlusChildViewController() else { return false }
        return viewController === plusChild || content === plusChild
    }

    /// [EN] The app's own tabs: `viewControllers` without any slot. [CN] App 自己的 Tab：去掉所有 slot 的 `viewControllers`。
    @objc(cyl_viewControllersByRemovingPlusSlot:)
    func cylViewControllersByRemovingPlusSlot(_ viewControllers: [UIViewController]?) -> [UIViewController] {
        (viewControllers ?? []).filter { !cylIsPlusSlotViewController($0) }
    }

    /// [EN] The slot's index in `viewControllers`, or NSNotFound. [CN] slot 在 `viewControllers` 中的下标，没有时返回 NSNotFound。
    @objc(cyl_plusSlotIndexInViewControllers)
    func cylPlusSlotIndexInViewControllers() -> Int {
        (viewControllers ?? []).firstIndex { cylIsPlusSlotViewController($0) } ?? NSNotFound
    }

    /// [EN] Whether `tabBarItemsAttributes` has the slot's entry, read from the data (the marked entry), not guessed from the style.
    /// [CN] `tabBarItemsAttributes` 中是否有 slot 的一项，根据数据（带标记的一项）判断，而不是按样式猜测。
    @objc(cyl_tabBarItemsAttributesIncludePlusSlot)
    func cylTabBarItemsAttributesIncludePlusSlot() -> Bool {
        tabBarItemsAttributes.contains { CYLTabBarController.cylIsPlusSlotAttributes($0) }
    }

    private static func cylIsPlusSlotAttributes(_ attributes: Any) -> Bool {
        ((attributes as? [AnyHashable: Any])?[cylTabBarItemPlusSlotPlaceholderKey] as? NSNumber)?.boolValue == true
    }

    /// [EN] The app's own tab item attributes: without the entries inserted for the slot. [CN] 去掉为 slot 插入的属性。
    @objc(cyl_tabBarItemsAttributesByRemovingPlusSlot:)
    func cylTabBarItemsAttributesByRemovingPlusSlot(_ attributes: [[AnyHashable: Any]]?) -> [[AnyHashable: Any]]? {
        guard let attributes else { return nil }
        return attributes.filter { !CYLTabBarController.cylIsPlusSlotAttributes($0) }
    }

    /// [EN] Liquid Glass with a CYLTabBar. [CN] 液态玻璃且使用 CYLTabBar。
    private func cylIsLiquidGlassPlusSlotStyle() -> Bool {
        tabBarStyleType != .flatDesign && CYLConstants.isLiquidGlassActive() && cyl_tabBar is CYLTabBar
    }

    /// [EN] The layout for `tabCount` tabs while the plus button keeps both sides equal (`+keepsTabBarItemsSymmetric`), or nil
    ///      without a plus button or when it returns false.
    /// [CN] PlusButton 保持两侧相等（`+keepsTabBarItemsSymmetric`）时 `tabCount` 个 Tab 的布局；没有 PlusButton 或返回 false 时为 nil。
    func cylSymmetricPlusLayout(forTabCount tabCount: Int) -> CYLPlusLayout? {
        // [EN] F1: a scrolling bar shows every tab: no symmetric layout and no "More". [CN] F1：滚动的栏显示所有 Tab：不使用对称布局与「更多」。
        guard !cylIsScrollModeActive,
              let plusButton = cylPrivate.cylContextPlusButton(), plusButton.cylKeepsTabBarItemsSymmetric() else { return nil }
        return CYLPlusSymmetry.layout(tabCount: tabCount, capacity: cylSymmetricPlusCapacity())
    }

    /// [EN] `C` for this controller: the items that fit beside the plus button, from its style and plus page; nil: no limit.
    /// [CN] 本控制器的 `C`：PlusButton 之外可显示的项目数，由样式与 PlusButton 页面决定；nil 表示无限制。
    func cylSymmetricPlusCapacity() -> Int? {
        let alwaysHasSlot = CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: tabBarStyleType == .flatDesign,
                                                          hasFlatDesignTabBar: cylStoredTabBarIsFlatDesign(),
                                                          isLiquidGlassActive: CYLConstants.isLiquidGlassActive(),
                                                          isCYLTabBar: cyl_tabBar is CYLTabBar)
        // [EN] A regular-width bar (iPad) shows every item and UIKit makes no "More" there: no limit.
        // [CN] 常规宽度的栏（iPad）显示所有项目，UIKit 不生成「更多」：没有上限。
        return traitCollection.horizontalSizeClass == .regular ? nil
            : CYLPlusSymmetry.capacity(alwaysHasSlot: alwaysHasSlot, hasPlusPage: hasPlusChildViewController())
    }

    /// [EN] While the plus button keeps both sides equal: the app position (the order without the slot) of the tab at `index` in
    ///      `viewControllers`, to keep it selected when a new set of tabs moves the slot. Else nil, and the raw index is kept as
    ///      before.
    /// [CN] PlusButton 保持两侧相等时：`viewControllers` 中第 `index` 个 Tab 在 App 顺序（不含 slot）中的位置，用于在新的一组 Tab 移动
    ///      slot 后保持选中它。否则为 nil，仍按原来的方式保留原始下标。
    func cylSymmetricAppIndex(ofViewControllerAt index: Int) -> Int? {
        let current = viewControllers ?? []
        guard current.indices.contains(index),
              cylPrivate.cylContextPlusButton()?.cylKeepsTabBarItemsSymmetric() == true else { return nil }
        return cylViewControllersByRemovingPlusSlot(current).firstIndex { $0 === current[index] }
    }

    /// [EN] The slot's view controller, or nil when this style shows the plus button without one: the classic style only for a
    ///      plus child view controller, or (symmetric) when tabs fold into "More"; Liquid Glass (CYLTabBar) and
    ///      FlatDesign always (a placeholder under the plus button).
    /// [CN] slot 对应的控制器；该样式不需要 slot 时为 nil：经典样式只在有 PlusButton 子控制器，或（对称布局）Tab 收入「更多」时需要；
    ///      液态玻璃（CYLTabBar）与扁平样式始终需要。
    private func cylPlusSlotViewController(forTabCount tabCount: Int) -> UIViewController? {
        guard hasPlusButton() else { return nil }
        if let plusChild = cylPrivate.cylContextPlusChildViewController() {
            return plusChild
        }
        let isFlatDesign = tabBarStyleType == .flatDesign && cylStoredTabBarIsFlatDesign()
        // [EN] Folding needs a slot: it gets UIKit above five view controllers, and keeps the middle of the library "More" bar.
        // [CN] 折叠需要 slot：它让 UIKit 超过五个视图控制器，并在库自己的「更多」栏中占住中间位置。
        let folds = cylSymmetricPlusLayout(forTabCount: tabCount)?.hasMore == true
        guard isFlatDesign || cylIsLiquidGlassPlusSlotStyle() || folds else { return nil }
        let placeholder = UIViewController()
        placeholder.cyl_isPlaceholder = true
        return placeholder
    }

    /// [EN] Whether the stored tab bar is the FlatDesign one (by class name: the class lives in the FlatDesign subspec).
    /// [CN] 已保存的 TabBar 是否为扁平样式 TabBar（按类名判断：该类位于扁平样式子库）。
    private func cylStoredTabBarIsFlatDesign() -> Bool {
        guard let tabBarClass = NSClassFromString("CYLFlatDesignTabBar"), let stored = cylPrivate.cylStoredTabBar() else { return false }
        return stored.isKind(of: tabBarClass)
    }

    /**
     [EN] The one rule for the slot's place among `tabCount` tabs (0 ... tabCount). While the plus button keeps both sides
          equal (the default), the place of docs/PlusButton-Symmetry.md, whatever index the app gives. Else, Liquid Glass: the
          middle. Classic and FlatDesign: the plus button's own position (`+indexForTabbarItemsCount:`, issue #515), else the
          middle.
     [CN] slot 在 `tabCount` 个 Tab 中位置的唯一规则（0 ... tabCount）。PlusButton 保持两侧相等时（默认），按 docs/PlusButton-Symmetry.md
          放置，忽略 App 给出的下标。否则，液态玻璃：中间；经典与扁平样式：PlusButton 自己的位置（issue #515），没有时为中间。
     */
    @objc(cyl_plusSlotIndexForTabCount:)
    func cylPlusSlotIndex(forTabCount tabCount: Int) -> Int {
        let middle = tabCount / 2
        if let layout = cylSymmetricPlusLayout(forTabCount: tabCount) {
            return layout.plusIndex
        }
        guard !cylIsLiquidGlassPlusSlotStyle(), let plusButton = cylPrivate.cylContextPlusButton() else { return middle }
        let implementsCustomIndex = (plusButton.cylRuntimeClass as AnyObject).responds(to: NSSelectorFromString("indexOfPlusButtonInTabBar"))
        // [EN] `+indexForTabbarItemsCount:` asserts for an odd count without a custom index: only ask when it can answer.
        // [CN] Tab 数为奇数且没有自定义下标时 `+indexForTabbarItemsCount:` 会断言：只在它能给出结果时调用。
        guard implementsCustomIndex || tabCount % 2 == 0 else { return middle }
        let customIndex = Int(plusButton.cylIndex(forTabbarItemsCount: UInt(tabCount)))
        return customIndex != NSNotFound && customIndex <= tabCount ? customIndex : middle
    }

    /// [EN] The attributes of the slot's tab item. [CN] slot 对应 TabBarItem 的属性。
    private func cylPlusSlotTabBarItemAttributes() -> [AnyHashable: Any] {
        [cylTabBarItemTitle: "", cylTabBarItemImage: UIImage.cylTabItemPlaceholder(), cylTabBarItemSelectedImage: UIImage.cylTabItemPlaceholder(),
         cylTabBarItemPlusSlotPlaceholderKey: true]
    }

    /**
     [EN] `viewControllers` (any slot removed) with exactly one slot, stored in `_viewControllers` by the tab setup;
          keeps `tabBarItemsAttributes` in step (Liquid Glass and FlatDesign give the slot its own entry; the classic style
          skips it) and updates the plus button's indexes.
     [CN] 返回 `viewControllers`（先去掉 slot）加上唯一一个 slot，由 Tab 设置存入 `_viewControllers`；同步 `tabBarItemsAttributes`
          （液态玻璃与扁平样式为 slot 提供单独的一项；经典样式跳过），并更新 PlusButton 的下标。
     */
    @objc(cyl_viewControllersAligningPlusSlotWithViewControllers:)
    func cylViewControllersAligningPlusSlot(with viewControllers: [UIViewController]?) -> [UIViewController] {
        let tabs = cylViewControllersByRemovingPlusSlot(viewControllers)
        tabBarItemsAttributes = cylTabBarItemsAttributesByRemovingPlusSlot(tabBarItemsAttributes) ?? []
        let plusButton = cylPrivate.cylContextPlusButton()
        if plusButton != nil {
            // FIX: issue #481 — checked before the alignment, with the app's own tabs. [CN] 在对齐之前用 App 自己的 Tab 检查。
            cylDoubleCheckTabControlAlign(with: tabs)
        }
        guard let slot = cylPlusSlotViewController(forTabCount: tabs.count) else {
            plusButton?.cyl_tabBarChildViewControllerIndex = NSNotFound
            return tabs
        }
        let slotIndex = min(cylPlusSlotIndex(forTabCount: tabs.count), tabs.count)
        cylLogTabsMovedToMore(tabs, slotIndex: slotIndex)
        var aligned = tabs
        aligned.insert(slot, at: slotIndex)
        if !cylSetsUpTabItemsOnly {
            cylAddChildViewController(slot)
        }
        plusButton?.cyl_tabBarItemVisibleIndex = slotIndex
        // [EN] As the tab bars set it on layout: the slot's index, placeholder or not. [CN] 与 TabBar 布局时一致：slot 的下标，无论是否为占位。
        plusButton?.cyl_tabBarChildViewControllerIndex = slotIndex
        if !slot.cyl_isPlaceholder {
            slot.cyl_plusViewControllerEverAdded = true
        }
        if (tabBarStyleType == .flatDesign || cylIsLiquidGlassPlusSlotStyle()) && !tabBarItemsAttributes.isEmpty {
            var attributes = tabBarItemsAttributes
            attributes.insert(cylPlusSlotTabBarItemAttributes(), at: min(slotIndex, attributes.count))
            tabBarItemsAttributes = attributes
        }
        return aligned
    }

    /// [EN] The most items UIKit shows on an iPhone; with more view controllers the last item is "More".
    /// [CN] UIKit 在 iPhone 上最多显示的项目数；视图控制器更多时，最后一项为「More」。
    private static let cylMaximumSystemTabBarItemCount = 5

    /**
     [EN] The DEBUG notice when the plus button's slot pushes tabs into UIKit's "More", nil when every tab fits. The slot is a view
          controller too, so a plus button with a page of its own (or a placeholder, on Liquid Glass and FlatDesign) leaves room for
          four tabs, which is easy to miss: the tab bar just lacks tabs.
     [CN] PlusButton 的 slot 把 Tab 挤进 UIKit 的「More」时的 DEBUG 提示；所有 Tab 都放得下时为 nil。slot 也是一个视图控制器，因此有自己页面的
          PlusButton（液态玻璃与扁平样式下还包括占位）只留下四个 Tab 的位置；这一点容易被忽略：看上去只是 TabBar 少了 Tab。
     */
    @objc(cyl_moreTabNoticeForTabNames:plusSlotIndex:)
    static func cylMoreTabNotice(forTabNames tabNames: [String], plusSlotIndex: Int) -> String? {
        guard tabNames.count + 1 > cylMaximumSystemTabBarItemCount else { return nil }
        var names = tabNames
        names.insert("the plus button", at: min(max(plusSlotIndex, 0), names.count))
        let moved = names.dropFirst(cylMaximumSystemTabBarItemCount - 1).joined(separator: ", ")
        return "🟡 CYLTabBarController: \(tabNames.count) tabs and the plus button's own tab are \(names.count) view controllers; an iPhone's "
            + "tab bar shows at most \(cylMaximumSystemTabBarItemCount) items, so UIKit moves these into its More tab: \(moved). "
            + "Use at most \(cylMaximumSystemTabBarItemCount - 1) tabs to show them all (docs/PlusButton-Slot.md)."
    }

    /// [EN] Prints the notice on an iPhone, in DEBUG only; more than five tabs stay supported, so it never asserts.
    /// [CN] 在 iPhone 上输出该提示，仅限 DEBUG；超过五个 Tab 仍受支持，因此不使用断言。
    private func cylLogTabsMovedToMore(_ tabs: [UIViewController], slotIndex: Int) {
        #if DEBUG
        // [EN] Symmetric: folding into "More" is the intended layout. [CN] 对称布局：收入「更多」是预期行为。
        guard UIDevice.current.userInterfaceIdiom == .phone, cylSymmetricPlusLayout(forTabCount: tabs.count) == nil else { return }
        let names = tabs.indices.map { index -> String in
            let attributes = index < tabBarItemsAttributes.count ? tabBarItemsAttributes[index] : nil
            let name = [cylTabBarItemIdentifier, cylTabBarItemTitle].lazy.compactMap { attributes?[$0] as? String }.first { !$0.isEmpty }
            return name ?? "tab \(index)"
        }
        if let notice = CYLTabBarController.cylMoreTabNotice(forTabNames: names, plusSlotIndex: slotIndex) {
            NSLog("%@", notice)
        }
        #endif
    }

    /// [EN] `tabBarItemsAttributes` must have one entry per tab, set before `-setViewControllers:` (debug assertion).
    /// [CN] `tabBarItemsAttributes` 必须每个 Tab 一项，并在 `-setViewControllers:` 之前设置（debug 断言）。
    private func cylDoubleCheckTabControlAlign(with tabs: [UIViewController]) {
        #if DEBUG
        if tabBarItemsAttributes.count != tabs.count {
            assertionFailure(cylLocalizedString("[DEBUG] 设置 tabBarItemsAttributes 时，请确保元素个数与控制器的个数相同，并在 `-setViewControllers:` 之前设置。"))
        }
        #endif
    }
}

// MARK: - [EN] "More": the tap and the card [CN] 「更多」：点击与卡片

/// [EN] The delegate set only while the app has none, so that a tap on "More" can be refused. It answers nothing else.
/// [CN] 仅在 App 没有设置代理时使用的代理，用于拒绝「更多」的点击。不回答其他任何问题。
final class CYLLibraryMoreTapDelegate: NSObject, UITabBarControllerDelegate {

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        guard let controller = tabBarController as? CYLTabBarController, viewController === controller.cylLibraryMore else { return true }
        controller.cylPresentMoreSheet()
        return false
    }
}

extension CYLTabBarController {

    /// [EN] Whether `control` is the button of the library "More": the bar's last item. [CN] `control` 是否为库「更多」的按钮：栏上最后一项。
    func cylIsLibraryMoreControl(_ control: UIControl) -> Bool {
        guard let more = cylLibraryMore, !control.cylIsPlusControl() else { return false }
        return control === more.cyl_tabButton || control === more.tabBarItem.cyl_tabButton
            || control.cyl_tabBarChildViewControllerIndex == (tabBar.items?.count ?? 0) - 1
    }

    /// [EN] Whether `control` is the button of any "More" on the bar, UIKit's included: none of them has a tab card.
    /// [CN] `control` 是否为栏上任意「更多」的按钮（含 UIKit 的）：它们都没有 Tab 卡片。
    func cylIsAnyMoreControl(_ control: UIControl) -> Bool {
        if cylIsLibraryMoreControl(control) { return true }
        // [EN] UIKit shows its "More" only with more controllers than items; asking `cylMoreViewController` otherwise would
        //      create `moreNavigationController`. [CN] 仅当控制器多于栏上项时系统才显示「更多」；否则访问会创建 `moreNavigationController`。
        guard !control.cylIsPlusControl(), (viewControllers?.count ?? 0) > (tabBar.items?.count ?? 0),
              cylMoreViewController != nil else { return false }
        return control.cyl_tabBarChildViewControllerIndex == (tabBar.items?.count ?? 0) - 1
    }

    /// [EN] Whether a tab of "More" can be chosen (docs/More-Sheet.md, "A disabled tab"), by the rule of a swipe:
    ///      `UITabBarItem.isEnabled`; in FlatDesign the flat item's (`cyl_tabBarItem`), which the flat button's tap checks.
    /// [CN] 「更多」中的 Tab 是否可选（docs/More-Sheet.md「禁用的 Tab」），与滑动的规则相同：`UITabBarItem.isEnabled`；扁平样式下为扁平 item
    ///      （`cyl_tabBarItem`），扁平按钮的点击检查的正是它。
    func cylTabCanBeChosen(_ tab: UIViewController) -> Bool {
        let flatItem = cylIsFlatDesignStyleTabBar() ? CYLFlatDesignLookup.tabBarItem(of: tab) : nil
        return Self.cylCanBeChosen(flatItem: flatItem, tabBarItem: tab.tabBarItem)
    }

    /// [EN] The flat item's `enabled` (getter `isEnabled`); its class is in the subspec, so it is read by key, without
    ///      raising. Without a flat item, or when it cannot answer, the `UITabBarItem` decides.
    /// [CN] 扁平 item 的 `enabled`（getter 为 `isEnabled`）；其类位于子库，故按 key 读取且不抛异常。没有扁平 item 或它无法回答时，
    ///      由 `UITabBarItem` 决定。
    static func cylCanBeChosen(flatItem: NSObject?, tabBarItem: UITabBarItem) -> Bool {
        flatItem?.cylValue(forKey: "enabled") as? Bool ?? tabBarItem.isEnabled
    }

    /// [EN] Selects a folded tab with the same checks and reports as a tab on the bar. False when refused.
    /// [CN] 以与栏上 Tab 相同的检查与上报选中一个折叠的 Tab。被拒绝时返回 false。
    @discardableResult
    func cylSelectFoldedTab(_ tab: UIViewController) -> Bool {
        // [EN] A disabled tab is refused before anything runs or is asked. [CN] 禁用的 Tab 最先拒绝：不执行、不询问任何对象。
        guard cylTabCanBeChosen(tab) else { return false }
        // [EN] Login and custom actions first: an app delegate answers `shouldSelect` without them.
        // [CN] 先做登录与自定义操作检查：App 代理回答 `shouldSelect` 时不包含它们。
        if cyl_interceptLoginIfNeeded(for: tab) || cyl_performCustomTabActionIfNeeded(for: tab) {
            return false
        }
        guard cylDelegate?.tabBarController?(self, shouldSelect: tab) ?? tabBarController(self, shouldSelect: tab) else { return false }
        cylMoreSheetState.suppressesControlReport = true
        selectedViewController = tab
        cylMoreSheetState.suppressesControlReport = false
        cylDelegate?.tabBarController?(self, didSelect: tab)
        return true
    }

    /**
     * [EN] The folded tabs as the tab card above the "More" button. Opening it selects nothing; while it is open "More" looks
     *      selected too. `onChoose` runs after a row's tab is selected.
     * [CN] 在「更多」按钮上方以 Tab 卡片列出折叠的 Tab。打开它不选中任何项；打开期间「更多」同时呈选中样式。`onChoose` 在行对应的 Tab
     *      选中后执行。
     */
    func cylPresentMoreCard(onChoose: ((UIViewController) -> Void)? = nil) {
        guard let more = cylLibraryMore, let window = view.window else { return }
        let items = more.tabs.map { tab -> CYLTabCardItem in
            let item = CYLTabCardItem(identifier: tab.cyl_tabBarItemIdentifier ?? "",
                                      title: tab.tabBarItem.title ?? tab.cyl_tabBarItemIdentifier ?? "",
                                      image: tab.tabBarItem.image) { [weak self, weak tab] _ in
                guard let self, let tab, self.cylSelectFoldedTab(tab) else { return }
                onChoose?(tab)
            }
            item.showsUnreadDot = tab.cylHasRememberedBadge
            item.isEnabled = cylTabCanBeChosen(tab)
            item.isCurrent = selectedViewController === tab
            return item
        }
        // [EN] The "More" button, else the trailing item's share of the bar. [CN] 「更多」按钮，否则取栏上末项所占区域。
        let anchor: CGRect
        if let button = more.cyl_tabButton, button.window === window {
            anchor = button.convert(button.bounds, to: window)
        } else {
            let visibleBar: UIView = cyl_tabBar ?? tabBar
            let bar = visibleBar.convert(visibleBar.bounds, to: window)
            let width = bar.width / CGFloat(max(tabBar.items?.count ?? 1, 1))
            let leading = tabBar.effectiveUserInterfaceLayoutDirection == .rightToLeft
            anchor = CGRect(x: leading ? bar.minX : bar.maxX - width, y: bar.minY, width: width, height: bar.height)
        }
        let shown = cylPresentTabCard(items, anchor: anchor, source: more.cyl_tabButton) { [weak self] in
            self?.cylSetMoreLooksSelected(false)
        }
        if shown {
            cylSetMoreLooksSelected(true)
            // [EN] The classic bar replaces the button for the new look: the card holds the live one.
            // [CN] 经典 TabBar 会为新样式替换按钮：卡片持有当前的按钮。
            cylPresentedTabCard?.liveSource = { [weak self] in
                self?.tabBar.layoutIfNeeded()
                return self?.cylLibraryMore?.cyl_tabButton
            }
            cylPresentedTabCard?.refreshSource()
        }
    }

    /// [EN] "More" drawn as selected while its card is open; the current tab keeps its look.
    /// [CN] 卡片打开期间「更多」绘制为选中样式；当前 Tab 保持原样。
    private func cylSetMoreLooksSelected(_ selected: Bool) {
        guard let more = cylLibraryMore else { return }
        if tabBarStyleType == .flatDesign {
            more.cyl_tabButton?.isSelected = selected || selectedViewController.map { more.folds($0) } == true
            return
        }
        let image = UIImage(systemName: "ellipsis")
        more.tabBarItem.image = selected ? image?.withTintColor(tabBar.tintColor, renderingMode: .alwaysOriginal) : image
        more.tabBarItem.setTitleTextAttributes(selected ? [.foregroundColor: tabBar.tintColor as Any] : nil, for: .normal)
    }
}

// MARK: - [EN] The badge of folded tabs [CN] 折叠 Tab 的角标

/// [EN] Associated object keys (the addresses are the keys). [CN] 关联对象的 key（使用地址）。
private enum CYLFoldedBadgeKeys {
    static var hasBadge: UInt8 = 0
    static var moreShowsDot: UInt8 = 0
    static var libraryMore: UInt8 = 0
    static var moreTapDelegate: UInt8 = 0
}

extension UIViewController {

    /// [EN] A tab folded into "More" has no button to hold its badge: remember that one was set, and lay the tab bar out so
    ///      "More" follows. `text` is the badge's value, "" a dot, nil no badge.
    /// [CN] 收入「更多」的 Tab 没有承载角标的按钮：记录是否设置过角标，并重新布局 TabBar 使「更多」同步。
    func cylRememberBadge(_ text: String?) {
        objc_setAssociatedObject(self, &CYLFoldedBadgeKeys.hasBadge, text, .OBJC_ASSOCIATION_COPY_NONATOMIC)
        // [EN] A folded tab never shown has no parent, so ask by ownership; without the library "More" there is nothing to lay out.
        // [CN] 从未显示过的折叠 Tab 没有父控制器，因此按归属查找；没有库「更多」时无需重新布局。
        let parent = tabBarController as? CYLTabBarController ?? navigationController?.tabBarController as? CYLTabBarController
        guard let controller = parent ?? cylTabBarController, controller.cylLibraryMore != nil else { return }
        controller.cylSetNeedsUpdateFoldedTabsBadge()
    }

    /// [EN] The remembered badge value of this tab or of a page of its navigation stack; nil or "" when only a dot is known.
    /// [CN] 该 Tab（或其导航栈中的页面）记录的角标值；只知道是圆点时为 nil 或 ""。
    var cylRememberedBadgeText: String? {
        let pages = [self] + ((self as? UINavigationController)?.viewControllers ?? [])
        return pages.lazy.compactMap { objc_getAssociatedObject($0, &CYLFoldedBadgeKeys.hasBadge) as? String }
            .first { !$0.isEmpty }
    }

    /// [EN] Whether this tab (or a page of its navigation stack) has a badge. [CN] 该 Tab（或其导航栈中的页面）是否有角标。
    var cylHasRememberedBadge: Bool {
        let pages = [self] + ((self as? UINavigationController)?.viewControllers ?? [])
        return pages.contains {
            objc_getAssociatedObject($0, &CYLFoldedBadgeKeys.hasBadge) != nil || $0.tabBarItem.badgeValue != nil
        }
    }
}

extension CYLTabBarController {

    /// [EN] Lays the tab bar out again, which updates the dot on "More". [CN] 重新布局 TabBar，从而更新「更多」上的红点。
    func cylSetNeedsUpdateFoldedTabsBadge() {
        cyl_tabBar?.setNeedsLayout()
    }

    /**
     [EN] A red dot on the "More" made by symmetric folding while any folded tab has a badge. `button` is the bar's last tab
          button; a dot the app put there itself is never cleared, and other "More" items are not changed.
     [CN] 只要折叠的 Tab 中有角标，就在对称折叠产生的「更多」上显示红点。`button` 为栏上最后一个 Tab 按钮；不清除 App 自己设置的红点，
          其他「更多」项不做改动。
     */
    func cylUpdateFoldedTabsBadge(onMoreButton button: UIControl?) {
        guard let button else { return }
        let showsOurDot = objc_getAssociatedObject(button, &CYLFoldedBadgeKeys.moreShowsDot) != nil
        var wantsDot = false
        let tabs = cylViewControllersByRemovingPlusSlot(viewControllers)
        // [EN] An installed library "More" stays through a size class change, and so does its dot.
        // [CN] 已安装的库「更多」在尺寸类别变化后仍在，圆点也保留。
        if cylIsScrollModeActive {
            // [EN] Every tab shows its own badge. [CN] 每个 Tab 显示自己的角标。
            wantsDot = false
        } else if let more = cylLibraryMore {
            wantsDot = more.tabs.contains { $0.cylHasRememberedBadge }
        } else if cylSymmetricPlusLayout(forTabCount: tabs.count)?.hasMore == true {
            let systemItems = tabBar.items ?? []
            if cylMoreViewController != nil {
                wantsDot = (viewControllers ?? []).dropFirst(max(systemItems.count - 1, 0))
                    .contains { !cylIsPlusSlotViewController($0) && $0.cylHasRememberedBadge }
            }
        }
        guard wantsDot != showsOurDot else { return }
        if wantsDot {
            guard !button.cyl_isShowBadge() else { return }
            button.cyl_showBadge()
        } else {
            button.cyl_clearBadge()
        }
        objc_setAssociatedObject(button, &CYLFoldedBadgeKeys.moreShowsDot, wantsDot ? NSNumber(value: true) : nil,
                                 .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

// MARK: - [EN] The library "More" [CN] 库的「更多」

/**
 [EN] The "More" of every folding count: UIKit gets the visible tabs, the slot and this controller; the tab bar controller keeps
      every tab in `viewControllers`. A tap presents the More sheet. The list of folded tabs is shown only when the app's own delegate
      let UIKit select "More"; then tapping "More" again goes back to the list.
 [CN] 任意折叠数量下的「更多」：UIKit 拿到可见 Tab、slot 与本控制器；TabBarController 的 `viewControllers` 仍保留全部 Tab。点击弹出「更多」面板。仅当 App 自己的代理让 UIKit 选中了「更多」时才显示折叠 Tab 的列表；此时再次点击「更多」回到列表。
 */
final class CYLLibraryMoreViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private(set) var tabs: [UIViewController]
    private weak var owner: CYLTabBarController?
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private(set) var shownTab: UIViewController?
    private var badgeObservations: [NSKeyValueObservation] = []
    /// [EN] The sheet was already offered for this selection of "More". [CN] 本次选中「更多」已经弹出过面板。
    private var didOfferSheet = false
    /// [EN] After `viewWillAppear`, until it ends or is left. [CN] `viewWillAppear` 之后，直到显示完成或开始离开。
    private var isAppearing = false
    /// [EN] The page whose appearance `show` began itself. [CN] 由 `show` 自己开始显示过渡的页面。
    private weak var pageBegunByShow: UIViewController?

    init(foldedTabs: [UIViewController], owner: CYLTabBarController) {
        tabs = foldedTabs
        self.owner = owner
        super.init(nibName: nil, bundle: nil)
        observeBadges()
        tabBarItem = UITabBarItem(title: cylLocalizedString("更多"), image: UIImage(systemName: "ellipsis"), tag: 0)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("CYLLibraryMoreViewController is created in code only")
    }

    /// [EN] The folded tabs of a new order. [CN] 新顺序下的折叠 Tab。
    func replaceTabs(_ foldedTabs: [UIViewController]) {
        tabs = foldedTabs
        observeBadges()
        if isViewLoaded { tableView.reloadData() }
    }

    /// [EN] A folded tab has no button to observe: watch its items' `badgeValue`, removal included, for the dot on "More".
    /// [CN] 折叠 Tab 没有可观察的按钮：观察其 item 的 `badgeValue`（包括移除），用于更新「更多」上的圆点。
    private func observeBadges() {
        badgeObservations = tabs.flatMap { tab in
            [tab] + ((tab as? UINavigationController)?.viewControllers ?? [])
        }.map { page in
            page.tabBarItem.observe(\.badgeValue, options: [.old, .new]) { [weak self, weak page] _, change in
                if (change.oldValue ?? nil) != nil && (change.newValue ?? nil) == nil {
                    page?.cylRememberBadge(nil)
                } else {
                    self?.owner?.cylSetNeedsUpdateFoldedTabsBadge()
                }
            }
        }
    }

    /// [EN] Whether `viewController` is one of the folded tabs. [CN] `viewController` 是否为折叠的 Tab。
    func folds(_ viewController: UIViewController) -> Bool {
        tabs.contains { $0 === viewController }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        showsList(true)
        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        view.addSubview(tableView)
        if let shownTab { embed(shownTab) }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        isAppearing = true
        tableView.reloadData()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isAppearing = false
        // [EN] An app's own delegate let UIKit select "More": present the sheet over the list, after this appearance.
        // [CN] App 自己的代理让 UIKit 选中了「更多」：在本次显示完成后于列表之上弹出面板。
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.didOfferSheet, self.shownTab == nil, let owner = self.owner,
                  owner.selectedViewController === self else { return }
            self.didOfferSheet = true
            owner.cylPresentMoreSheet()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isAppearing = false
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // [EN] A cancelled appearance may end here, with no `viewDidAppear` or `viewWillDisappear` before it.
        // [CN] 被取消的显示过渡可能直接在此结束，之前没有 `viewDidAppear` 或 `viewWillDisappear`。
        isAppearing = false
        // [EN] Only leaving "More" allows the next offer: a push inside its navigation stack also ends this appearance.
        // [CN] 只有离开「更多」才允许下次弹出：其导航栈内的 push 也会结束本次显示。
        DispatchQueue.main.async { [weak self] in
            guard let self, let selected = self.owner?.selectedViewController,
                  selected !== self, selected !== self.navigationController else { return }
            self.didOfferSheet = false
        }
    }

    /// [EN] Shows a folded tab's page over the list. [CN] 在列表之上显示某个折叠 Tab 的页面。
    func show(_ tab: UIViewController) {
        guard folds(tab), shownTab !== tab else { return }
        showList()
        shownTab = tab
        addChild(tab)
        if isViewLoaded { embed(tab) }
        // [EN] A child added while "More" is appearing gets no `viewWillAppear` from UIKit, which still ends its transition.
        // [CN] 「更多」正在显示时添加的子控制器收不到 UIKit 的 `viewWillAppear`，但 UIKit 仍会结束其过渡。
        if isAppearing {
            tab.beginAppearanceTransition(true, animated: false)
            pageBegunByShow = tab
        }
    }

    /// [EN] Removes the shown page. [CN] 移除正在显示的页面。
    func showList() {
        guard let tab = shownTab else { return }
        shownTab = nil
        // [EN] UIKit ends a transition begun by `show` only while the page is still a child: removed before that, end it here.
        // [CN] `show` 开始的过渡只有页面仍是子控制器时 UIKit 才会结束：在此之前移除时，在这里结束。
        let isLeftAppearing = isAppearing && pageBegunByShow === tab
        pageBegunByShow = nil
        if isLeftAppearing { tab.beginAppearanceTransition(false, animated: false) }
        tab.willMove(toParent: nil)
        tab.viewIfLoaded?.removeFromSuperview()
        tab.removeFromParent()
        if isLeftAppearing { tab.endAppearanceTransition() }
        if isViewLoaded {
            showsList(true)
            tableView.reloadData()
        }
    }

    /// [EN] The list and its background only while no page is shown: a transparent page (the host views') shows none of them.
    /// [CN] 仅在没有页面时显示列表及其背景：透明页面（宿主视图）下不会透出它们。
    private func showsList(_ shows: Bool) {
        tableView.isHidden = !shows
        view.backgroundColor = shows ? .systemGroupedBackground : .clear
    }

    private func embed(_ tab: UIViewController) {
        showsList(false)
        tab.view.frame = view.bounds
        tab.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(tab.view)
        tab.didMove(toParent: self)
        UIAccessibility.post(notification: .screenChanged, argument: tab.view)
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        tabs.count
    }

    func tableView(_: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let tab = tabs[indexPath.row]
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
        var content = UIListContentConfiguration.valueCell()
        content.text = tab.tabBarItem.title ?? tab.cyl_tabBarItemIdentifier
        content.image = tab.tabBarItem.image
        // [EN] The row carries the tab's badge: its value, or a dot. [CN] 行上显示该 Tab 的角标：数值或圆点。
        content.secondaryText = tab.tabBarItem.badgeValue ?? (tab.cylHasRememberedBadge ? "●" : nil)
        content.secondaryTextProperties.color = .systemRed
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        if owner?.cylTabCanBeChosen(tab) == false {
            // [EN] Dimmed like the card's row. [CN] 与卡片的行一样变暗。
            cell.contentView.alpha = 0.4
            cell.selectionStyle = .none
            cell.accessibilityTraits.insert(.notEnabled)
        }
        if let badge = tab.tabBarItem.badgeValue ?? (tab.cylHasRememberedBadge ? "" : nil) {
            cell.accessibilityValue = cylBadgeAccessibilityDescriptionEntryPoint(badge as NSString) as String?
        }
        return cell
    }

    func tableView(_: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        owner?.cylTabCanBeChosen(tabs[indexPath.row]) == false ? nil : indexPath
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        owner?.cylSelectFoldedTab(tabs[indexPath.row])
    }
}

extension CYLTabBarController {

    /// [EN] The installed library "More", or nil. [CN] 已安装的库「更多」，没有时为 nil。
    var cylLibraryMore: CYLLibraryMoreViewController? {
        objc_getAssociatedObject(self, &CYLFoldedBadgeKeys.libraryMore) as? CYLLibraryMoreViewController
    }

    /// [EN] The "More" on the bar: the library's, else UIKit's when the bar shows it. [CN] 栏上的「更多」：库的，否则为栏上显示的 UIKit「更多」。
    var cylMoreViewController: UIViewController? {
        if let more = cylLibraryMore { return more }
        return (tabBar.items ?? []).contains(moreNavigationController.tabBarItem) ? moreNavigationController : nil
    }

    /// [EN] Installs the library "More" whenever symmetric folding applies: UIKit's "More" is never shown then.
    /// [CN] 只要对称布局需要折叠就安装库的「更多」：此时不显示 UIKit 的「更多」。
    func cylInstallLibraryMoreIfNeeded(keeping selected: UIViewController? = nil) {
        guard cylLibraryMore == nil else { return }
        let all = viewControllers ?? []
        let appTabs = cylViewControllersByRemovingPlusSlot(all)
        let folded: [UIViewController]
        if cylIsScrollModeActive {
            // [EN] The library "More" only holds the pages UIKit cannot: from the fifth on. It has no button in the bar.
            // [CN] 库「更多」在此只承载 UIKit 放不下的页面（第五个起），栏中没有它的按钮。
            guard all.count > CYLPlusSymmetry.maximumSystemItemCount else { return }
            folded = Array(all.dropFirst(CYLPlusSymmetry.maximumSystemItemCount - 1))
        } else {
            guard let layout = cylSymmetricPlusLayout(forTabCount: appTabs.count), layout.hasMore else { return }
            folded = layout.more.map { appTabs[$0] }
        }
        let more = CYLLibraryMoreViewController(foldedTabs: folded, owner: self)
        let shownByUIKit = all.filter { !more.folds($0) } + [more]
        for tab in all where tab.parent === self {
            tab.willMove(toParent: nil)
            tab.removeFromParent()
        }
        objc_setAssociatedObject(self, &CYLFoldedBadgeKeys.libraryMore, more, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        // [EN] A selected page that moves under "More": UIKit gets "More" alone first, else it selects the first tab for a
        //      moment and that page is told it appears. [CN] 选中页面位于「更多」中时先只交给 UIKit「更多」，否则它会先选中第一个
        //      Tab，使该页面收到出现回调。
        if let selected, more.folds(selected) {
            cylHandToUIKit([more])
        }
        // [EN] As the handover above five tabs: `viewControllers` answers UIKit's list meanwhile.
        // [CN] 与超过五个 Tab 时的移交相同：期间 `viewControllers` 返回 UIKit 的列表。
        cylHandToUIKit(shownByUIKit)
        cylTabSetupStorage.cylSetViewControllersStorage(all)
        // [EN] Without an app delegate UIKit asks nobody before selecting "More". [CN] 没有 App 代理时，UIKit 选中「更多」前不会询问任何对象。
        if (self as UITabBarController).delegate == nil {
            let tapDelegate = CYLLibraryMoreTapDelegate()
            objc_setAssociatedObject(self, &CYLFoldedBadgeKeys.moreTapDelegate, tapDelegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            super.delegate = tapDelegate
        }
        if selectedViewController == nil, let first = shownByUIKit.first(where: { !cylIsPlusSlotViewController($0) }) {
            super.selectedViewController = first
            cylPrivate.cylSetSelectedViewControllerStorage(first)
        }
    }

    /// [EN] Before a new set of tabs. [CN] 在设置新的一组 Tab 之前。
    func cylRemoveLibraryMore() {
        guard let more = cylLibraryMore else { return }
        more.showList()
        if let tapDelegate = objc_getAssociatedObject(self, &CYLFoldedBadgeKeys.moreTapDelegate) as? CYLLibraryMoreTapDelegate {
            if (self as UITabBarController).delegate === tapDelegate {
                super.delegate = nil
            }
            objc_setAssociatedObject(self, &CYLFoldedBadgeKeys.moreTapDelegate, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        objc_setAssociatedObject(self, &CYLFoldedBadgeKeys.libraryMore, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        cylHandToUIKit(nil)
    }

    /// [EN] What UIKit selects and what CYL stores when `viewController` is selected. [CN] 选中 `viewController` 时 UIKit 选中的与 CYL 记录的控制器。
    func cylRouteSelectionThroughLibraryMore(_ viewController: UIViewController) -> (shownByUIKit: UIViewController, stored: UIViewController) {
        guard let more = cylLibraryMore else { return (viewController, viewController) }
        if viewController === more {
            // [EN] "More" tapped again while one of its tabs is on screen: back to the list.
            // [CN] 「更多」中的 Tab 正在屏幕上时再次点击「更多」：回到列表。
            if let shown = more.shownTab, selectedViewController === shown {
                more.showList()
                return (more, more)
            }
            return (more, more.shownTab ?? more)
        }
        if more.folds(viewController) {
            more.show(viewController)
            return (more, viewController)
        }
        return (viewController, viewController)
    }

    /// [EN] `selectedIndex` of a tab inside the library "More": UIKit's own index is that of "More". nil otherwise.
    /// [CN] 库「更多」中 Tab 的 `selectedIndex`：UIKit 自己的下标是「更多」的。其他情况为 nil。
    func cylSelectedIndexInLibraryMore() -> Int? {
        guard let more = cylLibraryMore, let selected = selectedViewController else { return nil }
        // [EN] The list itself is no tab, as with UIKit's "More". [CN] 列表本身不是 Tab，与 UIKit 的「更多」相同。
        if selected === more { return NSNotFound }
        guard more.folds(selected) else { return nil }
        return (viewControllers ?? []).firstIndex { $0 === selected }
    }
}
