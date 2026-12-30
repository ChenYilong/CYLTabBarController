//
//  CYLFlatDesignDelegateTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
import CYLTabBarController

/**
 [EN] The FlatDesign plus button (docs/PlusButton.md, 2026-11-21): the controller must be its flat-design tab bar's delegate,
      or the bar counts as a standalone bar and leaves the plus slot empty.
 [CN] 扁平样式的 PlusButton（docs/PlusButton.md，2026-11-21）：控制器必须是其扁平样式 TabBar 的代理，否则 TabBar 被当作独立 TabBar，
      PlusButton 的位置留空。
 */
final class CYLFlatDesignDelegateTests: XCTestCase {
    private func icon() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    private func flatDesignTabBar(in view: UIView) -> UIView? {
        guard let barClass = NSClassFromString("CYLFlatDesignTabBar") else { return nil }
        var queue = [view]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            if next.isKind(of: barClass) {
                return next
            }
            queue.append(contentsOf: next.subviews)
        }
        return nil
    }

    func testTheControllerIsItsFlatDesignTabBarsDelegateAndShowsThePlusButton() throws {
        guard let delegateProtocol = NSProtocolFromString("CYLFlatDesignTabBarDelegate"),
              NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        XCTAssertTrue(CYLTabBarController.conforms(to: delegateProtocol), "CYLTabBarController adopts CYLFlatDesignTabBarDelegate")

        let context = UUID().uuidString
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: "Post", cylTabBarItemImage: icon()], action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = [
            [cylTabBarItemTitle: "A", cylTabBarItemImage: icon()],
            [cylTabBarItemTitle: "B", cylTabBarItemImage: icon()],
        ]
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        let bar = try XCTUnwrap(flatDesignTabBar(in: controller.view), "the FlatDesign tab bar is installed")
        XCTAssertTrue((bar.value(forKey: "delegate") as AnyObject?) === controller, "the controller is the bar's delegate")
        XCTAssertEqual(bar.value(forKey: "cyl_isStandaloneTabBar") as? Bool, false, "the controller's own bar is not standalone")
        XCTAssertEqual(bar.value(forKey: "cyl_flatDesignHasPlusButton") as? Bool, true, "so it shows the registered plus button")
        window.isHidden = true
    }
}

/**
 [EN] Issue 855: on Liquid Glass UIKit ignores `UITabBar.unselectedItemTintColor`, so the unselected titles stayed black. `CYLTabBar` writes
      that color (and only that one) into the item appearances on glass too; before glass it writes all the classic styles.
 [CN] Issue 855：液态玻璃下 UIKit 会忽略 `UITabBar.unselectedItemTintColor`，未选中标题一直是黑色。`CYLTabBar` 在玻璃下也把该颜色（且只写该颜色）
      写入 item appearance；玻璃之前则写入全部经典样式。
 */
final class CYLUnselectedTintLiquidGlassTests: XCTestCase {

    override func tearDown() {
        CYLUtils.liquidGlassActiveOverride = nil
        super.tearDown()
    }

    private func itemAppearances(_ appearance: UITabBarAppearance) -> [UITabBarItemAppearance] {
        [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance]
    }

    func testTheUnselectedColorReachesTheAppearanceOnLiquidGlassAndNothingElseDoes() {
        CYLUtils.liquidGlassActiveOverride = true
        let tabBar = CYLTabBar(frame: CGRect(x: 0, y: 0, width: 390, height: 83))
        let backgroundBefore = tabBar.standardAppearance.backgroundColor

        tabBar.unselectedItemTintColor = .systemRed
        tabBar.tintColor = .systemOrange
        tabBar.barTintColor = .systemYellow

        for itemAppearance in itemAppearances(tabBar.standardAppearance) {
            XCTAssertEqual(itemAppearance.normal.titleTextAttributes[.foregroundColor] as? UIColor, .systemRed, "the unselected title")
            XCTAssertEqual(itemAppearance.normal.iconColor, .systemRed, "the unselected icon")
            XCTAssertNotEqual(itemAppearance.selected.iconColor, .systemOrange, "the selected tint stays the system's on glass")
        }
        XCTAssertEqual(tabBar.standardAppearance.backgroundColor, backgroundBefore, "the bar background stays the system's on glass")

        // [EN] Both appearances carry it: the glass bar uses `scrollEdgeAppearance` at the scroll edge, whose default ignores the color.
        // [CN] 两个 appearance 都带有该颜色：玻璃 TabBar 在滚动边缘使用 `scrollEdgeAppearance`，其默认值不含该颜色。
        let edge = tabBar.scrollEdgeAppearance
        XCTAssertNotNil(edge, "a scroll edge appearance exists on glass")
        for itemAppearance in itemAppearances(edge ?? UITabBarAppearance()) {
            XCTAssertEqual(itemAppearance.normal.titleTextAttributes[.foregroundColor] as? UIColor, .systemRed, "the unselected title at the scroll edge")
        }

        // [EN] UIKit reads the getter while it draws the glass bar, and a color read there makes the titles black: the getter stays UIKit's
        //      value, `cyl_unselectedItemTintColor` returns what the app set.
        // [CN] UIKit 绘制玻璃 TabBar 时会读取 getter，读到的颜色会让标题变黑：getter 保持 UIKit 的值，`cyl_unselectedItemTintColor` 返回 App 设置的值。
        XCTAssertNil(tabBar.unselectedItemTintColor)
        XCTAssertEqual(tabBar.cylUnselectedItemTintColor, .systemRed)
    }

    func testBeforeGlassTheGetterReturnsTheColorAsSet() {
        CYLUtils.liquidGlassActiveOverride = false
        let tabBar = CYLTabBar(frame: CGRect(x: 0, y: 0, width: 390, height: 83))

        tabBar.unselectedItemTintColor = .systemRed

        XCTAssertEqual(tabBar.unselectedItemTintColor, .systemRed)
        XCTAssertEqual(tabBar.cylUnselectedItemTintColor, .systemRed)
    }

    func testTheSwitchStillTurnsItOffOnLiquidGlass() {
        CYLUtils.liquidGlassActiveOverride = true
        let tabBar = CYLTabBar(frame: CGRect(x: 0, y: 0, width: 390, height: 83))
        tabBar.syncsClassicStylesToAppearance = false

        tabBar.unselectedItemTintColor = .systemRed

        for itemAppearance in itemAppearances(tabBar.standardAppearance) {
            XCTAssertNotEqual(itemAppearance.normal.titleTextAttributes[.foregroundColor] as? UIColor, .systemRed)
        }
    }
}

/**
 [EN] An Objective-C caller can set `UITabBarItem`s on the FlatDesign tab bar (docs/FlatDesign-StandardAppearance.md): they become
      FlatDesign items instead of trapping. Called through the Objective-C selector, as Swift's typed `items` cannot pass them.
 [CN] Objective-C 调用方可以向扁平样式 TabBar 传入 `UITabBarItem`（docs/FlatDesign-StandardAppearance.md）：它们被转为扁平样式 item，不再崩溃。
      Swift 的带类型 `items` 传不了它们，因此通过 Objective-C selector 调用。
 */
final class CYLFlatDesignSystemItemsTests: XCTestCase {
    private func icon(_ color: UIColor) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    func testSystemTabBarItemsSetFromObjectiveCBecomeFlatDesignItems() throws {
        let setItems = NSSelectorFromString("cyl_flatDesignSetItems:")
        let systemItems = [
            UITabBarItem(title: "A", image: icon(.blue), selectedImage: icon(.red)),
            UITabBarItem(title: "B", image: icon(.green), selectedImage: icon(.yellow)),
        ]
        let bar = CYLFlatDesignTabBar()
        XCTAssertTrue(bar.responds(to: setItems))

        bar.perform(setItems, with: systemItems as NSArray)

        let converted = try XCTUnwrap(bar.items)
        XCTAssertEqual(converted.count, systemItems.count)
        XCTAssertEqual(bar.tabBarButtons.count, systemItems.count)
        for (item, systemItem) in zip(converted, systemItems) {
            XCTAssertEqual(item.title, systemItem.title)
            XCTAssertTrue(item.image === systemItem.image)
            XCTAssertTrue(item.selectedImage === systemItem.selectedImage)
        }

        let flatItems = [
            CYLFlatDesignTabBarItem(title: "C", image: icon(.blue)),
            CYLFlatDesignTabBarItem(title: "D", image: icon(.red)),
        ]
        bar.perform(setItems, with: flatItems as NSArray)

        let passed = try XCTUnwrap(bar.items)
        XCTAssertEqual(passed.count, flatItems.count)
        for (item, flatItem) in zip(passed, flatItems) {
            XCTAssertTrue(item === flatItem, "an all-FlatDesign array passes through unchanged")
        }
    }
}

/**
 [EN] A build without the FlatDesign subspec has none of the `cyl_flatDesign…` methods on `CYLTabBarController`. The test target
      has the subspec compiled in, so this subclass answers `responds(to:)` for them as such a build does.
 [CN] 不含扁平样式子库的构建中，`CYLTabBarController` 没有任何 `cyl_flatDesign…` 方法。测试目标编译了该子库，因此本子类对这些方法的
      `responds(to:)` 按这种构建回答。
 */
private final class CYLTabBarControllerWithoutFlatDesign: CYLTabBarController {
    override func responds(to aSelector: Selector!) -> Bool {
        if let aSelector, NSStringFromSelector(aSelector).hasPrefix("cyl_flatDesign") {
            return false
        }
        return super.responds(to: aSelector)
    }
}

/**
 [EN] The FlatDesign style set in code in a build without the subspec: the tabs set afterwards are still set up, in the default
      style, as with a configuration that asks for it (docs/Configuration-File.md, B10).
 [CN] 在不含扁平样式子库的构建中用代码设置扁平样式：之后设置的 Tab 仍按默认样式设置，与请求扁平样式的配置文件一致
      （docs/Configuration-File.md，B10）。
 */
@MainActor
final class CYLTabBarWithoutFlatDesignTests: XCTestCase {
    private let attributes: [[AnyHashable: Any]] = [[cylTabBarItemTitle: "A"], [cylTabBarItemTitle: "B"], [cylTabBarItemTitle: "C"]]

    private func makePages() -> [UIViewController] {
        (0..<3).map { _ in UIViewController() }
    }

    private func show(_ controller: UIViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        return window
    }

    private func assertTabs(_ pages: [UIViewController], of controller: CYLTabBarController,
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(controller.tabBarStyleType, .default, "FlatDesign is not taken", file: file, line: line)
        XCTAssertEqual(controller.viewControllers, pages, "the new pages are the tabs", file: file, line: line)
        XCTAssertTrue(pages.allSatisfy { $0.parent === controller }, "UIKit holds the pages", file: file, line: line)
        XCTAssertEqual(controller.tabBar.items?.compactMap { $0.title }, ["A", "B", "C"], file: file, line: line)
    }

    func testTabsReplacedAfterFlatDesignIsSetInCodeAreShown() {
        let controller = CYLTabBarControllerWithoutFlatDesign(viewControllers: makePages(), tabBarItemsAttributes: attributes,
                                                              styleType: .default, context: UUID().uuidString)
        let window = show(controller)
        defer { window.isHidden = true }

        controller.tabBarStyleType = .flatDesign
        let pages = makePages()
        controller.viewControllers = pages
        controller.view.layoutIfNeeded()

        assertTabs(pages, of: controller)
    }

    func testFirstTabsSetAfterFlatDesignIsSetInCodeAreShown() {
        let controller = CYLTabBarControllerWithoutFlatDesign(viewControllers: [], tabBarItemsAttributes: [],
                                                              styleType: .default, context: UUID().uuidString)
        controller.tabBarStyleType = .flatDesign
        controller.tabBarItemsAttributes = attributes
        let pages = makePages()
        controller.viewControllers = pages
        let window = show(controller)
        defer { window.isHidden = true }

        assertTabs(pages, of: controller)
    }

    func testFlatDesignIsStillTakenWithTheSubspec() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        let controller = CYLTabBarController(viewControllers: [], tabBarItemsAttributes: [],
                                             styleType: .default, context: UUID().uuidString)
        controller.tabBarStyleType = .flatDesign
        XCTAssertEqual(controller.tabBarStyleType, .flatDesign)
    }
}
