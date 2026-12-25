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
    func tabBarController(_: UITabBarController, didSelect control: UIControl) {
        controls.append(control)
    }

    func tabBarController(_: UITabBarController, didSelect viewController: UIViewController) {
        selected.append(viewController)
    }

    func tabBarController(_: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        !refused.contains { $0 === viewController }
    }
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
    private let styles: [CYLTabBarStyleType] = [.default, .flatDesign]

    override func tearDown() {
        window?.isHidden = true
        window = nil
        contexts.forEach { CYLPlusButton.remove(forTabBarContext: $0) }
        contexts = []
        super.tearDown()
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    /// [EN] Lets a switch, and a slide, finish. [CN] 等一次切换及其滑动动画结束。
    private func settle(_ controller: CYLTabBarController) {
        spin(0.45)
        let deadline = Date(timeIntervalSinceNow: 2)
        while controller.transitionCoordinator != nil && deadline.timeIntervalSinceNow > 0 {
            spin(0.05)
        }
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
    private func makeController(_ style: CYLTabBarStyleType, _ names: [String]) -> (CYLTabBarController, [String: UIViewController]) {
        let context = UUID().uuidString
        contexts.append(context)
        var pages: [String: UIViewController] = [:]
        names.forEach { pages[$0] = UIViewController() }
        let resolver: PageBlock = { name, _ in pages[name] }
        let configuration: [String: Any] = [
            cylTabBarControllerContext: context,
            cylTabBarControllerStyleType: NSNumber(value: style.rawValue),
            cylTabBarControllerTabBarItemsAttributes: names.map {
                [cylTabBarItemTitle: $0, cylTabBarItemPageIdentifier: $0, cylTabBarItemIdentifier: $0]
            },
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver]
        ]
        let controller = CYLTabBarController(configuration: configuration)
        show(controller)
        XCTAssertEqual(controller.tabBarStyleType, style)
        NSLog("swipe test: style %ld, Liquid Glass %d", style.rawValue, CYLConstants.isLiquidGlassActive() ? 1 : 0)
        return (controller, pages)
    }

    private func selectedName(_ controller: CYLTabBarController, _ pages: [String: UIViewController]) -> String {
        pages.first { $0.value === controller.selectedViewController }?.key ?? "?"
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
