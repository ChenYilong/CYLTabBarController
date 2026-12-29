//
//  CYLTabBarSwipeTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
@testable import CYLTabBarController

/// [EN] Records the callbacks of a selection and refuses the pages in `refused`.
/// [CN] 记录选中时的回调，并拒绝 `refused` 中的页面。
private final class CYLSwipeRecorder: NSObject, CYLTabBarControllerDelegate {
    var controls: [UIControl] = []
    var selected: [UIViewController] = []
    var refused: [UIViewController] = []

    func reset() {
        controls = []
        selected = []
    }

    @objc(tabBarController:didSelectControl:)
    func tabBarController(_: CYLTabBarController, didSelect control: UIControl) {
        controls.append(control)
    }

    func tabBarController(_: UITabBarController, didSelect viewController: UIViewController) {
        selected.append(viewController)
    }

    func tabBarController(_: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        !refused.contains { $0 === viewController }
    }
}

/// [EN] The page swipe's pan as it ends, with the translation and velocity a test gives it (a test cannot touch the screen).
/// [CN] 结束时的页面滑动手势，位移与速度由测试给定（测试无法触摸屏幕）。
private final class CYLEndedSwipe: CYLTabBarSwipeGestureRecognizer {
    var pan = CGPoint.zero

    override var state: UIGestureRecognizer.State {
        get { .ended }
        set {}
    }

    override func translation(in _: UIView?) -> CGPoint { pan }

    override func velocity(in _: UIView?) -> CGPoint { CGPoint(x: pan.x * 10, y: pan.y * 10) }
}

/// [EN] The plus button of a test controller: none, a button only, or a button with the page named "plus".
/// [CN] 测试控制器的 PlusButton：无、仅按钮，或带名为 "plus" 页面的按钮。
private enum CYLSwipeTestPlus {
    case none, buttonOnly, withPage
}

/**
 [EN] The page swipe (`cyl_swipeToSwitchTabEnabled`, docs/Tab-Interactions.md). The pages are looked up by name, so the
      tests hold with and without a placeholder slot for the plus button. The log says which styles ran.
 [CN] 页面左右滑动（`cyl_swipeToSwitchTabEnabled`，docs/Tab-Interactions.md）。页面按名称查找，因此无论 PlusButton 是否占一个占位位置
      测试都成立。日志记录实际运行了哪些样式。
 */
final class CYLTabBarSwipeTests: XCTestCase {
    private typealias PageBlock = @convention(block) (String, [String: Any]) -> UIViewController?

    private var window: UIWindow?
    private var contexts: [String] = []
    private var animationsWereEnabled = true
    private let styles: [CYLTabBarStyleType] = [.default, .flatDesign]

    /// [EN] This test bundle has no host app, and there a tab transition of iOS 26 never ends: a plain `UITabBarController`
    ///      still has its `transitionCoordinator` seconds later (in an app it ends), so every later swipe would be refused.
    ///      Without animations UIKit ends it at once.
    /// [CN] 本测试包没有宿主 App，在这种环境下 iOS 26 的 Tab 转场永远不会结束：普通的 `UITabBarController` 数秒后仍有
    ///      `transitionCoordinator`（在 App 中会结束），之后的每次滑动都会被拒绝。关闭动画后 UIKit 立即结束转场。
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

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    /// [EN] Spins the run loop until `condition` holds, for at most 5 seconds. [CN] 运行 RunLoop 直到 `condition` 成立，最多 5 秒。
    private func wait(until condition: () -> Bool) {
        let deadline = Date(timeIntervalSinceNow: 5)
        while !condition() && deadline.timeIntervalSinceNow > 0 {
            spin(0.05)
        }
    }

    /// [EN] Lets a switch, and a slide, finish. A swipe is refused while either runs, so one that does not end fails here.
    /// [CN] 等一次切换及其滑动动画结束。两者任一进行中滑动都会被拒绝，因此结束不了时在这里直接失败。
    private func settle(_ controller: CYLTabBarController, file: StaticString = #filePath, line: UInt = #line) {
        spin(0.45)
        wait { controller.transitionCoordinator == nil && !controller.cylInteraction.isSwitchingToAdjacentTab }
        XCTAssertNil(controller.transitionCoordinator, "a tab transition is still running", file: file, line: line)
        XCTAssertFalse(controller.cylInteraction.isSwitchingToAdjacentTab, "the slide is still running", file: file, line: line)
    }

    private func show(_ controller: CYLTabBarController) {
        window?.isHidden = true
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        window.layoutIfNeeded()
        spin(0.8)
    }

    /// [EN] A controller with one page per name. [CN] 每个名称对应一个页面的控制器。
    private func makeController(_ style: CYLTabBarStyleType, _ names: [String],
                                plus: CYLSwipeTestPlus = .none,
                                navigation: Set<String> = []) -> (CYLTabBarController, [String: UIViewController]) {
        let context = UUID().uuidString
        contexts.append(context)
        var pages: [String: UIViewController] = [:]
        (plus == .withPage ? names + ["plus"] : names).forEach {
            pages[$0] = navigation.contains($0) ? UINavigationController(rootViewController: UIViewController()) : UIViewController()
        }
        let resolver: PageBlock = { name, _ in pages[name] }
        var configuration: [String: Any] = [
            cylTabBarControllerContext: context,
            cylTabBarControllerStyleType: NSNumber(value: style.rawValue),
            cylTabBarControllerTabBarItemsAttributes: names.map {
                [cylTabBarItemTitle: $0, cylTabBarItemPageIdentifier: $0, cylTabBarItemIdentifier: $0]
            },
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver]
        ]
        if plus != .none {
            let image = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image {
                $0.fill(CGRect(x: 0, y: 0, width: 24, height: 24))
            }
            var plusButton: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: image]
            if plus == .withPage {
                plusButton[cylTabBarItemPageIdentifier] = "plus"
            }
            configuration[cylTabBarControllerPlusButton] = plusButton
        }
        let controller = CYLTabBarController(configuration: configuration)
        show(controller)
        XCTAssertEqual(controller.tabBarStyleType, style)
        NSLog("swipe test: style %ld, Liquid Glass %d", style.rawValue, CYLConstants.isLiquidGlassActive() ? 1 : 0)
        return (controller, pages)
    }

    /// [EN] Ends a pan of `translation` across the page, as the finger lifting does. [CN] 结束一次横向位移为 `translation` 的页面拖动。
    private func pan(_ controller: CYLTabBarController, _ translation: CGPoint) throws {
        controller.cyl_swipeToSwitchTabEnabled = true
        let handler = try XCTUnwrap(controller.cylInteraction.interactionHandler)
        let swipe = CYLEndedSwipe(target: nil, action: nil)
        swipe.pan = translation
        handler.cylSwipeDidUpdate(swipe)
        settle(controller)
    }

    private func panLeft(_ controller: CYLTabBarController) throws {
        try pan(controller, CGPoint(x: -120, y: 4))
    }

    private func panRight(_ controller: CYLTabBarController) throws {
        try pan(controller, CGPoint(x: 120, y: 4))
    }

    private func selectedName(_ controller: CYLTabBarController, _ pages: [String: UIViewController]) -> String {
        let selected = controller.selectedViewController
        return pages.first { $0.value === selected || $0.value === selected?.cylGetViewControllerInsteadOfNavigation() }?.key ?? "?"
    }

    /// [EN] A tab's item as a tap checks it: a FlatDesign button follows `cyl_tabBarItem`, the system bar `tabBarItem`.
    /// [CN] 点击时检查的 item：扁平样式按钮以 `cyl_tabBarItem` 为准，系统 TabBar 以 `tabBarItem` 为准。
    private func setTab(_ page: UIViewController, enabled: Bool, _ controller: CYLTabBarController) {
        if controller.tabBarStyleType == .flatDesign {
            page.cyl_tabBarItem.isEnabled = enabled
        } else {
            page.tabBarItem.isEnabled = enabled
        }
    }

    /// [EN] A pan across the page goes to the next or the previous tab: it does not wrap, passes over a disabled tab, a
    ///      refused tab and the plus button's placeholder, and stops at a tab that needs login.
    /// [CN] 页面上的横向拖动切换到下一个或上一个 Tab：不循环，跳过被禁用的 Tab、被拒绝的 Tab 与 PlusButton 的占位，停在需要登录的 Tab 处。
    func testAPanAcrossThePageSelectsTheNextAndThePreviousTab() throws {
        for style in styles {
            let (controller, pages) = makeController(style, ["A", "B", "C", "D"], plus: .buttonOnly)
            let message = "style \(style.rawValue)"
            let second = try XCTUnwrap(pages["B"])
            let third = try XCTUnwrap(pages["C"])
            let hasPlaceholder = (controller.viewControllers ?? []).contains { $0.cyl_isPlaceholder }
            NSLog("swipe test: %@, plus button placeholder %d", message, hasPlaceholder ? 1 : 0)
            if CYLConstants.isLiquidGlassActive() || style == .flatDesign {
                XCTAssertTrue(hasPlaceholder, message)
            }
            let recorder = CYLSwipeRecorder()
            controller.delegate = recorder

            // [EN] All tabs in turn, both ways, and no wrap. [CN] 按顺序经过所有 Tab（双向），且不循环。
            for expected in ["B", "C", "D", "D"] {
                try panLeft(controller)
                XCTAssertEqual(selectedName(controller, pages), expected, "\(message): left")
            }
            for expected in ["C", "B", "A", "A"] {
                try panRight(controller)
                XCTAssertEqual(selectedName(controller, pages), expected, "\(message): right")
            }

            // [EN] Neither a short slow drag nor a vertical one is a swipe. [CN] 短而慢的拖动与竖向拖动都不算滑动。
            try pan(controller, CGPoint(x: -40, y: 0))
            try pan(controller, CGPoint(x: -70, y: 200))
            XCTAssertEqual(selectedName(controller, pages), "A", message)

            setTab(second, enabled: false, controller)
            recorder.refused = [third]
            try panLeft(controller)
            XCTAssertEqual(selectedName(controller, pages), "D", "\(message): disabled and refused tabs are passed over")
            try panRight(controller)
            XCTAssertEqual(selectedName(controller, pages), "A", "\(message): and on the way back")

            setTab(second, enabled: true, controller)
            recorder.refused = []
            var logins = 0
            controller.cyl_loginStateProvider = { false }
            controller.cyl_loginHandler = { _, _, _ in logins += 1 }
            controller.cyl_loginRequiredTabBarItemIdentifiers = ["C"]
            try panLeft(controller)
            XCTAssertEqual(selectedName(controller, pages), "B", message)
            try panLeft(controller)
            XCTAssertEqual(selectedName(controller, pages), "B", "\(message): a login tab stops the swipe")
            XCTAssertEqual(logins, 1, message)

            // [EN] The pan begins only when it is horizontal. [CN] 只有横向拖动才会开始。
            let handler = try XCTUnwrap(controller.cylInteraction.interactionHandler)
            let swipe = CYLEndedSwipe(target: nil, action: nil)
            handler.swipeGestureRecognizer = swipe
            swipe.pan = CGPoint(x: -120, y: 4)
            XCTAssertTrue(handler.gestureRecognizerShouldBegin(swipe), message)
            swipe.pan = CGPoint(x: 4, y: -120)
            XCTAssertFalse(handler.gestureRecognizerShouldBegin(swipe), message)
            NSLog("swipe test: %@, gesture ran", message)
        }
    }

    /// [EN] On a system bar with more than five tabs a swipe goes into the tabs folded under More and out of them again (More
    ///      itself is not a stop), and does not begin on a page pushed on one of them.
    /// [CN] 超过五个 Tab 的系统 TabBar 上，滑动会进入收在「More」下的 Tab 并能再滑出来（「More」本身不停留），且在其上 push 的页面上不会开始。
    func testASwipeReachesAndLeavesTheTabsUnderMore() throws {
        let (controller, pages) = makeController(.default, ["A", "B", "C", "D", "E", "F"], navigation: ["F"])
        // [EN] With more than five tabs this controller can start with no tab selected (`selectedIndex` is NSNotFound;
        //      pull request 895 fixes it), which is not what this test is about: it starts at the first tab itself.
        // [CN] 超过五个 Tab 时控制器启动后可能没有选中任何 Tab（`selectedIndex` 为 NSNotFound；pull request 895 修复），这不是本测试的
        //      内容：测试自己从第一个 Tab 开始。
        controller.selectedIndex = 0
        settle(controller)
        XCTAssertEqual(selectedName(controller, pages), "A")

        for expected in ["B", "C", "D", "E", "F", "F"] {
            try panLeft(controller)
            XCTAssertEqual(selectedName(controller, pages), expected, "left")
        }
        let folded = try XCTUnwrap(pages["F"] as? UINavigationController)
        let root = try XCTUnwrap(folded.viewControllers.first ?? controller.moreNavigationController.topViewController)
        let more = controller.moreNavigationController
        XCTAssertTrue(root.navigationController === more || more.view.window != nil, "the folded tab shows under More")
        NSLog("swipe test: More ran, the folded page's navigation controller is %@, More's stack %ld",
              root.navigationController === more ? "More's" : "its own", more.viewControllers.count)

        let handler = try XCTUnwrap(controller.cylInteraction.interactionHandler)
        let swipe = CYLEndedSwipe(target: nil, action: nil)
        handler.swipeGestureRecognizer = swipe
        swipe.pan = CGPoint(x: -120, y: 4)
        XCTAssertTrue(handler.gestureRecognizerShouldBegin(swipe), "at the root of a folded tab")
        try XCTUnwrap(root.navigationController).pushViewController(UIViewController(), animated: false)
        spin(0.8)
        XCTAssertFalse(handler.gestureRecognizerShouldBegin(swipe), "on a page pushed under More")
        try XCTUnwrap(root.navigationController).popViewController(animated: false)
        spin(0.8)

        for expected in ["E", "D", "C"] {
            try panRight(controller)
            XCTAssertEqual(selectedName(controller, pages), expected, "right")
        }

        // [EN] On the More list itself no tab is selected: a swipe does nothing. [CN] 停在 More 列表时没有选中任何 Tab：滑动无效果。
        controller.selectedViewController = more
        settle(controller)
        XCTAssertFalse(controller.cyl_switchToAdjacentTab(withStep: 1, animated: false))
        XCTAssertFalse(controller.cyl_switchToAdjacentTab(withStep: -1, animated: false))
    }

    /// [EN] While the plus button is disabled, neither a swipe, nor a tap on the slot under it, nor the delegate selects its
    ///      page, and the system tab under it is disabled. Code still selects it, and enabling the button brings all back.
    /// [CN] PlusButton 被禁用时，滑动、点其下方的占位按钮与代理都不会选中它的页面，其下方的系统 Tab 也被禁用。代码仍可选中；启用按钮后全部恢复。
    func testADisabledPlusButtonBlocksItsPage() throws {
        for style in styles {
            let (controller, pages) = makeController(style, ["A", "B"], plus: .withPage)
            let message = "style \(style.rawValue)"
            let plusButton = try XCTUnwrap(controller.cylContextPlusButton())
            // [EN] The tab of the plus page, as the controller holds it. [CN] 控制器中持有的 PlusButton 页面所在的 Tab。
            let page = try XCTUnwrap(pages["plus"])
            let plusPage = try XCTUnwrap(controller.viewControllers?.first {
                $0 === page || $0.cylGetViewControllerInsteadOfNavigation() === page
            }, "\(message): \(controller.viewControllers ?? [])")
            let plusIndex = try XCTUnwrap(controller.viewControllers?.firstIndex(of: plusPage))
            XCTAssertEqual(plusIndex, 1, message)
            // [EN] A tap on the FlatDesign button under the plus button, outside the plus button's outline.
            // [CN] 点在扁平样式中 PlusButton 下方的占位按钮上（PlusButton 轮廓之外）。
            func tapSlot() throws {
                let bar = try XCTUnwrap(controller.cyl_tabBar as? CYLFlatDesignTabBar)
                bar.cylTabBarDidSelectButton(bar.cylFlatDesignStorage.buttons[plusIndex])
                settle(controller)
            }

            // [EN] Enabled: the swipe and the slot select the page. [CN] 启用时：滑动与占位按钮都能选中该页面。
            try panLeft(controller)
            XCTAssertEqual(selectedName(controller, pages), "plus", "\(message): swipe, enabled")
            try panRight(controller)
            XCTAssertEqual(selectedName(controller, pages), "A", "\(message): swipe back, enabled")
            if style == .flatDesign {
                try tapSlot()
                XCTAssertEqual(selectedName(controller, pages), "plus", "\(message): slot, enabled")
                controller.selectedIndex = 0
                settle(controller)
            }

            plusButton.isEnabled = false
            settle(controller)
            if style != .flatDesign {
                XCTAssertFalse(plusPage.tabBarItem.isEnabled, message)
                NSLog("swipe test: %@, the tab button under the disabled plus button is enabled %d", message,
                      plusPage.cyl_tabButton?.isEnabled == true ? 1 : 0)
            }
            try panLeft(controller)
            XCTAssertEqual(selectedName(controller, pages), "B", "\(message): a swipe passes over it")
            try panRight(controller)
            XCTAssertEqual(selectedName(controller, pages), "A", "\(message): and on the way back")
            if style == .flatDesign {
                try tapSlot()
                XCTAssertEqual(selectedName(controller, pages), "A", "\(message): slot, disabled")
            }
            XCTAssertFalse(controller.cylTabBarController(controller, shouldSelect: plusPage), message)
            controller.selectedIndex = plusIndex
            settle(controller)
            XCTAssertEqual(selectedName(controller, pages), "plus", "\(message): code still selects it")
            controller.selectedIndex = 0
            settle(controller)

            plusButton.isEnabled = true
            settle(controller)
            XCTAssertTrue(plusPage.tabBarItem.isEnabled, message)
            XCTAssertTrue(controller.cylTabBarController(controller, shouldSelect: plusPage), message)

            // [EN] An item the app disabled itself stays disabled. [CN] App 自己禁用的 item 保持禁用。
            plusPage.tabBarItem.isEnabled = false
            plusButton.isEnabled = false
            plusButton.isEnabled = true
            settle(controller)
            XCTAssertFalse(plusPage.tabBarItem.isEnabled, message)
            NSLog("swipe test: %@, disabled plus button ran", message)
        }
    }

    /// [EN] A disabled plus button under a finger or VoiceOver: UIKit's Liquid Glass gesture does not begin, a late touch on the
    ///      slot does not select its page, and activating the button selects nothing.
    /// [CN] 手指或 VoiceOver 作用于被禁用的 PlusButton：系统液态玻璃手势不开始，延迟到达 slot 的触摸不选中其页面，激活该按钮也不选中任何页面。
    func testADisabledPlusButtonRefusesTheGlassTapTheLateTouchAndVoiceOver() throws {
        try XCTSkipUnless(CYLConstants.isLiquidGlassActive(), "Liquid Glass gestures")
        let (controller, pages) = makeController(.default, ["A", "B"], plus: .withPage)
        let plusButton = try XCTUnwrap(controller.cylContextPlusButton())
        let systemTabBar: UITabBar = controller.tabBar
        let tabBar = try XCTUnwrap(systemTabBar as? CYLTabBar)
        let point = plusButton.convert(CGPoint(x: plusButton.bounds.midX, y: plusButton.bounds.midY), to: nil)
        func touch(at windowPoint: CGPoint) {
            tabBar.cylTabBarStorage.lastTouchHitWindowPoint = windowPoint
            tabBar.cylTabBarStorage.lastTouchHitTime = ProcessInfo.processInfo.systemUptime
        }

        // [EN] Control: a late touch on the second tab selects it, so the late touch path runs here.
        // [CN] 对照：延迟到达第二个 Tab 的触摸会选中它，说明这条路径在此环境中生效。
        let second = try XCTUnwrap(pages["B"])
        let secondButton = try XCTUnwrap(second.cyl_tabButton)
        touch(at: secondButton.convert(CGPoint(x: secondButton.bounds.midX, y: secondButton.bounds.midY), to: nil))
        controller.cylLiquidGlassTabBarGestureRecognizerDidUpdate(CYLEndedRecognizerWithoutTouch())
        settle(controller)
        XCTAssertEqual(selectedName(controller, pages), "B", "control")
        controller.selectedIndex = 0
        settle(controller)

        // [EN] Enabled: the plus button keeps its own paths, so a late touch on it selects nothing.
        // [CN] 启用时：PlusButton 走自己的路径，延迟触摸不选中任何页面。
        touch(at: point)
        controller.cylLiquidGlassTabBarGestureRecognizerDidUpdate(CYLEndedRecognizerWithoutTouch())
        settle(controller)
        XCTAssertEqual(selectedName(controller, pages), "A", "late touch, enabled")

        plusButton.isEnabled = false
        settle(controller)
        touch(at: point)
        controller.cylLiquidGlassTabBarGestureRecognizerDidUpdate(CYLEndedRecognizerWithoutTouch())
        settle(controller)
        XCTAssertEqual(selectedName(controller, pages), "A", "late touch, disabled")
        touch(at: point)
        XCTAssertTrue(tabBar.hitTest(tabBar.convert(point, from: nil), with: nil) === plusButton, "the button takes the touch")
        XCTAssertFalse(tabBar.cylTabBarGestureRecognizerShouldBegin(CYLEndedRecognizerWithoutTouch()), "glass tap, disabled")
        // [EN] A test bundle without a host app may not report `.notEnabled` at all: compare with a plain disabled button.
        // [CN] 没有宿主 App 的测试包可能根本不上报 `.notEnabled`：与普通的禁用按钮比较。
        let plain = UIButton(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
        plain.isEnabled = false
        controller.view.addSubview(plain)
        defer { plain.removeFromSuperview() }
        let slot = try XCTUnwrap(pages["plus"]?.cyl_tabButton)
        NSLog("swipe test: traits, plain disabled button %llu (enabled %d), plus button %llu (enabled %d), tab under it %llu (enabled %d)",
              plain.accessibilityTraits.rawValue, plain.isEnabled ? 1 : 0,
              plusButton.accessibilityTraits.rawValue, plusButton.isEnabled ? 1 : 0,
              slot.accessibilityTraits.rawValue, slot.isEnabled ? 1 : 0)
        NSLog("swipe test: traits, .notEnabled is %llu, .button %llu, .selected %llu", UIAccessibilityTraits.notEnabled.rawValue,
              UIAccessibilityTraits.button.rawValue, UIAccessibilityTraits.selected.rawValue)
        XCTAssertTrue(plusButton.accessibilityTraits.isSuperset(of: plain.accessibilityTraits), "no trait of UIKit's is lost")
        XCTAssertFalse(plusButton.accessibilityTraits.contains(.selected))
        _ = plusButton.accessibilityActivate()
        settle(controller)
        XCTAssertEqual(selectedName(controller, pages), "A", "VoiceOver activation, disabled")
    }

    /// [EN] With a resolver that returns no page, selecting any view controller the controller knows neither crashes nor
    ///      selects one outside its tabs and children.
    /// [CN] resolver 不返回任何页面时，选中控制器持有的任意视图控制器既不崩溃，也不会选中其 Tab 与子控制器之外的对象。
    func testSelectingAKnownControllerWithoutAnyResolvedPageDoesNotCrash() throws {
        for style in styles {
            let context = UUID().uuidString
            contexts.append(context)
            let resolver: PageBlock = { _, _ in nil }
            let image = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image {
                $0.fill(CGRect(x: 0, y: 0, width: 24, height: 24))
            }
            let configuration: [String: Any] = [
                cylTabBarControllerContext: context,
                cylTabBarControllerStyleType: NSNumber(value: style.rawValue),
                cylTabBarControllerTabBarItemsAttributes: ["A", "B"].map {
                    [cylTabBarItemTitle: $0, cylTabBarItemPageIdentifier: $0, cylTabBarItemIdentifier: $0]
                },
                cylTabBarControllerPageResolver: resolver,
                cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver],
                cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post", cylTabBarItemImage: image,
                                                cylTabBarItemPageIdentifier: "plus"] as [String: Any]
            ]
            let controller = CYLTabBarController(configuration: configuration)
            show(controller)
            let tabs = controller.viewControllers ?? []
            let stranger = UIViewController()
            controller.addChild(stranger)
            NSLog("swipe test: style %ld, no page: %ld tabs, %ld children", style.rawValue, tabs.count, controller.children.count)
            for candidate in tabs + controller.children {
                controller.selectedViewController = candidate
                spin(0.3)
                let selected = controller.selectedViewController
                XCTAssertTrue(selected == nil || (controller.viewControllers ?? []).contains { $0 === selected }
                    || controller.children.contains { $0 === selected }, "style \(style.rawValue)")
                NSLog("swipe test: style %ld, asked %@, selected %@, index %lu", style.rawValue, candidate, String(describing: selected),
                      UInt(bitPattern: controller.selectedIndex))
            }
            stranger.removeFromParent()
        }
    }

    /// [EN] A left pan is the next tab in a left-to-right layout and the previous one in a right-to-left layout, and the
    ///      new page slides in from that side.
    /// [CN] 从左到右布局下左滑是下一个 Tab，从右到左布局下是上一个；新页面从对应一侧滑入。
    func testAPanIsMirroredInARightToLeftLayout() throws {
        for style in styles {
            for isRightToLeft in [false, true] {
                let (controller, pages) = makeController(style, ["A", "B", "C"])
                controller.view.semanticContentAttribute = isRightToLeft ? .forceRightToLeft : .forceLeftToRight
                controller.view.layoutIfNeeded()
                let message = "style \(style.rawValue), right to left \(isRightToLeft)"
                XCTAssertEqual(controller.view.effectiveUserInterfaceLayoutDirection == .rightToLeft, isRightToLeft, message)

                controller.selectedIndex = 1
                settle(controller)
                try panLeft(controller)
                XCTAssertEqual(selectedName(controller, pages), isRightToLeft ? "A" : "C", message)

                controller.selectedIndex = 1
                settle(controller)
                try panRight(controller)
                XCTAssertEqual(selectedName(controller, pages), isRightToLeft ? "C" : "A", message)

                // [EN] The old page, a snapshot, leaves to the side away from the new one. It is read while the slide runs, so
                //      this one switch is animated; only the slide's own end is awaited (the tab transition does not end here).
                // [CN] 旧页面（快照）朝新页面的反方向离开。需在滑动进行中读取，因此只有这一次切换开启动画；只等滑动动画自身结束
                //      （此环境下 Tab 转场不会结束）。
                controller.selectedIndex = 1
                settle(controller)
                UIView.setAnimationsEnabled(true)
                defer { UIView.setAnimationsEnabled(false) }
                XCTAssertTrue(controller.cyl_switchToAdjacentTab(withStep: 1, animated: true), message)
                let leaving = try XCTUnwrap(controller.view.subviews.first { $0.transform.tx != 0 }, message)
                XCTAssertEqual(leaving.transform.tx > 0, isRightToLeft, message)
                wait { !controller.cylInteraction.isSwitchingToAdjacentTab }
                XCTAssertFalse(controller.cylInteraction.isSwitchingToAdjacentTab, message)
                XCTAssertNil(leaving.superview, message)
                NSLog("swipe test: %@ ran", message)
            }
        }
    }

    /// [EN] A swipe sends what a tap on the tab sends, each once; a swipe that stops or is refused sends nothing.
    /// [CN] 滑动发出与点击该 Tab 相同的回调，各一次；被拦下或被拒绝的滑动不发出任何回调。
    func testASwipeReportsTheTabLikeATapOnce() throws {
        for style in styles {
            let (controller, pages) = makeController(style, ["A", "B", "C"])
            let second = try XCTUnwrap(pages["B"])
            let third = try XCTUnwrap(pages["C"])
            let recorder = CYLSwipeRecorder()
            controller.delegate = recorder

            controller.selectedIndex = 1
            settle(controller)
            NSLog("swipe test: style %ld, a selection in code reported %ld controls", style.rawValue, recorder.controls.count)
            controller.selectedIndex = 0
            settle(controller)
            recorder.reset()

            XCTAssertTrue(controller.cyl_switchToAdjacentTab(withStep: 1, animated: false), "style \(style.rawValue)")
            settle(controller)
            XCTAssertEqual(selectedName(controller, pages), "B", "style \(style.rawValue)")
            XCTAssertEqual(recorder.controls.count, 1, "style \(style.rawValue): didSelectControl, once")
            XCTAssertEqual(recorder.selected, [second], "style \(style.rawValue): didSelectViewController, once")
            if style == .flatDesign {
                XCTAssertTrue(recorder.controls.first === second.cyl_tabButton, "the swiped tab's own button")
            }

            // [EN] A login tab stops the swipe and prompts, with no callback. [CN] 需要登录的 Tab 拦下滑动并弹出登录，不发回调。
            var logins = 0
            controller.cyl_loginStateProvider = { false }
            controller.cyl_loginHandler = { _, _, _ in logins += 1 }
            controller.cyl_loginRequiredTabBarItemIdentifiers = ["C"]
            recorder.reset()
            XCTAssertFalse(controller.cyl_switchToAdjacentTab(withStep: 1, animated: false), "style \(style.rawValue)")
            settle(controller)
            XCTAssertEqual(logins, 1, "style \(style.rawValue)")
            XCTAssertEqual(selectedName(controller, pages), "B", "style \(style.rawValue)")
            XCTAssertEqual(recorder.controls.count, 0, "style \(style.rawValue): a login stop reports nothing")
            XCTAssertEqual(recorder.selected, [], "style \(style.rawValue)")

            controller.cyl_loginRequiredTabBarItemIdentifiers = nil
            recorder.refused = [third]
            XCTAssertFalse(controller.cyl_switchToAdjacentTab(withStep: 1, animated: false), "style \(style.rawValue)")
            settle(controller)
            XCTAssertEqual(selectedName(controller, pages), "B", "style \(style.rawValue)")
            XCTAssertEqual(recorder.controls.count, 0, "style \(style.rawValue): a refused tab reports nothing")
            XCTAssertEqual(recorder.selected, [], "style \(style.rawValue)")
        }
    }
}
