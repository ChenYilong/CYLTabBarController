//
//  CYLPlusSymmetryTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import UIKit
@testable import CYLTabBarController
@testable import CYLAnimatedItem

/**
 [EN] The symmetric plus button layout against the shared case table docs/PlusButton-Symmetry-Cases.json, read by path, so the
      table is the only copy of the expected rows.
 [CN] 按共用用例表 docs/PlusButton-Symmetry-Cases.json 检查 PlusButton 对称布局；按路径读取，期望值只有这一份。
 */
final class CYLPlusSymmetryTests: XCTestCase {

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
        CYLAnimatedItemView.liquidGlassActiveOverride = nil
        for context in contexts {
            CYLPlusButton.remove(forTabBarContext: context)
        }
        contexts = []
        super.tearDown()
    }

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

    /// [EN] The styles this test host draws by itself: the controller's own `C` is the table's, and both sides follow the table
    ///      for 0 to 8 tabs. The other rows are built in the next test.
    /// [CN] 测试宿主本身绘制的样式：控制器自身的 `C` 与用例表一致，0 至 8 个 Tab 的布局符合用例表。其他行见下一个用例。
    func testEveryBuildableStyleRowFollowsTheTableThroughTheController() throws {
        let table = try cases()
        let styles = try XCTUnwrap(table["styles"] as? [[String: Any]])
        let rows = try XCTUnwrap(table["expected"] as? [[String: Any]])
        var built: [(id: String, style: String?, plusPage: Bool)] = []
        if CYLConstants.isLiquidGlassActive() {
            built += [("ios-liquidGlass", nil, false), ("ios-liquidGlass", nil, true)]
        } else {
            built += [("ios-classic-noPage", nil, false), ("ios-classic-page", nil, true)]
        }
        if NSClassFromString("CYLFlatDesignTabBar") != nil {
            built += [("ios-flatDesign", "flatDesign", false), ("ios-flatDesign", "flatDesign", true)]
        }
        for (identifier, style, plusPage) in built {
            let capacity = try XCTUnwrap(styles.first { $0["id"] as? String == identifier }?["capacity"] as? Int, identifier)
            let controller = makeController(tabCount: 4, requestedIndex: nil, symmetric: true, style: style, plusPage: plusPage)
            // [EN] The style is read from the installed bar. [CN] 样式从已安装的栏读取。
            let window = show(controller)
            defer { window.isHidden = true }
            try XCTSkipIf(controller.traitCollection.horizontalSizeClass == .regular, "a regular width has no item limit")
            try assertFollowsTheTable(controller, capacity: capacity, rows: rows, "\(identifier), plus page \(plusPage)")
        }
    }

    /// [EN] The classic rows (the Liquid Glass override off), and the system bar and FlatDesign without its bar (a plain
    ///      `UITabBar` as the stored bar), through a controller.
    /// [CN] 经典样式行（关闭液态玻璃覆盖值），以及系统 TabBar 与不带扁平 TabBar 的扁平样式（以普通 `UITabBar` 作为保存的栏），均经由控制器。
    func testTheRowsTheHostDoesNotDrawFollowTheTableThroughTheController() throws {
        let table = try cases()
        let styles = try XCTUnwrap(table["styles"] as? [[String: Any]])
        let rows = try XCTUnwrap(table["expected"] as? [[String: Any]])
        var built: [(id: String, glass: Bool, style: String?, plusPage: Bool, plainBar: Bool)] = [
            ("ios-classic-noPage", false, nil, false, false), ("ios-classic-page", false, nil, true, false),
            ("ios-systemTabBar-noPage", true, nil, false, true), ("ios-systemTabBar-page", true, nil, true, true),
        ]
        if NSClassFromString("CYLFlatDesignTabBar") != nil {
            built += [("ios-flatDesignWithoutItsBar-noPage", true, "flatDesign", false, true),
                      ("ios-flatDesignWithoutItsBar-page", true, "flatDesign", true, true)]
        }
        for row in built {
            CYLAnimatedItemView.liquidGlassActiveOverride = row.glass
            let capacity = try XCTUnwrap(styles.first { $0["id"] as? String == row.id }?["capacity"] as? Int, row.id)
            let controller = makeController(tabCount: 4, requestedIndex: nil, symmetric: true, style: row.style,
                                            plusPage: row.plusPage)
            if row.plainBar {
                controller.cylSetStoredTabBar(UITabBar())
            }
            try XCTSkipIf(controller.traitCollection.horizontalSizeClass == .regular, "a regular width has no item limit")
            try assertFollowsTheTable(controller, capacity: capacity, rows: rows, row.id)
        }
    }

    private func assertFollowsTheTable(_ controller: CYLTabBarController, capacity: Int, rows: [[String: Any]], _ what: String,
                                       file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(controller.cylSymmetricPlusCapacity(), capacity, what, file: file, line: line)
        var checked = 0
        for row in rows where row["capacity"] as? Int == capacity {
            let tabCount = try XCTUnwrap(row["n"] as? Int)
            let layout = try XCTUnwrap(controller.cylSymmetricPlusLayout(forTabCount: tabCount), file: file, line: line)
            XCTAssertEqual(layout.visible, row["visible"] as? [Int], "\(what) n \(tabCount)", file: file, line: line)
            XCTAssertEqual(layout.more, row["more"] as? [Int], "\(what) n \(tabCount)", file: file, line: line)
            XCTAssertEqual(controller.cylPlusSlotIndex(forTabCount: tabCount), row["plusIndex"] as? Int, "\(what) n \(tabCount)",
                           file: file, line: line)
            checked += 1
        }
        XCTAssertEqual(checked, 9, what, file: file, line: line)
    }

    /// [EN] The invariants of every row of the table: each tab is shown or folded once, and, unless the row is exempt, both
    ///      sides hold the same number of items. With false, every style's inputs give the previous release: all tabs, no
    ///      "More", the previous slot index.
    /// [CN] 用例表每一行的不变量：每个 Tab 恰好显示或折叠一次；非豁免行两侧项目数相同。为 false 时，各种输入都得到以前版本的结果：
    ///      全部 Tab、没有「更多」、以前的 slot 下标。
    func testTheInvariantsOfEveryTableRow() throws {
        let rows = try XCTUnwrap(cases()["expected"] as? [[String: Any]])
        for row in rows {
            let tabCount = try XCTUnwrap(row["n"] as? Int)
            let capacity = row["capacity"] as? Int
            let layout = CYLPlusSymmetry.resolve(tabCount: tabCount, capacity: capacity, requestedIndex: nil,
                                                 isLiquidGlassSlot: false, symmetric: true)
            XCTAssertEqual(layout.visible + layout.more, Array(0..<tabCount))
            if row["exemptFromSymmetry"] as? Bool != true {
                XCTAssertEqual(layout.plusIndex * 2, layout.itemCount, "capacity \(String(describing: capacity)), n \(tabCount)")
            }
            for requestedIndex in [Int?.none, -1, 0, tabCount / 2, tabCount, tabCount + 1] {
                for isLiquidGlassSlot in [false, true] {
                    let previous = CYLPlusSymmetry.resolve(tabCount: tabCount, capacity: capacity, requestedIndex: requestedIndex,
                                                           isLiquidGlassSlot: isLiquidGlassSlot, symmetric: false)
                    XCTAssertEqual(previous.visible, Array(0..<tabCount))
                    XCTAssertEqual(previous.more, [])
                    let inRange = requestedIndex.map { $0 >= 0 && $0 <= tabCount } ?? false
                    XCTAssertEqual(previous.plusIndex, !isLiquidGlassSlot && inRange ? requestedIndex : tabCount / 2)
                }
            }
        }
    }

    /// [EN] Key absent, an invalid value and a class without the method all give true; a configuration file's "false" gives
    ///      false and its invalid value true.
    /// [CN] 未设置、无效值以及未实现该方法的类都得到 true；配置文件中的 "false" 得到 false，无效值得到 true。
    func testAbsentInvalidAndUnimplementedGiveTrue() throws {
        XCTAssertTrue(CYLPlusButton.cylConfigurationPlusButtonKeepsItemsSymmetric(attributes: nil))
        XCTAssertTrue(CYLPlusButton.cylConfigurationPlusButtonKeepsItemsSymmetric(attributes: [:]))
        for value in [Any?.none, "maybe", true] {
            let controller = makeController(tabCount: 4, requestedIndex: 0, symmetric: value)
            let button = try XCTUnwrap(controller.cylPrivate.cylContextPlusButton())
            XCTAssertTrue(button.cylKeepsTabBarItemsSymmetric(), String(describing: value))
            XCTAssertEqual(controller.cylPlusSlotIndex(forTabCount: 4), 2, String(describing: value))
        }
        let plain = try XCTUnwrap(CYLTestPlusButton.plusButton() as? CYLPlusButton)
        XCTAssertTrue(plain.cylKeepsTabBarItemsSymmetric())
        XCTAssertEqual(CYLTestPlusButton.cylPlusButtonIndex(forTabbarItemsCount: 4), 2)

        for (text, keeps) in [("false", false), ("true", true), ("maybe", true)] {
            let json = "{\"CYLTabBarControllerPlusButton\": {\"CYLTabBarItemTitle\": \"Post\", "
                + "\"\(cylPlusButtonKeepsItemsSymmetric)\": \"\(text)\"}}"
            let file = try CYLTabBarConfigurationParser.dictionary(with: Data(json.utf8), format: .JSON)
            var plusButton = try XCTUnwrap(file[cylTabBarControllerPlusButton] as? [String: Any])
            plusButton[cylTabBarItemImage] = UIImage(systemName: "plus.circle") ?? UIImage()
            let controller = CYLTabBarController(configuration: [
                cylTabBarControllerContext: newContext(),
                cylTabBarControllerTabBarItemsAttributes: ["a", "b"].map {
                    [cylTabBarItemPageIdentifier: $0, cylTabBarItemTitle: $0,
                     cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()] as [String: Any]
                },
                cylTabBarControllerPageResolver: { _, _ in UIViewController() } as @convention(block) (String, [String: Any]) -> UIViewController?,
                cylTabBarControllerPlusButton: plusButton,
            ])
            XCTAssertEqual(controller.cylPrivate.cylContextPlusButton()?.cylKeepsTabBarItemsSymmetric(), keeps, text)
        }
    }

    /// [EN] The plus button's center is the tab bar's, within one pixel, in the classic style with short titles (the Liquid
    ///      Glass override off). The glass layout itself is not measured (docs/PlusButton-Symmetry.md, E4). On an iOS 26 host
    ///      the override leaves no UIKit tab buttons to find, so only the library's arithmetic is checked, and 6 tabs are not
    ///      measured: a folded bar shows 4, which is counted from those buttons.
    /// [CN] 经典样式、短标题下（关闭液态玻璃覆盖值），PlusButton 中心与 TabBar 中心相差不超过一个像素。液态玻璃布局本身未测量（E4）。在 iOS 26
    ///      宿主上，覆盖值关闭后找不到 UIKit 的 Tab 按钮，因此只检查库自身的计算，且不测量 6 个 Tab：折叠后的栏显示 4 个，该数量来自这些按钮。
    func testThePlusButtonIsCenteredInTheClassicStyle() throws {
        CYLAnimatedItemView.liquidGlassActiveOverride = false
        for tabCount in [2, 4] {
            try assertPlusButtonCentered(makeController(tabCount: tabCount, requestedIndex: 0, symmetric: true),
                                         "n \(tabCount)")
        }
    }

    /// [EN] The same in FlatDesign, also with a long first title. [CN] 扁平样式同上，并检查第一个标题很长的情况。
    func testThePlusButtonIsCenteredInFlatDesign() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        for tabCount in [2, 4, 6] {
            for title in ["T0", "A long first tab title"] {
                try assertPlusButtonCentered(makeController(tabCount: tabCount, requestedIndex: 0, symmetric: true,
                                                            style: "flatDesign", extras: .init(firstTitle: title)),
                                             "n \(tabCount), \(title)")
            }
        }
    }

    private func assertPlusButtonCentered(_ controller: CYLTabBarController, _ what: String, file: StaticString = #filePath,
                                          line: UInt = #line) throws {
        let window = show(controller)
        defer { window.isHidden = true }
        // [EN] The plus button moves onto its slot after a short delay. [CN] PlusButton 会稍后移到 slot 上。
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        window.layoutIfNeeded()
        // [EN] The button of the bar in use: the classic bar's own, else the one inside the FlatDesign bar.
        // [CN] 当前栏上的按钮：经典栏自身的按钮，否则为扁平样式栏内的按钮。
        let flatBar = NSClassFromString("CYLFlatDesignTabBar").flatMap { descendant(of: controller.view, ofClass: $0) }
        let found = flatBar.flatMap { descendant(of: $0, ofClass: CYLPlusButton.self) as? CYLPlusButton }
            ?? controller.tabBar.plusButton
        let button = try XCTUnwrap(found, what, file: file, line: line)
        XCTAssertFalse(button.isHidden, what, file: file, line: line)
        let center = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window)
        let pixel = 1 / max(window.traitCollection.displayScale, 1)
        // [EN] The bar in use, not the window: the bar may be inset. [CN] 以当前栏为基准而非窗口：栏可能有内缩。
        let bar: UIView = flatBar ?? controller.tabBar
        let middle = bar.convert(CGPoint(x: bar.bounds.midX, y: bar.bounds.midY), to: window)
        XCTAssertEqual(center.x, middle.x, accuracy: pixel + 0.001, what, file: file, line: line)
    }

    private func descendant(of view: UIView, ofClass wanted: AnyClass) -> UIView? {
        if view.isKind(of: wanted) { return view }
        return view.subviews.lazy.compactMap { self.descendant(of: $0, ofClass: wanted) }.first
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

    /// [EN] An iPhone Plus or Max has a regular width in landscape: tabs set there are all shown. Back at a compact width the
    ///      bar has to fold them again.
    /// [CN] iPhone Plus 或 Max 横屏时为常规宽度：此时设置的 Tab 全部显示。回到紧凑宽度后栏应重新折叠。
    func testTabsSetAtARegularWidthFoldAgainAtACompactWidth() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("trait overrides need iOS 17") }
        // [EN] On iPad the library itself keeps the width compact. [CN] iPad 上库本身保持紧凑宽度。
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad, "an iPhone case")
        let controller = makeController(tabCount: 6, requestedIndex: nil, symmetric: true)
        let window = show(controller)
        defer { window.isHidden = true }
        func setWidth(_ sizeClass: UIUserInterfaceSizeClass) {
            controller.traitOverrides.horizontalSizeClass = sizeClass
            controller.updateTraitsIfNeeded()
            window.layoutIfNeeded()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        }

        setWidth(.regular)
        XCTAssertEqual(controller.traitCollection.horizontalSizeClass, .regular, "setup: the width override did not apply")
        controller.viewControllers = controller.cylViewControllersIgnoringPlusButton()
        XCTAssertNil(controller.cylSymmetricPlusCapacity(), "a regular width has no item limit")
        XCTAssertNil(controller.cylLibraryMore, "every tab is shown")

        setWidth(.compact)
        XCTAssertEqual(controller.traitCollection.horizontalSizeClass, .compact, "setup: the width override did not apply")
        let layout = try XCTUnwrap(controller.cylSymmetricPlusLayout(forTabCount: 6))
        XCTAssertEqual(layout.more, [3, 4, 5])
        XCTAssertNotNil(controller.cylLibraryMore, "the last three tabs fold into the library More")
        // [EN] The shown tabs, "More" and the slot. [CN] 显示的 Tab、「更多」与 slot。
        XCTAssertEqual(controller.tabBar.items?.count, layout.visible.count + 2)
        XCTAssertEqual(controller.cylViewControllersIgnoringPlusButton().count, 6)
    }

    /// [EN] Without symmetric folding the host view leaves UIKit's "More" as the previous release did.
    /// [CN] 未使用对称布局时，宿主视图对 UIKit 的「更多」保持上一版本的行为。
    func testHostViewLeavesUIKitsMoreAloneWithoutSymmetricFolding() throws {
        // [EN] A saved order under the default key: without folding it is neither applied nor changed.
        // [CN] 默认 key 下已保存的顺序：未折叠时既不应用也不改动。
        let key = "cyl.tabOrder.CYLTabBarController"
        let saved = "[\"t5\",\"t0\",\"t1\",\"t2\",\"t3\",\"t4\"]"
        UserDefaults.standard.set(saved, forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        for withPlusButton in [false, true] {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            let root = UIViewController()
            window.rootViewController = root
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
            root.view.addSubview(hostView)
            var configuration: [String: Any] = [
                cylTabBarControllerContext: newContext("symmetry-host-\(withPlusButton)"),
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
            var reads = 0
            var writes = 0
            controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in reads += 1; return nil },
                                                                  write: { _, _ in writes += 1 })
            XCTAssertEqual(hostView.cylTabBarController(controller, shouldSelectViewController: more),
                           controller.tabBarController(controller, shouldSelect: more))
            XCTAssertNil(controller.cylPresentedMoreSheet)
            // [EN] The tabs set again: the order is arranged once more. [CN] 再次设置 Tab：重新整理一次顺序。
            let tabs = controller.viewControllers
            controller.viewControllers = tabs
            XCTAssertEqual(reads, 0)
            XCTAssertEqual(writes, 0)
            XCTAssertEqual(controller.cylExplicitTabIdentifiers().compactMap { $0 }, (0..<6).map { "t\($0)" })
            XCTAssertEqual(UserDefaults.standard.string(forKey: key), saved)
        }
    }

    /// [EN] FlatDesign: the PlusButton's title takes the tab titles' colors, not the white of the badge texts.
    /// [CN] 扁平样式：PlusButton 的标题取 Tab 标题的颜色，而不是角标文字的白色。
    func testFlatDesignPlusButtonTitleTakesTheTabTitleColorsNotTheBadgeTextColor() throws {
        let normal = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        let selected = UIColor(red: 0x34 / 255.0, green: 0xC7 / 255.0, blue: 0x59 / 255.0, alpha: 1)
        for badges in [["", "8", "99+", "NEW"], ["", "8", "99+"]] {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            let root = UIViewController()
            window.rootViewController = root
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
            root.view.addSubview(hostView)
            let context = newContext("symmetry-flat-title-\(badges.count)")
            hostView.configuration = [
                cylTabBarControllerContext: context,
                "CYLTabBarControllerStyleType": "flatDesign",
                // [EN] A theme manager of this test's own: the default one keeps a theme for later tests.
                // [CN] 本测试独用的主题管理器：默认管理器会把主题保留到之后的测试。
                "CYLTabBarControllerThemeManagerName": "CYLPlusSymmetryTests.flatTitle",
                "CYLTabBarControllerThemes": ["Default": ["CYLTabBarItemTitleColor": "#FF0000",
                                                          "CYLTabBarItemSelectedTitleColor": "#34C759"]],
                cylTabBarControllerTabBarItemsAttributes: badges.indices.map {
                    [cylTabBarItemTitle: "T\($0)", cylTabBarItemIdentifier: "t\($0)",
                     cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
                },
                cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post",
                                                cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage(),
                                                "CYLTabBarItemSelectedTitleColor": "#34C759",
                                                "CYLPlusButtonAlignsTitle": true] as [String: Any],
            ]
            hostView.badgeValues = badges
            let built = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                hostView.layoutIfNeeded()
                return hostView.tabBarController != nil
            }, object: nil)
            wait(for: [built], timeout: 30)
            for _ in 0..<5 {
                hostView.tabBarController?.tabBar.setNeedsLayout()
                hostView.layoutIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            }
            let plusButton = try XCTUnwrap(CYLPlusButton(forTabBarContext: context))
            let title = try XCTUnwrap(plusButton.titleLabel)
            XCTAssertEqual(title.text, "Post")
            XCTAssertEqual(rgb(title.textColor), rgb(normal), "shown, \(badges.count) tabs")
            XCTAssertEqual(rgb(plusButton.titleColor(for: .selected)), rgb(selected), "selected, \(badges.count) tabs")
        }
    }

    /// [EN] `tabBar` is typed `CYLTabBar` without a check, and in FlatDesign it is another class: the Liquid Glass paths must
    ///      see that in an optimized build too, where `as? CYLTabBar` on it always succeeds (the first touch crashed).
    /// [CN] `tabBar` 未经检查就标注为 `CYLTabBar`，扁平样式下它是另一个类：液态玻璃的代码路径在开启优化的构建中也必须能识别，
    ///      否则对它做 `as? CYLTabBar` 总是成功（首次触摸即崩溃）。
    func testAFlatDesignTabBarIsNotTreatedAsACYLTabBarUnderLiquidGlass() {
        CYLAnimatedItemView.liquidGlassActiveOverride = true
        let controller = makeController(tabCount: 8, requestedIndex: nil, symmetric: true, style: "flatDesign")
        controller.loadViewIfNeeded()
        XCTAssertFalse((controller.tabBar as UIView).isKind(of: CYLTabBar.self))
        XCTAssertFalse(controller.cylLiquidGlassReceivesTabTouches())
        XCTAssertFalse(controller.tabBarController(controller, shouldShowPlatterLiquidLensViewFor: UIControl()))
        controller.cylTabBarController(controller, beginShowPlatterLiquidLensViewFor: UIControl())
    }

    /// [EN] The Liquid Glass platter is a subview of the tab bar, and what is below it is seen through the glass (blurred on
    ///      iPad): the raised PlusButton is above the platter, and a point anywhere on it hits it.
    /// [CN] 液态玻璃 platter 是 TabBar 的子视图，位于其下方的内容要透过玻璃才能看到（iPad 上是模糊的）：凸起的 PlusButton 位于 platter
    ///      之上，点击它任意位置都命中它。
    func testThePlusButtonIsDrawnAboveTheLiquidGlassPlatter() throws {
        try XCTSkipUnless(CYLConstants.isLiquidGlassActive(), "no platter without Liquid Glass")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(hostView)
        let context = newContext("symmetry-above-platter")
        hostView.configuration = [
            cylTabBarControllerContext: context,
            "CYLTabBarControllerStyleType": "liquidGlass",
            cylTabBarControllerTabBarItemsAttributes: (0..<4).map {
                [cylTabBarItemTitle: "T\($0)", cylTabBarItemIdentifier: "t\($0)",
                 cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
            },
            cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post",
                                            cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage()] as [String: Any],
        ]
        let built = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            hostView.layoutIfNeeded()
            return hostView.tabBarController != nil
        }, object: nil)
        wait(for: [built], timeout: 30)
        for _ in 0..<5 {
            hostView.tabBarController?.tabBar.setNeedsLayout()
            hostView.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        }
        let tabBar = try XCTUnwrap(hostView.tabBarController?.tabBar)
        let plusButton = try XCTUnwrap(CYLPlusButton(forTabBarContext: context))
        let platter = try XCTUnwrap(tabBar.subviews.first { $0.cylIsPlatterView() })
        XCTAssertGreaterThan(try XCTUnwrap(tabBar.subviews.firstIndex(of: plusButton)),
                             try XCTUnwrap(tabBar.subviews.firstIndex(of: platter)), "the platter is drawn over the PlusButton")
        let size = plusButton.bounds.size
        for point in [CGPoint(x: size.width / 2, y: 2), CGPoint(x: size.width / 2, y: size.height / 2),
                      CGPoint(x: size.width / 2, y: size.height - 2), CGPoint(x: 2, y: size.height / 2),
                      CGPoint(x: size.width - 2, y: size.height / 2)] {
            let hit = tabBar.hitTest(plusButton.convert(point, to: tabBar), with: nil)
            XCTAssertTrue(hit?.isDescendant(of: plusButton) == true, "\(point) hits \(String(describing: hit))")
        }
    }

    private func rgb(_ color: UIColor?) -> String {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        _ = color?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(format: "%.2f %.2f %.2f %.2f", red, green, blue, alpha)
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
            XCTAssertEqual(CYLTabCardMetrics.opens(anchor: CGRect(x: anchor[0], y: anchor[1], width: anchor[2], height: anchor[3]),
                                                   safe: UIEdgeInsets(top: safe[2], left: safe[0], bottom: 0, right: safe[1])),
                           row["opens"] as? Bool ?? true, "\(row["name"] ?? "")")
            let radius = try XCTUnwrap((row["radius"] as? NSNumber)?.doubleValue)
            XCTAssertEqual(Double(CYLTabCardMetrics.radius(height: frame.height)), radius, accuracy: 0.1)
            let actual = [frame.minX, frame.minY, frame.width, frame.height]
            for (value, wanted) in zip(actual, expected) {
                XCTAssertEqual(Double(value), wanted, accuracy: 0.1, "\(row["name"] ?? "")")
            }
        }
    }

    /// [EN] A late-touch tap on the library "More" presents the sheet and selects nothing; folded tabs have no button.
    /// [CN] 对库「更多」的延迟触摸点击弹出面板且不选中任何项；折叠 Tab 没有按钮。
    func testALateTouchOnMorePresentsTheSheetAndSelectsNothing() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let more = try XCTUnwrap(controller.cylLibraryMore)
        // [EN] "More" is the bar's last item; its button is found through its item. [CN] 「更多」是栏上最后一项。
        let bar: UITabBar = controller.tabBar
        let lastVisible = (bar as? CYLTabBar)?.cylVisibleControls()?.max { $0.frame.midX < $1.frame.midX }
        let button = try XCTUnwrap(more.cyl_tabButton ?? lastVisible)
        for tab in more.tabs {
            XCTAssertNil(tab.cyl_tabButton)
        }
        XCTAssertFalse(controller.cylIsTabBarItemGestureControl(button, viewController: nil))
        let selected = controller.selectedViewController
        controller.cylSelectTabAfterLostTouch(on: button)
        XCTAssertNotNil(controller.cylPresentedMoreSheet)
        XCTAssertNil(controller.cylPresentedTabCard)
        XCTAssertTrue(controller.selectedViewController === selected)
        controller.dismiss(animated: false)
    }

    /// [EN] No supplier: no card. With one: callbacks first, then the supplier; "More" asks for no rows.
    /// [CN] 没有行提供者时没有卡片；有时先回调、再询问；「更多」不询问行。
    func testLongPressAsksTheSupplierAfterTheCallbacksAndNeverForMore() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        let more = try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton)
        controller.cylReportLongPress(on: tab)
        XCTAssertNil(controller.cylPresentedTabCard)

        var calls: [String] = []
        controller.cyl_didLongPressControlBlock = { _, _ in calls.append("callback") }
        controller.cyl_itemsForLongPressControlBlock = { _, _ in
            calls.append("supplier")
            return [CYLTabCardItem(identifier: "a", title: "A", image: nil, action: nil)]
        }
        controller.cylReportLongPress(on: more)
        XCTAssertEqual(calls, ["callback"])
        let foldedCard = try XCTUnwrap(controller.cylPresentedTabCard)
        XCTAssertTrue(foldedCard.accessibilityPerformEscape())
        waitUntilRemoved(foldedCard)

        calls = []
        controller.cyl_itemsForLongPressControlBlock = { _, _ in [] }
        controller.cylReportLongPress(on: tab)
        XCTAssertNil(controller.cylPresentedTabCard)
        controller.cyl_itemsForLongPressControlBlock = { _, _ in
            calls.append("supplier")
            return [CYLTabCardItem(identifier: "a", title: "A", image: nil, action: nil)]
        }
        calls = []
        controller.cylReportLongPress(on: tab)
        XCTAssertEqual(calls, ["callback", "supplier"])
        let card = try XCTUnwrap(controller.cylPresentedTabCard)
        XCTAssertTrue(card.accessibilityPerformEscape())
        waitUntilRemoved(card)
    }

    /// [EN] The app delegate as the row supplier; the block wins over it, also when it returns no rows.
    /// [CN] 以 App 代理作为行提供者；block 优先于代理，返回空行时也是如此。
    func testTheDelegateSuppliesRowsAndTheBlockWins() throws {
        let controller = makeController(tabCount: 3, requestedIndex: nil)
        let window = show(controller)
        defer { window.isHidden = true }
        let supplier = RowSupplier()
        controller.delegate = supplier
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        XCTAssertTrue(controller.cylLongPressCancelsTouch(on: tab))

        controller.cyl_itemsForLongPressControlBlock = { _, _ in [] }
        controller.cylReportLongPress(on: tab)
        XCTAssertEqual(supplier.calls, 0)
        XCTAssertNil(controller.cylPresentedTabCard)

        controller.cyl_itemsForLongPressControlBlock = nil
        controller.cylReportLongPress(on: tab)
        XCTAssertEqual(supplier.calls, 1)
        let card = try XCTUnwrap(controller.cylPresentedTabCard)
        XCTAssertTrue(card.accessibilityPerformEscape())
        waitUntilRemoved(card)
    }

    /// [EN] With no listener and no supplier, only the library "More" takes a long press, and its touch is not cancelled. This
    /// asks the two decisions; it does not send a touch.
    /// [CN] 无监听、无提供者时，只有库「更多」接管长按，且不取消其触摸。这里只检查两项判断，并不发送触摸。
    func testOnlyMoreTakesALongPressNobodyListensTo() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        let more = try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton)
        XCTAssertFalse(controller.cylReceivesLongPress(on: tab))
        XCTAssertFalse(controller.cylLongPressCancelsTouch(on: tab))
        XCTAssertTrue(controller.cylReceivesLongPress(on: more))
        // [EN] The touch on "More" is never cancelled, with a supplier neither. [CN] 「更多」上的触摸从不取消，有提供者时也是。
        XCTAssertFalse(controller.cylLongPressCancelsTouch(on: more))
        controller.cyl_itemsForLongPressControlBlock = { _, _ in [] }
        XCTAssertFalse(controller.cylLongPressCancelsTouch(on: more))
    }

    /// [EN] The recognizer itself: it cancels no touch on "More" and does cancel a tab's when rows are supplied. UIKit's Liquid
    /// Glass recognizers are removed first, else the library's recognizer leaves tab buttons to them.
    /// [CN] 手势识别器本身：不取消「更多」上的触摸；有卡片行时取消 Tab 上的触摸。先移除系统液态玻璃手势，否则库的手势不处理 Tab 按钮。
    func testTheRecognizerCancelsATabTouchButNoMoreTouch() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        controller.cyl_itemsForLongPressControlBlock = { _, _ in [] }
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        let more = try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton)
        let recognizer = try XCTUnwrap(controller.view.gestureRecognizers?.lazy
            .compactMap { $0 as? CYLTabButtonLongPressGestureRecognizer }.first)
        let handler = try XCTUnwrap(recognizer.delegate)
        for (control, cancels) in [(more, false), (tab, true)] {
            controller.tabBar.liquidGlassContinuousGestureRecognizer = nil
            controller.tabBar.liquidGlassLongGestureRecognizer = nil
            let touch = PointTouch()
            touch.point = control.convert(CGPoint(x: control.bounds.midX, y: control.bounds.midY), to: controller.view)
            XCTAssertEqual(handler.gestureRecognizer?(recognizer, shouldReceive: touch), true)
            XCTAssertEqual(recognizer.cancelsTouchesInView, cancels)
        }
    }

    /// [EN] The card of "More" itself: a tap on the dimmed background and a size change close it, and "More" is drawn unselected.
    /// [CN] 「更多」自身的卡片：点击蒙层或尺寸变化时关闭，且「更多」恢复未选中样式。
    func testTheMoreCardClosesAndMoreLooksUnselected() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let button = try XCTUnwrap(more.cyl_tabButton)
        for close in 0..<2 {
            controller.cylReportLongPress(on: button)
            let card = try XCTUnwrap(controller.cylPresentedTabCard)
            card.layoutIfNeeded()
            XCTAssertNotNil(more.tabBarItem.titleTextAttributes(for: .normal)?[.foregroundColor])
            if close == 0 {
                card.perform(NSSelectorFromString("dismissByUser"))
            } else {
                card.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
                card.layoutIfNeeded()
            }
            waitUntilRemoved(card, close == 0 ? "background tap" : "resize")
            XCTAssertNil(more.tabBarItem.titleTextAttributes(for: .normal)?[.foregroundColor])
        }
    }

    /// [EN] The card closes when the app goes to the background and when its size changes. [CN] 进入后台或尺寸变化时卡片关闭。
    func testTheCardClosesOnBackgroundAndOnResize() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        controller.cyl_itemsForLongPressControlBlock = { _, _ in
            [CYLTabCardItem(identifier: "a", title: "A", image: nil, action: nil)]
        }
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        for close in 0..<2 {
            controller.cylReportLongPress(on: tab)
            let card = try XCTUnwrap(controller.cylPresentedTabCard)
            card.layoutIfNeeded()
            // [EN] Opening alone does not close it. [CN] 仅打开不会导致关闭。
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
            XCTAssertFalse(card.isClosing)
            XCTAssertNotNil(card.superview)
            if close == 0 {
                NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            } else {
                card.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
                card.layoutIfNeeded()
            }
            waitUntilRemoved(card, close == 0 ? "background" : "resize")
        }
    }

    /// [EN] A card over the first tab of a controller whose tabs are navigation controllers.
    /// [CN] Tab 为导航控制器时，在其上打开一张卡片。
    private func cardOverNavigationTabs() throws -> (CYLTabBarController, UIWindow, UINavigationController) {
        let controller = makeController(tabCount: 2, requestedIndex: nil, symmetric: true, extras: .init(navigation: true))
        let window = show(controller)
        let navigation = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first as? UINavigationController)
        return (controller, window, navigation)
    }

    private func openCard(_ controller: CYLTabBarController, items: [CYLTabCardItem]? = nil) throws -> CYLTabCardView {
        let rows = items ?? [CYLTabCardItem(identifier: "a", title: "A", image: nil, action: nil)]
        XCTAssertTrue(controller.cylPresentTabCard(rows, anchor: CGRect(x: 20, y: 780, width: 80, height: 49)))
        let card = try XCTUnwrap(controller.cylPresentedTabCard)
        card.layoutIfNeeded()
        return card
    }

    private func assertStaysOpen(_ card: CYLTabCardView, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.6))
        XCTAssertFalse(card.isClosing, what, file: file, line: line)
    }

    func testTheCardClosesOnAPushAndOnAPop() throws {
        let (controller, window, navigation) = try cardOverNavigationTabs()
        defer { window.isHidden = true }
        var card = try openCard(controller)
        assertStaysOpen(card, "no change")
        navigation.pushViewController(UIViewController(), animated: false)
        waitUntilRemoved(card, "push")
        card = try openCard(controller)
        navigation.popViewController(animated: false)
        waitUntilRemoved(card, "pop")
    }

    /// [EN] A selection change keeps the card; a push in the newly selected tab closes it.
    /// [CN] 切换选中项时卡片保留；新选中 Tab 中的 push 关闭卡片。
    func testTheCardStaysThroughASelectionChange() throws {
        let (controller, window, _) = try cardOverNavigationTabs()
        defer { window.isHidden = true }
        let second = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().last as? UINavigationController)
        second.pushViewController(UIViewController(), animated: false)
        let card = try openCard(controller)
        controller.selectedViewController = second
        assertStaysOpen(card, "selection")
        second.popViewController(animated: false)
        waitUntilRemoved(card, "pop in the new tab")
    }

    func testTheCardClosesWhenTheBarHides() throws {
        let (controller, window, _) = try cardOverNavigationTabs()
        defer { window.isHidden = true }
        let bar: UIView = controller.cyl_tabBar ?? controller.tabBar
        let card = try openCard(controller)
        bar.isHidden = true
        waitUntilRemoved(card, "hidden bar")
        bar.isHidden = false
    }

    func testTheCardClosesWhenAPageIsPresented() throws {
        let (controller, window, _) = try cardOverNavigationTabs()
        defer { window.isHidden = true }
        let card = try openCard(controller)
        controller.present(UIViewController(), animated: false)
        waitUntilRemoved(card, "presented page")
    }

    /// [EN] A chosen row, a reload and a new text size close the card; a tap on the bar or the plus button lands on the veil,
    ///      whose tap closes it.
    /// [CN] 选中行、重新加载、字号变化会关闭卡片；对栏或 PlusButton 的点击落在蒙层上，蒙层的点击关闭卡片。
    func testTheOtherClosePaths() throws {
        let (controller, window, _) = try cardOverNavigationTabs()
        defer { window.isHidden = true }
        var chosen = 0
        var card = try openCard(controller, items: [CYLTabCardItem(identifier: "a", title: "A", image: nil) { _ in chosen += 1 }])
        let row = try XCTUnwrap(descendant(of: card, identifier: "cyl.tabCard.row.a") as? UIControl)
        row.sendActions(for: .touchUpInside)
        if !card.isClosing {
            // [EN] No app: actions are not delivered, so send the card's own action to it. [CN] 无宿主 App：直接把动作发给卡片。
            for target in row.allTargets {
                for action in row.actions(forTarget: target, forControlEvent: .touchUpInside) ?? [] {
                    _ = (target as AnyObject).perform(NSSelectorFromString(action), with: row)
                }
            }
        }
        waitUntilRemoved(card, "row")
        XCTAssertEqual(chosen, 1)

        card = try openCard(controller)
        let bar: UIView = controller.cyl_tabBar ?? controller.tabBar
        let plusButton = try XCTUnwrap(controller.cylPrivate.cylContextPlusButton())
        for (what, view) in [("bar", bar), ("plus button", plusButton as UIView)] {
            let point = view.convert(CGPoint(x: view.bounds.midX, y: view.bounds.midY), to: window)
            let hit = try XCTUnwrap(window.hitTest(point, with: nil), what)
            XCTAssertTrue(hit.isDescendant(of: card), what)
            XCTAssertTrue(hit.gestureRecognizers?.contains { $0 is UITapGestureRecognizer } == true, what)
        }
        controller.viewControllers = controller.cylViewControllersIgnoringPlusButton()
        waitUntilRemoved(card, "reload")

        if #available(iOS 17.0, *) {
            window.traitOverrides.preferredContentSizeCategory = .large
            window.layoutIfNeeded()
            card = try openCard(controller)
            assertStaysOpen(card, "same text size")
            window.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge
            window.layoutIfNeeded()
            waitUntilRemoved(card, "text size")
        }
    }

    /// [EN] Up and down move over the enabled rows, Return or Space chooses, hover fills the row.
    /// [CN] 上下键在可用行间移动，回车或空格选择，悬停时填充行。
    func testTheCardAnswersTheKeyboardAndAPointer() throws {
        let (controller, window, _) = try cardOverNavigationTabs()
        defer { window.isHidden = true }
        var chosen: [String] = []
        let items = ["a", "b", "c"].map { name in
            CYLTabCardItem(identifier: name, title: name, image: nil) { chosen.append($0.identifier) }
        }
        items[1].isEnabled = false
        var card = try openCard(controller, items: items)
        func press(_ input: String) throws {
            let command = try XCTUnwrap(card.keyCommands?.first { $0.input == input }, input)
            card.perform(try XCTUnwrap(command.action), with: command)
        }
        func ringed() -> [String] {
            ["a", "b", "c"].filter { descendant(of: card, identifier: "cyl.tabCard.row.\($0)")?.layer.borderWidth == 2 }
        }
        try press("\r")
        XCTAssertFalse(card.isClosing, "nothing focused")
        XCTAssertEqual(ringed(), [])
        try press(UIKeyCommand.inputDownArrow)
        XCTAssertEqual(ringed(), ["a"])
        try press(UIKeyCommand.inputDownArrow)
        XCTAssertEqual(ringed(), ["c"], "the disabled row is passed")
        try press(UIKeyCommand.inputDownArrow)
        XCTAssertEqual(ringed(), ["c"], "stops at the end")
        try press(UIKeyCommand.inputUpArrow)
        XCTAssertEqual(ringed(), ["a"])

        let row = try XCTUnwrap(descendant(of: card, identifier: "cyl.tabCard.row.a") as? CYLTabCardRow)
        XCTAssertTrue(row.gestureRecognizers?.contains { $0 is UIHoverGestureRecognizer } == true)
        row.setHovered(true)
        XCTAssertEqual(row.backgroundColor, .systemFill)
        row.setHovered(false)
        XCTAssertEqual(row.backgroundColor, .clear)

        try press(" ")
        waitUntilRemoved(card, "space")
        XCTAssertEqual(chosen, ["a"])
        card = try openCard(controller, items: items)
        try press(UIKeyCommand.inputUpArrow)
        XCTAssertEqual(ringed(), ["c"], "up starts at the last row")
        try press("\r")
        waitUntilRemoved(card, "return")
        XCTAssertEqual(chosen, ["a", "c"])
    }

    /// [EN] With false, a controller built without a host view keeps UIKit's "More": no library "More", no sheet, and the
    ///      tap is UIKit's.
    /// [CN] 返回 false 时，不使用宿主视图构建的控制器保留 UIKit 的「更多」：没有库「更多」、没有面板，点击由 UIKit 处理。
    func testWithFalseAControllerWithoutAHostViewKeepsUIKitsMore() throws {
        let controller = makeController(tabCount: 8, requestedIndex: nil)
        var storage = 0
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in storage += 1; return nil },
                                                              write: { _, _ in storage += 1 })
        let window = show(controller)
        defer { window.isHidden = true }
        XCTAssertNil(controller.cylLibraryMore)
        let more = controller.moreNavigationController
        XCTAssertTrue((controller.tabBar.items ?? []).contains(more.tabBarItem))
        XCTAssertTrue(controller.tabBarController(controller, shouldSelect: more))
        XCTAssertNil(controller.cylPresentedMoreSheet)
        XCTAssertEqual(storage, 0)
    }

    /// [EN] Right to left keeps the plus button in the middle in FlatDesign.
    /// [CN] 扁平样式下从右到左时 PlusButton 仍居中。
    func testThePlusButtonIsCenteredRightToLeftInFlatDesign() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        guard #available(iOS 17.0, *) else { throw XCTSkip("trait overrides need iOS 17") }
        for tabCount in [2, 4, 6] {
            let controller = makeController(tabCount: tabCount, requestedIndex: 0, symmetric: true, style: "flatDesign")
            controller.traitOverrides.layoutDirection = .rightToLeft
            try assertPlusButtonCentered(controller, "right to left, n \(tabCount)")
        }
    }

    /// [EN] An inset on one side is used on both: with only a left or only a right inset the layout starts after it, and
    ///      with false it starts at the left inset alone. The classic layout is chosen with
    ///      `CYLUtils.liquidGlassActiveOverride`; the test host still draws the system's bar, so the library's computed
    ///      start is checked, not positions on screen.
    /// [CN] 单侧空白按两侧处理：只有左空白或只有右空白时，布局都从该空白之后开始；返回 false 时只从左空白开始。经典布局通过
    ///      `CYLUtils.liquidGlassActiveOverride` 选择；测试宿主仍绘制系统的栏，因此检查库计算出的起点，不检查屏幕位置。
    func testAnInsetOnOneSideIsUsedOnBoth() {
        CYLUtils.liquidGlassActiveOverride = false
        defer { CYLUtils.liquidGlassActiveOverride = nil }
        for (symmetric, left, right, start) in [(true, 40, 0, 40), (true, 0, 40, 40), (false, 0, 40, 0), (false, 40, 0, 40)] {
            let controller = makeController(tabCount: 4, requestedIndex: 0, symmetric: symmetric)
            controller.tabBar.cylItemEdgeInsets = UIEdgeInsets(top: 0, left: CGFloat(left), bottom: 0, right: CGFloat(right))
            let window = show(controller)
            defer { window.isHidden = true }
            controller.tabBar.setNeedsLayout()
            window.layoutIfNeeded()
            XCTAssertEqual(controller.tabBar.cylTabBarStorage.itemLayoutLeading, CGFloat(start),
                           "symmetric \(symmetric), left \(left), right \(right)")
        }
    }

    /// [EN] On a host that draws the classic bar (iOS 18 or earlier): UIKit's own tab buttons mirror around the center and
    ///      the PlusButton is on it, for 2, 4 and 6 tabs (6 folds into "More": five buttons, the middle one the empty slot under
    ///      the PlusButton), with a long first title and with an inset on one side only.
    /// [CN] 在绘制经典栏的宿主上（iOS 18 及更早）：UIKit 自己的 Tab 按钮关于中心对称，PlusButton 位于中心；覆盖 2、4、6 个 Tab
    ///      （6 个时折叠到「更多」：五个按钮，中间一个是 PlusButton 下方的空位）、很长的第一个标题以及单侧空白。
    func testUIKitsTabButtonsMirrorAroundThePlusButtonInTheClassicStyle() throws {
        try XCTSkipIf(CYLConstants.isLiquidGlassActive(), "needs a host that draws the classic bar, iOS 18 or earlier")
        let insets = [UIEdgeInsets.zero, UIEdgeInsets(top: 0, left: 40, bottom: 0, right: 0),
                      UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 40)]
        for (tabCount, buttonCount) in [(2, 2), (4, 4), (6, 5)] {
            for title in ["T0", "A long first tab title"] {
                for inset in insets {
                    let what = "n \(tabCount), \(title), left \(inset.left), right \(inset.right)"
                    let controller = makeController(tabCount: tabCount, requestedIndex: 0, symmetric: true,
                                                    extras: .init(firstTitle: title))
                    controller.tabBar.cylItemEdgeInsets = inset
                    let window = show(controller)
                    defer { window.isHidden = true }
                    controller.tabBar.setNeedsLayout()
                    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
                    window.layoutIfNeeded()
                    let bar = controller.tabBar
                    let middle = bar.convert(CGPoint(x: bar.bounds.midX, y: bar.bounds.midY), to: window).x
                    let pixel = 1 / max(window.traitCollection.displayScale, 1)
                    let buttons = bar.subviews.filter {
                        String(describing: type(of: $0)) == "UITabBarButton" && !$0.isHidden && $0.alpha > 0.01
                    }
                    let centers = buttons.map { $0.convert(CGPoint(x: $0.bounds.midX, y: $0.bounds.midY), to: window).x }
                        .sorted()
                    XCTAssertEqual(centers.count, buttonCount, what)
                    for (left, right) in zip(centers, centers.reversed()) {
                        XCTAssertEqual((left + right) / 2, middle, accuracy: pixel + 0.001, what)
                    }
                    let plus = try XCTUnwrap(bar.plusButton, what)
                    let plusCenter = plus.convert(CGPoint(x: plus.bounds.midX, y: plus.bounds.midY), to: window).x
                    XCTAssertEqual(plusCenter, middle, accuracy: pixel + 0.001, what)
                }
            }
        }
    }

    /// [EN] A chosen row of the "More" card asks `tabBarController(_:shouldSelect:)` with the folded tab: false leaves the
    ///      selection and reports nothing, true selects it and reports `didSelect` once.
    /// [CN] 「更多」卡片中被选的行以折叠的 Tab 询问 `tabBarController(_:shouldSelect:)`：返回 false 时选中项不变且不上报，
    ///      返回 true 时选中它并上报一次 `didSelect`。
    func testAChosenRowOfTheMoreCardAsksShouldSelect() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let gate = SelectionGate()
        controller.delegate = gate
        let folded = try XCTUnwrap(controller.cylLibraryMore?.tabs.first)
        let identifier = try XCTUnwrap(folded.cyl_tabBarItemIdentifier)
        let before = controller.selectedViewController
        for allowed in [false, true] {
            gate.allows = allowed
            gate.asked = []
            gate.selected = []
            controller.cylReportLongPress(on: try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton))
            let card = try XCTUnwrap(controller.cylPresentedTabCard)
            try tapRow(identifier, of: card)
            waitUntilRemoved(card, "row")
            XCTAssertEqual(gate.asked.count, 1, "allowed \(allowed)")
            XCTAssertTrue(gate.asked.first === folded, "allowed \(allowed)")
            XCTAssertEqual(gate.selected.count, allowed ? 1 : 0, "allowed \(allowed)")
            XCTAssertTrue(controller.selectedViewController === (allowed ? folded : before), "allowed \(allowed)")
        }
    }

    private func tapRow(_ identifier: String, of card: CYLTabCardView) throws {
        let row = try XCTUnwrap(descendant(of: card, identifier: "cyl.tabCard.row.\(identifier)") as? UIControl)
        row.sendActions(for: .touchUpInside)
        guard !card.isClosing else { return }
        // [EN] No app: actions are not delivered, so send the card's own action to it. [CN] 无宿主 App：直接把动作发给卡片。
        for target in row.allTargets {
            for action in row.actions(forTarget: target, forControlEvent: .touchUpInside) ?? [] {
                _ = (target as AnyObject).perform(NSSelectorFromString(action), with: row)
            }
        }
    }

    /// [EN] After every way of closing: the source is expanded only while the card is open, and gets the focus back.
    /// [CN] 每种关闭途径之后：仅在卡片打开时控件为展开状态，关闭后焦点返回该控件。
    func testTheSourceIsExpandedWhileTheCardIsOpenAndFocusedAfter() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        controller.cyl_itemsForLongPressControlBlock = { _, _ in
            [CYLTabCardItem(identifier: "a", title: "A", image: nil, action: nil)]
        }
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        let more = try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton)
        let routes: [(String, (CYLTabCardView) -> Void)] = [
            ("escape gesture", { XCTAssertTrue($0.accessibilityPerformEscape()) }),
            ("Escape key", { card in
                let command = card.keyCommands?.first { $0.input == UIKeyCommand.inputEscape }
                if let action = command?.action { card.perform(action) }
            }),
            ("background tap", { $0.perform(NSSelectorFromString("dismissByUser")) }),
            ("background app", { _ in NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil) }),
            ("resize", { card in
                card.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
                card.layoutIfNeeded()
            }),
            ("a row", { card in _ = (self.descendant(of: card, identifier: "cyl.tabCard.row.a") as? UIControl).map {
                card.perform(NSSelectorFromString("choose:"), with: $0)
            } }),
        ]
        for control in [tab, more] {
            for (name, route) in routes where control === tab || name != "a row" {
                // [EN] The classic bar may have replaced "More": ask for the button that is on the bar now.
                // [CN] 经典 TabBar 可能已替换「更多」：取当前栏上的按钮。
                let live = { control === tab ? tab : controller.cylLibraryMore?.cyl_tabButton }
                controller.cylReportLongPress(on: try XCTUnwrap(live(), name))
                let card = try XCTUnwrap(controller.cylPresentedTabCard, name)
                card.layoutIfNeeded()
                var focused: [UIView] = []
                card.returnFocus = { focused.append($0) }
                if #available(iOS 18.0, *) {
                    XCTAssertEqual(live()?.accessibilityExpandedStatus, .expanded, name)
                }
                route(card)
                waitUntilRemoved(card, name)
                if #available(iOS 18.0, *) {
                    XCTAssertEqual(live()?.accessibilityExpandedStatus, .unsupported, name)
                }
                XCTAssertEqual(focused.count, 1, name)
                XCTAssertTrue(focused.first === live(), name)
                XCTAssertNotNil(focused.first?.window, name)
            }
        }
    }

    /// [EN] The card takes the keyboard for Escape, but not from a text field that is editing.
    /// [CN] 卡片接收键盘事件以响应 Escape，但不从正在编辑的输入框抢走。
    func testTheCardTakesTheKeyboardOnlyWhenNothingIsEditing() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        controller.cyl_itemsForLongPressControlBlock = { _, _ in
            [CYLTabCardItem(identifier: "a", title: "A", image: nil, action: nil)]
        }
        let tab = try XCTUnwrap(controller.cylViewControllersIgnoringPlusButton().first?.cyl_tabButton)
        controller.cylReportLongPress(on: tab)
        var card = try XCTUnwrap(controller.cylPresentedTabCard)
        XCTAssertTrue(card.isFirstResponder)
        XCTAssertTrue(card.accessibilityPerformEscape())
        waitUntilRemoved(card)

        let field = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
        controller.view.addSubview(field)
        XCTAssertTrue(field.becomeFirstResponder())
        controller.cylReportLongPress(on: tab)
        card = try XCTUnwrap(controller.cylPresentedTabCard)
        XCTAssertTrue(field.isFirstResponder)
        XCTAssertTrue(card.accessibilityPerformEscape())
        waitUntilRemoved(card)
        XCTAssertTrue(field.isFirstResponder)
    }

    /// [EN] The library "More" shows a dot while a folded tab has a badge, and none after it is cleared.
    /// [CN] 折叠的 Tab 有角标时库「更多」显示圆点，清除后圆点消失。
    func testMoreShowsADotWhileAFoldedTabHasABadge() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let more = try XCTUnwrap(controller.cylLibraryMore)
        let button = try XCTUnwrap(more.cyl_tabButton)
        XCTAssertFalse(button.cyl_isShowBadge())
        let folded = try XCTUnwrap(more.tabs.first)
        folded.cylRememberBadge("")
        controller.cylUpdateFoldedTabsBadge(onMoreButton: button)
        XCTAssertTrue(button.cyl_isShowBadge())
        folded.cylRememberBadge(nil)
        controller.cylUpdateFoldedTabsBadge(onMoreButton: button)
        XCTAssertFalse(button.cyl_isShowBadge())
    }

    /// [EN] With a folded tab selected, the bar's selected item is "More". [CN] 选中折叠 Tab 时，栏上选中项为「更多」。
    func testMoreIsSelectedWhileAFoldedTabIsSelected() throws {
        let (controller, window) = shownController()
        defer { window.isHidden = true }
        let more = try XCTUnwrap(controller.cylLibraryMore)
        controller.cyl_selectedIndexIgnoringPlusButton = 2
        window.layoutIfNeeded()
        XCTAssertTrue(controller.tabBar.selectedItem === more.tabBarItem)
        controller.cyl_selectedIndexIgnoringPlusButton = 0
        window.layoutIfNeeded()
        XCTAssertFalse(controller.tabBar.selectedItem === more.tabBarItem)
    }

    /// [EN] Right to left mirrors the bar: the first tab is right of the plus button and "More" left of it.
    /// [CN] 从右到左时栏整体镜像：第一个 Tab 在 PlusButton 右侧，「更多」在其左侧。
    func testRightToLeftMirrorsTheSlotOrder() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("trait overrides need iOS 17") }
        for style in [String?.none, "flatDesign"] {
            if style != nil && NSClassFromString("CYLFlatDesignTabBar") == nil { continue }
            let controller = makeController(tabCount: 6, requestedIndex: nil, symmetric: true, style: style)
            controller.traitOverrides.layoutDirection = .rightToLeft
            let window = show(controller)
            defer { window.isHidden = true }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
            window.layoutIfNeeded()
            let tabs = controller.cylViewControllersIgnoringPlusButton()
            let first = try XCTUnwrap(tabs[0].cyl_tabButton)
            let more = try XCTUnwrap(controller.cylLibraryMore?.cyl_tabButton)
            let flatBar = NSClassFromString("CYLFlatDesignTabBar").flatMap { descendant(of: controller.view, ofClass: $0) }
            let plus = try XCTUnwrap(flatBar.flatMap { descendant(of: $0, ofClass: CYLPlusButton.self) as? CYLPlusButton }
                ?? controller.tabBar.plusButton)
            let centers = [first, plus, more].map { (view: UIView) in
                view.convert(CGPoint(x: view.bounds.midX, y: view.bounds.midY), to: window).x
            }
            XCTAssertGreaterThan(centers[0], centers[1], "\(style ?? "default") \(centers)")
            XCTAssertGreaterThan(centers[1], centers[2], "\(style ?? "default") \(centers)")
        }
    }

    /// [EN] A tap on the plus button runs its action once and selects no tab. It takes the path of a tap: the hit test, on
    ///      Liquid Glass the tab bar's gesture delegate (classic taps are target-actions), and the actions registered on the
    ///      button, which are run by hand because a test without a host app delivers none.
    /// [CN] 点击 PlusButton 执行一次其回调，不选中任何 Tab。走点击的实际路径：hitTest、液态玻璃下 TabBar 的手势代理（经典样式的点击是
    ///      target-action），以及按钮上注册的动作（无宿主 App 的测试不会派发动作，因此手动执行）。
    func testATapOnThePlusButtonRunsItsActionAndSelectsNothing() throws {
        var taps = 0
        let action: @convention(block) (CYLPlusButton) -> Void = { _ in taps += 1 }
        let controller = makeController(tabCount: 4, requestedIndex: nil, symmetric: true, extras: .init(plusAction: action))
        let window = show(controller)
        defer { window.isHidden = true }
        let button = try XCTUnwrap(controller.tabBar.plusButton)
        let spy = SelectionCounter()
        controller.delegate = spy
        let selected = controller.selectedViewController
        let selectedIndex = controller.selectedIndex
        // [EN] A touch at the button's center reaches the button, not the item below it. [CN] 按钮中心的触摸落在按钮上，而不是其下方的项目。
        let center = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window)
        XCTAssertTrue(window.hitTest(center, with: nil)?.isDescendant(of: button) == true)
        if CYLConstants.isLiquidGlassActive() {
            let recognizer = PointRecognizer()
            recognizer.point = center
            // [EN] UIKit's selection gesture does not begin: the tab below is not selected. [CN] 系统的选中手势不开始：下方的 Tab 不会被选中。
            XCTAssertFalse(controller.tabBar.cylTabBarGestureRecognizerShouldBegin(recognizer))
        }
        for event in [UIControl.Event.touchDown, .touchUpInside] {
            for target in button.allTargets {
                for action in button.actions(forTarget: target, forControlEvent: event) ?? [] {
                    _ = (target as AnyObject).perform(NSSelectorFromString(action), with: button)
                }
            }
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        XCTAssertEqual(taps, 1)
        XCTAssertTrue(controller.selectedViewController === selected)
        XCTAssertEqual(controller.selectedIndex, selectedIndex)
        XCTAssertEqual(spy.selections, 0)
    }

    /// [EN] The invariant: a bar that is already symmetric keeps its order, its raw indexes and its slot, with true as with
    ///      false, for 2 and 4 tabs.
    /// [CN] 不变量：本来就对称的栏在 true 与 false 下顺序、原始下标与 slot 完全一致（2 个和 4 个 Tab）。
    func testAnAlreadySymmetricBarIsUnchanged() throws {
        var styles: [String?] = [nil]
        if NSClassFromString("CYLFlatDesignTabBar") != nil {
            styles.append("flatDesign")
        }
        for style in styles {
            for tabCount in [2, 4] {
                let bars = [true, false].map { symmetric -> ([String], Int) in
                    let controller = makeController(tabCount: tabCount, requestedIndex: nil, symmetric: symmetric, style: style)
                    let window = show(controller)
                    defer { window.isHidden = true }
                    return ((controller.viewControllers ?? []).map { $0.cyl_isPlaceholder ? "slot" : $0.tabBarItem.title ?? "" },
                            controller.cylPlusSlotIndexInViewControllers())
                }
                XCTAssertEqual(bars[0].0, bars[1].0, "\(style ?? "default") \(tabCount)")
                XCTAssertEqual(bars[0].1, bars[1].1, "\(style ?? "default") \(tabCount)")
            }
        }
    }

    /// [EN] A subclass's own index, by `+indexOfPlusButtonInTabBar` and by an override of `+indexForTabbarItemsCount:`, does
    ///      not move the slot under the default.
    /// [CN] 默认情况下，子类通过 `+indexOfPlusButtonInTabBar` 或重写 `+indexForTabbarItemsCount:` 给出的下标都不移动 slot。
    func testASubclassIndexIsIgnoredUnderTheDefault() throws {
        CYLOwnIndexPlusButton.register()
        defer { CYLOwnIndexPlusButton.remove() }
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: CYLOwnIndexPlusButton.tabBarContext(),
            cylTabBarControllerTabBarItemsAttributes: (0..<4).map {
                [cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
                 cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()] as [String: Any]
            },
            cylTabBarControllerPageResolver: resolver,
        ])
        XCTAssertNotNil(controller.cylPrivate.cylContextPlusButton())
        XCTAssertEqual(controller.cylPlusSlotIndex(forTabCount: 4), 2)
    }

    /// [EN] false in the controller, for every `n` of the table and every requested index: no layout of its own, and the slot
    ///      of the previous release.
    /// [CN] 控制器中为 false：对用例表中每个 `n` 和每种请求下标，均不使用新布局，slot 与以前版本一致。
    func testFalseThroughTheControllerGivesThePreviousRelease() throws {
        let rows = try XCTUnwrap(cases()["expected"] as? [[String: Any]])
        let counts = Set(try rows.map { try XCTUnwrap($0["n"] as? Int) }).sorted()
        var styles: [String?] = [nil]
        if NSClassFromString("CYLFlatDesignTabBar") != nil {
            styles.append("flatDesign")
        }
        for style in styles {
            for requestedIndex in [Int?.none, 0, 2, 4, 5] {
                let controller = makeController(tabCount: 4, requestedIndex: requestedIndex, style: style)
                let window = show(controller)
                defer { window.isHidden = true }
                let isLiquidGlassSlot = style == nil && CYLConstants.isLiquidGlassActive()
                for tabCount in counts {
                    XCTAssertNil(controller.cylSymmetricPlusLayout(forTabCount: tabCount))
                    XCTAssertEqual(controller.cylPlusSlotIndex(forTabCount: tabCount),
                                   CYLPlusSymmetry.previousSlotIndex(tabCount: tabCount, requestedIndex: requestedIndex,
                                                                     isLiquidGlassSlot: isLiquidGlassSlot),
                                   "\(style ?? "default"), requested \(String(describing: requestedIndex)), n \(tabCount)")
                }
            }
        }
    }

    /// [EN] A laid-out card: row pitch, padding, boxes, radius, border and veil. [CN] 布局后的卡片：行距、内边距、各框、圆角、边框与蒙层。
    func testTheLaidOutCardUsesTheRowBoxes() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let image = UIImage(systemName: "house")
        let items = [
            CYLTabCardItem(identifier: "plain", title: "A", image: image, action: nil),
            CYLTabCardItem(identifier: "dot", title: String(repeating: "Long title ", count: 8), image: image, action: nil),
            CYLTabCardItem(identifier: "bare", title: "B", image: nil, action: nil),
        ]
        items[1].showsUnreadDot = true
        let view = CYLTabCardView(items: items, anchor: CGRect(x: 300, y: 760, width: 78, height: 48),
                                  barFrame: CGRect(x: 0, y: 760, width: 390, height: 84), raisedFrame: .zero, onClose: { /* [EN] nothing to do [CN] 无需处理 */ })
        view.frame = window.bounds
        window.addSubview(view)
        view.layoutIfNeeded()

        let rows = try ["plain", "dot", "bare"].map { try XCTUnwrap(descendant(of: view, identifier: "cyl.tabCard.row.\($0)")) }
        let card = try XCTUnwrap(rows[0].superview?.superview?.superview)
        card.layoutIfNeeded()
        let width = card.bounds.width
        XCTAssertEqual(width, CYLTabCardMetrics.maxWidth, accuracy: 0.5)
        XCTAssertEqual(card.bounds.height, 3 * CYLTabCardMetrics.rowHeight + 2 * CYLTabCardMetrics.padding, accuracy: 1)
        XCTAssertEqual(card.layer.cornerRadius, CYLTabCardMetrics.maxRadius, accuracy: 0.1)
        XCTAssertEqual(card.layer.borderWidth, max(0.5, 1 / max(card.traitCollection.displayScale, 1)), accuracy: 0.01)
        XCTAssertEqual(view.subviews.first?.backgroundColor?.cgColor.alpha ?? 0, 0.76, accuracy: 0.01)
        for (index, row) in rows.enumerated() {
            let frame = row.convert(row.bounds, to: card)
            XCTAssertEqual(frame.minY, CYLTabCardMetrics.padding + CGFloat(index) * CYLTabCardMetrics.rowHeight, accuracy: 0.5)
            XCTAssertEqual(frame.height, CYLTabCardMetrics.rowHeight, accuracy: 0.5)
        }
        // [EN] A row's subviews: icon, title, mark. [CN] 行的子视图：图标、标题、标记。
        XCTAssertEqual(rows[0].subviews[0].frame.minX, CYLTabCardMetrics.iconLead, accuracy: 0.5)
        XCTAssertEqual(rows[0].subviews[0].frame.width, CYLTabCardMetrics.iconSize, accuracy: 0.5)
        XCTAssertEqual(rows[0].subviews[1].frame.minX, 61.5, accuracy: 0.5)
        XCTAssertEqual(rows[1].subviews[1].frame.maxX, width - CYLTabCardMetrics.titleEndMarked, accuracy: 0.5)
        XCTAssertEqual(rows[1].subviews[2].frame.midX, width - CYLTabCardMetrics.markCenter, accuracy: 0.5)
        XCTAssertEqual(rows[2].subviews[1].frame.minX, CYLTabCardMetrics.titleStartNoIcon, accuracy: 0.5)
    }

    /// [EN] The library "More" hands UIKit a short list, when tabs are set, set again and reordered: `viewControllers`
    ///      must not answer nil meanwhile (`CYLTabHandOverTests`).
    /// [CN] 库「更多」在设置、重新设置和重排 Tab 时交给 UIKit 一个较短的列表：期间 `viewControllers` 不能返回 nil
    ///      （见 `CYLTabHandOverTests`）。
    func testViewControllersIsNotNilWhileUIKitTakesTheLibraryMore() throws {
        let controller = try XCTUnwrap(makeController(tabCount: 8, requestedIndex: nil, symmetric: true,
                                                      extras: .init(recordingReads: true)) as? CYLTabListReads)
        XCTAssertNotNil(controller.cylLibraryMore)
        let pages = (controller.viewControllers ?? []).filter { !$0.cyl_isPlaceholder }
        controller.reads = []
        controller.viewControllers = pages
        XCTAssertFalse(controller.reads?.contains { $0.answered == nil } ?? true, "set again")
        // [EN] A saved order, then the app's order back: two reorders. [CN] 先应用保存的顺序，再恢复应用顺序：两次重排。
        var stored: String? = "[\"t0\",\"t7\"]"
        controller.cylMoreSheetState.store = CYLTabOrderStore(read: { _ in stored }, write: { stored = $1 })
        controller.viewControllers = pages
        let saved = controller.viewControllers
        controller.reads = []
        controller.resetTabOrder()
        XCTAssertNotEqual(controller.viewControllers, saved, "the reset reorders")
        XCTAssertFalse(controller.reads?.contains { $0.answered == nil } ?? true, "reorder")
    }

    /// [EN] A new assignment on screen keeps the library "More": the same items, the selection, also of a folded tab, and the
    ///      first page on screen when it stays selected.
    /// [CN] 显示中重新赋值保留库「更多」：item 数量与选中项（含被折叠的 Tab）不变，第一个页面仍选中时保持显示。
    func testANewAssignmentKeepsTheLibraryMore() throws {
        for index in [0, 1, 7] {
            let controller = makeController(tabCount: 8, requestedIndex: nil, symmetric: true)
            let window = show(controller)
            defer { window.isHidden = true }
            XCTAssertNotNil(controller.cylLibraryMore)
            let pages = (controller.viewControllers ?? []).filter { !$0.cyl_isPlaceholder }
            controller.selectedViewController = pages[index]
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
            let items = controller.tabBar.items?.count
            let selectedIndex = controller.selectedIndex
            controller.viewControllers = pages
            window.layoutIfNeeded()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
            XCTAssertNotNil(controller.cylLibraryMore, "tab \(index)")
            XCTAssertEqual(controller.tabBar.items?.count, items, "tab \(index)")
            XCTAssertEqual(controller.selectedIndex, selectedIndex, "tab \(index)")
            XCTAssertTrue(controller.selectedViewController === pages[index], "tab \(index)")
            if index == 0 {
                XCTAssertNotNil(pages[0].viewIfLoaded?.window, "tab \(index)")
            }
        }
    }

    /// [EN] The page on screen stays selected when the same pages are assigned again, with no plus button and no "More":
    ///      iOS 17 kept the index of UIKit's hand-over list instead, which selected the first tab.
    /// [CN] 再次赋值相同页面时屏幕上的页面保持选中（无 PlusButton、无「更多」）：iOS 17 保留了交接列表的下标，从而选中第一个 Tab。
    func testTheSameTabsAssignedAgainKeepTheSelectedTab() throws {
        let image = try XCTUnwrap(UIImage(systemName: "house"))
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: newContext(),
            cylTabBarControllerTabBarItemsAttributes: (0..<4).map {
                [cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)", cylTabBarItemImage: image]
            },
            cylTabBarControllerPageResolver: resolver,
        ])
        let pages = controller.viewControllers ?? []
        XCTAssertEqual(pages.count, 4)
        // [EN] Selected before the window shows: without a host app iOS 26.5 places no other tab's view afterwards.
        // [CN] 在窗口显示前选中：没有宿主 App 时，iOS 26.5 之后不会放置其他 Tab 的视图。
        controller.selectedViewController = pages[1]
        let window = show(controller)
        defer { window.isHidden = true }
        XCTAssertNotNil(pages[1].viewIfLoaded?.window, "precondition")
        controller.viewControllers = pages
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertEqual(controller.selectedIndex, 1)
        XCTAssertTrue(controller.selectedViewController === pages[1])
        XCTAssertNotNil(pages[1].viewIfLoaded?.window)
    }

    private func shownController() -> (CYLTabBarController, UIWindow) {
        let controller = makeController(tabCount: 3, requestedIndex: nil, symmetric: true)
        return (controller, show(controller))
    }

    private func show(_ controller: CYLTabBarController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        return window
    }

    /// [EN] Waits for `view` to leave its superview and logs how long it took. A failure says how far the close got.
    /// [CN] 等待 `view` 移出父视图并记录耗时；失败时说明关闭进行到哪一步。
    private func waitUntilRemoved(_ view: CYLTabCardView, _ path: String = "escape", file: StaticString = #filePath,
                                  line: UInt = #line) {
        // [EN] Measured: a 5 s wait timed out once in CI (commit 67752a1f1); the cause was not measured.
        // [CN] 实测：5 秒等待在 CI 中超时过一次（提交 67752a1f1）；原因未测量。
        let start = Date()
        while view.superview != nil && Date().timeIntervalSince(start) < 30 {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01))
        }
        let elapsed = String(format: "%.3f", Date().timeIntervalSince(start))
        print("card removal after \(path): \(elapsed) s")
        XCTAssertNil(view.superview, "not removed after \(path), \(elapsed) s, closing \(view.isClosing), alpha \(view.alpha)",
                     file: file, line: line)
    }

    private func descendant(of view: UIView, identifier: String) -> UIView? {
        if view.accessibilityIdentifier == identifier { return view }
        return view.subviews.lazy.compactMap { self.descendant(of: $0, identifier: identifier) }.first
    }

    /// [EN] The arguments of `makeController` that few tests set. [CN] `makeController` 中只有少数测试设置的参数。
    private struct CYLControllerExtras {
        var firstTitle = "T0"
        var navigation = false
        var recordingReads = false
        var plusAction: (@convention(block) (CYLPlusButton) -> Void)?
    }

    /// [EN] `symmetric` is the key's value; nil leaves the key out. [CN] `symmetric` 为该 key 的值；nil 表示不设置。
    private func makeController(tabCount: Int, requestedIndex: Int?, symmetric: Any? = false, style: String? = nil,
                                plusPage: Bool = false, extras: CYLControllerExtras = CYLControllerExtras()) -> CYLTabBarController {
        let tabs: [[String: Any]] = (0..<tabCount).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)",
             cylTabBarItemTitle: $0 == 0 ? extras.firstTitle : "T\($0)",
             cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
        }
        // [EN] An image: without one no plus button is registered. [CN] 需要图片：没有图片时不会注册 PlusButton。
        var plusButton: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage()]
        plusButton[cylPlusButtonKeepsItemsSymmetric] = symmetric
        if plusPage {
            plusButton[cylTabBarItemPageIdentifier] = "post"
        }
        if let requestedIndex {
            plusButton[cylPlusButtonIndexInTabBar] = requestedIndex
        }
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in
            extras.navigation ? UINavigationController(rootViewController: UIViewController()) : UIViewController()
        }
        var configuration: [String: Any] = [
            cylTabBarControllerContext: newContext(),
            cylTabBarControllerTabBarItemsAttributes: tabs,
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPlusButton: plusButton,
        ]
        configuration[cylTabBarControllerStyleType] = style
        configuration[cylTabBarControllerPlusButtonAction] = extras.plusAction
        if extras.recordingReads {
            return CYLTabListReads(configuration: configuration)
        }
        return CYLTabBarController(configuration: configuration)
    }
}

/// [EN] A plus button subclass that asks for index 0 both ways. [CN] 以两种方式要求下标 0 的 PlusButton 子类。
private final class CYLOwnIndexPlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static func plusButton() -> Any {
        let button = CYLOwnIndexPlusButton()
        button.setImage(UIImage(systemName: "plus.circle"), for: .normal)
        button.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        return button
    }

    static func tabBarContext() -> String { "cyl-symmetry-own-index" }

    static func indexOfPlusButtonInTabBar() -> UInt { 0 }

    override class func index(forTabbarItemsCount _: UInt) -> UInt { 0 }
}

private final class SelectionGate: NSObject, CYLTabBarControllerDelegate {
    var allows = true
    var asked: [UIViewController] = []
    var selected: [UIViewController] = []

    func tabBarController(_: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        asked.append(viewController)
        return allows
    }

    func tabBarController(_: UITabBarController, didSelect viewController: UIViewController) {
        selected.append(viewController)
    }
}

private final class SelectionCounter: NSObject, CYLTabBarControllerDelegate {
    var selections = 0

    func tabBarController(_: UITabBarController, didSelect _: UIViewController) {
        selections += 1
    }
}

/// [EN] A tap recognizer at a set window point. [CN] 位于指定窗口坐标的点击手势。
private final class PointRecognizer: UITapGestureRecognizer {
    var point = CGPoint.zero

    override func location(in view: UIView?) -> CGPoint {
        view?.convert(point, from: nil) ?? point
    }
}

/// [EN] A touch at a set point. [CN] 位于指定坐标的触摸。
private final class PointTouch: UITouch {
    var point = CGPoint.zero

    override func location(in _: UIView?) -> CGPoint {
        point
    }
}

private final class RowSupplier: NSObject, CYLTabBarControllerDelegate {
    var calls = 0

    func tabBarController(_: CYLTabBarController, itemsForLongPress _: UIControl) -> [CYLTabCardItem] {
        calls += 1
        return [CYLTabCardItem(identifier: "d", title: "D", image: nil, action: nil)]
    }
}
