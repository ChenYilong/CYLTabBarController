//
//  CYLTabBarScrollTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
@testable import CYLTabBarController

/// [EN] The cases of docs/Tab-Bar-Scroll-Cases.json, read from the repository. [CN] 从仓库读取 docs/Tab-Bar-Scroll-Cases.json 的用例。
private struct CYLScrollCases {
    struct Row {
        var name: String
        var width: CGFloat
        var space: CGFloat
        var slots: [CYLTabBarScrollLayout.Slot]
        var scrolls: Bool
        var widths: [CGFloat]
        var content: CGFloat
    }

    var rows: [Row]
    var offsets: [[String: Any]]
    var swipes: [[String: Any]]

    static func load() throws -> CYLScrollCases {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("docs/Tab-Bar-Scroll-Cases.json")
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let rows = try XCTUnwrap(json["rows"] as? [[String: Any]]).map { row -> Row in
            let expected = try XCTUnwrap(row["expected"] as? [String: Any])
            let slots = try XCTUnwrap(row["slots"] as? [Any]).map { slot -> CYLTabBarScrollLayout.Slot in
                if let width = slot as? NSNumber { return .init(width: CGFloat(width.doubleValue)) }
                let plus = try XCTUnwrap((slot as? [String: NSNumber])?["plus"])
                return .init(width: CGFloat(plus.doubleValue), isPlusButton: true)
            }
            func number(_ value: Any?) throws -> CGFloat { CGFloat(try XCTUnwrap(value as? NSNumber).doubleValue) }
            return Row(name: try XCTUnwrap(row["name"] as? String), width: try number(row["width"]), space: try number(row["space"]),
                       slots: slots, scrolls: try XCTUnwrap(expected["scrolls"] as? Bool),
                       widths: try XCTUnwrap(expected["widths"] as? [NSNumber]).map { CGFloat($0.doubleValue) },
                       content: try number(expected["content"]))
        }
        return CYLScrollCases(rows: rows, offsets: try XCTUnwrap(json["offsets"] as? [[String: Any]]),
                              swipes: try XCTUnwrap(json["swipes"] as? [[String: Any]]))
    }
}

/**
 [EN] The scrollable tab bar (`cyl_scrollMode`, docs/Tab-Bar-Scroll.md).
 [CN] 可滚动 TabBar（`cyl_scrollMode`，docs/Tab-Bar-Scroll.md）。
 */
final class CYLTabBarScrollTests: XCTestCase {
    private typealias PageBlock = @convention(block) (String, [String: Any]) -> UIViewController?

    private var window: UIWindow?
    private var contexts: [String] = []
    private var animationsWereEnabled = true
    private let names = ["Alpha", "Bravo", "Charlie", "Delta", "Echo", "Foxtrot", "Golf", "Hotel"]

    override func setUp() {
        super.setUp()
        animationsWereEnabled = UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
    }

    override func tearDown() {
        UIView.setAnimationsEnabled(animationsWereEnabled)
        window?.isHidden = true
        window = nil
        contexts.forEach { CYLPlusButton.remove(forTabBarContext: $0) }
        contexts = []
        super.tearDown()
    }

    // MARK: - [EN] The shared numbers [CN] 各平台共用的数值

    func testEveryRowOfTheSharedCasesHasTheExpectedWidths() throws {
        for row in try CYLScrollCases.load().rows {
            let widths = CYLTabBarScrollLayout.widths(of: row.slots, barWidth: row.width, space: row.space)
            XCTAssertEqual(widths.count, row.widths.count, row.name)
            for (width, expected) in zip(widths, row.widths) {
                XCTAssertEqual(width, expected, accuracy: 0.01, row.name)
            }
            XCTAssertEqual(widths.reduce(0, +), row.content, accuracy: 0.05, row.name)
            XCTAssertEqual(widths.reduce(0, +) > row.width + 0.01, row.scrolls, row.name)
        }
    }

    func testEveryOffsetOfTheSharedCasesPutsTheSelectedSlotWhereExpected() throws {
        let cases = try CYLScrollCases.load()
        for offset in cases.offsets {
            let name = try XCTUnwrap(offset["row"] as? String)
            let row = try XCTUnwrap(cases.rows.first { $0.name == name })
            let selected = try XCTUnwrap(offset["selected"] as? Int)
            let rightToLeft = try XCTUnwrap(offset["rightToLeft"] as? Bool)
            let expected = try XCTUnwrap(offset["expected"] as? [String: NSNumber])
            let scrolled = CYLTabBarScrollLayout.scrolled(toShow: selected, of: row.widths, barWidth: row.width)
            let leading = row.widths[..<selected].reduce(0, +) - scrolled
            let left = rightToLeft ? row.width - leading - row.widths[selected] : leading
            let message = "\(name), \(selected), rtl \(rightToLeft)"
            XCTAssertEqual(scrolled, CGFloat(try XCTUnwrap(expected["scrolled"]).doubleValue), accuracy: 0.05, message)
            XCTAssertEqual(left, CGFloat(try XCTUnwrap(expected["left"]).doubleValue), accuracy: 0.05, message)
        }
    }

    // MARK: - [EN] The bar [CN] TabBar

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func makeController(_ names: [String], style: CYLTabBarStyleType = .flatDesign,
                                configuration extra: [String: Any] = [:],
                                rightToLeft: Bool = false) -> (CYLTabBarController, [UIViewController]) {
        let context = UUID().uuidString
        contexts.append(context)
        let pages = names.map { _ in UIViewController() }
        let byName = Dictionary(uniqueKeysWithValues: zip(names, pages))
        let resolver: PageBlock = { name, _ in byName[name] }
        var configuration: [String: Any] = [
            cylTabBarControllerContext: context,
            cylTabBarControllerStyleType: NSNumber(value: style.rawValue),
            cylTabBarControllerTabBarItemsAttributes: names.map {
                [cylTabBarItemTitle: $0, cylTabBarItemPageIdentifier: $0, cylTabBarItemIdentifier: $0]
            },
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver]
        ]
        configuration.merge(extra) { _, new in new }
        let controller = CYLTabBarController(configuration: configuration)
        if rightToLeft {
            controller.view.semanticContentAttribute = .forceRightToLeft
            bar(controller).semanticContentAttribute = .forceRightToLeft
        }
        window?.isHidden = true
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        window.layoutIfNeeded()
        spin(0.8)
        return (controller, pages)
    }

    private var scrollable: [String: Any] { [cylTabBarControllerScrollMode: "scrollable"] }

    private func bar(_ controller: CYLTabBarController) -> UIView {
        controller.cyl_tabBar ?? controller.tabBar
    }

    /// [EN] The frames of the tabs' buttons in the tab bar's coordinates, in tab order. [CN] 各 Tab 按钮在 TabBar 坐标系中的 frame（按 Tab 顺序）。
    private func frames(_ controller: CYLTabBarController) -> [CGRect] {
        bar(controller).layoutIfNeeded()
        var buttons: [UIView] = []
        func collect(_ view: UIView) {
            if NSStringFromClass(type(of: view)).hasSuffix("CYLFlatDesignTabBarButton") {
                buttons.append(view)
                return
            }
            view.subviews.forEach(collect)
        }
        collect(bar(controller))
        let items = (bar(controller) as NSObject).value(forKey: "items") as? [NSObject] ?? []
        return items.compactMap { item in
            guard let button = buttons.first(where: { ($0.value(forKey: "tabBarItem") as? NSObject) === item }) else { return nil }
            return button.convert(button.bounds, to: bar(controller))
        }
    }

    func testEveryTabIsInTheBarAndTheRowScrollsToTheSelectedOne() throws {
        // [EN] A wide space, so that the middle of the row is not held by an end. [CN] 间距较大，使行的中部不受两端限制。
        var configuration = scrollable
        configuration[cylTabBarControllerItemSpaceInScrollMode] = 60
        let (controller, pages) = makeController(names, configuration: configuration)
        XCTAssertEqual(controller.cyl_scrollMode, .scrollable)
        var buttons = frames(controller)
        XCTAssertEqual(buttons.count, names.count, "no tab is folded into More")
        guard buttons.count == names.count else { return }
        let width = bar(controller).bounds.width
        XCTAssertGreaterThan(buttons.last?.maxX ?? 0, width, "the row is wider than the bar")
        XCTAssertEqual(buttons[0].minX, 0, accuracy: 1, "the row starts at its start")

        controller.selectedIndex = 4
        spin(0.6)
        XCTAssertTrue(controller.selectedViewController === pages[4], "a tab past the fourth is shown")
        XCTAssertEqual(controller.selectedIndex, 4)
        XCTAssertFalse(pages[4].parent === controller.moreNavigationController, "UIKit's More does not hold the page")
        XCTAssertNotNil(pages[4].view.window)
        buttons = frames(controller)
        XCTAssertEqual(buttons[4].midX, width / 2, accuracy: 1, "the selected tab is in the middle")

        controller.selectedIndex = 7
        spin(0.6)
        buttons = frames(controller)
        XCTAssertEqual(buttons[7].maxX, width, accuracy: 1, "the row stops at its end")
        controller.selectedIndex = 0
        spin(0.6)
        XCTAssertTrue(controller.selectedViewController === pages[0])
        XCTAssertEqual(frames(controller)[0].minX, 0, accuracy: 1)
    }

    func testARightToLeftRowStartsAtTheRight() throws {
        let (controller, _) = makeController(names, configuration: scrollable, rightToLeft: true)
        let buttons = frames(controller)
        XCTAssertEqual(buttons.count, names.count)
        XCTAssertEqual(buttons.first?.maxX ?? 0, bar(controller).bounds.width, accuracy: 1)
        XCTAssertLessThan(buttons.last?.minX ?? 0, 0)
    }

    func testOnlyTheShownPartOfTheRowTakesATouch() throws {
        let (controller, _) = makeController(names, configuration: scrollable)
        let tabBar = bar(controller)
        let buttons = frames(controller)
        guard buttons.count == names.count else { return XCTFail("tabs are folded") }
        let visible = try XCTUnwrap(tabBar.hitTest(CGPoint(x: buttons[1].midX, y: buttons[1].midY), with: nil))
        XCTAssertTrue(NSStringFromClass(type(of: visible)).hasSuffix("CYLFlatDesignTabBarButton"))
        let beyond = tabBar.hitTest(CGPoint(x: tabBar.bounds.width + 20, y: buttons[1].midY), with: nil)
        XCTAssertFalse(beyond.map { NSStringFromClass(type(of: $0)).hasSuffix("CYLFlatDesignTabBarButton") } ?? false)
    }

    func testTheModeSetInCodeFoldsAndUnfoldsAtOnceAndKeepsTheSelection() throws {
        let (controller, pages) = makeController(names)
        XCTAssertEqual(controller.cyl_scrollMode, .fixed, "the default")
        XCTAssertEqual(controller.cyl_itemSpaceInScrollMode, 24, "the default")
        let folded = frames(controller)
        XCTAssertLessThan(folded.count, names.count, "the fixed mode folds as before")
        controller.selectedIndex = 2
        controller.cyl_scrollMode = .scrollable
        spin(0.6)
        XCTAssertEqual(frames(controller).count, names.count)
        XCTAssertTrue(controller.selectedViewController === pages[2])
        controller.cyl_scrollMode = .fixed
        spin(0.6)
        XCTAssertTrue(controller.selectedViewController === pages[2])
        XCTAssertEqual(frames(controller), folded, "the fixed bar is laid out as one that never scrolled")
    }

    func testFewTabsFillTheBarAndDoNotScroll() throws {
        let (controller, _) = makeController(["A", "B", "C"], configuration: scrollable)
        let buttons = frames(controller)
        XCTAssertEqual(buttons.count, 3)
        for button in buttons {
            XCTAssertEqual(button.width, bar(controller).bounds.width / 3, accuracy: 1)
        }
    }

    /// [EN] UIKit's bar does not scroll: the mode changes nothing there. [CN] 系统 TabBar 不能滚动：该模式在此不改变任何行为。
    func testAUIKitBarStaysAsInTheFixedMode() throws {
        let (fixed, _) = makeController(names, style: .default)
        let count = (fixed.tabBar.items ?? []).count
        let (controller, pages) = makeController(names, style: .default, configuration: scrollable)
        XCTAssertEqual((controller.tabBar.items ?? []).count, count)
        controller.selectedIndex = 1
        XCTAssertTrue(controller.selectedViewController === pages[1])
    }

    func testAConfigurationAcceptsNamesAndNumbersAndCodeWins() throws {
        for value: Any in ["scrollable", "CYLTabBarScrollModeScrollable", "SCROLLABLE", 1, "1"] {
            let (controller, _) = makeController(["A", "B"], configuration: [cylTabBarControllerScrollMode: value])
            XCTAssertEqual(controller.cyl_scrollMode, .scrollable, "\(value)")
        }
        for value: Any in ["sideways", 2] {
            let (controller, _) = makeController(["A", "B"], configuration: [cylTabBarControllerScrollMode: value])
            XCTAssertEqual(controller.cyl_scrollMode, .fixed, "\(value)")
        }
        let (controller, _) = makeController(["A", "B"], configuration: [cylTabBarControllerItemSpaceInScrollMode: "8"])
        XCTAssertEqual(controller.cyl_itemSpaceInScrollMode, 8)
        controller.cyl_itemSpaceInScrollMode = -1
        XCTAssertEqual(controller.cyl_itemSpaceInScrollMode, 8, "a wrong value is ignored")
    }

    // MARK: - [EN] The shared swipe cases [CN] 共用的滑动用例

    /// [EN] Every swipe case of the shared file, by the step the page swipe takes. [CN] 按页面滑动所走的步进执行共用文件中的全部滑动用例。
    func testEverySwipeOfTheSharedCasesLandsWhereExpected() throws {
        for swipe in try CYLScrollCases.load().swipes {
            let order = try XCTUnwrap(swipe["order"] as? [String])
            let from = try XCTUnwrap(swipe["from"] as? String)
            let step = try XCTUnwrap(swipe["towards"] as? String) == "next" ? 1 : -1
            let hasPage = swipe["plusHasPage"] as? Bool ?? false
            let disabled = swipe["disabled"] as? [String] ?? []
            let refused = swipe["refused"] as? [String] ?? []
            let login = swipe["login"] as? [String] ?? []
            let tabs = order.filter { $0 != "+" }
            let context = UUID().uuidString
            contexts.append(context)
            var pages: [String: UIViewController] = [:]
            order.forEach { pages[$0] = UIViewController() }
            let resolver: PageBlock = { name, _ in pages[name] }
            var configuration: [String: Any] = [
                cylTabBarControllerContext: context,
                cylTabBarControllerStyleType: NSNumber(value: CYLTabBarStyleType.flatDesign.rawValue),
                cylTabBarControllerScrollMode: "scrollable",
                cylTabBarControllerTabBarItemsAttributes: tabs.map {
                    [cylTabBarItemTitle: $0, cylTabBarItemPageIdentifier: $0, cylTabBarItemIdentifier: $0]
                },
                cylTabBarControllerPageResolver: resolver,
                cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver]
            ]
            // [EN] The case's "+" stands in the middle or at an end. [CN] 用例中的 "+" 位于中间或两端。
            if let plusIndex = order.firstIndex(of: "+") {
                var plus: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: UIImage()]
                if hasPage { plus[cylTabBarItemPageIdentifier] = "+" }
                if plusIndex != tabs.count / 2 {
                    // [EN] The data-driven button sits in the middle only. [CN] 数据创建的按钮只能位于中间。
                    continue
                }
                configuration[cylTabBarControllerPlusButton] = plus
            }
            let controller = CYLTabBarController(configuration: configuration)
            window?.isHidden = true
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            self.window = window
            spin(0.5)
            let start = try XCTUnwrap(pages[from])
            controller.selectedViewController = start
            spin(0.1)
            var loginAsked: String?
            controller.cyl_loginStateProvider = { false }
            controller.cyl_loginHandler = { _, _, _ in loginAsked = "asked" }
            controller.cyl_loginRequiredTabBarItemIdentifiers = login
            let delegate = CYLRefusingDelegate(refused: refused.compactMap { pages[$0] })
            controller.delegate = delegate
            for name in disabled {
                if name == "+" {
                    CYLPlusButton(forOwner: bar(controller))?.isEnabled = false
                } else {
                    pages[name]?.cyl_tabBarItem.isEnabled = false
                }
            }
            controller.cyl_switchToAdjacentTab(withStep: step, animated: false)
            spin(0.2)
            let expected = swipe["expected"] as? String ?? from
            let selected = pages.first { $0.value === controller.selectedViewController }?.key
            let message = "\(order) from \(from) step \(step) disabled \(disabled) refused \(refused) login \(login)"
            XCTAssertEqual(selected, expected, message)
            XCTAssertEqual(loginAsked != nil, swipe["expectedLogin"] != nil, message)
        }
    }
}

private final class CYLRefusingDelegate: NSObject, CYLTabBarControllerDelegate {
    let refused: [UIViewController]

    init(refused: [UIViewController]) {
        self.refused = refused
    }

    func tabBarController(_: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        !refused.contains { $0 === viewController }
    }
}
