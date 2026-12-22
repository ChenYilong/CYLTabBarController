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
                tabs[2].cyl_tabBarItemIdentifier = "t1"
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

    // MARK: - [EN] Helpers [CN] 辅助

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
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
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

    var replacement: CYLMoreSheetScreen {
        CYLMoreSheetScreen(presented: { [self] _ in shown },
                           present: { [self] _, presented in shown = presented },
                           dismiss: { [self] _, completion in
                               shown = nil
                               completion()
                           })
    }
}

private final class SelectionSpy: NSObject, CYLTabBarControllerDelegate {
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
}
