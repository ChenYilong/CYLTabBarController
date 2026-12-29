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
 [EN] The title under a raised plus button stays whole (CYLSearchViewController pull request 107): a container that clips the title with
      a rounded bottom corner cut its first and last letters, though the title was inside the container's rectangle.
 [CN] 凸起 PlusButton 下方的标题保持完整（CYLSearchViewController 的 PR 107）：标题虽在容器矩形内，但容器以圆角裁剪时首尾字母被切掉。
 */
final class CYLFlatDesignPlusButtonTitleTests: XCTestCase {
    private var windows: [UIWindow] = []
    private var contexts: [String] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        contexts.forEach { CYLPlusButton.remove(forTabBarContext: $0) }
        contexts = []
        super.tearDown()
    }

    private func icon() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }
    }

    private func settle(_ view: UIView) {
        for _ in 0..<3 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        }
    }

    private func flatDesignPlusButton(titled title: String) throws -> CYLPlusButton {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        let context = UUID().uuidString
        contexts.append(context)
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: title, cylTabBarItemImage: icon()], action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = [
            [cylTabBarItemTitle: "A", cylTabBarItemImage: icon()],
            [cylTabBarItemTitle: "B", cylTabBarItemImage: icon()],
        ]
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller.view)
        return try XCTUnwrap(CYLPlusButton(forTabBarContext: context))
    }

    /// [EN] Puts the title in a clipping box of the test's own around its line, then runs the plus button's title alignment.
    ///      `raise` starts the title that far above its line (0: already on it). [CN] 把标题放进测试自建的裁剪容器（围绕其所在线），再执行
    ///      PlusButton 的标题对齐。`raise` 为标题起始时高出该线的距离（0：已在线上）。
    private func alignInsideBox(title: String, raise: CGFloat, cornerRadius: CGFloat) throws -> (box: UIView, label: UILabel) {
        let align = NSSelectorFromString("cyl_plusButtonLayoutSublayers")
        let button = try flatDesignPlusButton(titled: title)
        _ = button.perform(align)
        let label = try XCTUnwrap(button.titleLabel)
        XCTAssertEqual(label.text, title)
        XCTAssertGreaterThanOrEqual(label.bounds.width, label.intrinsicContentSize.width - 1, "the label is as wide as its text")
        let container = try XCTUnwrap(label.superview)
        // [EN] In the CI log: how UIKit rounds the containers the real title is in. [CN] 写入 CI 日志：UIKit 如何给真实标题所在的容器做圆角。
        var real: UIView? = container
        while let view = real {
            print("plus title container: \(type(of: view)) \(view.frame.size) clips \(view.clipsToBounds) \(radii(of: view))")
            real = view === button ? nil : view.superview
        }
        let onLine = label.center
        let frame = label.frame
        let box = UIView(frame: frame.union(frame.offsetBy(dx: 0, dy: -raise)).insetBy(dx: -1, dy: -1))
        container.addSubview(box)
        box.addSubview(label)
        button.layoutIfNeeded()
        if label.superview !== box {
            box.addSubview(label)
        }
        label.center = box.convert(CGPoint(x: onLine.x, y: onLine.y - raise), from: container)
        box.layer.cornerRadius = cornerRadius
        box.clipsToBounds = true
        _ = button.perform(align)
        XCTAssertTrue(label.superview === box, "UIKit left the title in the test's box, so the box's clip is the one under test")
        XCTAssertEqual(box.convert(label.center, to: container).y, onLine.y, accuracy: 0.6, "the title is on the tab titles' line")
        XCTAssertTrue(box.bounds.contains(label.frame), "inside the box's rectangle, so only a corner can cut it")
        return (box, label)
    }

    private func radii(of view: UIView) -> String {
        var text = "layer radius \(view.layer.cornerRadius)"
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            text += ", effective \(view.effectiveRadius(corner: .bottomLeft))"
        }
        #endif
        return text
    }

    private let titles = ["Publish a new post", "منشور جديد", "gjpqy"]

    func testARoundedContainerDoesNotCutATitleAlreadyOnTheTabTitlesLine() throws {
        for title in titles {
            let result = try alignInsideBox(title: title, raise: 0, cornerRadius: 17)
            XCTAssertFalse(result.box.clipsToBounds, "rounded corners would cut '\(title)'")
        }
    }

    func testARoundedContainerDoesNotCutATitleMovedToTheTabTitlesLine() throws {
        for title in titles {
            let result = try alignInsideBox(title: title, raise: 12, cornerRadius: 17)
            XCTAssertFalse(result.box.clipsToBounds, "rounded corners would cut '\(title)'")
        }
    }

    func testAContainerThatShowsTheWholeTitleKeepsClipping() throws {
        let result = try alignInsideBox(title: "gjpqy", raise: 0, cornerRadius: 0)
        XCTAssertTrue(result.box.clipsToBounds, "a square container keeps its clip; \(radii(of: result.box))")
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
