//
//  CYLTabBarDisabledItemTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import UIKit.UIGestureRecognizerSubclass
import XCTest
@testable import CYLTabBarController

/// [EN] A Liquid Glass gesture that ends with no touch left, as for a touch a host delivers late.
/// [CN] 结束时已没有触摸的液态玻璃手势，与宿主延迟交付触摸时相同。
private final class CYLEndedRecognizerWithoutTouch: UIGestureRecognizer {
    override var state: UIGestureRecognizer.State {
        get { .ended }
        set {}
    }

    override var numberOfTouches: Int { 0 }

    override func location(in _: UIView?) -> CGPoint { .zero }
}

private final class CYLShouldSelectRecorder: NSObject, UITabBarControllerDelegate {
    var asked = 0
    var lastAsked: UIViewController?

    func tabBarController(_: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        asked += 1
        lastAsked = viewController
        return true
    }
}

/**
 [EN] A disabled tab is not selected by a late Liquid Glass touch or by a FlatDesign tap; code may still select it
      (docs/Tab-Interactions.md). The swipe's case is in CYLTabBarHostViewTests.m.
 [CN] 延迟的液态玻璃触摸与扁平样式的点击都不会选中被禁用的 Tab；用代码仍可选中（docs/Tab-Interactions.md）。滑动的用例在
      CYLTabBarHostViewTests.m。
 */
final class CYLTabBarDisabledItemTests: XCTestCase {
    private var window: UIWindow?

    override func tearDown() {
        window?.isHidden = true
        window = nil
        super.tearDown()
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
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

    private func threeTabs(_ style: CYLTabBarStyleType) -> CYLTabBarController {
        let attributes: [[AnyHashable: Any]] = ["A", "B", "C"].map { [cylTabBarItemTitle: $0] }
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes, styleType: style, context: UUID().uuidString)
        show(controller)
        return controller
    }

    func testALostTouchDoesNotSelectADisabledTab() throws {
        try XCTSkipUnless(CYLConstants.isLiquidGlassActive(), "only Liquid Glass recovers a lost touch")
        let controller = threeTabs(.default)
        let recorder = CYLShouldSelectRecorder()
        controller.delegate = recorder
        let systemTabBar: UITabBar = controller.tabBar
        let tabBar = try XCTUnwrap(systemTabBar as? CYLTabBar)
        let middle = try XCTUnwrap(controller.viewControllers?[1])
        let button = try XCTUnwrap(middle.cyl_tabButton)
        let point = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
        NSLog("lost touch test: button frame in window %@", NSCoder.string(for: button.convert(button.bounds, to: nil)))

        func loseATouchOnTheMiddleTab() {
            tabBar.cylTabBarStorage.lastTouchHitWindowPoint = point
            tabBar.cylTabBarStorage.lastTouchHitTime = ProcessInfo.processInfo.systemUptime
            controller.cylLiquidGlassTabBarGestureRecognizerDidUpdate(CYLEndedRecognizerWithoutTouch())
            spin(0.3)
            NSLog("lost touch test: enabled %d, selected %ld, asked %ld", middle.tabBarItem.isEnabled ? 1 : 0, controller.selectedIndex,
                  recorder.asked)
        }

        loseATouchOnTheMiddleTab()
        XCTAssertEqual(controller.selectedIndex, 1, "control: a lost touch selects an enabled tab")
        XCTAssertEqual(recorder.asked, 1)
        XCTAssertTrue(recorder.lastAsked === middle, "control: the touch point is on the middle tab")

        controller.selectedIndex = 0
        spin(0.3)
        middle.tabBarItem.isEnabled = false
        spin(0.3)
        // [EN] The disabled button is still there to be found, so what stops the touch is the check, not the lookup.
        // [CN] 被禁用的按钮仍可被找到，因此挡住这次触摸的是启用状态检查，而不是查找过程。
        let disabledButton = try XCTUnwrap(middle.cyl_tabButton)
        XCTAssertNotNil(disabledButton.window)
        XCTAssertFalse(disabledButton.isHidden)
        XCTAssertGreaterThanOrEqual(disabledButton.alpha, 0.01)
        XCTAssertTrue(disabledButton.convert(disabledButton.bounds, to: nil).contains(point))
        loseATouchOnTheMiddleTab()
        XCTAssertEqual(controller.selectedIndex, 0, "a tap on a disabled tab does nothing, so neither does a lost touch")
        XCTAssertEqual(recorder.asked, 1, "the delegate, which starts the login check, is not asked")

        controller.selectedIndex = 1
        XCTAssertEqual(controller.selectedIndex, 1, "code may select a disabled tab")
    }

    /// [EN] The FlatDesign tap already checked its item; this keeps it so. [CN] 扁平样式的点击本就检查 item，此用例保持该行为。
    func testATapOnADisabledFlatDesignTabDoesNothing() throws {
        let controller = threeTabs(.flatDesign)
        XCTAssertEqual(controller.tabBarStyleType, .flatDesign)
        let middle = try XCTUnwrap(controller.viewControllers?[1])
        let button = try XCTUnwrap(middle.cyl_tabButton)
        let bar = try XCTUnwrap(controller.cyl_tabBar as AnyObject as? NSObject)

        func tap() {
            _ = bar.perform(NSSelectorFromString("_tabBarDidSelectButton:"), with: button)
            spin(0.2)
        }

        tap()
        XCTAssertEqual(controller.selectedIndex, 1, "control: a tap selects an enabled tab")
        controller.selectedIndex = 0
        spin(0.2)
        middle.cyl_tabBarItem.isEnabled = false
        tap()
        XCTAssertEqual(controller.selectedIndex, 0)
        controller.selectedIndex = 1
        XCTAssertEqual(controller.selectedIndex, 1, "code may select a disabled tab")
    }
}
