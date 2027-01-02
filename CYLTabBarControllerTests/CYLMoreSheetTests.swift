//
//  CYLMoreSheetTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import UIKit
@testable import CYLTabBarController

/// [EN] The "More" sheet of docs/More-Sheet.md: presenting, choosing a row, every way out and the divider.
/// [CN] docs/More-Sheet.md 的「更多」面板：弹出、点行、各关闭途径与分隔行。
/// [EN] The test bundle has no host app, so UIKit completes no presentation: `FakeScreen` stands in for it.
/// [CN] 测试包没有宿主 App，UIKit 无法完成弹出：由 `FakeScreen` 代替。
final class CYLMoreSheetTests: XCTestCase {

    private var windows: [UIWindow] = []
    private var screen = FakeScreen()

    /// [EN] A configuration's plus button stays registered after its test, and a later controller without a context gets the
    ///      latest one: every context made here is removed in `tearDown`.
    /// [CN] 配置注册的 PlusButton 在测试结束后仍然存在，之后没有 context 的控制器会取到最近注册的那个：这里创建的每个 context
    ///      都在 `tearDown` 中移除。
    private var contexts: [String] = []

    private func newContext(_ context: String = UUID().uuidString) -> String {
        contexts.append(context)
        return context
    }

    override func tearDown() {
        for context in contexts {
            CYLPlusButton.remove(forTabBarContext: context)
        }
        contexts = []
        for window in windows {
            window.isHidden = true
        }
        windows = []
        super.tearDown()
    }

    func testPresentingSelectsNothingAndASecondRequestDoesNothing() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        let selected = controller.selectedViewController
        let sheet = try present(controller)
        controller.cylPresentMoreSheet()
        XCTAssertTrue(controller.cylPresentedMoreSheet === sheet)
        sheet.doneTapped()
        waitUntil("dismissed") { self.screen.shown == nil }
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(spy.asked.count + spy.selected.count + spy.controls, 0)
    }

    func testALongPressOnMoreOpensTheCardAndSelectsNothing() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        let selected = controller.selectedViewController
        let more = try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton)
        controller.cylReportLongPress(on: more)
        let card = try XCTUnwrap(controller.cylPresentedTabCard)
        // [EN] The finger lifting reaches "More" as a tap: no sheet over the card. [CN] 手指抬起按点击处理：卡片上不弹面板。
        controller.cylPresentMoreSheet()
        XCTAssertNil(controller.cylPresentedMoreSheet)
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(spy.asked.count + spy.selected.count + spy.controls, 0)
        XCTAssertTrue(card.accessibilityPerformEscape())
        waitUntil("card closed") { card.superview == nil }
    }

    func testAFoldedRowSelectsItsTabByTheFoldedTabPath() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        var chosen: [UIViewController] = []
        let sheet = try present(controller) { chosen.append($0) }
        let row = try XCTUnwrap(sheet.rows.firstIndex(of: .folded("t1")))
        sheet.tableView(sheet.tableView, didSelectRowAt: IndexPath(row: row, section: 0))
        waitUntil("chosen") { !chosen.isEmpty }
        XCTAssertNil(screen.shown)
        XCTAssertTrue(controller.selectedViewController === controller.cylViewControllersIgnoringPlusButton()[1])
        let tab = controller.cylViewControllersIgnoringPlusButton()[1]
        XCTAssertTrue(spy.asked.last === tab)
        XCTAssertTrue(spy.selected.last === tab)
        XCTAssertEqual(spy.controls, 0, "no tab button was tapped")
    }

    func testAPlainListWhenAnIdentifierIsMissingOrRepeated() throws {
        for repeats in [false, true] {
            let controller = shownController()
            let tabs = controller.cylViewControllersIgnoringPlusButton()
            if repeats {
                controller.tabBarItemsAttributes = controller.tabBarItemsAttributes.map { attributes in
                    var entry = attributes
                    if entry[cylTabBarItemIdentifier] as? String == "t2" { entry[cylTabBarItemIdentifier] = "t1" }
                    return entry
                }
            } else {
                // [EN] Tabs of one class without explicit identifiers. [CN] 同一类且没有显式标识的 Tab。
                for tab in tabs {
                    tab.cyl_tabBarItemIdentifier = nil
                }
                controller.tabBarItemsAttributes = controller.tabBarItemsAttributes.map { attributes in
                    attributes.filter { $0.key != AnyHashable(cylTabBarItemIdentifier) }
                }
            }
            var reads = 0
            var writes = 0
            controller.cylMoreSheetState.store.read = { _ in reads += 1; return nil }
            controller.cylMoreSheetState.store.write = { _, _ in writes += 1 }
            let sheet = try present(controller)
            XCTAssertEqual(sheet.order, [])
            XCTAssertFalse(sheet.tableView.isEditing)
            XCTAssertNil(sheet.navigationItem.leftBarButtonItem)
            XCTAssertNil(sheet.tableView(sheet.tableView, viewForHeaderInSection: 0))
            XCTAssertEqual(sheet.tableView(sheet.tableView, numberOfRowsInSection: 0), 2, "the folded tabs")
            sheet.doneTapped()
            waitUntil("dismissed") { self.screen.shown == nil }
            XCTAssertEqual(reads, 0)
            XCTAssertEqual(writes, 0)
        }
    }

    func testIdentifiersOnTheControllersOnlyGiveAPlainList() throws {
        let controller = shownController()
        controller.tabBarItemsAttributes = controller.tabBarItemsAttributes.map { attributes in
            attributes.filter { $0.key != AnyHashable(cylTabBarItemIdentifier) }
        }
        for (index, tab) in controller.cylViewControllersIgnoringPlusButton().enumerated() {
            tab.cyl_tabBarItemIdentifier = "own\(index)"
        }
        var writes = 0
        controller.cylMoreSheetState.store.write = { _, _ in writes += 1 }
        let sheet = try present(controller)
        XCTAssertEqual(sheet.order, [])
        XCTAssertFalse(sheet.tableView.isEditing)
        sheet.doneTapped()
        XCTAssertEqual(writes, 0)
    }

    func testEveryWayOutFinishesOnce() throws {
        let routes: [(String, (CYLTabBarController, CYLMoreSheetViewController) -> Void)] = [
            ("done", { _, sheet in sheet.doneTapped() }),
            ("row", { _, sheet in sheet.tableView(sheet.tableView, didSelectRowAt: IndexPath(row: 2, section: 0)) }),
            ("interactive", { controller, sheet in
                let presentation = UIPresentationController(presentedViewController: sheet, presenting: controller)
                sheet.presentationControllerDidDismiss(presentation)
                sheet.viewDidDisappear(false)
            }),
            ("external", { _, sheet in sheet.viewDidDisappear(false) }),
            ("done, then the swipe callback", { controller, sheet in
                sheet.doneTapped()
                sheet.presentationControllerDidDismiss(UIPresentationController(presentedViewController: sheet, presenting: controller))
            }),
            ("escape", { _, sheet in XCTAssertTrue(sheet.accessibilityPerformEscape()) }),
        ]
        for (name, route) in routes {
            let controller = shownController()
            let sheet = try present(controller)
            var finishes = 0
            let finish = sheet.onFinish
            sheet.onFinish = { finishes += 1; finish?($0) }
            route(controller, sheet)
            waitUntil(name) { finishes > 0 }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
            XCTAssertEqual(finishes, 1, name)
        }
    }

    func testTheDividerStaysAfterTheBarSlotsAndAMoveIsSavedOnce() throws {
        let controller = shownController(tabCount: 8)
        var saved: [String?] = []
        var reports: [[String]] = []
        controller.cylMoreSheetState.store.write = { saved.append($1) }
        controller.cylMoreSheetState.didReorder = { reports.append($0) }
        let sheet = try present(controller)
        let slots = try XCTUnwrap(sheet.rows.firstIndex(of: .split))
        XCTAssertGreaterThan(slots, 1)
        XCTAssertNil(sheet.navigationItem.leftBarButtonItem)
        XCTAssertFalse(sheet.tableView(sheet.tableView, canMoveRowAt: IndexPath(row: 0, section: 0)))
        XCTAssertFalse(sheet.tableView(sheet.tableView, canMoveRowAt: IndexPath(row: slots, section: 0)))
        let above = sheet.tableView(sheet.tableView, targetIndexPathForMoveFromRowAt: IndexPath(row: 1, section: 0),
                                    toProposedIndexPath: IndexPath(row: 0, section: 0))
        XCTAssertEqual(above.row, 1)

        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: slots + 1, section: 0))
        waitUntil("redrawn") { sheet.navigationItem.leftBarButtonItem != nil }
        XCTAssertEqual(sheet.rows.firstIndex(of: .split), slots)
        XCTAssertEqual(saved.count, 1)
        XCTAssertEqual(reports, [sheet.order])

        sheet.restoreTapped()
        XCTAssertNil(sheet.navigationItem.leftBarButtonItem)
        XCTAssertEqual(sheet.order, (0..<8).map { "t\($0)" })
        XCTAssertEqual(saved.count, 2)
        XCTAssertNil(saved[1])
    }

    func testAMoveAppliesAfterTheSheetClosesAndReportsNoSelection() throws {
        let controller = shownController(tabCount: 8)
        let spy = SelectionSpy()
        controller.delegate = spy
        var reports: [[String]] = []
        controller.didReorderTabsBlock = { reports.append($1) }
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let selected = controller.selectedViewController
        let sheet = try present(controller)
        let slots = try XCTUnwrap(sheet.rows.firstIndex(of: .split))
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: slots + 1, section: 0))
        XCTAssertEqual(identifiers(of: controller), titles(0..<8, prefix: "t"), "the bar waits for the sheet to close")
        for tab in tabs {
            (tab as? CountingViewController)?.moves = 0
        }
        sheet.doneTapped()

        XCTAssertEqual(identifiers(of: controller), sheet.order)
        XCTAssertEqual(controller.tabBarItemsAttributes.compactMap { $0[cylTabBarItemIdentifier] as? String }, sheet.order)
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(spy.asked.count + spy.selected.count + spy.controls, 0)
        XCTAssertEqual(reports, [sheet.order])
        XCTAssertEqual(spy.reorders, [sheet.order])
        let folded = try XCTUnwrap(controller.cylLibraryMore).tabs
        XCTAssertEqual(folded.compactMap { $0.cyl_tabBarItemIdentifier }, Array(sheet.order.suffix(folded.count)))
        // [EN] A bar tab that stays on the bar is not re-parented. [CN] 仍在栏上的 Tab 不会更换父控制器。
        let staying = tabs.prefix(slots).filter { tab in !folded.contains { $0 === tab } }
        XCTAssertFalse(staying.isEmpty)
        let moves = staying.compactMap { ($0 as? CountingViewController)?.moves }
        XCTAssertEqual(moves.count, staying.count)
        XCTAssertEqual(moves.reduce(0, +), 0)
    }

    func testTheSavedOrderShowsWhenTheTabsAreSetAndStaysPaired() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let saved = ["t0", "t7", "t1", "t2", "t3", "t4", "t5", "t6"]
        controller.cylMoreSheetState.store.read = { _ in "[\"" + saved.joined(separator: "\",\"") + "\"]" }
        controller.viewControllers = tabs
        XCTAssertEqual(identifiers(of: controller), saved)
        assertPaired(controller)
        // [EN] The app sets the displayed tabs, then its own again: each tab keeps its attributes.
        // [CN] App 先设置当前显示的 Tab，再设置自己的 Tab：每个 Tab 仍对应自己的属性。
        controller.viewControllers = controller.cylViewControllersIgnoringPlusButton()
        assertPaired(controller)
        controller.viewControllers = tabs
        XCTAssertEqual(identifiers(of: controller), saved)
        assertPaired(controller)
        controller.reloadTabBarItems(withAttributes: controller.tabBarItemsAttributes)
        XCTAssertEqual(identifiers(of: controller).count, 8)
        assertPaired(controller)
    }

    func testReplacingOneDisplayedTabKeepsEveryPairing() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let saved = ["t0", "t2", "t1", "t3", "t4", "t5", "t6", "t7"]
        controller.cylMoreSheetState.store.read = { _ in "[\"" + saved.joined(separator: "\",\"") + "\"]" }
        controller.viewControllers = tabs
        // [EN] As a page that finishes loading: the displayed list with one object replaced.
        // [CN] 与页面加载完成相同：显示列表中替换一个对象。
        var shown = controller.cylViewControllersIgnoringPlusButton()
        let page = CountingViewController()
        page.page = try XCTUnwrap(shown[2] as? CountingViewController).page
        shown[2] = page
        controller.viewControllers = shown
        XCTAssertEqual(identifiers(of: controller), saved)
        XCTAssertTrue(controller.cylViewControllersIgnoringPlusButton()[2] === page)
        assertPaired(controller)
        XCTAssertEqual(controller.cylMoreSheetState.appIdentifiers.compactMap { $0 }, titles(0..<8, prefix: "t"))
    }

    func testResetShowsTheAppOrderClearsStorageAndReportsOnce() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        var stored: String? = "[\"t0\",\"t7\"]"
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in stored }, write: { stored = $1 })
        controller.viewControllers = tabs
        XCTAssertEqual(identifiers(of: controller)[1], "t7")
        var reports: [[String]] = []
        controller.didReorderTabsBlock = { reports.append($1) }
        controller.resetTabOrder()
        XCTAssertNil(stored)
        XCTAssertEqual(identifiers(of: controller), titles(0..<8, prefix: "t"))
        XCTAssertEqual(reports, [titles(0..<8, prefix: "t")])
        assertPaired(controller)
    }

    /// [EN] An app that sets the displayed order back makes the user's order its own: a reset then shows that order.
    /// [CN] App 把显示顺序重新设置回去后，用户的顺序成为 App 自己的顺序：重置后显示的就是该顺序。
    func testSettingTheDisplayedOrderBackMakesItTheAppsOrder() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        var stored: String? = "[\"t0\",\"t7\"]"
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in stored }, write: { stored = $1 })
        controller.viewControllers = tabs
        let displayed = identifiers(of: controller)
        XCTAssertEqual(displayed[1], "t7")
        controller.viewControllers = controller.cylViewControllersIgnoringPlusButton()
        controller.resetTabOrder()
        XCTAssertNil(stored)
        XCTAssertEqual(identifiers(of: controller), displayed)
        assertPaired(controller)
    }

    func testResetReportsOnlyAChange() throws {
        for explicit in [true, false] {
            let controller = shownController(tabCount: 8)
            if !explicit {
                controller.tabBarItemsAttributes = controller.tabBarItemsAttributes.map { attributes in
                    attributes.filter { $0.key != AnyHashable(cylTabBarItemIdentifier) }
                }
            }
            var reports = 0
            controller.didReorderTabsBlock = { _, _ in reports += 1 }
            controller.resetTabOrder()
            XCTAssertEqual(reports, 0, "explicit \(explicit)")
        }
    }

    func testResetWithTheSheetOpenAppliesAfterTheDismissal() throws {
        let controller = shownController(tabCount: 8)
        var stored: String? = "[\"t0\",\"t7\"]"
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in stored }, write: { stored = $1 })
        controller.viewControllers = controller.cylViewControllersIgnoringPlusButton()
        var reports: [[String]] = []
        controller.didReorderTabsBlock = { reports.append($1) }
        _ = try present(controller)
        controller.resetTabOrder()
        XCTAssertNil(screen.shown)
        XCTAssertNil(stored)
        XCTAssertEqual(identifiers(of: controller), titles(0..<8, prefix: "t"))
        XCTAssertEqual(reports, [titles(0..<8, prefix: "t")])
    }

    func testTheDividerRowCannotBeSelected() throws {
        let controller = shownController(tabCount: 8)
        let sheet = try present(controller)
        let split = IndexPath(row: try XCTUnwrap(sheet.rows.firstIndex(of: .split)), section: 0)
        XCTAssertFalse(sheet.tableView(sheet.tableView, shouldHighlightRowAt: split))
        XCTAssertNil(sheet.tableView(sheet.tableView, willSelectRowAt: split))
        XCTAssertTrue(sheet.tableView(sheet.tableView, shouldHighlightRowAt: IndexPath(row: 1, section: 0)))
    }

    func testABadgeKeepsTheGripOfAMovableRow() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        tabs[0].cylRememberBadge("")
        tabs[1].cylRememberBadge("")
        let sheet = try present(controller)
        XCTAssertTrue(sheet.tableView.isEditing)
        let movable = sheet.tableView(sheet.tableView, cellForRowAt: IndexPath(row: 1, section: 0))
        XCTAssertNil(movable.editingAccessoryView)
        XCTAssertNil(movable.accessoryView)
        let content = try XCTUnwrap(movable.contentConfiguration as? UIListContentConfiguration)
        XCTAssertEqual(content.secondaryAttributedText?.string, "●")
        XCTAssertNotNil(movable.accessibilityValue)
        // [EN] The label is the title: no dot for VoiceOver to read. [CN] 标签为标题：没有供旁白朗读的圆点。
        XCTAssertEqual(movable.accessibilityLabel, "T1")
        let locked = sheet.tableView(sheet.tableView, cellForRowAt: IndexPath(row: 0, section: 0))
        XCTAssertNotNil(locked.editingAccessoryView)
        XCTAssertFalse(locked.accessoryView === locked.editingAccessoryView)
        let lockedContent = try XCTUnwrap(locked.contentConfiguration as? UIListContentConfiguration)
        XCTAssertTrue(lockedContent.secondaryAttributedText?.string.hasPrefix("● ") == true)
    }

    func testSwitchingReorderingOffWhileOpenDropsTheNewOrder() throws {
        let controller = shownController(tabCount: 8)
        let sheet = try present(controller)
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: 4, section: 0))
        XCTAssertNotEqual(sheet.order, titles(0..<8, prefix: "t"))
        controller.moreSheetReorderingEnabled = false
        sheet.doneTapped()
        XCTAssertEqual(identifiers(of: controller), titles(0..<8, prefix: "t"))
    }

    func testTabsSetAgainWhileOpenShowTheSavedOrder() throws {
        let controller = shownController(tabCount: 8)
        var stored: String?
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in stored }, write: { stored = $1 })
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let sheet = try present(controller)
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: 4, section: 0))
        controller.viewControllers = tabs
        XCTAssertEqual(identifiers(of: controller), sheet.order)
        assertPaired(controller)
    }

    func testTheSwitchOffKeepsTheAppOrder() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        controller.cylMoreSheetState.store.read = { _ in "[\"t0\",\"t7\"]" }
        controller.moreSheetReorderingEnabled = false
        controller.viewControllers = tabs
        XCTAssertEqual(identifiers(of: controller), titles(0..<8, prefix: "t"))
        controller.moreSheetReorderingEnabled = true
        XCTAssertEqual(identifiers(of: controller)[1], "t7")
        assertPaired(controller)
    }

    func testTheSelectedTabCrossesTheDividerWithoutTouchingTheFirstTab() throws {
        // [EN] The selected tab, and the row moved to the row: bar to folded, folded to bar, a folded tab that stays folded.
        // [CN] 选中的 Tab 与移动的行：栏到折叠、折叠到栏、始终折叠。
        for scenario in 0..<3 {
            let controller = shownController(tabCount: 8)
            let tabs = controller.cylViewControllersIgnoringPlusButton()
            let slots = 8 - (try XCTUnwrap(controller.cylLibraryMore).tabs.count)
            let chosen = [1, 6, 7][scenario]
            controller.selectedViewController = tabs[chosen]
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
            // [EN] Attached after the setup: Liquid Glass reports a selection made in code. [CN] 在初始设置之后挂载：液态玻璃会上报代码选中。
            let spy = SelectionSpy()
            controller.delegate = spy
            let first = try XCTUnwrap(tabs[0] as? CountingViewController)
            first.appearances = 0
            first.appearanceStack = []
            let sheet = try present(controller)
            let moves = [(1, slots + 1), (slots + 1 + (6 - slots), 1), (1, 2)]
            let (source, destination) = moves[scenario]
            sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: source, section: 0),
                            to: IndexPath(row: destination, section: 0))
            sheet.doneTapped()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
            XCTAssertNotEqual(identifiers(of: controller), titles(0..<8, prefix: "t"), "scenario \(scenario)")
            XCTAssertTrue(controller.selectedViewController === tabs[chosen], "scenario \(scenario)")
            XCTAssertEqual(first.appearances, 0, "scenario \(scenario): \(first.appearanceStack.joined(separator: "\n"))")
            XCTAssertEqual(spy.asked.count, 0, "scenario \(scenario)")
            XCTAssertEqual(spy.selected.count, 0, "scenario \(scenario)")
            XCTAssertEqual(spy.controls, 0, "scenario \(scenario)")
        }
    }

    func testASelectedPageThatMovesIntoMoreIsToldItWillAppear() throws {
        // [EN] The selected tab moves from the bar into "More" and stays on screen: its page is told that it will appear.
        // [CN] 选中的 Tab 从栏移入「更多」后仍在屏幕上：其页面收到即将出现的回调。
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let slots = 8 - (try XCTUnwrap(controller.cylLibraryMore).tabs.count)
        let page = try XCTUnwrap(tabs[1] as? CountingViewController)
        controller.selectedViewController = page
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        page.events = []
        let sheet = try present(controller)
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: slots + 1, section: 0))
        sheet.doneTapped()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertTrue(try XCTUnwrap(controller.cylLibraryMore).tabs.contains { $0 === page })
        XCTAssertTrue(controller.selectedViewController === page)
        // [EN] Without a host app no transition completes, so only the "will" callbacks arrive here.
        // [CN] 没有宿主 App 时过渡不会完成，这里只会收到「will」回调。
        XCTAssertEqual(page.events.last, "willAppear", page.events.joined(separator: ", "))
    }

    func testAnAppearanceOfMoreThatIsLeftDoesNotStartOneForALaterPage() throws {
        // [EN] "More" is told it appears and then that it is gone, with no `viewDidAppear`: a page shown afterwards is not
        //      told it appears, because nothing would end that transition.
        // [CN] 「更多」收到即将出现后直接收到已经消失、没有 `viewDidAppear`：之后显示的页面不会收到即将出现，因为没有谁结束该过渡。
        let controller = shownController(tabCount: 8)
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let page = try XCTUnwrap(more.tabs.first as? CountingViewController)
        more.viewWillAppear(false)
        more.viewDidDisappear(false)
        page.events = []
        more.show(page)
        XCTAssertFalse(page.events.contains("willAppear"), page.events.joined(separator: ", "))
    }

    func testAPageRemovedWhileMoreAppearsIsToldItDisappears() throws {
        // [EN] A page added while "More" is appearing is removed before that ends: the transition begun for it is ended. Run
        //      with "More" off screen and on screen (this bundle has no host app, so an appearance never completes).
        // [CN] 「更多」显示过程中添加的页面在显示完成前被移除：为它开始的过渡要结束。「更多」不在屏幕上与在屏幕上各运行一次
        //      （测试包没有宿主 App，显示过渡不会完成）。
        for onScreen in [false, true] {
            // [EN] On screen: a folded tab (6) is selected before the window shows, else no view of "More" is placed on iOS 26.5.
            // [CN] 在屏幕上：在窗口显示前选中一个折叠的 Tab（6），否则在 iOS 26.5 上「更多」的视图不会被放置。
            let controller = shownController(tabCount: 8, selected: onScreen ? 6 : nil)
            let more = try XCTUnwrap(controller.cylLibraryMore)
            let page = try XCTUnwrap(more.tabs.last as? CountingViewController)
            if onScreen {
                XCTAssertNotNil(more.view.window, "precondition")
                more.showList()
                // [EN] The window finished the first appearance: begin another one and leave it unfinished.
                // [CN] 首次显示已由窗口完成：再开始一次显示过渡并保持未完成。
                more.beginAppearanceTransition(false, animated: false)
                more.endAppearanceTransition()
                more.beginAppearanceTransition(true, animated: false)
            } else {
                more.loadViewIfNeeded()
                more.viewWillAppear(false)
            }
            page.events = []
            more.show(page)
            more.showList()
            XCTAssertEqual(page.events, ["willAppear", "willDisappear", "didDisappear"], "on screen \(onScreen)")
        }
    }

    func testSettingTheTabsAgainKeepsAFoldedPageShownByMore() throws {
        // [EN] The selected page sits under the library "More" (8 tabs): after the same tabs are set again "More" still shows
        //      it and stays highlighted, and no other page is told anything.
        // [CN] 选中页面位于库的「更多」中（8 个 Tab）：重新设置同样的 Tab 后「更多」仍显示它并保持高亮，其他页面收不到任何回调。
        try assertSettingTheTabsAgain(tabCount: 8, plusButton: true, selected: 6, shownBy: .libraryMore,
                                      told: ["willDisappear", "didDisappear", "willAppear"])
    }

    func testSettingTheTabsAgainKeepsAPageShownByUIKitsMore() throws {
        // [EN] The same without a plus button: the selected page sits under UIKit's own "More". UIKit replaces these tabs with
        //      one call of its own setter, so the page stays on screen and is told nothing.
        // [CN] 没有 PlusButton 时同样：选中页面位于 UIKit 自己的「更多」中。这些 Tab 由 UIKit 自身的 setter 一次调用完成替换，
        //      页面留在屏幕上，收不到任何回调。
        try assertSettingTheTabsAgain(tabCount: 8, plusButton: false, selected: 6, shownBy: .uiKitMore, told: [])
    }

    func testSettingTheTabsAgainTellsNoOtherPage() throws {
        // [EN] A selected page on the bar, the first tab or another, with and without a plus button: setting the same tabs
        //      again keeps it on screen, and no other page is told anything. With four tabs UIKit replaces them with one call
        //      and the page is told nothing either; with eight and a plus button the library "More" is used and the page is
        //      shown again.
        // [CN] 选中页面在栏上（第一个或其他 Tab，有无 PlusButton）：重新设置同样的 Tab 后它仍在屏幕上，其他页面收不到任何回调。
        //      四个 Tab 时由 UIKit 一次调用完成替换，该页面也收不到回调；八个 Tab 加 PlusButton 时使用库的「更多」，页面会重新显示。
        for (tabCount, plusButton, index) in [(4, true, 0), (4, true, 2), (4, false, 2), (8, true, 0), (8, true, 2)] {
            try assertSettingTheTabsAgain(tabCount: tabCount, plusButton: plusButton, selected: index, shownBy: .bar,
                                          told: tabCount > 4 ? ["willDisappear", "willAppear"] : [])
        }
    }

    /// [EN] What shows the selected page. [CN] 显示选中页面的位置。
    private enum ShownBy { case bar, libraryMore, uiKitMore }

    /// [EN] Sets the same tabs again with `tabs[index]` selected: the selection, the bar and the page on screen stay, no other
    ///      page is told anything, and that page receives `told`. `told` is what this bundle, which has no host app,
    ///      receives, not the order in an app: no `didAppear` arrives here. For a page under the library "More" the two
    ///      orders differ beyond that: here `willDisappear, didDisappear, willAppear`, in an app `willDisappear, willAppear,
    ///      didDisappear, didAppear` (docs/More-Sheet.md). The difference is not explained.
    /// [CN] 选中 `tabs[index]` 后重新设置同样的 Tab：选中项、栏与屏幕上的页面保持不变，其他页面收不到任何回调，该页面收到
    ///      `told`。`told` 是这个没有宿主 App 的测试包收到的回调，不是 App 中的顺序：这里收不到 `didAppear`。库的「更多」中的
    ///      页面两种顺序还有别的差异：这里是 `willDisappear, didDisappear, willAppear`，App 中是
    ///      `willDisappear, willAppear, didDisappear, didAppear`
    ///      （见 docs/More-Sheet.md）。差异原因未查明。
    private func assertSettingTheTabsAgain(tabCount: Int, plusButton: Bool, selected index: Int, shownBy: ShownBy,
                                           told: [String], file: StaticString = #filePath, line: UInt = #line) throws {
        let message = "\(tabCount) tabs, plus button \(plusButton), tab \(index)"
        let controller = shownController(tabCount: tabCount, plusButton: plusButton, selected: index)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let pages = try tabs.map { try XCTUnwrap($0 as? CountingViewController, message, file: file, line: line) }
        let page = pages[index]

        // [EN] The case is the one it names, and the page is on screen. [CN] 前提：场景与名称一致，且页面在屏幕上。
        XCTAssertEqual(controller.hasPlusButton(), plusButton, "PlusButton registered, \(message)", file: file, line: line)
        XCTAssertEqual(controller.cylPrivate.cylContextPlusButton()?.cylKeepsTabBarItemsSymmetric() == true, plusButton,
                       "symmetric PlusButton, \(message)", file: file, line: line)
        XCTAssertEqual(controller.cylLibraryMore?.folds(page) == true, shownBy == .libraryMore, message, file: file, line: line)
        XCTAssertEqual(page.navigationController === controller.moreNavigationController, shownBy == .uiKitMore, message,
                       file: file, line: line)
        XCTAssertNotNil(page.view.window, "before, \(message)", file: file, line: line)
        let selectedIndex = controller.selectedIndex
        XCTAssertNotEqual(selectedIndex, NSNotFound, message, file: file, line: line)
        let items = try XCTUnwrap(controller.tabBar.items, message, file: file, line: line)
        let barIndex = try XCTUnwrap(items.firstIndex { $0 === controller.tabBar.selectedItem }, message, file: file, line: line)
        let listCount = controller.viewControllers?.count
        pages.forEach { $0.events = [] }

        controller.viewControllers = tabs
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))

        XCTAssertTrue(controller.selectedViewController === page, "selection, \(message)", file: file, line: line)
        XCTAssertEqual(controller.selectedIndex, selectedIndex, message, file: file, line: line)
        XCTAssertEqual(controller.viewControllers?.count, listCount, message, file: file, line: line)
        XCTAssertTrue(controller.cylViewControllersIgnoringPlusButton().elementsEqual(tabs, by: ===), message,
                      file: file, line: line)
        XCTAssertEqual(controller.tabBar.items?.count, items.count, "bar, \(message)", file: file, line: line)
        XCTAssertEqual(controller.tabBar.items?.firstIndex { $0 === controller.tabBar.selectedItem }, barIndex,
                       "selected item, \(message)", file: file, line: line)
        switch shownBy {
        case .bar:
            XCTAssertTrue(controller.tabBar.selectedItem === page.tabBarItem, message, file: file, line: line)
        case .libraryMore:
            XCTAssertTrue(controller.cylLibraryMore?.shownTab === page, "More shows the page, \(message)",
                          file: file, line: line)
            XCTAssertTrue(controller.tabBar.selectedItem === controller.cylLibraryMore?.tabBarItem, message,
                          file: file, line: line)
        case .uiKitMore:
            XCTAssertTrue(page.navigationController === controller.moreNavigationController, message, file: file, line: line)
            XCTAssertTrue(controller.tabBar.selectedItem === controller.moreNavigationController.tabBarItem, message,
                          file: file, line: line)
        }
        XCTAssertNotNil(page.view.window, "after, \(message)", file: file, line: line)
        for (other, otherPage) in pages.enumerated() where other != index {
            XCTAssertEqual(otherPage.events, [], "tab \(other) is told, \(message)", file: file, line: line)
        }
        XCTAssertEqual(page.events, told, "selected page, \(message)", file: file, line: line)
    }

    func testASizeClassChangeKeepsTheInstalledFoldCount() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("needs trait overrides") }
        let controller = shownController(tabCount: 7)
        var writes = 0
        controller.cylMoreSheetState.store.write = { _, _ in writes += 1 }
        let folded = try XCTUnwrap(controller.cylLibraryMore).tabs.count
        controller.traitOverrides.horizontalSizeClass = .regular
        controller.updateTraitsIfNeeded()
        XCTAssertNotEqual(controller.cylSymmetricPlusLayout(forTabCount: 7)?.more.count, folded)
        let sheet = try present(controller)
        XCTAssertEqual(sheet.rows.firstIndex(of: .split), 7 - folded)
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: 8 - folded, section: 0))
        sheet.doneTapped()
        XCTAssertEqual(writes, 1, "the order is kept")
        XCTAssertEqual(identifiers(of: controller), titles(0..<7, prefix: "t"), "the bar is left as it is")
        XCTAssertEqual(controller.cylLibraryMore?.tabs.count, folded)
    }

    func testAHostViewAppliesNoSavedOrder() throws {
        let key = "cyl.tabOrder.CYLTabBarController"
        let saved = ["t0", "t7", "t1", "t2", "t3", "t4", "t5", "t6"]
        UserDefaults.standard.set("[\"" + saved.joined(separator: "\",\"") + "\"]", forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        windows.append(window)
        let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(hostView)
        hostView.configuration = [
            cylTabBarControllerContext: newContext(),
            cylTabBarControllerTabBarItemsAttributes: (0..<8).map { [cylTabBarItemTitle: "T\($0)", cylTabBarItemIdentifier: "t\($0)"] },
            cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post",
                                            cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage()] as [String: Any],
        ]
        waitUntil("built") {
            hostView.layoutIfNeeded()
            return hostView.tabBarController != nil
        }
        let controller = try XCTUnwrap(hostView.tabBarController)
        XCTAssertFalse(controller.moreSheetReorderingEnabled)
        XCTAssertEqual(identifiers(of: controller), titles(0..<8, prefix: "t"))
    }

    func testTheChosenTabIsAskedOnlyAfterTheDismissal() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        var log: [String] = []
        screen.onDismiss = { log.append("dismiss") }
        spy.answer = { _, _ in
            log.append("shouldSelect")
            return false
        }
        let selected = controller.selectedViewController
        var chosen = 0
        let sheet = try present(controller) { _ in chosen += 1 }
        let row = try XCTUnwrap(sheet.rows.firstIndex(of: .folded("t1")))
        sheet.tableView(sheet.tableView, didSelectRowAt: IndexPath(row: row, section: 0))
        waitUntil("asked") { !spy.asked.isEmpty }
        XCTAssertEqual(log, ["dismiss", "shouldSelect"])
        // [EN] Refused: nothing is selected or reported. [CN] 被拒绝：不选中、不上报。
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(spy.selected.count, 0)
        XCTAssertEqual(chosen, 0)
    }

    func testADropOnItsOwnPlaceSavesAndReportsNothing() throws {
        let controller = shownController(tabCount: 8)
        var writes = 0
        var reports = 0
        controller.cylMoreSheetState.store.write = { _, _ in writes += 1 }
        controller.cylMoreSheetState.didReorder = { _ in reports += 1 }
        let sheet = try present(controller)
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: 1, section: 0))
        sheet.doneTapped()
        XCTAssertEqual(writes, 0)
        XCTAssertEqual(reports, 0)
    }

    /// [EN] A badge keeps its text when its tab leaves "More" for the bar, and when it goes from the bar to "More" and back.
    /// [CN] Tab 从「更多」移到栏上时角标保留文字；从栏上移入「更多」再移回时也一样。
    func testABadgeKeepsItsTextAcrossTheDivider() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        tabs[1].cyl_showBadgeValue("7", animationType: .none)
        tabs[6].cyl_showBadgeValue("9", animationType: .none)
        func move(_ identifier: String, to row: Int) throws {
            let sheet = try present(controller)
            let source = try XCTUnwrap(sheet.rows.firstIndex { $0 == .bar(identifier) || $0 == .folded(identifier) })
            sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: source, section: 0), to: IndexPath(row: row, section: 0))
            sheet.doneTapped()
            waitUntil("closed") { controller.cylPresentedMoreSheet == nil }
            controller.view.layoutIfNeeded()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        }
        try move("t6", to: 1)
        XCTAssertEqual(tabs[6].cyl_badge?.text, "9", "from More to the bar")
        try move("t1", to: 5)
        XCTAssertTrue(controller.cylLibraryMore?.folds(tabs[1]) == true)
        try move("t1", to: 1)
        XCTAssertEqual(tabs[1].cyl_badge?.text, "7", "to More and back")
    }

    /// [EN] A folded tab's `badgeValue` set or removed by the app updates the dot on "More" without another layout request.
    /// [CN] App 设置或移除折叠 Tab 的 `badgeValue` 时，「更多」上的圆点随之更新，无需另外请求布局。
    func testAFoldedBadgeValueChangeUpdatesTheDot() throws {
        let controller = shownController(tabCount: 8)
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let button = try XCTUnwrap(more.cyl_tabButton)
        let folded = try XCTUnwrap(more.tabs.first)
        XCTAssertFalse(button.cyl_isShowBadge())
        folded.tabBarItem.badgeValue = "3"
        waitUntil("dot shown") { button.cyl_isShowBadge() }
        folded.tabBarItem.badgeValue = nil
        waitUntil("dot cleared") { !button.cyl_isShowBadge() }
    }

    /// [EN] A regular width keeps the installed "More", so its dot stays. [CN] 常规宽度下已安装的「更多」仍在，圆点保留。
    func testTheDotStaysWhenTheWidthBecomesRegular() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("trait overrides need iOS 17") }
        let controller = shownController(tabCount: 8)
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let button = try XCTUnwrap(more.cyl_tabButton)
        more.tabs.first?.cylRememberBadge("")
        controller.cylUpdateFoldedTabsBadge(onMoreButton: button)
        XCTAssertTrue(button.cyl_isShowBadge())
        controller.traitOverrides.horizontalSizeClass = .regular
        controller.cylUpdateFoldedTabsBadge(onMoreButton: button)
        XCTAssertTrue(button.cyl_isShowBadge())
    }

    /// [EN] A row of a tab on the bar selects it without a control report: no tab button was tapped.
    /// [CN] 点击栏上 Tab 对应的行只选中它，不上报控件点击：没有点击任何 Tab 按钮。
    func testARowOfABarTabReportsNoControl() throws {
        let controller = shownController(tabCount: 8)
        let spy = SelectionSpy()
        controller.delegate = spy
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        let sheet = try present(controller)
        let row = try XCTUnwrap(sheet.rows.firstIndex(of: .bar("t1")))
        sheet.tableView(sheet.tableView, didSelectRowAt: IndexPath(row: row, section: 0))
        waitUntil("chosen") { controller.selectedViewController === tabs[1] }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertEqual(spy.controls, 0)
    }

    /// [EN] E15: after Done, another appearance of the same "More" list opens no second sheet.
    /// [CN] E15：「完成」之后，同一「更多」列表再次显示时不再弹出第二个面板。
    func testTheSheetOpensOncePerSelectionOfMore() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        let more = try XCTUnwrap(controller.cylLibraryMore)
        controller.selectedViewController = more
        more.viewDidAppear(false)
        waitUntil("sheet") { controller.cylPresentedMoreSheet != nil }
        try XCTUnwrap(controller.cylPresentedMoreSheet).doneTapped()
        waitUntil("closed") { controller.cylPresentedMoreSheet == nil }
        more.viewDidAppear(false)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
        XCTAssertNil(controller.cylPresentedMoreSheet)
    }

    /// [EN] Rows are buttons, the current tab's row is selected, a numeric badge is read as its number and the lock follows
    ///      the text size.
    /// [CN] 各行是按钮，当前 Tab 的行为选中状态，数字角标读出数字，锁形图标随文字大小缩放。
    func testRowAccessibilityAndTheLockMark() throws {
        let controller = shownController(tabCount: 8)
        let tabs = controller.cylViewControllersIgnoringPlusButton()
        tabs[6].cyl_showBadgeValue("5", animationType: .none)
        let sheet = try present(controller)
        let locked = sheet.tableView(sheet.tableView, cellForRowAt: IndexPath(row: 0, section: 0))
        XCTAssertTrue(locked.accessibilityTraits.contains(.button))
        XCTAssertTrue(locked.accessibilityTraits.contains(.selected))
        let row = try XCTUnwrap(sheet.rows.firstIndex(of: .folded("t6")))
        let badged = sheet.tableView(sheet.tableView, cellForRowAt: IndexPath(row: row, section: 0))
        XCTAssertTrue(badged.accessibilityTraits.contains(.button))
        XCTAssertFalse(badged.accessibilityTraits.contains(.selected))
        XCTAssertEqual(badged.accessibilityValue, cylBadgeAccessibilityDescriptionEntryPoint("5") as String?)
        let lock = try XCTUnwrap(locked.editingAccessoryView as? UIImageView)
        XCTAssertNotNil(lock.preferredSymbolConfiguration)
        XCTAssertTrue(lock.adjustsImageSizeForAccessibilityContentSizeCategory)
        if lock.traitCollection.preferredContentSizeCategory == .large {
            let plain = UIImageView(image: UIImage(systemName: "lock.fill"))
            XCTAssertEqual(lock.intrinsicContentSize, plain.intrinsicContentSize, "no change at the default text size")
        }
    }

    /// [EN] What is presented: a page sheet with the medium and large detents and a grabber; asked of the fake screen.
    /// [CN] 弹出的内容：带 medium 与 large 两档和抓手的页面面板；从假屏幕读取。
    func testTheSheetIsAPageSheetWithTwoDetentsAndAGrabber() throws {
        let controller = shownController()
        _ = try present(controller)
        let navigation = try XCTUnwrap(screen.shown as? UINavigationController)
        XCTAssertEqual(navigation.modalPresentationStyle, .pageSheet)
        if #available(iOS 16.0, *) {
            let presentation = try XCTUnwrap(navigation.sheetPresentationController)
            XCTAssertEqual(presentation.detents.map(\.identifier), [.medium, .large])
            XCTAssertTrue(presentation.prefersGrabberVisible)
        }
    }

    /// [EN] A launch with a saved order: after one layout of the window the bar's items are already in that order.
    /// [CN] 带已保存顺序启动：窗口布局一次后，栏上的项目已按该顺序排列。
    func testALaunchShowsTheSavedOrderInTheFirstLayout() throws {
        let key = "cyl.tabOrder.CYLTabBarController"
        UserDefaults.standard.set("[\"t0\",\"t5\",\"t1\",\"t2\",\"t3\",\"t4\",\"t6\",\"t7\"]", forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: newContext(),
            cylTabBarControllerTabBarItemsAttributes: (0..<8).map {
                [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
                 cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()] as [String: Any]
            },
            cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post",
                                            cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage()] as [String: Any],
            cylTabBarControllerPageResolver: resolver,
        ])
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        windows.append(window)
        window.layoutIfNeeded()
        let shown = (controller.tabBar.items ?? []).compactMap(\.title).filter { ["T0", "T1", "T2", "T3", "T4", "T5", "T6", "T7"].contains($0) }
        XCTAssertEqual(shown, ["T0", "T5", "T1"])
        XCTAssertEqual(controller.selectedViewController?.tabBarItem.title, "T0")
    }

    /// [EN] FlatDesign applies a new order after the sheet closes, through its setter path: tabs and bar items follow.
    /// [CN] 扁平样式在面板关闭后通过 setter 路径应用新顺序：Tab 与栏上项目随之改变。
    func testFlatDesignAppliesTheOrderAfterTheSheetCloses() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        let context = UUID().uuidString
        let image = UIImage(systemName: "house") ?? UIImage()
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: "Post", cylTabBarItemImage: image,
                                                cylPlusButtonKeepsItemsSymmetric: true], action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = (0..<8).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)", cylTabBarItemImage: image]
        }
        let controller = CYLTabBarController(viewControllers: (0..<8).map { _ in UIViewController() },
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in nil }, write: { _, _ in /* [EN] stores nothing [CN] 不存储 */ })
        screen = FakeScreen()
        controller.cylMoreSheetState.screen = screen.replacement
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        windows.append(window)
        let sheet = try present(controller)
        sheet.tableView(sheet.tableView, moveRowAt: IndexPath(row: 1, section: 0), to: IndexPath(row: 2, section: 0))
        let order = sheet.order
        XCTAssertEqual(Array(order.prefix(3)), ["t0", "t2", "t1"])
        sheet.doneTapped()
        XCTAssertEqual(identifiers(of: controller), order)
        var queue: [UIView] = [controller.view]
        var found: CYLFlatDesignTabBar?
        while found == nil && !queue.isEmpty {
            let view = queue.removeFirst()
            found = view as? CYLFlatDesignTabBar
            queue.append(contentsOf: view.subviews)
        }
        let bar = try XCTUnwrap(found)
        let shown = { (bar.items ?? []).compactMap(\.title).filter { ["T0", "T1", "T2"].contains($0) } }
        waitUntil("the bar follows") { shown() == ["T0", "T2", "T1"] }
    }

    // MARK: - [EN] A disabled tab is refused in every place [CN] 禁用的 Tab 在各处都被拒绝

    func testSelectingADisabledFoldedTabAsksNothing() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        let tab = controller.cylViewControllersIgnoringPlusButton()[1]
        tab.tabBarItem.isEnabled = false
        let selected = controller.selectedViewController
        XCTAssertFalse(controller.cylSelectFoldedTab(tab))
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(spy.asked.count + spy.selected.count, 0)
    }

    func testADisabledRowOfTheSheetCannotBeChosenButStillMoves() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        controller.cylViewControllersIgnoringPlusButton()[1].tabBarItem.isEnabled = false
        let sheet = try present(controller)
        let path = IndexPath(row: try XCTUnwrap(sheet.rows.firstIndex(of: .folded("t1"))), section: 0)
        XCTAssertFalse(sheet.tableView(sheet.tableView, shouldHighlightRowAt: path))
        XCTAssertNil(sheet.tableView(sheet.tableView, willSelectRowAt: path))
        sheet.tableView(sheet.tableView, didSelectRowAt: path)
        XCTAssertNotNil(screen.shown, "the sheet stays open")
        XCTAssertEqual(spy.asked.count + spy.selected.count, 0)
        let cell = sheet.tableView(sheet.tableView, cellForRowAt: path)
        XCTAssertTrue(cell.accessibilityTraits.contains(.notEnabled))
        XCTAssertLessThan(cell.contentView.alpha, 1)
        XCTAssertTrue(sheet.tableView(sheet.tableView, canMoveRowAt: path))
    }

    func testADisabledTabIsDisabledInTheCard() throws {
        let controller = shownController()
        controller.cylViewControllersIgnoringPlusButton()[1].tabBarItem.isEnabled = false
        controller.cylPresentMoreCard()
        let card = try XCTUnwrap(controller.cylPresentedTabCard)
        let disabled = try XCTUnwrap(descendant(of: card, identifier: "cyl.tabCard.row.t1") as? UIControl)
        let enabled = try XCTUnwrap(descendant(of: card, identifier: "cyl.tabCard.row.t2") as? UIControl)
        XCTAssertFalse(disabled.isEnabled)
        XCTAssertTrue(enabled.isEnabled)
    }

    func testADisabledRowOfTheMoreListCannotBeChosen() throws {
        let controller = shownController()
        controller.cylViewControllersIgnoringPlusButton()[1].tabBarItem.isEnabled = false
        let list = try XCTUnwrap(controller.cylLibraryMore)
        list.loadViewIfNeeded()
        let table = UITableView()
        let path = IndexPath(row: 0, section: 0)
        XCTAssertNil(list.tableView(table, willSelectRowAt: path))
        XCTAssertNotNil(list.tableView(table, willSelectRowAt: IndexPath(row: 1, section: 0)))
        let cell = list.tableView(table, cellForRowAt: path)
        XCTAssertTrue(cell.accessibilityTraits.contains(.notEnabled))
        XCTAssertLessThan(cell.contentView.alpha, 1)
    }

    func testAFlatDesignTabDisabledOnItsFlatItemIsRefused() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        let controller = shownController(style: "flatDesign")
        let tab = controller.cylViewControllersIgnoringPlusButton()[1]
        XCTAssertTrue(controller.cylTabCanBeChosen(tab))
        let item = tab.perform(NSSelectorFromString("cyl_tabBarItem"))?.takeUnretainedValue() as? NSObject
        try XCTUnwrap(item).setValue(false, forKey: "enabled")
        XCTAssertFalse(controller.cylTabCanBeChosen(tab))
        XCTAssertFalse(controller.cylSelectFoldedTab(tab))
    }

    func testADisabledFlatItemIsNotChosen() {
        XCTAssertFalse(CYLTabBarController.cylCanBeChosen(flatItem: FlatStateItem(false), tabBarItem: UITabBarItem()))
    }

    /// [EN] The flat item decides, not the `UITabBarItem`. [CN] 由扁平 item 决定，而不是 `UITabBarItem`。
    func testAnEnabledFlatItemIsChosen() {
        let tabBarItem = UITabBarItem()
        tabBarItem.isEnabled = false
        XCTAssertTrue(CYLTabBarController.cylCanBeChosen(flatItem: FlatStateItem(true), tabBarItem: tabBarItem))
    }

    /// [EN] An object without the key does not raise, and the `UITabBarItem` decides. [CN] 没有该 key 的对象不抛异常，由 `UITabBarItem` 决定。
    func testAFlatItemWithoutTheKeyLeavesTheDecisionToTheTabBarItem() {
        let tabBarItem = UITabBarItem()
        XCTAssertTrue(CYLTabBarController.cylCanBeChosen(flatItem: NSObject(), tabBarItem: tabBarItem))
        tabBarItem.isEnabled = false
        XCTAssertFalse(CYLTabBarController.cylCanBeChosen(flatItem: NSObject(), tabBarItem: tabBarItem))
    }

    // MARK: - [EN] The rows under right to left, dark mode and the largest text [CN] 从右到左、深色模式与最大字号下的行

    func testTheRowsMirrorRightToLeft() throws {
        for direction in [UITraitEnvironmentLayoutDirection.leftToRight, .rightToLeft] {
            let (sheet, path) = try laidOutSheet { $0.traitOverrides.layoutDirection = direction }
            let cell = try XCTUnwrap(sheet.tableView.cellForRow(at: path))
            let content = try XCTUnwrap(cell.contentView as? UIListContentView)
            let image = try XCTUnwrap(content.imageLayoutGuide).layoutFrame
            let text = try XCTUnwrap(content.textLayoutGuide).layoutFrame
            if direction == .rightToLeft {
                XCTAssertGreaterThan(image.midX, text.midX, "the icon leads on the right")
            } else {
                XCTAssertLessThan(image.midX, text.midX, "the icon leads on the left")
            }
        }
    }

    func testTheRowTextIsLightInDarkMode() throws {
        let (sheet, path) = try laidOutSheet { $0.traitOverrides.userInterfaceStyle = .dark }
        let cell = try XCTUnwrap(sheet.tableView.cellForRow(at: path))
        let label = try XCTUnwrap(label(in: cell.contentView, text: "T1"))
        XCTAssertEqual(label.traitCollection.userInterfaceStyle, .dark)
        var white: CGFloat = 0
        XCTAssertTrue(label.textColor.resolvedColor(with: label.traitCollection).getWhite(&white, alpha: nil))
        XCTAssertGreaterThan(white, 0.5)
    }

    func testTheRowsGrowWithTheLargestTextSize() throws {
        let measure = { (category: UIContentSizeCategory) throws -> (row: CGFloat, font: CGFloat) in
            let (sheet, path) = try self.laidOutSheet { $0.traitOverrides.preferredContentSizeCategory = category }
            let cell = try XCTUnwrap(sheet.tableView.cellForRow(at: path))
            let label = try XCTUnwrap(self.label(in: cell.contentView, text: "T1"))
            let needed = label.sizeThatFits(CGSize(width: label.bounds.width, height: .greatestFiniteMagnitude)).height
            XCTAssertLessThanOrEqual(needed, label.bounds.height + 1, "the title is not cut at \(category.rawValue)")
            return (cell.bounds.height, label.font.pointSize)
        }
        let normal = try measure(.large)
        let largest = try measure(.accessibilityExtraExtraExtraLarge)
        XCTAssertGreaterThan(largest.font, normal.font)
        XCTAssertGreaterThan(largest.row, normal.row)
    }

    /// [EN] The sheet's table in a window with the given traits, and the path of the folded row of "t1".
    /// [CN] 放入指定 trait 窗口中的面板表格，以及折叠行 "t1" 的位置。
    private func laidOutSheet(_ traits: (UIWindow) -> Void) throws -> (CYLMoreSheetViewController, IndexPath) {
        let sheet = try present(shownController())
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        traits(window)
        windows.append(window)
        sheet.view.frame = window.bounds
        window.addSubview(sheet.view)
        window.isHidden = false
        window.layoutIfNeeded()
        sheet.tableView.reloadData()
        sheet.tableView.layoutIfNeeded()
        return (sheet, IndexPath(row: try XCTUnwrap(sheet.rows.firstIndex(of: .folded("t1"))), section: 0))
    }

    private func label(in view: UIView, text: String) -> UILabel? {
        if let label = view as? UILabel, label.text == text { return label }
        return view.subviews.lazy.compactMap { self.label(in: $0, text: text) }.first
    }

    private func descendant(of view: UIView, identifier: String) -> UIView? {
        if view.accessibilityIdentifier == identifier { return view }
        return view.subviews.lazy.compactMap { self.descendant(of: $0, identifier: identifier) }.first
    }

    /// [EN] A presentation by UIKit, not by the fake screen. Skipped when the test host cannot complete one.
    /// [CN] 由 UIKit 真正弹出（不使用假屏幕）。测试宿主无法完成弹出时跳过。
    func testARealPresentationFinishesOnce() throws {
        let controller = shownController()
        var real = CYLMoreSheetScreen()
        real.dismiss = { $0.dismiss(animated: false, completion: $1) }
        controller.cylMoreSheetState.screen = real
        controller.cylPresentMoreSheet()
        let sheet = try XCTUnwrap(controller.cylPresentedMoreSheet)
        let navigation = try XCTUnwrap(sheet.navigationController)
        let start = Date()
        while (navigation.presentingViewController == nil || navigation.isBeingPresented) && Date().timeIntervalSince(start) < 10 {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01))
        }
        guard navigation.presentingViewController != nil, !navigation.isBeingPresented else {
            throw XCTSkip("the test host did not complete a presentation")
        }
        controller.cylPresentMoreSheet()
        XCTAssertTrue(controller.cylPresentedMoreSheet === sheet)
        var finishes = 0
        let finish = sheet.onFinish
        sheet.onFinish = { finishes += 1; finish?($0) }
        sheet.doneTapped()
        waitUntil("finished") { finishes > 0 }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
        XCTAssertEqual(finishes, 1)
        XCTAssertNil(controller.cylPresentedMoreSheet)
    }

    // MARK: - [EN] One test per way of tapping "More" [CN] 点击「更多」的每条路径各一个测试
    // [EN] A test that sets `controller.delegate = spy` replaces the library's tap delegate: it runs the E15 configuration
    //      (docs/More-Sheet.md). The first test below keeps the installed delegate.
    // [CN] 设置 `controller.delegate = spy` 的测试会替换库的点击代理，即运行在 E15 配置下（docs/More-Sheet.md）。下面第一个测试保留已安装的代理。

    func testTheLibraryTapDelegateRefusesMore() throws {
        let controller = shownController()
        let tapDelegate = try XCTUnwrap((controller as UITabBarController).delegate as? CYLLibraryMoreTapDelegate)
        var reports = 0
        controller.cylMoreSheetState.didReorder = { _ in reports += 1 }
        let selected = controller.selectedViewController
        let more = try XCTUnwrap(controller.cylLibraryMore)
        XCTAssertFalse(tapDelegate.tabBarController(controller, shouldSelect: more))
        XCTAssertNotNil(controller.cylPresentedMoreSheet)
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertNil(controller.cylDelegate, "no app delegate that could be told")
        XCTAssertEqual(reports, 0)
    }

    func testTheControllerAsItsOwnDelegateRefusesMore() throws {
        let controller = shownController()
        // [EN] The conformance is declared outside Swift, so it is cast. [CN] 协议遵循声明在 Swift 之外，因此做类型转换。
        controller.delegate = try XCTUnwrap((controller as AnyObject) as? UITabBarControllerDelegate)
        let selected = controller.selectedViewController
        let more = try XCTUnwrap(controller.cylLibraryMore)
        XCTAssertFalse(controller.tabBarController(controller, shouldSelect: more))
        XCTAssertNotNil(controller.cylPresentedMoreSheet)
        XCTAssertTrue(controller.selectedViewController === selected)
    }

    func testAFlatDesignTapOnMoreReportsNothing() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        let context = UUID().uuidString
        let image = UIImage(systemName: "house") ?? UIImage()
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: "Post", cylTabBarItemImage: image,
                                                cylPlusButtonKeepsItemsSymmetric: true], action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = (0..<8).map { [cylTabBarItemTitle: "T\($0)", cylTabBarItemImage: image] }
        let controller = CYLTabBarController(viewControllers: (0..<8).map { _ in UIViewController() },
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        screen = FakeScreen()
        controller.cylMoreSheetState.screen = screen.replacement
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        windows.append(window)
        var queue: [UIView] = [controller.view]
        var found: CYLFlatDesignTabBar?
        while found == nil && !queue.isEmpty {
            let next = queue.removeFirst()
            found = next as? CYLFlatDesignTabBar
            queue.append(contentsOf: next.subviews)
        }
        let bar = try XCTUnwrap(found)
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let index = try XCTUnwrap(bar.cylFlatDesignStorage.items?.firstIndex { $0 === more.cyl_tabBarItem })
        let spy = SelectionSpy()
        controller.delegate = spy
        let selected = controller.selectedViewController
        bar.cylTabBarDidSelectButton(bar.cylFlatDesignStorage.buttons[index])
        XCTAssertNotNil(controller.cylPresentedMoreSheet)
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(spy.asked.count, 0)
        XCTAssertEqual(spy.selected.count, 0)
        XCTAssertEqual(spy.controls, 0)
    }

    func testAHostViewReportsOnlyTheChosenRow() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        windows.append(window)
        let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(hostView)
        var reports: [String] = []
        hostView.didSelectTab = { reports.append("\($0) \($1)") }
        hostView.configuration = [
            cylTabBarControllerContext: newContext(),
            cylTabBarControllerTabBarItemsAttributes: (0..<8).map { [cylTabBarItemTitle: "T\($0)", cylTabBarItemIdentifier: "t\($0)"] },
            cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post",
                                            cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage()] as [String: Any],
        ]
        waitUntil("built") {
            hostView.layoutIfNeeded()
            return hostView.tabBarController != nil
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        let controller = try XCTUnwrap(hostView.tabBarController)
        screen = FakeScreen()
        controller.cylMoreSheetState.screen = screen.replacement
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let folded = more.tabs.count
        reports = []

        XCTAssertFalse(hostView.cylTabBarController(controller, shouldSelectViewController: more))
        var sheet = try XCTUnwrap(controller.cylPresentedMoreSheet)
        sheet.loadViewIfNeeded()
        XCTAssertFalse(sheet.tableView.isEditing, "a plain list")
        sheet.doneTapped()
        XCTAssertEqual(reports, [], "nothing for a dismissal")

        XCTAssertFalse(hostView.cylTabBarController(controller, shouldSelectViewController: more))
        sheet = try XCTUnwrap(controller.cylPresentedMoreSheet)
        sheet.loadViewIfNeeded()
        sheet.tableView(sheet.tableView, didSelectRowAt: IndexPath(row: 0, section: 0))
        waitUntil("reported") { !reports.isEmpty }
        XCTAssertEqual(reports, ["\(8 - folded) t\(8 - folded)"])
    }

    /// [EN] A host view's static rows (`cylTabBarItemLongPressItems`) on a tab and on the plus button become the card's rows,
    ///      and a chosen row is reported with the tab's index, identifier and title, and the row's identifier (docs/Tab-Card.md).
    /// [CN] 宿主视图中 Tab 与 PlusButton 的静态行成为卡片行，选中行时上报 Tab 的下标、标识、标题与行的标识。
    func testAHostViewShowsStaticLongPressRowsAndReportsTheChosenOne() throws {
        let rows: [Any] = [
            ["identifier": "new", "title": "New", "kind": "create"],
            ["identifier": "off", "title": "Off", "enabled": false, "showsUnreadDot": true],
            ["title": "no identifier"], ["identifier": "no title"], "not a row",
        ]
        let hostView = try hostViewWithRows(tabRows: rows, plusRows: [["identifier": "scan", "title": "Scan"]])
        var reports: [String] = []
        hostView.didSelectLongPressItem = { reports.append("\($0) \($1) \($2) \($3)") }
        let controller = try XCTUnwrap(hostView.tabBarController)
        let block = try XCTUnwrap(controller.cyl_itemsForLongPressControlBlock)
        let tabs = controller.cylViewControllersIgnoringPlusButton()

        let second = block(controller, try XCTUnwrap(tabs[1].cyl_tabButton))
        XCTAssertEqual(second.map { $0.identifier }, ["new", "off"])
        XCTAssertEqual(second.map { $0.title }, ["New", "Off"])
        XCTAssertEqual(second.map { $0.kind }, [.create, .normal])
        XCTAssertEqual(second.map { $0.isEnabled }, [true, false])
        XCTAssertEqual(second.map { $0.showsUnreadDot }, [false, true])
        second.first.map { $0.action?($0) }
        XCTAssertEqual(block(controller, try XCTUnwrap(tabs[0].cyl_tabButton)).count, 0, "a tab without rows")

        let plus = try XCTUnwrap(CYLPlusButton(forTabBarContext: controller.context))
        let plusItems = block(controller, plus)
        XCTAssertEqual(plusItems.map { $0.identifier }, ["scan"])
        plusItems.first.map { $0.action?($0) }
        XCTAssertEqual(reports, ["1 t1 new T1", "-1 post scan Post"])

        // [EN] The library's own long press path presents the card. [CN] 库自身的长按路径弹出卡片。
        controller.cylReportLongPress(on: try XCTUnwrap(tabs[1].cyl_tabButton))
        XCTAssertNotNil(controller.cylPresentedTabCard)
    }

    /// [EN] Every bar tab gets its own rows, on both sides of the plus button, with identifiers and with titles only.
    /// [CN] 栏上每个 Tab（PlusButton 两侧，有标识或仅有标题）都得到自己的行。
    func testAHostViewGivesEveryBarTabItsOwnStaticRows() throws {
        for identified in [true, false] {
            let hostView = try hostViewWithRows(tabRows: nil, plusRows: nil, everyTabHasARow: true, identified: identified)
            var reports: [String] = []
            hostView.didSelectLongPressItem = { index, _, row, title in reports.append("\(index) \(row) \(title)") }
            let controller = try XCTUnwrap(hostView.tabBarController)
            let block = try XCTUnwrap(controller.cyl_itemsForLongPressControlBlock)
            let plus = try XCTUnwrap(CYLPlusButton(forTabBarContext: controller.context))
            let plusX = plus.convert(plus.bounds, to: nil).midX
            var sides = Set<Bool>()
            var expected: [String] = []
            for (index, tab) in controller.cylViewControllersIgnoringPlusButton().enumerated() {
                guard let button = tab.cyl_tabButton, button.window != nil, !button.isHidden else { continue }
                let items = block(controller, button)
                XCTAssertEqual(items.map { $0.identifier }, ["r\(index)"], "identified \(identified), tab \(index)")
                items.first.map { $0.action?($0) }
                expected.append("\(index) r\(index) T\(index)")
                sides.insert(button.convert(button.bounds, to: nil).midX > plusX)
            }
            XCTAssertEqual(reports, expected, "identified \(identified)")
            XCTAssertEqual(sides, [true, false], "tabs on both sides of the plus button")
            hostView.removeFromSuperview()
        }
    }

    /// [EN] The two cases of the fixture the wrappers share (CrossPlatform/wrapper-fixtures/long_press_items.json), read as the
    ///      wrappers pass it, as JSON: the titles of the card's rows and the report of the first row.
    /// [CN] 封装层共用用例文件的两个场景，按封装层传入的 JSON 读取：卡片各行标题与第一行的上报内容。
    func testAHostViewMatchesTheWrappersLongPressFixture() throws {
        let json = """
        {"CYLTabBarControllerTabBarItemsAttributes": [
           {"CYLTabBarItemTitle": "Home", "CYLTabBarItemIdentifier": "home"},
           {"CYLTabBarItemTitle": "Message", "CYLTabBarItemIdentifier": "message", "CYLTabBarItemLongPressItems": [
              {"identifier": "mark", "title": "Mark as read", "kind": "normal", "showsUnreadDot": true},
              {"identifier": "new", "title": "New item", "kind": "create"}]},
           {"CYLTabBarItemTitle": "Me", "CYLTabBarItemIdentifier": "me"},
           {"CYLTabBarItemTitle": "Settings", "CYLTabBarItemIdentifier": "settings"}],
         "CYLTabBarControllerPlusButton": {"CYLTabBarItemImage": "system:ic_menu_add", "CYLTabBarItemTitle": "Menu",
           "CYLTabBarItemIdentifier": "plus",
           "CYLTabBarItemLongPressItems": [{"identifier": "p1", "title": "Plus first", "kind": "normal"}]}}
        """
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        windows.append(window)
        let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(hostView)
        var report: [String] = []
        hostView.didSelectLongPressItem = { report = ["\($0)", $1, $2, $3] }
        XCTAssertTrue(hostView.setConfigurationJSON(json))
        waitUntil("built") {
            hostView.layoutIfNeeded()
            return hostView.tabBarController != nil
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        let controller = try XCTUnwrap(hostView.tabBarController)
        _ = newContext(controller.context ?? "")
        let block = try XCTUnwrap(controller.cyl_itemsForLongPressControlBlock)

        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton()[1].cyl_tabButton)
        let rows = block(controller, tab)
        XCTAssertEqual(rows.map { $0.title }, ["Mark as read", "New item"])
        rows.first.map { $0.action?($0) }
        XCTAssertEqual(report, ["1", "message", "mark", "Message"])

        tab.cyl_tabBarChildViewControllerIndex = Int.max
        let fallbackRows = block(controller, tab)
        XCTAssertEqual(fallbackRows.map { $0.title }, ["Mark as read", "New item"])
        report = []
        fallbackRows.first.map { $0.action?($0) }
        XCTAssertEqual(report, ["1", "message", "mark", "Message"])

        let plusRows = block(controller, try XCTUnwrap(CYLPlusButton(forTabBarContext: controller.context)))
        XCTAssertEqual(plusRows.map { $0.title }, ["Plus first"])
        plusRows.first.map { $0.action?($0) }
        XCTAssertEqual(report, ["-1", "plus", "p1", "Menu"])
    }

    /// [EN] Without static rows no block is set, so lifting after a long press behaves as before; a long press on "More" still
    ///      opens the library's card.
    /// [CN] 没有静态行时不设置 block，长按后抬手的行为与之前相同；长按「更多」仍弹出库的卡片。
    func testAHostViewWithoutStaticRowsHasOnlyTheMoreCard() throws {
        let hostView = try hostViewWithRows(tabRows: nil, plusRows: nil)
        let controller = try XCTUnwrap(hostView.tabBarController)
        XCTAssertNil(controller.cyl_itemsForLongPressControlBlock)
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton()[1].cyl_tabButton)
        controller.cylReportLongPress(on: tab)
        XCTAssertNil(controller.cylPresentedTabCard)
        controller.cylReportLongPress(on: try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton))
        XCTAssertNotNil(controller.cylPresentedTabCard)
    }

    /// [EN] A built host view with eight tabs and a plus button; the second tab and the plus button take the rows.
    /// [CN] 已创建的宿主视图：八个 Tab 与一个 PlusButton；第二个 Tab 与 PlusButton 带静态行。
    private func hostViewWithRows(tabRows: [Any]?, plusRows: [Any]?, everyTabHasARow: Bool = false,
                                  identified: Bool = true) throws -> CYLTabBarHostView {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        windows.append(window)
        let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(hostView)
        var tabs: [[String: Any]] = (0..<8).map { [cylTabBarItemTitle: "T\($0)", cylTabBarItemIdentifier: "t\($0)"] }
        tabs[1][cylTabBarItemLongPressItems] = tabRows
        if everyTabHasARow {
            for index in tabs.indices {
                tabs[index][cylTabBarItemLongPressItems] = [["identifier": "r\(index)", "title": "R"]]
                if !identified { tabs[index][cylTabBarItemIdentifier] = nil }
            }
        }
        var plus: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemIdentifier: "post",
                                   cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage()]
        plus[cylTabBarItemLongPressItems] = plusRows
        hostView.configuration = [cylTabBarControllerContext: newContext(), cylTabBarControllerTabBarItemsAttributes: tabs,
                                  cylTabBarControllerPlusButton: plus]
        waitUntil("built") {
            hostView.layoutIfNeeded()
            return hostView.tabBarController != nil
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        return hostView
    }

    /// [EN] E15: the app's own delegate lets UIKit select "More"; the sheet opens once the list has appeared. Closing it without
    /// a choice leaves "More" selected: that is what happens, not a promise.
    /// [CN] E15：App 自己的代理让 UIKit 选中「更多」，列表出现后弹出面板。不选择直接关闭后「更多」仍为选中项：这是实际行为，并非承诺。
    func testMoreSelectedByAnAppDelegateOpensTheSheet() throws {
        let controller = shownController()
        let spy = SelectionSpy()
        controller.delegate = spy
        let more = try XCTUnwrap(controller.cylLibraryMore)
        controller.selectedViewController = more
        XCTAssertTrue(controller.selectedViewController === more)
        // [EN] The test host delivers no finished appearance, so the test calls it; that UIKit does is device step M3.
        // [CN] 测试宿主不会完成显示过程，因此由测试调用；UIKit 是否调用由真机步骤 M3 验证。
        more.viewDidAppear(false)
        waitUntil("sheet") { controller.cylPresentedMoreSheet != nil }
        let asked = spy.asked.count
        let selected = spy.selected.count
        let controls = spy.controls
        let sheet = try XCTUnwrap(controller.cylPresentedMoreSheet)
        sheet.loadViewIfNeeded()
        sheet.doneTapped()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
        XCTAssertTrue(controller.selectedViewController === more)
        XCTAssertNil(controller.cylPresentedMoreSheet)
        XCTAssertEqual(spy.asked.count, asked)
        XCTAssertEqual(spy.selected.count, selected)
        XCTAssertEqual(spy.controls, controls)
    }

    func testALateTouchOnMoreAsksTheAppDelegate() throws {
        // [EN] A delegate that passes the question to the controller, then one that accepts "More" (E15).
        // [CN] 先用把问题转给 controller 的代理，再用接受「更多」的代理（E15）。
        for accepts in [false, true] {
            let controller = shownController()
            let spy = SelectionSpy()
            controller.delegate = spy
            if !accepts {
                spy.answer = { tabBarController, viewController in
                    (tabBarController as? CYLTabBarController)?.tabBarController(tabBarController, shouldSelect: viewController) ?? true
                }
            }
            let more = try XCTUnwrap(controller.cylLibraryMore)
            let button = try XCTUnwrap(more.cyl_tabButton)
            let selected = controller.selectedViewController
            controller.cylSelectTabAfterLostTouch(on: button)
            XCTAssertEqual(spy.asked.count, 1, "accepts \(accepts)")
            XCTAssertTrue(controller.selectedViewController === (accepts ? more : selected), "accepts \(accepts)")
            XCTAssertEqual(spy.selected.count, accepts ? 1 : 0, "accepts \(accepts)")
            if !accepts {
                XCTAssertEqual(spy.controls, 0)
                XCTAssertNotNil(controller.cylPresentedMoreSheet)
            }
        }
    }

    // MARK: - [EN] Helpers [CN] 辅助

    private func titles(_ range: Range<Int>, prefix: String) -> [String] {
        range.map { prefix + String($0) }
    }

    private func identifiers(of controller: CYLTabBarController) -> [String] {
        controller.cylExplicitTabIdentifiers().compactMap { $0 }
    }

    /// [EN] Every page made for "tN" still has that identifier and the title "TN". [CN] 为「tN」创建的页面仍使用该标识与标题「TN」。
    /// [EN] A different image for each tab. [CN] 每个 Tab 使用不同的图片。
    private static func icon(_ index: Int) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 16 + index, height: 16)).image { context in
            context.fill(CGRect(x: 0, y: 0, width: 16 + index, height: 16))
        }
    }

    private func assertPaired(_ controller: CYLTabBarController, file: StaticString = #filePath, line: UInt = #line) {
        let shown = controller.cylViewControllersIgnoringPlusButton().compactMap { ($0 as? CountingViewController)?.page }
        XCTAssertEqual(shown.count, 8, file: file, line: line)
        XCTAssertEqual(identifiers(of: controller), shown, file: file, line: line)
        let titles = shown.map { "T" + $0.dropFirst() }
        XCTAssertEqual(controller.cylViewControllersIgnoringPlusButton().compactMap { $0.tabBarItem.title }, titles, file: file, line: line)
        XCTAssertEqual(controller.cylViewControllersIgnoringPlusButton().map { $0.tabBarItem.image?.size.width },
                       shown.map { CGFloat(16 + (Int($0.dropFirst()) ?? 0)) }, "icons", file: file, line: line)
        let attributes = controller.cylTabBarItemsAttributesByRemovingPlusSlot(controller.tabBarItemsAttributes) ?? []
        XCTAssertEqual(attributes.compactMap { $0[cylTabBarItemIdentifier] as? String }, shown,
                       file: file, line: line)
    }

    private func present(_ controller: CYLTabBarController,
                         onChoose: ((UIViewController) -> Void)? = nil) throws -> CYLMoreSheetViewController {
        controller.cylPresentMoreSheet(onChoose: onChoose)
        let sheet = try XCTUnwrap(controller.cylPresentedMoreSheet)
        sheet.loadViewIfNeeded()
        return sheet
    }

    private func waitUntil(_ what: String, _ condition: () -> Bool) {
        let start = Date()
        while !condition() && Date().timeIntervalSince(start) < 30 {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01))
        }
        XCTAssertTrue(condition(), what)
    }

    private func shownController(tabCount: Int = 3, style: String? = nil, plusButton: Bool = true,
                                 selected: Int? = nil) -> CYLTabBarController {
        let tabs: [[String: Any]] = (0..<tabCount).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
             cylTabBarItemImage: Self.icon($0)]
        }
        // [EN] An image: without one no plus button is registered. [CN] 需要图片：没有图片时不会注册 PlusButton。
        let symmetricPlusButton: [String: Any] = [cylTabBarItemTitle: "Post",
                                                  cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage(),
                                                  cylPlusButtonKeepsItemsSymmetric: true]
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { identifier, _ in
            let page = CountingViewController()
            page.page = identifier
            return page
        }
        var configuration: [String: Any] = [
            cylTabBarControllerContext: newContext(),
            cylTabBarControllerTabBarItemsAttributes: tabs,
            cylTabBarControllerPageResolver: resolver,
        ]
        configuration[cylTabBarControllerPlusButton] = plusButton ? symmetricPlusButton : nil
        configuration[cylTabBarControllerStyleType] = style
        let controller = CYLTabBarController(configuration: configuration)
        // [EN] No test writes to the user defaults. [CN] 测试不写入 UserDefaults。
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in nil }, write: { _, _ in /* [EN] stores nothing [CN] 不存储 */ })
        screen = FakeScreen()
        controller.cylMoreSheetState.screen = screen.replacement
        // [EN] Selected before the window shows, so that the page's view is placed. A reset shows a page on the bar again
        //      only when its view was placed: without one the test would not run that path (it asserts `view.window` first).
        // [CN] 在窗口显示前选中，使该页面的视图被放置。重置时只有视图已放置的栏上页面才会重新显示：否则测试不会走到这条路径
        //      （测试会先断言 `view.window`）。
        if let selected {
            controller.selectedViewController = controller.cylViewControllersIgnoringPlusButton()[selected]
        }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        windows.append(window)
        return controller
    }
}

/// [EN] One presented controller; dismissal completes at once. [CN] 记录一个弹出的控制器；关闭立即完成。
private final class FakeScreen {
    var shown: UIViewController?
    private var presenter: UIViewController?
    var onDismiss: () -> Void = { /* [EN] a test sets it [CN] 由测试设置 */ }

    var replacement: CYLMoreSheetScreen {
        CYLMoreSheetScreen(presented: { [self] host in host === presenter ? shown : nil },
                           present: { [self] host, presented in
                               presenter = host
                               shown = presented
                           },
                           dismiss: { [self] _, completion in
                               onDismiss()
                               shown = nil
                               completion()
                           },
                           presenting: { [self] controller in controller === shown ? presenter : nil })
    }
}

/// [EN] Counts the changes of its parent. [CN] 统计父控制器变化次数。
private final class CountingViewController: UIViewController {
    var moves = 0
    var appearances = 0
    var appearanceStack: [String] = []
    var page = ""
    var events: [String] = []

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        appearances += 1
        appearanceStack = Array(Thread.callStackSymbols.prefix(25))
        events.append("willAppear")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        events.append("didAppear")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        events.append("willDisappear")
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        events.append("didDisappear")
    }

    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent)
        moves += 1
    }
}

private final class SelectionSpy: NSObject, CYLTabBarControllerDelegate {
    var reorders: [[String]] = []
    var asked: [UIViewController] = []
    var selected: [UIViewController] = []
    var controls = 0
    var answer: (UITabBarController, UIViewController) -> Bool = { _, _ in true }

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        asked.append(viewController)
        return answer(tabBarController, viewController)
    }

    func tabBarController(_: UITabBarController, didSelect viewController: UIViewController) {
        selected.append(viewController)
    }

    func tabBarController(_: CYLTabBarController, didSelect _: UIControl) {
        controls += 1
    }

    func tabBarController(_: CYLTabBarController, didReorderTabsWithIdentifiers identifiers: [String]) {
        reorders.append(identifiers)
    }
}

/// [EN] The enabled state declared as the flat item declares it. [CN] 按扁平 item 的方式声明启用状态。
private final class FlatStateItem: NSObject {
    private let state: Bool

    init(_ state: Bool) {
        self.state = state
    }

    @objc(enabled) var isEnabled: Bool {
        @objc(isEnabled) get { state }
    }
}
