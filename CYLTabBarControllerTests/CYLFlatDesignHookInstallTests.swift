//
//  CYLFlatDesignHookInstallTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
import CYLTabBarController

/**
 [EN] Issue 671: push and pop are hooked for the FlatDesign style only. The classic style, Liquid Glass and a FlatDesign tab bar
      created on its own leave UIKit's push and pop in place; a controller that uses the FlatDesign style hooks them.
      A hook cannot be undone in a process, so this test skips when an earlier test already installed it: run the class alone. In
      a run of the whole target it usually skips; `CYLFlatDesignTransitionTests` checks the per-method style guard in any order.
 [CN] Issue 671：只有扁平样式会 hook push 与 pop。经典样式、液态玻璃，以及单独创建的扁平 TabBar 都保留 UIKit 原有的 push 与 pop；
      使用扁平样式的控制器才会 hook。同一进程内 hook 无法撤销，因此之前的测试已经安装时本测试跳过：请单独运行本测试类。运行整个测试目标时
      通常会跳过；每个方法内的样式守卫由 `CYLFlatDesignTransitionTests` 检查，与顺序无关。
 */
@MainActor
final class CYLFlatDesignHookInstallTests: XCTestCase {

    /// [EN] The binary image that holds the code at `pointer`. [CN] `pointer` 处代码所在的二进制镜像。
    private func image(at pointer: UnsafeRawPointer) -> String {
        var info = Dl_info()
        guard dladdr(pointer, &info) != 0, let name = info.dli_fname else { return "" }
        return String(cString: name)
    }

    /// [EN] The code `pushViewController` and `popViewController` of UINavigationController run now.
    /// [CN] UINavigationController 的 `pushViewController` 与 `popViewController` 当前执行的代码。
    private func pushAndPopCode() -> [IMP] {
        [#selector(UINavigationController.pushViewController(_:animated:)),
         #selector(UINavigationController.popViewController(animated:))].compactMap { selector in
            class_getInstanceMethod(UINavigationController.self, selector).map { method_getImplementation($0) }
        }
    }

    /// [EN] The image of the code behind the selector the push hook swaps with: the library's until the swap, UIKit's after it.
    /// [CN] push hook 所交换的 selector 背后代码所在的镜像：交换前是本库，交换后是 UIKit。
    private func pushHookPartnerImage() throws -> String {
        let selector = NSSelectorFromString("cylflatdesign_pushViewController:animated:")
        let method = try XCTUnwrap(class_getInstanceMethod(UINavigationController.self, selector), "the hook's selector exists")
        return image(at: UnsafeRawPointer(method_getImplementation(method)))
    }

    /// [EN] Sets up a tab bar controller of `style` in a window, then pushes and pops in its first tab.
    /// [CN] 在窗口中创建 `style` 样式的 TabBarController，然后在第一个 Tab 中 push 再 pop。
    private func pushAndPop(style: CYLTabBarStyleType) {
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = CYLTabBarController(viewControllers: [navigation, UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "A", cylTabBarItemImage: icon],
                                                                     [cylTabBarItemTitle: "B", cylTabBarItemImage: icon]],
                                             styleType: style, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        navigation.pushViewController(UIViewController(), animated: false)
        XCTAssertEqual(navigation.viewControllers.count, 2)
        _ = navigation.popViewController(animated: false)
        XCTAssertEqual(navigation.viewControllers.count, 1)
        window.isHidden = true
    }

    func testPushAndPopAreHookedOnlyForTheFlatDesignStyle() throws {
        guard let flatTabBar = NSClassFromString("CYLFlatDesignTabBar") as? UIView.Type else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        let library = image(at: UnsafeRawPointer(Unmanaged.passUnretained(CYLTabBarController.self as AnyObject).toOpaque()))
        XCTAssertFalse(library.isEmpty, "the image of the library is found")
        guard try pushHookPartnerImage() == library else {
            throw XCTSkip("push and pop were hooked earlier in this process; run this class alone")
        }
        let original = pushAndPopCode()
        XCTAssertEqual(original.count, 2)

        pushAndPop(style: .system)
        XCTAssertEqual(pushAndPopCode(), original, "the classic style leaves push and pop alone")
        pushAndPop(style: .liquidGlass)
        XCTAssertEqual(pushAndPopCode(), original, "Liquid Glass leaves push and pop alone")

        _ = flatTabBar.init(frame: CGRect(x: 0, y: 0, width: 390, height: 83))
        XCTAssertEqual(pushAndPopCode(), original, "a FlatDesign tab bar created on its own leaves push and pop alone")

        pushAndPop(style: .flatDesign)
        for (now, before) in zip(pushAndPopCode(), original) {
            XCTAssertNotEqual(now, before, "the FlatDesign style hooks push and pop")
        }
    }
}

/**
 [EN] FlatDesign (issue 671): in a plain `UINavigationController`, a push, pop or `setViewControllers` without animation changes
      the stack, calls the transition callbacks in order and leaves the top page at full size once settled; under another style
      the hooked methods call none of them. This does not test the growth of issue #906. The callbacks are observed by wrapping
      the tab bar controller's methods for the time of the test.
 [CN] 扁平样式（issue 671）：在普通 `UINavigationController` 中，不带动画的 push、pop 与 `setViewControllers` 改变栈、按顺序调用转场
      回调，稳定后顶层页面为完整尺寸；在其他样式下，被 hook 的方法不调用任何回调。本类不测试 issue #906 的放大。测试期间通过包装
      TabBarController 的方法观察这些回调。
 */
@MainActor
final class CYLFlatDesignTransitionTests: XCTestCase {

    private var events: [String] = []
    private var restores: [() -> Void] = []

    override func tearDown() {
        restores.forEach { $0() }
        restores = []
        super.tearDown()
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func name(_ operation: UINavigationController.Operation) -> String {
        operation == .push ? "push" : "pop"
    }

    private func observeCallbacks() throws {
        let begin = NSSelectorFromString("cylflatdesign_navigationController:didBeginTransitionFrom:to:operation:")
        let beginMethod = try XCTUnwrap(class_getInstanceMethod(CYLTabBarController.self, begin))
        typealias Begin = @convention(c) (AnyObject, Selector, UINavigationController, UIViewController?, UIViewController?, Int) -> Void
        let beginOriginal = method_getImplementation(beginMethod)
        let beginBlock: @convention(block) (AnyObject, UINavigationController, UIViewController?, UIViewController?, Int) -> Void = {
            [unowned self] controller, navigation, from, to, operation in
            events.append("didBegin " + name(UINavigationController.Operation(rawValue: operation) ?? .none))
            unsafeBitCast(beginOriginal, to: Begin.self)(controller, begin, navigation, from, to, operation)
        }
        method_setImplementation(beginMethod, imp_implementationWithBlock(beginBlock))
        restores.append { method_setImplementation(beginMethod, beginOriginal) }

        for (label, selectorName) in [("willEnd", "cylflatdesign_navigationController:willEndTransitionFrom:to:operation:cancelled:"),
                                      ("didEnd", "cylflatdesign_navigationController:didEndTransitionFrom:to:operation:cancelled:")] {
            let selector = NSSelectorFromString(selectorName)
            let method = try XCTUnwrap(class_getInstanceMethod(CYLTabBarController.self, selector))
            typealias End = @convention(c) (AnyObject, Selector, UINavigationController, UIViewController?, UIViewController?, Int, Bool) -> Void
            let original = method_getImplementation(method)
            let block: @convention(block) (AnyObject, UINavigationController, UIViewController?, UIViewController?, Int, Bool) -> Void = {
                [unowned self] controller, navigation, from, to, operation, cancelled in
                events.append(label + " " + name(UINavigationController.Operation(rawValue: operation) ?? .none))
                unsafeBitCast(original, to: End.self)(controller, selector, navigation, from, to, operation, cancelled)
            }
            method_setImplementation(method, imp_implementationWithBlock(block))
            restores.append { method_setImplementation(method, original) }
        }
    }

    func testNonAnimatedPushPopAndSetViewControllersCallTheCallbacksInOrder() throws {
        guard let barClass = NSClassFromString("CYLFlatDesignTabBar") else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = CYLTabBarController(viewControllers: [navigation, UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "A", cylTabBarItemImage: icon],
                                                                     [cylTabBarItemTitle: "B", cylTabBarItemImage: icon]],
                                             styleType: .flatDesign, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        controller.view.layoutIfNeeded()
        spin(0.5)
        var queue: [UIView] = [controller.view]
        var found: UIView?
        while !queue.isEmpty, found == nil {
            let next = queue.removeFirst()
            if next.isKind(of: barClass) { found = next }
            queue.append(contentsOf: next.subviews)
        }
        let bar = try XCTUnwrap(found, "the FlatDesign tab bar is installed")
        try observeCallbacks()

        func step(_ label: String, _ operation: String, _ stack: [UIViewController], _ change: () -> Void) {
            events = []
            change()
            XCTAssertEqual(navigation.viewControllers, stack, label + ": the stack changed")
            spin(1)
            let top = navigation.topViewController?.view
            XCTAssertEqual(events, ["didBegin " + operation, "willEnd " + operation, "didEnd " + operation], label)
            XCTAssertEqual(top?.frame, navigation.view.bounds, label + ": the top page has the full size")
            XCTAssertEqual(bar.isHidden, stack.count == 2, label + ": the bar is hidden while the pushed page is on top")
        }

        let root = navigation.viewControllers[0]
        let first = UIViewController()
        first.hidesBottomBarWhenPushed = true
        step("push", "push", [root, first]) { navigation.pushViewController(first, animated: false) }
        step("pop", "pop", [root]) { _ = navigation.popViewController(animated: false) }
        let second = UIViewController()
        second.hidesBottomBarWhenPushed = true
        step("setViewControllers forward", "push", [root, second]) {
            navigation.setViewControllers([root, second], animated: false)
        }
        step("setViewControllers back", "pop", [root]) {
            navigation.setViewControllers([root], animated: false)
        }
    }

    /// [EN] The hooks stay installed and the navigation controller stays inside the tab bar controller; only the style changes.
    /// [CN] hook 保持安装，导航控制器仍位于 TabBarController 中；只改变样式。
    func testHookedPushAndPopCallNothingUnderAnotherStyle() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = CYLTabBarController(viewControllers: [navigation, UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "A"], [cylTabBarItemTitle: "B"]],
                                             styleType: .flatDesign, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        controller.view.layoutIfNeeded()
        spin(0.5)
        try observeCallbacks()
        let root = navigation.viewControllers[0]
        navigation.pushViewController(UIViewController(), animated: false)
        spin(0.5)
        XCTAssertFalse(events.isEmpty, "under FlatDesign the push calls them")
        _ = navigation.popViewController(animated: false)
        spin(0.5)

        controller.tabBarStyleType = .liquidGlass
        events = []
        navigation.pushViewController(UIViewController(), animated: false)
        _ = navigation.popViewController(animated: false)
        navigation.setViewControllers([root, UIViewController()], animated: false)
        _ = navigation.popToRootViewController(animated: false)
        spin(1)
        XCTAssertEqual(events, [])
        controller.tabBarStyleType = .flatDesign
    }
}
