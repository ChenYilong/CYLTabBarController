//
//  CYLTabBarController+CYLTabSetup.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif
/// [EN] Private: the reason of a left-out tab; the same key as in CYLTabBarController.m and the configuration.
/// [CN] 私有：被排除的 Tab 的原因；与 CYLTabBarController.m 及配置中的键相同。
private let cylTabBarItemExclusionReasonKey = "_CYLTabBarItemExclusionReason"
/// [EN] Private: marks a tab left out by its platforms or minimum version; the same key as in CYLTabBarController.m.
/// [CN] 私有：标记因平台或最低版本被排除的 Tab；与 CYLTabBarController.m 中的键相同。
private let cylTabBarItemExcludedKey = "_CYLTabBarItemExcluded"

/**
 [EN] Block 1 of the sections handed over by Mac-CYLTabBarController文件夹 (docs/Swift-Migration.md, step 126): setting the tabs up.
      `-setViewControllers:` and `-addChildViewController:` stay one-line overrides in CYLTabBarController.m that call
      `-cyl_setViewControllers:` / `-cyl_overrideAddChildViewController:` here (a Swift extension of an Objective-C class
      cannot override them); the ivars go through small storage setters next to them. The public methods
      (`-replaceViewControllerAtIndex:…`, `-tabBarItemAttributesAtIndex:`, `-reloadTabBarItemsWithAttributes:`,
      `-hasPlusChildViewController`, `-setTintColor:`) are declared in `CYLTabBarController (CYLTabSetup)`. Internal members
      with the Objective-C selectors. The FlatDesign part of `-setViewControllers:` is in
      CYLFlatDesignTabBar-ObjectiveC/Swift/CYLTabBarController+CYLFlatDesignTabSetup.swift, reached through `CYLFlatDesignTabSetup`.
 [CN] 另一会话移交的第 1 块（第 126 步）：设置 Tab。`-setViewControllers:` 与 `-addChildViewController:` 在 CYLTabBarController.m 中保留为
      一行的重写，调用这里的方法（Objective-C 类的 Swift 扩展无法重写它们）；实例变量通过旁边的存储 setter 写入。公开方法声明于
      `CYLTabBarController (CYLTabSetup)`。以 Objective-C selector 实现的内部成员。`-setViewControllers:` 的扁平样式部分位于扁平样式子库，
      通过 `CYLFlatDesignTabSetup` 调用。
 */
@objc protocol CYLFlatDesignTabSetup {
    /// [EN] Returns false when the FlatDesign tab bar is not in place (nothing else is set up). [CN] 扁平样式 TabBar 不存在时返回 false。
    @objc(cyl_flatDesignSetViewControllers:) optional func cylFlatDesignSetViewControllers(_ viewControllers: [UIViewController]) -> Bool
}

/// [EN] Storage setters and the classic tab item setup implemented in CYLTabBarController.m. [CN] 实现于 CYLTabBarController.m 的存储 setter 等。
@objc protocol CYLTabSetupStorage {
    @objc(cyl_setViewControllersStorage:) func cylSetViewControllersStorage(_ viewControllers: [UIViewController]?)
    @objc(cyl_setStoredTabBar:) func cylSetStoredTabBar(_ tabBar: UIView?)
    @objc(setPagesByPageIdentifier:) func cylSetPagesByPageIdentifierState(_ pagesByPageIdentifier: NSMutableDictionary?)
    @objc(setNeedsReloadItems:) func cylSetNeedsReloadItems(_ needsReloadItems: Bool)
    @objc(setCylDidRefreshSystemTabBarVisibility:) func cylSetDidRefreshSystemTabBarVisibility(_ value: Bool)
    // swiftlint:disable:next line_length
    @objc(addOneChildViewController:WithTitle:normalImageInfo:selectedImageInfo:titlePositionAdjustment:imagePositionAdjustment:imageInsets:lottieURL:lottieSizeValue:)
    func cylAddOneChildViewController(_ viewController: UIViewController, withTitle title: String?, normalImageInfo: Any?, selectedImageInfo: Any?,
                                      titlePositionAdjustment: UIOffset, imagePositionAdjustment: UIOffset, imageInsets: UIEdgeInsets,
                                      lottieURL: URL?, lottieSizeValue: NSValue?)
}

extension CYLTabBarController {

    var cylTabSetupStorage: CYLTabSetupStorage {
        unsafeBitCast(self as AnyObject, to: CYLTabSetupStorage.self)
    }

    private var cylFlatDesignTabSetup: CYLFlatDesignTabSetup {
        unsafeBitCast(self as AnyObject, to: CYLFlatDesignTabSetup.self)
    }

    // MARK: - Public (CYLTabBarController (CYLTabSetup))

    /// [EN] The tab bar's tint color; no effect with FlatDesign. [CN] TabBar 的 tintColor；扁平样式下无效。
    @objc(setTintColor:)
    open func setTintColor(_ tintColor: UIColor) {
        guard tabBarStyleType != .flatDesign else { return }
        cyl_tabBar?.tintColor = tintColor
    }

    /// [EN] Whether the plus button has a child view controller in this controller (bound by `context`, see `-hasPlusButton`).
    /// [CN] PlusButton 在本控制器中是否有子控制器（通过 `context` 绑定，见 `-hasPlusButton`）。
    @objc(hasPlusChildViewController)
    open func hasPlusChildViewController() -> Bool {
        cylPrivate.cylContextPlusChildViewController() != nil
    }

    /**
     [EN] Index into `tabBarItemsAttributes` of the tab at `index` in `viewControllers`. FIX: placeholder count mismatch —
          guarded by the data: with a slot entry the attributes match `viewControllers` one to one; without one, tabs after
          the slot (placeholder or plus child) are one entry earlier.
     [CN] `viewControllers` 中第 `index` 个 Tab 在 `tabBarItemsAttributes` 中的索引。FIX：按数据判断：有 slot 项时一一对应；没有时，slot
          之后的 Tab 对应的属性前移一项。
     */
    @objc(cyl_tabBarItemsAttributesIndexOfViewControllerAtIndex:)
    func cylTabBarItemsAttributesIndexOfViewController(at index: UInt) -> UInt {
        if cylTabBarItemsAttributesIncludePlusSlot() {
            return index
        }
        let slotIndex = cylPlusSlotIndexInViewControllers()
        return (slotIndex != NSNotFound && slotIndex < Int(index)) ? index - 1 : index
    }

    /// [EN] The attributes of the tab at `index`; nil for the plus button's tab or when there is none.
    /// [CN] 第 `index` 个 Tab 的属性；PlusButton 的 Tab 或没有对应项时为 nil。
    @objc(tabBarItemAttributesAtIndex:)
    open func tabBarItemAttributes(at index: UInt) -> [String : Any]? {
        let tabs = viewControllers ?? []
        guard Int(index) < tabs.count else { return nil }
        let viewController = tabs[Int(index)]
        if viewController.cyl_isPlaceholder || viewController === cylPrivate.cylContextPlusChildViewController() {
            return nil
        }
        let attributesIndex = Int(cylTabBarItemsAttributesIndexOfViewController(at: index))
        let attributes = tabBarItemsAttributes
        return attributesIndex < attributes.count ? attributes[attributesIndex] as? [String: Any] : nil
    }

    /// [EN] As a new set of tabs: the tab buttons, Lottie views, covers and badges are set up again.
    /// [CN] 与重新设置一组 Tab 相同：Tab 按钮、Lottie 视图、封面与角标重新设置。
    func cylResetTabBarItemContent() {
        cylRearmViewDidLayoutSubviewsBlockInvokeOnce()
        cylResetTabBarItemAnimations()
    }

    /// [EN] New tabs get their animation views again. [CN] 新 Tab 重新创建动画视图。
    private func cylResetTabBarItemAnimations() {
        cylPrivate.cylSetTabBarItemAnimationViewAdded(false)
        cylPrivate.cylTabBarItemAnimationURLs().removeAllObjects()
        cylPrivate.cylTabBarItemAnimationSizes().removeAllObjects()
    }

    /**
     [EN] Reloads the tabs with new attributes (view controllers are set again). Created from page IDs: the new tabs get their
          pages from the same sources (docs/Tab-Page-Registry.md).
     [CN] 使用新的属性重新加载 Tab（重新设置 viewControllers）。由页面 ID 创建时，新的 Tab 从同样的来源获得页面。
     */
    @objc(reloadTabBarItemsWithAttributes:)
    open func reloadTabBarItems(withAttributes attributes: [[AnyHashable : Any]]) {
        guard tabBarStyleType != .flatDesign else { return }
        guard !cylIgnoresChangeDuringHandOver("A reload of the tabs was asked for") else { return }
        // [EN] A reordered bar reloads from the app's own order. [CN] 栏已重排时按 App 自身顺序重新加载。
        let isReordered = cylExistingMoreSheetState?.writtenAttributes != nil
        var newAttributes = cylAttributesInAppOrder(attributes)
        var resolvedPages: [UIViewController]?
        // [EN] Created empty, never given a page ID, and no new tab names one: the tabs are the app's own, as from code.
        // [CN] 创建时为空、从未用过页面 ID，且新的 Tab 也没有页面 ID：这些 Tab 属于 App 自己，按代码创建处理。
        if cylPrivate.cylPagesFromPageIdentifiersState() && (cylHadPageFromIdentifier || cylNamesAPage(attributes)) {
            let keptTabs = NSMutableArray()
            resolvedPages = cylPagesOfReloadedTabs(newAttributes, keptTabs: keptTabs)
            newAttributes = keptTabs.compactMap { $0 as? [AnyHashable: Any] }
        }
        cylPrivate.cylReplaceTabBarItemsAttributesStorage(newAttributes)
        cylResetTabBarItemContent()
        var index = selectedIndex
        let current = viewControllers ?? []
        // FIX: issue #618 — `selectedIndex` is not always a valid index (NSNotFound, or an extra tab UIKit created).
        var selected: UIViewController? = (index >= 0 && index < current.count) ? current[index] : nil
        var tabs = resolvedPages ?? (isReordered ? cylMoreSheetState.appTabs : current)
        // [EN] Before the tabs change: the selected tab's app position. [CN] 在 Tab 变化之前记录选中 Tab 的 App 位置。
        let appIndex = cylSymmetricAppIndex(ofViewControllerAt: index)
        let selectedBefore = selected
        if resolvedPages != nil, let page = selected, page !== cylPrivate.cylContextPlusChildViewController(),
           !tabs.contains(where: { $0 === page }) {
            // [EN] The selected tab is gone: select the first one. [CN] 选中的 Tab 已不存在：选中第一个。
            selected = nil
            index = 0
            // [EN] A kept first tab is selected before the assignment, so UIKit does not show another page in between.
            // [CN] 第一个 Tab 是保留页面时，赋值前先选中它，避免 UIKit 中途显示其他页面。
            if let first = tabs.first, current.contains(first), cylLibraryMore?.folds(first) != true {
                cylSelectInUIKitWithoutReport(first)
            }
        }
        if resolvedPages == nil, let plusChild = cylPrivate.cylContextPlusChildViewController(),
           let plusChildIndex = tabs.firstIndex(of: plusChild) {
            // FIX: issue #515 — remove the plus child view controller itself, wherever it is. [CN] 直接移除 PlusButton 子控制器本身。
            tabs.remove(at: plusChildIndex)
        }
        viewControllers = tabs
        cylAdoptPendingPages()
        if let appIndex {
            // [EN] The same app position (the first tab when the selected one is gone), wherever the slot is now.
            // [CN] 相同的 App 位置（选中的 Tab 已不存在时为第一个），无论 slot 现在在哪里。
            let raw = cyl_selectedIndex(forIndexIgnoringPlusButton: UInt(selected == nil ? 0 : appIndex))
            if raw != UInt(NSNotFound) { index = Int(raw) }
        }
        // [EN] The selected page may have moved: it is selected where it is now. [CN] 选中页面可能已移动：按其现在的位置选中。
        if let selected, let newIndex = (viewControllers ?? []).firstIndex(of: selected) {
            index = newIndex
        }
        // FIX: issue #433
        cylSetNeedsUpdateTabBarItemSelectedTitles(self)
        view.setNeedsLayout()
        if resolvedPages == nil || (index >= 0 && index < (viewControllers?.count ?? 0)) {
            selectedIndex = cylIndexAvoidingPlusSlot(index, selectedBefore: selectedBefore)
        }
    }

    /**
     FIX: issue #481
     [EN] Replaces the view controller of the tab at `index` (see the header). NO when there is no such tab, it is the plus
          button's, `viewController` is already one of the tabs, or UIKit is taking an earlier assignment (called from a
          page's `viewDidLoad` or `viewWillAppear`).
     [CN] 替换第 `index` 个 Tab 的视图控制器（见头文件）。没有该 Tab、是 PlusButton 的 Tab、`viewController` 已是某个 Tab，或 UIKit 正在
          接收上一次赋值（在页面的 `viewDidLoad` 或 `viewWillAppear` 中调用）时返回 NO。
     */
    @objc(replaceViewControllerAtIndex:withViewController:attributes:)
    @discardableResult
    open func replaceViewController(at index: UInt, with viewController: UIViewController, attributes: [String : Any]? = nil) -> Bool {
        guard !cylIgnoresChangeDuringHandOver("A view controller was replaced") else { return false }
        let current = viewControllers ?? []
        guard Int(index) < current.count, !current.contains(viewController) else { return false }
        let oldViewController = current[Int(index)]
        let plusChild = cylPrivate.cylContextPlusChildViewController()
        if oldViewController.cyl_isPlaceholder || oldViewController === plusChild {
            return false
        }
        let selectedViewController = self.selectedViewController
        // [EN] The shape the controller was created with: no entry for the plus button's tab, which `-setViewControllers:`
        //      inserts again. [CN] 与创建时相同的结构：不含 PlusButton 的 Tab，`-setViewControllers:` 会重新插入它。
        var tabs: [UIViewController] = []
        var tabAttributesList: [[AnyHashable: Any]] = []
        var originals: [UIViewController] = []
        for (tabIndex, tab) in current.enumerated() {
            if tab.cyl_isPlaceholder || tab === plusChild { continue }
            var tabViewController = tab
            var tabAttributes: [AnyHashable: Any] = tabBarItemAttributes(at: UInt(tabIndex)) ?? [:]
            if tabIndex == Int(index) {
                // [EN] The new tab's own entry; nil keeps the old one. [CN] 使用新 Tab 自己的属性；为 nil 时保留旧的。
                tabViewController = viewController
                tabAttributes = attributes.map { $0 as [AnyHashable: Any] } ?? tabAttributes
            }
            originals.append(tab)
            tabs.append(tabViewController)
            tabAttributesList.append(tabAttributes)
        }
        // [EN] A reordered bar: hand the setter the app's own order. [CN] 栏已重排时，按 App 自身顺序交给 setter。
        if let state = cylExistingMoreSheetState, state.writtenAttributes != nil {
            let positions = state.appTabs.compactMap { tab in originals.firstIndex { $0 === tab } }
            if positions.count == tabs.count {
                tabs = positions.map { tabs[$0] }
                tabAttributesList = positions.map { tabAttributesList[$0] }
            }
        }
        plusChild?.cyl_plusViewControllerEverAdded = false
        cylPrivate.cylReplaceTabBarItemsAttributesStorage(tabAttributesList)
        cylResetTabBarItemContent()
        // [EN] As a new set of tabs (#608). [CN] 与重新设置一组 Tab 相同（#608）。
        viewControllers = tabs
        // FIX: issue #433
        cylSetNeedsUpdateTabBarItemSelectedTitles(self)
        let viewControllerToSelect = selectedViewController === oldViewController ? viewController : selectedViewController
        if let viewControllerToSelect, let newIndex = (viewControllers ?? []).firstIndex(of: viewControllerToSelect) {
            // [EN] FlatDesign: go through another tab first so the page is shown again.
            // [CN] 扁平样式：先选中另一个 Tab，再选回来以重新显示。
            if tabBarStyleType == .flatDesign && selectedIndex == newIndex && (viewControllers?.count ?? 0) > 1 {
                super.selectedIndex = newIndex == 0 ? 1 : 0
            }
            selectedIndex = newIndex
        }
        view.setNeedsLayout()
        return true
    }

    // MARK: - Pages of reloaded tabs (docs/Tab-Page-Registry.md)

    /**
     [EN] The tabs that may get a page: placeholders for invalid tabs (B4) and tabs left out by their platforms or minimum
          version (B22) are reported in `skipped` instead. Also called by `-initWithConfiguration:`.
     [CN] 可以获得页面的 Tab：无效 Tab 的占位（B4）与因平台或最低版本被排除的 Tab（B22）记录到 `skipped` 中。`-initWithConfiguration:` 也调用。
     */
    @objc(cyl_resolvableTabs:skipped:)
    static func cylResolvableTabs(_ items: [Any], skipped: NSMutableArray) -> [[String: Any]] {
        var tabs: [[String: Any]] = []
        for item in items {
            guard let attributes = item as? [String: Any], !attributes.isEmpty else {
                skipped.add(CYLTabBarSkippedTab.skippedTab(with: .invalidTab, pageIdentifier: nil, attributes: nil,
                                                           detail: "a placeholder for a tab that is not a dictionary"))
                continue
            }
            if (attributes[cylTabBarItemExcludedKey] as? NSNumber)?.boolValue == true {
                skipped.add(CYLTabBarSkippedTab.skippedTab(with: .excluded, pageIdentifier: CYLTabBarPageRegistry.pageIdentifier(ofTab: attributes),
                                                           attributes: attributes, detail: attributes[cylTabBarItemExclusionReasonKey] as? String))
                continue
            }
            tabs.append(attributes)
        }
        return tabs
    }

    /// [EN] The pages by page ID, in tab order (one ID may have several pages). Also called by `-initWithConfiguration:`.
    /// [CN] 按页面 ID 分组的页面（按 Tab 顺序；一个 ID 可以有多个页面）。`-initWithConfiguration:` 也调用。
    @objc(cyl_pagesByPageIdentifierOfPages:tabs:)
    static func cylPagesByPageIdentifier(ofPages pages: [UIViewController], tabs: [[String: Any]]) -> NSMutableDictionary {
        let pagesByIdentifier = NSMutableDictionary()
        for (page, tab) in zip(pages, tabs) {
            guard let pageIdentifier = CYLTabBarPageRegistry.pageIdentifier(ofTab: tab) else { continue }
            let list = pagesByIdentifier[pageIdentifier] as? NSMutableArray ?? NSMutableArray()
            list.add(page)
            pagesByIdentifier[pageIdentifier] = list
        }
        return pagesByIdentifier
    }

    /**
     [EN] The pages of reloaded tabs on a controller created from page IDs: the attributes are normalized like a configuration,
          a tab reuses an existing page of its page ID when one is left (in tab order), the other tabs are resolved through
          the controller's sources, and `cyl_skippedTabs` is replaced.
     [CN] 由页面 ID 创建的控制器重新加载的 Tab 的页面：属性像配置一样规范化，页面 ID 还有剩余已有页面的 Tab 复用它（按 Tab 顺序），其余 Tab
          通过控制器的页面来源解析，`cyl_skippedTabs` 被替换。
     */
    @objc(cyl_pagesOfReloadedTabs:keptTabs:)
    func cylPagesOfReloadedTabs(_ tabBarItemsAttributes: [[AnyHashable: Any]], keptTabs: NSMutableArray) -> [UIViewController] {
        let normalized = CYLTabBarController.cyl_normalizedConfiguration([cylTabBarControllerTabBarItemsAttributes: tabBarItemsAttributes])
        let skipped = NSMutableArray()
        // [EN] Dictionary objects, not Swift copies: a resolved tab is matched by identity, as the provider keeps it.
        // [CN] 使用字典对象而不是 Swift 副本：已解析的 Tab 按对象身份匹配。
        let tabs = CYLTabBarController.cylResolvableTabs(normalized[cylTabBarControllerTabBarItemsAttributes] as? [Any] ?? [], skipped: skipped)
            .map { $0 as NSDictionary }
        var available: [String: [UIViewController]] = [:]
        for (pageIdentifier, pages) in cylPrivate.cylPagesByPageIdentifierState() ?? [:] {
            available[pageIdentifier] = pages.compactMap { $0 as? UIViewController }
        }
        // [EN] One entry per tab: the reused page, or nil for a tab to resolve. [CN] 每个 Tab 一项：复用的页面，或待解析时为 nil。
        var reusedPages: [UIViewController?] = []
        var tabsToResolve: [NSDictionary] = []
        for tab in tabs {
            if let pageIdentifier = CYLTabBarPageRegistry.pageIdentifier(ofTab: tab as? [String: Any] ?? [:]),
               let page = available[pageIdentifier]?.first {
                available[pageIdentifier]?.removeFirst()
                reusedPages.append(page)
            } else {
                reusedPages.append(nil)
                tabsToResolve.append(tab)
            }
        }
        let keptNewTabs = NSMutableArray()
        let newPages = CYLTabBarPageRegistry.pages(ofTabs: tabsToResolve, registry: cylPrivate.cylPageRegistryState(),
                                                   resolver: cylPrivate.cylPageResolverState(), lookupOrder: cylPrivate.cylPageLookupOrderState(),
                                                   keptTabs: keptNewTabs, skipped: skipped)
        var pages: [UIViewController] = []
        var keptTabList: [NSDictionary] = []
        var newIndex = 0
        for (index, tab) in tabs.enumerated() {
            if let reused = reusedPages[index] {
                pages.append(reused)
                keptTabList.append(tab)
            } else if newIndex < keptNewTabs.count, (keptNewTabs[newIndex] as AnyObject) === tab {
                let page = newPages[newIndex]
                newIndex += 1
                if reusedPages.contains(where: { $0 === page }) {
                    // [EN] A provider returned a page another tab keeps. [CN] 提供者返回了其他 Tab 继续使用的页面。
                    let attributes = tab as? [String: Any]
                    skipped.add(CYLTabBarSkippedTab.skippedTab(with: .providerFailed, pageIdentifier: CYLTabBarPageRegistry.pageIdentifier(ofTab: attributes ?? [:]),
                                                               attributes: attributes, detail: "the page is already the page of another tab"))
                    continue
                }
                pages.append(page)
                keptTabList.append(tab)
            }
        }
        keptTabs.addObjects(from: keptTabList)
        cylTabSetupStorage.cylSetPagesByPageIdentifierState(CYLTabBarController.cylPagesByPageIdentifier(ofPages: pages, tabs: keptTabList.map { $0 as? [String: Any] ?? [:] }))
        cylPrivate.cylSetSkippedTabsState(skipped.compactMap { $0 as? CYLTabBarSkippedTab })
        return pages
    }

    // MARK: - The system tab bar replaced by CYLTabBar

    /// [EN] Replaces the system tab bar with CYLTabBar (viewDidLoad); FlatDesign sets its tab bar in `-setViewControllers:`.
    /// [CN] 用 CYLTabBar 替换系统 TabBar（viewDidLoad 中）；扁平样式在 `-setViewControllers:` 中设置其 TabBar。
    @objc(setUpDefaultStyleTabBar)
    func cylSetUpDefaultStyleTabBar() {
        guard tabBarStyleType != .flatDesign else { return }
        cylSetUpTabBar(nil)
    }

    /**
     [EN] Sets `tabBar` (a new CYLTabBar when nil) through KVC. `-cyl_setValue:forKey:` checks the key first, which replaces the
          former `@try` (Swift cannot catch an Objective-C exception).
     [CN] 通过 KVC 设置 `tabBar`（为 nil 时新建 CYLTabBar）。`-cyl_setValue:forKey:` 会先检查键，代替原来的 `@try`（Swift 无法捕获 Objective-C 异常）。
     */
    @objc(setUpTabBar:)
    func cylSetUpTabBar(_ tabBar: UIView?) {
        guard tabBarStyleType != .flatDesign else { return }
        let newTabBar: UIView
        if let tabBar {
            newTabBar = tabBar
        } else {
            let created = CYLTabBar()
            created.cylSetTabBarController(self)
            cylTabSetupStorage.cylSetStoredTabBar(created)
            newTabBar = created
        }
        cylSetValue(newTabBar, forKey: "tabBar")
        cylSetUpIPAD(for: newTabBar)
    }

    /// [EN] Pins the tab bar to the bottom on iPadOS 18 and later. [CN] iPadOS 18 及以上把 TabBar 固定在底部。
    @objc(setUpIPADForTabBar:)
    func cylSetUpIPAD(for tabBar: UIView) {
        guard tabBarStyleType != .flatDesign, #available(iOS 18.0, *), UIDevice.current.userInterfaceIdiom == .pad else { return }
        mode = .tabBar
        traitOverrides.horizontalSizeClass = .compact
        view.addSubview(tabBar)
        let tabContainerClassName = "_UITab" + "Container" + "View"
        var setupSuccess = false
        for subview in view.subviews where NSStringFromClass(type(of: subview)) == tabContainerClassName {
            subview.isHidden = true
            setupSuccess = true
        }
        if !setupSuccess, let stored = cyl_tabBar {
            // [EN] Guards against future class name changes. [CN] 防止未来类名变动。
            stored.removeFromSuperview()
            view.addSubview(stored)
        }
    }

    // MARK: - Overrides (called by the one-line overrides in CYLTabBarController.m)

    /// [EN] `-addChildViewController:` after `super`: the #618 diagnostics. [CN] `-addChildViewController:` 在 `super` 之后：#618 诊断。
    @objc(cyl_overrideAddChildViewController:)
    func cylOverrideAddChildViewController(_ childController: UIViewController) {
        // [EN] `-[super addChildViewController:]` is called by the Objective-C override. [CN] `-[super addChildViewController:]` 由 Objective-C 重写调用。
        #if DEBUG || BETA
        cylLogChildViewControllerThatIsNotATabIfNeeded(childController)
        #endif
    }

    /**
     [EN] `-setViewControllers:`. In the classic style and Liquid Glass the first tabs are added with `-addChildViewController:`,
          and more than five are then handed to UIKit's own setter (`cylHandToUIKit`); tabs that replace earlier ones go to that
          setter in one call, whatever their number (with the library "More", UIKit's list is cleared first and then takes the
          short list). CYL keeps its own list (`@synthesize viewControllers = _viewControllers`). FlatDesign
          in the FlatDesign subspec. Then the tab icons of `CYLTabBarItemImageURL` are loaded (issue #601).
     [CN] `-setViewControllers:`。经典样式与液态玻璃中，首次的 Tab 用 `-addChildViewController:` 添加，超过五个时再交给 UIKit 自身的 setter
          （`cylHandToUIKit`）；替换已有 Tab 时无论数量都一次调用该 setter 完成（使用库的「更多」时，先清空 UIKit 的列表，再交给它较短的列表）。CYL 保留自己的数组。扁平样式由扁平样式子库处理。
          之后加载 `CYLTabBarItemImageURL` 的 Tab 图标（issue #601）。
     */
    @objc(cyl_setViewControllers:)
    func cylSetViewControllers(_ newViewControllers: [UIViewController]?) {
        // [EN] Assigned while UIKit takes an earlier assignment (a page's `viewDidLoad` / `viewWillAppear`): ignored before
        //      anything changes. A plain `UITabBarController` crashes there.
        // [CN] UIKit 接收上一次赋值期间（页面的 `viewDidLoad` / `viewWillAppear`）再赋值：在任何改动之前忽略。原生
        //      `UITabBarController` 在此处崩溃。
        guard !cylIgnoresChangeDuringHandOver("viewControllers was assigned") else { return }
        // [EN] A card or sheet about the old tabs closes. [CN] 针对旧 Tab 的卡片或面板关闭。
        cylPresentedTabCard?.dismiss()
        if let sheet = cylPresentedMoreSheet {
            sheet.isDiscarded = true
            sheet.presentingViewController?.dismiss(animated: false)
        }
        // FIX: in FlatDesign, tabs the bar does not accept must leave the order and the library "More" as they are.
        // [EN] Classic styles: the saved order, before the first layout. FlatDesign does both in its own part, after its check;
        //      removing "More" after that part ran emptied UIKit's list.
        // [CN] 经典样式：在首次布局前应用已保存的顺序。扁平样式在其子库中通过检查后完成这两步；在子库执行之后再移除「更多」会清空 UIKit 的列表。
        let newTabs = tabBarStyleType == .flatDesign ? (newViewControllers ?? []) : cylArrangeNewTabs(newViewControllers ?? [])
        if tabBarStyleType != .flatDesign {
            cylRemoveLibraryMore()
        }
        // [EN] Known from now on (`+cyl_tabBarControllerForContext:`); not on a tear-down (nil / empty), when no weak
        //      reference may be formed. [CN] 从现在起可以被查到；销毁过程中（nil / 空数组）不记录，此时不能再建立弱引用。
        if !newTabs.isEmpty {
            CYLTabBarController.cylRegister(self)
        }
        if tabBarStyleType != .flatDesign {
            guard cylSetClassicViewControllers(newTabs) else { return }
        } else if cylFlatDesignTabSetup.cylFlatDesignSetViewControllers?(newTabs) == false {
            return
        }
        cylLoadTabBarItemImageURLs()
    }

    /// [EN] The classic style and Liquid Glass; false when `-setViewControllers:` stops here. [CN] 经典样式与液态玻璃；在此结束时返回 false。
    private func cylSetClassicViewControllers(_ newTabs: [UIViewController]) -> Bool {
        let oldTabs = viewControllers ?? []
        // [EN] By selector: the method is internal to the badge module. [CN] 用 selector 调用：该方法是角标模块的内部方法。
        let rememberBadgeHost = NSSelectorFromString("cyl_rememberBadgeHostIfNeeded")
        for item in oldTabs.map({ $0.tabBarItem }) where item?.responds(to: rememberBadgeHost) == true {
            _ = item?.perform(rememberBadgeHost)
        }
        // [EN] The page on screen, for the library "More". [CN] 屏幕上的页面，供库的「更多」使用。
        let shownPage = selectedViewController
        let shownPageContainer = shownPage?.viewIfLoaded?.superview
        // [EN] Tabs that replace earlier ones, follow nil or an empty list, or arrive on a controller already shown, are
        //      replaced by UIKit, whatever their number.
        // [CN] 替换已有 Tab、在 nil 或空数组之后赋的 Tab，或在已显示的控制器上到达的 Tab，无论数量都由 UIKit 完成替换。
        let replaces = !oldTabs.isEmpty || cylTabsWereEmptied || cylHasBeenOnScreen
        // [EN] The library "More" hands UIKit a short list of its own: UIKit cannot replace the tabs in one call then.
        // [CN] 库的「更多」交给 UIKit 的是自己的短列表：此时 UIKit 无法一次完成替换。
        let usesLibraryMore = cylSymmetricPlusLayout(forTabCount: cylViewControllersByRemovingPlusSlot(newTabs).count)?.hasMore == true
        let uiKitReplaces = replaces && !usesLibraryMore
        cylTabsWereEmptied = newTabs.isEmpty && replaces
        if !uiKitReplaces && !oldTabs.isEmpty {
            for tab in oldTabs {
                tab.willMove(toParent: nil)
                tab.view.removeFromSuperview()
                tab.removeFromParent()
            }
            if hasPlusChildViewController() && !cylIsPlusViewControllerAdded(oldTabs),
               let plusChild = cylPrivate.cylContextPlusChildViewController() {
                plusChild.willMove(toParent: nil)
                plusChild.view.removeFromSuperview()
                plusChild.removeFromParent()
            }
            // FIX: issue #608 — clear UIKit's tab list too, so the new tabs are installed as on the first assignment (the
            // old items crashed the next tap on iOS 16: "No view controller matches the UITabBarItem").
            // [CN] 同时清空 UIKit 的 Tab 列表，让新 Tab 与首次赋值时一样安装（旧的 item 曾使 iOS 16 下一次点击崩溃）。
            cylHandToUIKit(nil)
        }
        guard !newTabs.isEmpty else {
            for tab in oldTabs {
                tab.cylGetViewControllerInsteadOfNavigation().cylSetTabBarController(nil)
                tab.cylSetTabBarController(nil)
            }
            if uiKitReplaces {
                cylReplaceTabsInUIKit(nil)
            }
            cylTabSetupStorage.cylSetViewControllersStorage(nil)
            return false
        }
        cylSetsUpTabItemsOnly = uiKitReplaces
        defer { cylSetsUpTabItemsOnly = false }
        if replaces {
            // [EN] The app's one-time layout block is not armed again. [CN] 不重新启用 App 的单次布局 block。
            cylResetTabBarItemAnimations()
        }
        cylTabSetupStorage.cylSetViewControllersStorage(cylViewControllersAligningPlusSlot(with: newTabs))
        #if DEBUG || BETA
        cylLogTabBarItemsAttributesMismatchIfNeeded()
        #endif
        // [EN] The app's own tabs: a slot carried by the array (a re-assignment) is not a tab. [CN] App 自己的 Tab：数组自带的 slot 不算。
        cyl_tabBar?.cyl_tabbarItemsCount = UInt(cylViewControllersByRemovingPlusSlot(newTabs).count)
        guard let tabBar = cyl_tabBar as? CYLTabBar else {
            cylFinishInstallingTabs(uiKitReplaces, keeping: oldTabs.isEmpty ? nil : shownPage)
            return false
        }
        tabBar.cyl_tabBarItemWidth = (tabBar.cyl_boundsSize().width - tabBar.cylPlusButtonWidth()) / CGFloat(tabBar.cyl_tabbarItemsCount)
        var idx: UInt = 0
        for viewController in viewControllers ?? [] {
            // FIX: issue #604 — one place reads a tab item's attributes, for every style. [CN] 所有样式共用同一处读取属性的代码。
            let setup = cylTabBarItemSetup(for: viewController, idx: idx)
            idx = setup.idx
            var normalImageInfo = setup.normalImageInfo
            var selectedImageInfo = setup.selectedImageInfo
            // [EN] A placeholder without its own slot entry keeps the placeholder image. [CN] 没有自己 slot 项的占位保留占位图片。
            if viewController.cyl_isPlaceholder && !cylTabBarItemsAttributesIncludePlusSlot() {
                normalImageInfo = UIImage.cylTabItemPlaceholder()
                selectedImageInfo = UIImage.cylTabItemPlaceholder()
            }
            cylTabSetupStorage.cylAddOneChildViewController(viewController, withTitle: setup.title, normalImageInfo: normalImageInfo,
                                                            selectedImageInfo: selectedImageInfo, titlePositionAdjustment: setup.titlePositionAdjustment,
                                                            imagePositionAdjustment: setup.imagePositionAdjustment, imageInsets: setup.imageInsets,
                                                            lottieURL: setup.animationURL, lottieSizeValue: setup.animationSizeValue)
            let content = viewController.cylGetViewControllerInsteadOfNavigation()
            let bound: [Any?] = [viewController, content, viewController.cyl_getActualBadgeSuperView(), content.cyl_getActualBadgeSuperView(),
                                 viewController.tabBarItem.cyl_getActualBadgeSuperView(), content.tabBarItem.cyl_getActualBadgeSuperView()]
            for object in bound {
                (object as? NSObject)?.cylSetTabBarController(self)
            }
            // [EN] The plus page on place 0 reads nothing and returns `0 &- 1`: wrap back to 0 instead of trapping.
            // [CN] 位于第 0 位的 PlusButton 页面不读取属性、返回 `0 &- 1`：回绕到 0，而不是触发溢出崩溃。
            idx &+= 1
        }
        cylFinishInstallingTabs(uiKitReplaces, keeping: oldTabs.isEmpty ? nil : shownPage)
        // [EN] A kept page that the library "More" folds lost the selection with the old "More": select it again.
        // [CN] 仍保留且被库「更多」折叠的页面随旧的「更多」丢失了选中状态：重新选中。
        if !oldTabs.isEmpty, let shownPage, cylLibraryMore?.folds(shownPage) == true, selectedViewController !== shownPage {
            selectedViewController = shownPage
        }
        if !uiKitReplaces, let shownPage, let shownPageContainer, shownPage === selectedViewController {
            cylShowAgain(shownPage, in: shownPageContainer)
        }
        return true
    }

    /// [EN] True, with a debug log, while UIKit takes an earlier assignment: a change of the tabs then is ignored before
    ///      anything changes. [CN] UIKit 接收上一次赋值期间返回 true 并打印调试日志：此时的 Tab 改动在任何修改之前忽略。
    private func cylIgnoresChangeDuringHandOver(_ change: String) -> Bool {
        guard isHandingTabsToUIKit else { return false }
        #if DEBUG || BETA
        NSLog("🔴[CYL] %@ while an earlier assignment was being handed to UIKit (for example in a page's viewDidLoad or viewWillAppear): ignored. Do it later, for example with DispatchQueue.main.async.", change)
        #endif
        return true
    }

    private func cylNamesAPage(_ attributes: [[AnyHashable: Any]]) -> Bool {
        let normalized = CYLTabBarController.cyl_normalizedConfiguration([cylTabBarControllerTabBarItemsAttributes: attributes])
        return (normalized[cylTabBarControllerTabBarItemsAttributes] as? [Any] ?? []).contains {
            CYLTabBarPageRegistry.pageIdentifier(ofTab: $0 as? [String: Any] ?? [:]) != nil
        }
    }

    private func cylFinishInstallingTabs(_ uiKitReplaces: Bool, keeping shownPage: UIViewController?) {
        guard uiKitReplaces else {
            cylHandTabsToUIKitIfMoreThanFive(keeping: shownPage)
            return
        }
        cylSetsUpTabItemsOnly = false
        // [EN] An empty list here: the library "More" was removed, and UIKit's selection went with it.
        // [CN] 此处列表为空：库的「更多」已移除，UIKit 的选中项随之丢失。
        let wasCleared = (cylUIKitTabs ?? []).isEmpty
        cylReplaceTabsInUIKit(viewControllers)
        cylTabSetupStorage.cylSetViewControllersStorage(cylUIKitTabs)
        if wasCleared, let shownPage, selectedViewController !== shownPage,
           viewControllers?.contains(where: { $0 === shownPage }) == true {
            selectedViewController = shownPage
        }
        cylSetNeedsUpdateTabBarItemSelectedTitles(self)
        cylSetNeedsUpdateTabBarItemIconViews()
        cylSetNeedsUpdateSelectedBackgroundColors()
    }

    /**
     [EN] The page that was on screen and stays selected: UIKit skips a selection that does not change, which left the tab
          without its highlight and the removed view off screen. UIKit is handed a blank controller first, so that it lets
          the page go, and then selects the page again: no other tab is selected, so no other page gets appearance callbacks.
          Only a page with its item on the bar needs this: under either "More" UIKit shows the selection on its own.
     [CN] 原在屏幕上且仍被选中的页面：UIKit 忽略未改变的选中项，导致该 Tab 没有高亮、被移除的 view 不再显示。先交给 UIKit 一个空白控制器，
          使其放开该页面，再重新选中：不选中其他 Tab，因此其他页面收不到出现/消失回调。只有条目在栏上的页面需要这样做：位于任一「更多」
          中时 UIKit 会自行显示选中项。
     */
    private func cylShowAgain(_ page: UIViewController, in container: UIView) {
        guard (viewControllers ?? []).contains(page) else { return }
        // [EN] By UIKit's own list: with the library "More" it is shorter, and a folded page is shown by "More".
        // [CN] 按 UIKit 自己的列表：使用库的「更多」时它更短，被折叠的页面由「更多」显示。
        let shown = cylRouteSelectionThroughLibraryMore(page).shownByUIKit
        let uiKitTabs = super.viewControllers ?? []
        if uiKitTabs.contains(shown), shown !== cylLibraryMore, tabBar.items?.contains(where: { $0 === shown.tabBarItem }) == true {
            let blank = UIViewController()
            cylHandToUIKit([blank])
            cylHandToUIKit([blank, shown])
            super.selectedViewController = shown
            cylHandToUIKit(uiKitTabs)
            // [EN] iOS 17 keeps the selected index, not the controller, when the list is handed back, so the first tab was
            //      selected: pick the page again.
            // [CN] iOS 17 交还列表时保留的是选中下标而不是控制器，因而选中了第一个 Tab：重新选中该页面。
            if super.selectedViewController !== shown {
                selectedViewController = page
            }
        }
        if page.viewIfLoaded?.superview == nil, cylLibraryMore?.folds(page) != true {
            container.addSubview(page.view)
        }
    }

    /**
     [EN] FIX: more than five tabs showed only the first five on the classic style and Liquid Glass, with no "More": UIKit builds
          "More" only in `-setViewControllers:` and only for view controllers that are not children yet, so the children are
          taken out and handed to UIKit; `viewControllers` answers UIKit's own list meanwhile (`cylHandToUIKit`), so UIKit sees the change.
     [CN] FIX：超过 5 个 Tab 时经典样式与液态玻璃只显示前 5 个且没有「More」：UIKit 只在 `-setViewControllers:` 中、且只为还不是子控制器的控制器
          生成「More」，因此先移除子控制器再交给 UIKit；期间 `viewControllers` 返回 UIKit 自己的列表（`cylHandToUIKit`），使 UIKit 看到变化。
     */
    func cylHandTabsToUIKitIfMoreThanFive(keeping selected: UIViewController? = nil) {
        cylInstallLibraryMoreIfNeeded(keeping: selected)
        let tabs = viewControllers ?? []
        // [EN] With the library "More" UIKit already has its short list. [CN] 使用库的「更多」时 UIKit 已拿到较短的列表。
        guard cylLibraryMore == nil, tabs.count > 5 else { return }
        for tab in tabs where tab.parent === self {
            tab.willMove(toParent: nil)
            tab.removeFromParent()
        }
        cylHandToUIKit(tabs)
        cylTabSetupStorage.cylSetViewControllersStorage(cylUIKitTabs)
        // [EN] UIKit reports no selected index after the hand-off (NSNotFound) although its page is set: select the first tab.
        // [CN] 移交后 UIKit 报告没有选中下标（NSNotFound），尽管它的页面已设置：选中第一个 Tab。
        if !(0..<(cylUIKitTabs ?? []).count).contains(super.selectedIndex) {
            selectedIndex = 0
        }
    }

    // MARK: - Tab icons from URLs (issue #601)

    /// [EN] Every tab with `CYLTabBarItemImageURL` shows the downloaded icons once ready. [CN] 带 `CYLTabBarItemImageURL` 的 Tab 下载完成后显示图标。
    private func cylLoadTabBarItemImageURLs() {
        let attributes = tabBarItemsAttributes
        for index in 0..<(viewControllers ?? []).count {
            let attributesIndex = Int(cylTabBarItemsAttributesIndexOfViewController(at: UInt(index)))
            if attributesIndex < attributes.count, let tabAttributes = attributes[attributesIndex] as? [String: Any] {
                cylLoadImageURLs(ofAttributes: tabAttributes, at: UInt(index))
            }
        }
    }

    /// [EN] The same sources as `-setTabBarItemIcon:selectedIcon:size:atIndex:`: a URL, and also a local image.
    /// [CN] 与 `-setTabBarItemIcon:selectedIcon:size:atIndex:` 相同的来源：URL，也可以是本地图片。
    @objc(cyl_loadImageURLsOfAttributes:atIndex:)
    @discardableResult
    func cylLoadImageURLs(ofAttributes attributes: [String: Any], at index: UInt) -> Bool {
        guard let icon = attributes[cylTabBarItemImageURL] else { return false }
        let size = (attributes[cylTabBarItemImageURLSize] as? NSValue)?.cgSizeValue ?? .zero
        return setTabBarItemIcon(icon, selectedIcon: attributes[cylTabBarItemSelectedImageURL], size: size, at: index)
    }

    // MARK: - FIX: issue #618, diagnostics only (DEBUG / BETA builds)

    #if DEBUG || BETA
    /**
     [EN] A child added to the tab bar controller outside `viewControllers` (app code, or a player during rotation) can become
          an extra, untitled tab when UIKit rebuilds the tab bar, and tapping it crashes inside UIKit. CYL cannot refuse the
          child, so it reports it.
     [CN] 不通过 `viewControllers` 添加到 TabBarController 的子控制器（App 代码，或横屏时的播放器）可能在 UIKit 重建 TabBar 时变成多出的无标题 Tab，
          点击后在 UIKit 内部崩溃。CYL 不能拒绝该子控制器，因此在此提示。
     */
    private func cylLogChildViewControllerThatIsNotATabIfNeeded(_ childController: UIViewController) {
        guard tabBarStyleType != .flatDesign, !(viewControllers ?? []).contains(childController),
              childController !== cylPrivate.cylContextPlusChildViewController(), !childController.cyl_isPlaceholder else { return }
        // [EN] UIKit's own controllers ("More", the iPad sidebar), matched by class name so `moreNavigationController` is never
        //      created from here. [CN] UIKit 自己的控制器（「More」、iPad 侧边栏），按类名判断，避免在此创建 `moreNavigationController`。
        let className = NSStringFromClass(type(of: childController))
        guard !className.hasPrefix("_"), !className.hasPrefix("UI") else { return }
        NSLog("🔴[CYL #618] %@ was added to %@ with -addChildViewController:, not through `viewControllers`. UIKit can turn it into an extra, untitled tab (e.g. after a rotation), and tapping that tab crashes. Present it, or push it from a tab's navigation controller, instead. See https://github.com/ChenYilong/CYLTabBarController/issues/618",
              className, NSStringFromClass(type(of: self)))
    }

    /// [EN] `tabBarItemsAttributes` must have one entry per tab (the slot not counted). [CN] 每个 Tab 必须恰好一项属性（slot 不计）。
    private func cylLogTabBarItemsAttributesMismatchIfNeeded() {
        guard !tabBarItemsAttributes.isEmpty else { return }
        let attributesCount = cylTabBarItemsAttributesByRemovingPlusSlot(tabBarItemsAttributes)?.count ?? 0
        let tabCount = cylViewControllersByRemovingPlusSlot(viewControllers).count
        guard attributesCount != tabCount else { return }
        NSLog("🔴[CYL #618] tabBarItemsAttributes has %lu entries for %lu tab view controllers (the plus button's view controller not counted). Each tab needs exactly one entry; a mismatch shows tabs without a view controller, and tapping one can crash. See https://github.com/ChenYilong/CYLTabBarController/issues/618",
              attributesCount, tabCount)
    }
    #endif
}
