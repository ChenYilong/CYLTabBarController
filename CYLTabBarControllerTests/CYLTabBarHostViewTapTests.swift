//
//  CYLTabBarHostViewTapTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import UIKit.UIGestureRecognizerSubclass
import XCTest
@testable import CYLTabBarController

/// [EN] A Liquid Glass gesture with no touch left, so the tab bar takes the point its hit test recorded.
/// [CN] 已没有触摸的液态玻璃手势，TabBar 因此使用它在触摸判定时记录的位置。
private final class CYLRecognizerAtTheRecordedPoint: UIGestureRecognizer {
    override var numberOfTouches: Int { 0 }

    override func location(in _: UIView?) -> CGPoint { .zero }
}

/**
 [EN] What a React Native or Flutter app gets from `CYLTabBarHostView` with a plus button, in the default style (the classic
      tab bar before iOS 26, Liquid Glass from it) and in FlatDesign. The host view gives every tab a page through a resolver
      that is a Swift `@convention(block)` closure, and hears the plus button through an action of the same kind. Such a closure
      held as `Any` is an `NSBlock` on iOS 26, so a fault in how it is stored shows only on an older system.
 [CN] React Native 或 Flutter App 在带 PlusButton 时从 `CYLTabBarHostView` 得到的结果，覆盖默认样式（iOS 26 之前为经典 TabBar，之后为液态玻璃）
      与扁平样式。宿主视图通过一个 Swift `@convention(block)` 闭包解析器给每个 Tab 提供页面，并用同类的回调得知 PlusButton 的点击。以 `Any` 保存的
      这种闭包在 iOS 26 上是 `NSBlock`，因此它的存储方式有问题时只在更早的系统上表现出来。
 */
final class CYLTabBarHostViewTapTests: XCTestCase {
    private var window: UIWindow?

    override func setUp() {
        super.setUp()
        NSLog("CYL test system: iOS %@, Liquid Glass %d", UIDevice.current.systemVersion, CYLConstants.isLiquidGlassActive() ? 1 : 0)
    }

    override func tearDown() {
        window?.isHidden = true
        window = nil
        super.tearDown()
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func configuration(flat: Bool, plusPage: String? = nil) -> [String: Any] {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { $0.fill(CGRect(x: 0, y: 0, width: 24, height: 24)) }
        var plusButton: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: image]
        plusButton[cylTabBarItemPageIdentifier] = plusPage
        var configuration: [String: Any] = [cylTabBarControllerTabBarItemsAttributes: [[cylTabBarItemTitle: "A"], [cylTabBarItemTitle: "B"]],
                                            cylTabBarControllerPlusButton: plusButton]
        if flat {
            configuration[cylTabBarControllerStyleType] = "flatDesign"
        }
        return configuration
    }

    /// [EN] A host view in a window of its own, once it has added its tab bar. [CN] 独立 window 中的宿主视图，等它添加了 TabBar 之后返回。
    private func hostView(_ configuration: [String: Any], selectedIndex: Int? = nil,
                          didTapPlusButton: (() -> Void)? = nil) throws -> (CYLTabBarHostView, CYLTabBarController) {
        self.window?.isHidden = true
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        self.window = window
        let hostView = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(hostView)
        hostView.didTapPlusButton = didTapPlusButton
        if let selectedIndex {
            hostView.selectedIndex = selectedIndex
        }
        hostView.configuration = configuration
        let deadline = Date(timeIntervalSinceNow: 30)
        while hostView.tabBarController == nil && deadline.timeIntervalSinceNow > 0 {
            hostView.layoutIfNeeded()
            spin(0.05)
        }
        let controller = try XCTUnwrap(hostView.tabBarController, "the host view added no tab bar")
        // [EN] The plus button is added, and the tab actions are bound, after the first layout. [CN] PlusButton 的添加与 Tab 事件的绑定发生在首次布局之后。
        spin(0.8)
        hostView.layoutIfNeeded()
        controller.view.layoutIfNeeded()
        spin(0.2)
        return (hostView, controller)
    }

    /// [EN] What a finger on the plus button runs in the active style: on Liquid Glass the tab bar's gesture delegate first, then,
    ///      in every style, the button's own actions, called directly because `sendActions(for:)` delivers nothing without a
    ///      `UIApplication`. Returns what ran.
    /// [CN] 当前样式下手指点击 PlusButton 会执行的内容：液态玻璃下先是 TabBar 的手势代理，然后所有样式都执行按钮自己的事件（没有 `UIApplication` 时
    ///      `sendActions(for:)` 什么也不派发，因此直接调用）。返回执行过的内容。
    private func tapAsAUser(_ plusButton: CYLPlusButton, in controller: CYLTabBarController) throws -> [String] {
        var ran: [String] = []
        if CYLConstants.isLiquidGlassActive() && controller.tabBarStyleType != .flatDesign {
            let systemTabBar: UITabBar = controller.tabBar
            let tabBar = try XCTUnwrap(systemTabBar as? CYLTabBar)
            tabBar.cylTabBarStorage.lastTouchHitWindowPoint = plusButton.convert(CGPoint(x: plusButton.bounds.midX, y: plusButton.bounds.midY),
                                                                                 to: nil)
            tabBar.cylTabBarStorage.lastTouchHitTime = ProcessInfo.processInfo.systemUptime
            _ = tabBar.cylTabBarGestureRecognizerShouldBegin(CYLRecognizerAtTheRecordedPoint())
            ran.append("gesture delegate")
        }
        for event in [UIControl.Event.touchDown, .touchUpInside] {
            for target in plusButton.allTargets {
                let object = try XCTUnwrap(target.base as? NSObject)
                for action in plusButton.actions(forTarget: object, forControlEvent: event) ?? [] {
                    _ = object.perform(NSSelectorFromString(action), with: plusButton)
                    ran.append(action)
                }
            }
        }
        spin(0.3)
        return ran
    }

    private func assertAUsersTapReachesTheHost(flat: Bool, line: UInt = #line) throws {
        // [EN] A plus button alone, and one with a page of its own. [CN] 单独的 PlusButton，以及带自己页面的 PlusButton。
        for plusPage in [nil, "menu"] as [String?] {
            var taps = 0
            let (_, controller) = try hostView(configuration(flat: flat, plusPage: plusPage), didTapPlusButton: { taps += 1 })
            XCTAssertEqual(controller.tabBarStyleType == .flatDesign, flat, line: line)
            let plusButton = try XCTUnwrap(CYLPlusButton(forTabBarContext: controller.context), line: line)
            XCTAssertNotNil(plusButton.window, "the plus button is shown", line: line)
            let ran = try tapAsAUser(plusButton, in: controller)
            NSLog("CYL plus tap: flat %d, page %@, ran %@, taps %ld", flat ? 1 : 0, plusPage ?? "none", ran.joined(separator: " "), taps)
            XCTAssertEqual(taps, 1, "page \(plusPage ?? "none"), ran \(ran)", line: line)
        }
    }

    func testAUsersTapOnThePlusButtonReachesTheHostInTheDefaultStyle() throws {
        try assertAUsersTapReachesTheHost(flat: false)
    }

    func testAUsersTapOnThePlusButtonReachesTheHostInFlatDesign() throws {
        try assertAUsersTapReachesTheHost(flat: true)
    }

    func testAFlatDesignHostWithAPlusButtonShowsABarWithItsPages() throws {
        // [EN] With a selected index, as the React Native and Flutter wrappers give one. [CN] 带选中下标，与 React Native、Flutter 封装层一样。
        let (_, controller) = try hostView(configuration(flat: true), selectedIndex: 1)
        XCTAssertEqual(controller.tabBarStyleType, .flatDesign)
        // [EN] The plus button's slot is a placeholder, not a page: every tab has one besides it. [CN] PlusButton 的位置是占位页面，不算页面：
        //      除它之外每个 Tab 都有页面。
        let pages = CYLTabBarHostSupport.pages(of: controller)
        XCTAssertEqual(pages.count, 2, "view controllers: \(controller.viewControllers ?? [])")
        XCTAssertTrue(controller.selectedViewController === pages.last)
        let bar = try XCTUnwrap(controller.cyl_tabBar as AnyObject as? UIView)
        XCTAssertTrue(NSStringFromClass(type(of: bar)).hasSuffix("CYLFlatDesignTabBar"), NSStringFromClass(type(of: bar)))
        XCTAssertNotNil(bar.window)
        XCTAssertFalse(bar.isHidden)
        for page in pages {
            XCTAssertNotNil(page.cyl_tabButton?.window, "each page has a button in the bar")
        }
    }

    /// [EN] A freed host leaves no plus button registered under its context, so no later host can take it over.
    /// [CN] 宿主释放后，其 context 下不再留有 PlusButton 登记，之后的宿主不会接管它。
    func testAFreedHostLeavesNoPlusButtonBehind() throws {
        var context: String?
        weak var weakHost: CYLTabBarHostView?
        try autoreleasepool {
            let (host, controller) = try hostView(configuration(flat: false))
            context = try XCTUnwrap(controller.context)
            weakHost = host
            XCTAssertNotNil(CYLPlusButton(forTabBarContext: context), "the plus button is registered while the host lives")
            host.removeFromSuperview()
            window?.isHidden = true
            window = nil
        }
        XCTAssertNil(weakHost, "the host is freed")
        XCTAssertNil(CYLPlusButton(forTabBarContext: context), "its plus button is not left registered")
    }

    /// [EN] Hosts that come and go get a context of their own each time, never a reused address.
    /// [CN] 反复创建与释放的宿主每次都得到自己的 context，而不是被复用的地址。
    func testEveryHostGetsItsOwnTabBarContext() throws {
        var contexts = Set<String>()
        for _ in 0..<10 {
            try autoreleasepool {
                let (host, controller) = try hostView(configuration(flat: false))
                contexts.insert(try XCTUnwrap(controller.context))
                host.removeFromSuperview()
                window?.isHidden = true
                window = nil
            }
        }
        XCTAssertEqual(contexts.count, 10, "ten hosts, ten contexts: \(contexts)")
    }
}
