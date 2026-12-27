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
 [EN] Issue 904: the title of a raised FlatDesign plus button made from a configuration, almost as wide as the button, was cut
      along the rounded bottom corners of the button's content view. The test reads what is drawn: every view between the title
      and the plus button that clips must show the four corners of the title, its rounded corners included.
 [CN] Issue 904：由配置生成的扁平样式凸起 PlusButton，标题几乎与按钮同宽时，会沿按钮内容视图底部的圆角被裁掉。测试检查实际绘制结果：标题与
      PlusButton 之间每个会裁剪的视图都必须显示标题的四个角（包括它的圆角区域）。
 */
final class CYLFlatDesignPlusButtonTitleClipTests: XCTestCase {
    private var window: UIWindow?

    override func tearDown() {
        window?.isHidden = true
        window = nil
        super.tearDown()
    }

    func testAPlusButtonTitleAsWideAsTheButtonIsShownWhole() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("The rounded content view comes from cornerConfiguration, iOS 26")
        }
        let plusButton = try laidOutPlusButton(title: "Search bar")
        let titleLabel = try XCTUnwrap(plusButton.titleLabel)
        // [EN] Preconditions: without them a pass would prove nothing. [CN] 前置条件：不满足时即使通过也说明不了问题。
        XCTAssertGreaterThan(titleLabel.bounds.width, plusButton.bounds.width - 4, "the title is almost as wide as the button")
        let content = try XCTUnwrap(titleLabel.superview)
        XCTAssertGreaterThan(content.effectiveRadius(corner: .bottomLeft), 0, "the content view has rounded corners")

        assertTitleIsShownWhole(plusButton, "at first")
        plusButton.isSelected = true
        layOut(plusButton)
        assertTitleIsShownWhole(plusButton, "selected")
        plusButton.isSelected = false
        layOut(plusButton)
        assertTitleIsShownWhole(plusButton, "unselected again")
        // [EN] The check runs on every layout, not only when the title moves. [CN] 每次布局都检查，而不只是在标题移动时。
        content.clipsToBounds = true
        layOut(plusButton)
        assertTitleIsShownWhole(plusButton, "after the clip was turned on again")
    }

    func testAPlusButtonTitleThatIsNotAlignedIsShownWholeToo() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("The rounded content view comes from cornerConfiguration, iOS 26")
        }
        let plusButton = try laidOutPlusButton(title: "Search bar", alignsTitle: false)
        let titleLabel = try XCTUnwrap(plusButton.titleLabel)
        XCTAssertGreaterThan(titleLabel.bounds.width, plusButton.bounds.width - 4, "the title is almost as wide as the button")
        XCTAssertGreaterThan(try XCTUnwrap(titleLabel.superview).effectiveRadius(corner: .bottomLeft), 0,
                             "the content view has rounded corners")
        assertTitleIsShownWhole(plusButton, "not aligned")
    }

    func testAShortPlusButtonTitleKeepsTheContentViewClipping() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("The rounded content view comes from cornerConfiguration, iOS 26")
        }
        let plusButton = try laidOutPlusButton(title: "Go")
        let content = try XCTUnwrap(plusButton.titleLabel?.superview)
        XCTAssertTrue(content !== plusButton, "the title sits in the configuration's content view")
        XCTAssertTrue(content.clipsToBounds, "nothing is cut, so the clip stays")
        assertTitleIsShownWhole(plusButton, "short title")
    }

    private func laidOutPlusButton(title: String, alignsTitle: Bool = true) throws -> UIButton {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        let context = UUID().uuidString
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: title, cylTabBarItemImage: image(side: 55),
                                                cylPlusButtonImageSize: "{55, 55}", cylPlusButtonAlignsTitle: alignsTitle],
                                   action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = [
            [cylTabBarItemTitle: "A", cylTabBarItemImage: image(side: 24)],
            [cylTabBarItemTitle: "B", cylTabBarItemImage: image(side: 24)],
        ]
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        self.window = window
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        var queue: [UIView] = [controller.view]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            if let plusButton = next as? CYLPlusButton {
                layOut(plusButton)
                return plusButton
            }
            queue.append(contentsOf: next.subviews)
        }
        return try XCTUnwrap(nil as UIButton?, "the bar shows the registered plus button")
    }

    /** [EN] Two passes with the run loop between them: the title is aligned after the tab titles are laid out. [CN] 布局两次，中间运行一次 run loop。 */
    private func layOut(_ plusButton: UIButton) {
        for _ in 0..<2 {
            plusButton.setNeedsLayout()
            plusButton.layer.setNeedsLayout()
            window?.layoutIfNeeded()
            plusButton.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
    }

    @available(iOS 26.0, *)
    private func assertTitleIsShownWhole(_ plusButton: UIButton, _ moment: String, file: StaticString = #filePath, line: UInt = #line) {
        guard let titleLabel = plusButton.titleLabel, !(titleLabel.text ?? "").isEmpty else {
            return XCTFail("the plus button shows its title (\(moment))", file: file, line: line)
        }
        var view = titleLabel.superview
        while let container = view {
            if container.clipsToBounds || container.layer.mask != nil {
                XCTAssertNil(container.layer.mask, "no mask expected (\(moment))", file: file, line: line)
                let frame = titleLabel.convert(titleLabel.bounds, to: container).insetBy(dx: 0.25, dy: 0.25)
                let radius = max(container.layer.cornerRadius, container.effectiveRadius(corner: .bottomLeft),
                                 container.effectiveRadius(corner: .bottomRight))
                let shown = UIBezierPath(roundedRect: container.bounds, cornerRadius: radius)
                for point in [CGPoint(x: frame.minX, y: frame.minY), CGPoint(x: frame.maxX, y: frame.minY),
                              CGPoint(x: frame.minX, y: frame.maxY), CGPoint(x: frame.maxX, y: frame.maxY)] {
                    XCTAssertTrue(shown.contains(point),
                                  "title corner \(point) is cut by \(type(of: container)) \(container.bounds), radius \(radius) (\(moment))",
                                  file: file, line: line)
                }
            }
            if container === plusButton {
                break
            }
            view = container.superview
        }
    }

    private func image(side: CGFloat) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            UIColor.blue.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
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
