//
//  CYLSystemBarsTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import UIKit
@testable import CYLTabBarController

/// [EN] A page with a fixed status bar style. [CN] 状态栏样式固定的页面。
private final class CYLStatusBarStylePage: UIViewController {
    private let style: UIStatusBarStyle

    init(style: UIStatusBarStyle) {
        self.style = style
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { style }
}

/**
 [EN] The status bar follows the tab on screen (docs/Swift-Migration.md, step 129 and its follow-up). Before the first selection `selectedViewController`
      is nil and `selectedIndex` is -1 while the first tab is shown, so the first tab decides, not the last one.
 [CN] 状态栏跟随屏幕上显示的 Tab（docs/Swift-Migration.md 第 129 步及其后续）。首次选中之前 `selectedViewController` 为 nil、`selectedIndex` 为 -1，
      而此时显示的是第一个 Tab，因此由第一个 Tab 决定，而不是最后一个。
 */
@MainActor
final class CYLSystemBarsTests: XCTestCase {

    private func makeTabBarController() -> (CYLTabBarController, [CYLStatusBarStylePage]) {
        let pages = [CYLStatusBarStylePage(style: .darkContent), CYLStatusBarStylePage(style: .lightContent)]
        let controller = CYLTabBarController(viewControllers: pages,
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "First"], [cylTabBarItemTitle: "Second"]])
        // [EN] The view is not loaded: loading it selects the first tab, and the bug is the state before that.
        // [CN] 不加载视图：加载视图会选中第一个 Tab，而该缺陷出现在此之前的状态。
        return (controller, pages)
    }

    func testStatusBarChildAtLaunchIsTheFirstTab() {
        let (controller, pages) = makeTabBarController()
        XCTAssertNil(controller.selectedViewController, "no tab was selected yet")
        XCTAssertTrue(controller.childForStatusBarStyle === pages[0], "the first tab is on screen, not the last one")
        XCTAssertEqual(controller.childForStatusBarStyle?.preferredStatusBarStyle, .darkContent)
        XCTAssertTrue(controller.childForStatusBarHidden === pages[0])
        XCTAssertTrue(controller.childForHomeIndicatorAutoHidden === pages[0])
        XCTAssertTrue(controller.childForScreenEdgesDeferringSystemGestures === pages[0])
    }

    func testStatusBarChildFollowsTheSelectedTab() {
        let (controller, pages) = makeTabBarController()
        controller.selectedViewController = pages[1]
        XCTAssertTrue(controller.childForStatusBarStyle === pages[1])
        XCTAssertEqual(controller.childForStatusBarStyle?.preferredStatusBarStyle, .lightContent)
    }
}

/**
 [EN] The deprecated `cyl_hideNavigationBarSeparator` does nothing with Liquid Glass; a flat design tab bar and systems without
      Liquid Glass keep the old behavior (it also makes the navigation bar opaque).
 [CN] 已废弃的 `cyl_hideNavigationBarSeparator` 在液态玻璃下不起任何作用；扁平样式 TabBar 与无液态玻璃的系统保持原行为（同时使导航栏不透明）。
 */
@MainActor
final class CYLNavigationBarSeparatorTests: XCTestCase {

    override func tearDown() {
        CYLUtils.liquidGlassActiveOverride = nil
        super.tearDown()
    }

    /// [EN] The navigation bar after the deprecated call on a tab's root page. [CN] 对 Tab 根页面调用废弃方法后的导航栏。
    @available(*, deprecated)
    private func navigationBar(glass: Bool, style: CYLTabBarStyleType, throughAllInOne: Bool = false) -> UINavigationBar {
        CYLUtils.liquidGlassActiveOverride = glass
        let page = UIViewController()
        let navigation = UINavigationController(rootViewController: page)
        let controller = CYLTabBarController(viewControllers: [navigation, UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "First"], [cylTabBarItemTitle: "Second"]],
                                             styleType: style, context: "separator-\(UUID().uuidString)")
        XCTAssertTrue(page.tabBarController === controller, "the page is in the tab bar controller")
        page.cyl_hideNavigationBarSeparator = true
        if throughAllInOne {
            page.cylViewWillAppearNavigationSetting(false)
        } else {
            page.cylHideNavigationBarSeparatorIfNeeded()
        }
        return navigation.navigationBar
    }

    @available(*, deprecated)
    func testItDoesNothingWithLiquidGlass() {
        for throughAllInOne in [false, true] {
            let bar = navigationBar(glass: true, style: .default, throughAllInOne: throughAllInOne)
            XCTAssertTrue(bar.isTranslucent, "the glass bar stays translucent")
            XCTAssertNil(bar.shadowImage)
        }
    }

    @available(*, deprecated)
    func testAFlatDesignTabBarKeepsTheOldBehaviorWithLiquidGlass() {
        let bar = navigationBar(glass: true, style: .flatDesign)
        XCTAssertFalse(bar.isTranslucent)
        XCTAssertNotNil(bar.shadowImage)
    }

    @available(*, deprecated)
    func testWithoutLiquidGlassTheOldBehaviorStays() {
        for style in [CYLTabBarStyleType.default, .flatDesign] {
            let bar = navigationBar(glass: false, style: style)
            XCTAssertFalse(bar.isTranslucent)
            XCTAssertNotNil(bar.shadowImage)
        }
    }
}

/// [EN] Records, while UIKit takes a list of tabs, what `viewControllers` answers and what UIKit's own list is then.
/// [CN] 记录 UIKit 接收 Tab 列表期间 `viewControllers` 的返回值，以及当时 UIKit 自己的列表。
final class CYLTabListReads: CYLTabBarController {
    var reads: [(answered: [UIViewController]?, uiKit: [UIViewController]?)]?

    override var viewControllers: [UIViewController]? {
        get {
            let value = super.viewControllers
            if isHandingTabsToUIKit {
                reads?.append((value, cylUIKitTabs))
            }
            return value
        }
        set { super.viewControllers = newValue }
    }
}

/**
 [EN] With more than five tabs they are handed to UIKit's own setter. While that runs `viewControllers` must not answer
      nil: UIKit built an empty list from it, and refusing a tab tap then crashed with "Attempt to select tab ... that is
      not in the current tabs" (iOS 26).
 [CN] 超过五个 Tab 时，Tab 交给 UIKit 自身的 setter。期间 `viewControllers` 不能返回 nil：UIKit 会据此生成空列表，之后拒绝
      一次 Tab 点击就以 "Attempt to select tab ... that is not in the current tabs" 崩溃（iOS 26）。
 */
@MainActor
final class CYLTabHandOverTests: XCTestCase {

    func testViewControllersIsNotNilWhileUIKitTakesTheTabs() {
        let pages = { (count: Int) in (0..<count).map { _ in UIViewController() } }
        let attributes = (0..<8).map { [cylTabBarItemTitle: "T\($0)"] as [String: Any] }
        for (before, after) in [(3, 8), (8, 8), (8, 6)] {
            let controller = CYLTabListReads(viewControllers: pages(before),
                                             tabBarItemsAttributes: Array(attributes.prefix(before)))
            controller.tabBarItemsAttributes = Array(attributes.prefix(after))
            controller.reads = []
            controller.viewControllers = pages(after)
            XCTAssertFalse(controller.reads?.isEmpty ?? true, "no read while UIKit took the tabs, \(before) to \(after)")
            XCTAssertFalse(controller.reads?.contains { $0.answered == nil } ?? true, "\(before) to \(after)")
            XCTAssertTrue(controller.reads?.allSatisfy { $0.answered == $0.uiKit } ?? false,
                          "a read did not answer UIKit's own list, \(before) to \(after)")
            XCTAssertEqual(controller.viewControllers?.count, after, "\(before) to \(after)")
        }
    }
}

/**
 [EN] Tabs that replace earlier ones are on the bar, the selected page is on screen and a tap changes it. With five tabs or
      fewer the bar had no items and, when it was on screen, the page was blank (issue #608 cleared UIKit's list).
 [CN] 替换后的 Tab 显示在 TabBar 上，选中的页面在屏幕上，点击可以切换。此前不超过五个 Tab 时 TabBar 没有 item，若已显示在屏幕上
      页面也是空白的（issue #608 清空了 UIKit 的列表）。
 */
@MainActor
final class CYLReplacedTabsTests: XCTestCase {

    private var window: UIWindow?
    private var recorder = CYLReplacedTabsRecorder()
    private var tapEntryMissing = false

    override func tearDown() {
        window?.isHidden = true
        window = nil
        CYLUtils.liquidGlassActiveOverride = nil
        CYLPlusButton.remove()
        CYLReplacedTabsPlusButton.keepsSymmetric = false
        super.tearDown()
    }

    /// [EN] The plus button's tab: the placeholder or its own page. [CN] PlusButton 的 Tab：占位或它自己的页面。
    private func isSlot(_ controller: CYLTabBarController, _ viewController: UIViewController) -> Bool {
        viewController.cyl_isPlaceholder || viewController === controller.cylPrivate.cylContextPlusChildViewController()
    }

    /// [EN] Both styles of the library. [CN] 库的两种样式。
    private func eachStyle(_ body: (String) throws -> Void) rethrows {
        for liquidGlass in [true, false] {
            CYLUtils.liquidGlassActiveOverride = liquidGlass
            try body(liquidGlass ? "liquid glass" : "classic")
        }
    }

    private func pages(_ count: Int) -> [UIViewController] { (0..<count).map { _ in UIViewController() } }

    private func attributes(_ count: Int) -> [[String: Any]] { (0..<count).map { [cylTabBarItemTitle: "T\($0)"] } }

    private func spin(_ controller: UIViewController) {
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
    }

    private func show(_ controller: CYLTabBarController) {
        window?.isHidden = true
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        spin(controller)
    }

    /// [EN] On screen with `selected` chosen; reports are recorded from here on. [CN] 显示并选中 `selected`；从此开始记录上报。
    private func shownController(_ count: Int, selected: Int = 0) -> CYLTabBarController {
        let controller = CYLTabBarController(viewControllers: pages(count), tabBarItemsAttributes: attributes(count))
        show(controller)
        if selected > 0 {
            controller.selectedIndex = selected
            spin(controller)
        }
        recorder = CYLReplacedTabsRecorder()
        controller.delegate = recorder
        return controller
    }

    /// [EN] The bar, the selection and its highlight; for the first tab also the one page on screen (without an application
    ///      UIKit does not put another tab's view into the window, also on a first assignment).
    /// [CN] TabBar、选中项及其高亮；第一个 Tab 还检查唯一显示的页面（没有应用时 UIKit 不会把其他 Tab 的 view 放进窗口，首次赋值也一样）。
    private func check(_ controller: CYLTabBarController, items: Int, selected: Int, _ name: String) {
        spin(controller)
        XCTAssertEqual(controller.tabBar.items?.count, items, name)
        XCTAssertEqual(controller.selectedIndex, selected, name)
        if selected < 4 || (controller.viewControllers?.count ?? 0) <= 5 {
            XCTAssertTrue(controller.tabBar.selectedItem === controller.selectedViewController?.tabBarItem, "highlight, \(name)")
        }
        if selected == 0 {
            XCTAssertNotNil(controller.selectedViewController?.viewIfLoaded?.window, name)
            XCTAssertEqual((controller.viewControllers ?? []).filter { $0.viewIfLoaded?.window != nil }.count, 1, name)
        }
    }

    /// [EN] A tap on another tab changes the page. [CN] 点击另一个 Tab 会切换页面。
    private func checkTap(_ controller: CYLTabBarController, _ name: String) throws {
        let tap = NSSelectorFromString("_didSelectButtonForItem:")
        let target = controller.selectedIndex == 1 ? 0 : 1
        guard controller.tabBar.responds(to: tap) else {
            tapEntryMissing = true
            return
        }
        let tabs = try XCTUnwrap(controller.viewControllers, name)
        let items = try XCTUnwrap(controller.tabBar.items, name)
        guard items.count > target else {
            XCTFail("\(items.count) items on the bar, \(name)")
            return
        }
        controller.tabBar.perform(tap, with: items[target])
        spin(controller)
        XCTAssertTrue(controller.selectedViewController === tabs[target], "tap, \(name)")
    }

    /// [EN] A tap on the tab at `index` opens its page. [CN] 点击第 `index` 个 Tab 打开它的页面。
    private func tap(_ controller: CYLTabBarController, _ index: Int, _ name: String) throws {
        let tap = NSSelectorFromString("_didSelectButtonForItem:")
        guard controller.tabBar.responds(to: tap) else {
            tapEntryMissing = true
            return
        }
        let tabs = try XCTUnwrap(controller.viewControllers, name)
        let items = try XCTUnwrap(controller.tabBar.items, name)
        guard items.count > index else {
            XCTFail("\(items.count) items on the bar, \(name)")
            return
        }
        controller.tabBar.perform(tap, with: items[index])
        spin(controller)
        XCTAssertTrue(controller.selectedViewController === tabs[index], name)
    }

    /// [EN] A plain `UITabBarController` on screen: the reference where this test bundle, without an application, shows
    ///      less than an app does.
    /// [CN] 显示中的原生 `UITabBarController`：测试包没有应用，显示结果少于 App 中时，以它为参照。
    private func shownPlainController(_ tabs: [UIViewController], selected: Int) -> UITabBarController {
        let controller = UITabBarController()
        controller.viewControllers = tabs
        window?.isHidden = true
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        spin(controller)
        if selected > 0 {
            controller.selectedIndex = selected
            spin(controller)
        }
        return controller
    }

    /// [EN] Thrown last, so every case has run its other checks. [CN] 最后抛出，使每个用例的其他检查都已执行。
    private func skipIfTapsWereNotSent() throws {
        if tapEntryMissing {
            throw XCTSkip("UIKit's tap entry is not there on this iOS version; only the taps were left out")
        }
    }

    func testNewPagesAreOnTheBarAndKeepTheIndex() {
        eachStyle { style in
            for (before, selected, after, expected) in [(3, 0, 3, 0), (3, 2, 3, 2), (5, 4, 3, 0), (3, 1, 5, 1), (8, 0, 3, 0),
                                                        (3, 2, 8, 2), (8, 6, 8, 0)] {
                let name = "\(style), \(before) tab \(selected) to \(after)"
                let controller = shownController(before, selected: selected)
                controller.tabBarItemsAttributes = attributes(after)
                controller.viewControllers = pages(after)
                check(controller, items: min(after, 5), selected: expected, name)
                XCTAssertEqual(recorder.selections, 0, name)
                XCTAssertEqual(recorder.animatorRequests, 0, name)
            }
        }
    }

    func testTheSamePagesAssignedAgainKeepTheSelectedPage() {
        eachStyle { style in
            for (count, index) in [(1, 0), (3, 0), (3, 1), (3, 2), (8, 0), (8, 1), (8, 6)] {
                let name = "\(style), same \(count), tab \(index)"
                let controller = shownController(count, selected: index)
                let tabs = controller.viewControllers
                controller.viewControllers = tabs
                check(controller, items: min(count, 5), selected: index, name)
                XCTAssertEqual(recorder.selections, 0, name)
                XCTAssertEqual(recorder.animatorRequests, 0, name)
            }
        }
    }

    /// [EN] The "More" list on screen is replaced with the tabs. [CN] 屏幕上的「More」列表随 Tab 一起被替换。
    func testNewPagesAssignedWhileTheMoreListIsOnScreen() {
        eachStyle { style in
            let controller = shownController(8)
            controller.selectedViewController = controller.moreNavigationController
            spin(controller)
            XCTAssertTrue(controller.selectedViewController === controller.moreNavigationController, style)
            recorder = CYLReplacedTabsRecorder()
            controller.delegate = recorder
            controller.viewControllers = pages(8)
            spin(controller)
            XCTAssertEqual(controller.tabBar.items?.count, 5, style)
            XCTAssertEqual(recorder.selections, 0, style)
            XCTAssertEqual(recorder.animatorRequests, 0, style)
            XCTAssertTrue(controller.view.isUserInteractionEnabled, style)
            let index = controller.selectedIndex
            let onMore = controller.selectedViewController === controller.moreNavigationController
            let plain = shownPlainController(pages(8), selected: 0)
            plain.selectedViewController = plain.moreNavigationController
            spin(plain)
            plain.viewControllers = pages(8)
            spin(plain)
            XCTAssertEqual(index, plain.selectedIndex, style)
            XCTAssertEqual(onMore, plain.selectedViewController === plain.moreNavigationController, style)
        }
    }

    /// [EN] The first tab's page does not appear while another tab's page is assigned again. [CN] 重新赋值时第一个 Tab 的页面不会出现。
    func testAssigningAgainDoesNotShowTheFirstPage() {
        eachStyle { style in
            let tabs: [UIViewController] = (0..<3).map { _ in CYLReplacedTabsLoadingPage() }
            let controller = CYLTabBarController(viewControllers: tabs, tabBarItemsAttributes: attributes(3))
            show(controller)
            controller.selectedIndex = 2
            spin(controller)
            let first = tabs[0] as? CYLReplacedTabsLoadingPage
            let appeared = first?.appearances ?? -1
            controller.viewControllers = tabs
            spin(controller)
            XCTAssertEqual(first?.appearances, appeared, style)
        }
    }

    func testAKeptPageThatMovesStaysSelected() {
        eachStyle { style in
            let controller = shownController(3, selected: 2)
            let tabs = controller.viewControllers ?? []
            controller.viewControllers = [tabs[2], tabs[0], tabs[1]]
            spin(controller)
            XCTAssertEqual(controller.tabBar.items?.count, 3, style)
            XCTAssertEqual(controller.selectedIndex, 0, style)
            XCTAssertTrue(controller.tabBar.selectedItem === tabs[2].tabBarItem, style)
            XCTAssertTrue(controller.selectedViewController === tabs[2], style)
            let onScreen = tabs[2].viewIfLoaded?.window != nil
            let others = pages(3)
            let plain = shownPlainController(others, selected: 2)
            plain.viewControllers = [others[2], others[0], others[1]]
            spin(plain)
            XCTAssertEqual(onScreen, others[2].viewIfLoaded?.window != nil, style)
        }
    }

    func testTabsAfterAClearedBarAreOnTheBar() {
        eachStyle { style in
            for empty in [nil, [UIViewController]()] {
                for waits in [true, false] {
                    let name = "\(style), \(empty == nil ? "nil" : "[]"), waits \(waits)"
                    let controller = shownController(3)
                    let old = controller.viewControllers ?? []
                    controller.viewControllers = empty
                    if waits {
                        spin(controller)
                    }
                    controller.viewControllers = pages(3)
                    check(controller, items: 3, selected: 0, name)
                    controller.viewControllers = nil
                    controller.viewControllers = old
                    check(controller, items: 3, selected: 0, "\(name), same objects")
                }
            }
            let controller = CYLTabBarController(viewControllers: pages(3), tabBarItemsAttributes: attributes(3))
            controller.viewControllers = nil
            controller.viewControllers = pages(3)
            show(controller)
            check(controller, items: 3, selected: 0, "\(style), cleared before the view")
        }
    }

    /// [EN] The test bundle has no animation engine, so the old tabs' animation entry is put in by hand.
    /// [CN] 测试包没有动画引擎，因此手动放入旧 Tab 的动画记录。
    func testReplacedTabsForgetTheOldAnimations() {
        eachStyle { style in
            let controller = shownController(3)
            controller.cylPrivate.cylTabBarItemAnimationURLs().add(FileManager.default.temporaryDirectory.appendingPathComponent("cyl-old.json"))
            controller.cylPrivate.cylSetTabBarItemAnimationViewAdded(true)
            controller.viewControllers = pages(3)
            XCTAssertEqual(controller.cylPrivate.cylTabBarItemAnimationURLs().count, 0, style)
        }
    }

    /// [EN] A reload of a controller created from page IDs keeps the selected page selected at its new place.
    /// [CN] 由页面 ID 创建的控制器重新加载后，原选中页面在新位置保持选中。
    func testAReloadFollowsTheSelectedPage() {
        eachStyle { style in
            let tab = { (identifier: String) -> [String: Any] in
                [cylTabBarItemPageIdentifier: identifier, cylTabBarItemTitle: identifier]
            }
            let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
            let controller = CYLTabBarController(configuration: [
                cylTabBarControllerContext: "cyl-replaced-tabs-\(style)",
                cylTabBarControllerTabBarItemsAttributes: [tab("home"), tab("me")],
                cylTabBarControllerPageResolver: resolver as AnyObject,
            ])
            show(controller)
            let home = controller.viewControllers?.first
            controller.reloadTabBarItems(withAttributes: [tab("web"), tab("home")])
            check(controller, items: 2, selected: 1, style)
            XCTAssertTrue(controller.selectedViewController === home, style)
        }
    }

    /// [EN] A controller whose pages come from the identifiers in its attributes. [CN] 页面由属性中的标识生成的控制器。
    private func pageController(_ identifiers: [String], context: String, selected: Int) -> CYLTabBarController {
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: context,
            cylTabBarControllerTabBarItemsAttributes: identifiers.map(pageTab),
            cylTabBarControllerPageResolver: resolver as AnyObject,
        ])
        show(controller)
        if selected > 0 {
            controller.selectedIndex = selected
            spin(controller)
        }
        return controller
    }

    private func pageTab(_ identifier: String) -> [String: Any] {
        [cylTabBarItemPageIdentifier: identifier, cylTabBarItemTitle: identifier]
    }

    func testAReloadWithoutAnEarlierTabFollowsTheSelectedPage() {
        eachStyle { style in
            for (count, selected) in [(4, 2), (8, 3)] {
                let name = "\(style), \(count) tabs"
                let identifiers = (0..<count).map { "p\($0)" }
                let controller = pageController(identifiers, context: "cyl-earlier-\(style)-\(count)", selected: selected)
                let page = controller.viewControllers?[selected]
                controller.reloadTabBarItems(withAttributes: identifiers.dropFirst().map(pageTab))
                check(controller, items: min(count - 1, 5), selected: selected - 1, name)
                XCTAssertTrue(controller.selectedViewController === page, name)
            }
        }
    }

    /// [EN] A reload that removes the selected tab ends on the first tab. [CN] reload 移除选中的 Tab 后选中第一个 Tab。
    func testAReloadThatRemovesTheSelectedTabSelectsTheFirst() {
        eachStyle { style in
            for (count, after) in [(3, ["p0", "p1"]), (3, ["web", "p0"]), (8, ["p0", "p1", "p3", "p4", "p5", "p6", "p7"])] {
                let name = "\(style), \(count) tabs to \(after.count)"
                let controller = pageController((0..<count).map { "p\($0)" }, context: "cyl-removed-\(style)-\(count)-\(after[0])",
                                                selected: 2)
                controller.reloadTabBarItems(withAttributes: after.map(pageTab))
                check(controller, items: min(after.count, 5), selected: 0, name)
            }
        }
    }

    /// [EN] After new tabs every tap opens its own page, as issue #608 requires. [CN] 换过 Tab 之后每次点击都打开自己的页面（issue #608）。
    func testEveryTabCanBeTappedAfterNewTabs() throws {
        try eachStyle { style in
            let changes: [(String, ([UIViewController]) -> [UIViewController]?)] = [
                ("new", { _ in self.pages(3) }), ("same", { $0 }), ("fewer", { _ in self.pages(2) }),
                ("reorder", { [$0[2], $0[0], $0[1]] }), ("nil", { _ in nil }),
            ]
            for (change, tabsAfter) in changes {
                let controller = shownController(3, selected: 2)
                let replacement = tabsAfter(controller.viewControllers ?? [])
                controller.viewControllers = replacement
                if replacement == nil {
                    controller.viewControllers = pages(3)
                }
                spin(controller)
                for index in 0..<(controller.viewControllers?.count ?? 0) {
                    try tap(controller, index, "\(style), \(change), tab \(index)")
                }
            }
        }
        try skipIfTapsWereNotSent()
    }

    /// [EN] A plain UITabBarController is the reference for the bar and the selection. [CN] 以原生 UITabBarController 为 TabBar 与选中项的参照。
    func testReplacedTabsMatchAPlainController() {
        eachStyle { style in
            for (count, selected, same) in [(3, 2, true), (3, 2, false), (1, 0, true), (8, 6, true), (8, 0, true)] {
                let name = "\(style), \(count) tabs, tab \(selected), same \(same)"
                let tabs = pages(count)
                let plain = UITabBarController()
                plain.viewControllers = pages(count)
                let controller = CYLTabBarController(viewControllers: tabs, tabBarItemsAttributes: attributes(count))
                show(controller)
                plain.selectedIndex = selected
                controller.selectedIndex = selected
                spin(controller)
                plain.viewControllers = same ? plain.viewControllers : pages(count)
                controller.viewControllers = same ? controller.viewControllers : pages(count)
                spin(controller)
                XCTAssertEqual(controller.selectedIndex, plain.selectedIndex, name)
                XCTAssertEqual(controller.viewControllers?.count, plain.viewControllers?.count, name)
                XCTAssertEqual(controller.tabBar.items?.count, min(count, 5), name)
            }
        }
    }

    /// [EN] Launching with more than five tabs reports no tap. [CN] 超过五个 Tab 启动时不上报点击。
    func testMoreThanFiveTabsReportNothingAtLaunch() {
        eachStyle { style in
            let controller = CYLTabBarController()
            recorder = CYLReplacedTabsRecorder()
            controller.delegate = recorder
            controller.tabBarItemsAttributes = attributes(8)
            controller.viewControllers = pages(8)
            show(controller)
            XCTAssertEqual(recorder.selections, 0, style)
            // [EN] The same tabs again: take the list first, then assign it. [CN] 再次赋值同一组 Tab：先取出列表，再赋值。
            let tabs = controller.viewControllers
            controller.viewControllers = tabs
            spin(controller)
            XCTAssertEqual(recorder.selections, 0, "\(style), assigned again")
        }
    }

    /// [EN] With more than five tabs the selected page keeps its view in the controller. [CN] 超过五个 Tab 时选中页面的 view 仍在控制器中。
    /// [EN] The first tab only: without an application UIKit puts no other tab's view in place, so another tab would compare
    ///      two views that are missing.
    /// [CN] 只检查第一个 Tab：测试包没有应用时 UIKit 不会放置其他 Tab 的 view，换其他 Tab 只会比较两个都不存在的 view。
    func testTheSelectedPageStaysInPlaceWithMoreThanFiveTabs() {
        eachStyle { style in
            let controller = shownController(8)
            // [EN] The same tabs again: take the list first, then assign it. [CN] 再次赋值同一组 Tab：先取出列表，再赋值。
            let tabs = controller.viewControllers
            controller.viewControllers = tabs
            spin(controller)
            let shown = controller.selectedViewController?.viewIfLoaded?.superview != nil
            let plain = shownPlainController(pages(8), selected: 0)
            let plainTabs = plain.viewControllers
            plain.viewControllers = plainTabs
            spin(plain)
            XCTAssertTrue(shown, style)
            XCTAssertEqual(shown, plain.selectedViewController?.viewIfLoaded?.superview != nil, style)
        }
    }

    /// [EN] A plus button without a page: a new number of tabs leaves an app's page selected, not the plus slot.
    /// [CN] 没有页面的 PlusButton：Tab 数量变化后选中的仍是 App 的页面，而不是 PlusButton slot。
    func testANewNumberOfTabsDoesNotSelectThePlusSlot() {
        CYLReplacedTabsPlusButton.register()
        eachStyle { style in
            for (before, after) in [(3, 4), (4, 3), (1, 3), (4, 1)] {
                let name = "\(style), \(before) to \(after)"
                let controller = CYLTabBarController(viewControllers: pages(before), tabBarItemsAttributes: attributes(before))
                show(controller)
                let tabs = (controller.viewControllers ?? []).filter { !$0.cyl_isPlaceholder }
                controller.selectedViewController = tabs[min(1, tabs.count - 1)]
                spin(controller)
                let replacement = pages(after)
                controller.tabBarItemsAttributes = attributes(after)
                controller.viewControllers = replacement
                spin(controller)
                let all = controller.viewControllers ?? []
                XCTAssertEqual(all.filter { !isSlot(controller, $0) }, replacement, name)
                XCTAssertEqual(controller.tabBar.items?.count, all.count, name)
                XCTAssertTrue(replacement.contains { $0 === controller.selectedViewController }, name)
            }
        }
    }

    private func plainReleasesItsPage(emptied: Bool) -> Bool {
        weak var old: UIViewController?
        var controller: UITabBarController?
        autoreleasepool {
            let plain = shownPlainController(pages(3), selected: 1)
            old = plain.selectedViewController
            controller = plain
            plain.viewControllers = emptied ? nil : pages(3)
            spin(plain)
        }
        autoreleasepool { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3)) }
        XCTAssertNotNil(controller)
        return old == nil
    }

    /// [EN] A replaced page that was selected is not kept alive by the controller. [CN] 被替换掉的选中页面不会被控制器继续持有。
    func testTheReplacedSelectedPageIsReleased() {
        eachStyle { style in
            let changes: [(String, (CYLTabBarController) -> Void)] = [
                ("new tabs", { $0.viewControllers = self.pages(3) }),
                ("nil", { $0.viewControllers = nil }),
            ]
            for (change, apply) in changes {
                weak var old: UIViewController?
                var controller: CYLTabBarController?
                autoreleasepool {
                    let shown = shownController(3, selected: 1)
                    old = shown.selectedViewController
                    controller = shown
                    apply(shown)
                    spin(shown)
                }
                autoreleasepool { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3)) }
                XCTAssertNotNil(controller, style)
                // [EN] A plain controller is the reference: UIKit itself may hold the page. [CN] 以原生控制器为参照：UIKit 自身可能持有页面。
                guard change == "nil" else {
                    XCTAssertNil(old, "\(style), \(change)")
                    continue
                }
                let plain = plainReleasesItsPage(emptied: true)
                if plain {
                    XCTAssertNil(old, "\(style), \(change)")
                } else {
                    // [EN] UIKit keeps the page here: the library itself must still have dropped its tabs.
                    // [CN] 此处 UIKit 仍持有页面：库自身必须已丢弃其 Tab。
                    XCTAssertTrue(controller?.viewControllers?.isEmpty ?? true, "\(style), \(change)")
                }
            }
            weak var removed: UIViewController?
            var controller: CYLTabBarController?
            autoreleasepool {
                let shown = pageController(["p0", "p1", "p2"], context: "cyl-released-\(style)", selected: 2)
                removed = shown.selectedViewController
                controller = shown
                shown.reloadTabBarItems(withAttributes: ["p0", "p1"].map(pageTab))
                spin(shown)
            }
            autoreleasepool { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3)) }
            XCTAssertNotNil(controller, style)
            XCTAssertNil(removed, "\(style), reload")
        }
    }

    /// [EN] A page whose `viewDidLoad` completes another, still loading, page: the other page arrives afterwards.
    /// [CN] 页面的 `viewDidLoad` 完成了另一个仍在加载的页面：该页面随后到达。
    func testAPageCompletedWhileUIKitTakesTheTabsArrives() throws {
        try eachStyle { style in
            let identifiers = (0..<2).map { "cyl-completed-\(style)-\($0)" }
            var deliver: ((UIViewController?) -> Void)?
            CYLTabBarPageRegistry.shared.register({ _, _ in UIViewController() }, forPageIdentifier: identifiers[0])
            CYLTabBarPageRegistry.shared.register(asyncFactory: { _, completion in
                deliver = completion
                return nil
            }, forPageIdentifier: identifiers[1])
            let items = identifiers.map { [cylTabBarItemPageIdentifier: $0, cylTabBarItemTitle: $0] as [String: Any] }
            let controller = CYLTabBarController(configuration: [cylTabBarControllerTabBarItemsAttributes: items])
            show(controller)
            let placeholder = try XCTUnwrap(controller.viewControllers?.last, style)
            let first = CYLReplacedTabsLoadingPage()
            let page = UIViewController()
            first.onLoad = { deliver?(page) }
            controller.viewControllers = [first, placeholder]
            spin(controller)
            XCTAssertEqual(controller.viewControllers, [first, page], style)
            XCTAssertEqual(controller.tabBar.items?.count, 2, style)
        }
    }

    /// [EN] Replacing one page or reloading while UIKit takes an assignment changes nothing.
    /// [CN] UIKit 接收赋值期间替换单个页面或重新加载，不做任何改动。
    func testAReplaceOrAReloadWhileUIKitTakesTheTabsChangesNothing() {
        eachStyle { style in
            for reloads in [false, true] {
                let name = "\(style), \(reloads ? "reload" : "replace")"
                let controller = shownController(3)
                let page = CYLReplacedTabsLoadingPage()
                let tabs = [page] + pages(2)
                var replaced: Bool?
                var calls = 0
                page.onLoad = { [weak controller] in
                    calls += 1
                    if reloads {
                        controller?.reloadTabBarItems(withAttributes: self.attributes(2))
                    } else {
                        replaced = controller?.replaceViewController(at: 1, with: UIViewController())
                    }
                }
                controller.viewControllers = tabs
                spin(controller)
                XCTAssertEqual(calls, 1, name)
                if !reloads {
                    XCTAssertEqual(replaced, false, name)
                }
                XCTAssertEqual(controller.viewControllers, tabs, name)
                XCTAssertEqual(controller.tabBarItemsAttributes.count, 3, name)
                XCTAssertEqual(controller.tabBar.items?.count, 3, name)
            }
        }
    }

    /// [EN] A reload that loses the selected tab, and a failed asynchronous page, never select the plus slot, with a plus
    ///      button with and without its own page.
    /// [CN] 丢失选中 Tab 的 reload 与加载失败的异步页面都不会选中 PlusButton slot（PlusButton 有无自己的页面均如此）。
    func testTheLibraryNeverSelectsThePlusSlot() throws {
        for ownPage in [false, true] {
            CYLPlusButton.remove()
            if ownPage {
                CYLReplacedTabsPagePlusButton.register()
            } else {
                CYLReplacedTabsPlusButton.register()
            }
            try eachStyle { style in
                let name = "\(style), own page \(ownPage)"
                let controller = pageController(["p0", "p1"], context: "cyl-slot-\(style)-\(ownPage)", selected: 0)
                let tabs = (controller.viewControllers ?? []).filter { !isSlot(controller, $0) }
                controller.selectedViewController = tabs.last
                spin(controller)
                controller.reloadTabBarItems(withAttributes: [pageTab("p0")])
                spin(controller)
                let selected = try XCTUnwrap(controller.selectedViewController, name)
                XCTAssertFalse(isSlot(controller, selected), "reload, \(name)")

                let identifiers = (0..<2).map { "cyl-failed-\(style)-\(ownPage)-\($0)" }
                var deliver: ((UIViewController?) -> Void)?
                CYLTabBarPageRegistry.shared.register(asyncFactory: { _, completion in
                    deliver = completion
                    return nil
                }, forPageIdentifier: identifiers[0])
                CYLTabBarPageRegistry.shared.register({ _, _ in UIViewController() }, forPageIdentifier: identifiers[1])
                let items = identifiers.map { [cylTabBarItemPageIdentifier: $0, cylTabBarItemTitle: $0] as [String: Any] }
                let failing = CYLTabBarController(configuration: [cylTabBarControllerTabBarItemsAttributes: items])
                show(failing)
                let loading = (failing.viewControllers ?? []).first { !isSlot(failing, $0) }
                failing.selectedViewController = loading
                spin(failing)
                let fail = try XCTUnwrap(deliver, name)
                fail(nil)
                spin(failing)
                let shown = try XCTUnwrap(failing.selectedViewController, name)
                XCTAssertFalse(isSlot(failing, shown), "failed page, \(name)")
            }
        }
    }

    /// [EN] FlatDesign keeps its own selected index: a failed asynchronous page does not select the plus slot there either.
    /// [CN] 扁平样式自己保存选中下标：加载失败的异步页面在该样式下同样不会选中 PlusButton slot。
    func testAFailedPageInFlatDesignDoesNotSelectThePlusSlot() throws {
        if NSClassFromString("CYLFlatDesignTabBar") == nil { throw XCTSkip("FlatDesign is not compiled into this target") }
        CYLReplacedTabsPlusButton.register()
        let identifiers = (0..<2).map { "cyl-flat-failed-\($0)" }
        var deliver: ((UIViewController?) -> Void)?
        CYLTabBarPageRegistry.shared.register(asyncFactory: { _, completion in
            deliver = completion
            return nil
        }, forPageIdentifier: identifiers[0])
        CYLTabBarPageRegistry.shared.register({ _, _ in UIViewController() }, forPageIdentifier: identifiers[1])
        let items = identifiers.map { [cylTabBarItemPageIdentifier: $0, cylTabBarItemTitle: $0] as [String: Any] }
        let controller = CYLTabBarController(configuration: [cylTabBarControllerTabBarItemsAttributes: items,
                                                             cylTabBarControllerStyleType: "flatDesign"])
        show(controller)
        let loading = try XCTUnwrap((controller.viewControllers ?? []).first { !isSlot(controller, $0) })
        controller.selectedViewController = loading
        spin(controller)
        let fail = try XCTUnwrap(deliver)
        fail(nil)
        spin(controller)
        let tabs = try XCTUnwrap(controller.viewControllers)
        XCTAssertTrue(tabs.indices.contains(controller.selectedIndex))
        if tabs.indices.contains(controller.selectedIndex) {
            XCTAssertFalse(isSlot(controller, tabs[controller.selectedIndex]))
        }
    }

    /// [EN] The recorder counts: new tabs report nothing; a selection in code, a reload and a replaced page report, as the
    ///      changelog says (twice on Liquid Glass, as before this change).
    /// [CN] 记录器能计数：换 Tab 不上报；代码选中、reload 与替换单个页面会上报，与更新日志一致（液态玻璃下上报两次，改动前就是如此）。
    func testWhatIsReportedAfterNewTabs() {
        eachStyle { style in
            let controller = shownController(3)
            controller.viewControllers = pages(3)
            spin(controller)
            XCTAssertEqual(recorder.selections, 0, "\(style), new tabs")
            controller.selectedIndex = 1
            spin(controller)
            XCTAssertGreaterThan(recorder.selections, 0, "\(style), selectedIndex")
            recorder.selections = 0
            controller.reloadTabBarItems(withAttributes: attributes(3))
            spin(controller)
            XCTAssertGreaterThan(recorder.selections, 0, "\(style), reload")
            recorder.selections = 0
            XCTAssertTrue(controller.replaceViewController(at: 1, with: UIViewController()), style)
            spin(controller)
            XCTAssertGreaterThan(recorder.selections, 0, "\(style), replace")
        }
    }

    /// [EN] A refused tap changes nothing, with five tabs and a plus button (more than five view controllers), with and
    ///      without the plus button's own page.
    /// [CN] 五个 Tab 加 PlusButton（超过五个视图控制器）时，拒绝点击不改变任何状态；PlusButton 有无自己的页面均如此。
    func testARefusedTapWithFiveTabsAndAPlusButton() throws {
        for ownPage in [false, true] {
            CYLPlusButton.remove()
            if ownPage {
                CYLReplacedTabsPagePlusButton.register()
            } else {
                CYLReplacedTabsPlusButton.register()
            }
            try eachStyle { style in
                let name = "\(style), own page \(ownPage)"
                let controller = shownController(5)
                let selected = try XCTUnwrap(controller.selectedViewController, name)
                XCTAssertEqual(controller.selectedIndex, 0, name)
                recorder.refuses = true
                let tap = NSSelectorFromString("_didSelectButtonForItem:")
                guard controller.tabBar.responds(to: tap) else {
                    tapEntryMissing = true
                    return
                }
                let tabs = controller.viewControllers ?? []
                let items = try XCTUnwrap(controller.tabBar.items, name)
                let target = try XCTUnwrap(tabs.indices.last { !isSlot(controller, tabs[$0]) && items.indices.contains($0) }, name)
                controller.tabBar.perform(tap, with: items[target])
                spin(controller)
                XCTAssertTrue(controller.selectedViewController === selected, name)
                XCTAssertEqual(controller.selectedIndex, 0, name)
                XCTAssertEqual(recorder.shouldSelectCalls, 1, "the tap did not arrive, \(name)")
                XCTAssertEqual(recorder.selections, 0, name)
            }
        }
        try skipIfTapsWereNotSent()
    }

    /// [EN] With a plus button that has its own page, new pages are on the bar and the plus page stays closed.
    /// [CN] PlusButton 有自己的页面时，新页面出现在 TabBar 上，PlusButton 页面不会打开。
    func testNewPagesWithAPlusButtonPageAreOnTheBar() {
        CYLReplacedTabsPagePlusButton.register()
        eachStyle { style in
            // [EN] Liquid Glass puts the slot in the middle whatever the index: with one tab, on place 0, selected at launch.
            // [CN] 液态玻璃不论下标都把 slot 放在中间：只有一个 Tab 时位于第 0 位，启动时即选中。
            for count in [1, 2, 4] where count > 1 || style == "classic" {
                let name = "\(style), \(count)"
                let controller = shownController(count)
                let items = controller.tabBar.items?.count ?? 0
                let replacement = pages(count)
                controller.viewControllers = replacement
                spin(controller)
                XCTAssertEqual(controller.tabBar.items?.count, items, name)
                XCTAssertTrue(replacement.contains { $0 === controller.selectedViewController }, name)
                XCTAssertEqual(recorder.selections, 0, name)
            }
        }
    }

    /// [EN] A plus button page on the first place: the controller is made and each tab keeps its own title and image.
    /// [CN] PlusButton 页面位于第一个位置：控制器可以创建，每个 Tab 保留自己的标题和图片。
    func testAPlusButtonPageOnTheFirstPlaceKeepsEachTabsEntry() {
        CYLReplacedTabsFirstPagePlusButton.register()
        eachStyle { style in
            checkPlusPageTabs(3, style)
        }
    }

    /// [EN] The same without an index: the plus page of a bar with one tab is on the first place.
    /// [CN] 不声明下标时同样如此：只有一个 Tab 时 PlusButton 页面位于第一个位置。
    func testAOneTabBarWithAPlusButtonPageKeepsItsEntry() {
        CYLReplacedTabsUnplacedPagePlusButton.register()
        eachStyle { style in
            checkPlusPageTabs(1, style)
        }
    }

    private func checkPlusPageTabs(_ count: Int, _ name: String) {
        let widths = (0..<count).map { CGFloat(20 + $0) }
        let entries: [[String: Any]] = widths.enumerated().map { index, width in
            let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: 20)).image { _ in
                // [EN] Nothing is drawn: only the width is checked. [CN] 不绘制任何内容：只检查宽度。
            }
            return [cylTabBarItemTitle: "T\(index)", cylTabBarItemImage: image]
        }
        let controller = CYLTabBarController(viewControllers: pages(count), tabBarItemsAttributes: entries)
        show(controller)
        let tabs = (controller.viewControllers ?? []).filter { !isSlot(controller, $0) }
        XCTAssertEqual(tabs.map { $0.tabBarItem.title ?? "" }, (0..<count).map { "T\($0)" }, name)
        XCTAssertEqual(tabs.map { $0.tabBarItem.image?.size.width ?? 0 }, widths, name)
    }

    /// [EN] Classic bar of the system: UIKit may keep a tab's button and rebuild the views in it when the tabs change. Nothing
    ///      is simulated: the badge on the kept tab's button stays the item's badge, with a template and an original icon.
    /// [CN] 系统的经典 TabBar：Tab 改变时 UIKit 可能保留按钮但重建其中的视图。这里不做任何模拟：保留下来的 Tab 按钮上的角标仍是
    ///      item 的角标，模板图标与原色图标都一样。
    ///      [EN] The badge view itself may be made anew (`cylMoveBadgeToCurrentTabButton`), so its identity is not compared
    ///      with the one before the change. [CN] 角标视图本身可能重新创建，因此不与改变之前的视图比较是否为同一对象。
    func testTheBadgeOfAKeptClassicTabStaysTheItemsBadge() throws {
        CYLUtils.liquidGlassActiveOverride = false
        let star = try XCTUnwrap(UIImage(systemName: "star"))
        let changes: [(String, (CYLTabBarController) -> Void)] = [
            ("the same tabs", { let tabs = $0.viewControllers; $0.viewControllers = tabs }),
            ("another third tab", { $0.viewControllers = Array(($0.viewControllers ?? []).prefix(2)) + self.pages(1) }),
            ("replaceViewController", { _ = $0.replaceViewController(at: 2, with: UIViewController()) }),
        ]
        for (icon, image) in [("template", star.withRenderingMode(.alwaysTemplate)), ("original", star.withRenderingMode(.alwaysOriginal))] {
            for (change, apply) in changes {
                let name = "\(icon) icon, \(change)"
                let controller = CYLTabBarController(viewControllers: pages(3), tabBarItemsAttributes: (0..<3).map {
                    [cylTabBarItemTitle: "T\($0)", cylTabBarItemImage: image]
                })
                show(controller)
                try XCTSkipUnless(views(controller.tabBar).contains { NSStringFromClass(type(of: $0)) == "UITabBarButton" },
                                  "the bar of this system is not the classic one")
                let page = try XCTUnwrap(controller.viewControllers?[1])
                page.cyl_showBadgeValue("5", animationType: .none)
                spin(controller)
                XCTAssertNotNil(page.tabBarItem.cyl_badge, name)
                apply(controller)
                spin(controller)
                let shown = views(controller.tabBar).filter { ($0 as? CYLBadgeTextDisplaying)?.text == "5" && !$0.isHidden }
                let button = try XCTUnwrap(page.tabBarItem.cyl_tabButton, name)
                XCTAssertEqual(shown.count, 1, "\(name): badges on the bar")
                XCTAssertTrue(shown.first === page.tabBarItem.cyl_badge, "\(name): the badge on the bar is not the item's badge")
                XCTAssertTrue(shown.first?.isDescendant(of: button) == true, "\(name): the badge is not on the tab's button")
            }
        }
    }

    private func views(_ root: UIView) -> [UIView] { [root] + root.subviews.flatMap { views($0) } }

    private func iconAttributes(_ count: Int) throws -> [[String: Any]] {
        let star = try XCTUnwrap(UIImage(systemName: "star"))
        return (0..<count).map { [cylTabBarItemTitle: "T\($0)", cylTabBarItemImage: star] }
    }

    /// [EN] A badge "5" on `page`, the same tabs assigned again, then the view that holds the badge taken off its tab
    ///      button, as when UIKit rebuilds the button's views. The move of the badge is still pending.
    /// [CN] 在 `page` 上显示角标 "5"，再次赋相同的 Tab，然后把承载角标的视图从 Tab 按钮上移除，模拟 UIKit 重建按钮内的视图。
    ///      此时角标移动尚未执行。
    private func assignAgainAndDropTheBadgeView(_ controller: CYLTabBarController, _ page: UIViewController) throws {
        page.cyl_showBadgeValue("5", animationType: .none)
        spin(controller)
        let host = try XCTUnwrap(page.cyl_badge?.superview, "no badge view")
        let tabs = controller.viewControllers
        controller.viewControllers = tabs
        host.removeFromSuperview()
    }

    /// [EN] A clear reaches the view remembered for a badge move, so the move cannot bring the badge back. The remembered
    ///      view is a separate one here, as after UIKit has rebuilt the button's views.
    /// [CN] 清除操作会作用到为角标移动而记录的视图，移动因此无法让角标复现。这里记录的是一个独立的视图，相当于 UIKit 重建
    ///      按钮内视图之后的情形。
    func testAClearReachesTheRememberedBadgeView() {
        let item = UITabBarItem()
        let kept = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        kept.cyl_showBadgeValue("5", animationType: .none)
        XCTAssertEqual(kept.cyl_badge?.isHidden, false, "no badge to clear")
        // [EN] The library's key for the remembered view: the selector itself. [CN] 库记住该视图所用的 key：selector 本身。
        let keptKey = unsafeBitCast(NSSelectorFromString("cyl_rememberBadgeHostIfNeeded"), to: UnsafeRawPointer.self)
        objc_setAssociatedObject(item, keptKey, kept, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        item.cyl_clearBadge()
        XCTAssertEqual(kept.cyl_badge?.isHidden, true, "the remembered badge was not cleared")
    }

    /// [EN] A shown classic bar where the tab at index 1 still has a move pending: the remembered view, a separate one as after
    ///      UIKit has rebuilt the button's views, holds the badge "5".
    /// [CN] 已显示的经典 TabBar，下标 1 的 Tab 还有未执行的移动：记录的视图（独立的视图，相当于 UIKit 重建按钮内视图之后）持有
    ///      角标 "5"。
    private func barWithAPendingMove() throws -> (CYLTabBarController, UITabBarItem) {
        CYLUtils.liquidGlassActiveOverride = false
        let controller = CYLTabBarController(viewControllers: pages(3), tabBarItemsAttributes: try iconAttributes(3))
        show(controller)
        let item = try XCTUnwrap(controller.viewControllers?[1].tabBarItem)
        let kept = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        kept.cyl_showBadgeValue("5", animationType: .none)
        // [EN] The library's key for the remembered view: the selector itself. [CN] 库记住该视图所用的 key：selector 本身。
        let keptKey = unsafeBitCast(NSSelectorFromString("cyl_rememberBadgeHostIfNeeded"), to: UnsafeRawPointer.self)
        objc_setAssociatedObject(item, keptKey, kept, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return (controller, item)
    }

    private func badgesShown(_ controller: CYLTabBarController) -> Int {
        views(controller.tabBar).filter { ($0 as? CYLBadgeTextDisplaying)?.text == "5" && !$0.isHidden }.count
    }

    /// [EN] A badge option set through the item while the move is still pending is not overwritten by the move.
    /// [CN] 移动尚未执行时通过 item 设置的角标选项不会被移动覆盖。
    func testAnItemOptionSetBeforeAPendingMoveStays() throws {
        let (controller, item) = try barWithAPendingMove()
        item.cyl_badgeBackgroundColor = .green
        item.cylMoveBadgeToCurrentTabButtonIfNeeded()
        XCTAssertEqual(badgesShown(controller), 1, "the badge did not move")
        XCTAssertEqual(item.cyl_badgeBackgroundColor, .green, "the move overwrote the new color")
    }

    /// [EN] A clear sent to the tab button while the move is still pending stays: the move does not bring the badge back.
    /// [CN] 移动尚未执行时发给 Tab 按钮的清除保持有效：移动不会让角标复现。
    func testAClearOnTheTabButtonBeforeAPendingMoveStays() throws {
        let (controller, item) = try barWithAPendingMove()
        try XCTUnwrap(item.cyl_tabButton, "no tab button").cyl_clearBadge()
        item.cylMoveBadgeToCurrentTabButtonIfNeeded()
        XCTAssertEqual(badgesShown(controller), 0, "the cleared badge came back")
    }

    /// [EN] A tab whose page is a navigation controller: a query leaves the badge where it is, and the next call that
    ///      changes the badge moves it first.
    /// [CN] 页面是导航控制器的 Tab：查询不移动角标，下一次改变角标的调用先移动它。
    func testOnlyAChangeMovesTheBadgeOfANavigationTab() throws {
        CYLUtils.liquidGlassActiveOverride = false
        let navigation = (0..<3).map { _ in UINavigationController(rootViewController: UIViewController()) }
        let controller = CYLTabBarController(viewControllers: navigation, tabBarItemsAttributes: try iconAttributes(3))
        show(controller)
        let page = try XCTUnwrap(controller.viewControllers?[1])
        try assignAgainAndDropTheBadgeView(controller, page)
        let shown = { self.views(controller.tabBar).filter { ($0 as? CYLBadgeTextDisplaying)?.text == "5" && !$0.isHidden }.count }
        _ = page.cyl_isShowBadge()
        _ = page.cyl_badgeFont
        XCTAssertEqual(shown(), 0, "a query moved the badge")
        page.cyl_resumeBadge()
        XCTAssertEqual(shown(), 1, "the badge did not move")
    }

    /// [EN] A controller shown empty gets its first tabs later: they are on the bar and the first page is on screen.
    /// [CN] 显示时为空的控制器稍后才获得第一批 Tab：TabBar 上有这些 Tab，第一个页面显示在屏幕上。
    func testFirstTabsArrivingOnScreenAreOnTheBar() {
        eachStyle { style in
            for (count, plus) in [(3, false), (8, false), (3, true)] {
                let name = "\(style), \(count), plus \(plus)"
                CYLPlusButton.remove()
                if plus {
                    CYLReplacedTabsPlusButton.register()
                }
                let controller = CYLTabBarController()
                show(controller)
                controller.tabBarItemsAttributes = attributes(count)
                let first = pages(count)
                controller.viewControllers = first
                spin(controller)
                // [EN] In the classic style a plus button without a page has no tab. [CN] 经典样式中没有页面的 PlusButton 不占 Tab。
                XCTAssertEqual(controller.tabBar.items?.count, plus && style != "classic" ? count + 1 : min(count, 5), name)
                XCTAssertTrue(controller.selectedViewController === first[0], name)
                XCTAssertNotNil(first[0].viewIfLoaded?.window, name)
            }
        }
    }

    /// [EN] The page names a parent that does not have it as a child. [CN] 页面的父控制器并未将其作为子控制器。
    private func isOrphan(_ page: UIViewController) -> Bool {
        guard let parent = page.parent else { return false }
        return !parent.children.contains(page)
    }

    private func parentType(of page: UIViewController) -> String {
        guard let parent = page.parent else { return "" }
        return "\(type(of: parent))"
    }

    /// [EN] Kept when the test below fails, so that the failure does not end the process. [CN] 下面的测试失败时保留，避免进程崩溃。
    private static var orphaned: [AnyObject] = []

    /// [EN] With more than five tabs UIKit leaves a dropped page naming the controller as its parent. A page that outlives
    ///      the controller then messages freed memory when it is released.
    /// [CN] 超过五个 Tab 时，UIKit 让被丢弃的页面仍以控制器为父控制器。页面比控制器活得久时，释放页面会访问已释放的内存。
    func testAReplacedPageDoesNotKeepTheControllerAsParent() {
        eachStyle { style in
            for (selected, after) in [(0, 3), (6, 3), (0, 8), (6, 8)] {
                let name = "\(style), 8 tab \(selected) to \(after)"
                var dropped: [UIViewController] = []
                autoreleasepool {
                    let controller = shownController(8, selected: selected)
                    dropped = controller.viewControllers ?? []
                    controller.tabBarItemsAttributes = attributes(after)
                    controller.viewControllers = pages(after)
                    spin(controller)
                    for (index, page) in dropped.enumerated() {
                        let orphan = isOrphan(page)
                        XCTAssertFalse(orphan, "\(name), page \(index) keeps \(parentType(of: page))")
                        if orphan {
                            Self.orphaned.append(controller)
                        }
                    }
                    window?.isHidden = true
                    window = nil
                }
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
                autoreleasepool { dropped = [] }
            }
        }
    }

    func testMoreThanFiveTabsAfterNilAreOnTheBar() {
        eachStyle { style in
            let controller = shownController(3)
            controller.viewControllers = nil
            spin(controller)
            controller.tabBarItemsAttributes = attributes(8)
            controller.viewControllers = pages(8)
            check(controller, items: 5, selected: 0, style)
        }
    }

    func testReplacingOneViewControllerWithMoreThanFiveTabs() {
        eachStyle { style in
            let controller = shownController(8, selected: 2)
            let page = UIViewController()
            XCTAssertTrue(controller.replaceViewController(at: 2, with: page), style)
            check(controller, items: 5, selected: 2, style)
            XCTAssertTrue(controller.selectedViewController === page, style)
            XCTAssertEqual(controller.viewControllers?.count, 8, style)
        }
    }

    func testThreeTabsGrowingToEightKeepTheFirstPages() {
        eachStyle { style in
            let controller = shownController(3, selected: 2)
            let old = controller.viewControllers ?? []
            let tabs = old + pages(5)
            controller.tabBarItemsAttributes = attributes(8)
            controller.viewControllers = tabs
            check(controller, items: 5, selected: 2, style)
            XCTAssertEqual(controller.viewControllers, tabs, style)
        }
    }

    private func titled(_ count: Int, _ suffix: String) -> [[String: Any]] {
        (0..<count).map { [cylTabBarItemTitle: "T\($0)\(suffix)"] }
    }

    private func titles(_ controller: CYLTabBarController) -> [String] { (controller.tabBar.items ?? []).map { $0.title ?? "" } }

    /// [EN] Tabs assigned in the controller's own `viewDidLoad`, which `init()` runs before the set up, are kept.
    /// [CN] 在控制器自己的 `viewDidLoad`（`init()` 在设置之前执行）中赋的 Tab 会保留。
    func testTabsAssignedInViewDidLoadOfAControllerCreatedEmptyAreKept() {
        eachStyle { style in
            for twice in [false, true] {
                let name = "\(style), twice \(twice)"
                let first = pages(3)
                let second = pages(3)
                CYLAssigningTabsController.onLoad = { controller in
                    controller.tabBarItemsAttributes = self.titled(3, "")
                    controller.viewControllers = first
                    if twice {
                        controller.viewControllers = second
                    }
                }
                let controller = CYLAssigningTabsController()
                show(controller)
                XCTAssertEqual(controller.viewControllers, twice ? second : first, name)
                XCTAssertEqual(titles(controller), ["T0", "T1", "T2"], name)
            }
        }
    }

    /// [EN] Created empty, filled from code: a reload changes the titles and keeps the pages; a reload made before the tabs
    ///      leaves their titles alone.
    /// [CN] 创建时为空、由代码填充：reload 修改标题并保留页面；在赋 Tab 之前的 reload 不影响其标题。
    func testAReloadOfAControllerCreatedEmptyKeepsItsTabs() {
        eachStyle { style in
            for reloadsFirst in [false, true] {
                let name = "\(style), reloads first \(reloadsFirst)"
                let controller = CYLTabBarController()
                let tabs = pages(3)
                if reloadsFirst {
                    controller.reloadTabBarItems(withAttributes: titled(3, ""))
                } else {
                    controller.tabBarItemsAttributes = titled(3, "")
                }
                controller.viewControllers = tabs
                show(controller)
                XCTAssertEqual(titles(controller), ["T0", "T1", "T2"], name)
                controller.reloadTabBarItems(withAttributes: titled(3, "2"))
                spin(controller)
                XCTAssertEqual(controller.viewControllers, tabs, name)
                XCTAssertEqual(titles(controller), ["T02", "T12", "T22"], name)
            }
        }
    }

    /// [EN] A controller created empty still makes its pages from the page IDs of a reload.
    /// [CN] 创建时为空的控制器仍按 reload 中的页面 ID 创建页面。
    func testAReloadWithPageIdentifiersStillMakesThePages() {
        eachStyle { style in
            for filled in [false, true] {
                let name = "\(style), filled \(filled)"
                let identifiers = (0..<2).map { "cyl-empty-\(style)-\(filled)-\($0)" }
                var made: [UIViewController] = []
                for identifier in identifiers {
                    CYLTabBarPageRegistry.shared.register({ _, _ in
                        let page = UIViewController()
                        made.append(page)
                        return page
                    }, forPageIdentifier: identifier)
                }
                let controller = CYLTabBarController()
                if filled {
                    controller.tabBarItemsAttributes = titled(3, "")
                    controller.viewControllers = pages(3)
                }
                show(controller)
                controller.reloadTabBarItems(withAttributes: identifiers.map(pageTab))
                spin(controller)
                XCTAssertEqual(controller.viewControllers, made, name)
                XCTAssertEqual(titles(controller), identifiers, name)
            }
        }
    }

    /// [EN] A plain assignment leaves the app's one-time layout block as it is. [CN] 单纯赋值不重新启用 App 的单次布局 block。
    func testANewAssignmentDoesNotRunTheOneTimeLayoutBlockAgain() {
        eachStyle { style in
            let controller = shownController(3)
            var runs = 0
            controller.setViewDidLayoutSubViewsBlockInvokeOnce(true) { _ in runs += 1 }
            spin(controller)
            let before = runs
            controller.viewControllers = pages(3)
            spin(controller)
            XCTAssertEqual(runs, before, style)
        }
    }

    /// [EN] Tabs assigned while UIKit takes an earlier assignment (from a page's `viewDidLoad` or `viewWillAppear`) are
    ///      ignored: a plain `UITabBarController` crashes there. The earlier assignment stays whole.
    /// [CN] UIKit 接收上一次赋值期间（在页面的 `viewDidLoad` 或 `viewWillAppear` 中）再赋的 Tab 会被忽略：原生 `UITabBarController`
    ///      在此处崩溃。上一次赋值保持完整。
    func testAnAssignmentMadeWhileUIKitTakesTheTabsIsIgnored() {
        eachStyle { style in
            for count in [3, 8] {
                for inViewDidLoad in [true, false] {
                    let name = "\(style), \(count) tabs, \(inViewDidLoad ? "viewDidLoad" : "viewWillAppear")"
                    let controller = shownController(3)
                    let inner = pages(2)
                    let page = CYLReplacedTabsLoadingPage()
                    let tabs = [page] + pages(count - 1)
                    var calls = 0
                    let assign: () -> Void = { [weak controller] in
                        calls += 1
                        controller?.viewControllers = inner
                    }
                    if inViewDidLoad {
                        page.onLoad = assign
                    } else {
                        page.onWillAppear = assign
                    }
                    controller.tabBarItemsAttributes = attributes(count)
                    controller.viewControllers = tabs
                    spin(controller)
                    XCTAssertEqual(calls, 1, name)
                    XCTAssertEqual(controller.viewControllers, tabs, name)
                    XCTAssertEqual(controller.tabBar.items?.count, min(count, 5), name)
                    XCTAssertEqual((controller.tabBar as UITabBar).cyl_tabbarItemsCount, UInt(count), name)
                    XCTAssertTrue(controller.selectedViewController === page, name)
                }
            }
        }
    }

    /// [EN] An asynchronous page arriving for the selected tab takes its place: the tab stays selected, the bar stays, and
    ///      nothing is reported: nobody tapped.
    /// [CN] 异步页面到达选中的 Tab 后取代占位：该 Tab 保持选中，TabBar 不变；没有点击，因此不上报。
    func testAPageArrivingForTheSelectedTabKeepsTheBar() {
        eachStyle { style in
            let identifiers = (0..<3).map { "cyl-arriving-\(style)-\($0)" }
            var deliver: ((UIViewController?) -> Void)?
            for identifier in identifiers.prefix(2) {
                CYLTabBarPageRegistry.shared.register({ _, _ in UIViewController() }, forPageIdentifier: identifier)
            }
            CYLTabBarPageRegistry.shared.register(asyncFactory: { _, completion in
                deliver = completion
                return nil
            }, forPageIdentifier: identifiers[2])
            let items = identifiers.map { [cylTabBarItemPageIdentifier: $0, cylTabBarItemTitle: $0] as [String: Any] }
            let controller = CYLTabBarController(configuration: [cylTabBarControllerTabBarItemsAttributes: items])
            show(controller)
            controller.selectedIndex = 2
            spin(controller)
            recorder = CYLReplacedTabsRecorder()
            controller.delegate = recorder
            let page = UIViewController()
            XCTAssertNotNil(deliver, style)
            deliver?(page)
            spin(controller)
            check(controller, items: 3, selected: 2, style)
            XCTAssertTrue(controller.selectedViewController === page, style)
            XCTAssertEqual(recorder.selections, 0, style)
            XCTAssertEqual(recorder.animatorRequests, 0, style)
        }
    }

    func testReplacingOneViewControllerKeepsTheBar() throws {
        try eachStyle { style in
            for (selected, replaced) in [(2, 2), (2, 0), (0, 1)] {
                let name = "\(style), tab \(selected), replace \(replaced)"
                let controller = shownController(3, selected: selected)
                XCTAssertTrue(controller.replaceViewController(at: UInt(replaced), with: UIViewController()), name)
                check(controller, items: 3, selected: selected, name)
                try checkTap(controller, name)
            }
        }
        try skipIfTapsWereNotSent()
    }

    func testReloadedTabsAreOnTheBar() throws {
        try eachStyle { style in
            for selected in [0, 2] {
                let controller = shownController(3, selected: selected)
                controller.reloadTabBarItems(withAttributes: attributes(3))
                check(controller, items: 3, selected: selected, "\(style), reload, tab \(selected)")
                try checkTap(controller, "\(style), reload")
            }
        }
        try skipIfTapsWereNotSent()
    }

    func testAssignedBeforeTheViewIsLoaded() throws {
        try eachStyle { style in
            let controller = CYLTabBarController(viewControllers: pages(3), tabBarItemsAttributes: attributes(3))
            controller.viewControllers = pages(3)
            show(controller)
            check(controller, items: 3, selected: 0, "\(style), before the view")
            try checkTap(controller, "\(style), before the view")
        }
        try skipIfTapsWereNotSent()
    }

    /// [EN] With a plus button the bar has the items it had after the first assignment. [CN] 有 PlusButton 时，item 数量与首次赋值后相同。
    func testNewPagesWithAPlusButtonAreOnTheBar() {
        CYLReplacedTabsPlusButton.register()
        eachStyle { style in
            // [EN] One, two and four tabs fold nothing with the symmetric layout either. [CN] 一、二、四个 Tab 在对称布局下也不折叠。
            for (count, symmetric) in [1, 2, 4].flatMap({ [($0, false), ($0, true)] }) {
                for same in [false, true] {
                    CYLReplacedTabsPlusButton.keepsSymmetric = symmetric
                    let name = "\(style), plus button, \(count), same \(same), symmetric \(symmetric)"
                    let controller = shownController(count)
                    let items = controller.tabBar.items?.count ?? 0
                    XCTAssertGreaterThan(items, 0, name)
                    // [EN] With one tab in Liquid Glass the first assignment leaves the placeholder, which comes first, selected;
                    //      the next one selects the tab. [CN] 液态玻璃下只有一个 Tab 时，首次赋值后选中的是排在前面的占位；
                    //      再次赋值后选中该 Tab。
                    let selected = controller.selectedViewController?.cyl_isPlaceholder == true ? 1 : controller.selectedIndex
                    controller.viewControllers = same ? controller.viewControllers : pages(count)
                    check(controller, items: items, selected: selected, name)
                    XCTAssertEqual(recorder.selections, 0, name)
                }
            }
        }
    }
}

/// [EN] Counts what an app's delegate receives. [CN] 统计 App 代理收到的调用。
final class CYLReplacedTabsRecorder: NSObject, CYLTabBarControllerDelegate {
    var selections = 0
    var animatorRequests = 0
    var refuses = false
    var shouldSelectCalls = 0

    func tabBarController(_: UITabBarController, shouldSelect _: UIViewController) -> Bool {
        shouldSelectCalls += 1
        return !refuses
    }

    func tabBarController(_: CYLTabBarController, didSelect _: UIControl) {
        selections += 1
    }

    func tabBarController(_: UITabBarController, animationControllerForTransitionFrom _: UIViewController,
                          to _: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        animatorRequests += 1
        return nil
    }
}

/// [EN] A controller that lets a test assign tabs in its `viewDidLoad`. [CN] 供测试在其 `viewDidLoad` 中赋 Tab 的控制器。
final class CYLAssigningTabsController: CYLTabBarController {
    static var onLoad: ((CYLTabBarController) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        let load = Self.onLoad
        Self.onLoad = nil
        load?(self)
    }
}

/// [EN] A page that does something when its view loads. [CN] view 加载时执行操作的页面。
final class CYLReplacedTabsLoadingPage: UIViewController {
    var onLoad: (() -> Void)?
    var onWillAppear: (() -> Void)?

    var appearances = 0

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        appearances += 1
        onWillAppear?()
        onWillAppear = nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        onLoad?()
        onLoad = nil
    }
}

/// [EN] A plus button without its own page. These tests are about the tabs UIKit replaces, so no tab folds into "More",
///      unless a test sets `keepsSymmetric`.
/// [CN] 没有自己页面的 PlusButton。这些用例测试由 UIKit 替换的 Tab，因此没有 Tab 收入「更多」，除非用例设置 `keepsSymmetric`。
final class CYLReplacedTabsPlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static var keepsSymmetric = false

    static func keepsTabBarItemsSymmetric() -> Bool { keepsSymmetric }

    static func plusButton() -> Any {
        let button = CYLReplacedTabsPlusButton()
        button.frame = CGRect(x: 0, y: 0, width: 49, height: 49)
        return button
    }
}

/// [EN] A plus button with its own page. [CN] 有自己页面的 PlusButton。
final class CYLReplacedTabsPagePlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static func keepsTabBarItemsSymmetric() -> Bool { false }

    static func plusButton() -> Any {
        let button = CYLReplacedTabsPagePlusButton()
        button.frame = CGRect(x: 0, y: 0, width: 49, height: 49)
        return button
    }

    static func plusChildViewController() -> UIViewController {
        UIViewController()
    }

    static func indexOfPlusButtonInTabBar() -> UInt { 1 }
}

/// [EN] A plus button with its own page and no index. [CN] 有自己页面、未声明下标的 PlusButton。
final class CYLReplacedTabsUnplacedPagePlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static func keepsTabBarItemsSymmetric() -> Bool { false }

    static func plusButton() -> Any {
        let button = CYLReplacedTabsUnplacedPagePlusButton()
        button.frame = CGRect(x: 0, y: 0, width: 49, height: 49)
        return button
    }

    static func plusChildViewController() -> UIViewController {
        UIViewController()
    }
}

/// [EN] A plus button with its own page, on the first place. [CN] 有自己页面、位于第一个位置的 PlusButton。
final class CYLReplacedTabsFirstPagePlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static func keepsTabBarItemsSymmetric() -> Bool { false }

    static func plusButton() -> Any {
        let button = CYLReplacedTabsFirstPagePlusButton()
        button.frame = CGRect(x: 0, y: 0, width: 49, height: 49)
        return button
    }

    static func plusChildViewController() -> UIViewController {
        UIViewController()
    }

    static func indexOfPlusButtonInTabBar() -> UInt { 0 }
}

// MARK: - A cover on the first tab follows the appearance 第一个 Tab 的封面随外观切换

/// [EN] The examples' cover is two image buttons, one over the normal and one over the selected content; both must
///      redraw when the appearance changes while they are on screen.
/// [CN] 示例的封面是两个图片按钮，分别盖在常态内容与选中内容上；显示期间外观切换时两个都必须重绘。
@MainActor
final class CYLTabCoverAppearanceTests: XCTestCase {

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func disc(_ color: UIColor) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 37, height: 37)).image { context in
            color.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 37, height: 37))
        }.withRenderingMode(.alwaysOriginal)
    }

    /// [EN] The red and green of the center pixel as the view draws it now; green tells red from white.
    /// [CN] 视图当前绘制结果中心像素的红、绿分量；绿色分量用于区分红色与白色。
    private func centerRedGreen(_ view: UIView) -> (Int, Int) {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: -view.bounds.midX, y: -view.bounds.midY)
        view.layer.render(in: context)
        return (Int(pixel[0]), Int(pixel[1]))
    }

    private func check(_ makeCover: () -> UIButton, file: StaticString = #filePath, line: UInt = #line) {
        let pages = (0..<3).map { _ in UINavigationController(rootViewController: UIViewController()) }
        let attributes = (0..<3).map { [cylTabBarItemTitle: "Tab \($0)", cylTabBarItemImage: disc(.gray),
                                        cylTabBarItemSelectedImage: disc(.gray)] as [String: Any] }
        let controller = CYLTabBarController(viewControllers: pages, tabBarItemsAttributes: attributes,
                                             styleType: .default, context: "cover-\(UUID().uuidString)")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = .light
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        spin(0.5)
        guard let button = pages[0].cyl_tabButton else {
            return XCTFail("no first tab button", file: file, line: line)
        }
        let covers = [makeCover(), makeCover()]
        button.cylCoverVisiableTabImageViewOrTabButton(true, contentNewView: covers[0], seclectContentNewView: covers[1],
                                                       offset: .zero, show: true, delayIfNeededForSeconds: 0.1,
                                                       completion: nil)
        spin(0.8)
        // [EN] The classic bar has one button for both states, so the library hides the first cover under the second;
        //      Liquid Glass has a selected-state twin and shows both.
        // [CN] 经典 TabBar 的两种状态共用一个按钮，核心将第一个封面隐藏在第二个之下；液态玻璃有选中态副本，两个都显示。
        let visible = covers.filter { !$0.isHidden && !$0.layer.isHidden && $0.alpha > 0 }
        XCTAssertEqual(visible.count, CYLUtils.isLiquidGlassActive() ? 2 : 1, "visible covers", file: file, line: line)
        XCTAssertTrue(visible.contains(covers[1]), "the selected-state cover is visible", file: file, line: line)
        for cover in visible {
            XCTAssertTrue(cover.window === window, "a visible cover is on screen", file: file, line: line)
            XCTAssertEqual(cover.bounds.size, CGSize(width: 37, height: 37), file: file, line: line)
        }
        for (style, expected) in [(UIUserInterfaceStyle.light, 255), (.dark, 100), (.light, 255)] {
            window.overrideUserInterfaceStyle = style
            spin(0.5)
            for (index, cover) in visible.enumerated() {
                let (red, green) = centerRedGreen(cover)
                XCTAssertEqual(red, expected, accuracy: 12, "red, cover \(index) in style \(style.rawValue)",
                               file: file, line: line)
                XCTAssertEqual(green, 0, accuracy: 12, "green, cover \(index) in style \(style.rawValue)",
                               file: file, line: line)
            }
        }
    }

    private func cover(_ image: UIImage?) -> UIButton {
        let cover = UIButton(type: .custom)
        cover.setImage(image, for: .normal)
        cover.frame.size = CGSize(width: 37, height: 37)
        return cover
    }

    private var lightRed: UIColor { UIColor(red: 1, green: 0, blue: 0, alpha: 1) }
    private var darkRed: UIColor { UIColor(red: 100.0 / 255, green: 0, blue: 0, alpha: 1) }

    func testALightAndDarkImagePairFollowsTheAppearance() {
        let pair = UIImage.cylImage(withLight: disc(lightRed), dark: disc(darkRed))
        check { cover(pair) }
    }

    /// [EN] An image whose asset only knows the appearance it was made in, as the original-mode copy of an asset
    ///      catalog image does in an app: asking it for the other appearance returns nothing.
    /// [CN] 资源中只包含创建时外观的图片（应用中资源目录图片的原图渲染副本即如此）：按另一种外观取图得不到结果。
    private func singleAppearance(_ color: UIColor) -> UIImage {
        let asset = UIImageAsset()
        let light = UITraitCollection(userInterfaceStyle: .light)
        asset.register(disc(color), with: light)
        return asset.image(with: light).withRenderingMode(.alwaysOriginal)
    }

    /// [EN] The red of a bitmap's center pixel, -1 without a bitmap. [CN] 位图中心像素的红色分量，没有位图时为 -1。
    private func centerRed(of image: CGImage?) -> Int {
        guard let image, let center = image.cropping(to: CGRect(x: image.width / 2, y: image.height / 2, width: 1, height: 1)) else {
            return -1
        }
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(center, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Int(pixel[0])
    }

    func testAPairKeepsBothImagesWhenASourceKnowsOnlyOneAppearance() {
        let pair = UIImage.cylImage(withLight: singleAppearance(lightRed), dark: singleAppearance(darkRed))
        guard let asset = pair?.imageAsset else {
            return XCTFail("the pair has an asset")
        }
        for (style, expected) in [(UIUserInterfaceStyle.light, 255), (.dark, 100)] {
            let found: UIImage? = asset.image(with: UITraitCollection(userInterfaceStyle: style))
            guard let found else {
                XCTFail("no image for style \(style.rawValue)")
                continue
            }
            // [EN] The stored bitmap: a view would ask the asset again with its own traits.
            // [CN] 直接读取位图：视图会按自身特征重新向资源取图。
            XCTAssertEqual(centerRed(of: found.cgImage), expected, accuracy: 12, "style \(style.rawValue)")
        }
    }

    /// [EN] A view's tint is not enough: on iOS 27.2 a template image inside the tab button is drawn white.
    /// [CN] 仅设置视图着色不够：iOS 27.2 上 Tab 按钮内的模板图片被绘制成白色。
    func testOneTemplateImageWithADynamicTintFollowsTheAppearance() {
        let template = disc(.black).withRenderingMode(.alwaysTemplate)
        let tinted = UIImage.cylImage(withTemplate: template, tintColor: .cylColor(withLight: lightRed, dark: darkRed))
        XCTAssertEqual(tinted?.renderingMode, .alwaysOriginal)
        check { cover(tinted) }
    }
}

/// [EN] A table page, the shape of the gallery in the report: records how UIKit takes it into the stack (issue #906).
/// [CN] 表格页面（与报告中的图库页面形态一致）：记录 UIKit 把它加入栈时的状态（issue #906）。
/// [EN] Records whether animations are enabled when a stack change reaches the navigation controller.
/// [CN] 记录栈变化到达导航控制器时动画是否开启。
private final class CYLAnimationSpyNavigationController: UINavigationController {
    private(set) var enabledAtPush: [Bool] = []
    private(set) var enabledAtPopTo: [Bool] = []
    private(set) var enabledAtPopToRoot: [Bool] = []
    private(set) var barVisibleAtPush: [Bool] = []

    /// [EN] Forgets what building the stack recorded. [CN] 清除构建导航栈时的记录。
    func clearRecords() {
        enabledAtPush = []
        enabledAtPopTo = []
        enabledAtPopToRoot = []
        barVisibleAtPush = []
    }

    override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        enabledAtPush.append(UIView.areAnimationsEnabled)
        barVisibleAtPush.append(tabBarController?.tabBar.isHidden == false)
        super.pushViewController(viewController, animated: animated)
    }

    override func popToViewController(_ viewController: UIViewController, animated: Bool) -> [UIViewController]? {
        enabledAtPopTo.append(UIView.areAnimationsEnabled)
        return super.popToViewController(viewController, animated: animated)
    }

    override func popToRootViewController(animated: Bool) -> [UIViewController]? {
        enabledAtPopToRoot.append(UIView.areAnimationsEnabled)
        return super.popToRootViewController(animated: animated)
    }
}

private final class CYLPushRecordingPage: UITableViewController {
    private(set) var animationsEnabledWhenAdded: Bool?
    private(set) var animationsEnabledAtViewWillAppear: Bool?
    private(set) var animationsEnabledAtViewDidLayoutSubviews: Bool?
    private(set) var animationKeysStartedInViewWillAppear: Int?
    private(set) var hadControllersAtViewDidLoad: Bool?
    /// [EN] Runs once, inside `viewDidAppear`. [CN] 在 `viewDidAppear` 中执行一次。
    var whenAppeared: (() -> Void)?
    private let box = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))

    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent)
        if parent != nil, animationsEnabledWhenAdded == nil { animationsEnabledWhenAdded = UIView.areAnimationsEnabled }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        hadControllersAtViewDidLoad = navigationController != nil && tabBarController != nil
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard animationsEnabledAtViewWillAppear == nil else { return }
        animationsEnabledAtViewWillAppear = UIView.areAnimationsEnabled
        view.addSubview(box)
        UIView.animate(withDuration: 5) { self.box.alpha = 0.5 }
        animationKeysStartedInViewWillAppear = box.layer.animationKeys()?.count ?? 0
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let action = whenAppeared
        whenAppeared = nil
        action?()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if animationsEnabledAtViewDidLayoutSubviews == nil { animationsEnabledAtViewDidLayoutSubviews = UIView.areAnimationsEnabled }
    }
}

/// [EN] Starts animations in its callbacks and keeps the animation keys each start left on the layer (issue #906).
/// [CN] 在回调中启动动画，并记录每次启动后图层上的动画键（issue #906）。
private final class CYLPushAnimatingPage: UIViewController {
    private(set) var animationKeys: [String: [String]] = [:]

    private func animate(_ site: String, _ start: (UIView) -> Void) {
        guard animationKeys[site] == nil else { return }
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        view.addSubview(box)
        start(box)
        animationKeys[site] = box.layer.animationKeys() ?? []
    }

    func fade(_ site: String) {
        animate(site) { box in UIView.animate(withDuration: 5) { box.alpha = 0.5 } }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        fade("viewDidLoad")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        fade("viewWillAppear")
        animate("repeat") { box in
            UIView.animate(withDuration: 5, delay: 0, options: [.repeat, .autoreverse], animations: { box.alpha = 0.5 })
        }
        animate("property animator") { box in
            UIViewPropertyAnimator(duration: 5, curve: .linear) { box.alpha = 0.5 }.startAnimation()
        }
        animate("CABasicAnimation") { box in
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.toValue = 0.5
            animation.duration = 5
            box.layer.add(animation, forKey: "explicit")
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        fade("viewDidAppear")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        fade("viewWillDisappear")
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        fade("viewDidDisappear")
    }
}

private final class CYLPushAnimatingDelegate: NSObject, UINavigationControllerDelegate {
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        (viewController as? CYLPushAnimatingPage)?.fade("willShow")
    }

    func navigationController(_ navigationController: UINavigationController, didShow viewController: UIViewController, animated: Bool) {
        (viewController as? CYLPushAnimatingPage)?.fade("didShow")
    }
}

/**
 [EN] Issue #906: when a push is not animated and hides the tab bar, UIKit can grow the page on screen from the top left corner,
      unless the push runs with animations disabled. These tests pin what prevents it (animations off while UIKit adds the page, and
      no animation started in the callbacks of such a page); `CYLBaseNavigationPushLayoutTests` samples the size on screen. Outside
      such a change, a push keeps animations enabled. The tests of the change itself skip below iOS 27.
 [CN] Issue #906：当 push 不带动画且会隐藏 TabBar 时，UIKit 可能让页面在屏幕上从左上角放大，除非 push 在禁用动画的状态下执行。
      这里固定的是阻止放大的条件（UIKit 添加页面时动画处于关闭状态，这类页面的回调中启动的动画不会执行）；屏幕上的尺寸由
      `CYLBaseNavigationPushLayoutTests` 采样。在这样的变化之外，push 保持动画开启。针对该变化本身的测试在 iOS 27 以下跳过。
 */
@MainActor
final class CYLNonAnimatedPushTests: XCTestCase {

    /// [EN] The growth was measured from iOS 27.0, and the library changes nothing below it.
    /// [CN] 放大现象从 iOS 27.0 起测到，本库在更低版本上不做任何改变。
    private func skipBelowIOS27() throws {
        if #available(iOS 27.0, *) { return }
        throw XCTSkip("the push is unchanged below iOS 27")
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func makeTabBarController(with navigation: UINavigationController,
                                      second: UIViewController? = nil) -> CYLTabBarController {
        CYLTabBarController(viewControllers: [navigation, second ?? UIViewController()],
                            tabBarItemsAttributes: [[cylTabBarItemTitle: "First"], [cylTabBarItemTitle: "Second"]],
                            styleType: .default, context: "push-\(UUID().uuidString)")
    }

    private func show(_ root: UIViewController, _ body: () -> Void) {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = root
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        spin(0.5)
        body()
    }

    private func withTabbedNavigation(_ body: (CYLTabBarController, CYLBaseNavigationController) -> Void) {
        let navigation = CYLBaseNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) { body(controller, navigation) }
    }

    @discardableResult
    private func push(_ navigation: UINavigationController, animated: Bool) -> CYLPushRecordingPage {
        let page = CYLPushRecordingPage(style: .insetGrouped)
        navigation.pushViewController(page, animated: animated)
        XCTAssertTrue(UIView.areAnimationsEnabled, "the push restores animations")
        spin(1)
        return page
    }

    func testNonAnimatedPushThatHidesTheTabBarRunsATablePageWithoutAnimations() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            let page = push(navigation, animated: false)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
            XCTAssertEqual(page.animationsEnabledAtViewWillAppear, false)
            XCTAssertEqual(page.animationsEnabledAtViewDidLayoutSubviews, false)
        }
    }

    /// [EN] An animation started in `viewWillAppear` of such a page does not run. [CN] 这类页面在 `viewWillAppear` 中启动的动画不会执行。
    func testAnimationStartedWhileSuchAPageAppearsDoesNotRun() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(push(navigation, animated: false).animationKeysStartedInViewWillAppear, 0)
        }
    }

    func testNonAnimatedPushBelowIOS27KeepsAnimations() throws {
        if #available(iOS 27.0, *) { throw XCTSkip("from iOS 27 this push runs without animations") }
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(push(navigation, animated: false).animationsEnabledWhenAdded, true)
        }
    }

    /// [EN] The second tab's page is not in a window yet. [CN] 第二个 Tab 的页面尚未进入 window。
    func testNonAnimatedPushRightAfterSwitchingTabRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let second = CYLBaseNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: CYLBaseNavigationController(rootViewController: UIViewController()),
                                              second: second)
        show(controller) {
            controller.selectedIndex = 1
            XCTAssertNil(second.topViewController?.viewIfLoaded?.window)
            XCTAssertEqual(push(second, animated: false).animationsEnabledWhenAdded, false)
        }
    }

    private func setStack(_ navigation: UINavigationController, hidingTheBar: Bool) -> CYLPushRecordingPage {
        let page = CYLPushRecordingPage(style: .insetGrouped)
        page.hidesBottomBarWhenPushed = hidingTheBar
        navigation.setViewControllers([navigation.viewControllers[0], page], animated: false)
        XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
        spin(1)
        return page
    }

    /// [EN] A deep link: the app sets the flag itself. [CN] 深链接场景：App 自行设置该属性。
    func testNonAnimatedSetViewControllersThatHidesTheTabBarRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(setStack(navigation, hidingTheBar: true).animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] `cylPush` from a page of a `CYLBaseNavigationController` stack.
    /// [CN] 在 `CYLBaseNavigationController` 栈中的页面上调用 `cylPush`。
    func testCylPushFromAPageOfTheBaseNavigationControllerRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            let page = CYLPushRecordingPage(style: .insetGrouped)
            page.hidesBottomBarWhenPushed = true
            navigation.viewControllers[0].cylPush(page, animated: false)
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
            XCTAssertEqual(navigation.viewControllers.count, 2)
            spin(1)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] Without `CYLBaseNavigationController`: the app wraps its own `setViewControllers`, called on the navigation controller.
    /// [CN] 不使用 `CYLBaseNavigationController`：App 包裹自己的 `setViewControllers`，在导航控制器上调用。
    func testStackChangeSettingAPlainStackRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            let page = CYLPushRecordingPage(style: .insetGrouped)
            page.hidesBottomBarWhenPushed = true
            navigation.cylPerformStackChange(showing: page, animated: false) {
                navigation.setViewControllers([navigation.viewControllers[0], page], animated: false)
            }
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
            spin(1)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] `cylPush` covers a plain `UINavigationController` without any wrapping by the app.
    /// [CN] `cylPush` 覆盖普通 `UINavigationController`，App 无需自行包裹。
    func testCylPushOnAPlainNavigationControllerRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            let page = CYLPushRecordingPage(style: .insetGrouped)
            page.hidesBottomBarWhenPushed = true
            navigation.cylPush(page, animated: false)
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
            XCTAssertEqual(navigation.viewControllers.count, 2)
            spin(1)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] `CYLBaseNavigationController` wraps the same push again: still exactly one push, whether the app or the library sets the flag.
    /// [CN] `CYLBaseNavigationController` 会再包裹一次同一 push：无论由 App 还是本库设置该属性，都只 push 一次。
    func testCylPushOnTheBaseNavigationControllerPushesOnce() throws {
        try skipBelowIOS27()
        for presetFlag in [true, false] {
            withTabbedNavigation { _, navigation in
                let page = CYLPushRecordingPage(style: .insetGrouped)
                page.hidesBottomBarWhenPushed = presetFlag
                navigation.cylPush(page, animated: false)
                XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
                XCTAssertEqual(navigation.viewControllers.count, 2, "preset flag: \(presetFlag)")
                spin(1)
                XCTAssertEqual(page.animationsEnabledWhenAdded, false, "preset flag: \(presetFlag)")
            }
        }
    }

    /// [EN] The duplicate-page guard stays: a second page of the class on top is not pushed.
    /// [CN] 防重复保护保持不变：与栈顶同类的第二个页面不会被 push。
    func testCylPushStillSkipsAPageOfTheTopClass() {
        withTabbedNavigation { _, navigation in
            let page = CYLPushRecordingPage(style: .insetGrouped)
            page.hidesBottomBarWhenPushed = true
            navigation.cylPush(page, animated: false)
            spin(1)
            navigation.cylPush(CYLPushRecordingPage(style: .insetGrouped), animated: false)
            XCTAssertEqual(navigation.viewControllers.count, 2)
            XCTAssertTrue(navigation.topViewController === page)
        }
    }

    /// [EN] A plain stack of `pages` under a root, with the tab bar visible. A test sets the flag of the page shown next afterwards.
    /// [CN] 根页面之上放置 `pages` 的普通导航栈，TabBar 可见；随后要显示的页面由测试之后再设置该属性。
    private func withSpiedNavigation(_ pages: [UIViewController], _ body: (CYLAnimationSpyNavigationController) -> Void) {
        let navigation = CYLAnimationSpyNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            navigation.setViewControllers([navigation.viewControllers[0]] + pages, animated: false)
            spin(0.5)
            navigation.clearRecords()
            body(navigation)
        }
    }

    private func flaggedPage() -> UIViewController {
        let page = CYLPushRecordingPage(style: .insetGrouped)
        page.hidesBottomBarWhenPushed = true
        return page
    }

    func testCylPushOrPopWithoutACallbackPushesWithoutAnimations() throws {
        try skipBelowIOS27()
        withSpiedNavigation([]) { navigation in
            XCTAssertEqual(navigation.enabledAtPush, [])
            navigation.viewControllers[0].cylPushOrPop(to: flaggedPage(), animated: false, callback: nil)
            XCTAssertEqual(navigation.enabledAtPush, [false])
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
        }
    }

    func testCylPushOrPopThatPushesWithoutSelectingRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        withSpiedNavigation([]) { navigation in
            XCTAssertEqual(navigation.enabledAtPush, [])
            navigation.viewControllers[0].cylPushOrPop(to: flaggedPage(), animated: false) { _, completion in
                completion(false, nil, false, 0)
            }
            spin(1)
            XCTAssertEqual(navigation.enabledAtPush, [false])
        }
    }

    func testCylPushOrPopThatPopsRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let target = CYLPushRecordingPage(style: .insetGrouped)
        let top = UIViewController()
        withSpiedNavigation([target, top]) { navigation in
            target.hidesBottomBarWhenPushed = true
            XCTAssertEqual(navigation.enabledAtPopTo, [])
            top.cylPushOrPop(to: CYLPushRecordingPage(style: .insetGrouped), animated: false) { pages, completion in
                completion(true, pages.first, false, 0)
            }
            spin(1)
            XCTAssertEqual(navigation.enabledAtPopTo, [false])
            XCTAssertTrue(navigation.topViewController === target)
        }
    }

    /// [EN] Selecting a tab pops to a root that hides the bar. [CN] 选中 Tab 时 pop 到隐藏 TabBar 的根页面。
    func testCylPushOrPopThatSelectsATabPopsToARootThatHidesTheBarWithoutAnimations() throws {
        try skipBelowIOS27()
        let top = UIViewController()
        withSpiedNavigation([top]) { navigation in
            navigation.viewControllers[0].hidesBottomBarWhenPushed = true
            XCTAssertEqual(navigation.enabledAtPopToRoot, [])
            top.cylPushOrPop(to: flaggedPage(), animated: false) { _, completion in
                completion(false, nil, true, 0)
            }
            spin(1)
            XCTAssertEqual(navigation.enabledAtPopToRoot, [false])
            // [EN] The push after the pop keeps animations: the bar is already hidden, so no page grows.
            // [CN] pop 之后的 push 保留动画：TabBar 已经隐藏，页面不会放大。
            XCTAssertEqual(navigation.barVisibleAtPush, [false])
            XCTAssertEqual(navigation.enabledAtPush, [true])
        }
    }

    /// [EN] The root shows the bar, so the push after selecting the tab hides a visible bar.
    /// [CN] 根页面显示 TabBar，因此选中 Tab 之后的 push 隐藏的是可见的 TabBar。
    func testCylPushOrPopThatSelectsATabPushesFromAVisibleBarWithoutAnimations() throws {
        try skipBelowIOS27()
        let top = UIViewController()
        withSpiedNavigation([top]) { navigation in
            XCTAssertFalse(navigation.viewControllers[0].hidesBottomBarWhenPushed)
            XCTAssertEqual(navigation.enabledAtPush, [])
            top.cylPushOrPop(to: flaggedPage(), animated: false) { _, completion in
                completion(false, nil, true, 0)
            }
            spin(1)
            XCTAssertEqual(navigation.barVisibleAtPush, [true])
            XCTAssertEqual(navigation.enabledAtPush, [false])
        }
    }

    func testCylPopSelectTabBarChildViewControllerPopsWithoutAnimations() throws {
        try skipBelowIOS27()
        let top = UIViewController()
        withSpiedNavigation([top]) { navigation in
            navigation.viewControllers[0].hidesBottomBarWhenPushed = true
            XCTAssertEqual(navigation.enabledAtPopToRoot, [])
            top.cylPopSelectTabBarChildViewController(at: 0, animated: false)
            XCTAssertEqual(navigation.enabledAtPopToRoot, [false])
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
        }
    }

    /// [EN] A pop to a root that shows the bar keeps animations enabled.
    /// [CN] pop 回显示 TabBar 的根页面时保留动画。
    func testCylPopSelectToARootThatShowsTheBarKeepsAnimations() throws {
        try skipBelowIOS27()
        let top = UIViewController()
        withSpiedNavigation([top]) { navigation in
            XCTAssertFalse(navigation.viewControllers[0].hidesBottomBarWhenPushed)
            XCTAssertEqual(navigation.enabledAtPopToRoot, [])
            top.cylPopSelectTabBarChildViewController(at: 0, animated: false)
            XCTAssertEqual(navigation.enabledAtPopToRoot, [true])
        }
    }

    /// [EN] The app leaves the flag to the library, which sets it before the call.
    /// [CN] App 把该属性交给本库设置，本库在调用之前设置它。
    func testNonAnimatedSetViewControllersWithoutTheAppsFlagRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(setStack(navigation, hidingTheBar: false).animationsEnabledWhenAdded, false)
        }
    }

    @MainActor
    private struct NestedPush {
        let nested = CYLPushRecordingPage(style: .insetGrouped)
        var enabledBefore: Bool?
        var enabledAfterwards: Bool?
    }

    /// [EN] Pushes a page without animation that pushes another one with animation once it has appeared.
    /// [CN] 不带动画 push 一个页面，它出现后再带动画 push 另一个页面。
    private func pushTwoNested(_ navigation: UINavigationController) -> NestedPush {
        var result = NestedPush()
        let page = CYLPushRecordingPage(style: .insetGrouped)
        page.whenAppeared = { [weak navigation] in
            result.enabledBefore = UIView.areAnimationsEnabled
            navigation?.pushViewController(result.nested, animated: true)
            result.enabledAfterwards = UIView.areAnimationsEnabled
        }
        navigation.pushViewController(page, animated: false)
        spin(1)
        return result
    }

    /// [EN] With animations turned back on for it, the nested page grows from the top left corner as well (measured on 27.2).
    /// [CN] 若为它重新开启动画，嵌套页面同样从左上角放大（27.2 实测）。
    func testAnimatedPushMadeInsideSuchAPushAppliesAtOnce() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            let result = pushTwoNested(navigation)
            XCTAssertEqual(result.enabledBefore, false, "made while the library has animations off")
            XCTAssertEqual(result.nested.animationsEnabledWhenAdded, false)
            XCTAssertEqual(result.enabledAfterwards, false, "the method never turns animations on")
            XCTAssertTrue(UIView.areAnimationsEnabled)
        }
    }

    /// [EN] Each callback the documents name: no `UIView` animation starts there during such a push. An explicit
    ///      `CABasicAnimation`, and an animation already running on another view, stay.
    /// [CN] 文档列出的每个回调：在这样的 push 中不会启动 `UIView` 动画；显式的 `CABasicAnimation` 与其他视图上已在运行的动画保留。
    func testAnimationsStartedInEachCallbackOfSuchAPushApplyAtOnce() throws {
        try skipBelowIOS27()
        let root = CYLPushAnimatingPage()
        let navigation = CYLBaseNavigationController(rootViewController: root)
        let delegate = CYLPushAnimatingDelegate()
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            navigation.delegate = delegate
            let other = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
            controller.view.addSubview(other)
            UIView.animate(withDuration: 30) { other.alpha = 0.5 }
            XCTAssertFalse((other.layer.animationKeys() ?? []).isEmpty, "running before the push")
            let page = CYLPushAnimatingPage()
            navigation.pushViewController(page, animated: false)
            spin(1)
            XCTAssertFalse((other.layer.animationKeys() ?? []).isEmpty, "still running after the push")
            for site in ["viewDidLoad", "viewWillAppear", "viewDidAppear", "willShow", "didShow", "repeat", "property animator"] {
                XCTAssertEqual(page.animationKeys[site], [], site)
            }
            XCTAssertEqual(page.animationKeys["CABasicAnimation"], ["explicit"])
            for site in ["viewWillDisappear", "viewDidDisappear"] {
                XCTAssertEqual(root.animationKeys[site], [], site)
            }
        }
    }

    /// [EN] Animations are off before the outer call; the change runs as it is, and they stay off.
    /// [CN] 外层调用前动画已关闭；变化原样执行，动画保持关闭。
    func testPushMadeWhileTheAppHasAnimationsOffRunsAsItIs() {
        withTabbedNavigation { _, navigation in
            UIView.setAnimationsEnabled(false)
            defer { UIView.setAnimationsEnabled(true) }
            let result = pushTwoNested(navigation)
            XCTAssertEqual(result.nested.animationsEnabledWhenAdded, false)
            XCTAssertFalse(UIView.areAnimationsEnabled)
        }
    }

    func testViewDidLoadOfSuchAPushHasBothControllers() {
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(push(navigation, animated: false).hadControllersAtViewDidLoad, true)
        }
    }

    func testAnimatedPushKeepsAnimations() {
        withTabbedNavigation { _, navigation in
            let page = push(navigation, animated: true)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
            XCTAssertGreaterThan(page.animationKeysStartedInViewWillAppear ?? 0, 0)
        }
    }

    /// [EN] The page does not hide the bar (a deeper one), and the bar is visible. [CN] 页面不隐藏 TabBar（更深层页面），且 TabBar 可见。
    func testNonAnimatedPushThatDoesNotHideTheTabBarKeepsAnimations() {
        withTabbedNavigation { controller, navigation in
            push(navigation, animated: false)
            controller.tabBar.isHidden = false
            let page = push(navigation, animated: false)
            XCTAssertFalse(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    func testNonAnimatedPushWithTheTabBarAlreadyHiddenKeepsAnimations() {
        withTabbedNavigation { controller, navigation in
            controller.tabBar.isHidden = true
            let page = push(navigation, animated: false)
            XCTAssertTrue(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    /// [EN] The bar hidden by UIKit's own call, which the library's `cyl_setTabBarHidden:animated:` uses for the classic style and
    ///      Liquid Glass. UIKit sets `tabBar.isHidden` at once, so this passes with or without the fix; it pins that such a bar
    ///      is not treated as visible.
    /// [CN] 通过 UIKit 自身的调用隐藏 TabBar，本库的 `cyl_setTabBarHidden:animated:` 在经典样式与液态玻璃下即使用它。UIKit 立即设置
    ///      `tabBar.isHidden`，因此无论有无修复本测试都通过；它固定的是这样的 TabBar 不会被当作可见。
    func testNonAnimatedPushAfterTheTabBarWasHiddenByACallKeepsAnimations() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("the push is unchanged below iOS 27") }
        withTabbedNavigation { controller, navigation in
            controller.setTabBarHidden(true, animated: false)
            spin(0.5)
            let page = push(navigation, animated: false)
            XCTAssertTrue(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    func testNonAnimatedPushWithoutATabBarControllerKeepsAnimations() {
        let navigation = CYLBaseNavigationController(rootViewController: UIViewController())
        show(navigation) {
            let page = push(navigation, animated: false)
            XCTAssertTrue(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    func testNonAnimatedPushOutsideAWindowKeepsAnimations() {
        let navigation = CYLBaseNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        controller.loadViewIfNeeded()
        navigation.topViewController?.loadViewIfNeeded()
        XCTAssertNil(navigation.topViewController?.view.window)
        XCTAssertNotNil(navigation.tabBarController)
        let page = push(navigation, animated: false)
        XCTAssertTrue(page.hidesBottomBarWhenPushed)
        XCTAssertEqual(page.animationsEnabledWhenAdded, true)
    }
}
