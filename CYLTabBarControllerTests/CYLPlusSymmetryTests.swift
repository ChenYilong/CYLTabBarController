//
//  CYLPlusSymmetryTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import UIKit
@testable import CYLTabBarController

/**
 [EN] The symmetric plus button layout against the shared case table docs/PlusButton-Symmetry-Cases.json, read by path, so the
      table is the only copy of the expected rows.
 [CN] 按共用用例表 docs/PlusButton-Symmetry-Cases.json 检查 PlusButton 对称布局；按路径读取，期望值只有这一份。
 */
final class CYLPlusSymmetryTests: XCTestCase {

    private func cases(file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("docs/PlusButton-Symmetry-Cases.json")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        return try XCTUnwrap(object as? [String: Any])
    }

    func testEveryRowOfTheCaseTable() throws {
        let rows = try XCTUnwrap(cases()["expected"] as? [[String: Any]])
        XCTAssertFalse(rows.isEmpty)
        for row in rows {
            let tabCount = try XCTUnwrap(row["n"] as? Int)
            let capacity = row["capacity"] as? Int
            let expected = CYLPlusLayout(visible: try XCTUnwrap(row["visible"] as? [Int]), more: try XCTUnwrap(row["more"] as? [Int]),
                                         plusIndex: try XCTUnwrap(row["plusIndex"] as? Int))
            let requested: [Int?] = [nil, 0, tabCount / 2, tabCount, tabCount + 1]
            for requestedIndex in requested {
                XCTAssertEqual(CYLPlusSymmetry.resolve(tabCount: tabCount, capacity: capacity, requestedIndex: requestedIndex,
                                                       isLiquidGlassSlot: false, symmetric: true),
                               expected, "capacity \(String(describing: capacity)), n \(tabCount)")
            }
        }
    }

    /// [EN] The `C` of every iOS row of the table, from the predicate that row names. [CN] 用例表中每个 iOS 行的 `C`，按该行的判定条件计算。
    func testCapacityOfEveryIOSStyleRow() throws {
        let styles = try XCTUnwrap(cases()["styles"] as? [[String: Any]])
        let predicates: [String: (alwaysHasSlot: Bool, hasPlusPage: Bool)] = [
            "ios-flatDesign": (CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: true, hasFlatDesignTabBar: true, isLiquidGlassActive: false,
                                                             isCYLTabBar: false), false),
            "ios-liquidGlass": (CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: false, hasFlatDesignTabBar: false, isLiquidGlassActive: true,
                                                              isCYLTabBar: true), false),
            "ios-classic-page": (false, true),
            "ios-classic-noPage": (false, false),
            "ios-systemTabBar-page": (CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: false, hasFlatDesignTabBar: false,
                                                                    isLiquidGlassActive: true, isCYLTabBar: false), true),
            "ios-systemTabBar-noPage": (CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: false, hasFlatDesignTabBar: false,
                                                                      isLiquidGlassActive: true, isCYLTabBar: false), false),
            "ios-flatDesignWithoutItsBar-page": (CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: true, hasFlatDesignTabBar: false,
                                                                               isLiquidGlassActive: true, isCYLTabBar: true), true),
            "ios-flatDesignWithoutItsBar-noPage": (CYLPlusSymmetry.alwaysHasSlot(isFlatDesign: true, hasFlatDesignTabBar: false,
                                                                                 isLiquidGlassActive: true, isCYLTabBar: true), false),
        ]
        var checked = 0
        for style in styles where style["platform"] as? String == "ios" {
            let identifier = try XCTUnwrap(style["id"] as? String)
            let predicate = try XCTUnwrap(predicates[identifier], identifier)
            XCTAssertEqual(CYLPlusSymmetry.capacity(alwaysHasSlot: predicate.alwaysHasSlot, hasPlusPage: predicate.hasPlusPage),
                           style["capacity"] as? Int, identifier)
            checked += 1
        }
        XCTAssertEqual(checked, predicates.count)
    }

    /// [EN] The false rows: the pure function agrees with the controller's own slot rule. [CN] false 的行：纯函数与控制器自身的 slot 规则一致。
    func testThePreviousReleaseRuleMatchesTheControllersSlotRule() {
        for requestedIndex in [Int?.none, 0, 1, 2, 4] {
            for tabCount in [2, 4] {
                let controller = makeController(tabCount: tabCount, requestedIndex: requestedIndex)
                let isLiquidGlassSlot = CYLConstants.isLiquidGlassActive() && controller.cyl_tabBar is CYLTabBar
                XCTAssertEqual(controller.cylPlusSlotIndex(forTabCount: tabCount),
                               CYLPlusSymmetry.previousSlotIndex(tabCount: tabCount, requestedIndex: requestedIndex,
                                                                 isLiquidGlassSlot: isLiquidGlassSlot),
                               "n \(tabCount), requested \(String(describing: requestedIndex))")
            }
        }
    }

    /// [EN] True (and not set): the controller's slot follows the table and ignores the requested index.
    /// [CN] true（及未设置）：控制器的 slot 按用例表放置，忽略请求的下标。
    func testTheSymmetricSlotIgnoresTheRequestedIndex() {
        for requestedIndex in [Int?.none, 0, 1, 4] {
            for tabCount in [2, 4, 5, 6] {
                let controller = makeController(tabCount: tabCount, requestedIndex: requestedIndex, symmetric: true)
                XCTAssertEqual(controller.cylPlusSlotIndex(forTabCount: tabCount), tabCount < 4 ? tabCount / 2 : 2,
                               "n \(tabCount), requested \(String(describing: requestedIndex))")
            }
        }
    }

    /// [EN] Reloading with more tabs moves the slot; the selected tab stays the same one of the app's order.
    /// [CN] 重新加载为更多 Tab 时 slot 会移动；选中的仍是 App 顺序中的同一个 Tab。
    func testReloadKeepsTheSelectedAppPosition() {
        let controller = makeController(tabCount: 4, requestedIndex: nil, symmetric: true)
        controller.loadViewIfNeeded()
        controller.cyl_selectedIndexIgnoringPlusButton = 2
        controller.reloadTabBarItems(withAttributes: (0..<6).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
             cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
        })
        XCTAssertEqual(controller.cyl_selectedIndexIgnoringPlusButton, 2)
    }

    /// [EN] Three tabs fold into the library "More": a folded tab selected in code is reported as itself.
    /// [CN] 三个 Tab 收入库「更多」：代码选中的折叠 Tab 按其自身上报。
    func testThreeTabsFoldIntoTheLibraryMore() {
        let controller = makeController(tabCount: 3, requestedIndex: nil, symmetric: true)
        controller.loadViewIfNeeded()
        XCTAssertNotNil(controller.cylLibraryMore)
        XCTAssertEqual(controller.cylViewControllersIgnoringPlusButton().count, 3)
        for appIndex in [2, 0, 1] {
            controller.cyl_selectedIndexIgnoringPlusButton = UInt(appIndex)
            XCTAssertEqual(controller.cyl_selectedIndexIgnoringPlusButton, UInt(appIndex))
            XCTAssertTrue(controller.selectedViewController === controller.cylViewControllersIgnoringPlusButton()[appIndex])
        }
    }

    func testFiveTabsAlsoFoldIntoTheLibraryMore() {
        let controller = makeController(tabCount: 5, requestedIndex: nil, symmetric: true)
        controller.loadViewIfNeeded()
        XCTAssertNotNil(controller.cylLibraryMore)
        XCTAssertEqual(controller.cylViewControllersIgnoringPlusButton().count, 5)
        XCTAssertFalse((controller.tabBar.items ?? []).contains(controller.moreNavigationController.tabBarItem))
        controller.cyl_selectedIndexIgnoringPlusButton = 4
        XCTAssertEqual(controller.cyl_selectedIndexIgnoringPlusButton, 4)
    }

    /// [EN] Without symmetric folding the host view leaves UIKit's "More" as the previous release did.
    /// [CN] 未使用对称布局时，宿主视图对 UIKit 的「更多」保持上一版本的行为。
    func testHostViewLeavesUIKitsMoreAloneWithoutSymmetricFolding() throws {
        for withPlusButton in [false, true] {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            let root = UIViewController()
            window.rootViewController = root
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
            root.view.addSubview(hostView)
            var configuration: [String: Any] = [
                cylTabBarControllerContext: "symmetry-host-\(withPlusButton)",
                cylTabBarControllerTabBarItemsAttributes: (0..<6).map { [cylTabBarItemTitle: "T\($0)", cylTabBarItemIdentifier: "t\($0)"] },
            ]
            if withPlusButton {
                configuration[cylTabBarControllerPlusButton] = [cylTabBarItemTitle: "Post",
                                                                cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage(),
                                                                cylPlusButtonKeepsItemsSymmetric: false] as [String: Any]
            }
            hostView.configuration = configuration
            let built = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                hostView.layoutIfNeeded()
                return hostView.tabBarController != nil
            }, object: nil)
            wait(for: [built], timeout: 30)
            let controller = try XCTUnwrap(hostView.tabBarController)
            let more = controller.moreNavigationController
            XCTAssertNil(controller.cylLibraryMore)
            XCTAssertFalse(more.isNavigationBarHidden)
            XCTAssertEqual(hostView.cylTabBarController(controller, shouldSelectViewController: more),
                           controller.tabBarController(controller, shouldSelect: more))
        }
    }

    func testTabCardPlacementMatchesTheCaseTable() throws {
        let card = try XCTUnwrap(cases()["card"] as? [String: Any])
        let rows = try XCTUnwrap(card["cases"] as? [[String: Any]])
        XCTAssertFalse(rows.isEmpty)
        let constants = try XCTUnwrap(card["constants"] as? [String: Double])
        let boxes = try XCTUnwrap(card["row"] as? [String: Double])
        let metrics: [(Double?, CGFloat)] = [
            (constants["maxWidth"], CYLTabCardMetrics.maxWidth), (constants["windowInset"], CYLTabCardMetrics.windowInset),
            (constants["sideMargin"], CYLTabCardMetrics.sideMargin), (constants["gap"], CYLTabCardMetrics.gap),
            (constants["rowPitch"], CYLTabCardMetrics.rowHeight), (constants["padding"], CYLTabCardMetrics.padding),
            (constants["maxRadius"], CYLTabCardMetrics.maxRadius), (constants["topMargin"], CYLTabCardMetrics.topMargin),
            (boxes["iconLead"], CYLTabCardMetrics.iconLead), (boxes["iconSize"], CYLTabCardMetrics.iconSize),
            (boxes["iconGap"], CYLTabCardMetrics.iconGap), (boxes["titleStartNoIcon"], CYLTabCardMetrics.titleStartNoIcon),
            (boxes["titleEnd"], CYLTabCardMetrics.titleEnd), (boxes["titleEndMarked"], CYLTabCardMetrics.titleEndMarked),
            (boxes["markCenter"], CYLTabCardMetrics.markCenter), (boxes["dotSize"], CYLTabCardMetrics.dotSize),
            (boxes["titleMinMargin"], CYLTabCardMetrics.titleMinMargin),
        ]
        for (wanted, actual) in metrics {
            XCTAssertEqual(try XCTUnwrap(wanted), Double(actual), accuracy: 0.01)
        }
        for row in rows {
            let window = try XCTUnwrap(row["window"] as? [Double])
            let safe = try XCTUnwrap(row["safe"] as? [Double])
            let anchor = try XCTUnwrap(row["anchor"] as? [Double])
            let expected = try XCTUnwrap(row["frame"] as? [Double])
            let count = try XCTUnwrap(row["rows"] as? Int)
            let height = CGFloat(count) * CYLTabCardMetrics.rowHeight + CYLTabCardMetrics.padding * 2
            let frame = CYLTabCardMetrics.frame(window: CGSize(width: window[0], height: window[1]),
                                                safe: UIEdgeInsets(top: safe[2], left: safe[0], bottom: 0, right: safe[1]),
                                                anchor: CGRect(x: anchor[0], y: anchor[1], width: anchor[2], height: anchor[3]),
                                                contentHeight: height)
            let radius = try XCTUnwrap((row["radius"] as? NSNumber)?.doubleValue)
            XCTAssertEqual(Double(CYLTabCardMetrics.radius(height: frame.height)), radius, accuracy: 0.1)
            let actual = [frame.minX, frame.minY, frame.width, frame.height]
            for (value, wanted) in zip(actual, expected) {
                XCTAssertEqual(Double(value), wanted, accuracy: 0.1, "\(row["name"] ?? "")")
            }
        }
    }

    private func makeController(tabCount: Int, requestedIndex: Int?, symmetric: Bool = false) -> CYLTabBarController {
        let tabs: [[String: Any]] = (0..<tabCount).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
             cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
        }
        // [EN] An image: without one no plus button is registered. [CN] 需要图片：没有图片时不会注册 PlusButton。
        var plusButton: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage(),
                                         cylPlusButtonKeepsItemsSymmetric: symmetric]
        if let requestedIndex {
            plusButton[cylPlusButtonIndexInTabBar] = requestedIndex
        }
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
        return CYLTabBarController(configuration: [
            cylTabBarControllerContext: UUID().uuidString,
            cylTabBarControllerTabBarItemsAttributes: tabs,
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPlusButton: plusButton,
        ])
    }
}
