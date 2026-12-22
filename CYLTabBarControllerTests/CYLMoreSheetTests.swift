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

    override func tearDown() {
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
            controller.cylMoreSheetState.store.read = { _ in reads += 1; return nil }
            let sheet = try present(controller)
            XCTAssertEqual(sheet.order, [])
            XCTAssertFalse(sheet.tableView.isEditing)
            XCTAssertNil(sheet.navigationItem.leftBarButtonItem)
            XCTAssertNil(sheet.tableView(sheet.tableView, viewForHeaderInSection: 0))
            XCTAssertEqual(sheet.tableView(sheet.tableView, numberOfRowsInSection: 0), 2, "the folded tabs")
            XCTAssertEqual(reads, 0)
            sheet.doneTapped()
            waitUntil("dismissed") { self.screen.shown == nil }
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
        tabs[0].cylRememberBadge(true)
        tabs[1].cylRememberBadge(true)
        let sheet = try present(controller)
        XCTAssertTrue(sheet.tableView.isEditing)
        let movable = sheet.tableView(sheet.tableView, cellForRowAt: IndexPath(row: 1, section: 0))
        XCTAssertNil(movable.editingAccessoryView)
        XCTAssertNil(movable.accessoryView)
        let content = try XCTUnwrap(movable.contentConfiguration as? UIListContentConfiguration)
        XCTAssertEqual(content.secondaryAttributedText?.string, "●")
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
            cylTabBarControllerContext: UUID().uuidString,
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

    // MARK: - [EN] Helpers [CN] 辅助

    private func titles(_ range: Range<Int>, prefix: String) -> [String] {
        range.map { prefix + String($0) }
    }

    private func identifiers(of controller: CYLTabBarController) -> [String] {
        controller.cylExplicitTabIdentifiers().compactMap { $0 }
    }

    /// [EN] Every page made for "tN" still has that identifier and the title "TN". [CN] 为「tN」创建的页面仍使用该标识与标题「TN」。
    private func assertPaired(_ controller: CYLTabBarController, file: StaticString = #filePath, line: UInt = #line) {
        let shown = controller.cylViewControllersIgnoringPlusButton().compactMap { ($0 as? CountingViewController)?.page }
        XCTAssertEqual(shown.count, 8, file: file, line: line)
        XCTAssertEqual(identifiers(of: controller), shown, file: file, line: line)
        let titles = shown.map { "T" + $0.dropFirst() }
        XCTAssertEqual(controller.cylViewControllersIgnoringPlusButton().compactMap { $0.tabBarItem.title }, titles, file: file, line: line)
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

    private func shownController(tabCount: Int = 3) -> CYLTabBarController {
        let tabs: [[String: Any]] = (0..<tabCount).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
             cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
        }
        // [EN] An image: without one no plus button is registered. [CN] 需要图片：没有图片时不会注册 PlusButton。
        let plusButton: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage(),
                                         cylPlusButtonKeepsItemsSymmetric: true]
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { identifier, _ in
            let page = CountingViewController()
            page.page = identifier
            return page
        }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: UUID().uuidString,
            cylTabBarControllerTabBarItemsAttributes: tabs,
            cylTabBarControllerPlusButton: plusButton,
            cylTabBarControllerPageResolver: resolver,
        ])
        // [EN] No test writes to the user defaults. [CN] 测试不写入 UserDefaults。
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in nil }, write: { _, _ in })
        screen = FakeScreen()
        controller.cylMoreSheetState.screen = screen.replacement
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

    var replacement: CYLMoreSheetScreen {
        CYLMoreSheetScreen(presented: { [self] _ in shown },
                           present: { [self] host, presented in
                               presenter = host
                               shown = presented
                           },
                           dismiss: { [self] _, completion in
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

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        appearances += 1
        appearanceStack = Array(Thread.callStackSymbols.prefix(25))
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

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        asked.append(viewController)
        return true
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        selected.append(viewController)
    }

    func tabBarController(_ tabBarController: CYLTabBarController, didSelect control: UIControl) {
        controls += 1
    }

    func tabBarController(_ tabBarController: CYLTabBarController, didReorderTabsWithIdentifiers identifiers: [String]) {
        reorders.append(identifiers)
    }
}
