//
//  CYLConfigurationBadgesTests.swift
//  CYLTabBarControllerTests
//
//  [EN] Badges from a configuration (PR #813, step 4; docs/Configuration-File.md, "Setting badges at initialization", rules (1)-(7)):
//       `CYLTabBarItemBadgeValue`, `CYLTabBarItemBadgeAttributes` (on a tab and in `CYLTabBarControllerPlusButton`),
//       `CYLTabBarControllerBadgeAnimationType`, and the skin keys `CYLTabBarItemBadgeBackgroundColor` /
//       `CYLTabBarItemBadgePositionAdjustment`. The key names are written as strings on purpose: they are the same on every platform.
//  [CN] 配置中的角标（PR #813 第 4 步；docs/Configuration-File.md「初始化时指定角标」规则 (1)-(7)）。键名特意写成字符串：所有平台相同。
//

import UIKit
import XCTest
@testable import CYLTabBarController

final class CYLConfigurationBadgesTests: XCTestCase {

    private let badgeValue = "CYLTabBarItemBadgeValue"
    private let badgeAttributes = "CYLTabBarItemBadgeAttributes"
    private let badgeAnimationType = "CYLTabBarControllerBadgeAnimationType"
    private let skinBadgeColor = "CYLTabBarItemBadgeBackgroundColor"
    private let skinBadgeOffset = "CYLTabBarItemBadgePositionAdjustment"

    private var windows: [UIWindow] = []

    private let icon = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { _ in
        UIColor.systemGray.setFill()
        UIBezierPath(roundedRect: CGRect(x: 2, y: 2, width: 20, height: 20), cornerRadius: 5).fill()
    }

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows.removeAll()
        super.tearDown()
    }

    // MARK: Helpers

    private func tab(_ title: String, _ extra: [String: Any] = [:]) -> [String: Any] {
        // [EN] With an icon, as real tabs: the badge sits on the icon. [CN] 与真实 Tab 一样带图标：角标位于图标上。
        var item: [String: Any] = [cylTabBarItemTitle: title, cylTabBarItemIdentifier: title.lowercased(), cylTabBarItemImage: icon]
        item.merge(extra) { $1 }
        return item
    }

    /// [EN] A controller from `configuration` (pages from code, one per tab unless given), shown in a window and laid out.
    private func shown(_ configuration: [String: Any], pages: Int? = nil) -> CYLTabBarController {
        var configuration = configuration
        if configuration[cylTabBarControllerViewControllers] == nil {
            let count = pages ?? ((configuration[cylTabBarControllerTabBarItemsAttributes] as? [Any])?.count ?? 0)
            configuration[cylTabBarControllerViewControllers] = (0..<count).map { _ in UIViewController() }
        }
        if configuration[cylTabBarControllerContext] == nil {
            configuration[cylTabBarControllerContext] = UUID().uuidString
        }
        let controller = CYLTabBarController(configuration: configuration)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller)
        return controller
    }

    /// [EN] Lays out, then runs the run loop until `condition` holds, for at most `timeout` seconds (a fixed pause is too short in a loaded run).
    /// [CN] 先布局，再运行 RunLoop 直到 `condition` 成立，最多 `timeout` 秒（负载高时固定等待太短）。
    private func settle(_ controller: UIViewController, until condition: () -> Bool, timeout: TimeInterval = 8) {
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        let deadline = Date(timeIntervalSinceNow: timeout)
        while !condition() && Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
            controller.view.layoutIfNeeded()
        }
    }

    private func settle(_ controller: UIViewController, _ seconds: TimeInterval = 1.2) {
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    /// [EN] The view that holds the badge of a page's tab. [CN] 承载页面所在 Tab 角标的视图。
    private func host(_ page: UIViewController) -> UIView? {
        var host = page.cyl_getActualBadgeSuperView()
        if let item = host as? UITabBarItem {
            host = item.cyl_getActualBadgeSuperView()
        }
        return host as? UIView
    }

    /// [EN] The shown badge text of a page's tab: "" for a dot, nil without a badge. [CN] 页面所在 Tab 显示的角标文字：红点为 ""，无角标为 nil。
    private func badgeText(_ controller: CYLTabBarController, _ index: Int) -> String? {
        guard let page = controller.viewControllers?[index], let host = host(page) else { return nil }
        // [EN] The badge sits on the button, its icon or (a tab without an icon) its title: any visible badge view inside the button.
        // [CN] 角标位于按钮、其图标或（无图标的 Tab）其标题上：按钮内任意可见的角标视图。
        return visibleBadges(in: host).first?.text
    }

    private func visibleBadges(in view: UIView) -> [UIView & CYLBadgeTextDisplaying] {
        var found: [UIView & CYLBadgeTextDisplaying] = []
        if let badge = view.cyl_badge, !badge.isHidden, badge.alpha > 0.01, badge.superview != nil {
            found.append(badge)
        }
        for subview in view.subviews where !subview.isHidden {
            found += visibleBadges(in: subview)
        }
        return found
    }


    private func hex(_ color: UIColor?) -> String? {
        guard let color else { return nil }
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }

    // MARK: Rule (1): the value replaces the style's `value`, the style stays

    func testAFileGivesADotATextAndItsStyle() throws {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [
            tab("Home", [badgeValue: "dot"]),
            tab("Message", [badgeValue: "12", badgeAttributes: ["value": "7", "color": "#FF3B30", "textColor": "#00FF00", "maximumNumber": 99]]),
            tab("Me"),
        ]])
        XCTAssertEqual(badgeText(controller, 0), "", "a dot")
        XCTAssertEqual(badgeText(controller, 1), "12", "the value replaces the style's value")
        XCTAssertNil(badgeText(controller, 2), "no key, no badge")
        let message = try XCTUnwrap(host(controller.viewControllers![1]))
        XCTAssertEqual(hex(message.cyl_badgeBackgroundColor), "#FF3B30", "the style's color")
        XCTAssertEqual(hex(message.cyl_badgeTextColor), "#00FF00", "a style key beyond color, radius and offset reaches the tab")
        XCTAssertEqual(message.cyl_badgeMaximumBadgeNumber, 99, "maximumNumber reaches the tab")
    }

    func testTheStylesValueAloneShowsTheBadge() {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [tab("A", [badgeAttributes: ["value": "4"]]), tab("B")]])
        XCTAssertEqual(badgeText(controller, 0), "4")
    }

    // MARK: Rule (2): a number becomes a string

    func testNumbersBecomeStringsWithoutAFraction() {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [
            tab("A", [badgeValue: NSNumber(value: 5)]), tab("B", [badgeValue: NSNumber(value: 5.0)]), tab("C", [badgeValue: NSNumber(value: 2.5)]),
        ]])
        XCTAssertEqual(badgeText(controller, 0), "5")
        XCTAssertEqual(badgeText(controller, 1), "5", "never 5.0")
        XCTAssertEqual(badgeText(controller, 2), "2.5")
    }

    func testRemoteConfigKeepsABadgeTextAString() throws {
        let items = #"[{"CYLTabBarItemTitle":"Messages","CYLTabBarItemBadgeValue":"12"},{"CYLTabBarItemTitle":"Profile","CYLTabBarItemBadgeValue":5}]"#
        let configuration = try CYLTabBarController.configuration(withRemoteConfigValues: [cylTabBarControllerTabBarItemsAttributes: items])
        let parsed = try XCTUnwrap(configuration[cylTabBarControllerTabBarItemsAttributes] as? [[String: Any]])
        XCTAssertEqual(parsed[0][badgeValue] as? String, "12", "a text stays a string")
        let controller = shown(configuration)
        XCTAssertEqual(badgeText(controller, 0), "12")
        XCTAssertEqual(badgeText(controller, 1), "5")
    }

    // MARK: Rule (3): the badge belongs to the item, not to an index

    func testALeftOutTabDoesNotMoveBadgesToItsNeighbours() {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [
            tab("Android", [cylTabBarItemPlatforms: ["android"], badgeValue: "1"]),
            tab("B", [badgeValue: "2"]),
            tab("Later", [cylTabBarItemMinimumAppVersion: "999.0.0", badgeValue: "3"]),
            tab("D", [badgeValue: "4"]),
        ]])
        XCTAssertEqual(controller.viewControllers?.count, 2, "two tabs are left out")
        XCTAssertEqual(badgeText(controller, 0), "2")
        XCTAssertEqual(badgeText(controller, 1), "4")
    }

    // MARK: Rule (5): what the app does at run time wins

    func testABadgeTheAppChangesIsNotRestoredByASkinSwitchOrAnUpdate() throws {
        let manager = UUID().uuidString
        let controller = shown([
            cylTabBarControllerThemeManagerName: manager,
            cylTabBarControllerThemes: ["light": ["accent": "#FF0000"], "dark": ["accent": "#0000FF"]],
            cylTabBarControllerThemeIdentifier: "light",
            cylTabBarControllerTabBarItemsAttributes: [
                tab("A", [badgeValue: "3", cylTabBarItemTitleColor: "@accent"]), tab("B", [badgeValue: "dot"]),
            ],
        ])
        XCTAssertEqual(badgeText(controller, 0), "3")
        controller.viewControllers?[0].cyl_showBadgeValue("9", animationType: .none)
        controller.viewControllers?[1].cyl_clearBadge()
        switchSkin(controller, manager: manager, to: "dark")
        settle(controller)
        XCTAssertEqual(badgeText(controller, 0), "9", "a skin switch keeps the app's value")
        XCTAssertNil(badgeText(controller, 1), "a skin switch keeps the app's clear")
        controller.updateTabBarItem(at: 0, attributes: [cylTabBarItemTitle: "A2"])
        settle(controller)
        XCTAssertEqual(badgeText(controller, 0), "9", "an update of another attribute keeps the app's value")
    }

    func testAnUpdateWithABadgeKeyShowsIt() {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [tab("A", [badgeValue: "3"]), tab("B")]])
        controller.updateTabBarItem(at: 1, attributes: [badgeValue: "new"])
        settle(controller)
        XCTAssertEqual(badgeText(controller, 1), "new", "an explicit update with a badge key is a change")
        XCTAssertEqual(badgeText(controller, 0), "3")
    }

    // MARK: Rule (6): a tab under "More" keeps its badge

    func testATabUnderMoreKeepsItsBadgeOnItsItem() {
        let items = (0..<7).map { tab("T\($0)", $0 == 6 ? [badgeValue: "6"] : [:]) }
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: items])
        XCTAssertEqual(controller.viewControllers?.count, 7)
        XCTAssertEqual(controller.viewControllers?[6].tabBarItem.badgeValue, "6", "the More list shows the item's badge")
        for index in 0..<5 {
            XCTAssertNil(badgeText(controller, index), "no badge lands on a visible tab \(index)")
        }
    }

    // MARK: Rule (7): an invalid style value is ignored

    func testInvalidStyleValuesAreIgnoredAndTheBarIsBuilt() throws {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [
            tab("A", [badgeValue: "3", badgeAttributes: ["color": "red-ish", "maximumNumber": "many", "centerOffset": 5, "radius": ["x"]]]),
            tab("B", [badgeValue: ["not", "a", "text"]]),
            tab("C", [badgeAttributes: "not a dictionary"]),
        ]])
        XCTAssertEqual(controller.viewControllers?.count, 3, "the tab bar is built")
        XCTAssertEqual(badgeText(controller, 0), "3", "the value shows with the valid parts")
        XCTAssertNil(badgeText(controller, 1), "an invalid value shows nothing")
        XCTAssertNil(badgeText(controller, 2))
    }

    // MARK: The plus button

    func testThePlusButtonTakesTheSameTwoKeys() throws {
        let context = UUID().uuidString
        let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { _ in
            UIColor.systemBlue.setFill()
            UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 40, height: 40)).fill()
        }
        _ = shown([
            cylTabBarControllerContext: context,
            cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post", cylTabBarItemImage: image, badgeValue: "new", badgeAttributes: ["color": "#00FF00"]],
            cylTabBarControllerTabBarItemsAttributes: [tab("A"), tab("B")],
        ])
        let plusButton = try XCTUnwrap(CYLPlusButton(forTabBarContext: context))
        XCTAssertTrue(plusButton.cyl_isShowBadge(), "the plus button shows its badge")
        XCTAssertEqual(plusButton.cyl_badge?.text, "new")
        XCTAssertEqual(hex(plusButton.cyl_badgeBackgroundColor), "#00FF00")
    }

    // MARK: The animation type

    func testTheTopLevelAnimationTypeAndAnItemsOwnAnimation() throws {
        let controller = shown([
            badgeAnimationType: "shake",
            cylTabBarControllerTabBarItemsAttributes: [
                tab("A", [badgeValue: "1"]), tab("B", [badgeValue: "2", badgeAttributes: ["animation": "none"]]),
                tab("C", [badgeValue: "3", badgeAttributes: ["animation": "bounce"]]),
            ],
        ])
        XCTAssertEqual(try XCTUnwrap(host(controller.viewControllers![0])).cyl_badgeAnimationType, .shake, "the bar's animation")
        XCTAssertEqual(try XCTUnwrap(host(controller.viewControllers![1])).cyl_badgeAnimationType, .none, "an item's own animation wins")
        XCTAssertEqual(try XCTUnwrap(host(controller.viewControllers![2])).cyl_badgeAnimationType, .bounce)
    }

    func testAnUnknownAnimationTypeIsIgnored() {
        let controller = shown([badgeAnimationType: "wobble", cylTabBarControllerTabBarItemsAttributes: [tab("A", [badgeValue: "1"]), tab("B")]])
        XCTAssertEqual(badgeText(controller, 0), "1")
        XCTAssertEqual(host(controller.viewControllers![0])?.cyl_badgeAnimationType, CYLBadgeAnimationType.none)
    }

    /// [EN] A skin switch delivered by hand, as in CYLThemeTests: this target has no host app.
    /// [CN] 手动发送换肤，与 CYLThemeTests 一致：该测试 target 没有宿主 App。
    private func switchSkin(_ controller: CYLTabBarController, manager name: String, to identifier: String) {
        let manager = CYLThemeManagerCenter.themeManager(withName: name as NSString)
        manager.currentThemeIdentifier = identifier as NSString
        controller.cyl_themeDidChange(by: manager, identifier: identifier as NSString, theme: manager.currentTheme)
    }

    // MARK: The skin keys

    /// [EN] With skins, iOS 27 makes the tab buttons early, 54 x 0 points outside a window: the badges must wait until the
    ///      buttons are placed, or they are lost.
    /// [CN] 配置了皮肤时，iOS 27 会提前在窗口外创建 54 x 0 的 Tab 按钮：角标必须等到按钮放置好才能显示，否则会丢失。
    func testBadgesAreShownWithSkins() {
        let controller = shown([
            cylTabBarControllerThemeManagerName: UUID().uuidString,
            cylTabBarControllerThemes: ["light": [skinBadgeColor: "#00FF00"]],
            cylTabBarControllerThemeIdentifier: "light",
            cylTabBarControllerTabBarItemsAttributes: [tab("A", [badgeValue: "1"]), tab("B", [badgeValue: "2"])],
        ])
        XCTAssertEqual(badgeText(controller, 0), "1")
        XCTAssertEqual(badgeText(controller, 1), "2")
    }

    /// [EN] Without a window the tab buttons are not placed: the call returns, the block waits, and it runs once after the
    ///      controller is on screen, also with a hidden tab bar.
    /// [CN] 没有窗口时 Tab 按钮尚未放置：调用直接返回，block 等待，控制器显示后执行一次，TabBar 隐藏时也一样。
    func testAReadyBlockWaitsForPlacedTabButtonsAndRunsOnce() {
        for (skins, hidden) in [(false, false), (true, false), (false, true), (true, true)] {
            let name = "skins \(skins), hidden bar \(hidden)"
            var configuration: [String: Any] = [
                cylTabBarControllerContext: UUID().uuidString,
                cylTabBarControllerViewControllers: [UIViewController(), UIViewController()],
                cylTabBarControllerTabBarItemsAttributes: [tab("A"), tab("B")],
            ]
            if skins {
                configuration[cylTabBarControllerThemeManagerName] = UUID().uuidString
                configuration[cylTabBarControllerThemes] = ["light": [skinBadgeColor: "#00FF00"]]
                configuration[cylTabBarControllerThemeIdentifier] = "light"
            }
            let controller = CYLTabBarController(configuration: configuration)
            var sizes: [[CGSize]] = []
            controller.perform(whenTabBarItemsReady: { ready in
                sizes.append((ready.viewControllers ?? []).compactMap { self.host($0)?.bounds.size })
            })
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
            XCTAssertEqual(sizes.count, 0, "\(name): without a window")
            controller.tabBar.isHidden = hidden
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            window.rootViewController = controller
            window.isHidden = false
            windows.append(window)
            settle(controller, until: { !sizes.isEmpty })
            settle(controller, 0.3)
            XCTAssertEqual(sizes.count, 1, "\(name): on screen")
            XCTAssertEqual(sizes.first?.count, 2, "\(name): one host per tab")
            XCTAssertTrue(sizes.first?.allSatisfy { $0.width > 10 && $0.height > 0 } == true, "\(name): \(sizes)")
        }
    }

    /// [EN] A badge host with a width and no height is not a placed tab button (iOS 27 shows this state, 54 x 0, outside a
    ///      window). Built on any iOS version with `cyl_replacementTabButton`: the block waits, and runs once the host has a
    ///      height.
    /// [CN] 有宽度没有高度的角标宿主不是已放置的 Tab 按钮（iOS 27 在窗口外出现这种状态：54 x 0）。用 `cyl_replacementTabButton` 可在任何
    ///      iOS 版本上构造该状态：block 等待，宿主有高度后才执行。
    func testAReadyBlockWaitsWhileTheBadgeHostHasNoHeight() {
        // [EN] Shown first: without a window `tabBar.items` is still nil and every block waits. [CN] 先显示：无窗口时 `tabBar.items` 仍为
        //      nil，所有 block 都会等待。
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [tab("A"), tab("B")]])
        let pages = controller.viewControllers ?? []
        guard pages.count == 2, controller.tabBar.items?.count == 2 else { return XCTFail("two tabs expected") }
        let buttons = pages.map { page -> UIControl in
            let button = UIControl(frame: CGRect(x: 0, y: 0, width: 54, height: 0))
            page.tabBarItem.cyl_replacementTabButton = button
            return button
        }
        let sizes = pages.compactMap { host($0)?.bounds.size }
        guard sizes == Array(repeating: CGSize(width: 54, height: 0), count: 2) else { return XCTFail("hosts are not 54 x 0: \(sizes)") }
        var runs = 0
        controller.perform(whenTabBarItemsReady: { _ in runs += 1 })
        XCTAssertEqual(runs, 0, "54 x 0 hosts")
        for button in buttons {
            button.frame.size.height = 49
            button.layoutIfNeeded()
        }
        controller.perform(whenTabBarItemsReady: { _ in runs += 1 })
        XCTAssertEqual(runs, 2, "54 x 49 hosts: the waiting block and the new one")
    }

    func testSkinBadgeColorAndOffsetUnderTheTabsOwnStyle() throws {
        let manager = UUID().uuidString
        let controller = shown([
            cylTabBarControllerThemeManagerName: manager,
            cylTabBarControllerThemes: [
                "light": [skinBadgeColor: "#00FF00", skinBadgeOffset: "{3, 4}"],
                "dark": [skinBadgeColor: "#0000FF", skinBadgeOffset: [5, 6]],
            ],
            cylTabBarControllerThemeIdentifier: "light",
            cylTabBarControllerTabBarItemsAttributes: [
                tab("A", [badgeValue: "1", badgeAttributes: ["color": "#FF0000", "centerOffset": "{1, 1}"]]), tab("B", [badgeValue: "2"]),
            ],
        ])
        let own = try XCTUnwrap(host(controller.viewControllers![0]))
        let skinned = try XCTUnwrap(host(controller.viewControllers![1]))
        XCTAssertEqual(hex(own.cyl_badgeBackgroundColor), "#FF0000", "the tab's own color wins")
        XCTAssertEqual(own.cyl_badgeCenterOffset, CGPoint(x: 1, y: 1), "the tab's own offset wins")
        let untouched = hex(CYLBadgeAppearance.global.backgroundColor)
        XCTAssertEqual(hex(skinned.cyl_badgeBackgroundColor), untouched, "a skin never colors a badge")
        XCTAssertEqual(skinned.cyl_badgeCenterOffset, CGPoint(x: 3, y: 4), "the skin's offset")
        switchSkin(controller, manager: manager, to: "dark")
        // [EN] Wait for the restyled badge instead of a fixed pause: a loaded full run can be slower than 1.2 s.
        // [CN] 等待角标完成重新着色，而不是固定等待：负载高的完整测试可能慢于 1.2 秒。
        settle(controller, until: {
            guard let page = controller.viewControllers?.dropFirst().first else { return false }
            return self.host(page)?.cyl_badgeCenterOffset == CGPoint(x: 5, y: 6)
        })
        let skinnedAfter = try XCTUnwrap(host(controller.viewControllers![1]))
        XCTAssertEqual(hex(skinnedAfter.cyl_badgeBackgroundColor), untouched, "nor does a skin switch")
        XCTAssertEqual(skinnedAfter.cyl_badgeCenterOffset, CGPoint(x: 5, y: 6))
        XCTAssertEqual(badgeText(controller, 1), "2", "and keeps its value")
        XCTAssertEqual(hex(try XCTUnwrap(host(controller.viewControllers![0])).cyl_badgeBackgroundColor), "#FF0000", "the own color still wins")
    }

    func testTopLevelSkinKeysWithoutSkins() throws {
        let controller = shown([
            skinBadgeColor: "#00FF00", skinBadgeOffset: [2, -2],
            cylTabBarControllerTabBarItemsAttributes: [tab("A", [badgeValue: "1"]), tab("B")],
        ])
        let host = try XCTUnwrap(host(controller.viewControllers![0]))
        XCTAssertEqual(hex(host.cyl_badgeBackgroundColor), hex(CYLBadgeAppearance.global.backgroundColor))
        XCTAssertEqual(host.cyl_badgeCenterOffset, CGPoint(x: 2, y: -2))
    }

    // MARK: Skins, tint and appearance never color a FlatDesign badge

    /// [EN] A FlatDesign tab bar with a shown badge "100" on its second tab. [CN] 第二个 Tab 带角标 "100" 的扁平样式 TabBar。
    private func flatBadge() throws -> (CYLTabBarController, UIView) {
        let controller = shown([cylTabBarControllerStyleType: "flatDesign", cylTabBarControllerTabBarItemsAttributes: [tab("A"), tab("B")]])
        XCTAssertTrue(controller.cyl_tabBar is CYLFlatDesignTabBar)
        let page = try XCTUnwrap(controller.viewControllers?[1])
        page.cyl_showBadgeValue("100", animationType: .none)
        settle(controller)
        return (controller, try XCTUnwrap(host(page)))
    }

    private func apply(_ theme: CYLDemoTheme, to controller: CYLTabBarController) {
        let manager = CYLThemeManagerCenter.themeManager(withName: UUID().uuidString as NSString)
        controller.cyl_themeDidChange(by: manager, identifier: theme.identifier as NSString, theme: theme)
        settle(controller)
    }

    func testSkinValueByNameDoesNotColorTheBadgeButALiteralStyleDoes() throws {
        let style: [String: Any] = ["color": "#00FF00", "textColor": "#0000FF"]
        let controller = shown([
            cylTabBarControllerThemeManagerName: UUID().uuidString,
            cylTabBarControllerThemes: ["light": ["alert": style]],
            cylTabBarControllerThemeIdentifier: "light",
            cylTabBarControllerTabBarItemsAttributes: [
                tab("A", [badgeValue: "1", cylTabBarItemBadgeAttributes: "@alert"]),
                tab("B", [badgeValue: "2", cylTabBarItemBadgeAttributes: style]),
                tab("C", [badgeValue: "3"]),
            ],
        ])
        let named = try XCTUnwrap(host(try XCTUnwrap(controller.viewControllers?[0])))
        let literal = try XCTUnwrap(host(try XCTUnwrap(controller.viewControllers?[1])))
        let plain = try XCTUnwrap(host(try XCTUnwrap(controller.viewControllers?[2])))
        XCTAssertEqual(badgeText(controller, 0), "1")
        XCTAssertEqual(hex(named.cyl_badgeBackgroundColor), hex(plain.cyl_badgeBackgroundColor))
        XCTAssertEqual(hex(named.cyl_badgeTextColor), hex(plain.cyl_badgeTextColor))
        XCTAssertEqual(hex(literal.cyl_badgeBackgroundColor), "#00FF00")
        XCTAssertEqual(hex(literal.cyl_badgeTextColor), "#0000FF")
    }

    func testTintedSkinColorsTabsButNotBadges() throws {
        let (controller, _) = try flatBadge()
        let skin = CYLDemoTheme("Tinted", tint: .white)
        let appearance = try XCTUnwrap(skin.cyl_tabBarAppearance(for: controller))
        let untouched = UITabBarAppearance()
        untouched.configureWithOpaqueBackground()
        let expected = hex(untouched.stackedLayoutAppearance.normal.badgeBackgroundColor)
        for item in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
            XCTAssertEqual(item.selected.iconColor, .white)
            XCTAssertEqual(item.selected.titleTextAttributes[.foregroundColor] as? UIColor, .white)
            XCTAssertEqual(hex(item.normal.badgeBackgroundColor), expected)
        }
    }

    func testEveryBuiltInSkinLeavesTheDefaultBadgeColors() throws {
        let (controller, badgeHost) = try flatBadge()
        let background = hex(badgeHost.cyl_badgeBackgroundColor)
        let text = hex(badgeHost.cyl_badgeTextColor)
        let page = try XCTUnwrap(controller.viewControllers?[1])
        for theme in CYLDemoThemes.all {
            // [EN] The network skin downloads its icons: a copy with the same colors and no URLs keeps the test offline.
            // [CN] 网络皮肤会下载图标：使用颜色相同、不含 URL 的副本，使测试可离线运行。
            let offline = theme.iconURLs.isEmpty && theme.plusButtonIconURLs.isEmpty
                ? theme : CYLDemoTheme(theme.identifier, tint: theme.tintColor, bar: theme.barColor, normal: theme.normalColor)
            apply(offline, to: controller)
            // [EN] A skin can rebuild the tab buttons: read the host again. [CN] 皮肤可能重建 Tab 按钮：重新读取宿主。
            let badgeHost = try XCTUnwrap(host(page), theme.identifier)
            XCTAssertEqual(hex(badgeHost.cyl_badgeBackgroundColor), background, theme.identifier)
            XCTAssertEqual(hex(badgeHost.cyl_badgeTextColor), text, theme.identifier)
            XCTAssertEqual(hex(visibleBadges(in: badgeHost).first?.backgroundColor), background, theme.identifier)
        }
    }

    func testAColorFromTheBadgeAPISurvivesASkin() throws {
        let (controller, badgeHost) = try flatBadge()
        let page = try XCTUnwrap(controller.viewControllers?[1])
        badgeHost.cyl_badgeBackgroundColor = .purple
        badgeHost.cyl_badgeTextColor = .yellow
        for name in ["Grapefruit", "Ocean"] {
            apply(try XCTUnwrap(CYLDemoThemes.all.first { $0.identifier == name }), to: controller)
            let badgeHost = try XCTUnwrap(host(page), name)
            XCTAssertEqual(hex(badgeHost.cyl_badgeBackgroundColor), hex(.purple), name)
            XCTAssertEqual(hex(badgeHost.cyl_badgeTextColor), hex(.yellow), name)
        }
    }

    func testTheAppearanceStillGivesTheBadgeFontAndOffsetButNoColor() throws {
        let (controller, badgeHost) = try flatBadge()
        let background = hex(badgeHost.cyl_badgeBackgroundColor)
        let text = hex(badgeHost.cyl_badgeTextColor)
        let font = UIFont.systemFont(ofSize: 13, weight: .heavy)
        let appearance = UITabBarAppearance()
        for state in [appearance.stackedLayoutAppearance.normal, appearance.stackedLayoutAppearance.selected] {
            state.badgeBackgroundColor = .white
            state.badgeTextAttributes = [.foregroundColor: UIColor.green, .font: font]
            state.badgePositionAdjustment = UIOffset(horizontal: 2, vertical: -2)
        }
        controller.tabBar.standardAppearance = appearance
        settle(controller)
        XCTAssertEqual(hex(badgeHost.cyl_badgeBackgroundColor), background)
        XCTAssertEqual(hex(badgeHost.cyl_badgeTextColor), text)
        XCTAssertEqual(badgeHost.cyl_badgeFont, font)
        XCTAssertEqual(badgeHost.cyl_badgeCenterOffset, CGPoint(x: 2, y: -2))
    }

    /// [EN] The skin key and a skin switch leave the badge's default color and a color set through the API alone; UIKit's own
    ///      badge color still follows a skin that sets it on the appearance.
    /// [CN] 皮肤键与换肤不改变角标的默认颜色和通过 API 设置的颜色；在 appearance 上设置角标颜色的皮肤仍决定 UIKit 自带角标的颜色。
    func testASkinSwitchKeepsBadgeColorsAndStillStylesTheUIKitBadge() throws {
        let manager = UUID().uuidString
        let controller = shown([
            cylTabBarControllerThemeManagerName: manager,
            cylTabBarControllerThemes: ["light": [skinBadgeColor: "#00FF00"], "dark": [skinBadgeColor: "#0000FF"]],
            cylTabBarControllerThemeIdentifier: "light",
            cylTabBarControllerTabBarItemsAttributes: [tab("A", [badgeValue: "1"]), tab("B", [badgeValue: "2"])],
        ])
        let untouched = hex(CYLBadgeAppearance.global.backgroundColor)
        let firstPage = try XCTUnwrap(controller.viewControllers?[0])
        let secondPage = try XCTUnwrap(controller.viewControllers?[1])
        try XCTUnwrap(host(secondPage)).cyl_badgeBackgroundColor = .purple
        switchSkin(controller, manager: manager, to: "dark")
        settle(controller)
        XCTAssertEqual(hex(try XCTUnwrap(host(firstPage)).cyl_badgeBackgroundColor), untouched)
        XCTAssertEqual(hex(try XCTUnwrap(host(secondPage)).cyl_badgeBackgroundColor), hex(.purple))

        let skin = try XCTUnwrap(CYLDemoThemes.all.first { $0.identifier == "Grapefruit" })
        controller.cyl_themeDidChange(by: CYLThemeManagerCenter.themeManager(withName: manager as NSString),
                                      identifier: skin.identifier as NSString, theme: skin)
        settle(controller)
        let untouchedAppearance = UITabBarAppearance()
        untouchedAppearance.configureWithOpaqueBackground()
        XCTAssertEqual(hex(controller.tabBar.standardAppearance.stackedLayoutAppearance.normal.badgeBackgroundColor),
                       hex(untouchedAppearance.stackedLayoutAppearance.normal.badgeBackgroundColor))
        XCTAssertEqual(hex(try XCTUnwrap(host(secondPage)).cyl_badgeBackgroundColor), hex(.purple))
    }

    // MARK: Protocol Buffers: map values are strings

    /// [EN] The shared samples in Protobuf text and binary: a `CYLTabBarItemBadgeAttributes { key: "color" value: "#FF9500" }` entry is
    ///      the style `{color: #FF9500}`, not `{key: color, value: #FF9500}` (found on Android, 2026-12-09).
    /// [CN] Protobuf 文本与二进制共享示例：`CYLTabBarItemBadgeAttributes { key: "color" value: "#FF9500" }` 条目即样式 `{color: #FF9500}`，
    ///      而不是 `{key: color, value: #FF9500}`（2026-12-09 在 Android 上发现）。
    func testTheProtobufSamplesGiveTheBadgeStyleAsADictionary() throws {
        let samples = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Example-Shared/Configurations")
        for name in ["cyl_tabbar_configuration.textproto", "cyl_tabbar_configuration.binpb"] {
            let file = try CYLTabBarConfigurationParser.dictionary(withContentsOfFile: samples.appendingPathComponent(name).path)
            let items = try XCTUnwrap(file[cylTabBarControllerTabBarItemsAttributes] as? [[String: Any]], name)
            // [EN] Titles and badge keys only: the samples' images and pages belong to the examples. [CN] 只取标题与角标键：示例的图片与页面属于示例工程。
            let tabs = items.map { item in
                tab(item[cylTabBarItemTitle] as? String ?? "Tab",
                    item.filter { $0.key == badgeValue || $0.key == badgeAttributes })
            }
            let controller = shown([cylTabBarControllerTabBarItemsAttributes: tabs])
            let titles = items.map { $0[cylTabBarItemTitle] as? String }
            let discover = try XCTUnwrap(titles.firstIndex(of: "Discover"), name)
            XCTAssertEqual(hex(try XCTUnwrap(host(controller.viewControllers![discover])).cyl_badgeBackgroundColor), "#FF9500", name)
            XCTAssertEqual(badgeText(controller, discover), "NEW", name)
            if let message = titles.firstIndex(of: "Message") { XCTAssertEqual(badgeText(controller, message), "99+", name) }
            if let me = titles.firstIndex(of: "Me") { XCTAssertEqual(badgeText(controller, me), "", "\(name): a dot") }
        }
    }

    func testStringValuesOfAProtobufMap() throws {
        let controller = shown([cylTabBarControllerTabBarItemsAttributes: [
            tab("A", [badgeValue: "120", badgeAttributes: ["maximumNumber": "99", "respectsReduceMotion": "false", "radius": "6"]]), tab("B"),
        ]])
        let host = try XCTUnwrap(host(controller.viewControllers![0]))
        XCTAssertEqual(host.cyl_badgeMaximumBadgeNumber, 99)
        XCTAssertFalse(host.cyl_badgeRespectsReduceMotion, "\"false\" from a string map")
        XCTAssertEqual(host.cyl_badgeRadius, 6)
    }
}
